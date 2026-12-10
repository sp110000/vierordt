// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:drift/drift.dart';

@DataClassName('ConversationEntry')
class Conversations extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  IntColumn get messageCount => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('MessageEntry')
class Messages extends Table {
  TextColumn get id => text()();
  TextColumn get conversationId => text().references(Conversations, #id)();
  TextColumn get role => text()();
  TextColumn get content => text()();
  DateTimeColumn get timestamp => dateTime()();
  TextColumn get sources => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('DocumentEntry')
class Documents extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get path => text()();
  IntColumn get chunkCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get addedAt => dateTime()();
  IntColumn get sizeKb => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('KnowledgeChunkEntry')
class KnowledgeChunks extends Table {
  TextColumn get id => text()();
  TextColumn get documentId => text().references(Documents, #id)();
  TextColumn get documentName => text()();
  TextColumn get content => text()();
  IntColumn get chunkIndex => integer()();
  TextColumn get embedding => text()(); // Stored as JSON string
  TextColumn get categoria => text().nullable()();
  TextColumn get metadata =>
      text().nullable()(); // Almacenará el JSON como texto

  /// Claves de búsqueda independientes del idioma (`textoIndexable` del
  /// núcleo): es lo que indexa FTS5 desde el esquema v3 (B2 · A2).
  TextColumn get searchText => text().withDefault(const Constant(''))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('AuditLogEntry')
class AuditLogs extends Table {
  TextColumn get id => text()();
  TextColumn get messageId => text().references(Messages, #id)();
  TextColumn get userQuery => text()();
  TextColumn get aiResponse => text()();
  TextColumn get modelUsed => text()();
  TextColumn get ragChunksIds => text().nullable()();
  DateTimeColumn get timestamp => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
