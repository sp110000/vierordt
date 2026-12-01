// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/storage/model_store_factory.dart
//
// Selección del almacén de modelos por plataforma, con **imports condicionales**
// (mismo patrón que `engine/engine_factory.dart`): en web se compila
// `model_store_factory_web.dart` (sin `dart:io`), y en el resto la variante
// nativa. `ModelManager` llama a `createModelStore()` sin conocer la plataforma.
//
// Por defecto la variante nativa (`_io`); si `dart:js_interop` está disponible
// (Flutter web), la variante web (`_web`).
export 'model_store_factory_io.dart'
    if (dart.library.js_interop) 'model_store_factory_web.dart';
