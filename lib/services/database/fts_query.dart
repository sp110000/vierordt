/// Utilidades de construcción de consultas para el índice FTS5.
library;

/// Construye una expresión `MATCH` **segura** para FTS5 a partir de texto libre.
///
/// Cada término se envuelve como una "frase" entrecomillada (escapando las
/// comillas internas duplicándolas), de modo que los caracteres con significado
/// especial en FTS5 (`:`, `*`, `"`, `(`, `)`, `^` y los operadores
/// `AND`/`OR`/`NOT`) se traten como texto literal. Los términos se combinan con
/// `AND` (deben aparecer todos), preservando la semántica previa.
///
/// Sin esta sanitización, una consulta clínica habitual —por ejemplo terminada
/// en `?`, o con `:`— provoca `SqliteException: fts5: syntax error`, que rompía
/// la recuperación RAG de forma silenciosa.
///
/// Devuelve cadena vacía si no hay términos utilizables.
String buildFtsMatchQuery(String query) {
  return query
      .split(RegExp(r'\s+'))
      .where((s) => s.isNotEmpty)
      .map((term) => '"${term.replaceAll('"', '""')}"')
      .join(' AND ');
}
