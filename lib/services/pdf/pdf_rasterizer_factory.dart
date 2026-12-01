// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/pdf/pdf_rasterizer_factory.dart
//
// Selección del rasterizador de PDF por plataforma (imports condicionales):
// nativo (pdfx) o web (no soportado). Provee `createPdfRasterizer()`.
export 'pdf_rasterizer_io.dart'
    if (dart.library.js_interop) 'pdf_rasterizer_web.dart';
