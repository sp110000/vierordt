// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/favorites_store.dart
//
// Persistencia de conversaciones favoritas en un fichero JSON propio
// (`favorites.json`). Se usa un fichero —y no una columna de Drift— para no
// forzar un cambio de esquema + regeneración de código generado. Offline, sin
// dependencias nuevas.

import 'dart:convert';

import 'package:logging/logging.dart';

import 'favorites_persistence.dart';

class FavoritesStore {
  static final FavoritesStore instance = FavoritesStore._();
  FavoritesStore._();

  final _log = Logger('FavoritesStore');
  Set<String> _ids = {};

  /// Carga los favoritos del almacenamiento (idempotente; tolerante a fallos).
  /// El backend (fichero en nativo, memoria en web) lo resuelve
  /// `favorites_persistence.dart`.
  Future<void> load() async {
    try {
      final raw = await readFavoritesRaw();
      if (raw != null) {
        final data = jsonDecode(raw);
        _ids = (data as List).map((e) => e.toString()).toSet();
      }
    } catch (e, st) {
      _log.warning('No se pudieron cargar los favoritos.', e, st);
      _ids = {};
    }
  }

  bool contains(String id) => _ids.contains(id);

  /// Alterna el estado de favorito de [id] y persiste. Devuelve el nuevo estado.
  Future<bool> toggle(String id) async {
    final isFav = !_ids.add(id); // add devuelve false si ya existía
    if (isFav) _ids.remove(id);
    await _save();
    return !isFav;
  }

  /// Elimina [id] de favoritos (p. ej. al borrar la conversación).
  Future<void> remove(String id) async {
    if (_ids.remove(id)) await _save();
  }

  Future<void> _save() async {
    try {
      await writeFavoritesRaw(jsonEncode(_ids.toList()));
    } catch (e, st) {
      _log.warning('No se pudieron guardar los favoritos.', e, st);
    }
  }
}
