// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/storage/model_source_picker_io.dart
//
// Variante NATIVA (escritorio/móvil) de [ModelSourcePicker].
//
// Aquí el problema de memoria de la web no existe: `file_picker` devuelve una
// **ruta** y el motor nativo (`fllama`) mapea el fichero con `mmap`, sin cargarlo
// en el heap. Lo único importante es **no** pedir `withData: true`, que sí
// leería el fichero completo.
//
// El drag & drop de escritorio necesitaría un canal de plataforma
// (`desktop_drop` o similar): no se añade la dependencia hasta que la fase 4
// aborde el pulido de escritorio, y `supportsDragAndDrop` lo declara.

import 'dart:async';

import 'package:file_picker/file_picker.dart';

import 'model_file_ref.dart';

ModelSourcePicker createModelSourcePicker() => IoModelSourcePicker();

class IoModelSourcePicker implements ModelSourcePicker {
  @override
  bool get isSupported => true;

  @override
  bool get supportsDragAndDrop => false;

  @override
  Future<ModelFileRef?> pick({required List<String> extensions}) async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: extensions,
      // withData omitido a propósito: solo queremos la ruta. Con `true` se
      // leería el .gguf completo (varios GB) al heap de Dart.
    );
    final file = result?.files.singleOrNull;
    final path = file?.path;
    if (file == null || path == null) return null; // cancelado
    return ModelFileRef(
      token: path,
      fileName: file.name,
      sizeBytes: file.size,
    );
  }

  @override
  Stream<ModelFileRef> dropped({required List<String> extensions}) =>
      const Stream.empty();
}
