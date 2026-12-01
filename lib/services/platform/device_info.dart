// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/platform/device_info.dart
//
// Perfil del dispositivo (plataforma + RAM total) para recomendar modelo.
// Seleccionado por plataforma con imports condicionales, como `file_ops.dart`.
export 'device_info_io.dart'
    if (dart.library.js_interop) 'device_info_web.dart';
