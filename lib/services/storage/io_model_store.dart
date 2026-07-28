// lib/services/storage/io_model_store.dart
//
// Implementación NATIVA de [ModelStore] (escritorio/móvil): ficheros en disco
// vía `dart:io` + `path_provider`, descarga reanudable con `ModelDownloader`.
// Única pieza del almacenamiento que importa `dart:io`; la selecciona
// `model_store_factory_io.dart`. La lógica se conserva verbatim desde el antiguo
// `ModelManager` (rutas de almacenamiento, umbral del 95 %, escritura atómica).

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../model_downloader.dart' show ModelDownloader;
import 'model_store.dart';

class IoModelStore implements ModelStore {
  final _log = Logger('IoModelStore');

  /// Descargadores activos por `fileName`, para poder abortarlos (cerrar el
  /// cliente) desde [cancelDownload].
  final Map<String, ModelDownloader> _downloaders = {};

  // TAREA 4c: Rutas de almacenamiento
  Future<String> _modelsDir() async {
    Directory? dir;
    // EN MODO DEBUG, USA UNA CARPETA PÚBLICA PARA FACILITAR LAS PRUEBAS
    if (kDebugMode) {
      _log.warning(
          'MODO DEBUG: Usando almacenamiento externo para modelos. NO USAR EN PRODUCCIÓN.');
      // SOLUCIÓN ROBUSTA Y MULTIPLATAFORMA:
      // getExternalStorageDirectory() es más fiable que getDownloadsDirectory() en móviles.
      // En iOS, apunta a un directorio accesible a través de la app "Archivos".
      // En Android, apunta al almacenamiento primario compartido.
      dir = await getExternalStorageDirectory();
    } else {
      // EN MODO RELEASE, USA LA CARPETA PRIVADA Y SEGURA
      dir = await getApplicationDocumentsDirectory();
    }

    if (dir != null) {
      final modelsPath =
          p.join(dir.path, 'VierordtModels'); // Nombre de carpeta claro
      await Directory(modelsPath).create(recursive: true);
      return modelsPath;
    }
    throw Exception("No se pudo obtener un directorio de almacenamiento.");
  }

  @override
  Future<String> locate(String fileName) async {
    final dir = await _modelsDir();
    return p.join(dir, fileName);
  }

  @override
  Future<bool> exists(String fileName, {required int minBytes}) async {
    final file = File(await locate(fileName));
    if (await file.exists()) {
      // Validación robusta contra crashes nativos por archivos incompletos.
      // Comparamos el tamaño real con un umbral razonable del tamaño esperado.
      final actualSizeInBytes = await file.length();
      return actualSizeInBytes > minBytes;
    }
    return false;
  }

  @override
  Future<int> sizeMb(String fileName) async {
    try {
      final f = File(await locate(fileName));
      if (await f.exists()) return (await f.length() / (1024 * 1024)).round();
    } catch (_) {/* ignorar */}
    return -1;
  }

  // TAREA 4d: Descarga de modelos (reanudable + verificación de checksum).
  @override
  Future<DownloadStatus> download(
    String fileName, {
    required String url,
    String? sha256,
    required bool Function() isCancelled,
    void Function(double progress, int received, int? total)? onProgress,
  }) async {
    final downloader = ModelDownloader();
    _downloaders[fileName] = downloader;
    try {
      final target = File(await locate(fileName));
      return await downloader.download(
        url: url,
        target: target,
        expectedSha256: sha256,
        isCancelled: isCancelled,
        onProgress: onProgress,
      );
    } finally {
      downloader.close();
      _downloaders.remove(fileName);
    }
  }

  @override
  void cancelDownload(String fileName) {
    // Cerrar el cliente aborta el stream si está bloqueado en red.
    _downloaders[fileName]?.close();
    // Se CONSERVA el fichero .part para permitir reanudar la descarga después.
  }

  @override
  Future<void> delete(String fileName) async {
    final path = await locate(fileName);
    final file = File(path);
    if (await file.exists()) await file.delete();
    // Elimina también cualquier descarga parcial pendiente de reanudar.
    final partFile = File('$path.part');
    if (await partFile.exists()) await partFile.delete();
  }
}
