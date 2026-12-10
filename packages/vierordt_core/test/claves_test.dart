// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// Claves de búsqueda independientes del idioma (B2 · A2).

import 'package:test/test.dart';
import 'package:vierordt_core/vierordt_core.dart';

String k(String palabra) => raiz(plegar(palabra));

void main() {
  test('plegar quita diacríticos de es, pt y fr', () {
    expect(plegar('Antecedência Ação Pétrissez Ñandú Œuvre'),
        'antecedencia acao petrissez nandu oeuvre');
  });

  test('formas de la misma palabra dan la misma clave', () {
    const pares = [
      ['faros', 'faro'], // es: plural
      ['parpadea', 'parpadee'], // es: conjugación
      ['descalcifica', 'descalcificarse'],
      ['lubrifico', 'lubrificada'], // pt
      ['freios', 'freio'],
      ['pétrir', 'Pétrissez'], // fr
      ['préchauffer', 'préchauffez'],
      ['emprunter', 'empruntés'],
      ['employees', 'employee'], // en
      ['tomatoes', 'tomato'],
      ['watered', 'water'],
    ];
    for (final p in pares) {
      expect(k(p[0]), k(p[1]), reason: '${p[0]} / ${p[1]}');
    }
  });

  test('números y palabras cortas no cambian', () {
    expect(k('1896'), '1896');
    expect(k('mes'), 'mes');
    expect(k('kg'), 'kg');
  });

  test('textoIndexable guarda la palabra y su clave', () {
    expect(textoIndexable('Los faros, ¿de 1902?'), 'los faros far de 1902');
    expect(clavesDe('Los faros'), {'los', 'far'});
  });
}
