// lib/services/unigram_tokenizer.dart
//
// Tokenizer SentencePiece/Unigram en Dart puro (sin dependencias de Flutter),
// compatible con paraphrase-multilingual-MiniLM-L12-v2 (XLM-RoBERTa).
//
// Implementa el algoritmo real de SentencePiece Unigram:
//   1. Normalización ligera (colapso de espacios) + prefijo ▁ (add_dummy_prefix).
//   2. Segmentación por Viterbi maximizando la suma de log-probabilidades
//      (scores) de las piezas del modelo.
//   3. Fallback a <unk> para caracteres no cubiertos.
//
// NO adapta WordPiece: usa las piezas y scores del modelo Unigram original.
// Los datos (pieza -> id HF, score) provienen de `tokenizer_spm.json`, generado
// desde el modelo `sentencepiece.bpe.model` (ver scripts/export_minilm_to_onnx.py).

import 'package:unorm_dart/unorm_dart.dart' as unorm;

const String kSpmSpace =
    '▁'; // ▁ (U+2581), marcador de espacio de SentencePiece

/// Tokenizer Unigram puro (sin E/S ni Flutter): recibe el vocabulario ya cargado.
class UnigramTokenizer {
  final Map<String, int> _pieceToId;
  final Map<String, double> _pieceToScore;
  final int unkId;
  final int bosId;
  final int eosId;
  final int padId;
  final double unkScore;
  final int maxLength;
  final int _maxPieceChars;

  UnigramTokenizer._(
    this._pieceToId,
    this._pieceToScore,
    this.unkId,
    this.bosId,
    this.eosId,
    this.padId,
    this.unkScore,
    this.maxLength,
    this._maxPieceChars,
  );

  /// Construye el tokenizer a partir de la lista de piezas `[pieza, idHF, score]`.
  factory UnigramTokenizer({
    required List<dynamic> pieces,
    required int unkId,
    required int bosId,
    required int eosId,
    required int padId,
    required double unkScore,
    required int maxLength,
  }) {
    final pieceToId = <String, int>{};
    final pieceToScore = <String, double>{};
    var maxChars = 1;
    for (final entry in pieces) {
      final piece = entry[0] as String;
      final id = (entry[1] as num).toInt();
      final score = (entry[2] as num).toDouble();
      pieceToId[piece] = id;
      pieceToScore[piece] = score;
      final len = piece.runes.length;
      if (len > maxChars) maxChars = len;
    }
    return UnigramTokenizer._(
      pieceToId,
      pieceToScore,
      unkId,
      bosId,
      eosId,
      padId,
      unkScore,
      maxLength,
      maxChars,
    );
  }

  int get vocabSize => _pieceToId.length;

  /// Normalización + prefijo. Equivalente práctico a `add_dummy_prefix` +
  /// `escape_whitespace` de SentencePiece, con colapso de espacios.
  String _preprocess(String text) {
    // Normalización NFKC (equivalente práctico a la del modelo SentencePiece).
    final normalized = unorm.nfkc(text);
    final collapsed = normalized.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (collapsed.isEmpty) return '';
    return kSpmSpace + collapsed.replaceAll(' ', kSpmSpace);
  }

  /// Segmenta un texto en piezas Unigram (sin tokens especiales).
  List<String> encodeToPieces(String text) {
    final s = _preprocess(text);
    if (s.isEmpty) return const [];

    // Trabajamos por code points (runas) para no partir pares subrogados.
    final runes = s.runes.toList(growable: false);
    final n = runes.length;

    // Prefijos de posición en la cadena para reconstruir subcadenas por runas.
    // best[i] = mejor score acumulado para el prefijo de i runas.
    final best = List<double>.filled(n + 1, double.negativeInfinity);
    final backStart = List<int>.filled(
        n + 1, -1); // inicio (en runas) de la pieza que acaba en i
    final backIsUnk = List<bool>.filled(n + 1, false);
    best[0] = 0.0;

    for (var i = 1; i <= n; i++) {
      final lo = (i - _maxPieceChars) < 0 ? 0 : (i - _maxPieceChars);
      for (var j = lo; j < i; j++) {
        if (best[j] == double.negativeInfinity) continue;
        final piece = String.fromCharCodes(runes.sublist(j, i));
        final score = _pieceToScore[piece];
        if (score == null) continue;
        final cand = best[j] + score;
        if (cand > best[i]) {
          best[i] = cand;
          backStart[i] = j;
          backIsUnk[i] = false;
        }
      }
      // Fallback <unk> de un solo carácter (siempre disponible, score muy bajo).
      final candUnk = best[i - 1] + unkScore;
      if (candUnk > best[i]) {
        best[i] = candUnk;
        backStart[i] = i - 1;
        backIsUnk[i] = true;
      }
    }

    // Reconstrucción hacia atrás.
    final piecesRev = <String>[];
    var i = n;
    while (i > 0) {
      final j = backStart[i];
      if (backIsUnk[i]) {
        piecesRev.add('<unk>');
      } else {
        piecesRev.add(String.fromCharCodes(runes.sublist(j, i)));
      }
      i = j;
    }
    return piecesRev.reversed.toList(growable: false);
  }

  /// Tokeniza y devuelve los tensores para ONNX: input_ids, attention_mask,
  /// token_type_ids (longitud fija = [maxLength], con padding/truncado).
  Map<String, List<int>> encode(String text) {
    final pieces = encodeToPieces(text);

    // Truncar dejando espacio para [BOS] y [EOS].
    final maxContent = maxLength - 2;
    final content =
        pieces.length > maxContent ? pieces.sublist(0, maxContent) : pieces;

    final inputIds = <int>[bosId];
    for (final p in content) {
      inputIds.add(_pieceToId[p] ?? unkId);
    }
    inputIds.add(eosId);

    final seqLen = inputIds.length;
    final attentionMask = List<int>.filled(maxLength, 0);
    for (var i = 0; i < seqLen; i++) {
      attentionMask[i] = 1;
    }
    while (inputIds.length < maxLength) {
      inputIds.add(padId);
    }

    final tokenTypeIds = List<int>.filled(maxLength, 0);

    return {
      'input_ids': inputIds,
      'attention_mask': attentionMask,
      'token_type_ids': tokenTypeIds,
    };
  }
}
