// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/import/document_importer_io.dart
//
// Variante NATIVA del importador (escritorio/móvil). Única pieza que arrastra
// `dart:io`, `file_picker` y `pdf_processor` (OCR con google_mlkit). Lógica
// movida verbatim desde `AppState.pickAndProcessDocument`. La selecciona
// `document_importer_factory.dart`.

import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../code/code_chunker.dart';
import '../code/proyectos.dart';
import '../pdf_processor.dart';
import 'document_importer.dart';

DocumentImporter createDocumentImporter() => IoDocumentImporter();

class IoDocumentImporter implements DocumentImporter {
  @override
  bool get isSupported => true;

  @override
  Future<ImportedDocument?> pickAndExtract({
    void Function(String status)? onStatus,
  }) async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (result == null || result.files.single.path == null) {
      return null; // cancelado por el usuario
    }

    onStatus?.call('Guardando documento…');
    final picked = File(result.files.single.path!);
    final fileName = result.files.single.name;

    // Copiar el PDF a almacenamiento propio de la app (persistente):
    // file_picker entrega un fichero en caché que puede desaparecer.
    final dir = await _documentsStorageDir();
    final storedFile =
        await picked.copy(p.join(dir, '${const Uuid().v4()}.pdf'));
    final sizeKb = (await storedFile.length() / 1024).round();

    onStatus?.call('Extrayendo texto del documento…');
    final processing = await PDFProcessor.processBytes(
        await storedFile.readAsBytes(), fileName,
        onStatus: onStatus);

    return ImportedDocument(
      fileName: fileName,
      storagePath: storedFile.path,
      sizeKb: sizeKb,
      chunks: processing.chunks,
      hasError: processing.hasError,
      errorMessage: processing.errorMessage,
    );
  }

  @override
  Future<void> deleteStored(String? path) async {
    if (path == null) return;
    try {
      final f = File(path);
      if (await f.exists()) await f.delete();
    } catch (_) {/* ignorar */}
  }

  @override
  bool get supportsCodeFolders =>
      Platform.isLinux || Platform.isWindows || Platform.isMacOS;

  @override
  Future<ImportedDocument?> pickCodeFiles({
    void Function(String status)? onStatus,
  }) async {
    final result = await FilePicker.pickFiles(allowMultiple: true);
    if (result == null || result.files.isEmpty) return null;
    onStatus?.call('Leyendo ${result.files.length} ficheros…');
    final ficheros = <String, String>{};
    for (final f in result.files) {
      final ruta = f.path;
      if (ruta == null || CodeChunker.languageOf(f.name) == null) continue;
      final file = File(ruta);
      if (await file.length() > CodeChunker.maxFileBytes) continue;
      try {
        ficheros[f.name] = await file.readAsString();
      } catch (_) {/* no es texto UTF-8: se salta */}
    }
    final nombre = result.files.length == 1
        ? result.files.single.name
        : 'Código (${ficheros.length} ficheros)';
    return codeDocumentFrom(nombre, ficheros, onStatus: onStatus);
  }

  @override
  Future<ImportedDocument?> pickCodeFolder({
    void Function(String status)? onStatus,
  }) async {
    final carpeta = await FilePicker.getDirectoryPath();
    if (carpeta == null) return null;
    onStatus?.call('Buscando código en la carpeta…');
    final ficheros = <String, String>{};
    await for (final e
        in Directory(carpeta).list(recursive: true, followLinks: false)) {
      if (e is! File) continue;
      final rel = p.relative(e.path, from: carpeta).replaceAll('\\', '/');
      if (CodeChunker.isIgnoredPath(rel)) continue;
      if (CodeChunker.languageOf(rel) == null) continue;
      if (await e.length() > CodeChunker.maxFileBytes) continue;
      try {
        ficheros[rel] = await e.readAsString();
      } catch (_) {/* no es texto UTF-8 */}
      if (ficheros.length % 50 == 0) {
        onStatus?.call('Leyendo código… ${ficheros.length} ficheros');
      }
      if (ficheros.length >= 3000) break; // tope de seguridad
    }
    // Registrar la carpeta: permite aplicar cambios a sus ficheros (con diff y
    // aprobación) desde el chat.
    await Proyectos.instance.registrar(Proyecto(p.basename(carpeta), carpeta));
    return codeDocumentFrom(p.basename(carpeta), ficheros, onStatus: onStatus);
  }

  /// Directorio propio de la app para los PDFs importados (crea si no existe).
  Future<String> _documentsStorageDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, 'VierordtDocs'));
    await dir.create(recursive: true);
    return dir.path;
  }
}
