// lib/services/embedding/embedder_factory_io.dart
//
// Variante NATIVA del selector de embeddings. La elige `embedder_factory.dart`
// cuando `dart:js_interop` NO está disponible.

import 'embedder.dart';
import 'gguf_embedder.dart';

/// Motor de embeddings nativo: multilingual-e5-small (GGUF) en llama.cpp.
Embedder createEmbedder() => GgufEmbedder();
