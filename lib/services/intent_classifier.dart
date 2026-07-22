// lib/services/intent_classifier.dart
//
// Clasificador de intención/categoría médica por palabras clave.
//
// FUENTE ÚNICA de la taxonomía usada tanto para la intención de la consulta
// del usuario (selección de modelo + filtro RAG) como para la categoría de los
// fragmentos de conocimiento. Antes esta lógica estaba duplicada en AppState,
// PDFProcessor y DatabaseService con listas y órdenes distintos, lo que rompía
// la coherencia del filtro por categoría.
//
// Dart puro (sin dependencias de Flutter): testeable con `dart test`.

class IntentClassifier {
  IntentClassifier._();

  // Categorías canónicas (coinciden con `KnowledgeChunks.categoria`).
  static const String tratamiento = 'tratamiento';
  static const String diagnostico = 'diagnostico';
  static const String protocolo = 'protocolo';
  static const String general = 'general';

  /// Palabras clave por categoría. El orden de las entradas define la prioridad
  /// (la primera categoría con coincidencia gana). Los mapas de Dart conservan
  /// el orden de inserción.
  static const Map<String, List<String>> keywords = {
    tratamiento: [
      'dosis',
      'tratamiento',
      'medicamento',
      'antibiótico',
      'fármaco',
      'prescribir',
      'amoxicilina',
      'cloroquina',
      'artemeter',
      'sulfato de magnesio',
    ],
    diagnostico: [
      'diagnóstico',
      'diferencial',
      'qué puede tener',
      'síntomas',
      'etiología',
      'criterios',
      'signos de alarma',
    ],
    protocolo: [
      'protocolo',
      'guía',
      'manejo',
      'procedimiento',
      'algoritmo',
      'abcde',
      'bundle',
    ],
  };

  /// Devuelve la categoría de [text]:
  /// `'tratamiento'` | `'diagnostico'` | `'protocolo'` | `'general'`.
  static String classify(String text) {
    final t = text.toLowerCase();
    for (final entry in keywords.entries) {
      if (entry.value.any(t.contains)) return entry.key;
    }
    return general;
  }
}
