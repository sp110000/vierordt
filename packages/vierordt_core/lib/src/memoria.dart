// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// packages/vierordt_core/lib/src/memoria.dart
//
// MEMORIA a largo plazo: lo que la persona pide recordar («Recuerda que …»).
// El núcleo detecta la petición y pide a la [FuenteMemoria] que la guarde; el
// almacenamiento (y su pantalla) es cosa de cada producto.

/// Lo que el núcleo necesita de una memoria persistente.
abstract interface class FuenteMemoria {
  /// Bloque que se añade a las instrucciones del modelo (vacío si no hay
  /// recuerdos). Debe ser estable mientras no cambien los recuerdos: forma
  /// parte del prefijo del prompt que el motor reutiliza.
  String bloque();

  /// Guarda [texto] como recuerdo.
  Future<void> recordar(String texto);
}

final RegExp _pide = RegExp(
    r'^\s*(?:por\s+favor,?\s+)?recuerda(?:\s+que|:)\s+(.+)$',
    caseSensitive: false,
    dotAll: true);

/// Lo que hay que recordar en [mensaje] («Recuerda que …»), o `null`.
///
/// Hoy solo reconoce español (A3 lo ampliará a más idiomas).
String? extraerRecuerdo(String mensaje) {
  final m = _pide.firstMatch(mensaje);
  if (m == null) return null;
  var t = m.group(1)!.trim();
  t = t.replaceFirst(RegExp(r'[.!]+$'), '');
  if (t.length < 3 || t.length > 400) return null;
  return t[0].toUpperCase() + t.substring(1);
}
