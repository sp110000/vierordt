// lib/screens/chat_screen.dart
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_colors.dart';
import '../app_state.dart';
import '../models/message.dart';
import '../services/conversation_exporter.dart';
import '../services/model_manager.dart';
import '../widgets/message_bubble.dart';

class ChatScreen extends StatefulWidget {
  final String conversationId;

  const ChatScreen({
    super.key,
    required this.conversationId,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    final state = Provider.of<AppState>(context, listen: false);
    state.loadMessages(widget.conversationId);
    state.addListener(_onStateChange);
    // El streaming ya no dispara notifyListeners por token (grano fino, 4E), así
    // que el auto-scroll escucha directamente el canal de texto en streaming.
    state.streamingText.addListener(_onStateChange);
  }

  @override
  void dispose() {
    final state = Provider.of<AppState>(context, listen: false);
    state.removeListener(_onStateChange);
    state.streamingText.removeListener(_onStateChange);
    // Cancelar generación activa al salir
    state.resetGeneration();
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onStateChange() {
    if (mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollBottom());
    }
  }

  void _scrollBottom() {
    if (_scroll.hasClients) {
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _send() async {
    final state = Provider.of<AppState>(context, listen: false);
    final text = _controller.text.trim();
    // Bloqueamos si el texto está vacío o si el motor ya está trabajando
    if (text.isEmpty || state.isLoading) return;
    final currentText = text;
    _controller.clear();
    await state.sendMessage(currentText);
  }

  void _showExportSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Exportar consulta',
                  style: TextStyle(
                      color: AppColors.text,
                      fontSize: 16,
                      fontWeight: FontWeight.bold)),
            ),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf_rounded,
                  color: AppColors.teal),
              title: const Text('Exportar a PDF',
                  style: TextStyle(color: AppColors.text)),
              onTap: () {
                Navigator.pop(sheetCtx);
                _export(ExportFormat.pdf);
              },
            ),
            ListTile(
              leading:
                  const Icon(Icons.description_rounded, color: AppColors.teal),
              title: const Text('Exportar a texto',
                  style: TextStyle(color: AppColors.text)),
              onTap: () {
                Navigator.pop(sheetCtx);
                _export(ExportFormat.text);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _export(ExportFormat format) async {
    final state = Provider.of<AppState>(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final path = await state.exportActiveConversation(format);
      messenger.showSnackBar(SnackBar(
        content: Text('Consulta exportada:\n$path'),
        duration: const Duration(seconds: 6),
      ));
    } catch (e) {
      messenger
          .showSnackBar(SnackBar(content: Text('No se pudo exportar: $e')));
    }
  }

  /// Deja elegir un `.gguf` local y lo carga como motor (solo web). Un modelo de
  /// ~1 GB tarda: se muestra un aviso persistente mientras carga.
  Future<void> _pickModel(AppState state) async {
    final messenger = ScaffoldMessenger.of(context);
    var started = false;
    String? error;
    await state.pickAndLoadModel(
      onStart: () {
        started = true;
        messenger.showSnackBar(const SnackBar(
          content: Text('Cargando modelo… (un .gguf grande puede tardar)'),
          duration: Duration(minutes: 10),
        ));
      },
      onError: (m) => error = m,
    );
    if (!started) return; // el usuario canceló el selector
    messenger.hideCurrentSnackBar();
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error!)));
    } else if (ModelManager.instance.isModelReady(ModelId.general)) {
      messenger.showSnackBar(const SnackBar(
          content: Text('Modelo cargado. Ya puedes chatear.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    // Rendimiento (Fase 4E): la "cromática" de la pantalla (AppBar, badge, botón
    // enviar, botón exportar) SOLO depende de valores que cambian en los límites
    // de la generación (isLoading, intención, título, motor, nº de mensajes), no
    // del contenido que crece token a token. Un `Selector` con esa firma mínima
    // evita reconstruir toda la pantalla por cada token; la lista de mensajes
    // tiene su PROPIA vía de escucha (el `ListenableBuilder` de abajo) y es la
    // única que se reconstruye por token. Antes, un `context.watch` reconstruía
    // TODO en cada token (y duplicaba la escucha, algo que CLAUDE.md desaconseja).
    return Selector<AppState, (bool, String?, String?, String, int)>(
      selector: (_, s) => (
        s.isLoading,
        s.currentIntent,
        s.conversations
            .where((c) => c.id == widget.conversationId)
            .firstOrNull
            ?.title,
        s.engineLabel,
        s.activeMessages.length,
      ),
      builder: (context, _, __) {
        final state = context.read<AppState>();
        final conv = state.conversations
            .where((c) => c.id == widget.conversationId)
            .firstOrNull;

        return PopScope(
          canPop: true,
          onPopInvokedWithResult: (didPop, result) async {
            if (didPop) await state.resetGeneration();
          },
          child: Scaffold(
            backgroundColor: AppColors.bg,
            appBar: AppBar(
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_ios_rounded, size: 20),
                onPressed: () async {
                  await state.resetGeneration();
                  if (context.mounted) Navigator.of(context).pop();
                },
              ),
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    conv?.title ?? 'Consulta',
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.text),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        margin: const EdgeInsets.only(right: 4),
                        decoration: const BoxDecoration(
                            color: AppColors.success, shape: BoxShape.circle),
                      ),
                      Text(
                        state.engineLabel,
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                // En web no hay descarga automática de modelos: el usuario elige
                // un .gguf local para probar la inferencia (wllama/WASM).
                if (kIsWeb)
                  IconButton(
                    icon: const Icon(Icons.upload_file_rounded, size: 20),
                    tooltip: 'Cargar modelo .gguf',
                    onPressed: () => _pickModel(state),
                  ),
                IconButton(
                  icon: const Icon(Icons.ios_share_rounded, size: 20),
                  tooltip: 'Exportar consulta',
                  onPressed:
                      state.activeMessages.isEmpty ? null : _showExportSheet,
                ),
                _buildStatusBadge(state),
              ],
            ),
            body: Column(
              children: [
                Expanded(
                  child: ListenableBuilder(
                    listenable: state,
                    builder: (_, __) => _buildMessages(state),
                  ),
                ),
                _buildInput(state),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusBadge(AppState state) {
    // Durante la generación, muestra la intención detectada.
    if (state.isLoading && state.currentIntent != null) {
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.surface2,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.divider),
          ),
          child: Text(
            'Intención: ${state.currentIntent!.capitalize()}',
            style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w600),
          ),
        ),
      );
    }

    // Si la última respuesta usó RAG, muestra un icono.
    final aiMessages = state.activeMessages
        .where((m) => m.role == MessageRole.assistant)
        .toList();
    if (aiMessages.isEmpty) return const SizedBox.shrink();

    final lastAiMessage = aiMessages.last;
    if (lastAiMessage.sources?.isNotEmpty ?? false) {
      return const Padding(
        padding: EdgeInsets.only(right: 8.0),
        child:
            Icon(Icons.library_books_rounded, color: AppColors.teal, size: 20),
      );
    }

    return const SizedBox.shrink(); // No mostrar nada si no aplica.
  }

  Widget _buildMessages(AppState state) {
    final msgs = state.activeMessages
        .where((m) => m.conversationId == widget.conversationId)
        .toList();

    if (msgs.isEmpty) return _buildWelcome(state);

    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      itemCount: msgs.length,
      itemBuilder: (_, i) {
        final m = msgs[i];
        // La burbuja EN STREAMING se actualiza por el canal de grano fino
        // (`streamingText`): solo ESTA burbuja se reconstruye por token, no toda
        // la pantalla. El resto de burbujas son estáticas.
        if (m.id == state.streamingMessageId) {
          return ValueListenableBuilder<String>(
            valueListenable: state.streamingText,
            builder: (_, live, __) => MessageBubble(
              message: live.isEmpty ? m : m.copyWith(content: live),
            ),
          );
        }
        return MessageBubble(message: m);
      },
    );
  }

  Widget _buildWelcome(AppState state) {
    final suggestions = [
      '¿Cómo manejo una sepsis en el campo?',
      '¿Criterios de malaria grave?',
      '¿Dosis de amoxicilina en niños con neumonía?',
      '¿Manejo del parto en zona rural?',
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.tealDark, AppColors.teal],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.medical_services_rounded,
                    color: Colors.white, size: 26),
              ),
              const SizedBox(width: 12),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Hola Santiago, soy Vierordt',
                      style: TextStyle(
                          color: AppColors.text,
                          fontSize: 17,
                          fontWeight: FontWeight.w700)),
                  Text('Asistente clínico offline',
                      style:
                          TextStyle(color: AppColors.textMuted, fontSize: 13)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.divider),
            ),
            child: const Text(
              'Puedo ayudarte con diagnóstico diferencial, protocolos de manejo, dosificación y emergencias médicas con recursos limitados.\n\nPuedes subir tus propios PDFs médicos en la pestaña Conocimiento.',
              style: TextStyle(
                  color: AppColors.textMuted, fontSize: 13, height: 1.5),
            ),
          ),
          const SizedBox(height: 20),
          const Text('Sugerencias rápidas',
              style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5)),
          const SizedBox(height: 10),
          ...suggestions.map((s) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  onTap: () {
                    // Evitamos enviar si el motor está ocupado
                    if (state.isLoading) return;
                    _controller.text = s;
                    _send();
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.arrow_forward_ios_rounded,
                            size: 12, color: AppColors.teal),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(s,
                              style: const TextStyle(
                                  color: AppColors.text, fontSize: 13)),
                        ),
                      ],
                    ),
                  ),
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildInput(AppState state) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      padding: EdgeInsets.fromLTRB(
          12, 10, 12, 10 + MediaQuery.of(context).padding.bottom),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Container(
              constraints: const BoxConstraints(maxHeight: 120),
              decoration: BoxDecoration(
                color: AppColors.surface2,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.divider),
              ),
              child: TextField(
                controller: _controller,
                maxLines: null,
                style: const TextStyle(color: AppColors.text, fontSize: 14),
                decoration: const InputDecoration(
                  hintText: 'Escribe tu consulta médica...',
                  hintStyle:
                      TextStyle(color: AppColors.textMuted, fontSize: 14),
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  border: InputBorder.none,
                ),
                textInputAction: TextInputAction.newline,
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _send,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: state.isLoading ? AppColors.tealDark : AppColors.teal,
                shape: BoxShape.circle,
              ),
              child: state.isLoading
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.send_rounded,
                      color: Colors.black, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}

extension StringExtension on String {
  String capitalize() {
    if (isEmpty) return this;
    return "${this[0].toUpperCase()}${substring(1)}";
  }
}
