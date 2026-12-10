// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:test/test.dart';
import 'package:vierordt_core/vierordt_core.dart';

List<String> r(String s) =>
    Herramientas.ejecutar(s, ahora: DateTime(2026, 12, 1, 9, 5))
        .map((x) => x.resultado)
        .toList();

void main() {
  test('evaluador: precedencia, paréntesis, potencia y decimales', () {
    expect(Herramientas.evaluar('2+3*4'), 14);
    expect(Herramientas.evaluar('(2+3)*4'), 20);
    expect(Herramientas.evaluar('2^3^2'), 512);
    expect(Herramientas.evaluar('-3+5'), 2);
    expect(Herramientas.evaluar('7,5*2'), 15);
    expect(Herramientas.evaluar('10/4'), 2.5);
    expect(Herramientas.evaluar('2+'), isNull);
    expect(Herramientas.evaluar('1/0'), isNull);
  });

  test('detecta cálculos en la pregunta', () {
    expect(r('¿Cuánto es 1234*56?'), ['69104']);
    expect(r('calcula (3+4)/2 por favor'), ['3.5']);
    expect(r('el 15% de 80'), ['12']);
    expect(r('raíz cuadrada de 144'), ['12']);
  });

  test('no confunde fechas ni rangos con cálculos', () {
    expect(r('nos vemos el 1/12/2026'), isEmpty);
    expect(r('entre 10-20 personas'), isEmpty);
    expect(r('hola, ¿cómo estás?'), isEmpty);
  });

  test('conversiones de unidades y temperatura', () {
    expect(r('convierte 5 km a mi'), ['3.1069']);
    expect(r('150 lb en kg'), ['68.0389']);
    expect(r('500 mg a g'), ['0.5']);
    expect(r('100 °F a °C'), ['37.7778']);
    expect(r('37 c a f'), ['98.6']);
    expect(r('5 km a kg'), isEmpty); // magnitudes distintas
  });

  test('fecha y hora del dispositivo', () {
    expect(r('¿qué día es hoy?'), ['martes 1 de diciembre de 2026, 09:05']);
  });

  test('bloque para el prompt', () {
    final b = Herramientas.bloque(Herramientas.ejecutar('12*7'));
    expect(b, contains('RESULTADOS EXACTOS'));
    expect(b, contains('calculadora: 12*7 = 84'));
    expect(Herramientas.bloque(const []), isEmpty);
  });

  group('otros idiomas (B2 · A3)', () {
    final ahora = DateTime(2026, 12, 9, 10, 30); // miércoles
    String r(String q) =>
        Herramientas.ejecutar(q, ahora: ahora).map((x) => '$x').join(' | ');

    test('raíz cuadrada en pt, fr, en y sqrt', () {
      expect(r('Qual é a raiz quadrada de 144?'), contains('= 12'));
      expect(r('Quelle est la racine carrée de 144 ?'), contains('= 12'));
      expect(r('What is the square root of 144?'), contains('= 12'));
      expect(r('sqrt(2)'), contains('= 1.4142'));
    });

    test('porcentaje con «do», «du»', () {
      expect(r('20% do 50'), contains('= 10'));
      expect(r('20 % du 50'), contains('= 10'));
    });

    test('conversiones con conectores y unidades de pt, fr, en', () {
      expect(r('Converta 10 milhas para km'), contains('= 16.0934'));
      expect(r('Convertis 70 kg en livres'), contains('= 154.3236'));
      expect(r('Convert 3 feet into inches'), contains('= 36'));
      expect(r('2 heures en minutes'), contains('= 120'));
    });

    test('la fecha se escribe en el idioma de la pregunta', () {
      expect(r('¿Qué día es hoy?'),
          contains('miércoles 9 de diciembre de 2026, 10:30'));
      expect(r('Que dia é hoje?'),
          contains('quarta-feira, 9 de dezembro de 2026, 10:30'));
      expect(r("Quel jour sommes-nous aujourd'hui ?"),
          contains('mercredi 9 décembre 2026, 10:30'));
      expect(r('What day is it today?'),
          contains('Wednesday, December 9, 2026, 10:30'));
    });

    test('sin petición no hay resultado', () {
      expect(r('Bonjour, comment allez-vous ?'), isEmpty);
      expect(r('I walked 5 km yesterday'), isEmpty);
    });
  });
}
