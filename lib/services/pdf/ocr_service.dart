// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/pdf/ocr_service.dart
//
// Responsabilidad ÚNICA: **OCR** (reconocimiento óptico de caracteres) de una
// imagen. Interfaz web-safe; la implementación se selecciona por plataforma
// (`ocr_service_factory.dart`): nativa (google_mlkit) o web (no soportada, el
// OCR on-device del navegador queda fuera del alcance).

import 'dart:typed_data';

abstract class OcrService {
  /// ¿Hay motor de OCR en esta plataforma?
  bool get isSupported;

  /// Reconoce el texto de una imagen PNG. Devuelve cadena vacía si no hay OCR
  /// disponible o si el reconocimiento falla (nunca lanza).
  Future<String> recognizePng(Uint8List pngBytes);
}
