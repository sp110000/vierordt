// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// test/eval/banco_test.dart
//
// BANCO DE EVALUACIÓN (B1) contra la app real: el banco
// `packages/vierordt_core/eval/banco_v1.json` se carga en la base de datos de
// verdad (Drift + FTS5) y se mide:
//
//  1. Búsqueda: `ConocimientoApp` (el mismo camino que usa el chat). Sin el
//     modelo de embeddings es BM25 puro; con VIERORDT_EMBED_MODEL (GGUF de
//     e5) es la búsqueda híbrida de la app.
//  2. Herramientas deterministas.
//  3. Respuestas del asistente completo con un modelo REAL, solo si están
//     definidas VIERORDT_LLM_LIB y VIERORDT_TEST_MODEL (como
//     test/llama_cpp_engine_test.dart).
//
// El informe se escribe en VIERORDT_EVAL_OUT (carpeta; por defecto no se
// escribe). Ejecución y lectura del informe: `docs/19-evaluacion.md`.
//
// Las aserciones son de SUELO (que el banco se ejecute y no empeore por debajo
// de un mínimo), no de calidad: la calidad se lee en el informe.

import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vierordt/models/knowledge_chunk.dart';
import 'package:vierordt/services/core/conocimiento_app.dart';
import 'package:vierordt/services/core/nucleo_app.dart';
import 'package:vierordt/services/database_service.dart';
import 'package:vierordt/services/engine/llama_cpp_engine.dart';
import 'package:vierordt/services/hardware/ajustes_inferencia.dart';
import 'package:vierordt/services/rag_service.dart';
import 'package:vierordt_core/evaluacion.dart';
import 'package:vierordt_core/vierordt_core.dart';

/// Banco por defecto; VIERORDT_BANCO elige otro (p. ej. `banco_v1_control.json`).
final _rutaBanco = Platform.environment['VIERORDT_BANCO'] ??
    'packages/vierordt_core/eval/banco_v1.json';

/// Contexto del banco (`VIERORDT_CTX`, por defecto 2048) y caché KV
/// (`VIERORDT_KV` = f16 | q8_0 | q4_0, por defecto f16): B3.
final int _contextoBanco =
    int.tryParse(Platform.environment['VIERORDT_CTX'] ?? '') ?? 2048;
final TipoKv _kvBanco =
    TipoKv.deNombre(Platform.environment['VIERORDT_KV']) ?? TipoKv.f16;

/// Motor del núcleo sobre `LlamaCppEngine` sin `ModelManager`: mismo motor,
/// mismo muestreo y mismos fines de turno que la app, con un modelo fijo.
class _MotorPrueba implements MotorTexto {
  _MotorPrueba(this._engine, this._id, this.plantilla, this.modeloId);

  final LlamaCppEngine _engine;
  final double _id;

  @override
  final ChatTemplate plantilla;
  @override
  final String modeloId;
  @override
  int get contexto => _contextoBanco;

  @override
  Future<bool> preparar({GenerationTrace? traza}) async => true;

  @override
  Stream<String> generar(String prompt,
      {Muestreo muestreo = Muestreo.delMotor, GenerationTrace? traza}) {
    final c = StreamController<String>();
    _engine.complete(_id, prompt, onToken: c.add).then((_) => c.close(),
        onError: (Object e, StackTrace s) {
      c.addError(e, s);
      c.close();
    });
    return c.stream;
  }
}

void main() {
  late Directory tmp;
  late Banco banco;
  final busqueda = <ResultadoBusqueda>[];
  final herramientas = <ResultadoCasoHerramienta>[];
  final respuestas = <ResultadoRespuesta>[];
  final entorno = <String, String>{
    'plataforma': Platform.operatingSystem,
    'busqueda': 'ConocimientoApp · BM25 (FTS5), sin embeddings',
  };

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tmp = await Directory.systemTemp.createTemp('vierordt_eval_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => tmp.path,
    );
    await DatabaseService.instance.initialize();

    banco = Banco.cargar(_rutaBanco);
    expect(banco.validar(), isEmpty);
    final db = DatabaseService.instance;
    for (final d in banco.documentos) {
      final doc = await db.createDocument(d.nombre);
      for (var i = 0; i < d.fragmentos.length; i++) {
        final f = d.fragmentos[i];
        await db.saveChunk(KnowledgeChunk(
          id: f.id,
          documentId: doc.id,
          documentName: doc.name,
          content: f.texto,
          chunkIndex: i,
          embedding: const [],
          metadata: {if (f.pagina != null) 'page': f.pagina},
        ));
      }
    }

    // Búsqueda por significado (híbrida, como en la app con e5 instalado): si
    // VIERORDT_EMBED_MODEL apunta al GGUF de e5 (y VIERORDT_LLM_LIB al motor),
    // se coloca donde lo busca la app, se carga y se indexan los fragmentos.
    final e5 = Platform.environment['VIERORDT_EMBED_MODEL'];
    if (e5 != null && Platform.environment['VIERORDT_LLM_LIB'] != null) {
      final destino = Directory('${tmp.path}/VierordtEmbed')
        ..createSync(recursive: true);
      await File(e5).copy('${destino.path}/${e5.split('/').last}');
      await RagService.instance.init();
      expect(RagService.instance.isOnnxActive, isTrue);
      await RagService.instance.migrateEmbeddings();
      entorno['busqueda'] =
          'ConocimientoApp · híbrida (BM25 + e5 por RRF), como en la app';
    }
  });

  tearDownAll(() async {
    final dir = Platform.environment['VIERORDT_EVAL_OUT'];
    if (dir != null) {
      final inf = Informe(
        banco: banco.version,
        fecha: DateTime.now(),
        entorno: entorno,
        busqueda: busqueda,
        respuestas: respuestas,
        herramientas: herramientas,
      );
      await Directory(dir).create(recursive: true);
      await File('$dir/informe.json').writeAsString(inf.toJsonString());
      await File('$dir/informe.md').writeAsString(inf.toMarkdown());
    }
    try {
      await tmp.delete(recursive: true);
    } catch (_) {/* limpieza best-effort */}
  });

  test('búsqueda (BM25 de la app) sobre el banco', () async {
    busqueda.addAll(
        await evaluarBusqueda(ConocimientoApp.instance, banco.busqueda));
    expect(busqueda, hasLength(banco.busqueda.length));
    // Suelo: los casos literales son el mínimo que BM25 debe resolver.
    final literales = busqueda.where((r) => r.caso.tipo == 'literal');
    if (literales.isNotEmpty) {
      expect(media(literales.map((r) => r.recall)), greaterThanOrEqualTo(0.75));
    }
  });

  test('herramientas deterministas sobre el banco', () {
    herramientas.addAll(evaluarHerramientas(banco.herramientas, banco.ahora));
    expect(herramientas, hasLength(banco.herramientas.length));
    // Suelo: la aritmética no depende del idioma.
    final aritmetica = herramientas.where((r) => r.caso.esperado == '87');
    expect(aritmetica.every((r) => r.acierto), isTrue);
  });

  final modelo = Platform.environment['VIERORDT_TEST_MODEL'];
  final sinModelo =
      (modelo == null || Platform.environment['VIERORDT_LLM_LIB'] == null)
          ? 'define VIERORDT_LLM_LIB y VIERORDT_TEST_MODEL'
          : null;

  test('respuestas del asistente completo con modelo real', () async {
    final engine = LlamaCppEngine();
    final id = await engine.loadContext(modelo!,
        nCtx: _contextoBanco,
        nThreads: 0,
        useMlock: false,
        ajustes: AjustesInferencia(tipoK: _kvBanco, tipoV: _kvBanco));
    expect(id, isNotNull);
    final plantilla =
        resolveTemplate(jinja: await engine.readChatTemplate(modelo), name: '');
    final nombre = modelo.split(Platform.pathSeparator).last;
    entorno
      ..['modelo'] = '$nombre (${File(modelo).lengthSync()} bytes)'
      ..['plantilla'] = plantilla.name
      ..['motor'] = 'vierordt_llm (llama.cpp), CPU'
      ..['contexto'] = '${engine.contextoCargado(id!)}'
      ..['cacheKv'] = _kvBanco.name;

    final asistente = Asistente(
      motor: _MotorPrueba(engine, id, plantilla, nombre),
      config: configVierordt,
      conocimiento: ConocimientoApp.instance,
    );
    respuestas
        .addAll(await evaluarRespuestas(asistente, banco, banco.respuestas));
    await engine.releaseContext(id);
    expect(respuestas, hasLength(banco.respuestas.length));
    expect(respuestas.where((r) => r.error != null), isEmpty);
  }, skip: sinModelo, timeout: const Timeout(Duration(minutes: 60)));
}
