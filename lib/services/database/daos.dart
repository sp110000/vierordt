import 'package:drift/drift.dart';
import 'database.dart';
import 'tables.dart';

part 'daos.g.dart';

@DriftAccessor(tables: [Conversations, Messages])
class ConversationsDao extends DatabaseAccessor<AppDatabase>
    with _$ConversationsDaoMixin {
  ConversationsDao(super.db);

  Future<List<ConversationEntry>> getAllConversations() =>
      (select(conversations)..orderBy([(t) => OrderingTerm(expression: t.updatedAt, mode: OrderingMode.desc)])).get();

  Future<void> insertConversation(ConversationEntry entry) =>
      into(conversations).insert(entry);

  Future<void> updateConversation(ConversationsCompanion entry) =>
      (update(conversations)..where((t) => t.id.equals(entry.id.value))).write(entry);

  Future<void> deleteConversation(String id) async {
    await (delete(messages)..where((t) => t.conversationId.equals(id))).go();
    await (delete(conversations)..where((t) => t.id.equals(id))).go();
  }

  Future<List<MessageEntry>> getMessagesForConversation(String conversationId) =>
      (select(messages)..where((t) => t.conversationId.equals(conversationId))..orderBy([(t) => OrderingTerm(expression: t.timestamp)])).get();

  Future<void> insertMessage(MessageEntry entry) =>
      into(messages).insert(entry, mode: InsertMode.replace);
}

@DriftAccessor(tables: [Documents, KnowledgeChunks])
class KnowledgeDao extends DatabaseAccessor<AppDatabase> with _$KnowledgeDaoMixin {
  KnowledgeDao(super.db);

  Future<List<DocumentEntry>> getAllDocuments() => (select(documents)..orderBy([(t) => OrderingTerm(expression: t.addedAt, mode: OrderingMode.desc)])).get();
  Future<void> insertDocument(DocumentEntry entry) => into(documents).insert(entry);
  Future<void> insertChunk(KnowledgeChunkEntry entry) => into(knowledgeChunks).insert(entry);
  Future<List<KnowledgeChunkEntry>> getAllChunks({String? category}) {
    final query = select(knowledgeChunks);
    if (category != null && category != 'general') {
      query.where((t) => t.categoria.equals(category));
    }
    return query.get();
  }

  /// Realiza una búsqueda de texto completo usando el índice FTS5.
  /// Retorna los IDs de los chunks más relevantes.
  Future<List<String>> searchFts(String query) async {
    // Construimos una consulta FTS5 segura.
    // El query se formatea para que busque todas las palabras (AND).
    final formattedQuery = query.split(' ').where((s) => s.isNotEmpty).join(' AND ');

    final result = await customSelect('SELECT rowid FROM knowledge_chunks_fts WHERE content MATCH ? ORDER BY rank', variables: [Variable.withString(formattedQuery)]).get();
    return result.map((row) => row.read<String>('rowid')).toList();
  }
}

@DriftAccessor(tables: [AuditLogs])
class AuditDao extends DatabaseAccessor<AppDatabase> with _$AuditDaoMixin {
  AuditDao(super.db);
  Future<void> insertAuditLog(AuditLogEntry entry) => into(auditLogs).insert(entry, mode: InsertMode.replace);
}