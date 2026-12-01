// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/models/message.dart
import 'dart:convert';
import '../services/database_exports.dart' as drift;

enum MessageRole { user, assistant, system }

class ChatMessage {
  final String id;
  final String conversationId;
  final MessageRole role;
  final String content;
  final DateTime timestamp;
  final List<String>? sources;
  final bool isStreaming;

  ChatMessage({
    required this.id,
    required this.conversationId,
    required this.role,
    required this.content,
    required this.timestamp,
    this.sources,
    this.isStreaming = false,
  });

  ChatMessage copyWith({
    String? content,
    bool? isStreaming,
    List<String>? sources,
  }) =>
      ChatMessage(
        id: id,
        conversationId: conversationId,
        role: role,
        content: content ?? this.content,
        timestamp: timestamp,
        sources: sources ?? this.sources,
        isStreaming: isStreaming ?? this.isStreaming,
      );

  factory ChatMessage.fromDriftEntry(drift.MessageEntry entry) => ChatMessage(
        id: entry.id,
        conversationId: entry.conversationId,
        role: MessageRole.values.firstWhere((e) => e.name == entry.role),
        content: entry.content,
        timestamp: entry.timestamp,
        sources: entry.sources != null
            ? List<String>.from(jsonDecode(entry.sources!))
            : null,
      );

  drift.MessageEntry toDriftEntry() => drift.MessageEntry(
        id: id,
        conversationId: conversationId,
        role: role.name,
        content: content,
        timestamp: timestamp,
        sources: sources != null ? jsonEncode(sources) : null,
      );
}
