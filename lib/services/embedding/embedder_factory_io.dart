// lib/services/embedding/embedder_factory_io.dart
//
// Variante NATIVA del selector de embeddings. La elige `embedder_factory.dart`
// cuando `dart:js_interop` NO está disponible.

import 'embedder.dart';
import 'native_embedder.dart';

/// Crea el motor de embeddings para plataformas nativas: MiniLM ONNX.
Embedder createEmbedder() => NativeEmbedder();
