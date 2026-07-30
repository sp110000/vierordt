// lib/services/embedding_isolate.dart
//
// Descarga la INFERENCIA ONNX (`OrtSession.run`) a un isolate dedicado para no
// bloquear el hilo de UI (Fase 4E · rendimiento). Al indexar un PDF se llama
// una vez por fragmento (decenas/cientos de veces): cada `run()` es síncrono y
// pesado (forward del transformer), así que ejecutarlo en el hilo principal
// congela la UI.
//
// Diseño (patrón del PROPIO paquete onnxruntime, `OrtIsolateSession`): la
// `OrtSession` se crea en el isolate PRINCIPAL (camino probado: es lo que la app
// ya hace hoy) y al worker solo se le pasa su **dirección nativa** (un `int`);
// el worker reconstruye la sesión con `OrtSession.fromAddress` y ejecuta `run()`
// vía FFI. NO se inicializa ONNX ni se crea la sesión dentro del worker, así que
// no depende de que la inicialización nativa funcione fuera del isolate raíz.
//
// El runtime ONNX de este paquete es **FFI puro** (`DynamicLibrary.open`), sin
// `MethodChannel`; los punteros nativos son válidos en cualquier isolate del
// mismo proceso, por eso el paso por dirección es correcto.

import 'dart:async';
import 'dart:isolate';

import 'package:logging/logging.dart';
import 'package:onnxruntime/onnxruntime.dart';

import 'pending_requests.dart';

// ─── Mensajes del protocolo (deben ser "sendables" entre isolates) ───────────

class _RunnerInit {
  final SendPort toMain;
  final int sessionAddress;
  const _RunnerInit(this.toMain, this.sessionAddress);
}

class _Ready {
  final SendPort toWorker;
  const _Ready(this.toWorker);
}

class _InitError {
  final String message;
  const _InitError(this.message);
}

class _RunRequest {
  final int id;
  final int runOptionsAddress;
  final Map<String, int> inputAddresses;
  final List<String>? outputNames;
  const _RunRequest(
      this.id, this.runOptionsAddress, this.inputAddresses, this.outputNames);
}

class _RunResponse {
  final int id;
  final List<int?>? outputAddresses;
  final String? error;
  const _RunResponse(this.id, this.outputAddresses, this.error);
}

class _DisposeRequest {
  const _DisposeRequest();
}

/// Proxy en el isolate principal: arranca el worker con la dirección de la
/// sesión y ofrece `run()` (offload de la inferencia). Los tensores de entrada
/// se crean en el principal y se pasan por dirección; las salidas vuelven por
/// dirección y se materializan en el principal (barato frente al `run`).
class OrtRunIsolate {
  OrtRunIsolate._();

  final _log = Logger('OrtRunIsolate');
  Isolate? _isolate;
  SendPort? _toWorker;
  ReceivePort? _fromWorker;
  ReceivePort? _onExit;
  final PendingRequests<List<int?>> _pending = PendingRequests();
  bool _disposed = false;

  /// Arranca el worker para la sesión ubicada en [sessionAddress]. Lanza si el
  /// worker no llega a `Ready` dentro de [initTimeout] (el llamador decide el
  /// *fallback* a ejecutar `run` en el hilo principal).
  static Future<OrtRunIsolate> start(
    int sessionAddress, {
    Duration initTimeout = const Duration(seconds: 10),
  }) async {
    final r = OrtRunIsolate._();
    await r._spawn(sessionAddress, initTimeout);
    return r;
  }

  Future<void> _spawn(int sessionAddress, Duration initTimeout) async {
    final fromWorker = ReceivePort();
    _fromWorker = fromWorker;
    final ready = Completer<SendPort>();

    fromWorker.listen((msg) {
      if (msg is _Ready) {
        if (!ready.isCompleted) ready.complete(msg.toWorker);
      } else if (msg is _InitError) {
        if (!ready.isCompleted) {
          ready.completeError(
              StateError('Init del worker ONNX falló: ${msg.message}'));
        }
      } else if (msg is _RunResponse) {
        if (msg.error != null) {
          _pending.fail(msg.id, StateError(msg.error!));
        } else {
          _pending.complete(msg.id, msg.outputAddresses!);
        }
      }
    });

    // Si el isolate muere inesperadamente, no dejamos peticiones colgadas.
    final onExit = ReceivePort()
      ..listen((_) {
        _pending.failAll(StateError('El worker de inferencia terminó.'));
        if (!ready.isCompleted) {
          ready.completeError(StateError(
              'El worker de inferencia terminó durante la inicialización.'));
        }
      });
    _onExit = onExit;

    try {
      _isolate = await Isolate.spawn(
        _ortRunWorkerEntry,
        _RunnerInit(fromWorker.sendPort, sessionAddress),
        onExit: onExit.sendPort,
        errorsAreFatal: true,
        debugName: 'onnx-run',
      );
      _toWorker = await ready.future.timeout(initTimeout);
      _log.info('Worker de inferencia ONNX listo.');
    } catch (e) {
      onExit.close();
      _onExit = null;
      _fromWorker?.close();
      _isolate?.kill(priority: Isolate.immediate);
      _isolate = null;
      rethrow;
    }
  }

  /// Ejecuta la sesión en el worker. Recibe las **direcciones** de `runOptions`
  /// y de los tensores de entrada (creados en el principal) y devuelve las
  /// direcciones de los tensores de salida.
  Future<List<int?>> run(
    int runOptionsAddress,
    Map<String, int> inputAddresses, [
    List<String>? outputNames,
  ]) {
    if (_disposed || _toWorker == null) {
      return Future.error(StateError('OrtRunIsolate no disponible.'));
    }
    final completer = Completer<List<int?>>();
    final id = _pending.add(completer);
    _toWorker!
        .send(_RunRequest(id, runOptionsAddress, inputAddresses, outputNames));
    return completer.future;
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    try {
      _toWorker?.send(const _DisposeRequest());
    } catch (_) {/* el worker ya podría no existir */}
    _pending.failAll(StateError('OrtRunIsolate liberado.'));
    _fromWorker?.close();
    _onExit?.close();
    _onExit = null;
    _isolate?.kill(priority: Isolate.beforeNextEvent);
    _isolate = null;
  }
}

// ─── Código que corre DENTRO del worker isolate ──────────────────────────────

/// Punto de entrada del worker: recibe la dirección de la sesión (creada en el
/// principal) y atiende peticiones de `run` reconstruyendo los punteros por
/// dirección. No inicializa ONNX ni crea la sesión aquí.
void _ortRunWorkerEntry(_RunnerInit init) {
  final commands = ReceivePort();
  try {
    final session = OrtSession.fromAddress(init.sessionAddress);
    init.toMain.send(_Ready(commands.sendPort));

    commands.listen((msg) {
      if (msg is _RunRequest) {
        try {
          final runOptions = OrtRunOptions.fromAddress(msg.runOptionsAddress);
          final inputs = msg.inputAddresses.map(
              (k, v) => MapEntry(k, OrtValueTensor.fromAddress(v) as OrtValue));
          final outputs = session.run(runOptions, inputs, msg.outputNames);
          init.toMain.send(_RunResponse(
              msg.id, [for (final o in outputs) o?.address], null));
        } catch (e) {
          init.toMain.send(_RunResponse(msg.id, null, e.toString()));
        }
      } else if (msg is _DisposeRequest) {
        commands.close();
      }
    });
  } catch (e) {
    commands.close();
    init.toMain.send(_InitError(e.toString()));
  }
}
