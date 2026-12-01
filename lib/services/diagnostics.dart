// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/diagnostics.dart
//
// Instrumentación de diagnóstico (memoria residente RSS y utilidades para el
// rastreo de crashes). Selecciona por plataforma la implementación: nativa
// (`diagnostics_io.dart`, con `dart:io`/`ProcessInfo`) o web (`diagnostics_web.dart`,
// sin RSS). Los llamadores importan solo este archivo: `logMemory(tag)` y
// `currentRssMb()`.
//
// Por defecto la variante nativa; si `dart:js_interop` está disponible (Flutter
// web), la variante web.
export 'diagnostics_io.dart'
    if (dart.library.js_interop) 'diagnostics_web.dart';
