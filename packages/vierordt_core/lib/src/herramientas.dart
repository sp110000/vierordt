// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// packages/vierordt_core/lib/src/herramientas.dart
//
// HERRAMIENTAS DETERMINISTAS. Los modelos pequeños calculan mal: la app
// detecta en la pregunta operaciones, conversiones de unidades y consultas de
// fecha, las resuelve con código exacto y le pasa el RESULTADO al modelo como
// contexto. Funciona igual en todos los motores (nativo y web) y no depende de
// que el modelo sepa «llamar herramientas». Lógica pura y probada.

import 'dart:math' as math;

/// Resultado de una herramienta, listo para el prompt.
class ResultadoHerramienta {
  final String herramienta;
  final String entrada;
  final String resultado;
  const ResultadoHerramienta(this.herramienta, this.entrada, this.resultado);

  @override
  String toString() => '$herramienta: $entrada = $resultado';
}

class Herramientas {
  /// Resultados de todas las herramientas que aplican a [pregunta].
  /// [ahora] se inyecta para poder probar.
  static List<ResultadoHerramienta> ejecutar(String pregunta,
      {DateTime? ahora}) {
    final out = <ResultadoHerramienta>[];
    out.addAll(_calculos(pregunta));
    out.addAll(_conversiones(pregunta));
    final f = _fecha(pregunta, ahora ?? DateTime.now());
    if (f != null) out.add(f);
    return out;
  }

  /// Bloque para el prompt (vacío si no hay resultados).
  static String bloque(List<ResultadoHerramienta> r) {
    if (r.isEmpty) return '';
    final b = StringBuffer('RESULTADOS EXACTOS (calculados por la app, úsalos '
        'tal cual y no los recalcules):\n');
    for (final x in r) {
      b.writeln('- $x');
    }
    return b.toString();
  }

  // ───────────────────────────── Calculadora ──────────────────────────────

  /// Expresiones aritméticas con al menos un operador: `12*7`, `(3+4)/2`,
  /// `2^10`, `15% de 80`, `raíz de 144`.
  static final RegExp _expr = RegExp(
      r'[\(\-]?\d[\d.,]*\s*(?:[\+\-\*/x×÷\^]\s*[\(\-]?\d[\d.,]*\s*\)*\s*)+');
  static final RegExp _porcentaje = RegExp(
      r'(\d[\d.,]*)\s*%\s*(?:de|of|do|da|du|des)\s*(\d[\d.,]*)',
      caseSensitive: false);
  // es «raíz (cuadrada) de», pt «raiz (quadrada) de», fr «racine (carrée)
  // de», en «square root of», y `sqrt(…)`/`√`.
  static final RegExp _raiz = RegExp(
      r'(?:ra[ií]z(?:\s+(?:cuadrada|quadrada))?\s+de|'
      r'racine(?:\s+carr[ée]e)?\s+de|square\s+root\s+of|sqrt\s*\(?|√)'
      r'\s*(\d[\d.,]*)',
      caseSensitive: false);

  static List<ResultadoHerramienta> _calculos(String s) {
    final out = <ResultadoHerramienta>[];
    for (final m in _porcentaje.allMatches(s)) {
      final p = _num(m.group(1)!), b = _num(m.group(2)!);
      if (p != null && b != null) {
        out.add(ResultadoHerramienta('calculadora',
            '${m.group(1)}% de ${m.group(2)}', _fmt(p * b / 100)));
      }
    }
    for (final m in _raiz.allMatches(s)) {
      final v = _num(m.group(1)!);
      if (v != null) {
        out.add(ResultadoHerramienta('calculadora',
            'raíz cuadrada de ${m.group(1)}', _fmt(math.sqrt(v))));
      }
    }
    for (final m in _expr.allMatches(s)) {
      final texto = m.group(0)!.trim();
      // Fechas (1/12/2026) y rangos simples (10-20) no son cálculos.
      if (RegExp(r'^\d{1,2}/\d{1,2}(/\d{2,4})?$').hasMatch(texto)) continue;
      if (RegExp(r'^\d+\s*-\s*\d+$').hasMatch(texto)) continue;
      final v = evaluar(texto);
      if (v != null) {
        out.add(ResultadoHerramienta('calculadora', texto, _fmt(v)));
      }
    }
    return out;
  }

  /// Evalúa una expresión aritmética (+ − × ÷ ^ y paréntesis). `null` si no
  /// es válida. Coma decimal o punto decimal.
  static double? evaluar(String expr) {
    final t = _tokens(expr);
    if (t == null) return null;
    final p = _Parser(t);
    try {
      final v = p.suma();
      if (p.i != t.length || v.isNaN || v.isInfinite) return null;
      return v;
    } catch (_) {
      return null;
    }
  }

  static List<String>? _tokens(String s) {
    final out = <String>[];
    var i = 0;
    s = s.replaceAll('×', '*').replaceAll('÷', '/').replaceAll('x', '*');
    while (i < s.length) {
      final c = s[i];
      if (c.trim().isEmpty) {
        i++;
      } else if ('+-*/^()'.contains(c)) {
        out.add(c);
        i++;
      } else if (RegExp(r'[\d.,]').hasMatch(c)) {
        var j = i;
        while (j < s.length && RegExp(r'[\d.,]').hasMatch(s[j])) {
          j++;
        }
        out.add(s.substring(i, j));
        i = j;
      } else {
        return null;
      }
    }
    return out;
  }

  /// Número con coma o punto decimal; miles con punto si hay coma decimal.
  static double? _num(String s) {
    var t = s.trim();
    if (t.contains(',') && t.contains('.')) {
      t = t.replaceAll('.', '').replaceAll(',', '.');
    } else if (t.contains(',')) {
      t = t.replaceAll(',', '.');
    }
    return double.tryParse(t);
  }

  static String _fmt(double v) {
    if (v == v.roundToDouble() && v.abs() < 1e15) return v.toInt().toString();
    final s = v.toStringAsFixed(4);
    return s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }

  // ─────────────────────────── Conversión de unidades ──────────────────────

  /// Factores a la unidad base de cada magnitud.
  static const Map<String, (String, double)> _unidades = {
    // longitud (m)
    'km': ('longitud', 1000), 'm': ('longitud', 1), 'cm': ('longitud', 0.01),
    'mm': ('longitud', 0.001), 'mi': ('longitud', 1609.344),
    'millas': ('longitud', 1609.344), 'pies': ('longitud', 0.3048),
    'ft': ('longitud', 0.3048), 'pulgadas': ('longitud', 0.0254),
    'in': ('longitud', 0.0254),
    // masa (kg)
    'kg': ('masa', 1), 'g': ('masa', 0.001), 'mg': ('masa', 1e-6),
    'mcg': ('masa', 1e-9), 'µg': ('masa', 1e-9), 'lb': ('masa', 0.45359237),
    'libras': ('masa', 0.45359237), 'oz': ('masa', 0.028349523125),
    // volumen (l)
    'l': ('volumen', 1), 'litros': ('volumen', 1), 'ml': ('volumen', 0.001),
    'cc': ('volumen', 0.001), 'gal': ('volumen', 3.785411784),
    'galones': ('volumen', 3.785411784),
    // tiempo (s)
    'h': ('tiempo', 3600), 'horas': ('tiempo', 3600), 'min': ('tiempo', 60),
    'minutos': ('tiempo', 60), 's': ('tiempo', 1), 'segundos': ('tiempo', 1),
    'días': ('tiempo', 86400), 'dias': ('tiempo', 86400),
    // portugués, francés e inglés (B2 · A3)
    'milhas': ('longitud', 1609.344), 'miles': ('longitud', 1609.344),
    'milles': ('longitud', 1609.344), 'pés': ('longitud', 0.3048),
    'feet': ('longitud', 0.3048), 'pieds': ('longitud', 0.3048),
    'polegadas': ('longitud', 0.0254), 'inches': ('longitud', 0.0254),
    'pouces': ('longitud', 0.0254), 'metros': ('longitud', 1),
    'meters': ('longitud', 1), 'metres': ('longitud', 1),
    'mètres': ('longitud', 1), 'quilômetros': ('longitud', 1000),
    'kilometers': ('longitud', 1000), 'kilomètres': ('longitud', 1000),
    'livres': ('masa', 0.45359237), 'pounds': ('masa', 0.45359237),
    'lbs': ('masa', 0.45359237), 'quilos': ('masa', 1), 'kilos': ('masa', 1),
    'kilograms': ('masa', 1), 'gramas': ('masa', 0.001),
    'grams': ('masa', 0.001), 'grammes': ('masa', 0.001),
    'ounces': ('masa', 0.028349523125), 'onces': ('masa', 0.028349523125),
    'galões': ('volumen', 3.785411784), 'gallons': ('volumen', 3.785411784),
    'liters': ('volumen', 1), 'litres': ('volumen', 1),
    'hours': ('tiempo', 3600), 'heures': ('tiempo', 3600),
    'minutes': ('tiempo', 60), 'seconds': ('tiempo', 1),
    'secondes': ('tiempo', 1), 'days': ('tiempo', 86400),
    'jours': ('tiempo', 86400),
  };

  static final RegExp _conv = RegExp(
      r'(-?\d[\d.,]*)\s*(°?[cfk]|[a-zµíáéèêôõãç]+)\s+'
      r'(?:a|en|to|in|into|para)\s+(°?[cfk]|[a-zµíáéèêôõãç]+)(?!\p{L})',
      caseSensitive: false,
      unicode: true);

  static List<ResultadoHerramienta> _conversiones(String s) {
    final out = <ResultadoHerramienta>[];
    for (final m in _conv.allMatches(s)) {
      final v = _num(m.group(1)!);
      final de = m.group(2)!.toLowerCase(), a = m.group(3)!.toLowerCase();
      if (v == null) continue;
      final t = _temperatura(v, de, a);
      if (t != null) {
        out.add(ResultadoHerramienta(
            'conversión', '${m.group(1)} $de a $a', _fmt(t)));
        continue;
      }
      final ud = _unidades[de], ua = _unidades[a];
      if (ud == null || ua == null || ud.$1 != ua.$1) continue;
      out.add(ResultadoHerramienta(
          'conversión', '${m.group(1)} $de a $a', _fmt(v * ud.$2 / ua.$2)));
    }
    return out;
  }

  static double? _temperatura(double v, String de, String a) {
    String? u(String x) => switch (x.replaceAll('°', '')) {
          'c' => 'c',
          'f' => 'f',
          'k' => 'k',
          _ => null,
        };
    final d = u(de), h = u(a);
    if (d == null || h == null || d == h) return null;
    final c = switch (d) { 'f' => (v - 32) * 5 / 9, 'k' => v - 273.15, _ => v };
    return switch (h) { 'f' => c * 9 / 5 + 32, 'k' => c + 273.15, _ => c };
  }

  // ──────────────────────────────── Fecha ─────────────────────────────────

  // Petición de fecha u hora por idioma. La fecha se escribe en el idioma de
  // la pregunta (para no invitar al modelo a cambiar de idioma); la salida en
  // español no cambia (el prompt está congelado). El español va el ÚLTIMO: su
  // patrón («que día…») también casaría con «Que dia é hoje?».
  // idioma de la pregunta, para no invitar al modelo a cambiar de idioma.
  static final Map<String, RegExp> _pideFecha = {
    'pt': RegExp(
        r'(que\s+(dia|data|horas)\s+(é|e|são|sao)(?!\p{L})|data\s+de\s+hoje|'
        r'dia\s+é\s+hoje|hoje\s+é)',
        caseSensitive: false,
        unicode: true),
    'fr': RegExp(
        r"(quel\s+jour|quelle\s+(est\s+la\s+)?date|quelle\s+heure|"
        r"date\s+d.aujourd.hui|aujourd.hui\s+(c.est|nous\s+sommes))",
        caseSensitive: false),
    'en': RegExp(
        r"(what\s+(day|date|time)\s+is\s+it|what.s\s+the\s+(date|time)|"
        r"what\s+is\s+(the\s+date|today.s\s+date|the\s+time)|today.s\s+date)",
        caseSensitive: false),
    'es': RegExp(
        r'(qu[eé]\s+(d[ií]a|fecha|hora)|fecha\s+de\s+hoy|d[ií]a\s+es\s+hoy|'
        r'hoy\s+es|qu[eé]\s+hora\s+es)',
        caseSensitive: false),
  };

  static const _dias = {
    'es': [
      'lunes',
      'martes',
      'miércoles',
      'jueves',
      'viernes',
      'sábado',
      'domingo'
    ],
    'pt': [
      'segunda-feira',
      'terça-feira',
      'quarta-feira',
      'quinta-feira',
      'sexta-feira',
      'sábado',
      'domingo'
    ],
    'fr': [
      'lundi',
      'mardi',
      'mercredi',
      'jeudi',
      'vendredi',
      'samedi',
      'dimanche'
    ],
    'en': [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday'
    ],
  };
  static const _meses = {
    'es': [
      'enero',
      'febrero',
      'marzo',
      'abril',
      'mayo',
      'junio',
      'julio',
      'agosto',
      'septiembre',
      'octubre',
      'noviembre',
      'diciembre'
    ],
    'pt': [
      'janeiro',
      'fevereiro',
      'março',
      'abril',
      'maio',
      'junho',
      'julho',
      'agosto',
      'setembro',
      'outubro',
      'novembro',
      'dezembro'
    ],
    'fr': [
      'janvier',
      'février',
      'mars',
      'avril',
      'mai',
      'juin',
      'juillet',
      'août',
      'septembre',
      'octobre',
      'novembre',
      'décembre'
    ],
    'en': [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ],
  };

  static ResultadoHerramienta? _fecha(String s, DateTime ahora) {
    String? idioma;
    for (final e in _pideFecha.entries) {
      if (e.value.hasMatch(s)) {
        idioma = e.key;
        break;
      }
    }
    if (idioma == null) return null;
    final hh = ahora.hour.toString().padLeft(2, '0');
    final mm = ahora.minute.toString().padLeft(2, '0');
    final dia = _dias[idioma]![ahora.weekday - 1];
    final mes = _meses[idioma]![ahora.month - 1];
    final d = ahora.day, y = ahora.year;
    final texto = switch (idioma) {
      'en' => '$dia, $mes $d, $y, $hh:$mm',
      'pt' => '$dia, $d de $mes de $y, $hh:$mm',
      'fr' => '$dia $d $mes $y, $hh:$mm',
      _ => '$dia $d de $mes de $y, $hh:$mm',
    };
    return ResultadoHerramienta(
        'reloj del dispositivo', 'fecha y hora actuales', texto);
  }
}

/// Analizador recursivo descendente: suma → producto → potencia → unario.
class _Parser {
  _Parser(this.t);
  final List<String> t;
  int i = 0;

  String? get _ver => i < t.length ? t[i] : null;

  double suma() {
    var v = producto();
    while (_ver == '+' || _ver == '-') {
      final op = t[i++];
      final d = producto();
      v = op == '+' ? v + d : v - d;
    }
    return v;
  }

  double producto() {
    var v = potencia();
    while (_ver == '*' || _ver == '/') {
      final op = t[i++];
      final d = potencia();
      v = op == '*' ? v * d : v / d;
    }
    return v;
  }

  double potencia() {
    final b = unario();
    if (_ver == '^') {
      i++;
      return math.pow(b, potencia()).toDouble(); // asociativa a la derecha
    }
    return b;
  }

  double unario() {
    if (_ver == '-') {
      i++;
      return -unario();
    }
    if (_ver == '(') {
      i++;
      final v = suma();
      if (_ver != ')') throw const FormatException('falta )');
      i++;
      return v;
    }
    final n = _ver;
    if (n == null) throw const FormatException('fin');
    i++;
    final v = Herramientas._num(n);
    if (v == null) throw FormatException('número: $n');
    return v;
  }
}
