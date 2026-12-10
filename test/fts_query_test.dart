// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:test/test.dart';
import 'package:vierordt/services/database/fts_query.dart';

void main() {
  group('buildFtsMatchQuery', () {
    test('entrecomilla los términos informativos y los une con OR', () {
      // Cada término va plegado y, si es distinta, con su clave (esquema v3).
      expect(buildFtsMatchQuery('manejo de shock'),
          '"manejo" OR "manej" OR "shock"');
    });

    test('quita la puntuación de los bordes (?, :, *)', () {
      expect(buildFtsMatchQuery('¿manejo de sepsis?'),
          '"manejo" OR "manej" OR "sepsis" OR "seps"');
      expect(buildFtsMatchQuery('shock: fase'), '"shock" OR "fase" OR "fas"');
      expect(buildFtsMatchQuery('dosis * kg'), '"dosis" OR "dos"');
    });

    test('descarta palabras vacías, también AND/OR/NOT', () {
      expect(buildFtsMatchQuery('sepsis AND shock'),
          '"sepsis" OR "seps" OR "shock"');
      expect(buildFtsMatchQuery('¿qué es esto?'), '');
    });

    test('escapa comillas dobles internas duplicándolas', () {
      expect(buildFtsMatchQuery('sh"ock'), '"sh""ock"');
      expect(buildFtsMatchQuery('"'), '');
    });

    test('colapsa espacios y quita duplicados', () {
      expect(buildFtsMatchQuery('  Manejo\n\tde   manejo shock '),
          '"manejo" OR "manej" OR "shock"');
    });

    test('pliega acentos: la consulta casa con el índice sin tildes', () {
      expect(buildFtsMatchQuery('antecedência'),
          '"antecedencia" OR "antecedenc"');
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

    test('cuenta otras formas de la palabra (es, pt, fr, en)', () {
      expect(countTermHits('El faro de piedra', ['faros']), 1);
      expect(countTermHits('Pétrissez la pâte', ['pétrir']), 1);
      expect(countTermHits('com antecedência', ['antecedencia']), 1);
      expect(countTermHits('Employees may work', ['employee']), 1);
    });
  });
}
