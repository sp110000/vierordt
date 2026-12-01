// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/platform/device_info_web.dart
//
// Variante web. `navigator.deviceMemory` (solo Chromium) da la RAM en GB,
// redondeada y limitada a 8 por privacidad. Si no existe, `null`.
import 'dart:js_interop';

import '../catalog/model_catalog.dart';

@JS('navigator.deviceMemory')
external JSNumber? get _deviceMemoryGb;

Future<DeviceProfile> readDeviceProfile() async {
  int? ramMb;
  try {
    final gb = _deviceMemoryGb?.toDartDouble;
    if (gb != null && gb > 0) ramMb = (gb * 1024).round();
  } catch (_) {
    ramMb = null;
  }
  return DeviceProfile(platform: 'web', totalRamMb: ramMb);
}
