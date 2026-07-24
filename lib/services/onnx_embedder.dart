// lib/services/onnx_embedder.dart
//
// Wrapper sobre onnxruntime_flutter para generar embeddings semánticos
// con paraphrase-multilingual-MiniLM-L12-v2.
//
// Produce vectores de 384 dimensiones, normalizados L2.
// Compatible con el mismo cosine_similarity que usa database_service.dart.
//
// Dependencia en pubspec.yaml:
//   onnxruntime_flutter: ^1.18.0
//
// Assets necesarios en pubspec.yaml:
//   assets:
//     - assets/models/minilm.onnx
//     - assets/models/tokenizer_vocab.json
//     - assets/models/tokenizer_config.json

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:logging/logging.dart';
import 'package:onnxruntime/onnxruntime.dart';
import 'embedding_isolate.dart';
import 'onnx_tokenizer.dart';

class OnnxEmbedder {
  static OnnxEmbedder? _instance;
  static OnnxEmbedder get instance => _instance!;

  final _log = Logger('OnnxEmbedder');

  /// Worker isolate (vía preferida): mantiene la inferencia FUERA del hilo de
  /// UI. Si es `null`, se usa el camino en-hilo (`_session`) como *fallback*.
  IsolateEmbedder? _worker;

  OrtSession? _session;
  late OnnxTokenizer _tokenizer;
  bool _initialized = false;

  static const int _embeddingDim = 384;

  OnnxEmbedder._();

  static Future<OnnxEmbedder> create() async {
    if (_instance != null) return _instance!;
    final e = OnnxEmbedder._();
    await e._init();
    _instance = e;
    return e;
  }

  Future<void> _init() async {
    // Cargar los datos desde assets en el isolate PRINCIPAL (los assets solo son
    // accesibles aquí) para poder transferirlos al worker.
    final modelData = await rootBundle.load('assets/models/minilm.onnx');
    final bytes = modelData.buffer.asUint8List();
    final tokenizerJson =
        await rootBundle.loadString('assets/models/tokenizer_spm.json');
    final tokenizerData = jsonDecode(tokenizerJson) as Map<String, dynamic>;

    // Vía preferida: worker isolate (Fase 4E). La inferencia deja de bloquear la
    // UI durante la indexación de PDFs y las consultas.
    try {
      _worker = await IsolateEmbedder.start(
        modelBytes: bytes,
        tokenizerData: tokenizerData,
        embeddingDim: _embeddingDim,
      );
      _initialized = true;
      _log.info('Embeddings ONNX en worker isolate (UI no se bloquea).');
      return;
    } catch (e, st) {
      _worker = null;
      _log.warning(
          'No se pudo iniciar el worker de embeddings; se usará el hilo '
          'principal (comportamiento previo, sin regresión).',
          e,
          st);
    }

    // Fallback en-hilo (comportamiento previo, idéntico al histórico).
    OrtEnv.instance.init();
    final options = OrtSessionOptions()
      ..setInterOpNumThreads(1)
      ..setIntraOpNumThreads(2)
      ..setSessionGraphOptimizationLevel(GraphOptimizationLevel.ortEnableAll);
    _session = OrtSession.fromBuffer(bytes, options);
    _tokenizer = await OnnxTokenizer.create();
    _initialized = true;
  }

  bool get isAvailable => _initialized && (_worker != null || _session != null);

  /// Genera un embedding semántico normalizado L2 de 384 dimensiones.
  /// Throws si no está inicializado.
  Future<List<double>> encode(String text) async {
    if (!_initialized) {
      throw StateError(
          'OnnxEmbedder no inicializado. Llama a create() primero.');
    }

    // Vía worker: la inferencia corre en el isolate dedicado (no bloquea la UI).
    final worker = _worker;
    if (worker != null) {
      return worker.encode(text);
    }

    if (_session == null) {
      throw StateError('OnnxEmbedder sin sesión activa.');
    }

    // 1. Tokenizar
    final encoded = _tokenizer.encode(text);
    final inputIds = encoded['input_ids']!;
    final attentionMask = encoded['attention_mask']!;
    final tokenTypeIds = encoded['token_type_ids']!;

    final seqLen = inputIds.length; // == maxLength (128)

    // 2. Construir tensores ONNX (batch_size=1)
    final inputIdsTensor = OrtValueTensor.createTensorWithDataList(
      Int64List.fromList(inputIds.map((v) => v).toList()),
      [1, seqLen],
    );
    final attMaskTensor = OrtValueTensor.createTensorWithDataList(
      Int64List.fromList(attentionMask.map((v) => v).toList()),
      [1, seqLen],
    );
    final tokenTypeTensor = OrtValueTensor.createTensorWithDataList(
      Int64List.fromList(tokenTypeIds.map((v) => v).toList()),
      [1, seqLen],
    );

    // 3. Inferencia
    final feeds = {
      'input_ids': inputIdsTensor,
      'attention_mask': attMaskTensor,
      'token_type_ids': tokenTypeTensor,
    };

    final runOptions = OrtRunOptions();
    List<OrtValue?>? outputs;
    try {
      outputs = _session!.run(runOptions, feeds);

      // 4. Obtener last_hidden_state → shape (1, seqLen, 384)
      final lastHiddenState = outputs[0]?.value as List?;
      if (lastHiddenState == null) {
        throw StateError('ONNX no retornó last_hidden_state');
      }

      // lastHiddenState es List<List<List<double>>> en onnxruntime_flutter
      // Forma: batch[0] → [seqLen][384]
      final hiddenBatch = lastHiddenState[0] as List; // [seqLen][384]

      // 5. Mean pooling: promedio solo sobre tokens con attention_mask=1
      final embedding = List.filled(_embeddingDim, 0.0);
      int validTokens = 0;

      for (int i = 0; i < seqLen; i++) {
        if (attentionMask[i] == 1) {
          final tokenVec = hiddenBatch[i] as List;
          for (int d = 0; d < _embeddingDim; d++) {
            embedding[d] += (tokenVec[d] as num).toDouble();
          }
          validTokens++;
        }
      }

      if (validTokens == 0) {
        return List.filled(_embeddingDim, 0.0);
      }

      for (int d = 0; d < _embeddingDim; d++) {
        embedding[d] /= validTokens;
      }

      // 6. Normalización L2
      return _normalizeL2(embedding);
    } finally {
      // Liberar SIEMPRE los recursos nativos, incluso ante retorno anticipado
      // (validTokens == 0) o excepción. De lo contrario se filtraban en cada
      // llamada: `OrtRunOptions` (siempre) y los `OrtValue` de entrada/salida
      // en las rutas de error/borde.
      inputIdsTensor.release();
      attMaskTensor.release();
      tokenTypeTensor.release();
      runOptions.release();
      if (outputs != null) {
        for (final o in outputs) {
          o?.release();
        }
      }
    }
  }

  List<double> _normalizeL2(List<double> vec) {
    double norm = 0.0;
    for (final v in vec) {
      norm += v * v;
    }
    norm = sqrt(norm);
    if (norm < 1e-9) return List.filled(vec.length, 0.0);
    return vec.map((v) => v / norm).toList();
  }

  void dispose() {
    _worker?.dispose();
    _worker = null;
    _session?.release();
    _session = null;
    _initialized = false;
    _instance = null;
  }

  static int get embeddingDim => _embeddingDim;
}
