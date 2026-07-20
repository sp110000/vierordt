// lib/services/onnx_tokenizer.dart
//
// Tokenizer WordPiece en Dart puro.
// Compatible con paraphrase-multilingual-MiniLM-L12-v2.
// Lee tokenizer_vocab.json y tokenizer_config.json desde assets.
//
// Sin dependencias nativas. Funciona 100% offline.

import 'dart:convert';
import 'package:flutter/services.dart';

class OnnxTokenizer {
  static OnnxTokenizer? _instance;
  static OnnxTokenizer get instance => _instance!;

  late Map<String, int> _vocab;    // token → id
  late int _clsId;
  late int _sepId;
  late int _padId;
  late int _unkId;
  late int _maxLength;
  late bool _doLowerCase;

  OnnxTokenizer._();

  static Future<OnnxTokenizer> create() async {
    if (_instance != null) return _instance!;
    final t = OnnxTokenizer._();
    await t._load();
    _instance = t;
    return t;
  }

  Future<void> _load() async {
    // Cargar vocabulario
    final vocabJson = await rootBundle.loadString('assets/models/tokenizer_vocab.json');
    final Map<String, dynamic> raw = jsonDecode(vocabJson);
    _vocab = raw.map((k, v) => MapEntry(k, v as int));

    // Cargar config
    final configJson = await rootBundle.loadString('assets/models/tokenizer_config.json');
    final config = jsonDecode(configJson) as Map<String, dynamic>;
    _clsId      = config['cls_token_id'] as int;
    _sepId      = config['sep_token_id'] as int;
    _padId      = config['pad_token_id'] as int;
    _unkId      = config['unk_token_id'] as int;
    _maxLength  = config['max_length'] as int? ?? 128;
    _doLowerCase = config['do_lower_case'] as bool? ?? true;
  }

  /// Tokeniza un texto y retorna los 3 tensores necesarios para ONNX.
  /// Retorna: { 'input_ids', 'attention_mask', 'token_type_ids' }
  /// Cada lista tiene exactamente [maxLength] elementos (padding/truncation).
  Map<String, List<int>> encode(String text) {
    if (_doLowerCase) text = text.toLowerCase();

    // 1. BasicTokenizer: separa puntuación, normaliza whitespace
    final basicTokens = _basicTokenize(text);

    // 2. WordPiece sobre cada token básico
    final wpTokenIds = <int>[];
    for (final token in basicTokens) {
      wpTokenIds.addAll(_wordPiece(token));
    }

    // 3. Truncar a maxLength - 2 (deja espacio para [CLS] y [SEP])
    final maxContent = _maxLength - 2;
    final truncated = wpTokenIds.length > maxContent
        ? wpTokenIds.sublist(0, maxContent)
        : wpTokenIds;

    // 4. Construir input_ids: [CLS] + tokens + [SEP] + [PAD]...
    final inputIds = <int>[_clsId, ...truncated, _sepId];
    final seqLen = inputIds.length;

    // 5. Attention mask: 1 para tokens reales, 0 para padding
    final attentionMask = List.filled(_maxLength, 0);
    for (int i = 0; i < seqLen; i++) {
      attentionMask[i] = 1;
    }

    // 6. Padding
    while (inputIds.length < _maxLength) {
      inputIds.add(_padId);
    }

    // 7. Token type ids: todos 0 (single sentence)
    final tokenTypeIds = List.filled(_maxLength, 0);

    return {
      'input_ids':       inputIds,
      'attention_mask':  attentionMask,
      'token_type_ids':  tokenTypeIds,
    };
  }

  // ─── BasicTokenizer ────────────────────────────────────────
  List<String> _basicTokenize(String text) {
    // Normaliza caracteres de control y puntuación
    final buffer = StringBuffer();
    for (final cp in text.runes) {
      if (_isControl(cp)) continue;
      if (_isPunctuation(cp)) {
        buffer.write(' ');
        buffer.writeCharCode(cp);
        buffer.write(' ');
      } else {
        buffer.writeCharCode(cp);
      }
    }
    return buffer.toString().trim().split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
  }

  bool _isControl(int cp) {
    if (cp == 0x09 || cp == 0x0A || cp == 0x0D) return false; // tab, LF, CR
    if (cp <= 0x1F || cp == 0x7F) return true;
    return false;
  }

  bool _isPunctuation(int cp) {
    if ((cp >= 33 && cp <= 47) ||
        (cp >= 58 && cp <= 64) ||
        (cp >= 91 && cp <= 96) ||
        (cp >= 123 && cp <= 126)) return true;
    // Unicode punctuation categories (simplificado)
    return false;
  }

  // ─── WordPiece ─────────────────────────────────────────────
  List<int> _wordPiece(String token) {
    if (token.length > 100) {
      // Token demasiado largo: UNK
      return [_unkId];
    }

    // Intentar el token completo primero
    if (_vocab.containsKey(token)) {
      return [_vocab[token]!];
    }

    final subTokens = <int>[];
    int start = 0;
    bool isBad = false;

    while (start < token.length) {
      int end = token.length;
      int? curId;

      while (start < end) {
        final substr = start == 0
            ? token.substring(start, end)
            : '##${token.substring(start, end)}';

        if (_vocab.containsKey(substr)) {
          curId = _vocab[substr];
          break;
        }
        end--;
      }

      if (curId == null) {
        isBad = true;
        break;
      }

      subTokens.add(curId);
      start = end;
    }

    return isBad ? [_unkId] : subTokens;
  }

  int get vocabSize => _vocab.length;
  int get maxLength => _maxLength;
}