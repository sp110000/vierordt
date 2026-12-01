// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/diagnostico/diagnostico_navegador.dart
//
// Diagnóstico del almacenamiento del navegador (solo web). En nativo no hay
// nada que diagnosticar: `disponible` es false.
export 'diagnostico_navegador_io.dart'
    if (dart.library.js_interop) 'diagnostico_navegador_web.dart';
