// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/storage/model_file_ref.dart
//
// Referencia a un fichero elegido por el usuario, **sin sus bytes**, y la
// interfaz que las produce. Dart puro: ni `dart:io` ni `dart:js_interop`.
//
// Es la corrección del defecto central de la ruta web anterior: cargar un modelo
// materializaba el `.gguf` completo en memoria TRES veces
// (`FilePicker(withData: true)` → `Uint8List` en el heap de Dart → `bytes.toJS`
// → `new Blob([bytes])`). Para el rango objetivo de 2–8 GB eso pide del orden de
// 3× el tamaño del modelo en asignaciones simultáneas, en una pestaña cuyo techo
// práctico de `ArrayBuffer` ronda los 2–4 GB: no es lento, es imposible.
// Ver `docs/17-plan-dropgguf.md` §4.4.
//
// Regla de diseño: **los bytes del modelo no entran nunca en el heap de Dart.**
// Dart maneja solo un token opaco.

/// Referencia a un fichero del sistema, sin su contenido.
class ModelFileRef {
  /// Identificador opaco del fichero, interpretado por la implementación de la
  /// plataforma: en web indexa un objeto `File` retenido en el lado JS; en
  /// escritorio/móvil es la ruta en disco.
  final String token;

  /// Nombre del fichero, para mostrarlo en la UI.
  final String fileName;

  /// Tamaño en bytes. En web lo da `File.size` sin leer el contenido.
  final int sizeBytes;

  const ModelFileRef({
    required this.token,
    required this.fileName,
    required this.sizeBytes,
  });

  /// Tamaño legible (MB o GB) para la UI.
  String get sizeLabel {
    const mb = 1024 * 1024;
    if (sizeBytes >= 1024 * mb) {
      return '${(sizeBytes / (1024 * mb)).toStringAsFixed(1)} GB';
    }
    return '${(sizeBytes / mb).round()} MB';
  }

  @override
  String toString() => 'ModelFileRef($fileName, $sizeLabel)';
}

/// Obtiene [ModelFileRef]s por selección explícita o por *drag & drop*.
///
/// Implementación seleccionada por plataforma (misma costura que el resto de
/// `services/`): ver `model_source_picker_factory.dart`.
abstract class ModelSourcePicker {
  /// ¿Puede esta plataforma entregar ficheros? (`false` en plataformas sin
  /// selector ni drop.)
  bool get isSupported;

  /// ¿Soporta arrastrar y soltar? En Android no; en web y escritorio sí.
  bool get supportsDragAndDrop;

  /// Abre el selector de ficheros del sistema, filtrando por [extensions]
  /// (sin punto, p. ej. `['gguf']`). Devuelve `null` si el usuario cancela.
  Future<ModelFileRef?> pick({required List<String> extensions});

  /// Ficheros soltados sobre la ventana cuya extensión esté en [extensions].
  ///
  /// Debe llamarse **una sola vez** por conjunto de extensiones: la
  /// implementación instala los listeners de la plataforma en la primera
  /// llamada. Emite un evento por fichero.
  Stream<ModelFileRef> dropped({required List<String> extensions});
}
