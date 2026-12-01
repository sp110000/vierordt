// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/conversation_exporter.dart
//
// Interfaz de exportación de una conversación a fichero, web-safe.
// La implementación se selecciona por plataforma en
// `conversation_exporter_factory.dart`: nativa (escribe PDF/TXT a disco) o web
// (no soportada — exportar a fichero es una capacidad de escritorio/móvil).

import '../models/conversation.dart';
import '../models/message.dart';

/// Formato de exportación disponible.
enum ExportFormat { pdf, text }

abstract class ConversationExporter {
  /// ¿Está disponible la exportación a fichero en esta plataforma?
  bool get isSupported;

  /// Exporta la conversación según [format] y devuelve una descripción del
  /// destino (la ruta del fichero en nativo). Lanza [UnsupportedError] donde no
  /// esté soportada (web).
  Future<String> export(
    Conversation conv,
    List<ChatMessage> messages, {
    required ExportFormat format,
  });
}
