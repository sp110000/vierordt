// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/storage/model_store_factory_web.dart
//
// Variante WEB del selector de almacén. La elige `model_store_factory.dart`
// cuando `dart:js_interop` está disponible (Flutter web). No importa `dart:io`.

import 'model_store.dart';
import 'web_model_store.dart';

/// Crea el almacén de modelos para Flutter web: IndexedDB/OPFS (esqueleto).
ModelStore createModelStore() => WebModelStore();
