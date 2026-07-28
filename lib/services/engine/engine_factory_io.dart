// lib/services/engine/engine_factory_io.dart
//
// Variante NATIVA (escritorio/móvil) del selector de motor. La elige
// `engine_factory.dart` cuando `dart:js_interop` NO está disponible.

import '../generation_coordinator.dart';
import 'fllama_engine.dart';

/// Crea el motor de inferencia para plataformas nativas: llama.cpp vía `fllama`.
InferenceEngine createInferenceEngine() => FllamaEngine();
