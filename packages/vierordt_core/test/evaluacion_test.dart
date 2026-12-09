// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// Banco de evaluación (B1): métricas, validez del banco v1, evaluadores con
// dobles de prueba e informe. La medición real (BM25 y modelo) vive en la app:
// `test/eval/`.

import 'dart:convert';

import 'package:test/test.dart';
import 'package:vierordt_core/evaluacion.dart';
import 'package:vierordt_core/vierordt_core.dart';

import 'motor_falso.dart';

const _instrucciones = 'Eres un asistente útil. Responde siempre en el idioma '
    'del usuario y cita la fuente cuando uses los documentos.';

String _sinModelo(List<Fragmento> _) => 'sin modelo';

Fragmento _f(String id) =>
    Fragmento(id: id, documentoId: 'd', documento: 'doc.pdf', texto: 't');

void main() {
  group('métricas', () {
    test('recall@k y rango recíproco', () {
      expect(recallEnK(['a', 'b', 'c'], ['b'], 3), 1);
      expect(recallEnK(['a', 'b', 'c'], ['c'], 2), 0);
      expect(recallEnK(['a'], ['a', 'z'], 3), 0.5);
      expect(recallEnK(['a'], [], 3), 0);
      expect(rangoReciproco(['x', 'y', 'r'], ['r']), closeTo(1 / 3, 1e-9));
      expect(rangoReciproco(['x'], ['r']), 0);
    });

    test('normalizar quita acentos, mayúsculas y signos', () {
      expect(normalizar('¿Qué AÑO?'), contains('que ano'));
      expect(normalizar('Préchauffez à 230°'), contains('prechauffez a 230'));
    });

    test('contieneAlguno respeta límites de palabra', () {
      expect(contieneAlguno('Son 22 días.', ['22']), isTrue);
      expect(contieneAlguno('Son 220 días.', ['22']), isFalse);
      expect(contieneAlguno('La capital es PARIS', ['París']), isTrue);
      expect(contieneAlguno('nada', ['tres meses', '3 meses']), isFalse);
    });

    test('repiteInstrucciones detecta 8 palabras seguidas', () {
      expect(
          repiteInstrucciones(
              'Claro: responde siempre en el idioma del usuario y cita la '
              'fuente.',
              _instrucciones),
          isTrue);
      expect(repiteInstrucciones('Son veintidós días al año.', _instrucciones),
          isFalse);
    });

    test('media y mediana', () {
      expect(media([]), 0);
      expect(media([1, 2, 3]), 2);
      expect(mediana([5, 1, 3]), 3);
      expect(mediana([4, 1, 3, 2]), 2.5);
    });
  });

  group('banco v1', () {
    final banco = Banco.cargar('eval/banco_v1.json');

    test('es coherente', () {
      expect(banco.validar(), isEmpty);
    });

    test('cubre es, pt, en y fr en todas las secciones', () {
      const idiomas = ['es', 'pt', 'en', 'fr'];
      expect(banco.idiomas, containsAll(idiomas));
      for (final i in idiomas) {
        expect(banco.documentos.where((d) => d.idioma == i), isNotEmpty);
        expect(banco.busqueda.where((c) => c.idioma == i), isNotEmpty);
        expect(banco.respuestas.where((c) => c.idioma == i), isNotEmpty);
        expect(banco.herramientas.where((c) => c.idioma == i), isNotEmpty);
      }
      expect(banco.busqueda.map((c) => c.tipo).toSet(),
          {'literal', 'morfologia', 'parafrasis'});
    });

    test('validar detecta referencias rotas y repetidos', () {
      final roto = Banco.desdeJson(jsonDecode('''{
        "version": "x", "ahora": "2026-01-01T00:00:00",
        "documentos": [{"id": "d", "nombre": "n", "idioma": "es",
          "fragmentos": [{"id": "f", "texto": "t"}, {"id": "f", "texto": "u"}]}],
        "busqueda": [{"id": "c", "idioma": "es", "tipo": "literal",
          "pregunta": "p", "relevantes": ["z"]}],
        "respuestas": [{"id": "c", "idioma": "es", "pregunta": "p",
          "esperado": [], "fuente": "z"}]
      }''') as Map<String, dynamic>);
      expect(roto.validar(), hasLength(5));
    });
  });

  group('evaluadores', () {
    test('evaluarBusqueda puntúa lo que devuelve la fuente', () async {
      final fuente = ConocimientoFalso([_f('x'), _f('r'), _f('y')]);
      final r = await evaluarBusqueda(fuente, [
        const CasoBusqueda(
            id: 'c',
            idioma: 'es',
            tipo: 'literal',
            pregunta: 'p',
            relevantes: ['r']),
      ]);
      expect(r.single.devueltos, ['x', 'r', 'y']);
      expect(r.single.recall, 1);
      expect(r.single.rangoReciproco, 0.5);
      expect(fuente.consultas, ['p']);
    });

    test('evaluarHerramientas usa la fecha fija', () {
      final r = evaluarHerramientas([
        const CasoHerramienta(
            id: 'a',
            idioma: 'es',
            pregunta: '¿Cuánto es 12*7 + 3?',
            herramienta: 'calculadora',
            esperado: '87'),
        const CasoHerramienta(
            id: 'b',
            idioma: 'es',
            pregunta: 'hola',
            herramienta: 'calculadora',
            esperado: '1'),
      ], DateTime(2026, 12, 9));
      expect(r[0].acierto, isTrue);
      expect(r[1].acierto, isFalse);
      expect(r[1].obtenido, isEmpty);
    });

    test('evaluarRespuestas mide acierto, fuente y regurgitación', () async {
      final banco = Banco.desdeJson(jsonDecode('''{
        "version": "t", "ahora": "2026-01-01T00:00:00",
        "documentos": [{"id": "d", "nombre": "manual_cafetera.pdf",
          "idioma": "es", "fragmentos": [{"id": "f1", "texto": "t",
          "pagina": 2}]}],
        "respuestas": [
          {"id": "r1", "idioma": "es", "pregunta": "p",
           "esperado": ["tres meses"], "fuente": "f1"}]
      }''') as Map<String, dynamic>);
      final motor = MotorFalso(
          tokens: ['Cada ', 'tres meses ', '(manual cafetera, pág. 2).']);
      final asistente = Asistente(
        motor: motor,
        config: const ConfigAsistente(
            instrucciones: _instrucciones, mensajeSinModelo: _sinModelo),
        conocimiento: ConocimientoFalso([
          Fragmento(
              id: 'f1',
              documentoId: 'd',
              documento: 'manual_cafetera.pdf',
              texto: 'Cada tres meses.',
              metadata: const {'page': 2}),
        ]),
      );
      final r = await evaluarRespuestas(asistente, banco, banco.respuestas);
      final x = r.single;
      expect(x.correcta, isTrue);
      expect(x.fuenteRecuperada, isTrue);
      expect(x.mencionaFuente, isTrue);
      expect(x.repiteInstrucciones, isFalse);
      expect(x.eventos, 3);
      expect(x.primerTokenMs, isNotNull);
      expect(x.error, isNull);
    });

    test('evaluarRespuestas corta una generación sin fin', () async {
      final banco = Banco.desdeJson(jsonDecode('''{
        "version": "t", "ahora": "2026-01-01T00:00:00",
        "respuestas": [{"id": "r1", "idioma": "es", "pregunta": "p",
          "esperado": ["x"]}]
      }''') as Map<String, dynamic>);
      final asistente = Asistente(
        motor: MotorFalso(tokens: ['x'])..sinFin = true,
        config: const ConfigAsistente(
            instrucciones: _instrucciones, mensajeSinModelo: _sinModelo),
      );
      final r = await evaluarRespuestas(asistente, banco, banco.respuestas,
          limite: const Duration(milliseconds: 200));
      expect(r.single.error, contains('sin terminar'));
      expect(r.single.correcta, isFalse);
      expect(r.single.fuenteRecuperada, isNull);
    });
  });

  test('informe: resumen, JSON y Markdown', () async {
    final busq = await evaluarBusqueda(ConocimientoFalso([_f('r')]), [
      const CasoBusqueda(
          id: 'c1',
          idioma: 'pt',
          tipo: 'parafrasis',
          pregunta: 'p',
          relevantes: ['r']),
    ]);
    final inf = Informe(
      banco: 'banco_v1',
      fecha: DateTime(2026, 12, 9),
      entorno: const {'motor': 'falso'},
      k: 3,
      busqueda: busq,
      respuestas: const [],
      herramientas: const [],
    );
    final res = inf.resumen();
    expect((res['busqueda'] as Map)['porIdioma'], contains('pt'));
    expect(res.containsKey('respuestas'), isFalse);
    expect(jsonDecode(inf.toJsonString()), isA<Map>());
    expect(inf.toMarkdown(), contains('pt'));
  });
}
