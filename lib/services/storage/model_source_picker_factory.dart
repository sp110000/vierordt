// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/storage/model_source_picker_factory.dart
//
// Punto ÚNICO de selección del proveedor de ficheros por plataforma. Mismo
// patrón de imports condicionales que el resto de `services/`: la variante web
// importa `dart:js_interop` y la nativa `file_picker` con rutas de disco, y cada
// bundle arrastra solo la que puede ejecutar.
export 'model_source_picker_io.dart'
    if (dart.library.js_interop) 'model_source_picker_web.dart';
