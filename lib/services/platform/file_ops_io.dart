// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/platform/file_ops_io.dart
//
// Variante NATIVA de las operaciones de fichero (dart:io). La selecciona
// `file_ops.dart`.

import 'dart:io';

/// Borra el fichero en [path] si existe (best-effort; ignora errores).
Future<void> deleteFileIfExists(String path) async {
  try {
    final file = File(path);
    if (await file.exists()) await file.delete();
  } catch (_) {/* ignorar */}
}
