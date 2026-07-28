// lib/services/storage/web_model_store.dart
//
// Implementación de [ModelStore] para Flutter **WEB**. ESQUELETO no funcional.
//
// En el navegador no hay sistema de ficheros (`dart:io`). Una implementación
// real guardaría el GGUF en **IndexedDB** u **OPFS** (Origin Private File
// System), lo descargaría con `fetch`/streams a ese almacén, y entregaría al
// motor un handle/bytes en lugar de una ruta de disco. Un modelo de ~1 GB roza
// el techo de memoria del navegador, así que habría que medir con cuidado.
//
// Mientras tanto: las consultas de presencia responden "no hay modelo" (para que
// el escaneo inicial no falle) y las operaciones que requieren almacenamiento
// real lanzan [UnimplementedError] con un mensaje claro.

import 'model_store.dart';

class WebModelStore implements ModelStore {
  static const String _noImplementado =
      'El almacenamiento de modelos para web (IndexedDB/OPFS) todavía no está '
      'implementado. Ver lib/services/storage/web_model_store.dart.';

  @override
  Future<bool> exists(String fileName, {required int minBytes}) async => false;

  @override
  Future<int> sizeMb(String fileName) async => -1;

  @override
  Future<String> locate(String fileName) async =>
      throw UnimplementedError(_noImplementado);

  @override
  Future<DownloadStatus> download(
    String fileName, {
    required String url,
    String? sha256,
    required bool Function() isCancelled,
    void Function(double progress, int received, int? total)? onProgress,
  }) async =>
      throw UnimplementedError(_noImplementado);

  @override
  void cancelDownload(String fileName) {
    // No-op: no hay descarga nativa que abortar.
  }

  @override
  Future<void> delete(String fileName) async {
    // No-op: no hay nada almacenado todavía.
  }
}
