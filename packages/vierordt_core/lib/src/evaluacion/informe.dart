// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// packages/vierordt_core/lib/src/evaluacion/informe.dart
//
// Informe del banco de evaluación: JSON (para comparar ejecuciones) y Markdown
// (para leerlo). Agrega por idioma y por tipo de caso.

import 'dart:convert';

import 'evaluador.dart';
import 'metricas.dart';

class Informe {
  final String banco;
  final DateTime fecha;

  /// Dónde y con qué se midió (plataforma, motor, modelo, búsqueda…).
  final Map<String, String> entorno;
  final int k;
  final List<ResultadoBusqueda> busqueda;
  final List<ResultadoRespuesta> respuestas;
  final List<ResultadoCasoHerramienta> herramientas;

  const Informe({
    required this.banco,
    required this.fecha,
    required this.entorno,
    this.k = 3,
    this.busqueda = const [],
    this.respuestas = const [],
    this.herramientas = const [],
  });

  static String _pct(num v) => '${(v * 100).toStringAsFixed(0)} %';
  static String _dec(num v) => v.toStringAsFixed(2);

  static Map<String, List<T>> _por<T>(List<T> l, String Function(T) clave) {
    final m = <String, List<T>>{};
    for (final x in l) {
      m.putIfAbsent(clave(x), () => []).add(x);
    }
    return m;
  }

  /// Resumen numérico (lo que se compara entre ejecuciones).
  Map<String, Object?> resumen() {
    Map<String, Object?> busq(List<ResultadoBusqueda> l) => {
          'n': l.length,
          'recall': media(l.map((r) => r.recall)),
          'mrr': media(l.map((r) => r.rangoReciproco)),
        };
    Map<String, Object?> resp(List<ResultadoRespuesta> l) {
      final conFuente = l.where((r) => r.fuenteRecuperada != null).toList();
      return {
        'n': l.length,
        'correctas': media(l.map((r) => r.correcta ? 1 : 0)),
        'repiteInstrucciones':
            media(l.map((r) => r.repiteInstrucciones ? 1 : 0)),
        'fuenteRecuperada':
            media(conFuente.map((r) => r.fuenteRecuperada! ? 1 : 0)),
        'mencionaFuente':
            media(conFuente.map((r) => r.mencionaFuente! ? 1 : 0)),
        'primerTokenMsMediana': mediana(l
            .where((r) => r.primerTokenMs != null)
            .map((r) => r.primerTokenMs!)),
        'eventosPorSegundoMediana': mediana(l
            .where((r) => r.eventosPorSegundo != null)
            .map((r) => r.eventosPorSegundo!)),
      };
    }

    Map<String, Object?> herr(List<ResultadoCasoHerramienta> l) =>
        {'n': l.length, 'aciertos': media(l.map((r) => r.acierto ? 1 : 0))};

    return {
      if (busqueda.isNotEmpty)
        'busqueda': {
          'total': busq(busqueda),
          'porIdioma': _por(busqueda, (r) => r.caso.idioma)
              .map((k, v) => MapEntry(k, busq(v))),
          'porTipo': _por(busqueda, (r) => r.caso.tipo)
              .map((k, v) => MapEntry(k, busq(v))),
        },
      if (respuestas.isNotEmpty)
        'respuestas': {
          'total': resp(respuestas),
          'porIdioma': _por(respuestas, (r) => r.caso.idioma)
              .map((k, v) => MapEntry(k, resp(v))),
        },
      if (herramientas.isNotEmpty)
        'herramientas': {
          'total': herr(herramientas),
          'porIdioma': _por(herramientas, (r) => r.caso.idioma)
              .map((k, v) => MapEntry(k, herr(v))),
        },
    };
  }

  Map<String, Object?> toJson() => {
        'banco': banco,
        'fecha': fecha.toIso8601String(),
        'entorno': entorno,
        'k': k,
        'resumen': resumen(),
        'busqueda': [for (final r in busqueda) r.toJson()],
        'respuestas': [for (final r in respuestas) r.toJson()],
        'herramientas': [for (final r in herramientas) r.toJson()],
      };

  String toJsonString() => const JsonEncoder.withIndent('  ').convert(toJson());

  String toMarkdown() {
    final b = StringBuffer()
      ..writeln('# Banco de evaluación · $banco')
      ..writeln()
      ..writeln('Fecha: ${fecha.toIso8601String()}')
      ..writeln();
    for (final e in entorno.entries) {
      b.writeln('- **${e.key}:** ${e.value}');
    }
    b.writeln();

    if (busqueda.isNotEmpty) {
      b
        ..writeln('## Búsqueda (recall@$k y MRR)')
        ..writeln()
        ..writeln('| Grupo | n | recall@$k | MRR |')
        ..writeln('|---|---|---|---|');
      void fila(String g, List<ResultadoBusqueda> l) => b.writeln(
          '| $g | ${l.length} | ${_pct(media(l.map((r) => r.recall)))} | '
          '${_dec(media(l.map((r) => r.rangoReciproco)))} |');
      fila('**Total**', busqueda);
      _por(busqueda, (r) => r.caso.idioma)
          .forEach((k, v) => fila('idioma `$k`', v));
      _por(busqueda, (r) => r.caso.tipo)
          .forEach((k, v) => fila('tipo `$k`', v));
      final fallos = busqueda.where((r) => r.rangoReciproco == 0).toList();
      if (fallos.isNotEmpty) {
        b
          ..writeln()
          ..writeln('Casos sin ningún fragmento relevante en el top-$k: '
              '${fallos.map((r) => '`${r.caso.id}`').join(', ')}');
      }
      b.writeln();
    }

    if (herramientas.isNotEmpty) {
      b
        ..writeln('## Herramientas deterministas')
        ..writeln()
        ..writeln('| Grupo | n | aciertos |')
        ..writeln('|---|---|---|');
      void fila(String g, List<ResultadoCasoHerramienta> l) => b.writeln(
          '| $g | ${l.length} | ${_pct(media(l.map((r) => r.acierto ? 1 : 0)))} |');
      fila('**Total**', herramientas);
      _por(herramientas, (r) => r.caso.idioma)
          .forEach((k, v) => fila('idioma `$k`', v));
      final fallos = herramientas.where((r) => !r.acierto).toList();
      if (fallos.isNotEmpty) {
        b
          ..writeln()
          ..writeln(
              'Fallos: ${fallos.map((r) => '`${r.caso.id}`').join(', ')}');
      }
      b.writeln();
    }

    if (respuestas.isNotEmpty) {
      b
        ..writeln('## Respuestas (búsqueda + modelo)')
        ..writeln()
        ..writeln('| Grupo | n | correctas | repite instrucciones | '
            'fuente en el prompt | menciona la fuente | 1.er token (mediana) | '
            'tokens/s (mediana) |')
        ..writeln('|---|---|---|---|---|---|---|---|');
      void fila(String g, List<ResultadoRespuesta> l) {
        final f = l.where((r) => r.fuenteRecuperada != null).toList();
        final pt = l.where((r) => r.primerTokenMs != null);
        final tps = l.where((r) => r.eventosPorSegundo != null);
        b.writeln('| $g | ${l.length} | '
            '${_pct(media(l.map((r) => r.correcta ? 1 : 0)))} | '
            '${_pct(media(l.map((r) => r.repiteInstrucciones ? 1 : 0)))} | '
            '${f.isEmpty ? '–' : _pct(media(f.map((r) => r.fuenteRecuperada! ? 1 : 0)))} | '
            '${f.isEmpty ? '–' : _pct(media(f.map((r) => r.mencionaFuente! ? 1 : 0)))} | '
            '${pt.isEmpty ? '–' : '${mediana(pt.map((r) => r.primerTokenMs!)).round()} ms'} | '
            '${tps.isEmpty ? '–' : _dec(mediana(tps.map((r) => r.eventosPorSegundo!)))} |');
      }

      fila('**Total**', respuestas);
      _por(respuestas, (r) => r.caso.idioma)
          .forEach((k, v) => fila('idioma `$k`', v));
      b
        ..writeln()
        ..writeln('### Respuestas caso a caso')
        ..writeln();
      for (final r in respuestas) {
        final marca = r.correcta ? '✅' : '❌';
        final extra = [
          if (r.repiteInstrucciones) 'repite instrucciones',
          if (r.fuenteRecuperada == false) 'fuente NO recuperada',
          if (r.error != null) 'error: ${r.error}',
        ];
        final t = r.texto.replaceAll(RegExp(r'\s+'), ' ').trim();
        b.writeln('- $marca `${r.caso.id}` — «${r.caso.pregunta}» → '
            '«${t.length > 160 ? '${t.substring(0, 160)}…' : t}»'
            '${extra.isEmpty ? '' : ' (${extra.join('; ')})'}');
      }
      b.writeln();
    }
    return b.toString();
  }
}
