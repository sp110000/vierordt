// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/import/document_importer_web.dart
//
// Variante WEB del importador. **Funcional** para PDFs con texto: `file_picker`
// entrega los bytes en el navegador y `PDFProcessor.processBytes` extrae el texto
// con syncfusion (Dart puro). Las páginas escaneadas pasan por OCR con
// tesseract.js (`web/ocr_glue.js`), que se carga solo cuando hace falta. No hay
// almacenamiento en disco: el documento se indexa en la DB pero sin fichero
// físico (ruta sintética `web://`).

import 'dart:typed_data';

import 'dart:convert';

import 'package:file_picker/file_picker.dart';

import '../pdf_processor.dart';
import '../code/code_chunker.dart';
import 'document_importer.dart';

DocumentImporter createDocumentImporter() => WebDocumentImporter();

class WebDocumentImporter implements DocumentImporter {
  @override
  bool get isSupported => true;

  @override
  Future<ImportedDocument?> pickAndExtract({
    void Function(String status)? onStatus,
  }) async {
    final result = await FilePicker.pickFiles(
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
    final processing =
        await PDFProcessor.processBytes(bytes, file.name, onStatus: onStatus);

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

  @override
  bool get supportsCodeFolders => false;

  @override
  Future<ImportedDocument?> pickCodeFiles({
    void Function(String status)? onStatus,
  }) async {
    final result =
        await FilePicker.pickFiles(allowMultiple: true, withData: true);
    if (result == null || result.files.isEmpty) return null;
    final ficheros = <String, String>{};
    for (final f in result.files) {
      final b = f.bytes;
      if (b == null || CodeChunker.languageOf(f.name) == null) continue;
      if (b.length > CodeChunker.maxFileBytes) continue;
      try {
        ficheros[f.name] = utf8.decode(b);
      } catch (_) {/* no es texto UTF-8 */}
    }
    final nombre = result.files.length == 1
        ? result.files.single.name
        : 'Código (${ficheros.length} ficheros)';
    return codeDocumentFrom(nombre, ficheros, onStatus: onStatus);
  }

  @override
  Future<ImportedDocument?> pickCodeFolder({
    void Function(String status)? onStatus,
  }) =>
      throw UnsupportedError('En el navegador, elige varios ficheros.');
}
