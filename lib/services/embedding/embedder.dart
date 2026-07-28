// lib/services/embedding/embedder.dart
//
// Abstracción del motor de EMBEDDINGS semánticos, independiente de la
// plataforma. Dart puro (web-safe): es la costura que permite que `RagService`
// no dependa de `onnxruntime` (binding FFI nativo, que NO compila a web).
//
// Implementaciones (seleccionadas por `embedder_factory.dart`):
//   - `NativeEmbedder` (escritorio/móvil): envuelve `OnnxEmbedder` (MiniLM ONNX).
//   - `WebEmbedder` (navegador): sin ONNX; `isAvailable=false`, de modo que
//     `RagService` cae a recuperación léxica (FTS5/BM25), su fallback ya existente.
abstract class Embedder {
  /// Inicializa el motor (carga el modelo). No lanza: si falla, `isAvailable`
  /// queda en `false` y el RAG usa el fallback léxico.
  Future<void> init();

  /// ¿Está el motor semántico cargado y listo?
  bool get isAvailable;

  /// Dimensión del vector de embedding (384 para MiniLM).
  int get dimension;

  /// Genera un embedding semántico normalizado L2. Solo debe llamarse cuando
  /// [isAvailable] es `true`.
  Future<List<double>> encode(String text);

  /// Libera recursos.
  void dispose();
}
