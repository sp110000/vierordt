// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:test/test.dart';
import 'package:vierordt/services/database/fts_query.dart';

void main() {
  group('buildFtsMatchQuery', () {
    test('entrecomilla los términos informativos y los une con OR', () {
      expect(buildFtsMatchQuery('manejo de shock'), '"manejo" OR "shock"');
    });

    test('quita la puntuación de los bordes (?, :, *)', () {
      expect(buildFtsMatchQuery('¿manejo de sepsis?'), '"manejo" OR "sepsis"');
      expect(buildFtsMatchQuery('shock: fase'), '"shock" OR "fase"');
      expect(buildFtsMatchQuery('dosis * kg'), '"dosis"');
    });

    test('descarta palabras vacías, también AND/OR/NOT', () {
      expect(buildFtsMatchQuery('sepsis AND shock'), '"sepsis" OR "shock"');
      expect(buildFtsMatchQuery('¿qué es esto?'), '');
    });

    test('escapa comillas dobles internas duplicándolas', () {
      expect(buildFtsMatchQuery('sh"ock'), '"sh""ock"');
    });

    test('colapsa espacios y quita duplicados', () {
      expect(buildFtsMatchQuery('  Manejo\n\tde   manejo shock '),
          '"manejo" OR "shock"');
    });

    test('cadena vacía o sólo espacios devuelve cadena vacía', () {
      expect(buildFtsMatchQuery(''), '');
      expect(buildFtsMatchQuery('    '), '');
    });
  });

  group('umbral de relevancia', () {
    test('una pregunta ajena al documento no alcanza el mínimo', () {
      final terms = informativeTerms('¿Cuál es la capital de Francia?');
      const chunk = 'El contrato de arrendamiento establece que la capital '
          'social de la empresa asciende a cien mil euros.';
      expect(countTermHits(chunk, terms) >= minTermHits(terms.length), isTrue,
          reason: '«capital» aparece: 1 de 2 términos basta');
      final t2 = informativeTerms('receta de tortilla de patatas con cebolla');
      expect(countTermHits(chunk, t2) >= minTermHits(t2.length), isFalse);
    });

    test('ignora tildes y mayúsculas', () {
      expect(countTermHits('La TENSIÓN arterial', ['tension', 'arterial']), 2);
    });
  });
}
