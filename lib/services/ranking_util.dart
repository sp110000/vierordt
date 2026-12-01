// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/ranking_util.dart
//
// Utilidades de ordenación para la recuperación léxica. Dart puro (sin
// Flutter/Drift): testeable con `dart test`.

/// Reordena [items] según el orden de [idOrder], usando [idOf] para extraer el
/// identificador de cada elemento.
///
/// Necesario porque `SELECT ... WHERE id IN (...)` de SQL **no garantiza** el
/// orden, pero FTS5 devuelve los IDs ya ordenados por `rank` (BM25). Los IDs de
/// [idOrder] sin elemento correspondiente se omiten; los elementos no listados
/// en [idOrder] no se incluyen.
List<T> orderByIds<T>(
    List<T> items, List<String> idOrder, String Function(T) idOf) {
  final byId = {for (final it in items) idOf(it): it};
  final result = <T>[];
  for (final id in idOrder) {
    final it = byId[id];
    if (it != null) result.add(it);
  }
  return result;
}
