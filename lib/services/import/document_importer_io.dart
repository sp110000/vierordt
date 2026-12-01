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

  /// Directorio propio de la app para los PDFs importados (crea si no existe).
  Future<String> _documentsStorageDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, 'VierordtDocs'));
    await dir.create(recursive: true);
    return dir.path;
  }
}
