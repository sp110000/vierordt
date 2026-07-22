// lib/app_state.dart
// CORREGIDO: permite cancelar la generación al salir del chat
import 'dart:async';
import 'dart:io';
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
import 'services/pdf_processor.dart';

/// Gestor de estado global de la aplicación.
///
/// Centraliza la lógica de negocio, la comunicación con los servicios
/// de IA y la persistencia de datos, notificando a la UI sobre cambios.
class AppState extends ChangeNotifier {
  final _log = Logger('AppState');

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

  /// Intención detectada para la consulta actual, visible para la UI.
  String? currentIntent;

  /// Indica si el modelo Phi-3 (GGUF) se cargó correctamente en el dispositivo.
  bool nativeModelAvailable = false;

  /// Variable de control para tests unitarios.
  static bool testMode = false;

  /// Suscripción al stream de texto de la IA para permitir cancelación inmediata.
  StreamSubscription<String>? _currentStreamSubscription;

  /// Inicializa los servicios base: Base de datos, RAG y Modelos Nativos.
  Future<void> init() async {
    await loadConversations();
    await loadDocuments();

    // Inicializar RAG Service (carga modelo ONNX si está disponible)
    await RagService.instance.init();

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
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (result == null || result.files.single.path == null) {
        onFinish?.call();
        return;
      }

      onStart?.call();
      final file = File(result.files.single.path!);
      final fileName = result.files.single.name;

      // 1. Crear el registro del documento en la DB
      final doc = await DatabaseService.instance.createDocument(fileName);

      // 2. Extraer fragmentos usando el nuevo PDFProcessor (v1.3)
      final processingResult = await PDFProcessor.processFile(file, fileName);

      // Manejar el caso en que el procesamiento del PDF falle
      if (processingResult.hasError) {
        _log.severe('Fallo al procesar PDF: ${processingResult.errorMessage}');
        onError?.call(processingResult.errorMessage ??
            'Error desconocido al procesar el PDF.');
        // Aquí podrías mostrar un SnackBar o alerta al usuario.
        return; // Detener el proceso si no se extrajeron chunks.
      }

      // 3. Generar embeddings e indexar cada fragmento
      for (var chunk in processingResult.chunks) {
        final embedding = await RagService.instance.encodeText(chunk.content);
        await DatabaseService.instance.saveChunk(chunk.copyWith(
          documentId: doc.id,
          embedding: embedding,
        ));
      }

      await loadDocuments();
    } catch (e, stackTrace) {
      final errorMsg = 'Error en carga de documento: $e';
      _log.severe(errorMsg, e, stackTrace);
      onError?.call(errorMsg);
    } finally {
      onFinish?.call();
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
  String _classifyIntent(String query) {
    final q = query.toLowerCase();
    // Reglas más específicas primero
    if ([
      'dosis',
      'tratamiento',
      'medicamento',
      'antibiótico',
      'fármaco',
      'prescribir'
    ].any(q.contains)) {
      return 'tratamiento';
    }
    if (['protocolo', 'guía', 'manejo', 'procedimiento', 'algoritmo']
        .any(q.contains)) {
      return 'protocolo';
    }
    if ([
      'diagnóstico',
      'diferencial',
      'qué puede tener',
      'síntomas',
      'etiología'
    ].any(q.contains)) {
      return 'diagnostico';
    }
    // Fallback
    return 'general';
  }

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
      await DatabaseService.instance.saveMessage(userMsg);
      activeMessages.add(userMsg);
      notifyListeners();

      // Auto‑título
      final conv =
          conversations.firstWhere((c) => c.id == activeConversationId);
      if (conv.messageCount == 0 || conv.title == 'Nueva consulta') {
        final title = text.length > 45 ? '${text.substring(0, 45)}...' : text;
        await DatabaseService.instance
            .updateConversationTitle(activeConversationId!, title);
        conv.title = title;
        // Actualizamos el contador en memoria para que la UI refleje el cambio inmediatamente.
        conv.messageCount +=
            2; // Se añade el mensaje del usuario y la respuesta de la IA.
        notifyListeners();
      }

      // TAREA 6: Orquestación
      // 1. Clasificar intención
      currentIntent = _classifyIntent(text);
      notifyListeners(); // Notificar a la UI sobre el cambio de intención (para el badge)

      // 2. RAG filtrado por categoría/intención
      final ragChunks = await RagService.instance
          .retrieve(text, topK: 3, category: currentIntent);

      // DEBUG: Ver qué está recuperando el RAG
      _log.fine(
          '[RAG] Intención: "$currentIntent". Chunks recuperados: ${ragChunks.length}');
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
      notifyListeners();

      // 3. Llamar a LLMEngine con la intención
      final stream = await LLMEngine.chat(
        history: history,
        userMessage: text,
        ragContext: ragChunks,
        intent: currentIntent!,
      );

      String accumulated = '';
      _currentStreamSubscription = stream.listen(
        (chunk) {
          try {
            accumulated += chunk;
            final idx = activeMessages.indexWhere((m) => m.id == aiMsgId);
            if (idx != -1) {
              activeMessages[idx] =
                  activeMessages[idx].copyWith(content: accumulated);
              notifyListeners();
            }
          } catch (e, stackTrace) {
            _log.severe('Fallo al actualizar texto en UI', e, stackTrace);
          }
        },
        onDone: () async {
          try {
            final idx = activeMessages.indexWhere((m) => m.id == aiMsgId);
            if (idx != -1) {
              final finalMsg = activeMessages[idx].copyWith(isStreaming: false);
              activeMessages[idx] = finalMsg;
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
      _cleanupGenerationState();
    }
  }

  /// Registra los detalles técnicos de la inferencia para trazabilidad médica.
  Future<void> _logMedicalAudit({
    required String messageId,
    required String userQuery,
    required String aiResponse,
    required List<KnowledgeChunk> chunks,
  }) async {
    final logEntry = {
      'id': const Uuid().v4(),
      'message_id': messageId,
      'user_query': userQuery,
      'ai_response': aiResponse,
      'model_used': engineLabel,
      'rag_chunks_ids': chunks.map((c) => c.id).join(','),
      'timestamp': DateTime.now().toIso8601String(),
    };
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
    notifyListeners();
  }

  /// Método público para resetear la generación (útil al salir del chat)
  Future<void> resetGeneration() async {
    await _cancelCurrentGeneration();
  }

  Future<void> deleteConversation(String id) async {
    await DatabaseService.instance.deleteConversation(id);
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
