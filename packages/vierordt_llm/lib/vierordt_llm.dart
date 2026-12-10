// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// API Dart del motor llama.cpp de Vierordt.
//
// Cada modelo vive en un **isolate de trabajo** propio: la carga y la
// generación de llama.cpp son llamadas bloqueantes que, en el isolate de la UI,
// congelarían la app. Los tokens llegan por un `SendPort`. La parada se pide
// desde el isolate llamante con `vllm_stop` (atómica en C), así que corta al
// instante incluso durante el prefill.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:isolate';

import 'package:ffi/ffi.dart';

import 'src/bindings.dart';

/// Parámetros de muestreo de una generación.
class LlamaSampling {
  final int nPredict;
  final double temperature;
  final int topK;
  final double topP;
  final double minP;
  final double repeatPenalty;
  final int repeatLastN;
  final int seed;

  /// Gramática GBNF (símbolo inicial `root`) que la salida debe cumplir, o
  /// `null`. Una gramática inválida hace fallar la generación con
  /// [LlamaException] antes de evaluar nada.
  final String? grammar;

  /// Penalizaciones de presencia y frecuencia (0 = desactivadas).
  final double presencePenalty;
  final double frequencyPenalty;

  const LlamaSampling({
    this.nPredict = 512,
    this.temperature = 0.3,
    this.topK = 40,
    this.topP = 0.95,
    this.minP = 0.05,
    this.repeatPenalty = 1.1,
    this.repeatLastN = 256,
    this.seed = 0xC0FFEE,
    this.grammar,
    this.presencePenalty = 0,
    this.frequencyPenalty = 0,
  });
}

/// Tipo de la caché KV (memoria de la conversación en el modelo). Los
/// cuantizados ocupan menos (q8_0 ≈ mitad, q4_0 ≈ cuarta parte que f16) y
/// necesitan flash attention; si el dispositivo no la admite, el motor vuelve
/// a f16 y lo indica en [LlamaModelInfo.kvRespaldo].
enum KvCacheType { f16, q8_0, q4_0 }

/// Opciones de carga de la ABI 4. Los valores por defecto reproducen la carga
/// de la ABI 3.
class LlamaLoadOptions {
  final bool useMmap;

  /// Mantener el modelo en RAM sin que el sistema lo pase a disco.
  final bool useMlock;

  /// Lote lógico y físico del prefill (0 = 512).
  final int nBatch;
  final int nUbatch;
  final KvCacheType typeK;
  final KvCacheType typeV;

  /// `null` = automático; `true`/`false` = forzar.
  final bool? flashAttn;

  /// Índice de [llamaDevices] para usar SOLO ese dispositivo; -1 = todas las
  /// GPU repartidas por capas. Solo cuenta con `nGpuLayers != 0`.
  final int gpuDevice;

  /// Hilos del prefill (0 = como `nThreads`).
  final int nThreadsBatch;

  const LlamaLoadOptions({
    this.useMmap = true,
    this.useMlock = false,
    this.nBatch = 0,
    this.nUbatch = 0,
    this.typeK = KvCacheType.f16,
    this.typeV = KvCacheType.f16,
    this.flashAttn,
    this.gpuDevice = -1,
    this.nThreadsBatch = 0,
  });
}

/// Un dispositivo de cálculo que ve ggml (CPU, GPU…).
class LlamaDevice {
  final int indice;
  final String nombre;
  final String descripcion;

  /// `cpu`, `gpu`, `igpu` (integrada) o `accel`.
  final String tipo;
  final int libreMb;
  final int totalMb;

  const LlamaDevice({
    required this.indice,
    required this.nombre,
    required this.descripcion,
    required this.tipo,
    required this.libreMb,
    required this.totalMb,
  });

  bool get esGpu => tipo == 'gpu' || tipo == 'igpu';

  factory LlamaDevice.fromJson(Map<String, dynamic> j) => LlamaDevice(
        indice: j['indice'] as int,
        nombre: j['nombre'] as String,
        descripcion: j['descripcion'] as String,
        tipo: j['tipo'] as String,
        libreMb: j['libre_mb'] as int,
        totalMb: j['total_mb'] as int,
      );

  @override
  String toString() => '$nombre ($descripcion, $tipo, $libreMb/$totalMb MB)';
}

/// Datos del modelo cargado y de cómo se cargó (`vllm_model_info`).
class LlamaModelInfo {
  final Map<String, dynamic> raw;
  LlamaModelInfo(this.raw);

  String get descripcion => raw['descripcion'] as String? ?? '';
  int get nParams => raw['n_params'] as int? ?? 0;
  int get tamanoBytes => raw['tamano_bytes'] as int? ?? 0;
  int get nCtxTrain => raw['n_ctx_train'] as int? ?? 0;
  int get nLayer => raw['n_layer'] as int? ?? 0;
  int get nHead => raw['n_head'] as int? ?? 0;
  int get nHeadKv => raw['n_head_kv'] as int? ?? 0;
  int get nEmbd => raw['n_embd'] as int? ?? 0;
  int get nCtx => raw['n_ctx'] as int? ?? 0;
  String get typeK => raw['type_k'] as String? ?? 'f16';
  String get typeV => raw['type_v'] as String? ?? 'f16';

  /// Se pidió KV cuantizada y el motor tuvo que volver a f16.
  bool get kvRespaldo => raw['kv_respaldo'] as bool? ?? false;

  @override
  String toString() => jsonEncode(raw);
}

/// Forma de un modelo leída de la cabecera del GGUF, SIN cargar los pesos:
/// basta para calcular cuánta memoria ocupa la caché KV por token.
class GgufInfo {
  final String arquitectura;
  final int nLayer;
  final int nHead;
  final int nHeadKv;
  final int nEmbd;
  final int keyLength;
  final int valueLength;
  final int nCtxTrain;
  final int tamanoBytes;

  const GgufInfo({
    required this.arquitectura,
    required this.nLayer,
    required this.nHead,
    required this.nHeadKv,
    required this.nEmbd,
    required this.keyLength,
    required this.valueLength,
    required this.nCtxTrain,
    required this.tamanoBytes,
  });

  factory GgufInfo.fromJson(Map<String, dynamic> j) => GgufInfo(
        arquitectura: j['arquitectura'] as String? ?? '',
        nLayer: j['n_layer'] as int? ?? 0,
        nHead: j['n_head'] as int? ?? 0,
        nHeadKv: j['n_head_kv'] as int? ?? 0,
        nEmbd: j['n_embd'] as int? ?? 0,
        keyLength: j['key_length'] as int? ?? 0,
        valueLength: j['value_length'] as int? ?? 0,
        nCtxTrain: j['n_ctx_train'] as int? ?? 0,
        tamanoBytes: j['tamano_bytes'] as int? ?? 0,
      );

  @override
  String toString() => '$arquitectura capas=$nLayer kv=$nHeadKv×'
      '$keyLength/$valueLength ctxTrain=$nCtxTrain ${tamanoBytes ~/ 1048576}MB';
}

/// Lee la cabecera de [path] en un isolate aparte (la del vocabulario puede
/// ocupar decenas de MB). `null` si no es un GGUF legible o no hay librería.
Future<GgufInfo?> llamaGgufInfo(String path) => Isolate.run(() {
      try {
        final p = path.toNativeUtf8();
        final r = VllmBindings.open().ggufInfo(p);
        calloc.free(p);
        if (r == nullptr) return null;
        return GgufInfo.fromJson(
            jsonDecode(r.toDartString()) as Map<String, dynamic>);
      } catch (_) {
        return null;
      }
    });

/// Dispositivos de cálculo (respeta [llamaConfigure]: sin GPU permitida solo
/// aparece la CPU). Inicializa los backends. Lista vacía si la librería no
/// está disponible.
List<LlamaDevice> llamaDevices() {
  try {
    final json = VllmBindings.open().devices().toDartString();
    return (jsonDecode(json) as List)
        .map((e) => LlamaDevice.fromJson(e as Map<String, dynamic>))
        .toList();
  } catch (_) {
    return const [];
  }
}

class LlamaException implements Exception {
  final String message;
  LlamaException(this.message);
  @override
  String toString() => 'LlamaException: $message';
}

/// Versión de llama.cpp compilada en la librería nativa.
String llamaCppBuild() => VllmBindings.open().llamaBuild().toDartString();

/// Permite (o no) cargar el módulo de GPU. Llamar ANTES de cargar ningún
/// modelo: solo cuenta la primera inicialización del proceso. Sin llamarla, no
/// se usa GPU.
void llamaConfigure({required bool allowGpu}) {
  try {
    VllmBindings.open().configure(allowGpu ? 1 : 0);
  } catch (_) {}
}

/// GPUs que ve el motor (p. ej. «NVIDIA GeForce RTX 3060»), separadas por
/// «; ». Vacío si solo hay CPU, si la librería no trae backend de GPU o si no
/// se permitió con [llamaConfigure]. Inicializa los backends.
String llamaGpuInfo() {
  try {
    return VllmBindings.open().gpuInfo().toDartString();
  } catch (_) {
    return '';
  }
}

/// Un modelo GGUF cargado en un isolate de trabajo.
class LlamaModel {
  LlamaModel._(this._isolate, this._commands, this._address, this.chatTemplate,
      this.nCtx, this.info);

  final Isolate _isolate;
  final SendPort _commands;
  final int _address;

  /// Plantilla Jinja incrustada en el GGUF, o `null`.
  final String? chatTemplate;

  /// Tamaño de contexto efectivo (tokens).
  final int nCtx;

  /// Datos del modelo y de la carga (capas, KV, flash attention…).
  final LlamaModelInfo info;

  bool _busy = false;

  /// Tokens del prompt reutilizados de la caché KV en la última generación (el
  /// resto se evaluó). En una conversación, casi todo el prompt se reutiliza.
  int lastReusedTokens = 0;
  bool _disposed = false;
  VllmBindings? _stopBindings;

  /// Carga [path]. `nGpuLayers = 0` (por defecto) usa solo la CPU; `-1`
  /// delega en GPU todo lo posible (Vulkan/Metal, si la librería trae ese
  /// backend y hay dispositivo).
  static Future<LlamaModel> load(String path,
      {int nCtx = 4096,
      int nThreads = 0,
      int nGpuLayers = 0,
      LlamaLoadOptions options = const LlamaLoadOptions()}) async {
    final ready = ReceivePort();
    final isolate =
        await Isolate.spawn(_worker, ready.sendPort, debugName: 'vierordt_llm');
    final events = StreamIterator(ready);
    await events.moveNext();
    final commands = events.current as SendPort;
    commands.send([
      'load',
      path,
      nCtx,
      nThreads,
      nGpuLayers,
      options.useMmap ? 1 : 0,
      options.useMlock ? 1 : 0,
      options.nBatch,
      options.nUbatch,
      options.typeK.index,
      options.typeV.index,
      options.flashAttn == null ? -1 : (options.flashAttn! ? 1 : 0),
      options.gpuDevice,
      options.nThreadsBatch,
    ]);
    await events.moveNext();
    final reply = events.current as List;
    await events.cancel();
    if (reply[0] != 'loaded') {
      isolate.kill(priority: Isolate.immediate);
      throw LlamaException(reply[1] as String);
    }
    return LlamaModel._(
        isolate,
        commands,
        reply[1] as int,
        reply[2] as String?,
        reply[3] as int,
        LlamaModelInfo(jsonDecode(reply[4] as String) as Map<String, dynamic>));
  }

  /// Genera desde [prompt] (ya formateado). Emite fragmentos de texto. Cancelar
  /// la suscripción detiene la generación.
  Stream<String> generate(String prompt,
      {LlamaSampling sampling = const LlamaSampling(),
      List<String> stops = const []}) {
    if (_disposed) throw StateError('Modelo liberado.');
    if (_busy) throw StateError('El modelo ya está generando.');
    _busy = true;
    final port = ReceivePort();
    late final StreamController<String> out;
    out = StreamController<String>(onCancel: () {
      stop();
    });
    port.listen((msg) {
      final m = msg as List;
      switch (m[0]) {
        case 'tok':
          if (!out.isClosed) out.add(m[1] as String);
        case 'done':
          _busy = false;
          lastReusedTokens = m[2] as int;
          port.close();
          final code = m[1] as int;
          if (code < 0 && !out.isClosed) {
            out.addError(LlamaException(_describe(code)));
          }
          out.close();
      }
    });
    _commands.send([
      'gen',
      port.sendPort,
      prompt,
      sampling.nPredict,
      sampling.temperature,
      sampling.topK,
      sampling.topP,
      sampling.minP,
      sampling.repeatPenalty,
      sampling.repeatLastN,
      sampling.seed,
      stops,
      sampling.grammar,
      sampling.presencePenalty,
      sampling.frequencyPenalty,
    ]);
    return out.stream;
  }

  /// Detiene la generación en curso (también durante el prefill).
  void stop() {
    if (_disposed) return;
    (_stopBindings ??= VllmBindings.open())
        .stop(Pointer<Void>.fromAddress(_address));
  }

  bool get isGenerating => _busy;

  /// Libera el modelo y su isolate.
  Future<void> dispose() async {
    if (_disposed) return;
    stop();
    _disposed = true;
    final done = ReceivePort();
    _commands.send(['free', done.sendPort]);
    await done.first
        .timeout(const Duration(seconds: 30), onTimeout: () => null);
    done.close();
    _isolate.kill(priority: Isolate.beforeNextEvent);
  }

  static String _describe(int code) => switch (code) {
        -2 => 'no se pudo tokenizar el prompt',
        -3 => 'el prompt no cabe en el contexto del modelo',
        -4 => 'fallo al evaluar el modelo',
        -5 => 'gramática GBNF inválida',
        _ => 'error del motor ($code)',
      };
}

// ── Isolate de trabajo ──────────────────────────────────────────────────────

SendPort? _genPort;

int _onToken(Pointer<Utf8> piece, Pointer<Void> user) {
  _genPort?.send(['tok', piece.toDartString()]);
  return 0;
}

void _worker(SendPort ready) {
  final commands = ReceivePort();
  ready.send(commands.sendPort);
  late final VllmBindings b;
  Pointer<Void> model = nullptr;

  commands.listen((msg) {
    final m = msg as List;
    switch (m[0]) {
      case 'load':
        try {
          b = VllmBindings.open();
        } catch (e) {
          ready.send(['error', 'librería nativa no disponible: $e']);
          return;
        }
        final path = (m[1] as String).toNativeUtf8();
        final err = calloc<Uint8>(512).cast<Utf8>();
        final params = calloc<VllmParams>();
        params.ref
          ..nCtx = m[2] as int
          ..nThreads = m[3] as int
          ..nGpuLayers = m[4] as int
          ..useMmap = m[5] as int
          ..useMlock = m[6] as int
          ..nBatch = m[7] as int
          ..nUbatch = m[8] as int
          ..typeK = m[9] as int
          ..typeV = m[10] as int
          ..flashAttn = m[11] as int
          ..gpuDevice = m[12] as int
          ..nThreadsBatch = m[13] as int;
        model = b.load(path, params.ref, err, 512);
        if (model == nullptr) {
          ready.send(['error', err.toDartString()]);
        } else {
          final t = b.chatTemplate(model);
          ready.send([
            'loaded',
            model.address,
            t == nullptr ? null : t.toDartString(),
            b.nCtx(model),
            b.modelInfo(model).toDartString(),
          ]);
        }
        calloc
          ..free(path)
          ..free(err)
          ..free(params);
      case 'gen':
        final reply = m[1] as SendPort;
        _genPort = reply;
        final prompt = (m[2] as String).toNativeUtf8();
        final s = calloc<VllmSampling>();
        s.ref
          ..nPredict = m[3] as int
          ..temperature = m[4] as double
          ..topK = m[5] as int
          ..topP = m[6] as double
          ..minP = m[7] as double
          ..repeatPenalty = m[8] as double
          ..repeatLastN = m[9] as int
          ..seed = m[10] as int
          ..presencePenalty = m[13] as double
          ..frequencyPenalty = m[14] as double;
        final grammar = m[12] as String?;
        s.ref.grammar = grammar == null ? nullptr : grammar.toNativeUtf8();
        final stops = (m[11] as List).cast<String>();
        final arr = calloc<Pointer<Utf8>>(stops.isEmpty ? 1 : stops.length);
        for (var i = 0; i < stops.length; i++) {
          arr[i] = stops[i].toNativeUtf8();
        }
        final cb = NativeCallable<TokenCbNative>.isolateLocal(_onToken,
            exceptionalReturn: 1);
        final code = b.generate(model, prompt, s.ref, arr, stops.length,
            cb.nativeFunction, nullptr);
        cb.close();
        for (var i = 0; i < stops.length; i++) {
          calloc.free(arr[i]);
        }
        if (s.ref.grammar != nullptr) calloc.free(s.ref.grammar);
        calloc
          ..free(arr)
          ..free(s)
          ..free(prompt);
        _genPort = null;
        reply.send(['done', code, b.lastReused(model)]);
      case 'free':
        if (model != nullptr) b.free(model);
        model = nullptr;
        (m[1] as SendPort).send(true);
        commands.close();
    }
  });
}

// ── Embeddings ──────────────────────────────────────────────────────────────

/// Modelo de **embeddings** GGUF (p. ej. multilingual-e5-small) en su propio
/// isolate: genera los vectores de la búsqueda por significado con el mismo
/// llama.cpp que el chat.
class LlamaEmbedder {
  LlamaEmbedder._(this._isolate, this._commands, this.dimension);

  final Isolate _isolate;
  final SendPort _commands;

  /// Dimensión de los vectores (384 en multilingual-e5-small).
  final int dimension;
  bool _disposed = false;
  Future<void> _queue = Future.value();

  static Future<LlamaEmbedder> load(String path, {int nThreads = 0}) async {
    final ready = ReceivePort();
    final isolate = await Isolate.spawn(_embedWorker, ready.sendPort,
        debugName: 'vierordt_embed');
    final events = StreamIterator(ready);
    await events.moveNext();
    final commands = events.current as SendPort;
    commands.send(['load', path, nThreads]);
    await events.moveNext();
    final reply = events.current as List;
    await events.cancel();
    if (reply[0] != 'loaded') {
      isolate.kill(priority: Isolate.immediate);
      throw LlamaException(reply[1] as String);
    }
    return LlamaEmbedder._(isolate, commands, reply[1] as int);
  }

  /// Vector normalizado L2 de [text]. Las llamadas se serializan.
  Future<List<double>> embed(String text) {
    if (_disposed) throw StateError('Embedder liberado.');
    final result = _queue.then((_) async {
      final port = ReceivePort();
      _commands.send(['embed', port.sendPort, text]);
      final reply = await port.first as List;
      port.close();
      if (reply[0] != 'ok') throw LlamaException(reply[1] as String);
      return (reply[1] as List).cast<double>();
    });
    _queue = result.then((_) {}, onError: (_) {});
    return result;
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _queue;
    final done = ReceivePort();
    _commands.send(['free', done.sendPort]);
    await done.first
        .timeout(const Duration(seconds: 30), onTimeout: () => null);
    done.close();
    _isolate.kill(priority: Isolate.beforeNextEvent);
  }
}

void _embedWorker(SendPort ready) {
  final commands = ReceivePort();
  ready.send(commands.sendPort);
  late final VllmBindings b;
  Pointer<Void> e = nullptr;
  Pointer<Float> buf = nullptr;
  var dim = 0;

  commands.listen((msg) {
    final m = msg as List;
    switch (m[0]) {
      case 'load':
        try {
          b = VllmBindings.open();
        } catch (err) {
          ready.send(['error', 'librería nativa no disponible: $err']);
          return;
        }
        final path = (m[1] as String).toNativeUtf8();
        final err = calloc<Uint8>(512).cast<Utf8>();
        e = b.embedLoad(path, m[2] as int, err, 512);
        if (e == nullptr) {
          ready.send(['error', err.toDartString()]);
        } else {
          dim = b.embedDim(e);
          buf = calloc<Float>(dim);
          ready.send(['loaded', dim]);
        }
        calloc
          ..free(path)
          ..free(err);
      case 'embed':
        final reply = m[1] as SendPort;
        final text = (m[2] as String).toNativeUtf8();
        final rc = b.embed(e, text, buf, dim);
        calloc.free(text);
        if (rc < 0) {
          reply.send(['error', 'fallo al generar el embedding ($rc)']);
        } else {
          reply.send(['ok', List<double>.generate(rc, (i) => buf[i])]);
        }
      case 'free':
        if (e != nullptr) b.embedFree(e);
        if (buf != nullptr) calloc.free(buf);
        e = nullptr;
        (m[1] as SendPort).send(true);
        commands.close();
    }
  });
}
