// lib/services/embedding/web_embedder.dart
//
// Implementación de [Embedder] para Flutter **WEB**. Sin ONNX: `onnxruntime` es
// un binding FFI nativo que no compila a web, y no hay `onnxruntime-web` como
// paquete Flutter. `isAvailable` es `false`, así que `RagService` cae a su
// recuperación léxica (FTS5/BM25) — el RAG semántico queda deshabilitado en web.
//
// FUTURO: implementar embeddings en web con `onnxruntime-web` (WASM) vía
// `dart:js_interop`, análogo a `WebLlamaEngine`/wllama.

import 'embedder.dart';

class WebEmbedder implements Embedder {
  static const int _dimension = 384;

  @override
  Future<void> init() async {
    // No-op: sin motor semántico en web.
  }

  @override
  bool get isAvailable => false;

  @override
  int get dimension => _dimension;

  @override
  Future<List<double>> encode(String text) async => throw UnimplementedError(
      'Embeddings semánticos no disponibles en web; el RAG usa recuperación '
      'léxica (FTS5/BM25).');

  @override
  void dispose() {}
}
