/// Utilidades de construcción de consultas para el índice FTS5.
library;

/// Construye una expresión `MATCH` **segura** para FTS5 a partir de texto libre.
///
/// Cada término se envuelve como una "frase" entrecomillada (escapando las
/// comillas internas duplicándolas), de modo que los caracteres con significado
/// especial en FTS5 (`:`, `*`, `"`, `(`, `)`, `^` y los operadores
/// `AND`/`OR`/`NOT`) se traten como texto literal.
///
/// Los términos se combinan con **`OR`**: un chunk es candidato si contiene
/// **cualquiera** de las palabras. La relevancia la decide el ranking **BM25**
/// (`ORDER BY rank`), que pondera cada término por su rareza en el corpus (IDF),
/// por lo que las palabras informativas dominan y las vacías (`el`, `es`) apenas
/// influyen. Con `AND` (todas las palabras obligatorias) una pregunta de
/// especialidad multi-término no casaba con ningún chunk y la recuperación
/// devolvía vacío.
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
      .join(' OR ');
}
