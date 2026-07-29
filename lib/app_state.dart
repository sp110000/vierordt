// lib/app_state.dart
// CORREGIDO: permite cancelar la generación al salir del chat
import 'dart:async';
import 'package:logging/logging.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:uuid/uuid.dart';
import 'models/conversation.dart';
import 'models/message.dart';
import 'models/knowledge_chunk.dart';
import 'services/database_service.dart';
import 'services/model_manager.dart'; // Importar el nuevo gestor
import 'services/llm_engine.dart';
import 'services/rag_service.dart';
import 'services/intent_classifier.dart';
import 'services/conversation_exporter.dart';
import 'services/conversation_exporter_factory.dart';
import 'services/import/document_importer.dart';
import 'services/import/document_importer_factory.dart';
import 'services/favorites_store.dart';
import 'services/diagnostics.dart';
import 'services/generation_trace.dart';

/// Gestor de estado global de la aplicación.
///
/// Centraliza la lógica de negocio, la comunicación con los servicios
/// de IA y la persistencia de datos, notificando a la UI sobre cambios.
class AppState extends ChangeNotifier {
  final _log = Logger('AppState');

  /// Importación de documentos y exportación de consultas, **seleccionadas por
  /// plataforma**: reales en escritorio/móvil, no soportadas en web (PDF/OCR y
  /// exportación a fichero son capacidades nativas). Ver `services/import/` y
  /// `services/conversation_exporter_factory.dart`.
  final DocumentImporter _importer = createDocumentImporter();
  final ConversationExporter _exporter = createConversationExporter();

  /// Lista de conversaciones cargadas en memoria.
  List<Conversation> conversations = [];

  /// ID de la conversación que el usuario tiene abierta actualmente.
  String? activeConversationId;

  /// Lista de documentos PDF cargados en la base de conocimiento.
  List<KnowledgeDocument> documents = [];

  /// Mensajes de la conversación activa (incluye mensajes en streaming).
  List<ChatMessage> activeMessages = [];

  /// Indica si hay un proceso de generación o carga en curso.
  bool isLoading = false;

  /// Canal de **grano fino** para el streaming (Fase 4E · rendimiento): durante
  /// la generación, cada token actualiza SOLO este `ValueNotifier`, al que
  /// escucha únicamente la burbuja activa (y el auto-scroll). Antes se llamaba a
  /// `notifyListeners()` por token, lo que reconstruía TODAS las pantallas
  /// montadas (chat + pestañas del IndexedStack) en cada token. El contenido
  /// también se copia al `ChatMessage` en memoria (fuente de verdad para
  /// cancelar/finalizar), pero sin notificación global.
  final ValueNotifier<String> streamingText = ValueNotifier<String>('');

  /// Id del mensaje que se está transmitiendo ahora mismo (`null` si ninguno).
  String? streamingMessageId;

  /// Indica si hay una importación de documento en curso (feedback en UI).
  bool isImportingDocument = false;

  /// Texto de la fase de importación actual (p. ej. "Extrayendo texto…").
  String importStatus = '';

  /// Progreso de indexación 0..1 (`null` = fase indeterminada, sin barra).
  double? importProgress;

  /// Intención detectada para la consulta actual, visible para la UI.
  String? currentIntent;

  /// Indica si el modelo GGUF nativo (Qwen2.5 1.5B) se cargó correctamente en el
  /// dispositivo.
  bool nativeModelAvailable = false;

  /// Variable de control para tests unitarios.
  static bool testMode = false;

  /// Suscripción al stream de texto de la IA para permitir cancelación inmediata.
  StreamSubscription<String>? _currentStreamSubscription;

  /// ¿Se ha destruido ya este `AppState`?
  ///
  /// `init()` y `_migrateEmbeddingsInBackground()` se lanzan sin `await` desde
  /// el `create` del provider, y la generación de una respuesta puede durar
  /// minutos. Si el árbol de widgets se desmonta antes (el usuario cierra la
  /// app, o un test termina), esas tareas siguen vivas y su `notifyListeners()`
  /// lanza «A AppState was used after being disposed».
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    unawaited(_currentStreamSubscription?.cancel());
    streamingText.dispose();
    super.dispose();
  }

  /// Notificación segura: tras `dispose()` se ignora en vez de lanzar. Las
  /// tareas en vuelo terminan solas sin tumbar nada.
  @override
  void notifyListeners() {
    if (_disposed) return;
    super.notifyListeners();
  }

  /// Inicializa los servicios base: Base de datos, RAG y Modelos Nativos.
  Future<void> init() async {
    await FavoritesStore.instance.load();
    await loadConversations();
    await loadDocuments();

    // Inicializar RAG Service (carga modelo ONNX si está disponible)
    await RagService.instance.init();

    // F5/F14: si el motor semántico ONNX está activo, re-indexar en segundo
    // plano los fragmentos con embeddings legacy (TF-IDF 46-dim) a 384-dim.
    // Es idempotente: los chunks ya migrados (384-dim) se omiten. Se ejecuta sin
    // bloquear el arranque; mientras tanto, los chunks legacy simplemente puntúan
    // 0 en la rama semántica (comportamiento seguro ya existente).
    if (RagService.instance.isOnnxActive) {
      unawaited(_migrateEmbeddingsInBackground());
    }

    if (!AppState.testMode) {
      _log.info('Inicializando ModelManager...');
      await ModelManager.instance.initialize();
      nativeModelAvailable =
          ModelManager.instance.isModelReady(ModelId.general);
      _log.info('Motor general nativo disponible: $nativeModelAvailable');
    } else {
      nativeModelAvailable = false;
    }
    notifyListeners();
  }

  /// Re-indexa en segundo plano los embeddings legacy (TF-IDF) a ONNX (384-dim).
  /// Idempotente y tolerante a fallos: si algo va mal, se mantiene el modo legacy.
  Future<void> _migrateEmbeddingsInBackground() async {
    try {
      await RagService.instance.migrateEmbeddings();
      _log.info('Re-indexado de embeddings a ONNX completado.');
    } catch (e, stackTrace) {
      _log.warning('No se pudo re-indexar embeddings a ONNX.', e, stackTrace);
    }
  }

  /// Carga todas las conversaciones históricas desde SQLite.
  Future<void> loadConversations() async {
    conversations = await DatabaseService.instance.getConversations();
    notifyListeners();
  }

  /// Carga la lista de documentos desde la base de datos.
  Future<void> loadDocuments() async {
    documents = await DatabaseService.instance.getDocuments();
    notifyListeners();
  }

  /// Abre el selector de archivos, procesa el PDF e indexa los fragmentos semánticamente.
  Future<void> pickAndProcessDocument({
    VoidCallback? onStart,
    VoidCallback? onFinish,
    Function(String error)? onError,
  }) async {
    if (!_importer.isSupported) {
      onError?.call(
          'La importación de documentos PDF no está disponible en esta plataforma.');
      onFinish?.call();
      return;
    }
    String? storedPath;
    var started = false;
    try {
      // Selección + copia + extracción de fragmentos. Devuelve null si el usuario
      // cancela; informa fases por `onStatus`. Todo el `dart:io`/OCR vive en el
      // importador seleccionado por plataforma (services/import/).
      final imported = await _importer.pickAndExtract(
        onStatus: (status) {
          if (!started) {
            started = true;
            onStart?.call();
          }
          _updateImport(importing: true, status: status);
        },
      );
      if (imported == null) return; // cancelado (finally resetea y avisa)

      storedPath = imported.storagePath;
      final fileName = imported.fileName;

      _log.info('[PDF] Importando "$fileName" (${imported.sizeKb}KB)');
      logMemory('pdf:antes-de-procesar');
      final importSw = Stopwatch()..start();

      // Si el procesamiento falla, limpiar el fichero copiado y salir
      // (no se crea un documento huérfano).
      if (imported.hasError) {
        _log.severe('Fallo al procesar PDF: ${imported.errorMessage}');
        await _importer.deleteStored(storedPath);
        onError?.call(
            imported.errorMessage ?? 'Error desconocido al procesar el PDF.');
        return;
      }

      // Registrar el documento con su ruta y tamaño reales.
      final doc = await DatabaseService.instance.createDocument(fileName,
          path: storedPath, sizeKb: imported.sizeKb);

      // Generar embeddings e indexar cada fragmento (con progreso).
      final total = imported.chunks.length;
      _updateImport(status: 'Indexando fragmentos…', progress: 0);
      for (var i = 0; i < total; i++) {
        final chunk = imported.chunks[i];
        final embedding = await RagService.instance.encodeText(chunk.content);
        await DatabaseService.instance.saveChunk(chunk.copyWith(
          documentId: doc.id,
          embedding: embedding,
        ));
        _updateImport(
          status: 'Indexando fragmentos ${i + 1}/$total…',
          progress: (i + 1) / total,
        );
        if ((i + 1) % 50 == 0) logMemory('pdf:indexando:${i + 1}/$total');
      }

      importSw.stop();
      _log.info('[PDF] "$fileName" indexado: $total fragmentos en '
          '${importSw.elapsedMilliseconds}ms');
      logMemory('pdf:tras-indexar');

      await loadDocuments();
    } catch (e, stackTrace) {
      final errorMsg = 'Error en carga de documento: $e';
      _log.severe(errorMsg, e, stackTrace);
      await _importer.deleteStored(storedPath);
      onError?.call(errorMsg);
    } finally {
      _updateImport(importing: false, status: '', progress: null);
      onFinish?.call();
    }
  }

  /// Actualiza el estado de importación y notifica a la UI.
  void _updateImport({bool? importing, String? status, double? progress}) {
    if (importing != null) isImportingDocument = importing;
    if (status != null) importStatus = status;
    importProgress = progress; // null en fases indeterminadas
    notifyListeners();
  }

  /// Deja al usuario **elegir un `.gguf`** del disco y lo carga como motor
  /// general. Pensado para **web**, donde no hay descarga automática: permite
  /// probar la inferencia con un modelo local. En nativo el motor no soporta
  /// carga desde bytes (los modelos se gestionan por disco).
  Future<void> pickAndLoadModel({
    VoidCallback? onStart,
    VoidCallback? onFinish,
    void Function(String message)? onError,
  }) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['gguf'],
      withData: true, // necesitamos los bytes para pasarlos al motor
    );
    if (result == null || result.files.single.bytes == null) return; // cancelado

    onStart?.call();
    try {
      await ModelManager.instance
          .loadLocalModel(ModelId.general, result.files.single.bytes!);
    } catch (e) {
      onError?.call('No se pudo cargar el modelo: $e');
    } finally {
      onFinish?.call();
      notifyListeners();
    }
  }

  /// Crea una nueva consulta médica y la inserta al inicio de la lista.
  Future<Conversation> newConversation() async {
    final conv =
        await DatabaseService.instance.createConversation('Nueva consulta');
    conversations.insert(0, conv);
    notifyListeners();
    return conv;
  }

  /// Carga los mensajes de una conversación específica.
  Future<void> loadMessages(String conversationId) async {
    activeConversationId = conversationId;
    activeMessages = await DatabaseService.instance.getMessages(conversationId);
    notifyListeners();
  }

  /// Limpia el estado de la conversación activa y cancela cualquier generación en curso.
  /// Debe llamarse al salir de la pantalla de chat.
  Future<void> clearActiveConversation() async {
    await resetGeneration();
    activeConversationId = null;
    activeMessages =
        []; // Limpiar la lista de mensajes activos para evitar errores de estado.
  }

  /// TAREA 2: Clasifica la intención del usuario basada en palabras clave.
  // La clasificación de intención vive en `IntentClassifier` (fuente única).
  // Se accede vía `IntentClassifier.classify(text)` en `sendMessage`.

  /// Proceso principal de envío de mensaje e interacción con la IA.
  ///
  /// Flujo: Guardar msg usuario -> Recuperar RAG -> Iniciar Stream IA ->
  /// Actualizar UI palabra por palabra -> Guardar respuesta final.
  Future<void> sendMessage(String text) async {
    if (isLoading) return;
    if (activeConversationId == null) return;

    // Cancelar cualquier generación previa (por si acaso)
    await _cancelCurrentGeneration();

    isLoading = true;
    notifyListeners();

    // Traza única para TODA la petición: RAG → prompt → carga de modelo →
    // prefill → tokens. Una sola línea de tiempo (`[GEN#n]`) evita tener que
    // correlacionar marcas de reloj de logs distintos al diagnosticar.
    final trace = GenerationTrace.start();

    try {
      const uuid = Uuid();

      // Mensaje del usuario
      final userMsg = ChatMessage(
        id: uuid.v4(),
        conversationId: activeConversationId!,
        role: MessageRole.user,
        content: text,
        timestamp: DateTime.now(),
      );
      final userMsgCount = await DatabaseService.instance.saveMessage(userMsg);
      activeMessages.add(userMsg);

      // F8: sincronizar el contador en memoria con el valor real de la BD.
      final conv =
          conversations.firstWhere((c) => c.id == activeConversationId);
      conv.messageCount = userMsgCount;
      notifyListeners();

      // Auto‑título en el primer mensaje de la conversación.
      if (conv.title == 'Nueva consulta') {
        final title = text.length > 45 ? '${text.substring(0, 45)}...' : text;
        await DatabaseService.instance
            .updateConversationTitle(activeConversationId!, title);
        conv.title = title;
        notifyListeners();
      }

      // TAREA 6: Orquestación
      // 1. Clasificar intención
      currentIntent = IntentClassifier.classify(text);
      notifyListeners(); // Notificar a la UI sobre el cambio de intención (para el badge)

      _log.info('[PIPE] sendMessage query="$text" intent="$currentIntent"');

      // 2. RAG filtrado por categoría/intención
      trace.phase('rag.inicio', data: {
        'intent': currentIntent,
        'onnx': RagService.instance.isOnnxActive,
        'rssMb': currentRssMb(),
      });
      final ragChunks = await RagService.instance
          .retrieve(text, topK: 3, category: currentIntent);
      trace.phase('rag.fin', data: {
        'chunks': ragChunks.length,
        'chars': ragChunks.fold<int>(0, (a, c) => a + c.content.length),
      });

      // DEBUG: Ver qué está recuperando el RAG
      _log.info(
          '[PIPE] sendMessage: RAG devolvió ${ragChunks.length} chunk(s); '
          'fuentes=${ragChunks.isNotEmpty ? RagService.instance.getSources(ragChunks) : '[]'}');
      for (final chunk in ragChunks) {
        _log.finer(
            '[RAG] - cat: ${chunk.categoria} | ${chunk.documentName} | preview: ${chunk.content.substring(0, 80.clamp(0, chunk.content.length))}...');
      }
      if (ragChunks.isEmpty) {
        _log.warning('[RAG] Contexto vacío — el modelo responderá sin guías.');
      }

      // Historial
      final history = activeMessages
          .where((m) => m.role != MessageRole.system && !m.isStreaming)
          .toList()
          .reversed
          .take(10)
          .toList()
          .reversed
          .map((m) => {
                'role': m.role == MessageRole.user ? 'user' : 'assistant',
                'content': m.content,
              })
          .toList();

      // Placeholder
      final aiMsgId = uuid.v4();
      final aiMsg = ChatMessage(
        id: aiMsgId,
        conversationId: activeConversationId!,
        role: MessageRole.assistant,
        content: '',
        timestamp: DateTime.now(),
        isStreaming: true,
        sources: ragChunks.isNotEmpty
            ? RagService.instance.getSources(ragChunks)
            : null,
      );
      activeMessages.add(aiMsg);
      // Marca la burbuja activa para el canal de grano fino (streamingText).
      streamingMessageId = aiMsgId;
      streamingText.value = '';
      notifyListeners();

      // 3. Llamar a LLMEngine con la intención
      logMemory('generacion:antes-de-LLM');
      final stream = await LLMEngine.chat(
        history: history,
        userMessage: text,
        ragContext: ragChunks,
        intent: currentIntent!,
        trace: trace,
      );

      String accumulated = '';
      _currentStreamSubscription = stream.listen(
        (chunk) {
          try {
            accumulated += chunk;
            final idx = activeMessages.indexWhere((m) => m.id == aiMsgId);
            if (idx != -1) {
              // Mantener el contenido en el mensaje (fuente de verdad para
              // cancelar/finalizar) pero SIN notifyListeners() global.
              activeMessages[idx] =
                  activeMessages[idx].copyWith(content: accumulated);
            }
            // Notificación de grano fino: solo la burbuja activa y el auto-scroll
            // (evita reconstruir todas las pantallas montadas por cada token).
            streamingText.value = accumulated;
          } catch (e, stackTrace) {
            _log.severe('Fallo al actualizar texto en UI', e, stackTrace);
          }
        },
        onDone: () async {
          trace.phase('ui.done', data: {
            'chars': accumulated.length,
            'bus': ModelManager.instance.tokenBusStats,
          });
          try {
            final idx = activeMessages.indexWhere((m) => m.id == aiMsgId);
            if (idx != -1) {
              final finalMsg = activeMessages[idx].copyWith(isStreaming: false);
              activeMessages[idx] = finalMsg;
              // F8: sincronizar el contador con la BD.
              conv.messageCount =
                  await DatabaseService.instance.saveMessage(finalMsg);
              notifyListeners();

              // Registrar auditoría médica
              await _logMedicalAudit(
                messageId: aiMsgId,
                userQuery: text,
                aiResponse: accumulated,
                chunks: ragChunks,
              );
            }
          } catch (e, stackTrace) {
            _log.severe('Error al finalizar generación', e, stackTrace);
          } finally {
            _cleanupGenerationState();
          }
        },
        onError: (error, stackTrace) {
          _log.severe('Error en el stream de generación', error, stackTrace);
          // Los contadores del bus deciden de qué lado está el fallo: si el bus
          // vio eventos pero ninguno tenía destinatario, el motor nativo SÍ
          // emitía y el problema es de enrutado, no del modelo.
          trace.phase('ui.error', data: {
            'chars': accumulated.length,
            'bus': ModelManager.instance.tokenBusStats,
          });
          try {
            final idx = activeMessages.indexWhere((m) => m.id == aiMsgId);
            if (idx != -1) {
              activeMessages[idx] = activeMessages[idx].copyWith(
                content: '⚠️ Error al generar respuesta: $error',
                isStreaming: false,
              );
              notifyListeners();
            }
          } finally {
            _cleanupGenerationState();
          }
        },
        cancelOnError: true,
      );
    } catch (e, stackTrace) {
      _log.severe('Error general en sendMessage', e, stackTrace);
      trace.end('sendMessage.error', data: {'error': e.runtimeType});
      _cleanupGenerationState();
    }
  }

  /// Exporta la conversación activa a fichero (PDF o texto) y devuelve la ruta.
  /// Lanza si no hay conversación activa o mensajes que exportar.
  Future<String> exportActiveConversation(ExportFormat format) async {
    final convId = activeConversationId;
    if (convId == null) throw StateError('No hay una consulta activa.');
    final conv = conversations.firstWhere(
      (c) => c.id == convId,
      orElse: () => throw StateError('Consulta no encontrada.'),
    );
    final messages = activeMessages
        .where((m) => m.role != MessageRole.system && !m.isStreaming)
        .toList();
    if (messages.isEmpty) {
      throw StateError('No hay mensajes que exportar todavía.');
    }
    if (!_exporter.isSupported) {
      throw UnsupportedError(
          'La exportación a fichero no está disponible en esta plataforma.');
    }
    return _exporter.export(conv, messages, format: format);
  }

  /// Registra los detalles técnicos de la inferencia para trazabilidad médica.
  Future<void> _logMedicalAudit({
    required String messageId,
    required String userQuery,
    required String aiResponse,
    required List<KnowledgeChunk> chunks,
  }) async {
    final ragChunksIds = chunks.map((c) => c.id).join(',');
    final logEntry = {
      'id': const Uuid().v4(),
      'message_id': messageId,
      'user_query': userQuery,
      'ai_response': aiResponse,
      'model_used': engineLabel,
      'rag_chunks_ids': ragChunksIds,
      'timestamp': DateTime.now().toIso8601String(),
    };
    _log.info('[PIPE] audit: messageId=$messageId '
        'ragChunksIds="$ragChunksIds" (${chunks.length} chunk(s)) '
        '-> determina si aparecen las citas');
    await DatabaseService.instance.saveAuditLog(logEntry);
  }

  /// Cancela la generación actual y resetea el estado.
  Future<void> _cancelCurrentGeneration() async {
    if (_currentStreamSubscription != null) {
      await _currentStreamSubscription?.cancel();
    }
    _cleanupGenerationState();
  }

  /// Resetea de forma segura el estado de carga y la suscripción (v1.3.1).
  void _cleanupGenerationState() {
    isLoading = false;
    _currentStreamSubscription = null;
    currentIntent = null; // Limpiar la intención al finalizar
    // Cerrar el canal de grano fino del streaming. El contenido ya quedó
    // copiado en el `ChatMessage`, así que la burbuja se pinta desde ahí.
    streamingMessageId = null;
    streamingText.value = '';
    notifyListeners();
  }

  /// Método público para resetear la generación (útil al salir del chat)
  Future<void> resetGeneration() async {
    await _cancelCurrentGeneration();
  }

  /// Renombra una conversación (persistente) y refresca el estado.
  Future<void> renameConversation(String id, String title) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;
    await DatabaseService.instance.updateConversationTitle(id, trimmed);
    final idx = conversations.indexWhere((c) => c.id == id);
    if (idx != -1) conversations[idx].title = trimmed;
    notifyListeners();
  }

  /// Indica si la conversación [id] está marcada como favorita.
  bool isFavorite(String id) => FavoritesStore.instance.contains(id);

  /// Alterna el estado de favorito de una conversación y persiste.
  Future<void> toggleFavorite(String id) async {
    await FavoritesStore.instance.toggle(id);
    notifyListeners();
  }

  Future<void> deleteConversation(String id) async {
    await DatabaseService.instance.deleteConversation(id);
    await FavoritesStore.instance.remove(id); // no dejar favoritos huérfanos
    conversations.removeWhere((c) => c.id == id);
    if (activeConversationId == id) {
      activeConversationId = null;
      activeMessages = [];
    }
    notifyListeners();
  }

  /// Elimina un documento cargado por el usuario y refresca el estado.
  Future<void> deleteDocument(
    String id, {
    VoidCallback? onStart,
    VoidCallback? onFinish,
    Function(String error)? onError,
  }) async {
    onStart?.call();
    try {
      await DatabaseService.instance.deleteDocument(id);
      await loadDocuments();
    } catch (e, stackTrace) {
      _log.severe('Fallo al eliminar documento', e, stackTrace);
      onError?.call('Fallo al eliminar documento: $e');
    } finally {
      onFinish?.call();
    }
  }

  /// Etiqueta descriptiva del motor de IA que está respondiendo actualmente.
  String get engineLabel {
    if (nativeModelAvailable) return 'Motor IA Local';
    if (RagService.instance.isOnnxActive) return 'RAG con Búsqueda Semántica';
    return 'Modo Offline Básico';
  }
}
