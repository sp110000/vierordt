import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import 'tables.dart';
import 'daos.dart';

// Esto genera el archivo 'database.g.dart'. Debes ejecutar:
// flutter pub run build_runner build
part 'database.g.dart';

@DriftDatabase(tables: [
  Conversations,
  Messages,
  Documents,
  KnowledgeChunks,
  AuditLogs
], daos: [
  ConversationsDao,
  KnowledgeDao,
  AuditDao
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// Se asegura de que la base de datos esté abierta y las migraciones se hayan ejecutado.
  Future<void> initialize() async {
    // Esta llamada fuerza la apertura de la base de datos y la ejecución de `onCreate`.
    await customSelect('SELECT 1').get();
  }

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();

          // Crear la tabla virtual FTS5 después de que se creen las tablas normales.
          // Esta tabla actúa como un índice de búsqueda de texto completo.
          // Se omite 'content_table' para máxima compatibilidad y se usan triggers.
          await m.database.customStatement(
            'CREATE VIRTUAL TABLE knowledge_chunks_fts USING fts5('
            '  content, '
            '  tokenize="porter unicode61"'
            ');'
          );

          // Triggers para mantener el índice FTS sincronizado automáticamente.
          // Al insertar en knowledge_chunks, se inserta en el índice FTS.
          await m.database.customStatement(
            'CREATE TRIGGER knowledge_chunks_ai AFTER INSERT ON knowledge_chunks BEGIN '
            '  INSERT INTO knowledge_chunks_fts(rowid, content) VALUES (new.id, new.content); '
            'END;'
          );

          // Al eliminar de knowledge_chunks, se elimina del índice FTS.
          await m.database.customStatement(
            'CREATE TRIGGER knowledge_chunks_ad AFTER DELETE ON knowledge_chunks BEGIN '
            '  INSERT INTO knowledge_chunks_fts(knowledge_chunks_fts, rowid, content) VALUES(\'delete\', old.id, old.content); '
            'END;'
          );

          // Al actualizar en knowledge_chunks, se actualiza el índice FTS.
          await m.database.customStatement(
            'CREATE TRIGGER knowledge_chunks_au AFTER UPDATE ON knowledge_chunks BEGIN '
            '  INSERT INTO knowledge_chunks_fts(knowledge_chunks_fts, rowid, content) VALUES(\'delete\', old.id, old.content); '
            '  INSERT INTO knowledge_chunks_fts(rowid, content) VALUES (new.id, new.content); '
            'END;'
          );
        },
      );
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    // Cambiamos el nombre para forzar la creación de una nueva DB en blanco.
    final file = File(p.join(dbFolder.path, 'vierordt_v2.db'));
    return NativeDatabase(file);
  });
}