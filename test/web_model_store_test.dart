// Pruebas del esqueleto WebModelStore. Dart puro (`dart test`): importa solo la
// interfaz y el store web, sin arrastrar `dart:io`.
//
// Verifican el contrato del paso 3 (costura de almacenamiento):
//  1. WebModelStore implementa ModelStore.
//  2. Como esqueleto, las consultas de presencia responden "no hay modelo" (para
//     que el escaneo inicial no falle en web) y las operaciones que requieren
//     almacenamiento real (locate/download) fallan con UnimplementedError claro.

import 'package:test/test.dart';
import 'package:dropgguf/services/storage/model_store.dart';
import 'package:dropgguf/services/storage/web_model_store.dart';

void main() {
  group('WebModelStore (esqueleto de almacenamiento)', () {
    final store = WebModelStore();

    test('implementa la interfaz ModelStore', () {
      expect(store, isA<ModelStore>());
    });

    test('exists → false (aún no hay modelos en web)', () async {
      expect(await store.exists('general.gguf', minBytes: 1), isFalse);
    });

    test('sizeMb → -1 (no disponible)', () async {
      expect(await store.sizeMb('general.gguf'), -1);
    });

    test('locate falla con UnimplementedError', () async {
      await expectLater(
        store.locate('general.gguf'),
        throwsA(isA<UnimplementedError>()),
      );
    });

    test('download falla con UnimplementedError', () async {
      await expectLater(
        store.download('general.gguf',
            url: 'https://example/model.gguf', isCancelled: () => false),
        throwsA(isA<UnimplementedError>()),
      );
    });

    test('cancelDownload y delete son no-ops seguros', () async {
      store.cancelDownload('general.gguf');
      await store.delete('general.gguf');
    });
  });
}
