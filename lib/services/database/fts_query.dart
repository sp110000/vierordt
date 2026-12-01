// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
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
/// Sin esta sanitización, una consulta habitual —por ejemplo terminada
/// en `?`, o con `:`— provoca `SqliteException: fts5: syntax error`, que rompía
/// la recuperación RAG de forma silenciosa.
///
/// Devuelve cadena vacía si no hay términos utilizables.
String buildFtsMatchQuery(String query) {
  return informativeTerms(query)
      .map((term) => '"${term.replaceAll('"', '""')}"')
      .join(' OR ');
}

/// Términos con contenido de [query]: sin signos de puntuación en los bordes,
/// en minúsculas, sin duplicados y sin palabras vacías (español e inglés) ni
/// términos de menos de 3 letras. Con `OR`, una palabra vacía como «que» o «de»
/// casaba con cualquier documento y metía un PDF ajeno en una pregunta que no
/// tenía nada que ver.
List<String> informativeTerms(String query) {
  final seen = <String>{};
  final out = <String>[];
  for (final raw in query.toLowerCase().split(RegExp(r'\s+'))) {
    final t = raw.replaceAll(
        RegExp(r'^[^\p{L}\p{N}]+|[^\p{L}\p{N}]+$', unicode: true), '');
    if (t.length < 3 || stopWords.contains(t) || !seen.add(t)) continue;
    out.add(t);
  }
  return out;
}

/// Cuántos términos de [terms] aparecen en [text] (sin distinguir mayúsculas
/// ni tildes).
int countTermHits(String text, List<String> terms) {
  final hay = foldAccents(text.toLowerCase());
  return terms.where((t) => hay.contains(foldAccents(t))).length;
}

/// Mínimo de términos informativos que un fragmento debe contener para ser
/// relevante: 1 si la pregunta tiene 1–2, 2 si tiene más.
int minTermHits(int nTerms) => nTerms <= 2 ? 1 : 2;

String foldAccents(String s) => s
    .replaceAll(RegExp('[áàäâ]'), 'a')
    .replaceAll(RegExp('[éèëê]'), 'e')
    .replaceAll(RegExp('[íìïî]'), 'i')
    .replaceAll(RegExp('[óòöô]'), 'o')
    .replaceAll(RegExp('[úùüû]'), 'u');

/// Palabras vacías (español e inglés) de 3 letras o más.
const Set<String> stopWords = {
  // español
  'que', 'qué', 'los', 'las', 'del', 'por', 'para', 'con', 'una', 'uno',
  'unos', 'unas', 'como', 'cómo', 'más', 'mas', 'pero', 'sus', 'este', 'esta',
  'esto', 'estos', 'estas', 'ese', 'esa', 'eso', 'esos', 'esas', 'aquel',
  'son', 'ser', 'fue', 'era', 'han', 'hay', 'muy', 'sin', 'sobre', 'entre',
  'cual', 'cuál', 'cuales', 'cuáles', 'quien', 'quién', 'donde', 'dónde',
  'cuando', 'cuándo', 'cuanto', 'cuánto', 'porque', 'también', 'todo', 'toda',
  'todos', 'todas', 'algo', 'nos', 'les', 'mis', 'tus', 'mi', 'puede',
  'pueden', 'puedes', 'tiene', 'tienen', 'tengo', 'hace', 'hacer', 'dime',
  'dame', 'explica', 'explícame', 'sabes', 'quiero', 'necesito', 'favor',
  'hola', 'gracias', 'ahora', 'así', 'asi', 'bien', 'cosa', 'cosas', 'está',
  'están', 'estoy', 'eres', 'soy', 'tan', 'ella', 'ellos', 'usted',
  'según', 'segun', 'desde', 'hasta', 'hacia', 'contra', 'durante', 'otro',
  'otra', 'otros', 'otras', 'mismo', 'misma', 'cada', 'solo', 'sólo',
  // inglés
  'the', 'and', 'for', 'are', 'was', 'were', 'what', 'which', 'who', 'how',
  'why', 'when', 'where', 'with', 'this', 'that', 'these', 'those', 'from',
  'about', 'can', 'you', 'your', 'have', 'has', 'does', 'did', 'not', 'but',
  'all', 'any', 'tell', 'please', 'into', 'there', 'their', 'they', 'its',
};
