// web/drift_worker.dart
//
// Entrypoint del **worker de drift** para el backend WASM de la base de datos en
// web. Hospeda la DB en un hilo de fondo (mejor rendimiento). Lo referencia
// `lib/services/database/connection/connection_web.dart` como `drift_worker.dart.js`.
//
// Compilar (con toolchain) tras cualquier cambio:
//   dart compile js -O4 web/drift_worker.dart
// Genera `web/drift_worker.dart.js` (el fichero servido; este .dart es la fuente).

import 'package:drift/wasm.dart';

void main() => WasmDatabase.workerMainForOpen();
