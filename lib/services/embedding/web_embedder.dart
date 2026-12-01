// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/embedding/web_embedder.dart
//
// [Embedder] WEB: el mismo multilingual-e5-small en GGUF, ejecutado por una
// segunda instancia de wllama (`web/wllama_glue.js`). wllama lo descarga y lo
// guarda en OPFS: tras la primera vez funciona sin conexión.

import 'dart:js_interop';

import 'package:logging/logging.dart';

import '../storage/web_glue.dart';
import 'embedder.dart';
import 'embedding_model.dart';

class WebEmbedder implements Embedder {
  final _log = Logger('WebEmbedder');
  bool _ready = false;
  int _dim = EmbeddingModel.dimension;

  @override
  Future<bool> isInstalled() async {
    final glue = vierordtGlue;
    if (glue == null) return false;
    try {
      return (await glue.embedCached(EmbeddingModel.webUrl).toDart).toDart;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> init() async {
    try {
      if (await isInstalled()) await install();
    } catch (e, st) {
      _log.warning('No se pudo cargar el modelo de embeddings', e, st);
    }
  }

  @override
  Future<void> install({void Function(double progress)? onProgress}) async {
    final dim = await requireGlue()
        .embedLoad(
          EmbeddingModel.webUrl,
          ((JSNumber got, JSNumber total) {
            final t = total.toDartDouble;
            if (t > 0) onProgress?.call(got.toDartDouble / t);
          }).toJS,
        )
        .toDart;
    _dim = dim.toDartInt;
    _ready = true;
    _log.info('Embeddings listos (web): dim=$_dim');
  }

  @override
  bool get isAvailable => _ready;

  @override
  int get dimension => _dim;

  @override
  Future<List<double>> encode(String text, {bool query = false}) async {
    final v = await requireGlue()
        .embed(
            query ? EmbeddingModel.query(text) : EmbeddingModel.passage(text))
        .toDart;
    return v.toDart.map((e) => e.toDartDouble).toList(growable: false);
  }

  @override
  void dispose() {}
}
