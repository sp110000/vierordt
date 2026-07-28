// lib/services/embedding/embedder_factory_web.dart
//
// Variante WEB del selector de embeddings. La elige `embedder_factory.dart`
// cuando `dart:js_interop` está disponible (Flutter web). No importa `onnxruntime`.

import 'embedder.dart';
import 'web_embedder.dart';

/// Crea el motor de embeddings para Flutter web: sin ONNX (RAG cae a FTS/BM25).
Embedder createEmbedder() => WebEmbedder();
