// lib/services/embedding/embedder_factory_web.dart
//
// Variante WEB del selector de embeddings. La elige `embedder_factory.dart`
// cuando `dart:js_interop` está disponible (Flutter web). No importa `onnxruntime`.

import 'embedder.dart';
import 'web_embedder.dart';

/// Motor de embeddings web: multilingual-e5-small (GGUF) en wllama.
Embedder createEmbedder() => WebEmbedder();
