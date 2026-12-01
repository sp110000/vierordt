// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// Extracción con syncfusion (Dart puro). La usa el lector nativo dentro de un
// isolate y el web como respaldo si pdf.js no está.

import 'dart:typed_data';

import 'package:syncfusion_flutter_pdf/pdf.dart';

List<String> extraerConSyncfusion(Uint8List bytes) {
  final document = PdfDocument(inputBytes: bytes);
  try {
    final extractor = PdfTextExtractor(document);
    return [
      for (int i = 0; i < document.pages.count; i++)
        extractor.extractText(startPageIndex: i, endPageIndex: i),
    ];
  } finally {
    document.dispose();
  }
}
