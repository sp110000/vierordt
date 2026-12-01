// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// Lector NATIVO: syncfusion en un isolate, para no congelar la interfaz con
// PDFs grandes.

import 'dart:isolate';
import 'dart:typed_data';

import 'pdf_text_reader.dart';
import 'pdf_text_reader_syncfusion.dart';

PdfTextReader createPdfTextReader() => _IsolatePdfTextReader();

class _IsolatePdfTextReader implements PdfTextReader {
  @override
  Future<List<String>> extractPerPage(
    Uint8List bytes, {
    void Function(int hechas, int total)? onPagina,
  }) async {
    final paginas = await Isolate.run(() => extraerConSyncfusion(bytes));
    onPagina?.call(paginas.length, paginas.length);
    return paginas;
  }
}
