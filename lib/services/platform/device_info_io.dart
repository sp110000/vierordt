// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/platform/device_info_io.dart
//
// Variante nativa. La RAM se lee de `/proc/meminfo` (Android y Linux). En iOS,
// macOS y Windows aún no se mide (requiere canal nativo): devuelve `null` y el
// catálogo asume un valor conservador.
import 'dart:io';

import '../catalog/model_catalog.dart';

Future<DeviceProfile> readDeviceProfile() async {
  final platform = Platform.operatingSystem;
  int? ramMb;
  if (Platform.isAndroid || Platform.isLinux) {
    try {
      ramMb = parseMemTotalMb(await File('/proc/meminfo').readAsString());
    } catch (_) {
      ramMb = null;
    }
  }
  return DeviceProfile(platform: platform, totalRamMb: ramMb);
}

/// Extrae `MemTotal` (kB) de `/proc/meminfo` y lo devuelve en MB.
int? parseMemTotalMb(String meminfo) {
  final m =
      RegExp(r'^MemTotal:\s+(\d+)\s+kB', multiLine: true).firstMatch(meminfo);
  return m == null ? null : int.parse(m.group(1)!) ~/ 1024;
}
