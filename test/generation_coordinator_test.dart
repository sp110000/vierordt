// Pruebas del GenerationCoordinator con un motor FALSO que modela el contrato
// nativo de fllama: complete() lanza "Context is busy" si el contexto ya está
// generando (FLlama.kt:243-244) y stop() aborta el bucle (LlamaContext
// .stopCompletion -> abortCompletion). Dart puro: `dart test`.

import 'dart:async';
import 'package:test/test.dart';
import 'package:vierordt/services/generation_coordinator.dart';

/// Motor falso fiel al contrato de llama.cpp/fllama.
class FakeEngine implements InferenceEngine {
  FakeEngine({this.streaming = false});

  /// Si es true, emite tokens incrementales por `onToken` (como el motor real
  /// con `emitRealtimeCompletion`).
  final bool streaming;

  final Map<double, bool> _predicting = {};
  final Map<double, bool> _abort = {};
  int busyErrors = 0;

  @override
  Future<String?> complete(double contextId, String prompt,
      {void Function(String token)? onToken}) async {
    if (_predicting[contextId] == true) {
      busyErrors++;
      throw Exception('Context is busy'); // contrato nativo
    }
    _predicting[contextId] = true;
    _abort[contextId] = false;
    var tokens = 0;
    for (var i = 0; i < 20; i++) {
      if (_abort[contextId] == true) break; // abortCompletion
      await Future<void>.delayed(Duration.zero); // 1 "token"
      tokens++;
      if (streaming) onToken?.call('t$i ');
    }
    _predicting[contextId] = false;
    return 'resp($prompt):$tokens';
  }

  @override
  Future<void> stop(double contextId) async {
    _abort[contextId] = true;
  }
}

/// Motor que **nunca resuelve** su `completion` (modela un modelo demasiado
/// pesado: la inferencia nativa queda paginando y jamás emite un token ni
/// retorna). `stop()` tampoco la desbloquea — como el `task.join()` nativo
/// sobre una completion colgada — para probar el peor caso.
class HangingEngine implements InferenceEngine {
  int stopCalls = 0;
  final Completer<String?> _never = Completer<String?>();

  @override
  Future<String?> complete(double contextId, String prompt,
      {void Function(String token)? onToken}) {
    return _never.future; // no emite tokens, no retorna nunca
  }

  @override
  Future<void> stop(double contextId) async {
    stopCalls++;
  }
}

/// Motor que emite un primer token y luego se cuelga (deja de emitir sin
/// terminar). Sirve para comprobar que el watchdog se **reinicia** con la
/// actividad y solo dispara tras el silencio posterior.
class StallAfterFirstEngine implements InferenceEngine {
  final Completer<String?> _never = Completer<String?>();

  @override
  Future<String?> complete(double contextId, String prompt,
      {void Function(String token)? onToken}) {
    onToken?.call('primer ');
    return _never.future;
  }

  @override
  Future<void> stop(double contextId) async {}
}

Future<void> pump([int n = 1]) async {
  for (var i = 0; i < n; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  group('GenerationCoordinator (nunca "context is busy")', () {
    test('sanity: el motor falso SÍ modela el busy si se le llama en paralelo',
        () async {
      final fake = FakeEngine();
      final f1 = fake.complete(1, 'a'); // ocupa el contexto
      await pump(1);
      await expectLater(fake.complete(1, 'b'), throwsException); // busy
      await f1;
      expect(fake.busyErrors, 1);
    });

    test('consultas consecutivas en el mismo contexto: 0 busy', () async {
      final fake = FakeEngine();
      final coord = GenerationCoordinator(fake);
      for (var i = 0; i < 5; i++) {
        final r = await coord.generate(1, 'q$i').first;
        expect(r, contains('q$i'));
      }
      expect(fake.busyErrors, 0);
    });

    test('cancelar a mitad y volver a preguntar de inmediato: 0 busy',
        () async {
      final fake = FakeEngine();
      final coord = GenerationCoordinator(fake);
      final sub = coord.generate(1, 'q1').listen((_) {}, onError: (_) {});
      await pump(3); // deja correr unos tokens
      await sub.cancel(); // -> onCancel -> stop
      final r2 = await coord.generate(1, 'q2').first; // contexto libre
      expect(r2, contains('q2'));
      expect(fake.busyErrors, 0);
    });

    test('estrés: 10x (cancelar a mitad + re-preguntar): 0 busy', () async {
      final fake = FakeEngine();
      final coord = GenerationCoordinator(fake);
      for (var i = 0; i < 10; i++) {
        final sub = coord.generate(1, 'q$i').listen((_) {}, onError: (_) {});
        await pump(2);
        await sub.cancel();
      }
      final rf = await coord.generate(1, 'final').first;
      expect(rf, contains('final'));
      expect(fake.busyErrors, 0);
    });

    test('múltiples contextos (modelos) concurrentes: independientes, 0 busy',
        () async {
      final fake = FakeEngine();
      final coord = GenerationCoordinator(fake);
      final results = await Future.wait([
        coord.generate(1, 'modeloA').first,
        coord.generate(2, 'modeloB').first,
        coord.generate(3, 'modeloC').first,
      ]);
      expect(results.length, 3);
      expect(results.every((r) => r.contains('modelo')), isTrue);
      expect(fake.busyErrors, 0);
    });

    test('cambio de modelo: cancelar A y arrancar B: 0 busy', () async {
      final fake = FakeEngine();
      final coord = GenerationCoordinator(fake);
      final subA = coord.generate(1, 'A').listen((_) {}, onError: (_) {});
      await pump(2);
      await subA.cancel();
      final rB = await coord.generate(2, 'B').first; // otro contexto
      expect(rB, contains('B'));
      expect(fake.busyErrors, 0);
    });

    test('streaming: emite tokens incrementales (no un único bloque)', () async {
      final fake = FakeEngine(streaming: true);
      final coord = GenerationCoordinator(fake);
      final chunks = <String>[];
      await coord.generate(1, 'q').forEach(chunks.add);
      expect(chunks.length, greaterThan(1)); // varios tokens
      expect(chunks.join().trim(), isNotEmpty);
      expect(fake.busyErrors, 0);
    });

    test('cancelar durante streaming: sin busy y la siguiente responde',
        () async {
      final fake = FakeEngine(streaming: true);
      final coord = GenerationCoordinator(fake);
      final sub = coord.generate(1, 'q1').listen((_) {}, onError: (_) {});
      await pump(3);
      await sub.cancel();
      final chunks = <String>[];
      await coord.generate(1, 'q2').forEach(chunks.add);
      expect(chunks, isNotEmpty);
      expect(fake.busyErrors, 0);
    });

    test('onStateChange refleja inicio/fin de generación', () async {
      final fake = FakeEngine();
      final states = <bool>[];
      final coord = GenerationCoordinator(fake,
          onStateChange: (_, generating) => states.add(generating));
      await coord.generate(1, 'q').first;
      await pump(2);
      expect(states.first, isTrue); // arrancó
      expect(states.last, isFalse); // terminó
    });
  });

  group('GenerationCoordinator (watchdog de inactividad)', () {
    test('generación colgada: el stream emite TimeoutException y se cierra',
        () async {
      final hang = HangingEngine();
      final coord = GenerationCoordinator(hang,
          inactivityTimeout: const Duration(milliseconds: 50));
      Object? error;
      var done = false;
      coord.generate(1, 'q').listen(
            (_) {},
            onError: (e) => error = e,
            onDone: () => done = true,
          );
      await Future<void>.delayed(const Duration(milliseconds: 150));
      expect(error, isA<TimeoutException>()); // no cuelga: recupera la UI
      expect(done, isTrue); // el stream se cerró (isLoading vuelve a false)
      expect(hang.stopCalls, 1); // intentó abortar el contexto
    });

    test('el watchdog libera el estado del contexto (onStateChange → false)',
        () async {
      // El watchdog debe COMPLETAR el ciclo de estado aunque la completion
      // nativa siga colgada: onStateChange emite true al arrancar y false al
      // abortar, dejando el contexto libre para futuras generaciones.
      final hang = HangingEngine();
      final states = <bool>[];
      final coord = GenerationCoordinator(hang,
          inactivityTimeout: const Duration(milliseconds: 50),
          onStateChange: (_, g) => states.add(g));
      coord.generate(1, 'q').listen((_) {}, onError: (_) {});
      await Future<void>.delayed(const Duration(milliseconds: 150));
      expect(states.first, isTrue); // arrancó
      expect(states.last, isFalse); // el watchdog liberó el estado
    });

    test('el watchdog se reinicia con actividad: solo dispara tras el silencio',
        () async {
      // Emite un token de inmediato (reinicia el watchdog) y luego se cuelga.
      // El error debe llegar por el silencio POSTERIOR, no antes de recibir el
      // primer token.
      final stall = StallAfterFirstEngine();
      final coord = GenerationCoordinator(stall,
          inactivityTimeout: const Duration(milliseconds: 60));
      final chunks = <String>[];
      Object? error;
      coord.generate(1, 'q').listen(
            chunks.add,
            onError: (e) => error = e,
          );
      await pump(2);
      expect(chunks, isNotEmpty); // recibió el primer token
      expect(error, isNull); // aún no ha saltado el watchdog
      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(error, isA<TimeoutException>()); // saltó tras el silencio
    });

    test('generación sana normal: el watchdog NUNCA dispara', () async {
      final fake = FakeEngine(streaming: true);
      final coord = GenerationCoordinator(fake,
          inactivityTimeout: const Duration(milliseconds: 100));
      final chunks = <String>[];
      Object? error;
      await coord.generate(1, 'q').forEach(chunks.add).catchError((e) {
        error = e;
      });
      expect(error, isNull);
      expect(chunks, isNotEmpty);
    });
  });
}
