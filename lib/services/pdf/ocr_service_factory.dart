// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/pdf/ocr_service_factory.dart
//
// Selección del motor de OCR por plataforma (imports condicionales): nativo
// (google_mlkit) o web (no soportado). Provee `createOcrService()`.
export 'ocr_service_io.dart'
    if (dart.library.js_interop) 'ocr_service_web.dart';
