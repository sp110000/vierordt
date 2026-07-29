// lib/services/import/document_importer_factory.dart
//
// Selección del importador de documentos por plataforma (imports condicionales):
// nativo (file_picker + pdf_processor/OCR) o web (no soportado). Provee
// `createDocumentImporter()`.
export 'document_importer_io.dart'
    if (dart.library.js_interop) 'document_importer_web.dart';
