// lib/models/processing_result.dart

import 'knowledge_chunk.dart';

class ProcessingResult {
  final List<KnowledgeChunk> chunks;
  final String? errorMessage;

  ProcessingResult({required this.chunks, this.errorMessage});

  bool get hasError => errorMessage != null;
}
