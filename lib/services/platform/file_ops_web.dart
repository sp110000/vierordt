// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/platform/file_ops_web.dart
//
// Variante WEB de las operaciones de fichero: no-op (en el navegador no hay
// ficheros de documentos en disco). La selecciona `file_ops.dart`.

/// No-op en web: no hay ficheros que borrar.
Future<void> deleteFileIfExists(String path) async {}
