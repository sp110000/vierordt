// lib/services/database/connection/connection_web.dart
//
// Variante WEB del backend de drift: sqlite3 compilado a **WebAssembly** con
// persistencia en el navegador (OPFS/IndexedDB, según lo que soporte). No
// arrastra `dart:io` ni el FFI de sqlite3. La selecciona `connection.dart`.
//
// ⚠️ NO VERIFICADO. Requiere DOS assets en `web/` que drift NO incluye por
// defecto (ver docs/16 y la guía oficial de drift para web):
//   - `web/sqlite3.wasm`      (el binario de sqlite3 para WASM)
//   - `web/drift_worker.js`   (el worker de drift; generarlo con
//                              `dart run drift_dev make-worker` o descargarlo de
//                              la release de drift correspondiente)
// Sin esos ficheros, `WasmDatabase.open` falla en runtime.

import 'package:drift/drift.dart';
import 'package:drift/wasm.dart';

/// Abre la base de datos con el backend WASM de drift.
QueryExecutor openConnection() {
  return LazyDatabase(() async {
    final result = await WasmDatabase.open(
      databaseName: 'vierordt_v2',
      sqlite3Uri: Uri.parse('sqlite3.wasm'),
      driftWorkerUri: Uri.parse('drift_worker.js'),
    );
    return result.resolvedExecutor;
  });
}
