// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/server/local_api_server.dart
//
// Servidor local compatible con OpenAI (solo escritorio nativo). En web no
// existe: la variante web no hace nada.
export 'local_api_server_io.dart'
    if (dart.library.js_interop) 'local_api_server_web.dart';
