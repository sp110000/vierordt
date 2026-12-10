// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:drift/drift.dart';
import 'package:vierordt_core/vierordt_core.dart' show textoIndexable;

import 'connection/connection.dart';
import 'tables.dart';
import 'daos.dart';

// Esto genera el archivo 'database.g.dart'. Debes ejecutar:
// flutter pub run build_runner build
part 'database.g.dart';

@DriftDatabase(
    tables: [Conversations, Messages, Documents, KnowledgeChunks, AuditLogs],
    daos: [ConversationsDao, KnowledgeDao, AuditDao])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(openConnection());

  /// Se asegura de que la base de datos esté abierta y las migraciones se hayan ejecutado.
  Future<void> initialize() async {
    // Esta llamada fuerza la apertura de la base de datos y la ejecución de `onCreate`.
    await customSelect('SELECT 1').get();
  }

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await _createKnowledgeFts();
        },
        onUpgrade: (m, from, to) async {
          if (from < 3) {
            // v2 -> v3 (B2 · A2): búsqueda independiente del idioma. FTS5
            // indexa la nueva columna `search_text` (palabras sin acentos y su
            // clave en es/pt/fr/en) en lugar del contenido con `porter`, que
            // solo sabía inglés. Se calcula en Dart para los fragmentos que ya
            // había y se reconstruye el índice. También repara una v1 (rowid
            // textual en FTS): el índice se recrea entero con rowid ENTERO.
            await m.addColumn(knowledgeChunks, knowledgeChunks.searchText);
            await _dropKnowledgeFts();
            await _rellenarSearchText();
            await _createKnowledgeFts();
            await customStatement(
              'INSERT INTO knowledge_chunks_fts(rowid, search_text) '
              'SELECT rowid, search_text FROM knowledge_chunks;',
            );
          }
        },
      );

  /// Calcula `search_text` de todos los fragmentos (migración a v3).
  Future<void> _rellenarSearchText() async {
    final filas = await customSelect(
            'SELECT rowid AS r, content AS c FROM knowledge_chunks')
        .get();
    await transaction(() async {
      for (final f in filas) {
        await customStatement(
          'UPDATE knowledge_chunks SET search_text = ? WHERE rowid = ?',
          [textoIndexable(f.read<String>('c')), f.read<int>('r')],
        );
      }
    });
  }

  /// Elimina la tabla FTS5 y sus triggers (idempotente).
  Future<void> _dropKnowledgeFts() async {
    await customStatement('DROP TRIGGER IF EXISTS knowledge_chunks_ai;');
    await customStatement('DROP TRIGGER IF EXISTS knowledge_chunks_ad;');
    await customStatement('DROP TRIGGER IF EXISTS knowledge_chunks_au;');
    await customStatement('DROP TABLE IF EXISTS knowledge_chunks_fts;');
  }

  /// Crea el índice FTS5 y los triggers de sincronización.
  ///
  /// Indexa `search_text` (claves independientes del idioma, ver
  /// `packages/vierordt_core/lib/src/claves.dart`), que rellena quien inserta
  /// el fragmento (`DatabaseService.saveChunk`).
  ///
  /// Clave: el `rowid` ENTERO de `knowledge_chunks` (no su `id` textual UUID),
  /// que es lo que FTS5 exige para su rowid. `searchFts` mapea ese rowid de
  /// vuelta al `id` con un JOIN.
  Future<void> _createKnowledgeFts() async {
    await customStatement(
      'CREATE VIRTUAL TABLE knowledge_chunks_fts USING fts5('
      '  search_text, '
      '  tokenize="unicode61 remove_diacritics 2"'
      ');',
    );
    // INSERT: indexa el nuevo fragmento usando su rowid entero.
    await customStatement(
      'CREATE TRIGGER knowledge_chunks_ai AFTER INSERT ON knowledge_chunks BEGIN '
      '  INSERT INTO knowledge_chunks_fts(rowid, search_text) VALUES (new.rowid, new.search_text); '
      'END;',
    );
    // DELETE: elimina la fila del índice por rowid (DELETE estándar de FTS5).
    await customStatement(
      'CREATE TRIGGER knowledge_chunks_ad AFTER DELETE ON knowledge_chunks BEGIN '
      '  DELETE FROM knowledge_chunks_fts WHERE rowid = old.rowid; '
      'END;',
    );
    // UPDATE: reemplaza el contenido indexado.
    await customStatement(
      'CREATE TRIGGER knowledge_chunks_au AFTER UPDATE ON knowledge_chunks BEGIN '
      '  DELETE FROM knowledge_chunks_fts WHERE rowid = old.rowid; '
      '  INSERT INTO knowledge_chunks_fts(rowid, search_text) VALUES (new.rowid, new.search_text); '
      'END;',
    );
  }
}
