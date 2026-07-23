import 'package:test/test.dart';
import 'package:vierordt/services/database/fts_query.dart';

void main() {
  group('buildFtsMatchQuery', () {
    test('entrecomilla cada término y los une con OR (candidatos BM25)', () {
      expect(
        buildFtsMatchQuery('manejo de shock'),
        '"manejo" OR "de" OR "shock"',
      );
    });

    test('neutraliza puntuación que rompería FTS5 (?, :, *)', () {
      // Antes producía `... sepsis?` -> "fts5: syntax error near ?".
      expect(
        buildFtsMatchQuery('manejo de sepsis?'),
        '"manejo" OR "de" OR "sepsis?"',
      );
      expect(buildFtsMatchQuery('shock: fase'), '"shock:" OR "fase"');
      expect(buildFtsMatchQuery('dosis * kg'), '"dosis" OR "*" OR "kg"');
    });

    test('trata AND/OR/NOT del usuario como texto literal', () {
      expect(
        buildFtsMatchQuery('sepsis AND shock'),
        '"sepsis" OR "AND" OR "shock"',
      );
    });

    test('escapa comillas dobles internas duplicándolas', () {
      expect(buildFtsMatchQuery('shock"'), '"shock"""');
    });

    test('colapsa espacios múltiples y saltos de línea', () {
      expect(buildFtsMatchQuery('  manejo\n\tde   shock '),
          '"manejo" OR "de" OR "shock"');
    });

    test('cadena vacía o sólo espacios devuelve cadena vacía', () {
      expect(buildFtsMatchQuery(''), '');
      expect(buildFtsMatchQuery('    '), '');
    });
  });
}
