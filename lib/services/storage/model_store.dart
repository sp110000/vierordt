// lib/services/storage/model_store.dart
//
// Abstracción del ALMACENAMIENTO de modelos (ficheros GGUF), independiente de la
// plataforma. Dart **puro** (sin `dart:io`): es la costura que permite que
// `ModelManager` no dependa del sistema de ficheros.
//
// Implementaciones (seleccionadas por `model_store_factory.dart`):
//   - `IoModelStore` (escritorio/móvil): ficheros en disco vía `dart:io` +
//     `path_provider`, descarga reanudable con `ModelDownloader`.
//   - `WebModelStore` (navegador): ESQUELETO. En web no hay sistema de ficheros;
//     el modelo viviría en IndexedDB/OPFS.
//
// Los tipos de resultado/error de descarga se definen aquí (y no en
// `model_downloader.dart`, que es `dart:io`) para que el lado web-safe pueda
// usarlos sin arrastrar el binding nativo. `model_downloader.dart` los reexporta
// por compatibilidad.

/// Resultado de una descarga que no lanzó excepción.
enum DownloadStatus { completed, cancelled }

/// Causa tipificada de un fallo de descarga.
enum DownloadErrorKind { network, checksum, io, notConfigured }

/// Excepción de descarga con causa clasificada para permitir un manejo robusto.
class DownloadException implements Exception {
  final DownloadErrorKind kind;
  final String message;
  DownloadException(this.kind, this.message);

  @override
  String toString() => 'DownloadException(${kind.name}): $message';
}

/// Almacén de modelos: localiza, descarga, mide y elimina ficheros de modelo
/// identificados por su [String] `fileName` (p. ej. `general.gguf`).
abstract class ModelStore {
  /// ¿Está presente el modelo [fileName] con un tamaño superior a [minBytes]?
  /// El umbral descarta descargas truncadas.
  Future<bool> exists(String fileName, {required int minBytes});

  /// Tamaño del modelo [fileName] en MB (o -1 si no existe/no accesible). Para
  /// diagnóstico.
  Future<int> sizeMb(String fileName);

  /// Localizador que el **motor de inferencia** consume para cargar [fileName]
  /// (una ruta de fichero en nativo). Lanza si la plataforma no lo soporta.
  Future<String> locate(String fileName);

  /// Descarga [url] al almacenamiento local para [fileName]. Reanudable y con
  /// verificación de checksum [sha256] (si se da). Invoca [onProgress] con
  /// (fracción 0..1, bytes recibidos, bytes totales|null). Se cancela
  /// cooperativamente cuando [isCancelled] devuelve `true` (conservando el
  /// parcial). Lanza [DownloadException] ante fallos de red/checksum/E-S.
  Future<DownloadStatus> download(
    String fileName, {
    required String url,
    String? sha256,
    required bool Function() isCancelled,
    void Function(double progress, int received, int? total)? onProgress,
  });

  /// Aborta de forma dura una descarga en curso de [fileName] (cierra el cliente
  /// si está bloqueado en red). Conserva el parcial para reanudar.
  void cancelDownload(String fileName);

  /// Elimina el modelo [fileName] y cualquier descarga parcial pendiente.
  Future<void> delete(String fileName);
}
