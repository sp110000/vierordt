// lib/services/pdf/pdf_rasterizer_web.dart
//
// Variante WEB del rasterizador: no soportada (solo se usa para el OCR, que en
// web tampoco está). La selecciona `pdf_rasterizer_factory.dart`.

import 'dart:typed_data';

import 'pdf_rasterizer.dart';

PdfRasterizer createPdfRasterizer() => WebPdfRasterizer();

class WebPdfRasterizer implements PdfRasterizer {
  @override
  bool get isSupported => false;

  @override
  Future<RasterizedPdf?> open(Uint8List bytes) async => null;
}
