// lib/services/model_manager.dart

import 'dart:async';
import 'dart:io';
import 'package:logging/logging.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

// Placeholder para tu librería de llama.cpp.
// Asumimos que tiene métodos para inicializar, generar y liberar.
import 'package:fllama/fllama.dart';

import 'model_downloader.dart';
import 'generation_coordinator.dart';
import 'generation_trace.dart';
import 'diagnostics.dart';
import 'token_bus.dart';

// TAREA 4a: Registro de modelos
enum ModelId { general, diagnostico, tratamiento, protocolo }

enum ModelState {
  notDownloaded,
  downloading,
  downloaded,
  loading,
  ready,
  unloading,
  error
}

class ModelConfig {
  final ModelId id;
  final String fileName;

  /// URL completa de descarga del modelo. Vacía = sin configurar.
  final String url;

  /// Checksum SHA-256 esperado (hex). null = descarga sin verificación.
  final String? sha256;

  final String displayName;
  final int estimatedSizeMb;
  final bool isRequired;

  const ModelConfig({
    required this.id,
    required this.fileName,
    required this.url,
    this.sha256,
    required this.displayName,
    required this.estimatedSizeMb,
    this.isRequired = false,
  });

  ModelConfig copyWith({String? url, String? sha256}) => ModelConfig(
        id: id,
        fileName: fileName,
        url: url ?? this.url,
        sha256: sha256 ?? this.sha256,
        displayName: displayName,
        estimatedSizeMb: estimatedSizeMb,
        isRequired: isRequired,
      );
}

// TAREA 4: Gestor de Modelos
class ModelManager extends ChangeNotifier {
  static final ModelManager instance = ModelManager._();
  ModelManager._();

  final _log = Logger('ModelManager');

  /// Tamaño de contexto (tokens) al cargar el modelo. Acotado a 2048 para
  /// contener la memoria del KV cache en móvil (2048 cubre el prompt RAG
  /// ~1.1k tokens + la respuesta 512). Con Qwen2.5 1.5B (~1 GB) hay holgura de
  /// sobra en gama media; el límite se mantiene por prudencia de memoria.
  static const int _contextSize = 2048;

  // --- Configuración de modelos ---
  //
  // Registro por defecto. Las URLs y checksums son CONFIGURABLES:
  //   - editando este mapa, o
  //   - en runtime con configureModels() (p. ej. otra región/servidor espejo).
  //
  // NOTA DE PRODUCCIÓN: rellena `sha256` con el checksum real de cada modelo
  // para activar la verificación de integridad. Con `sha256: null` la descarga
  // funciona pero NO se verifica (se registra un aviso por log).
  static final Map<ModelId, ModelConfig> _defaultModels = {
    ModelId.general: const ModelConfig(
      id: ModelId.general,
      fileName: 'general.gguf',
      // Qwen2.5-1.5B-Instruct (GGUF). La plantilla de chat (ChatML) y los stops
      // del motor están afinados para Qwen (ver LLMEngine). Modelo ligero (~1 GB
      // en Q4_K_M): apto para gama media (p. ej. Samsung A24), a diferencia de
      // Phi-3 Mini (3.8B) que saturaba la memoria. La URL es de referencia (repo
      // oficial de Qwen); el uso primario es **sideload** de `general.gguf`.
      url:
          'https://huggingface.co/Qwen/Qwen2.5-1.5B-Instruct-GGUF/resolve/main/qwen2.5-1.5b-instruct-q4_k_m.gguf',
      sha256:
          null, // TODO(config): fijar el SHA-256 real para verificar integridad.
      displayName: 'Motor General (Qwen2.5 1.5B)',
      // Se mantiene un umbral bajo a propósito: `isDownloaded` solo lo usa como
      // suelo para descartar descargas truncadas; así acepta cualquier cuant.
      // del modelo ya presente (sideload) sin rechazarlo.
      estimatedSizeMb: 640,
      isRequired: true,
    ),
    // Modelos especializados: sin URL por defecto (aún no publicados).
    // Un intento de descarga produce un error claro "modelo no configurado".
    ModelId.diagnostico: const ModelConfig(
      id: ModelId.diagnostico,
      fileName: 'diagnostico.gguf',
      url: '',
      displayName: 'Motor de Diagnóstico',
      estimatedSizeMb: 640,
    ),
    ModelId.tratamiento: const ModelConfig(
      id: ModelId.tratamiento,
      fileName: 'tratamiento.gguf',
      url: '',
      displayName: 'Motor de Tratamiento',
      estimatedSizeMb: 800,
    ),
    ModelId.protocolo: const ModelConfig(
      id: ModelId.protocolo,
      fileName: 'protocolo.gguf',
      url: '',
      displayName: 'Motor de Protocolos',
      estimatedSizeMb: 800,
    ),
  };

  /// Configuración activa de modelos (copia mutable del registro por defecto).
  final Map<ModelId, ModelConfig> models = Map.of(_defaultModels);

  /// Sobreescribe la configuración de uno o varios modelos (URL, checksum...).
  /// Permite cambiar la fuente de descarga sin recompilar.
  void configureModels(Map<ModelId, ModelConfig> overrides) {
    models.addAll(overrides);
    notifyListeners();
  }

  // TAREA 4b: Estado de cada modelo
  final Map<ModelId, ModelState> _states = {};
  final Map<ModelId, double> _downloadProgress = {};
  final Map<ModelId, ModelDownloader> _downloaders = {};
  final Map<ModelId, String> _errorMessages = {};

  // --- Gestión de Memoria ---
  // Contexto nativo cargado por modelo: el identificador que devuelve
  // `_engine.loadContext` y que consumen `_engine.complete/stop/releaseContext`.
  final Map<ModelId, double> _contexts = {};
  final Map<ModelId, DateTime> _lastUsed = {};
  final Map<ModelId, bool> _isGenerating = {};
  Timer? _autoUnloadTimer;

  /// Motor de inferencia activo (hoy: llama.cpp nativo vía `_FllamaEngine`).
  ///
  /// **Toda** la interacción con el backend de inferencia —cargar/soltar
  /// contexto, generar, abortar— pasa por esta interfaz [InferenceEngine]. Es la
  /// costura por la que una implementación alternativa (p. ej. un motor WASM
  /// para Flutter web que también lea GGUF) se conectaría **sin tocar** el resto
  /// del `ModelManager`.
  final InferenceEngine _engine = _FllamaEngine();

  /// Coordinador de generaciones **por contexto**. Serializa las `completion`
  /// nativas y las aborta de forma determinista (`stopCompletion`), evitando el
  /// error nativo `PlatformException(500, context is busy)`. Indexado por
  /// `contextId`, por lo que distintos modelos/contextos se coordinan de forma
  /// independiente (preparado para múltiples motores bajo un mismo manager).
  late final GenerationCoordinator _generation = GenerationCoordinator(
    _engine,
    // Mantiene el flag de "generando" por modelo para el auto-unload.
    onStateChange: (contextId, generating) {
      final id = _modelIdForContext(contextId);
      if (id != null) _isGenerating[id] = generating;
    },
    onStopError: (e, st) =>
        _log.warning('stopCompletion falló al abortar la generación', e, st),
    // Traza estructurada por generación: es la que permite localizar la primera
    // divergencia (carga · prefill · primer token · ritmo) sin adivinar.
    traceFactory: GenerationTrace.start,
  );

  /// Contadores del bus de tokens, para incluirlos en la traza al cerrar una
  /// generación: si el bus vio eventos pero ninguno tenía destinatario, el motor
  /// nativo estaba emitiendo y el fallo está en el enrutado, no en el modelo.
  TokenBusStats get tokenBusStats => _FllamaEngine.tokenStats;

  /// Modelo dueño de un `contextId` (o `null` si no está cargado).
  ModelId? _modelIdForContext(double contextId) {
    for (final entry in _contexts.entries) {
      if (entry.value == contextId) return entry.key;
    }
    return null;
  }

  // --- Getters Públicos ---
  ModelState getState(ModelId id) => _states[id] ?? ModelState.notDownloaded;
  double getProgress(ModelId id) => _downloadProgress[id] ?? 0.0;
  String? getError(ModelId id) => _errorMessages[id];
  bool isModelReady(ModelId id) => getState(id) == ModelState.ready;

  // TAREA 4j: Inicialización
  Future<void> initialize() async {
    _log.info('Inicializando...');
    for (final id in ModelId.values) {
      _states[id] = ModelState.notDownloaded;
      _isGenerating[id] = false;
    }

    await _scanForExistingModels();

    // Lógica de inicialización del modelo general refactorizada para mayor robustez.
    const generalModelId = ModelId.general;
    final generalConfig = models[generalModelId]!;

    try {
      if (getState(generalModelId) == ModelState.downloaded) {
        await loadModel(generalModelId);
      } else if (getState(generalModelId) == ModelState.notDownloaded &&
          generalConfig.isRequired) {
        _log.info(
            'Motor general no encontrado. Iniciando descarga automática.');
        await downloadModel(generalModelId);
        // Solo intentar cargar si la descarga fue exitosa.
        if (getState(generalModelId) == ModelState.downloaded) {
          await loadModel(generalModelId);
        }
      }
    } catch (e, stackTrace) {
      _log.severe('Fallo crítico durante la inicialización del modelo general.',
          e, stackTrace);
      // El estado ya debería estar en 'error' por el fallo en download/load.
    }

    _startAutoUnloadTimer();
    _log.info('Inicialización completa.');
    notifyListeners();
  }

  @override
  void dispose() {
    _autoUnloadTimer?.cancel();
    // Liberar todos los contextos cargados (best-effort, sin await: dispose es
    // síncrono y el proceso puede estar terminando).
    for (final entry in _contexts.entries) {
      try {
        unawaited(_engine.releaseContext(entry.value));
      } catch (e) {
        _log.warning(
            'Error al liberar contexto de ${entry.key.name} en dispose: $e');
      }
    }
    super.dispose();
  }

  // --- Lógica de Estado y Archivos ---

  Future<void> _scanForExistingModels() async {
    for (final config in models.values) {
      if (await isDownloaded(config.id)) {
        _setState(config.id, ModelState.downloaded);
      }
    }
  }

  // TAREA 4c: Rutas de almacenamiento
  Future<String> _modelsDir() async {
    Directory? dir;
    // EN MODO DEBUG, USA UNA CARPETA PÚBLICA PARA FACILITAR LAS PRUEBAS
    if (kDebugMode) {
      _log.warning(
          'MODO DEBUG: Usando almacenamiento externo para modelos. NO USAR EN PRODUCCIÓN.');
      // SOLUCIÓN ROBUSTA Y MULTIPLATAFORMA:
      // getExternalStorageDirectory() es más fiable que getDownloadsDirectory() en móviles.
      // En iOS, apunta a un directorio accesible a través de la app "Archivos".
      // En Android, apunta al almacenamiento primario compartido.
      dir = await getExternalStorageDirectory();
    } else {
      // EN MODO RELEASE, USA LA CARPETA PRIVADA Y SEGURA
      dir = await getApplicationDocumentsDirectory();
    }

    if (dir != null) {
      final modelsPath =
          p.join(dir.path, 'VierordtModels'); // Nombre de carpeta claro
      await Directory(modelsPath).create(recursive: true);
      return modelsPath;
    }
    throw Exception("No se pudo obtener un directorio de almacenamiento.");
  }

  Future<String> getModelPath(ModelId id) async {
    final dir = await _modelsDir();
    return p.join(dir, models[id]!.fileName);
  }

  Future<bool> isDownloaded(ModelId id) async {
    final path = await getModelPath(id);
    final file = File(path);
    if (await file.exists()) {
      // Validación robusta contra crashes nativos por archivos incompletos.
      // Comparamos el tamaño real con un umbral razonable del tamaño esperado.
      // Usamos el 95% para dar un margen a posibles variaciones de compresión.
      final expectedSizeInBytes =
          (models[id]!.estimatedSizeMb * 1024 * 1024) * 0.95;
      final actualSizeInBytes = await file.length();
      return actualSizeInBytes > expectedSizeInBytes;
    }
    return false;
  }

  // TAREA 4d: Descarga de modelos (reanudable + verificación de checksum).
  Future<void> downloadModel(ModelId id,
      {void Function(double progress)? onProgress}) async {
    if (getState(id) == ModelState.downloading) return;

    final config = models[id]!;
    if (config.url.trim().isEmpty) {
      _setState(id, ModelState.error,
          error: 'Modelo no configurado: falta la URL de descarga.');
      return;
    }

    _setState(id, ModelState.downloading);

    final downloader = ModelDownloader();
    _downloaders[id] = downloader;

    try {
      final target = File(await getModelPath(id));
      _log.info('Descargando ${config.displayName} desde ${config.url}');

      final status = await downloader.download(
        url: config.url,
        target: target,
        expectedSha256: config.sha256,
        // Cancelación cooperativa: cuando el estado deja de ser "downloading".
        isCancelled: () => getState(id) != ModelState.downloading,
        onProgress: (progress, received, total) {
          _downloadProgress[id] = progress;
          onProgress?.call(progress);
          notifyListeners();
        },
      );

      if (status == DownloadStatus.completed) {
        _log.info('Descarga de ${config.displayName} completa.');
        _setState(id, ModelState.downloaded);
      } else {
        // Cancelada: cancelDownload ya fijó el estado; se conserva el .part.
        _log.info('Descarga de ${id.name} cancelada (parcial conservado).');
      }
    } on DownloadException catch (e) {
      _log.severe('Fallo al descargar ${config.displayName}: $e');
      if (getState(id) == ModelState.downloading) {
        _setState(id, ModelState.error, error: _friendlyDownloadError(e));
      }
    } catch (e, stackTrace) {
      _log.severe(
          'Error inesperado al descargar ${config.displayName}', e, stackTrace);
      if (getState(id) == ModelState.downloading) {
        _setState(id, ModelState.error, error: e.toString());
      }
    } finally {
      downloader.close();
      _downloaders.remove(id);
      _downloadProgress.remove(id);
    }
  }

  Future<void> cancelDownload(ModelId id) async {
    if (getState(id) != ModelState.downloading) return;
    _log.info('Cancelando descarga de ${id.name}');

    // Cambiar el estado hace que isCancelled() sea true en el descargador.
    _setState(id, ModelState.notDownloaded);
    // Cerrar el cliente aborta el stream si está bloqueado en red.
    _downloaders[id]?.close();
    // Se CONSERVA el fichero .part para permitir reanudar la descarga después.
  }

  Future<void> deleteModel(ModelId id) async {
    await cancelDownload(id); // Detiene la descarga si está en curso.
    if (getState(id) == ModelState.ready) await unloadModel(id);
    final path = await getModelPath(id);
    final file = File(path);
    if (await file.exists()) await file.delete();
    // Elimina también cualquier descarga parcial pendiente de reanudar.
    final partFile = File('$path.part');
    if (await partFile.exists()) await partFile.delete();
    _setState(id, ModelState.notDownloaded);
  }

  /// Traduce una excepción de descarga a un mensaje claro para el usuario.
  String _friendlyDownloadError(DownloadException e) {
    switch (e.kind) {
      case DownloadErrorKind.checksum:
        return 'La descarga se corrompió (checksum no coincide). Reintenta la descarga.';
      case DownloadErrorKind.network:
        return 'Error de red durante la descarga. Verifica tu conexión y reintenta.';
      case DownloadErrorKind.notConfigured:
        return 'Modelo no configurado: falta la URL de descarga.';
      case DownloadErrorKind.io:
        return 'No se pudo guardar el archivo del modelo en el dispositivo.';
    }
  }

  // TAREA 4e: Carga en memoria
  Future<void> loadModel(ModelId id) async {
    if (getState(id) != ModelState.downloaded) {
      throw StateError(
          'El modelo ${id.name} no está descargado. Estado actual: ${getState(id)}');
    }
    _setState(id, ModelState.loading);
    try {
      final path = await getModelPath(id);
      final sizeMb = await _fileSizeMb(path);
      // La RUTA importa para el diagnóstico, no es adorno: el modelo se mapea
      // con `mmap` (useMmap por defecto) y en modo debug vive en almacenamiento
      // **externo** (`_modelsDir`, más abajo), que en Android es un volumen
      // emulado por FUSE. Los fallos de página del prefill a través de FUSE son
      // mucho más caros que sobre el almacenamiento interno, así que el tiempo
      // hasta el primer token depende de dónde esté el fichero.
      _log.info('[MODEL] Cargando ${id.name} (${sizeMb}MB) nCtx=$_contextSize '
          'useMlock=false ruta=$path');
      logMemory('antes-de-cargar:${id.name}');
      final sw = Stopwatch()..start();

      final contextId = await _engine.loadContext(
        path,
        nCtx: _contextSize,
        nThreads: 4,
        // `useMlock=false` (no fijar los pesos en RAM) + `nCtx` acotado evitan el
        // OOM que sí provocaba un modelo pesado como Phi-3 Mini (~2.3 GB fijados
        // + ~1.5 GB de KV cache a 4096 → ~4.5 GB → Android mataba el proceso).
        // Con Qwen2.5 1.5B (~1 GB) hay holgura, pero la política se mantiene por
        // prudencia (permite paginar mmap bajo presión de memoria).
        useMlock: false,
      );

      sw.stop();
      logMemory('tras-cargar:${id.name}');

      if (contextId == null) {
        throw Exception('Fallo al inicializar el contexto del modelo.');
      }

      _contexts[id] = contextId;
      _setState(id, ModelState.ready);
      _log.info('[MODEL] ${id.name} listo en ${sw.elapsedMilliseconds}ms');
    } catch (e, stackTrace) {
      // Punto más probable de un fallo nativo si el fichero está corrupto o no
      // hay memoria suficiente (aunque un OOM real mata el proceso sin llegar aquí).
      const errorMessage =
          'Fallo al cargar el modelo. El archivo puede estar corrupto o incompleto. '
          'Por favor, elimínelo y descárguelo de nuevo.';
      _log.severe(
          '[MODEL][CRASH] Error al cargar ${id.name}: $errorMessage '
          '| rss=${currentRssMb()}MB',
          e,
          stackTrace);
      _setState(id, ModelState.error, error: errorMessage);
      rethrow;
    }
  }

  /// Tamaño del fichero en MB (o -1 si no existe/no accesible).
  Future<int> _fileSizeMb(String path) async {
    try {
      final f = File(path);
      if (await f.exists()) return (await f.length() / (1024 * 1024)).round();
    } catch (_) {/* ignorar */}
    return -1;
  }

  // TAREA 4f: Descarga de memoria
  ///
  /// Con [force] se libera también un modelo `isRequired`. `isRequired` significa
  /// "debe estar **disponible**" (descargado en disco), **no** "no puede salir de
  /// RAM": `getContext` lo vuelve a cargar solo cuando haga falta (estado
  /// `downloaded` → `loadModel`). Se usa al ir a segundo plano o bajo presión de
  /// memoria, donde retener ~1,1 GB hace que Android mate el proceso.
  Future<void> unloadModel(ModelId id, {bool force = false}) async {
    if (getState(id) != ModelState.ready) return;
    if (models[id]!.isRequired && !force) {
      _log.info('No se puede descargar el modelo general requerido.');
      return;
    }
    _setState(id, ModelState.unloading);
    try {
      final contextId = _contexts[id];
      if (contextId != null) {
        await _engine.releaseContext(contextId);
      }
      _contexts.remove(id);
      _setState(id, ModelState.downloaded);
      _log.info('Modelo ${id.name} descargado de memoria.');
    } catch (e, stackTrace) {
      _log.severe('Error al descargar ${id.name}', e, stackTrace);
      _setState(id, ModelState.error, error: e.toString());
    }
  }

  /// Libera de RAM **todos** los contextos cargados (incluido el general).
  ///
  /// Pensado para dos señales del sistema en gama baja (4 GB): la app pasa a
  /// segundo plano y la advertencia de presión de memoria. Un contexto de
  /// Qwen2.5-1.5B ocupa ~1,1 GB; si se retiene mientras la app está en segundo
  /// plano, Android mata el proceso (síntoma observado en A24: `lifecycle:paused`
  /// con `rss≈480MB max≈1154MB` → `memory-pressure` → *Lost connection to device*).
  ///
  /// **Nunca** interrumpe una generación en curso (`_isGenerating`): abortar la
  /// `completion` nativa liberando su contexto provocaría un fallo nativo. Los
  /// modelos omitidos se liberarán en el siguiente ciclo de auto-unload.
  /// La recarga es transparente: `getContext` vuelve a cargar bajo demanda.
  Future<void> releaseAllContexts({String reason = 'sin especificar'}) async {
    final loaded =
        ModelId.values.where((id) => getState(id) == ModelState.ready).toList();
    if (loaded.isEmpty) return;

    final skipped = <String>[];
    for (final id in loaded) {
      if (_isGenerating[id] == true) {
        skipped.add(id.name);
        continue;
      }
      await unloadModel(id, force: true);
    }
    _log.info('[MEMORY] Contextos liberados ($reason): '
        '${loaded.length - skipped.length}/${loaded.length}'
        '${skipped.isEmpty ? '' : ' — omitidos por generación en curso: '
            '${skipped.join(", ")}'}');
  }

  // TAREA 4g: Carga bajo demanda. Devuelve el `contextId` del modelo cargado.
  Future<double?> getContext(ModelId id) async {
    switch (getState(id)) {
      case ModelState.ready:
        return _contexts[id];
      case ModelState.downloaded:
        await loadModel(id);
        return _contexts[id];
      case ModelState.loading:
        _log.info('Esperando a que ${id.name} termine de cargar...');
        return Future.any([
          _waitForState(id, ModelState.ready, const Duration(seconds: 30)),
          Future.delayed(const Duration(seconds: 30)).then((_) =>
              throw TimeoutException(
                  'Timeout esperando la carga del modelo ${id.name}'))
        ]).then((_) => _contexts[id]);
      default:
        throw StateError(
            'El modelo ${id.name} no está disponible para obtener contexto. Estado: ${getState(id)}');
    }
  }

  // --- Lógica de Inferencia y Ciclo de Vida ---

  void markUsed(ModelId id) {
    _lastUsed[id] = DateTime.now();
  }

  /// Inicia la generación de tokens delegando en el [GenerationCoordinator], que
  /// serializa por contexto y aborta con `stopCompletion` al cancelar (evita el
  /// error nativo "context is busy").
  Stream<String> generateStream(
      {required dynamic contextId,
      required String prompt,
      GenerationTrace? trace}) {
    if (contextId == null) {
      final c = StreamController<String>();
      c
        ..addError(StateError('[ModelManager] Contexto no válido.'))
        ..close();
      return c.stream;
    }
    final contextIdDouble = (contextId as num).toDouble();
    return _generation.generate(contextIdDouble, prompt, trace: trace);
  }

  // TAREA 4h: Auto-unload por inactividad
  void _startAutoUnloadTimer() {
    _autoUnloadTimer = Timer.periodic(const Duration(minutes: 5), (timer) {
      _log.info('Ejecutando ciclo de auto-unload...');
      final now = DateTime.now();
      final unloadThreshold = now.subtract(const Duration(minutes: 10));

      for (final id in ModelId.values) {
        if (models[id]!.isRequired ||
            getState(id) != ModelState.ready ||
            _isGenerating[id] == true) {
          continue;
        }
        final lastUsedTime = _lastUsed[id];
        if (lastUsedTime == null || lastUsedTime.isBefore(unloadThreshold)) {
          _log.info('Modelo ${id.name} inactivo. Descargando de memoria...');
          unloadModel(id);
        }
      }
    });
  }

  // --- Utilidades ---

  void _setState(ModelId id, ModelState state, {String? error}) {
    _states[id] = state;
    if (state == ModelState.error) {
      _errorMessages[id] = error ?? 'Error desconocido';
    } else {
      _errorMessages.remove(id);
    }
    notifyListeners();
  }

  Future<void> _waitForState(
      ModelId id, ModelState targetState, Duration timeout) async {
    final completer = Completer<void>();
    Timer? timer;

    void listener() {
      if (getState(id) == targetState) {
        timer?.cancel();
        if (!completer.isCompleted) completer.complete();
        removeListener(listener);
      }
    }

    addListener(listener);
    timer = Timer(timeout, () {
      if (!completer.isCompleted) {
        removeListener(listener);
        completer.completeError(TimeoutException(
            'Timeout esperando estado $targetState para ${id.name}'));
      }
    });

    return completer.future;
  }
}

/// Adaptador de `fllama` a la interfaz [InferenceEngine] del coordinador.
class _FllamaEngine implements InferenceEngine {
  static final Logger _log = Logger('FllamaEngine');

  /// Tope de tokens por respuesta. 2048 hacía que TinyLlama generase respuestas
  /// larguísimas en el teléfono (la respuesta se muestra de una vez, así que el
  /// usuario esperaba toda la generación). Un tope de 512 —el *system prompt* ya
  /// pide respuestas concisas— reduce drásticamente la latencia sin recortar una
  /// respuesta clínica normal.
  static const int _maxResponseTokens = 512;

  /// Secuencias de fin de turno de **Qwen2.5 (ChatML)**: `<|im_end|>` cierra el
  /// turno del asistente; `<|endoftext|>` es el EOS del modelo; `<|im_start|>`
  /// se añade por seguridad para cortar si el modelo intenta abrir un turno
  /// nuevo (p. ej. simular al usuario) en vez de terminar.
  static const List<String> _stopSequences = [
    '<|im_end|>',
    '<|endoftext|>',
    '<|im_start|>',
  ];

  /// Temperatura baja para respuestas clínicas **factuales**: el default (0.8)
  /// producía texto con invenciones/divagaciones. 0.3 enfoca la generación.
  static const double _temperature = 0.3;

  /// Penalización por repetición. **Imprescindible con `_temperature` baja:** sin
  /// ella (`fllama` la deja en `1.0` = desactivada) el muestreo casi-avaro entra en
  /// **bucles de repetición** —observado en dispositivo: un token numérico que se
  /// repetía sin fin (`000000…`) y listas que no convergían y se truncaban al llegar
  /// a `_maxResponseTokens`—. `1.1` es el valor clásico de llama.cpp: corta la
  /// degeneración sin dañar la fluidez. Verificado que el nativo la aplica:
  /// `jni.cpp:296` → `sparams.penalty_repeat`.
  static const double _penaltyRepeat = 1.1;

  /// Ventana (nº de tokens recientes) sobre la que actúa la penalización. 256 cubre
  /// repeticiones **estructurales** (p. ej. una lista que se repite), más allá de las
  /// inmediatas que atraparían los 64 por defecto.
  static const int _penaltyLastN = 256;

  /// Bus **único** de tokens para todo el proceso, demultiplexado por
  /// `contextId`.
  ///
  /// ⚠️ No volver a suscribirse/desuscribirse del `EventChannel` por generación
  /// (lo que hacía la versión anterior): en Flutter el manejador de un
  /// `EventChannel` es **global por nombre de canal**, así que el `cancel`
  /// tardío de una generación anterior desmonta el de la generación en curso y
  /// anula el `eventSink` nativo (`FllamaPlugin.kt:157-159`). La consecuencia
  /// observable es exactamente el fallo que se estaba investigando: cero tokens
  /// y `TimeoutException` a los 120 s, de forma **permanente** hasta reiniciar.
  /// Ver `token_bus.dart` para el detalle y `test/token_bus_test.dart` para la
  /// prueba de regresión.
  static final TokenBus _tokens = TokenBus(
    source: () => Fllama.instance()?.onTokenStream,
    onLog: (String message, [Object? e, StackTrace? st]) =>
        _log.severe(message, e, st),
  );

  /// Contadores del bus (diagnóstico).
  static TokenBusStats get tokenStats => _tokens.stats;

  @override
  Future<double?> loadContext(String path,
      {required int nCtx,
      required int nThreads,
      required bool useMlock}) async {
    final context = await Fllama.instance()?.initContext(
      path,
      nCtx: nCtx,
      nThreads: nThreads,
      useMlock: useMlock,
    );
    // fllama devuelve un mapa con la clave numérica `contextId`; el resto de la
    // app solo necesita ese identificador.
    final id = context?['contextId'];
    return (id as num?)?.toDouble();
  }

  @override
  Future<void> releaseContext(double contextId) async {
    await Fllama.instance()?.releaseContext(contextId);
  }

  @override
  Future<String?> complete(double contextId, String prompt,
      {void Function(String token)? onToken}) async {
    TokenSink? sink;

    if (onToken != null) {
      sink = (String token) => onToken(token);
      _tokens.register(contextId, sink);
    }

    try {
      final result = await Fllama.instance()?.completion(
        contextId,
        prompt: prompt,
        nPredict: _maxResponseTokens,
        temperature: _temperature,
        penaltyRepeat:
            _penaltyRepeat, // evita bucles de repetición (000…, listas)
        penaltyLastN: _penaltyLastN,
        stop: _stopSequences,
        emitRealtimeCompletion: onToken != null, // streaming token a token
      );
      return result?['text'] as String?;
    } finally {
      // Contabilidad en Dart: NO toca el canal de plataforma, así que un
      // desregistro tardío nunca puede dejar muda a la generación siguiente.
      if (sink != null) _tokens.unregister(contextId, sink);
    }
  }

  @override
  Future<void> stop(double contextId) async {
    await Fllama.instance()?.stopCompletion(contextId: contextId);
  }
}
