// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// packages/vierordt_core/lib/src/evaluacion/metricas.dart
//
// Métricas del banco de evaluación. Lógica pura y deliberadamente simple: se
// calcula en el dispositivo, sin nube y sin otro modelo que «juzgue». Lo que
// no se puede medir así (calidad de redacción, matices) queda fuera, y se dice.

/// Fracción de los [relevantes] que aparecen entre los [k] primeros de
/// [devueltos] (recall@k). 1 = todos encontrados.
double recallEnK(List<String> devueltos, Iterable<String> relevantes, int k) {
  final r = relevantes.toSet();
  if (r.isEmpty) return 0;
  final top = devueltos.take(k).toSet();
  return top.intersection(r).length / r.length;
}

/// Inverso de la posición del PRIMER relevante en [devueltos] (1 = primero,
/// 0,5 = segundo…; 0 si no aparece). Su media es el MRR.
double rangoReciproco(List<String> devueltos, Iterable<String> relevantes) {
  final r = relevantes.toSet();
  for (var i = 0; i < devueltos.length; i++) {
    if (r.contains(devueltos[i])) return 1 / (i + 1);
  }
  return 0;
}

/// Texto normalizado para comparar: minúsculas, sin acentos ni signos, con
/// los espacios colapsados.
String normalizar(String s) {
  const de = 'áàâäãåéèêëíìîïóòôöõúùûüçñ';
  const a = 'aaaaaaeeeeiiiiooooouuuucn';
  final b = StringBuffer();
  for (final ch in s.toLowerCase().split('')) {
    final i = de.indexOf(ch);
    b.write(i >= 0 ? a[i] : ch);
  }
  return b
      .toString()
      .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ')
      .trim();
}

/// ¿[texto] contiene alguno de los [esperados]? (normalizados y como
/// palabras completas: «22» no casa con «220»).
bool contieneAlguno(String texto, Iterable<String> esperados) {
  final t = ' ${normalizar(texto)} ';
  return esperados.any((e) {
    final n = normalizar(e);
    return n.isNotEmpty && t.contains(' $n ');
  });
}

/// ¿La [respuesta] repite literalmente las [instrucciones] de sistema?
///
/// Detecta el fallo Q1 (`docs/09`): el modelo devuelve sus reglas en vez de
/// responder. Criterio: comparte con las instrucciones al menos una secuencia
/// de [n] palabras seguidas (normalizadas). Con n = 8 una coincidencia casual
/// es muy improbable.
bool repiteInstrucciones(String respuesta, String instrucciones, {int n = 8}) {
  List<String> palabras(String s) =>
      normalizar(s).split(' ').where((w) => w.isNotEmpty).toList();
  final r = palabras(respuesta);
  final ins = palabras(instrucciones);
  if (r.length < n || ins.length < n) return false;
  final gramas = <String>{
    for (var i = 0; i + n <= ins.length; i++) ins.sublist(i, i + n).join(' '),
  };
  for (var i = 0; i + n <= r.length; i++) {
    if (gramas.contains(r.sublist(i, i + n).join(' '))) return true;
  }
  return false;
}

/// Media aritmética (0 si no hay valores).
double media(Iterable<num> v) =>
    v.isEmpty ? 0 : v.fold<double>(0, (a, b) => a + b) / v.length;

/// Mediana (0 si no hay valores).
double mediana(Iterable<num> v) {
  if (v.isEmpty) return 0;
  final l = v.map((e) => e.toDouble()).toList()..sort();
  final m = l.length ~/ 2;
  return l.length.isOdd ? l[m] : (l[m - 1] + l[m]) / 2;
}
