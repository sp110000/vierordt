// lib/services/engine/engine_factory_io.dart
//
// Variante NATIVA del selector de motor (la elige `engine_factory.dart`).
//   - Android / iOS → `FllamaEngine` (fllama vendorizado, parche T4).
//   - Linux / Windows → `LlamaCppEngine` (llama.cpp actual vía vierordt_llm).
//   - macOS → aún sin motor (D1): falta integrar vierordt_llm con Xcode.
import 'dart:io';

import '../generation_coordinator.dart';
import 'fllama_engine.dart';
import 'llama_cpp_engine.dart';

InferenceEngine createInferenceEngine() =>
    (Platform.isLinux || Platform.isWindows) ? LlamaCppEngine() : FllamaEngine();
