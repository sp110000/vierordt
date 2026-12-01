// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/pending_requests.dart
//
// Registro de peticiones asíncronas en vuelo, correlacionadas por un id
// monótono. Dart **puro** (solo `dart:async`, sin Flutter/isolates/ONNX) para
// poder probar la parte delicada de la concurrencia del worker de embeddings
// —correlación por id, fallo individual y fallo masivo al morir el worker— con
// `dart test`.

import 'dart:async';

class PendingRequests<T> {
  int _nextId = 0;
  final Map<int, Completer<T>> _map = {};

  /// Registra [completer] y devuelve su id único.
  int add(Completer<T> completer) {
    final id = _nextId++;
    _map[id] = completer;
    return id;
  }

  /// Resuelve la petición [id] con [value] (no-op si ya no existe).
  void complete(int id, T value) {
    _map.remove(id)?.complete(value);
  }

  /// Falla la petición [id] con [error] (no-op si ya no existe).
  void fail(int id, Object error, [StackTrace? stack]) {
    final c = _map.remove(id);
    if (c != null && !c.isCompleted) c.completeError(error, stack);
  }

  /// Falla **todas** las peticiones pendientes (p. ej. si el worker muere).
  void failAll(Object error, [StackTrace? stack]) {
    final pending = _map.values.toList();
    _map.clear();
    for (final c in pending) {
      if (!c.isCompleted) c.completeError(error, stack);
    }
  }

  int get length => _map.length;
  bool get isEmpty => _map.isEmpty;
}
