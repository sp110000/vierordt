// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/citation_util.dart
//
// Lógica pura (sin Flutter ni Drift) para reconstruir las citas de una
// respuesta a partir del campo `AuditLogs.ragChunksIds`. Se aísla aquí para
// poder cubrirla con `dart test` sin backend nativo.

import '../models/source_citation.dart';

/// Parsea el campo `AuditLogs.ragChunksIds` (formato `"id1,id2,..."`) en una
/// lista de IDs de chunk. Ignora espacios y entradas vacías y **preserva el
/// orden** en que se registraron (que es el orden de relevancia del RAG).
List<String> parseCitedChunkIds(String? raw) {
  if (raw == null) return const [];
  return raw
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();
}

/// Construye las citas en su orden original a partir del campo de auditoría y de
/// un mapa `chunkId -> SourceCitation` con los fragmentos aún disponibles.
///
/// Los IDs cuyo fragmento ya no existe (p. ej. su documento fue borrado) se
/// **omiten** sin romper el resto de la cita.
List<SourceCitation> orderCitations(
    String? rawChunkIds, Map<String, SourceCitation> available) {
  final result = <SourceCitation>[];
  for (final id in parseCitedChunkIds(rawChunkIds)) {
    final citation = available[id];
    if (citation != null) result.add(citation);
  }
  return result;
}
