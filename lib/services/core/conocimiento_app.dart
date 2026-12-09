// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/core/conocimiento_app.dart
//
// Adaptador del CONOCIMIENTO del núcleo sobre el `RagService` de la app
// (FTS5/BM25 + embeddings e5 + RRF) y sus fragmentos Drift.

import 'package:logging/logging.dart';
import 'package:vierordt_core/vierordt_core.dart';

import '../../models/knowledge_chunk.dart';
import '../diagnostics.dart';
import '../rag_service.dart';

class ConocimientoApp implements FuenteConocimiento {
  ConocimientoApp._();
  static final ConocimientoApp instance = ConocimientoApp._();
  static final _log = Logger('ConocimientoApp');

  /// Recuperación sobre TODOS los documentos del usuario. (Antes se filtraba
  /// por categoría clínica, lo que descartaba fragmentos relevantes.)
  @override
  Future<List<Fragmento>> recuperar(String consulta,
      {required int topK, GenerationTrace? traza}) async {
    final t = traza ?? GenerationTrace.disabled();
    t.phase('rag.inicio', data: {
      'onnx': RagService.instance.isOnnxActive,
      'rssMb': currentRssMb(),
    });
    final chunks = await RagService.instance.retrieve(consulta, topK: topK);
    t.phase('rag.fin', data: {
      'chunks': chunks.length,
      'chars': chunks.fold<int>(0, (a, c) => a + c.content.length),
    });
    for (final c in chunks) {
      _log.finer('[RAG] - ${c.documentName} | preview: '
          '${c.content.substring(0, 80.clamp(0, c.content.length))}...');
    }
    return [for (final c in chunks) fragmentoDe(c)];
  }

  /// Fragmento del núcleo a partir de un fragmento de la base de datos.
  static Fragmento fragmentoDe(KnowledgeChunk c) => Fragmento(
        id: c.id,
        documentoId: c.documentId,
        documento: c.documentName,
        texto: c.content,
        metadata: c.metadata,
      );
}
