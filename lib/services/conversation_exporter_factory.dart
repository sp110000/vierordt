// lib/services/conversation_exporter_factory.dart
//
// Selección del exportador de conversaciones por plataforma (imports
// condicionales): nativo (dart:io + syncfusion) o web (no soportado). Provee
// `createConversationExporter()`.
export 'conversation_exporter_io.dart'
    if (dart.library.js_interop) 'conversation_exporter_web.dart';
