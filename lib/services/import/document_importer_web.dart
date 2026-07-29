// lib/services/import/document_importer_web.dart
//
// Variante WEB del importador: NO soportada. La importación de PDF con OCR
// depende de `google_mlkit_text_recognition` (plugin solo-nativo, sin web). La
// selecciona `document_importer_factory.dart`.

import 'document_importer.dart';

DocumentImporter createDocumentImporter() => WebDocumentImporter();

class WebDocumentImporter implements DocumentImporter {
  @override
  bool get isSupported => false;

  @override
  Future<ImportedDocument?> pickAndExtract({
    void Function(String status)? onStatus,
  }) async =>
      throw UnsupportedError(
          'La importación de documentos PDF/OCR no está disponible en web.');

  @override
  Future<void> deleteStored(String? path) async {
    // No-op: no hay ficheros almacenados en web.
  }
}
