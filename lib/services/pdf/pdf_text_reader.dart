// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/pdf/pdf_text_reader.dart
//
// Responsabilidad ÚNICA: **extracción del texto embebido** de un PDF, página a
// página, SIN bloquear la interfaz:
//   - nativo: syncfusion (Dart puro) en un isolate aparte;
//   - web: pdf.js (ya vendorizado), que trabaja en su propio worker.
// Con syncfusion en el hilo de la UI, un PDF grande dejaba la app congelada
// (en el móvil, la PWA no respondía a nada).

import 'dart:typed_data';

export 'pdf_text_reader_io.dart'
    if (dart.library.js_interop) 'pdf_text_reader_web.dart';

abstract class PdfTextReader {
  /// Texto embebido de cada página (índice = página, 0-based). Una página
  /// escaneada devuelve texto casi vacío. [onPagina] informa del avance.
  Future<List<String>> extractPerPage(
    Uint8List bytes, {
    void Function(int hechas, int total)? onPagina,
  });
}
