// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// packages/vierordt_core/lib/src/evaluacion/evaluador.dart
//
// Ejecuta el banco contra las piezas REALES del núcleo a través de sus
// interfaces: cualquier `FuenteConocimiento` (la búsqueda de la app, un
// reranker…), cualquier `Asistente` (con el motor y el modelo que sea) y las
// `Herramientas`. Así se mide igual hoy (línea base) que tras cada mejora.

import 'dart:async';

import '../asistente.dart';
import '../conocimiento.dart';
import '../entrada.dart';
import '../herramientas.dart';
import 'banco.dart';
import 'metricas.dart';

class ResultadoBusqueda {
  final CasoBusqueda caso;
  final List<String> devueltos;
  final double recall;
  final double rangoReciproco;

  const ResultadoBusqueda(
      this.caso, this.devueltos, this.recall, this.rangoReciproco);

  Map<String, Object?> toJson() => {
        'id': caso.id,
        'idioma': caso.idioma,
        'tipo': caso.tipo,
        'devueltos': devueltos,
        'recall': recall,
        'rr': rangoReciproco,
      };
}

class ResultadoRespuesta {
  final CasoRespuesta caso;
  final String texto;

  /// Contiene alguno de los textos esperados.
  final bool correcta;

  /// El fragmento con la respuesta llegó al prompt (`null` si el caso no
  /// tiene fuente).
  final bool? fuenteRecuperada;

  /// La respuesta nombra el documento o la página de la fuente.
  final bool? mencionaFuente;

  /// Repite las instrucciones de sistema (fallo Q1).
  final bool repiteInstrucciones;
  final int? primerTokenMs;
  final int eventos;
  final double? eventosPorSegundo;
  final String? error;

  const ResultadoRespuesta({
    required this.caso,
    required this.texto,
    required this.correcta,
    required this.fuenteRecuperada,
    required this.mencionaFuente,
    required this.repiteInstrucciones,
    required this.primerTokenMs,
    required this.eventos,
    required this.eventosPorSegundo,
    this.error,
  });

  Map<String, Object?> toJson() => {
        'id': caso.id,
        'idioma': caso.idioma,
        'correcta': correcta,
        'fuenteRecuperada': fuenteRecuperada,
        'mencionaFuente': mencionaFuente,
        'repiteInstrucciones': repiteInstrucciones,
        'primerTokenMs': primerTokenMs,
        'eventos': eventos,
        'eventosPorSegundo': eventosPorSegundo,
        'error': error,
        'texto': texto,
      };
}

class ResultadoCasoHerramienta {
  final CasoHerramienta caso;
  final bool acierto;
  final List<String> obtenido;

  const ResultadoCasoHerramienta(this.caso, this.acierto, this.obtenido);

  Map<String, Object?> toJson() => {
        'id': caso.id,
        'idioma': caso.idioma,
        'acierto': acierto,
        'obtenido': obtenido,
      };
}

/// Búsqueda: por cada caso, los [k] primeros fragmentos de [fuente].
Future<List<ResultadoBusqueda>> evaluarBusqueda(
    FuenteConocimiento fuente, List<CasoBusqueda> casos,
    {int k = 3}) async {
  final out = <ResultadoBusqueda>[];
  for (final c in casos) {
    final r = await fuente.recuperar(c.pregunta, topK: k);
    final ids = [for (final f in r) f.id];
    out.add(ResultadoBusqueda(c, ids, recallEnK(ids, c.relevantes, k),
        rangoReciproco(ids, c.relevantes)));
  }
  return out;
}

/// Herramientas deterministas sobre cada caso, con la fecha fija [ahora].
List<ResultadoCasoHerramienta> evaluarHerramientas(
    List<CasoHerramienta> casos, DateTime ahora) {
  return [
    for (final c in casos)
      () {
        final r = Herramientas.ejecutar(c.pregunta, ahora: ahora);
        final acierto = r.any((x) =>
            x.herramienta == c.herramienta && x.resultado.contains(c.esperado));
        return ResultadoCasoHerramienta(
            c, acierto, [for (final x in r) x.toString()]);
      }(),
  ];
}

/// Asistente completo: cada caso en una conversación nueva.
///
/// Mide el tiempo hasta el primer evento de texto y el ritmo de eventos
/// (≈ tokens: los motores emiten un trozo por token). [limite] corta una
/// generación que no termina.
Future<List<ResultadoRespuesta>> evaluarRespuestas(
  Asistente asistente,
  Banco banco,
  List<CasoRespuesta> casos, {
  Duration limite = const Duration(minutes: 3),
}) async {
  final docDe = <String, DocumentoBanco>{};
  final paginaDe = <String, int?>{};
  for (final d in banco.documentos) {
    for (final f in d.fragmentos) {
      docDe[f.id] = d;
      paginaDe[f.id] = f.pagina;
    }
  }

  final out = <ResultadoRespuesta>[];
  for (final c in casos) {
    final reloj = Stopwatch()..start();
    int? primero;
    var eventos = 0;
    int? ultimo;
    final texto = StringBuffer();
    String? error;
    List<String> fuentes = const [];
    try {
      final r = await asistente.responder(Entrada(c.pregunta), const []);
      fuentes = [for (final f in r.fuentes) f.id];
      await r.tokens.timeout(limite).forEach((t) {
        primero ??= reloj.elapsedMilliseconds;
        ultimo = reloj.elapsedMilliseconds;
        eventos++;
        texto.write(t);
      });
    } on TimeoutException {
      error = 'sin terminar en ${limite.inSeconds} s';
    } catch (e) {
      error = '$e';
    }
    final t = texto.toString();
    final fuente = c.fuente;
    bool? menciona;
    if (fuente != null) {
      final doc = docDe[fuente]!;
      final base = doc.nombre.replaceFirst(RegExp(r'\.[A-Za-z0-9]+$'), '');
      final pag = paginaDe[fuente];
      menciona = contieneAlguno(t, [
        base,
        base.replaceAll('_', ' '),
        if (pag != null) ...[
          'pág. $pag',
          'pag. $pag',
          'página $pag',
          'p. $pag'
        ],
      ]);
    }
    final span = (primero != null && ultimo != null) ? ultimo! - primero! : 0;
    out.add(ResultadoRespuesta(
      caso: c,
      texto: t,
      correcta: error == null && contieneAlguno(t, c.esperado),
      fuenteRecuperada: fuente == null ? null : fuentes.contains(fuente),
      mencionaFuente: menciona,
      repiteInstrucciones:
          repiteInstrucciones(t, asistente.config.instrucciones),
      primerTokenMs: primero,
      eventos: eventos,
      eventosPorSegundo:
          (eventos > 1 && span > 0) ? (eventos - 1) * 1000 / span : null,
      error: error,
    ));
  }
  return out;
}
