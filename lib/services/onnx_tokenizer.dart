// lib/services/onnx_tokenizer.dart
//
// Wrapper que carga el tokenizer SentencePiece/Unigram desde los assets y
// delega la lógica en `UnigramTokenizer` (Dart puro, testeable sin Flutter).
//
// Compatible con paraphrase-multilingual-MiniLM-L12-v2 (XLM-RoBERTa).
// Lee `assets/models/tokenizer_spm.json` (pieza -> id HF -> score), generado
// desde `sentencepiece.bpe.model` por scripts/export_minilm_to_onnx.py.

import 'dart:convert';
import 'package:flutter/services.dart';

import 'unigram_tokenizer.dart';

class OnnxTokenizer {
  static OnnxTokenizer? _instance;
  static OnnxTokenizer get instance => _instance!;

  final UnigramTokenizer _tokenizer;

  OnnxTokenizer._(this._tokenizer);

  static Future<OnnxTokenizer> create() async {
    if (_instance != null) return _instance!;

    final jsonStr =
        await rootBundle.loadString('assets/models/tokenizer_spm.json');
    final data = jsonDecode(jsonStr) as Map<String, dynamic>;

    final tokenizer = UnigramTokenizer(
      pieces: data['pieces'] as List,
      unkId: (data['unk_id'] as num).toInt(),
      bosId: (data['bos_id'] as num).toInt(),
      eosId: (data['eos_id'] as num).toInt(),
      padId: (data['pad_id'] as num).toInt(),
      unkScore: (data['unk_score'] as num).toDouble(),
      maxLength: (data['max_length'] as num).toInt(),
    );

    final instance = OnnxTokenizer._(tokenizer);
    _instance = instance;
    return instance;
  }

  /// Tokeniza [text] y retorna los 3 tensores para ONNX
  /// (`input_ids`, `attention_mask`, `token_type_ids`), longitud fija.
  Map<String, List<int>> encode(String text) => _tokenizer.encode(text);
}
