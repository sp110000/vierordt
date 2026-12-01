// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/code/ficheros_proyecto.dart
//
// Leer y escribir ficheros de un proyecto (solo escritorio nativo).
export 'ficheros_proyecto_io.dart'
    if (dart.library.js_interop) 'ficheros_proyecto_web.dart';
