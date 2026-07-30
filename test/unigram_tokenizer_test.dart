// Tests del tokenizer SentencePiece/Unigram (Dart puro).
//
// Ejecutar con:  dart test test/unigram_tokenizer_test.dart
// Las referencias (`golden`) se generaron con la librería `sentencepiece`
// (sp.EncodeAsPieces) sobre el modelo real, por lo que este test verifica que
// la segmentación en Dart es IDÉNTICA a la de SentencePiece.

import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:dropgguf/services/unigram_tokenizer.dart';

void main() {
  late UnigramTokenizer tok;

  setUpAll(() {
    final data = jsonDecode(
      File('assets/models/tokenizer_spm.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    tok = UnigramTokenizer(
      pieces: data['pieces'] as List,
      unkId: (data['unk_id'] as num).toInt(),
      bosId: (data['bos_id'] as num).toInt(),
      eosId: (data['eos_id'] as num).toInt(),
      padId: (data['pad_id'] as num).toInt(),
      unkScore: (data['unk_score'] as num).toDouble(),
      maxLength: (data['max_length'] as num).toInt(),
    );
  });

  // Referencias exactas de SentencePiece (incluye casos NFKC: º→o, ª→a, ½→1⁄2).
  const golden = <String, List<String>>{
    'malaria grave con anemia severa': [
      '▁mal',
      'aria',
      '▁grave',
      '▁con',
      '▁an',
      'emia',
      '▁sever',
      'a'
    ],
    'dosis de amoxicilina en neumonía': [
      '▁dosis',
      '▁de',
      '▁am',
      'ox',
      'ici',
      'lina',
      '▁en',
      '▁neu',
      'mon',
      'ía'
    ],
    'Paciente con fiebre y dolor abdominal': [
      '▁Pacient',
      'e',
      '▁con',
      '▁fie',
      'bre',
      '▁y',
      '▁dolor',
      '▁abdominal'
    ],
    '38 ºC': ['▁38', '▁o', 'C'],
    '2ª línea': ['▁2', 'a', '▁línea'],
    '½': ['▁1⁄2'],
  };

  test('segmentación Unigram idéntica a la referencia SentencePiece', () {
    golden.forEach((text, expected) {
      expect(tok.encodeToPieces(text), expected, reason: 'texto: "$text"');
    });
  });

  test('encode() produce tensores de longitud fija con BOS/EOS y máscara', () {
    final enc = tok.encode('malaria grave');
    final ids = enc['input_ids']!;
    final mask = enc['attention_mask']!;
    final types = enc['token_type_ids']!;

    expect(ids.length, tok.maxLength);
    expect(mask.length, tok.maxLength);
    expect(types.length, tok.maxLength);
    expect(ids.first, tok.bosId);
    expect(ids.contains(tok.eosId), isTrue);

    final realCount = ids.indexOf(tok.eosId) + 1;
    expect(mask.take(realCount).every((v) => v == 1), isTrue);
    expect(mask.skip(realCount).every((v) => v == 0), isTrue);
    expect(types.every((v) => v == 0), isTrue);
  });

  test('texto en blanco no produce piezas', () {
    expect(tok.encodeToPieces('   '), isEmpty);
  });
}
