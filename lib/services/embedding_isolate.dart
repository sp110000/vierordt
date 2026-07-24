// lib/services/embedding_isolate.dart
//
// Worker isolate para la generación de embeddings ONNX (Fase 4E · rendimiento).
//
// Motivación: `OnnxEmbedder.encode()` ejecuta `OrtSession.run()`, una llamada
// **síncrona** que corre en el isolate que la invoca. Al indexar un PDF se llama
// una vez por fragmento (decenas/cientos de veces seguidas) → cada `run()`
// bloquea el hilo de UI y provoca *jank*. Mover la inferencia a un **isolate
// dedicado** libera el hilo principal y mantiene la UI fluida.
//
// Restricción real de ONNX: `OrtSession`/`OrtEnv` son recursos nativos ligados
// al isolate que los crea; **no se pueden compartir** con `compute()`. Por eso
// se usa un worker **persistente** que carga el modelo UNA vez y atiende
// peticiones por puertos (no un `compute` por llamada, que recargaría el modelo).
//
// Los bytes del modelo se cargan en el isolate principal (rootBundle) y se
// transfieren SIN copia con `TransferableTypedData` (importante en móviles con
// poca RAM). El worker NO usa canales de plataforma (no toca assets), así que no
// necesita `BackgroundIsolateBinaryMessenger`.

import 'dart:async';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:logging/logging.dart';
import 'package:onnxruntime/onnxruntime.dart';

import 'pending_requests.dart';
import 'unigram_tokenizer.dart';

// ─── Mensajes del protocolo (deben ser "sendables" entre isolates) ───────────

class _InitPayload {
  final SendPort toMain;
  final TransferableTypedData model;
  final Map<String, dynamic> tokenizerData;
  final int embeddingDim;
  const _InitPayload(
      this.toMain, this.model, this.tokenizerData, this.embeddingDim);
}

class _Ready {
  final SendPort toWorker;
  const _Ready(this.toWorker);
}

class _InitError {
  final String message;
  const _InitError(this.message);
}

class _EncodeRequest {
  final int id;
  final String text;
  const _EncodeRequest(this.id, this.text);
}

class _EncodeResponse {
  final int id;
  final List<double>? vector;
  final String? error;
  const _EncodeResponse(this.id, this.vector, this.error);
}

class _DisposeRequest {
  const _DisposeRequest();
}

/// Proxy en el isolate principal: arranca el worker, enruta `encode()` y expone
/// una API idéntica a la del embebedor en-hilo.
class IsolateEmbedder {
  IsolateEmbedder._();

  final _log = Logger('IsolateEmbedder');
  Isolate? _isolate;
  SendPort? _toWorker;
  ReceivePort? _fromWorker;
  ReceivePort? _onExit;
  final PendingRequests<List<double>> _pending = PendingRequests();
  bool _disposed = false;

  /// Arranca el worker y espera a que el modelo esté cargado. Lanza si el worker
  /// no llega a `Ready` dentro de [initTimeout] o si su init falla (el llamador
  /// decide el *fallback* al camino en-hilo).
  static Future<IsolateEmbedder> start({
    required Uint8List modelBytes,
    required Map<String, dynamic> tokenizerData,
    required int embeddingDim,
    Duration initTimeout = const Duration(seconds: 20),
  }) async {
    final e = IsolateEmbedder._();
    await e._spawn(modelBytes, tokenizerData, embeddingDim, initTimeout);
    return e;
  }

  Future<void> _spawn(
    Uint8List modelBytes,
    Map<String, dynamic> tokenizerData,
    int embeddingDim,
    Duration initTimeout,
  ) async {
    final fromWorker = ReceivePort();
    _fromWorker = fromWorker;
    final ready = Completer<SendPort>();

    fromWorker.listen((msg) {
      if (msg is _Ready) {
        if (!ready.isCompleted) ready.complete(msg.toWorker);
      } else if (msg is _InitError) {
        if (!ready.isCompleted) {
          ready.completeError(StateError('Init del worker ONNX falló: '
              '${msg.message}'));
        }
      } else if (msg is _EncodeResponse) {
        if (msg.error != null) {
          _pending.fail(msg.id, StateError(msg.error!));
        } else {
          _pending.complete(msg.id, msg.vector!);
        }
      }
    });

    // Si el isolate muere inesperadamente, no dejamos peticiones colgadas.
    final onExit = ReceivePort()
      ..listen((_) {
        _pending.failAll(StateError('El worker de embeddings terminó.'));
        if (!ready.isCompleted) {
          ready.completeError(StateError('El worker de embeddings terminó '
              'durante la inicialización.'));
        }
      });
    _onExit = onExit;

    // Transferencia sin copia de los ~MB del modelo (crítico en móviles).
    final transfer = TransferableTypedData.fromList([modelBytes]);
    final payload =
        _InitPayload(fromWorker.sendPort, transfer, tokenizerData, embeddingDim);

    try {
      _isolate = await Isolate.spawn(
        _embeddingWorkerEntry,
        payload,
        onExit: onExit.sendPort,
        errorsAreFatal: true,
        debugName: 'onnx-embedder',
      );
      _toWorker = await ready.future.timeout(initTimeout);
      _log.info('Worker de embeddings ONNX listo.');
    } catch (e) {
      // Limpieza si el arranque falla: el llamador hará fallback en-hilo.
      onExit.close();
      _onExit = null;
      _fromWorker?.close();
      _isolate?.kill(priority: Isolate.immediate);
      _isolate = null;
      rethrow;
    }
  }

  /// Genera el embedding de [text] en el worker (no bloquea el hilo de UI).
  Future<List<double>> encode(String text) {
    if (_disposed || _toWorker == null) {
      return Future.error(StateError('IsolateEmbedder no disponible.'));
    }
    final completer = Completer<List<double>>();
    final id = _pending.add(completer);
    _toWorker!.send(_EncodeRequest(id, text));
    return completer.future;
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    try {
      _toWorker?.send(const _DisposeRequest());
    } catch (_) {/* el worker ya podría no existir */}
    _pending.failAll(StateError('IsolateEmbedder liberado.'));
    _fromWorker?.close();
    _onExit?.close();
    _onExit = null;
    _isolate?.kill(priority: Isolate.beforeNextEvent);
    _isolate = null;
  }
}

// ─── Código que corre DENTRO del worker isolate ──────────────────────────────

/// Punto de entrada del worker: inicializa ONNX + tokenizer y atiende
/// peticiones de `encode` hasta recibir `_DisposeRequest`.
void _embeddingWorkerEntry(_InitPayload init) {
  OrtSession? session;
  final commands = ReceivePort();
  try {
    OrtEnv.instance.init();
    final bytes = init.model.materialize().asUint8List();

    final options = OrtSessionOptions()
      ..setInterOpNumThreads(1)
      ..setIntraOpNumThreads(2)
      ..setSessionGraphOptimizationLevel(GraphOptimizationLevel.ortEnableAll);
    session = OrtSession.fromBuffer(bytes, options);

    final d = init.tokenizerData;
    final tokenizer = UnigramTokenizer(
      pieces: d['pieces'] as List,
      unkId: (d['unk_id'] as num).toInt(),
      bosId: (d['bos_id'] as num).toInt(),
      eosId: (d['eos_id'] as num).toInt(),
      padId: (d['pad_id'] as num).toInt(),
      unkScore: (d['unk_score'] as num).toDouble(),
      maxLength: (d['max_length'] as num).toInt(),
    );

    // Avisar que estamos listos y por dónde recibir peticiones.
    init.toMain.send(_Ready(commands.sendPort));

    final activeSession = session;
    commands.listen((msg) {
      if (msg is _EncodeRequest) {
        try {
          final vec = _encodeInWorker(
              activeSession, tokenizer, msg.text, init.embeddingDim);
          init.toMain.send(_EncodeResponse(msg.id, vec, null));
        } catch (e) {
          init.toMain.send(_EncodeResponse(msg.id, null, e.toString()));
        }
      } else if (msg is _DisposeRequest) {
        activeSession.release();
        commands.close();
      }
    });
  } catch (e) {
    session?.release();
    commands.close();
    init.toMain.send(_InitError(e.toString()));
  }
}

/// Inferencia de un texto dentro del worker. Réplica exacta de
/// `OnnxEmbedder.encode` (mean pooling enmascarado + L2), con liberación
/// garantizada de los recursos nativos por llamada.
List<double> _encodeInWorker(
  OrtSession session,
  UnigramTokenizer tokenizer,
  String text,
  int embeddingDim,
) {
  final encoded = tokenizer.encode(text);
  final inputIds = encoded['input_ids']!;
  final attentionMask = encoded['attention_mask']!;
  final tokenTypeIds = encoded['token_type_ids']!;
  final seqLen = inputIds.length;

  final inputIdsTensor = OrtValueTensor.createTensorWithDataList(
      Int64List.fromList(inputIds), [1, seqLen]);
  final attMaskTensor = OrtValueTensor.createTensorWithDataList(
      Int64List.fromList(attentionMask), [1, seqLen]);
  final tokenTypeTensor = OrtValueTensor.createTensorWithDataList(
      Int64List.fromList(tokenTypeIds), [1, seqLen]);

  final runOptions = OrtRunOptions();
  List<OrtValue?>? outputs;
  try {
    outputs = session.run(runOptions, {
      'input_ids': inputIdsTensor,
      'attention_mask': attMaskTensor,
      'token_type_ids': tokenTypeTensor,
    });

    final lastHiddenState = outputs[0]?.value as List?;
    if (lastHiddenState == null) {
      throw StateError('ONNX no retornó last_hidden_state');
    }
    final hiddenBatch = lastHiddenState[0] as List; // [seqLen][dim]

    final embedding = List.filled(embeddingDim, 0.0);
    int validTokens = 0;
    for (int i = 0; i < seqLen; i++) {
      if (attentionMask[i] == 1) {
        final tokenVec = hiddenBatch[i] as List;
        for (int dd = 0; dd < embeddingDim; dd++) {
          embedding[dd] += (tokenVec[dd] as num).toDouble();
        }
        validTokens++;
      }
    }
    if (validTokens == 0) return List.filled(embeddingDim, 0.0);
    for (int dd = 0; dd < embeddingDim; dd++) {
      embedding[dd] /= validTokens;
    }

    // Normalización L2.
    double norm = 0.0;
    for (final v in embedding) {
      norm += v * v;
    }
    norm = math.sqrt(norm);
    if (norm < 1e-9) return List.filled(embeddingDim, 0.0);
    return [for (final v in embedding) v / norm];
  } finally {
    inputIdsTensor.release();
    attMaskTensor.release();
    tokenTypeTensor.release();
    runOptions.release();
    if (outputs != null) {
      for (final o in outputs) {
        o?.release();
      }
    }
  }
}
