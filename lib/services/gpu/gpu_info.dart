// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// GPUs que ve el motor nativo; en web, ninguna (wllama no usa WebGPU aquí).
export 'gpu_info_io.dart' if (dart.library.js_interop) 'gpu_info_web.dart';
