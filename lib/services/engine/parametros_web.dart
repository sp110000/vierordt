// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/engine/parametros_web.dart
//
// Traducción PURA (sin js_interop, se prueba con `dart test`) de los ajustes
// de B3 a los parámetros de wllama 3.5.1 (`RawCompletionParams` y
// `LoadModelParams`, web/wllama/esm/types). La consume `WebLlamaEngine` y la
// aplica `web/wllama_glue.js`.

import 'dart:convert';

import 'package:vierordt_core/vierordt_core.dart' show Muestreo;

import '../hardware/ajustes_inferencia.dart';

/// Valores del motor web cuando ni el usuario ni la petición fijan nada (los
/// mismos que antes de B3).
const int webMaxTokens = 512;
const double webTemperatura = 0.3;
const double webRepeticion = 1.1;
const int webVentanaRepeticion = 256;

/// Muestreo → opciones de `createCompletion` (sin `prompt`, `stop` ni
/// callbacks, que pone el puente).
Map<String, Object> muestreoWeb(Muestreo m) => {
      'max_tokens': m.maxTokens ?? webMaxTokens,
      'temperature': m.temperatura ?? webTemperatura,
      'penalty_repeat': m.repeticion ?? webRepeticion,
      'penalty_last_n': webVentanaRepeticion,
      if (m.topK != null) 'top_k': m.topK!,
      if (m.topP != null) 'top_p': m.topP!,
      if (m.minP != null) 'min_p': m.minP!,
      if (m.presencia != null) 'penalty_present': m.presencia!,
      if (m.frecuencia != null) 'penalty_freq': m.frecuencia!,
      if (m.semilla != null) 'seed': m.semilla!,
      if (m.gramatica != null) 'grammar': m.gramatica!,
    };

/// Ajustes de carga → opciones del puente (`parametrosCarga` en el JS). Solo
/// los que aplican en el navegador: mlock, mmap y GPU no existen en WASM.
Map<String, Object> cargaWeb(AjustesInferencia a) => {
      if (a.hilos != null) 'hilos': a.hilos!,
      if (a.lote != null) 'lote': a.lote!,
      if (a.tipoK != null) 'tipoK': a.tipoK!.name,
      if (a.tipoV != null) 'tipoV': a.tipoV!.name,
      if (a.flashAttn != null) 'flashAttn': a.flashAttn!,
    };

String muestreoWebJson(Muestreo m) => jsonEncode(muestreoWeb(m));
String cargaWebJson(AjustesInferencia a) => jsonEncode(cargaWeb(a));
