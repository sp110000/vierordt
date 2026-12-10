// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// packages/vierordt_core/test/memoria_y_procedencia_test.dart

import 'package:test/test.dart';
import 'package:vierordt_core/vierordt_core.dart';

void main() {
  group('extraerRecuerdo', () {
    test('reconoce «Recuerda que …» y normaliza', () {
      expect(extraerRecuerdo('Recuerda que trabajo en Flutter.'),
          'Trabajo en Flutter');
      expect(extraerRecuerdo('por favor, recuerda: mi perro se llama Tor!'),
          'Mi perro se llama Tor');
    });
    test('ignora lo demás y los extremos de longitud', () {
      expect(extraerRecuerdo('¿Recuerdas la receta?'), isNull);
    });

    test('reconoce la petición en portugués, francés e inglés', () {
      expect(extraerRecuerdo('Lembre que eu moro em Recife.'),
          'Eu moro em Recife');
      expect(extraerRecuerdo('Lembre-se de que sou vegetariano'),
          'Sou vegetariano');
      expect(extraerRecuerdo("Souviens-toi que j'habite à Dakar."),
          "J'habite à Dakar");
      expect(extraerRecuerdo('Please remember that my dog is called Tor!'),
          'My dog is called Tor');
      expect(
          extraerRecuerdo("N'oublie pas que je parle wolof"), 'Je parle wolof');
      expect(extraerRecuerdo('Do you remember the recipe?'), isNull);
      expect(extraerRecuerdo('Recuerda que ab'), isNull);
      expect(extraerRecuerdo('Recuerda que ${'x' * 401}'), isNull);
    });
  });

  group('Procedencia', () {
    test('página de un PDF', () {
      const f = Fragmento(
          id: 'a',
          documentoId: 'd',
          documento: 'x.pdf',
          texto: '',
          metadata: {'pagina': 12, 'section': 'Intro'});
      expect(f.procedencia.pagina, 12);
      expect(f.procedencia.ruta, isNull);
      expect(f.ubicacion, 'pág. 12');
    });
    test('ruta y líneas de código', () {
      const f = Fragmento(
          id: 'b',
          documentoId: 'd',
          documento: 'app',
          texto: '',
          metadata: {
            'tipo': 'codigo',
            'ruta': 'lib/a.dart',
            'lineaInicio': 10,
            'lineaFin': 42,
          });
      expect(f.esCodigo, isTrue);
      expect(f.procedencia.lineaFin, 42);
      expect(f.ubicacion, 'lib/a.dart · líneas 10–42');
    });
    test('sin metadatos no hay ubicación', () {
      const f = Fragmento(id: 'c', documentoId: 'd', documento: 'y', texto: '');
      expect(f.ubicacion, isNull);
      expect(f.procedencia.pagina, isNull);
    });
  });
}
