// lib/services/favorites_store.dart
//
// Persistencia de conversaciones favoritas en un fichero JSON propio
// (`favorites.json`). Se usa un fichero —y no una columna de Drift— para no
// forzar un cambio de esquema + regeneración de código generado. Offline, sin
// dependencias nuevas.

import 'dart:convert';
import 'dart:io';

import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class FavoritesStore {
  static final FavoritesStore instance = FavoritesStore._();
  FavoritesStore._();

  final _log = Logger('FavoritesStore');
  Set<String> _ids = {};

  Future<File> _file() async {
    final base = await getApplicationDocumentsDirectory();
    return File(p.join(base.path, 'favorites.json'));
  }

  /// Carga los favoritos desde disco (idempotente; tolerante a fallos).
  Future<void> load() async {
    try {
      final f = await _file();
      if (await f.exists()) {
        final data = jsonDecode(await f.readAsString());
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
      final f = await _file();
      await f.writeAsString(jsonEncode(_ids.toList()));
    } catch (e, st) {
      _log.warning('No se pudieron guardar los favoritos.', e, st);
    }
  }
}
