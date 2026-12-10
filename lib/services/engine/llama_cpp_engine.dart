// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/engine/llama_cpp_engine.dart
//
// Motor llama.cpp **actual** (Android, Linux, Windows) a través del paquete
// `vierordt_llm` (interfaz C estable + FFI + isolate de trabajo). Sustituye a
// `fllama` 0.0.1 (llama.cpp antiguo, sin `gemma3`), que queda solo para iOS.
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:logging/logging.dart';
import 'package:vierordt_llm/vierordt_llm.dart';

import 'package:vierordt_core/vierordt_core.dart';
import '../generation_coordinator.dart';
import '../gpu/gpu_settings.dart';
import '../hardware/ajustes_inferencia.dart';
import '../hardware/contexto_auto.dart';
import '../token_bus.dart';

class LlamaCppEngine implements InferenceEngine {
  static final Logger _log = Logger('LlamaCppEngine');

  /// Mismos valores que el motor móvil, para un comportamiento homogéneo.
  static const _sampling = LlamaSampling(
    nPredict: 1024,
    temperature: 0.3,
    repeatPenalty: 1.1,
    repeatLastN: 256,
  );

  /// [muestreo] sobre los valores del motor: lo que el usuario o la petición
  /// no fijan (`null`) queda como en [_sampling].
  @visibleForTesting
  static LlamaSampling samplingFor(Muestreo m) => m.esDelMotor
      ? _sampling
      : LlamaSampling(
          nPredict: m.maxTokens ?? _sampling.nPredict,
          temperature: m.temperatura ?? _sampling.temperature,
          topK: m.topK ?? _sampling.topK,
          topP: m.topP ?? _sampling.topP,
          minP: m.minP ?? _sampling.minP,
          repeatPenalty: m.repeticion ?? _sampling.repeatPenalty,
          repeatLastN: _sampling.repeatLastN,
          seed: m.semilla ?? _sampling.seed,
          grammar: m.gramatica,
          presencePenalty: m.presencia ?? _sampling.presencePenalty,
          frequencyPenalty: m.frecuencia ?? _sampling.frequencyPenalty,
        );

  final Map<double, LlamaModel> _models = {};
  final Map<String, String?> _templates = {};
  final TokenBusStats _stats = TokenBusStats();
  double _nextId = 1;

  @override
  Future<double?> loadContext(String path,
      {required int nCtx,
      required int nThreads,
      required bool useMlock,
      AjustesInferencia ajustes = AjustesInferencia.automaticos}) async {
    try {
      // nCtx llega ya decidido por ModelManager (contexto automático o el del
      // usuario): antes de B3 aquí se duplicaba en escritorio sin que el núcleo
      // lo supiera. nThreads=0: la librería elige (mitad de núcleos: en móvil
      // big.LITTLE evita los núcleos lentos).
      final opciones = opcionesCarga(ajustes, useMlock: useMlock);
      final hilos = ajustes.hilos ?? 0;
      final gpu = GpuSettings.instance;
      final capas = ajustes.capasGpu ?? (gpu.useForThisRun ? -1 : 0);
      LlamaModel model;
      if (capas != 0 && gpu.useForThisRun) {
        await gpu.beginLoad();
        try {
          model = await LlamaModel.load(path,
              nCtx: nCtx,
              nThreads: hilos,
              nGpuLayers: capas,
              options: opciones);
          _log.info('[MODEL] GPU: ${gpu.devices} capas=$capas '
              'dispositivo=${opciones.gpuDevice}');
        } on LlamaException catch (e) {
          // Sin cierre pero con error (memoria de vídeo, driver): a CPU.
          _log.warning('[MODEL] falló con GPU ($e); se reintenta en CPU');
          model = await LlamaModel.load(path,
              nCtx: nCtx, nThreads: hilos, options: opciones);
        }
        await gpu.markLoaded();
      } else {
        model = await LlamaModel.load(path,
            nCtx: nCtx, nThreads: hilos, options: opciones);
      }
      final id = _nextId++;
      _models[id] = model;
      _templates[path] = model.chatTemplate;
      _log.info('[MODEL] llama.cpp ${llamaCppBuild()} nCtx=${model.nCtx} '
          'kv=${opciones.typeK.name}/${opciones.typeV.name} '
          'flash=${opciones.flashAttn ?? "auto"}');
      return id;
    } on LlamaException catch (e) {
      _log.severe('No se pudo cargar $path: $e');
      return null;
    }
  }

  /// Ajustes de carga del usuario → opciones de `vierordt_llm`.
  @visibleForTesting
  static LlamaLoadOptions opcionesCarga(AjustesInferencia a,
          {bool useMlock = false}) =>
      LlamaLoadOptions(
        useMmap: a.mmap ?? true,
        useMlock: a.mlock ?? useMlock,
        nBatch: a.lote ?? 0,
        nUbatch: a.loteFisico ?? 0,
        typeK: KvCacheType.values[(a.tipoK ?? TipoKv.f16).index],
        typeV: KvCacheType.values[(a.tipoV ?? TipoKv.f16).index],
        flashAttn: a.flashAttn,
        gpuDevice: a.dispositivoGpu ?? -1,
        nThreadsBatch: a.hilosPrefill ?? 0,
      );

  @override
  Future<PerfilKv?> leerPerfil(String path) async {
    final g = await llamaGgufInfo(path);
    if (g == null) return null;
    return PerfilKv(
        nLayer: g.nLayer,
        nHeadKv: g.nHeadKv,
        keyLength: g.keyLength,
        valueLength: g.valueLength,
        nCtxTrain: g.nCtxTrain,
        modeloBytes: g.tamanoBytes);
  }

  @override
  int? contextoCargado(double contextId) => _models[contextId]?.nCtx;

  @override
  Future<double?> loadContextFromBytes(Uint8List bytes,
          {required int nCtx, required int nThreads}) async =>
      throw UnsupportedError('llama.cpp carga modelos desde disco (ruta).');

  @override
  Future<String?> readChatTemplate(String path) async => _templates[path];

  @override
  Future<void> releaseContext(double contextId) async {
    await _models.remove(contextId)?.dispose();
  }

  @override
  Future<String?> complete(double contextId, String prompt,
      {void Function(String token)? onToken,
      Muestreo muestreo = Muestreo.delMotor}) async {
    final model = _models[contextId];
    if (model == null) throw StateError('Contexto $contextId no cargado.');
    if (model.isGenerating) throw Exception('Context is busy');
    final buf = StringBuffer();
    await for (final piece in model.generate(prompt,
        sampling: samplingFor(muestreo), stops: allStopSequences)) {
      _stats
        ..events += 1
        ..tokensDelivered += 1;
      buf.write(piece);
      onToken?.call(piece);
    }
    _log.info('[GEN] llama.cpp: ${model.lastReusedTokens} tokens del prompt '
        'reutilizados de la caché KV');
    return buf.toString();
  }

  @override
  Future<void> stop(double contextId) async => _models[contextId]?.stop();

  @override
  TokenBusStats get tokenBusStats => _stats;
}
