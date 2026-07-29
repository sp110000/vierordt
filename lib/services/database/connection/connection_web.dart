// lib/services/database/connection/connection_web.dart
//
// Variante WEB del backend de drift: sqlite3 compilado a **WebAssembly** con
// persistencia en el navegador (OPFS/IndexedDB según soporte). No arrastra
// `dart:io` ni el FFI de sqlite3. La selecciona `connection.dart`.
//
// ⚠️ Requiere DOS assets en `web/` que drift NO incluye por defecto:
//   1) `web/sqlite3.wasm`
//        Descargar de la release de drift que coincida con la versión del
//        `pubspec.lock` (hoy **drift 2.31.0**):
//        https://github.com/simolus3/drift/releases/tag/drift-2.31.0
//   2) `web/drift_worker.dart.js`
//        Se genera compilando `web/drift_worker.dart` (incluido en el repo):
//          dart compile js -O4 web/drift_worker.dart
//
// El dev-server de Flutter sirve `.wasm` con `Content-Type: application/wasm`
// automáticamente; un servidor de producción debe configurarlo. Si falta el
// `sqlite3.wasm`, el servidor devuelve el `index.html` de fallback y el navegador
// falla con: "Incorrect response MIME type. Expected 'application/wasm'".

import 'package:drift/drift.dart';
import 'package:drift/wasm.dart';

/// Abre la base de datos con el backend WASM de drift.
QueryExecutor openConnection() {
  return LazyDatabase(() async {
    final result = await WasmDatabase.open(
      databaseName: 'vierordt_v2',
      sqlite3Uri: Uri.parse('sqlite3.wasm'),
      driftWorkerUri: Uri.parse('drift_worker.dart.js'),
    );
    return result.resolvedExecutor;
  });
}
