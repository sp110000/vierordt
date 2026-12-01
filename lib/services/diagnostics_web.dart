// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/diagnostics_web.dart
//
// Variante WEB de la instrumentación de diagnóstico. En el navegador no existe
// `ProcessInfo` (RSS), así que la medición de memoria residente no está
// disponible: la API se mantiene para no condicionar por plataforma en los
// llamadores. La selecciona `diagnostics.dart`.

import 'package:logging/logging.dart';

final Logger _memLog = Logger('MEMORY');

/// Sin equivalente a RSS en web; se registra la etiqueta sin cifra de memoria.
void logMemory(String tag) {
  _memLog.info('[MEMORY] $tag  rss=n/d (web)');
}

/// RSS no disponible en web.
int currentRssMb() => -1;
