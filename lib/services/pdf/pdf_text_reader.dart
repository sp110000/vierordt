// lib/services/pdf/pdf_text_reader.dart
//
// Responsabilidad ÚNICA: **lectura/extracción del texto embebido** de un PDF.
// Usa `syncfusion_flutter_pdf`, que es **Dart puro** (sin `dart:io`) y compila a
// web, así que la lectura es **agnóstica de plataforma**: una sola
// implementación sirve para nativo y web (a diferencia de OCR y rasterización,
// que sí son solo-nativas).

import 'dart:typed_data';

import 'package:syncfusion_flutter_pdf/pdf.dart';

abstract class PdfTextReader {
  /// Devuelve el texto embebido de cada página (el índice de la lista es la
  /// página, 0-based). Una página escaneada devolverá texto casi vacío.
  Future<List<String>> extractPerPage(Uint8List bytes);
}

PdfTextReader createPdfTextReader() => SyncfusionPdfTextReader();

class SyncfusionPdfTextReader implements PdfTextReader {
  @override
  Future<List<String>> extractPerPage(Uint8List bytes) async {
    final document = PdfDocument(inputBytes: bytes);
    try {
      final extractor = PdfTextExtractor(document);
      final pages = <String>[];
      for (int i = 0; i < document.pages.count; i++) {
        // Extrae con layout para intentar preservar columnas.
        pages.add(extractor.extractText(startPageIndex: i, endPageIndex: i));
      }
      return pages;
    } finally {
      document.dispose();
    }
  }
}
