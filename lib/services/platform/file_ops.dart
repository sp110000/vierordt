// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/platform/file_ops.dart
//
// Operaciones de fichero mínimas seleccionadas por plataforma (imports
// condicionales). Permite que servicios web-safe (p. ej. `DatabaseService`)
// borren un fichero físico en nativo sin importar `dart:io`, y que en web sea
// un no-op (no hay ficheros de documentos en el navegador).
export 'file_ops_io.dart' if (dart.library.js_interop) 'file_ops_web.dart';
