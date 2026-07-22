// lib/services/tfidf_embedder.dart
//
// Embedding TF-IDF de respaldo (fallback offline cuando ONNX no está disponible)
// y utilidades vectoriales. Dart puro (sin Flutter/Drift): testeable con `dart test`.

import 'dart:math';

/// Embedder TF-IDF ligero sobre un vocabulario médico fijo.
///
/// Nota: es un fallback tosco; los términos `IV`/`IM` están en mayúsculas y no
/// casan contra el texto en minúsculas (comportamiento histórico preservado).
class TfidfEmbedder {
  TfidfEmbedder._();

  /// Términos médicos que definen las dimensiones del vector.
  static const List<String> medTerms = [
    'trauma',
    'sepsis',
    'shock',
    'infarto',
    'hipertensión',
    'deshidratación',
    'malaria',
    'dengue',
    'parto',
    'antibiótico',
    'convulsión',
    'neumonía',
    'herida',
    'diarrea',
    'serpiente',
    'fiebre',
    'dolor',
    'sangrado',
    'pediatría',
    'emergencia',
    'diagnóstico',
    'tratamiento',
    'dosis',
    'medicamento',
    'síntoma',
    'signo',
    'manejo',
    'protocolo',
    'hospitalización',
    'urgente',
    'mg',
    'ml',
    'presión',
    'arterial',
    'oxígeno',
    'hidratación',
    'IV',
    'IM',
    'glucosa',
    'temperatura',
    'corazón',
    'pulmón',
    'riñón',
    'hígado',
    'cerebro',
    'niño',
  ];

  /// Número de dimensiones del vector (== número de términos).
  static int get dimensions => medTerms.length;

  /// Vector normalizado L2 con la frecuencia de cada término en [text].
  static List<double> embed(String text) {
    final lower = text.toLowerCase();
    final emb = medTerms.map((term) {
      final count = RegExp(term).allMatches(lower).length;
      return count.toDouble();
    }).toList();
    final norm = sqrt(emb.fold(0.0, (s, v) => s + v * v));
    if (norm == 0) return emb;
    return emb.map((v) => v / norm).toList();
  }
}

/// Utilidades vectoriales.
class VectorMath {
  VectorMath._();

  /// Similitud de coseno entre [a] y [b]. Retorna 0 si las longitudes difieren
  /// o si alguno de los vectores es nulo.
  static double cosineSimilarity(List<double> a, List<double> b) {
    if (a.length != b.length) return 0;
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
