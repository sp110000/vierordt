// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/pdf/ocr_service_web.dart
//
// Variante WEB del OCR: tesseract.js (WASM, vendorizado en web/tesseract/) en
// español e inglés, vía `web/ocr_glue.js`. Se carga la primera vez que hace
// falta (~13 MB del propio sitio); después funciona sin conexión.

import 'dart:js_interop';
import 'dart:typed_data';

import 'package:logging/logging.dart';

import 'ocr_glue_web.dart';
import 'ocr_service.dart';

OcrService createOcrService() => WebOcrService();

class WebOcrService implements OcrService {
  static final _log = Logger('WebOcrService');

  @override
  bool get isSupported => ocrGlue != null;

  @override
  Future<String> recognizePng(Uint8List pngBytes) async {
    final glue = ocrGlue;
    if (glue == null) return '';
    try {
      return (await glue.recognize(pngBytes.toJS).toDart).toDart;
    } catch (e) {
      _log.warning('OCR falló: $e');
      return '';
    }
  }
}
