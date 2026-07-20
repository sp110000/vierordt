// lib/services/model_manager.dart

import 'dart:async';
import 'dart:io';
import 'package:logging/logging.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

// Placeholder para tu librería de llama.cpp.
// Asumimos que tiene métodos para inicializar, generar y liberar.
import 'package:fllama/fllama.dart';

// TAREA 4a: Registro de modelos
enum ModelId { general, diagnostico, tratamiento, protocolo }
enum ModelState { notDownloaded, downloading, downloaded, loading, ready, unloading, error }

class ModelConfig {
  final ModelId id;
  final String fileName;
  final String remoteFileName;
  final String displayName;
  final int estimatedSizeMb;
  final bool isRequired;

  const ModelConfig({
    required this.id,
    required this.fileName,
    required this.remoteFileName,
    required this.displayName,
    required this.estimatedSizeMb,
    this.isRequired = false,
  });
}

// TAREA 4: Gestor de Modelos
class ModelManager extends ChangeNotifier {
  static final ModelManager instance = ModelManager._();
  ModelManager._();

  final _log = Logger('ModelManager');

  // --- Configuración y Estado ---
  static const String _baseUrl = 'https://huggingface.co/microsoft/Phi-3-mini-4k-instruct-gguf/resolve/main/'; // URL base configurable

  final Map<ModelId, ModelConfig> models = {
    ModelId.general: const ModelConfig(
      id: ModelId.general,
      // --- CONFIGURACIÓN DE PRUEBA CON TINYLLAMA ---
      // Ajustado para reconocer el modelo más pequeño usado en desarrollo.
      fileName: 'general.gguf', 
      remoteFileName: 'tinyllama-1.1b-chat-v1.0.Q4_K_M.gguf', // Nombre de referencia
      displayName: 'Motor General (TinyLlama)',
      estimatedSizeMb: 640, // Tamaño aproximado de TinyLlama Q4 (638MB)
      isRequired: true,
    ),
    ModelId.diagnostico: const ModelConfig(
      id: ModelId.diagnostico,
      fileName: 'diagnostico.gguf',
      remoteFileName: 'diag-model-q4.gguf', // Asumimos que este es el nombre remoto
      displayName: 'Motor de Diagnóstico',
      estimatedSizeMb: 640,
    ),
    ModelId.tratamiento: const ModelConfig(
      id: ModelId.tratamiento,
      fileName: 'tratamiento.gguf',
      remoteFileName: 'treat-model-q4.gguf', // Asumimos que este es el nombre remoto
      displayName: 'Motor de Tratamiento',
      estimatedSizeMb: 800,
    ),
    ModelId.protocolo: const ModelConfig(
      id: ModelId.protocolo,
      fileName: 'protocolo.gguf',
      remoteFileName: 'protocol-model-q4.gguf', // Asumimos que este es el nombre remoto
      displayName: 'Motor de Protocolos',
      estimatedSizeMb: 800,
    ),
  };

  // TAREA 4b: Estado de cada modelo
  final Map<ModelId, ModelState> _states = {};
  final Map<ModelId, double> _downloadProgress = {};
  final Map<ModelId, http.Client> _downloadClients = {};
  final Map<ModelId, String> _errorMessages = {};

  // --- Gestión de Memoria ---
  final Map<ModelId, dynamic> _contexts = {};
  final Map<ModelId, DateTime> _lastUsed = {};
  final Map<ModelId, bool> _isGenerating = {};
  Timer? _autoUnloadTimer;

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
      } else if (getState(generalModelId) == ModelState.notDownloaded && generalConfig.isRequired) {
        _log.info('Motor general no encontrado. Iniciando descarga automática.');
        await downloadModel(generalModelId);
        // Solo intentar cargar si la descarga fue exitosa.
        if (getState(generalModelId) == ModelState.downloaded) {
          await loadModel(generalModelId);
        }
      }
    } catch (e, stackTrace) {
      _log.severe('Fallo crítico durante la inicialización del modelo general.', e, stackTrace);
      // El estado ya debería estar en 'error' por el fallo en download/load.
    }

    _startAutoUnloadTimer();
    _log.info('Inicialización completa.');
    notifyListeners();
  }

  @override
  void dispose() {
    _autoUnloadTimer?.cancel();
    // Liberar todos los contextos cargados
    for (final id in _contexts.keys) {
      try {
        // CORRECCIÓN: El contextId es un número, no un string.
        // Se debe convertir de forma segura a double.
        final contextId = (_contexts[id]['contextId'] as num).toDouble();
        Fllama.instance()?.releaseContext(contextId);
      } catch (e) {
        _log.warning('Error al liberar contexto de ${id.name} en dispose: $e');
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
      _log.warning('MODO DEBUG: Usando almacenamiento externo para modelos. NO USAR EN PRODUCCIÓN.');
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
      final modelsPath = p.join(dir.path, 'VierordtModels'); // Nombre de carpeta claro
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
      final expectedSizeInBytes = (models[id]!.estimatedSizeMb * 1024 * 1024) * 0.95;
      final actualSizeInBytes = await file.length();
      return actualSizeInBytes > expectedSizeInBytes;
    }
    return false;
  }

  // TAREA 4d: Descarga de modelos
  Future<void> downloadModel(ModelId id, {void Function(double progress)? onProgress}) async {
    if (getState(id) == ModelState.downloading) return;
    _setState(id, ModelState.downloading);

    final client = http.Client();
    _downloadClients[id] = client;
    final config = models[id]!;
    final url = '$_baseUrl${config.remoteFileName}';
    final path = await getModelPath(id);
    
    try {
      _log.info('Descargando ${config.displayName} desde $url');
      final request = http.Request('GET', Uri.parse(url));
      final response = await client.send(request);

      if (response.statusCode != 200) {
        _setState(id, ModelState.error, error: 'Error de red: ${response.statusCode}');
        return;
      }

      final totalBytes = response.contentLength ?? -1;
      var receivedBytes = 0;
      final file = File(path);
      final sink = file.openWrite();
      
      // Se itera sobre el stream directamente para un mejor control.
      await for (final chunk in response.stream) {
        // Si el estado cambió (ej. por cancelación), detenemos la descarga.
        if (getState(id) != ModelState.downloading) {
          _log.info('Descarga interrumpida para ${id.name}.');
          await sink.close();
          // La limpieza del archivo la gestiona cancelDownload.
          return;
        }

        sink.add(chunk);
        receivedBytes += chunk.length;
        if (totalBytes != -1) {
          final progress = receivedBytes / totalBytes;
          _downloadProgress[id] = progress;
          onProgress?.call(progress);
          notifyListeners();
        }
      }

      await sink.close();
      // Solo marcamos como completado si no fue cancelado
      if (getState(id) == ModelState.downloading) {
        _log.info('Descarga de ${config.displayName} completa.');
        _setState(id, ModelState.downloaded);
      }
    } catch (e, stackTrace) {
      _log.severe('Error al descargar ${config.displayName}', e, stackTrace);
      if (getState(id) == ModelState.downloading) { // Evitar sobreescribir estado de cancelación
        _setState(id, ModelState.error, error: e.toString());
      }
    } finally {
      client.close();
      _downloadClients.remove(id);
      _downloadProgress.remove(id);
    }
  }

  Future<void> cancelDownload(ModelId id) async {
    if (getState(id) != ModelState.downloading) return;

    _log.info('Cancelando descarga de ${id.name}');
    
    // Cierra el cliente HTTP, lo que interrumpe el stream de descarga.
    _downloadClients[id]?.close();
    
    // El estado se cambiará a notDownloaded y se limpiará el archivo parcial.
    _setState(id, ModelState.notDownloaded);

    final path = await getModelPath(id);
    final file = File(path);
    if (await file.exists()) {
      try {
        await file.delete();
        _log.info('Archivo parcial eliminado: $path');
      } catch (e, stackTrace) {
        _log.warning('Error al eliminar archivo parcial durante la cancelación', e, stackTrace);
      }
    }
  }

  Future<void> deleteModel(ModelId id) async {
    await cancelDownload(id); // Asegura que se cancele si está descargando.
    if (getState(id) == ModelState.ready) await unloadModel(id);
    final path = await getModelPath(id);
    if (await File(path).exists()) await File(path).delete();
    _setState(id, ModelState.notDownloaded); // Finalmente, actualiza el estado.
  }

  // TAREA 4e: Carga en memoria
  Future<void> loadModel(ModelId id) async {
    if (getState(id) != ModelState.downloaded) {
      throw StateError('El modelo ${id.name} no está descargado. Estado actual: ${getState(id)}');
    }
    _setState(id, ModelState.loading);
    try {
      final path = await getModelPath(id);
      _log.info('Cargando ${models[id]!.displayName} en memoria...');
      
      final context = await Fllama.instance()?.initContext(
        path,
        nCtx: 4096,
        nThreads: 4,
      );

      if (context == null || context['contextId'] == null) {
        throw Exception('Fallo al inicializar el contexto del modelo.');
      }

      _contexts[id] = context;
      _setState(id, ModelState.ready);
      _log.info('Modelo ${models[id]!.displayName} listo.');
    } catch (e, stackTrace) {
      // This is the most likely point of a native crash if the model file is corrupt.
      // We provide a more specific error message to the user.
      const errorMessage = 'Fallo al cargar el modelo. El archivo puede estar corrupto o incompleto. '
                           'Por favor, elimínelo y descárguelo de nuevo.';
      _log.severe('Error al cargar ${id.name}: $errorMessage', e, stackTrace);
      _setState(id, ModelState.error, error: errorMessage);
      rethrow;
    }
  }

  // TAREA 4f: Descarga de memoria
  Future<void> unloadModel(ModelId id) async {
    if (getState(id) != ModelState.ready) return;
    if (models[id]!.isRequired) {
      _log.info('No se puede descargar el modelo general requerido.');
      return;
    }
    _setState(id, ModelState.unloading);
    try {
      final context = _contexts[id];
      if (context != null) {
        await Fllama.instance()?.releaseContext((context['contextId'] as num).toDouble());
      }
      _contexts.remove(id);
      _setState(id, ModelState.downloaded);
      _log.info('Modelo ${id.name} descargado de memoria.');
    } catch (e, stackTrace) {
      _log.severe('Error al descargar ${id.name}', e, stackTrace);
      _setState(id, ModelState.error, error: e.toString());
    }
  }

  // TAREA 4g: Carga bajo demanda
  Future<dynamic> getContext(ModelId id) async {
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
          Future.delayed(const Duration(seconds: 30)).then((_) => throw TimeoutException('Timeout esperando la carga del modelo ${id.name}'))
        ]).then((_) => _contexts[id]);
      default:
        throw StateError('El modelo ${id.name} no está disponible para obtener contexto. Estado: ${getState(id)}');
    }
  }

  // --- Lógica de Inferencia y Ciclo de Vida ---

  void markUsed(ModelId id) {
    _lastUsed[id] = DateTime.now();
  }

  Stream<String> generateStream({required dynamic contextId, required String prompt}) {
    if (contextId == null) {
      return Stream.value('[ModelManager] Error: Contexto no válido.');
    }

    final double contextIdDouble = (contextId as num).toDouble();

    final modelIdEntry = _contexts.entries.firstWhere(
      (entry) => (entry.value['contextId'] as num).toDouble() == contextIdDouble,
      orElse: () => const MapEntry(ModelId.general, null),
    );
    final modelId = modelIdEntry.key; // Puede ser null si no se encuentra

    // Usamos un StreamController para tener control sobre la cancelación.
    final controller = StreamController<String>();

    controller.onListen = () {
      // La comprobación `modelId == null` fue eliminada porque `modelId` es un enum
      // y la lógica de `firstWhere` con `orElse` garantiza que nunca será nulo.
      _isGenerating[modelId] = true;

      // La operación nativa se ejecuta en un Future.
      final generationFuture = Fllama.instance()?.completion(
        contextIdDouble,
        prompt: prompt,
        nPredict: 2048,
      );

      generationFuture?.then((result) {
        if (controller.isClosed) return; // Si se canceló, no hacer nada.

        final responseText = result?['text'] as String?;
        if (responseText != null && responseText.isNotEmpty) {
          controller.add(responseText); // Emitimos la respuesta completa.
        } else {
          controller.addError(Exception('Respuesta inesperada o nula del motor nativo.'));
        }
        controller.close();
      }).catchError((e, stackTrace) {
        _log.severe('Error en future de generateStream', e, stackTrace);
        if (!controller.isClosed) {
          controller.addError(e, stackTrace);
          controller.close();
        }
      }).whenComplete(() {
        _isGenerating[modelId] = false;
      });
    };

    controller.onCancel = () {
      _log.info('Stream de generación cancelado por el cliente.');
      // La comprobación 'modelId != null' es redundante porque modelId es un enum y no puede ser nulo.
      // Además, la lógica en onListen ya garantiza que modelId no es nulo en este punto.
      _isGenerating[modelId] = false;
    };

    return controller.stream;
  }

  // TAREA 4h: Auto-unload por inactividad
  void _startAutoUnloadTimer() {
    _autoUnloadTimer = Timer.periodic(const Duration(minutes: 5), (timer) {
      _log.info('Ejecutando ciclo de auto-unload...');
      final now = DateTime.now();
      final unloadThreshold = now.subtract(const Duration(minutes: 10));

      for (final id in ModelId.values) {
        if (models[id]!.isRequired || getState(id) != ModelState.ready || _isGenerating[id] == true) {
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

  Future<void> _waitForState(ModelId id, ModelState targetState, Duration timeout) async {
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
        completer.completeError(TimeoutException('Timeout esperando estado $targetState para ${id.name}'));
      }
    });

    return completer.future;
  }
}