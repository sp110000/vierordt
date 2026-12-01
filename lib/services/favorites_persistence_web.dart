// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/favorites_persistence_web.dart
//
// Variante WEB: favoritos en memoria (no persisten entre recargas). La
// selecciona `favorites_persistence.dart`. FUTURO: usar localStorage/IndexedDB.

String? _memory;

/// Lee el JSON crudo de favoritos de la sesión (o null).
Future<String?> readFavoritesRaw() async => _memory;

/// Guarda el JSON crudo de favoritos en memoria de la sesión.
Future<void> writeFavoritesRaw(String data) async {
  _memory = data;
}
