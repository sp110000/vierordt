// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'dart:io';

import 'package:vierordt_llm/vierordt_llm.dart';

/// Donde el motor es `vierordt_llm` (Android, Linux, Windows).
bool gpuSupported() =>
    Platform.isAndroid || Platform.isLinux || Platform.isWindows;

void configureGpu({required bool allow}) {
  if (gpuSupported()) llamaConfigure(allowGpu: allow);
}

String gpuDevices() => gpuSupported() ? llamaGpuInfo() : '';
