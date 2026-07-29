// lib/services/conversation_exporter_web.dart
//
// Variante WEB del exportador: no soportada. Exportar a fichero es una capacidad
// de escritorio/móvil; en el navegador requeriría una descarga (blob), fuera del
// alcance de este port reducido. La selecciona `conversation_exporter_factory.dart`.
//
// FUTURO: implementar como descarga del navegador (anchor + Blob) vía
// `dart:js_interop`.

import '../models/conversation.dart';
import '../models/message.dart';
import 'conversation_exporter.dart';

ConversationExporter createConversationExporter() => WebConversationExporter();

class WebConversationExporter implements ConversationExporter {
  @override
  bool get isSupported => false;

  @override
  Future<String> export(
    Conversation conv,
    List<ChatMessage> messages, {
    required ExportFormat format,
  }) async =>
      throw UnsupportedError(
          'La exportación a fichero no está disponible en web.');
}
