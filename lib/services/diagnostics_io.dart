// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/diagnostics_io.dart
//
// Variante NATIVA de la instrumentación de diagnóstico: memoria residente (RSS)
// vía `dart:io` (`ProcessInfo`). La selecciona `diagnostics.dart`. Barata y
// segura (nunca lanza).

import 'dart:io';
import 'package:logging/logging.dart';

final Logger _memLog = Logger('MEMORY');

int _mb(int bytes) => (bytes / (1024 * 1024)).round();

/// Registra la memoria residente actual (RSS) y el pico (maxRss) con una
/// etiqueta. Se usa para seguir el consumo antes/después de cargar el modelo,
/// durante la importación y en la generación. Nunca lanza.
void logMemory(String tag) {
  try {
    _memLog.info('[MEMORY] $tag  rss=${_mb(ProcessInfo.currentRss)}MB  '
        'max=${_mb(ProcessInfo.maxRss)}MB');
  } catch (_) {
    // ProcessInfo puede no estar disponible en alguna plataforma: se ignora.
  }
}

/// RSS actual en MB (o -1 si no está disponible). Para incluir en otros logs.
int currentRssMb() {
  try {
    return _mb(ProcessInfo.currentRss);
  } catch (_) {
    return -1;
  }
}
