import 'package:test/test.dart';
import 'package:vierordt/models/source_citation.dart';
import 'package:vierordt/services/citation_util.dart';

void main() {
  group('parseCitedChunkIds', () {
    test('parsea IDs separados por coma preservando el orden', () {
      expect(parseCitedChunkIds('a,b,c'), ['a', 'b', 'c']);
    });

    test('ignora espacios y entradas vacías', () {
      expect(parseCitedChunkIds(' a , , b ,'), ['a', 'b']);
    });

    test('null o vacío devuelve lista vacía', () {
      expect(parseCitedChunkIds(null), isEmpty);
      expect(parseCitedChunkIds(''), isEmpty);
      expect(parseCitedChunkIds('   '), isEmpty);
    });
  });

  group('orderCitations', () {
    SourceCitation c(String id) =>
        SourceCitation(chunkId: id, documentName: 'Doc $id', content: 'Texto $id');

    test('respeta el orden del campo de auditoría, no el del mapa', () {
      final available = {'b': c('b'), 'a': c('a'), 'c': c('c')};
      final result = orderCitations('a,b,c', available);
      expect(result.map((e) => e.chunkId).toList(), ['a', 'b', 'c']);
    });

    test('omite los IDs cuyo fragmento ya no existe', () {
      final available = {'a': c('a'), 'c': c('c')}; // falta 'b'
      final result = orderCitations('a,b,c', available);
      expect(result.map((e) => e.chunkId).toList(), ['a', 'c']);
    });

    test('sin IDs o sin fragmentos disponibles devuelve lista vacía', () {
      expect(orderCitations(null, {'a': c('a')}), isEmpty);
      expect(orderCitations('a,b', const {}), isEmpty);
    });

    test('mantiene documento y contenido del fragmento citado', () {
      final result = orderCitations('x', {'x': c('x')});
      expect(result.single.documentName, 'Doc x');
      expect(result.single.content, 'Texto x');
    });
  });
}
