// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/import/document_importer.dart
//
// Abstracción de la IMPORTACIÓN de documentos (selección + copia + extracción de
// fragmentos), web-safe. Saca del `AppState` toda la dependencia de `dart:io`,
// `file_picker` y `pdf_processor` (OCR con google_mlkit, solo-nativo).
//
// Implementaciones (seleccionadas por `document_importer_factory.dart`):
//   - `IoDocumentImporter` (escritorio/móvil): selector + copia a disco + OCR.
//   - `WebDocumentImporter` (navegador): NO soportado (mlkit no tiene web).

import '../../models/knowledge_chunk.dart';

/// Resultado de importar un documento: metadatos + fragmentos extraídos.
class ImportedDocument {
  final String fileName;

  /// Ruta en disco del fichero copiado (cadena vacía si no aplica).
  final String storagePath;
  final int sizeKb;
  final List<KnowledgeChunk> chunks;
  final bool hasError;
  final String? errorMessage;

  ImportedDocument({
    required this.fileName,
    required this.storagePath,
    required this.sizeKb,
    this.chunks = const [],
    this.hasError = false,
    this.errorMessage,
  });
}

abstract class DocumentImporter {
  /// ¿Está disponible la importación de documentos en esta plataforma?
  bool get isSupported;

  /// Abre el selector de ficheros, copia el PDF a almacenamiento propio y extrae
  /// sus fragmentos. Devuelve `null` si el usuario cancela. [onStatus] informa
  /// las fases para la UI. Lanza [UnsupportedError] donde no esté soportada (web).
  Future<ImportedDocument?> pickAndExtract({
    void Function(String status)? onStatus,
  });

  /// Borra un fichero almacenado (best-effort). No-op si [path] es `null`.
  Future<void> deleteStored(String? path);
}
