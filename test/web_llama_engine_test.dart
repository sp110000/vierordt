// Pruebas del esqueleto WebLlamaEngine. Dart puro (`dart test`): importa solo la
// interfaz y el motor web, sin arrastrar `fllama` ni Flutter.
//
// Verifican dos cosas del paso 2 (costura multiplataforma):
//  1. WebLlamaEngine cumple el contrato `InferenceEngine` (es una segunda
//     implementación real de la interfaz, fuera de fllama).
//  2. Como esqueleto, falla de forma ruidosa y clara donde necesita un motor
//     (loadContext/complete → UnimplementedError) y sus operaciones de limpieza
//     (stop/releaseContext) son no-ops seguros e invocables sin condicionar.

import 'package:test/test.dart';
import 'package:vierordt/services/generation_coordinator.dart';
import 'package:vierordt/services/engine/web_llama_engine.dart';

void main() {
  group('WebLlamaEngine (esqueleto multiplataforma)', () {
    final engine = WebLlamaEngine();

    test('implementa la interfaz InferenceEngine', () {
      expect(engine, isA<InferenceEngine>());
    });

    test('loadContext falla con UnimplementedError (aún no implementado)',
        () async {
      await expectLater(
        engine.loadContext('modelo.gguf',
            nCtx: 2048, nThreads: 4, useMlock: false),
        throwsA(isA<UnimplementedError>()),
      );
    });

    test('complete falla con UnimplementedError', () async {
      await expectLater(
        engine.complete(1.0, 'hola'),
        throwsA(isA<UnimplementedError>()),
      );
    });

    test('stop y releaseContext son no-ops seguros', () async {
      // No deben lanzar: se pueden invocar en limpieza sin condicionar por
      // plataforma.
      await engine.stop(1.0);
      await engine.releaseContext(1.0);
    });
  });
}
