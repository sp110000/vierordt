// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/favorites_persistence.dart
//
// Persistencia cruda (String JSON) de favoritos, seleccionada por plataforma con
// imports condicionales. `FavoritesStore` (web-safe) delega aquí y no importa
// `dart:io`.
//   - nativo: fichero `favorites.json` en el directorio de documentos.
//   - web:    en memoria (no persiste entre recargas; degradación aceptable).
export 'favorites_persistence_io.dart'
    if (dart.library.js_interop) 'favorites_persistence_web.dart';
