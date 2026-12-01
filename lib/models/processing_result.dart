// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/models/processing_result.dart

import 'knowledge_chunk.dart';

class ProcessingResult {
  final List<KnowledgeChunk> chunks;
  final String? errorMessage;

  ProcessingResult({required this.chunks, this.errorMessage});

  bool get hasError => errorMessage != null;
}
