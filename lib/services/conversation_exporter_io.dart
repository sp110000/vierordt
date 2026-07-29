// lib/services/conversation_exporter_io.dart
//
// Variante NATIVA del exportador (escritorio/móvil): escribe PDF (syncfusion) o
// texto plano en `VierordtExports/`. Única pieza del exportador que arrastra
// `dart:io`. La selecciona `conversation_exporter_factory.dart`.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

import '../models/conversation.dart';
import '../models/message.dart';
import 'conversation_exporter.dart';

ConversationExporter createConversationExporter() => IoConversationExporter();

class IoConversationExporter implements ConversationExporter {
  final _log = Logger('ConversationExporter');

  @override
  bool get isSupported => true;

  @override
  Future<String> export(
    Conversation conv,
    List<ChatMessage> messages, {
    required ExportFormat format,
  }) async {
    final file = switch (format) {
      ExportFormat.pdf => await _exportPdf(conv, messages),
      ExportFormat.text => await _exportText(conv, messages),
    };
    return file.path;
  }

  /// Carpeta propia de la app para las exportaciones (crea si no existe).
  ///
  /// Usa el almacenamiento **externo** de la app cuando existe (Android:
  /// `Android/data/<pkg>/files/VierordtExports`, visible en el explorador de
  /// archivos); si no, cae al almacenamiento interno (iOS / no disponible).
  Future<Directory> _exportsDir() async {
    Directory base;
    try {
      base = await getExternalStorageDirectory() ??
          await getApplicationDocumentsDirectory();
    } catch (_) {
      base = await getApplicationDocumentsDirectory();
    }
    final dir = Directory(p.join(base.path, 'VierordtExports'));
    await dir.create(recursive: true);
    return dir;
  }

  /// Nombre de fichero seguro a partir del título + marca temporal.
  String _fileStem(Conversation conv) {
    final ts =
        DateTime.now().toIso8601String().replaceAll(RegExp(r'[:.]'), '-');
    var title = conv.title.replaceAll(RegExp(r'[^\w\- ]'), '_').trim();
    if (title.isEmpty) title = 'consulta';
    return '${title}_$ts';
  }

  /// Texto plano legible de la conversación (fuente del .txt y del PDF).
  String buildPlainText(Conversation conv, List<ChatMessage> messages) {
    final b = StringBuffer();
    b.writeln('Vierordt — Consulta clínica');
    b.writeln(conv.title);
    b.writeln('Fecha de exportación: ${DateTime.now()}');
    b.writeln('=' * 44);
    b.writeln();
    for (final m in messages.where((m) => m.role != MessageRole.system)) {
      final who = m.role == MessageRole.user ? 'Usuario' : 'Vierordt';
      b.writeln('$who:');
      b.writeln(m.content.trim());
      if (m.sources != null && m.sources!.isNotEmpty) {
        b.writeln('Fuentes: ${m.sources!.join(', ')}');
      }
      b.writeln();
    }
    b.writeln('-' * 44);
    b.writeln('Documento generado por Vierordt (asistente de apoyo clínico). '
        'La responsabilidad clínica es del profesional.');
    return b.toString();
  }

  Future<File> _exportText(
      Conversation conv, List<ChatMessage> messages) async {
    final dir = await _exportsDir();
    final file = File(p.join(dir.path, '${_fileStem(conv)}.txt'));
    await file.writeAsString(buildPlainText(conv, messages));
    _log.info('Consulta exportada a texto: ${file.path}');
    return file;
  }

  Future<File> _exportPdf(
      Conversation conv, List<ChatMessage> messages) async {
    final document = PdfDocument();
    try {
      final page = document.pages.add();
      final size = page.getClientSize();
      // Helvetica cubre el latín-1 (acentos y ñ). El .txt conserva todo en UTF-8.
      final font = PdfStandardFont(PdfFontFamily.helvetica, 11);
      PdfTextElement(text: buildPlainText(conv, messages), font: font).draw(
        page: page,
        bounds: ui.Rect.fromLTWH(24, 24, size.width - 48, size.height - 48),
        format: PdfLayoutFormat(layoutType: PdfLayoutType.paginate),
      );
      final bytes = await document.save();
      final dir = await _exportsDir();
      final file = File(p.join(dir.path, '${_fileStem(conv)}.pdf'));
      await file.writeAsBytes(bytes);
      _log.info('Consulta exportada a PDF: ${file.path}');
      return file;
    } finally {
      document.dispose();
    }
  }
}
