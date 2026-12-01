// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/embedding/embedder_factory.dart
//
// Selección del motor de embeddings por plataforma, con imports condicionales
// (mismo patrón que motor y almacenamiento): en web se compila
// `embedder_factory_web.dart` (sin `onnxruntime`), y en el resto la variante
// nativa. `RagService` llama a `createEmbedder()` sin conocer la plataforma.
export 'embedder_factory_io.dart'
    if (dart.library.js_interop) 'embedder_factory_web.dart';
