// lib/services/pdf/ocr_service_web.dart
//
// Variante WEB del OCR: no soportada (google_mlkit no tiene web). La selecciona
// `ocr_service_factory.dart`. FUTURO: un motor OCR en WASM/WebGL.

import 'dart:typed_data';

import 'ocr_service.dart';

OcrService createOcrService() => WebOcrService();

class WebOcrService implements OcrService {
  @override
  bool get isSupported => false;

  @override
  Future<String> recognizePng(Uint8List pngBytes) async => '';
}
