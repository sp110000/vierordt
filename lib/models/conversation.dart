// lib/models/conversation.dart

import '../services/database_exports.dart' as drift;

class Conversation {
  final String id;
  String title;
  final DateTime createdAt;
  DateTime updatedAt;
  int messageCount;

  Conversation({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    this.messageCount = 0,
  });

  factory Conversation.fromDriftEntry(drift.ConversationEntry entry) =>
      Conversation(
        id: entry.id,
        title: entry.title,
        createdAt: entry.createdAt,
        updatedAt: entry.updatedAt,
        messageCount: entry.messageCount,
      );
}
