// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/conversation_exporter_web.dart
//
// Variante WEB del exportador: genera el PDF o el texto en memoria y lo entrega
// como **descarga del navegador** (Blob + enlace `download`). Sin red: el Blob
// es local. La selecciona `conversation_exporter_factory.dart`.

import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import '../models/conversation.dart';
import '../models/message.dart';
import 'conversation_exporter.dart';
import 'conversation_render.dart';

ConversationExporter createConversationExporter() => WebConversationExporter();

@JS('Blob')
extension type _Blob._(JSObject _) implements JSObject {
  external factory _Blob(JSArray<JSAny> parts, JSObject options);
}

@JS('URL.createObjectURL')
external JSString _createObjectUrl(JSObject blob);

@JS('URL.revokeObjectURL')
external void _revokeObjectUrl(JSString url);

@JS('document')
external JSObject get _document;

class WebConversationExporter implements ConversationExporter {
  @override
  bool get isSupported => true;

  @override
  Future<String> export(
    Conversation conv,
    List<ChatMessage> messages, {
    required ExportFormat format,
  }) async {
    final stem = exportFileStem(conv);
    final (Uint8List bytes, String name, String mime) = switch (format) {
      ExportFormat.pdf => (
          await buildConversationPdf(conv, messages),
          '$stem.pdf',
          'application/pdf'
        ),
      ExportFormat.text => (
          Uint8List.fromList(
              utf8.encode(buildConversationText(conv, messages))),
          '$stem.txt',
          'text/plain;charset=utf-8'
        ),
    };
    _download(bytes, name, mime);
    return 'Descargas del navegador · $name';
  }

  void _download(Uint8List bytes, String name, String mime) {
    final options = JSObject()..['type'] = mime.toJS;
    final blob = _Blob(<JSAny>[bytes.toJS].toJS, options);
    final url = _createObjectUrl(blob);
    final a = _document.callMethod<JSObject>('createElement'.toJS, 'a'.toJS);
    a['href'] = url;
    a['download'] = name.toJS;
    final body = _document['body'] as JSObject;
    body.callMethod('appendChild'.toJS, a);
    a.callMethod('click'.toJS);
    body.callMethod('removeChild'.toJS, a);
    // Se revoca después: algunos navegadores leen el Blob tras el click.
    Future<void>.delayed(
        const Duration(seconds: 30), () => _revokeObjectUrl(url));
  }
}
