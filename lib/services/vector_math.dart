// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/vector_math.dart
//
// Utilidades vectoriales para la rama semántica del RAG (embeddings ONNX).
// Dart puro (sin Flutter/Drift): testeable con `dart test`.

import 'dart:math';

/// Utilidades vectoriales.
class VectorMath {
  VectorMath._();

  /// Similitud de coseno entre [a] y [b]. Retorna 0 si las longitudes difieren
  /// (p. ej. un chunk sin embedding ONNX frente a una query de 384 dims) o si
  /// alguno de los vectores es nulo.
  static double cosineSimilarity(List<double> a, List<double> b) {
    if (a.length != b.length || a.isEmpty) return 0;
    double dot = 0, normA = 0, normB = 0;
    for (int i = 0; i < a.length; i++) {
      dot += a[i] * b[i];
      normA += a[i] * a[i];
      normB += b[i] * b[i];
    }
    final denom = sqrt(normA) * sqrt(normB);
    return denom == 0 ? 0 : dot / denom;
  }
}
