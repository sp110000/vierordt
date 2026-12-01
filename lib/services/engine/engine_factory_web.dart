// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/engine/engine_factory_web.dart
//
// Variante WEB del selector de motor. La elige `engine_factory.dart` cuando
// `dart:js_interop` está disponible (Flutter web). No importa `fllama`.

import '../generation_coordinator.dart';
import 'web_llama_engine.dart';

/// Crea el motor de inferencia para Flutter web: un motor GGUF que correría en
/// el navegador (WebAssembly/WebGPU). Hoy es un ESQUELETO no funcional (ver
/// [WebLlamaEngine]).
InferenceEngine createInferenceEngine() => WebLlamaEngine();
