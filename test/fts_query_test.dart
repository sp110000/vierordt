import 'package:test/test.dart';
import 'package:vierordt/services/database/fts_query.dart';

void main() {
  group('buildFtsMatchQuery', () {
    test('entrecomilla cada término y los une con AND', () {
      expect(
        buildFtsMatchQuery('manejo de shock'),
        '"manejo" AND "de" AND "shock"',
      );
    });

    test('neutraliza puntuación que rompería FTS5 (?, :, *)', () {
      // Antes producía `... AND sepsis?` -> "fts5: syntax error near ?".
      expect(
        buildFtsMatchQuery('manejo de sepsis?'),
        '"manejo" AND "de" AND "sepsis?"',
      );
      expect(buildFtsMatchQuery('shock: fase'), '"shock:" AND "fase"');
      expect(buildFtsMatchQuery('dosis * kg'), '"dosis" AND "*" AND "kg"');
    });

    test('trata AND/OR/NOT del usuario como texto literal', () {
      expect(
        buildFtsMatchQuery('sepsis AND shock'),
        '"sepsis" AND "AND" AND "shock"',
      );
    });

    test('escapa comillas dobles internas duplicándolas', () {
      expect(buildFtsMatchQuery('shock"'), '"shock"""');
    });

    test('colapsa espacios múltiples y saltos de línea', () {
      expect(buildFtsMatchQuery('  manejo\n\tde   shock '),
          '"manejo" AND "de" AND "shock"');
    });

    test('cadena vacía o sólo espacios devuelve cadena vacía', () {
      expect(buildFtsMatchQuery(''), '');
      expect(buildFtsMatchQuery('    '), '');
    });
  });
}
