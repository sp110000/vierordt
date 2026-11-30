// GPUs que ve el motor nativo; en web, ninguna (wllama no usa WebGPU aquí).
export 'gpu_info_io.dart' if (dart.library.js_interop) 'gpu_info_web.dart';
