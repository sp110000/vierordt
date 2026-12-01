// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/engine/engine_factory.dart
//
// Punto ÚNICO de selección del motor de inferencia por plataforma.
//
// Usa **imports condicionales** de Dart (no `kIsWeb`): `kIsWeb` es una constante
// de *runtime*, así que ambas ramas tendrían que compilar en las dos
// plataformas —y el motor nativo importa `fllama`, que no compila en web—. Con
// imports condicionales, el bundle de web compila `engine_factory_web.dart` (que
// NO importa `fllama`) y el resto `engine_factory_io.dart`: cada plataforma solo
// arrastra el código que puede ejecutar.
//
// La app llama a `createInferenceEngine()` sin saber en qué plataforma corre y
// recibe un [InferenceEngine] cuya implementación concreta cambia sola.
//
// Selección: por defecto la variante nativa (`_io`); si `dart:js_interop` está
// disponible (Flutter web), la variante web (`_web`).
export 'engine_factory_io.dart'
    if (dart.library.js_interop) 'engine_factory_web.dart';
