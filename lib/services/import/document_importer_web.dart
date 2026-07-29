// lib/services/import/document_importer_web.dart
//
// Variante WEB del importador. **Funcional** para PDFs con texto: `file_picker`
// entrega los bytes en el navegador y `PDFProcessor.processBytes` extrae el texto
// con syncfusion (Dart puro). El **OCR** de páginas escaneadas NO está en web
// (google_mlkit es solo-nativo): un PDF escaneado devolverá un error claro de
// "no se pudo extraer texto". No hay almacenamiento en disco: el documento se
// indexa en la DB pero sin fichero físico (ruta sintética `web://`).

import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import '../pdf_processor.dart';
import 'document_importer.dart';

DocumentImporter createDocumentImporter() => WebDocumentImporter();

class WebDocumentImporter implements DocumentImporter {
  @override
  bool get isSupported => true;

  @override
  Future<ImportedDocument?> pickAndExtract({
    void Function(String status)? onStatus,
  }) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      withData: true, // en web necesitamos los bytes (no hay ruta de disco)
    );
    if (result == null || result.files.single.bytes == null) {
      return null; // cancelado
    }

    final file = result.files.single;
    final Uint8List bytes = file.bytes!;
    onStatus?.call('Extrayendo texto del documento…');
    final processing = await PDFProcessor.processBytes(bytes, file.name);

    return ImportedDocument(
      fileName: file.name,
      storagePath: 'web://${file.name}', // sin fichero en disco en web
      sizeKb: (bytes.length / 1024).round(),
      chunks: processing.chunks,
      hasError: processing.hasError,
      errorMessage: processing.errorMessage,
    );
  }

  @override
  Future<void> deleteStored(String? path) async {
    // No-op: no hay ficheros almacenados en web.
  }
}
