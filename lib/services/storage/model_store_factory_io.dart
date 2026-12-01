// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/storage/model_store_factory_io.dart
//
// Variante NATIVA del selector de almacén. La elige `model_store_factory.dart`
// cuando `dart:js_interop` NO está disponible.

import 'io_model_store.dart';
import 'model_store.dart';

/// Crea el almacén de modelos para plataformas nativas: ficheros en disco.
ModelStore createModelStore() => IoModelStore();
