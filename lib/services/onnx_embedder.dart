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

  OrtSession? _session;
  late OnnxTokenizer _tokenizer;
  bool _initialized = false;

  /// Worker que ejecuta `OrtSession.run` FUERA del hilo de UI (Fase 4E). La
  /// sesión SIEMPRE se crea en el isolate principal (camino probado); el worker
  /// solo la ejecuta por dirección. Si es `null`, `run` corre en el principal
  /// (idéntico al comportamiento histórico) → sin regresión.
  OrtRunIsolate? _runner;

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
    // Inicializar runtime ONNX y crear la sesión SIEMPRE en el isolate principal
    // (los assets solo son accesibles aquí; es el camino que la app ya usa hoy).
    OrtEnv.instance.init();
    final modelData = await rootBundle.load('assets/models/minilm.onnx');
    final bytes = modelData.buffer.asUint8List();
    final options = OrtSessionOptions()
      ..setInterOpNumThreads(1)
      ..setIntraOpNumThreads(2)
      ..setSessionGraphOptimizationLevel(GraphOptimizationLevel.ortEnableAll);
    _session = OrtSession.fromBuffer(bytes, options);
    _tokenizer = await OnnxTokenizer.create();
    _initialized = true;

    // Fase 4E: descargar `run()` a un isolate para no bloquear la UI. Solo se
    // pasa la DIRECCIÓN de la sesión (no se crea la sesión en el worker), por lo
    // que no depende de inicializar ONNX fuera del isolate raíz. Si el worker no
    // arranca, `encode` ejecuta `run` en el hilo principal (sin regresión).
    try {
      _runner = await OrtRunIsolate.start(_session!.address);
      _log.info('Inferencia ONNX descargada a un worker isolate '
          '(UI no se bloquea).');
    } catch (e, st) {
      _runner = null;
      _log.warning(
          'No se pudo iniciar el worker de inferencia; `run` correrá en el '
          'hilo principal (comportamiento previo, sin regresión).',
          e,
          st);
    }
  }

  bool get isAvailable => _initialized && _session != null;

  /// Genera un embedding semántico normalizado L2 de 384 dimensiones.
  /// Throws si no está inicializado.
  Future<List<double>> encode(String text) async {
    if (!_initialized || _session == null) {
      throw StateError(
          'OnnxEmbedder no inicializado. Llama a create() primero.');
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
      final runner = _runner;
      if (runner != null) {
        // Offload de `run()` al worker: se pasan las direcciones de los tensores
        // (creados aquí) y se reconstruyen las salidas por dirección.
        final outAddrs = await runner.run(
          runOptions.address,
          {
            'input_ids': inputIdsTensor.address,
            'attention_mask': attMaskTensor.address,
            'token_type_ids': tokenTypeTensor.address,
          },
        );
        outputs = [
          for (final a in outAddrs)
            a == null ? null : OrtValueTensor.fromAddress(a)
        ];
      } else {
        // Fallback en-hilo (idéntico al histórico).
        outputs = _session!.run(runOptions, feeds);
      }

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
    _runner?.dispose();
    _runner = null;
    _session?.release();
    _session = null;
    _initialized = false;
    _instance = null;
  }

  static int get embeddingDim => _embeddingDim;
}
