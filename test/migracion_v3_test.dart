// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// Migración del esquema v2 → v3 (B2 · A2) sobre una base de datos REAL de v2.
//
// `test/fixtures/vierordt_esquema_v2.db` la creó la app anterior (commit
// c890729) con 3 fragmentos en portugués, español y francés: índice FTS5 con
// `porter` sobre `content` y sin columna `search_text`. Aquí se abre con el
// código actual, como haría una instalación que se actualiza.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vierordt/models/knowledge_chunk.dart';
import 'package:vierordt/services/database_service.dart';

void main() {
  late Directory tmp;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tmp = await Directory.systemTemp.createTemp('vierordt_mig_');
    await File('test/fixtures/vierordt_esquema_v2.db')
        .copy('${tmp.path}/vierordt_v2.db');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => tmp.path,
    );
    await DatabaseService.instance.initialize();
  });

  tearDownAll(() async {
    try {
      await tmp.delete(recursive: true);
    } catch (_) {/* limpieza best-effort */}
  });

  test('sube a v3, conserva los fragmentos y rellena search_text', () async {
    final db = DatabaseService.instance.db;
    final v = await db.customSelect('PRAGMA user_version').getSingle();
    expect(v.read<int>('user_version'), 3);
    final filas = await db
        .customSelect('SELECT id, search_text FROM knowledge_chunks')
        .get();
    expect(filas, hasLength(3));
    for (final f in filas) {
      expect(f.read<String>('search_text'), isNotEmpty);
    }
    final fts = await db
        .customSelect("SELECT sql FROM sqlite_master WHERE name = "
            "'knowledge_chunks_fts'")
        .getSingle();
    expect(fts.read<String>('sql'), contains('search_text'));
    expect(fts.read<String>('sql'), isNot(contains('porter')));
  });

  test('los fragmentos de v2 se encuentran por otras formas de la palabra',
      () async {
    final s = DatabaseService.instance;
    final faro = await s.searchRelevantChunks('faros', topK: 1);
    expect(faro.single.id, 'v2-1');
    final pao = await s.searchRelevantChunks('pétrir', topK: 1);
    expect(pao.single.id, 'v2-2');
    final ferias = await s.searchRelevantChunks('antecedencia', topK: 1);
    expect(ferias.single.id, 'v2-0');
    expect(ferias.single.metadata?['page'], 1);
  });

  test('tras migrar, lo nuevo se indexa y lo borrado sale del índice',
      () async {
    final s = DatabaseService.instance;
    final doc = await s.createDocument('nuevo.pdf');
    await s.saveChunk(KnowledgeChunk(
      id: 'v3-0',
      documentId: doc.id,
      documentName: doc.name,
      content: 'Les bibliothèques prêtent des livres.',
      chunkIndex: 0,
      embedding: const [],
    ));
    expect((await s.searchRelevantChunks('bibliothèque', topK: 1)).single.id,
        'v3-0');
    final db = s.db;
    await (db.delete(db.knowledgeChunks)..where((t) => t.id.equals('v3-0')))
        .go();
    expect(await s.searchRelevantChunks('bibliothèque', topK: 1), isEmpty);
  });
}
