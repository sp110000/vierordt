// lib/services/embedding/native_embedder.dart
//
// Implementación NATIVA de [Embedder] (escritorio/móvil): envuelve el
// `OnnxEmbedder` existente (MiniLM ONNX vía onnxruntime FFI). Es la única pieza
// del embedding que arrastra `onnxruntime`; la selecciona
// `embedder_factory_io.dart`. En web se usa `WebEmbedder`.

import '../onnx_embedder.dart';
import 'embedder.dart';

class NativeEmbedder implements Embedder {
  OnnxEmbedder? _embedder;

  @override
  Future<void> init() async {
    _embedder = await OnnxEmbedder.create();
  }

  @override
  bool get isAvailable => _embedder?.isAvailable ?? false;

  @override
  int get dimension => OnnxEmbedder.embeddingDim;

  @override
  Future<List<double>> encode(String text) =>
      OnnxEmbedder.instance.encode(text);

  @override
  void dispose() => _embedder?.dispose();
}
