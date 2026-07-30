// lib/services/rag_service.dart
//
// Pipeline RAG v1.3 — Embeddings ONNX (paraphrase-multilingual-MiniLM-L12-v2)
// con fallback transparente a TF-IDF si ONNX no está disponible.
//
// Cambios respecto a v1.2:
//   - La rama léxica usa FTS5/BM25 (sin vocabulario fijo); la semántica usa
//     OnnxEmbedder.encode() cuando ONNX está inicializado.
//   - retrieve() usa el embedder correcto según disponibilidad.
//   - database_service.dart NO fue modificado: sigue usando TF-IDF (46 dims)
//     para embeddings legacy ya almacenados. Los nuevos chunks insertados
//     con _useOnnx=true tendrán 384 dims.
//
// ⚠️ INCOMPATIBILIDAD DE DIMENSIONES:
//   Los chunks existentes en SQLite tienen embeddings de 46 dims (TF-IDF).
//   Los nuevos chunks con ONNX tendrán 384 dims.
//   cosine_similarity() verifica que a.length == b.length antes de operar,
//   retornando 0 si difieren → búsqueda mixta da resultados correctos
//   (los legacy simplemente puntúan 0 contra queries ONNX).
//
//   ESTRATEGIA RECOMENDADA: re-indexar al migrar (ver migrateEmbeddings()).

import '../models/knowledge_chunk.dart';
import 'package:logging/logging.dart';
import '../services/database_service.dart';
import 'embedding/embedder.dart';
import 'embedding/embedder_factory.dart';

/// Servicio encargado de la Recuperación Aumentada por Generación (RAG).
///
/// Gestiona la conversión de texto a vectores y la búsqueda de información
/// relevante en la base de datos de conocimiento local.
class RagService {
  /// Instancia única del servicio (Singleton).
  static final RagService instance = RagService._();
  RagService._();

  final _log = Logger('RagService');

  /// Motor de embeddings **seleccionado por plataforma** (`embedding/`):
  /// `NativeEmbedder` (MiniLM ONNX) en escritorio/móvil, `WebEmbedder` (sin ONNX)
  /// en web. Toda la generación de vectores pasa por esta interfaz.
  final Embedder _embedder = createEmbedder();

  /// Indica si el motor de embeddings semántico está cargado y listo.
  bool _onnxReady = false;

  // ─── Inicialización ─────────────────────────────────────────

  /// Llama a init() en AppState.init() después de DatabaseService.initialize().
  /// Intenta cargar el modelo ONNX desde los assets del sistema.
  Future<void> init() async {
    try {
      await _embedder.init();
      _onnxReady = _embedder.isAvailable;
      _log.info(_onnxReady
          ? 'Embedder semántico listo. Dim=${_embedder.dimension}'
          : 'Embedder semántico no disponible; recuperación léxica BM25 (FTS5).');
    } catch (e, stackTrace) {
      _onnxReady = false; // Fallback automático a recuperación léxica BM25
      _log.warning(
          'ONNX no disponible, usando recuperación léxica BM25 (FTS5).',
          e,
          stackTrace);
    }
  }

  /// Getter para consultar si el motor semántico de alta precisión está activo.
  bool get isOnnxActive => _onnxReady;

  // ─── Retrieve ───────────────────────────────────────────────

  /// Recupera los chunks más relevantes para una consulta.
  ///
  /// Implementa búsqueda híbrida:
  /// 1. Similitud semántica (Embeddings ONNX).
  /// 2. Coincidencia de palabras clave (TF-IDF en SQLite).
  /// Retorna una lista de [KnowledgeChunk] limitada por [topK].
  Future<List<KnowledgeChunk>> retrieve(
    String query, {
    int topK = 3,
    String? category,
  }) async {
    _log.info('[PIPE] retrieve query="$query" onnxReady=$_onnxReady '
        'topK=$topK category=$category');

    if (!_onnxReady) {
      // El método legacy de DB también debe ser actualizado para soportar categorías.
      // Por ahora, lo llamamos sin categoría.
      final r = await DatabaseService.instance
          .searchRelevantChunks(query, topK: topK, category: category);
      _log.info('[PIPE] retrieve (solo BM25 lexico, ONNX inactivo) -> '
          '${r.length} chunks: ${_shortIds(r)}');
      return r;
    }

    // Búsqueda Híbrida: Combinamos semántica y palabras clave
    final semanticResults =
        await _retrieveOnnx(query, topK: topK * 2, category: category);
    final keywordResults = await DatabaseService.instance
        .searchRelevantChunks(query, topK: topK * 2, category: category);
    _log.info('[PIPE] retrieve hibrido: semantico=${semanticResults.length} '
        'keyword=${keywordResults.length}');

    // --- INICIO DE LA MEJORA: Reciprocal Rank Fusion (RRF) ---
    final Map<String, double> rrfScores = {};
    const k = 60; // Constante de suavizado, valor común en la literatura.

    // Procesar resultados semánticos
    for (int i = 0; i < semanticResults.length; i++) {
      final chunkId = semanticResults[i].id;
      final rank = i + 1;
      rrfScores[chunkId] = (rrfScores[chunkId] ?? 0.0) + 1.0 / (k + rank);
    }

    // Procesar resultados de palabras clave
    for (int i = 0; i < keywordResults.length; i++) {
      final chunkId = keywordResults[i].id;
      final rank = i + 1;
      rrfScores[chunkId] = (rrfScores[chunkId] ?? 0.0) + 1.0 / (k + rank);
    }

    // Ordenar los chunks por su puntuación RRF combinada
    final sortedIds = rrfScores.keys.toList()
      ..sort((a, b) => rrfScores[b]!.compareTo(rrfScores[a]!));

    // Mapear los IDs ordenados de vuelta a los objetos KnowledgeChunk
    final allChunks = {
      ...{for (var v in semanticResults) v.id: v},
      ...{for (var v in keywordResults) v.id: v}
    };
    final finalResults = sortedIds.map((id) => allChunks[id]!).toList();
    // --- FIN DE LA MEJORA ---

    final out = finalResults.take(topK).toList();
    _log.info(
        '[PIPE] retrieve final -> ${out.length} chunks: ${_shortIds(out)}');
    return out;
  }

  /// IDs cortos para trazas (`[PIPE]`).
  static String _shortIds(List<KnowledgeChunk> chunks) => chunks
      .map((c) => c.id.length >= 8 ? c.id.substring(0, 8) : c.id)
      .toList()
      .toString();

  /// Realiza la búsqueda semántica pura usando el motor ONNX.
  ///
  /// Calcula la similitud de coseno contra todos los fragmentos en la BD.
  Future<List<KnowledgeChunk>> _retrieveOnnx(
    String query, {
    int topK = 3,
    String? category,
  }) async {
    // 1. Embedding semántico de la query
    final queryEmb = await _embedder.encode(query); // 384-dim vector

    // 2. OPTIMIZACIÓN: En lugar de cargar TODOS los chunks, usamos FTS5 como
    //    un primer filtro rápido para obtener un conjunto de candidatos.
    //    Esto reduce drásticamente la carga en memoria y los cálculos.
    //    Pedimos más candidatos (ej. 25) para asegurar que los semánticamente
    //    relevantes (pero con pocas palabras en común) no se queden fuera.
    final candidateChunks =
        await DatabaseService.instance.searchCandidateChunksFTS(
      query,
      limit: 25, // Un número razonable de candidatos a re-rankear
      category: category,
    );

    _log.info('[PIPE] onnx: queryDim=${queryEmb.length} '
        'candidatosFTS=${candidateChunks.length}');

    if (candidateChunks.isEmpty) {
      _log.info('[PIPE] onnx: FTS no encontró candidatos para la consulta.');
      return [];
    }

    // 3. Scoring con cosine similarity
    //    Los de 46 dims (TF-IDF legacy) quedan automáticamente con score=0
    //    porque DatabaseService.cosineSimilarity() retorna 0 si dims != iguales.
    final scored = candidateChunks
        .map((c) => MapEntry(
            c, DatabaseService.cosineSimilarity(queryEmb, c.embedding)))
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // Traza de los mejores candidatos: id, dimensión del embedding y score.
    // Revela mismatch de dimensiones (46 vs 384 -> score 0) o umbral alto.
    for (final e in scored.take(5)) {
      _log.fine(
          '[PIPE] onnx cand id=${e.key.id.length >= 8 ? e.key.id.substring(0, 8) : e.key.id} '
          'dim=${e.key.embedding.length} score=${e.value.toStringAsFixed(3)}');
    }

    final results = scored
        .take(topK)
        .where((e) => e.value > 0.25) // Umbral de similitud mínima
        .map((e) => e.key)
        .toList();

    _log.info(
        '[PIPE] onnx: ${results.length} chunk(s) superaron el umbral 0.25');
    if (results.isEmpty) {
      _log.warning('[RAG] Ningún chunk superó el umbral de similitud (0.25). '
          'La consulta puede ser demasiado genérica o el umbral muy alto.');
    }

    return results;
  }

  // ─── Encode público ──────────────────────────────────────────
  /// Genera embedding para un texto usando el motor activo.
  /// Usado por pdf_processor.dart al insertar nuevos chunks.
  Future<List<double>> encodeText(String text) async {
    if (_onnxReady) {
      return _embedder.encode(text);
    }
    // Sin ONNX no hay embedding semántico. Se almacena vacío: la recuperación
    // léxica (FTS5/BM25) ya cubre estos chunks, y `migrateEmbeddings` rellena el
    // vector 384-dim cuando el motor semántico se active. (Se elimina el antiguo
    // TF-IDF de vocabulario fijo, que devolvía ceros para términos no listados.)
    return const <double>[];
  }

  // ─── Migración ───────────────────────────────────────────────
  /// Re-indexa todos los chunks existentes con embeddings ONNX.
  /// Llamar una sola vez tras activar ONNX (desde SettingsScreen si quieres
  /// exponer el botón al usuario).
  ///
  /// Progreso: callback opcional con (processado, total).
  Future<void> migrateEmbeddings({
    void Function(int done, int total)? onProgress,
  }) async {
    if (!_onnxReady) {
      throw StateError('ONNX no disponible. No se puede migrar.');
    }

    final allChunks = await DatabaseService.instance.getAllChunks();
    final total = allChunks.length;

    for (int i = 0; i < allChunks.length; i++) {
      final chunk = allChunks[i];

      // Solo re-indexar si el embedding NO es de 384 dims (ya migrado)
      if (chunk.embedding.length == _embedder.dimension) {
        onProgress?.call(i + 1, total);
        continue;
      }

      final newEmb = await _embedder.encode(chunk.content);
      await DatabaseService.instance.updateChunkEmbedding(chunk.id, newEmb);
      onProgress?.call(i + 1, total);
    }
  }

  /// Extrae los nombres de documentos fuente de los chunks recuperados.
  List<String> getSources(List<KnowledgeChunk> chunks) {
    return chunks.map((c) => c.documentName).toSet().toList();
  }

  /// Etiqueta descriptiva del motor de búsqueda activo para la UI.
  String get engineLabel => _onnxReady
      ? 'Búsqueda semántica (ONNX)'
      : 'Búsqueda por palabras clave (TF-IDF)';
}
