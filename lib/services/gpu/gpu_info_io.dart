import 'dart:io';

import 'package:vierordt_llm/vierordt_llm.dart';

/// Donde el motor es `vierordt_llm` (Android, Linux, Windows).
bool gpuSupported() =>
    Platform.isAndroid || Platform.isLinux || Platform.isWindows;

void configureGpu({required bool allow}) {
  if (gpuSupported()) llamaConfigure(allowGpu: allow);
}

String gpuDevices() => gpuSupported() ? llamaGpuInfo() : '';
