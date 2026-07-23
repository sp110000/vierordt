import 'dart:io';
import 'package:vierordt/models/processing_result.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:logging/logging.dart';
import 'package:uuid/uuid.dart';
import '../models/knowledge_chunk.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:pdfx/pdfx.dart' as pdfx;
import 'intent_classifier.dart';

/// Procesador avanzado de PDFs médicos para RAG.
///
/// Utiliza extracción basada en capas y un algoritmo de división recursiva
/// para preservar la coherencia semántica de los protocolos clínicos.
class PDFProcessor {
  static final _log = Logger('PDFProcessor');

  // Ajustes optimizados para textos médicos densos.
  static const int _defaultChunkSize =
      1024; // Aumentamos para capturar más contexto.
  static const int _defaultOverlap =
      200; // Aumentamos para mejorar la continuidad entre chunks.

  /// Procesa un archivo PDF y lo convierte en fragmentos optimizados para búsqueda vectorial.
  static Future<ProcessingResult> processFile(
      File file, String fileName) async {
    _log.info('Iniciando procesamiento del archivo: $fileName');
    final List<KnowledgeChunk> chunks = [];
    PdfDocument? document;
    pdfx.PdfDocument? renderDoc; // Documento para pdfx (rasterización OCR)

    String currentSection =
        'unknown'; // Variable para rastrear la sección actual
    try {
      document = PdfDocument(inputBytes: await file.readAsBytes());
      final PdfTextExtractor extractor = PdfTextExtractor(document);
      int globalChunkIndex = 0;

      // Abrir el documento también con pdfx para poder rasterizar
      renderDoc = await pdfx.PdfDocument.openFile(file.path);

      for (int i = 0; i < document.pages.count; i++) {
        // Extraemos texto con layout para intentar preservar columnas
        String pageText =
            extractor.extractText(startPageIndex: i, endPageIndex: i);

        // MEJORA 3: Lógica de OCR para páginas escaneadas
        // Heurística: si la extracción de texto normal devuelve muy poco contenido, asumimos que es una página escaneada y aplicamos OCR.
        if (pageText.trim().length < 20) {
          // Umbral ajustable
          _log.info('Página ${i + 1} parece escaneada. Aplicando OCR...');
          final ocrText = await _runOcrOnPage(renderDoc, i + 1);
          if (ocrText.isNotEmpty) {
            pageText = ocrText;
            _log.fine(
                'OCR extrajo ${ocrText.length} caracteres de la página ${i + 1}.');
          }
        }

        if (pageText.trim().isEmpty) continue;

        // La limpieza ahora devuelve el texto y la sección detectada
        // PRIMERO, intentamos procesar como tabla
        String processedText = _processTablesAsMarkdown(pageText);

        // LUEGO, limpiamos y detectamos estructura en el resto del texto
        final (String cleanedText, String? detectedSection) =
            _cleanAndDetectStructure(processedText);
        if (detectedSection != null) currentSection = detectedSection;

        final List<String> splitTexts = _createChunks(
          cleanedText,
          chunkSize: _defaultChunkSize,
          overlap: _defaultOverlap,
        );

        for (final text in splitTexts) {
          final category = IntentClassifier.classify(text);
          chunks.add(KnowledgeChunk(
            id: const Uuid().v4(),
            documentId: '', // Se asigna al guardar en DB
            documentName: fileName,
            content: text,
            chunkIndex: globalChunkIndex++,
            metadata: {'section': currentSection},
            categoria: category, // TAREA 8: Asignar categoría
            embedding: [], // Se genera en el RagService
          ));
        }
      }
      _log.info(
          'Procesamiento de "$fileName" completado. Se generaron ${chunks.length} fragmentos.');

      if (chunks.isEmpty) {
        return ProcessingResult(
            chunks: [],
            errorMessage:
                'No se pudo extraer contenido textual del PDF. Puede que sea un documento escaneado de baja calidad o esté vacío.');
      }

      return ProcessingResult(chunks: chunks);
    } catch (e, stackTrace) {
      _log.severe('Error al procesar el PDF "$fileName"', e, stackTrace);
      return ProcessingResult(
          chunks: [],
          errorMessage:
              'Error al procesar el PDF. El archivo podría estar dañado, protegido con contraseña o en un formato no compatible.');
    } finally {
      document?.dispose();
      await renderDoc?.close();
    }
  }

  /// Ejecuta OCR en una página de PDF.
  ///
  /// Rasteriza la página a PNG con pdfx y la pasa a ML Kit mediante
  /// `InputImage.fromFilePath` (fiable en Android; la ruta de bytes crudos
  /// `bgra8888` no es válida en Android).
  static Future<String> _runOcrOnPage(
      pdfx.PdfDocument renderDoc, int pageNumber) async {
    final textRecognizer = TextRecognizer();
    pdfx.PdfPage? page;
    Directory? tmpDir;
    try {
      // 1. Abrir la página (la primera es la 1).
      page = await renderDoc.getPage(pageNumber);

      // 2. Rasterizar la página a PNG (fondo blanco para mejor OCR).
      final pageImage = await page.render(
        width: page.width,
        height: page.height,
        format: pdfx.PdfPageImageFormat.png,
        backgroundColor: '#FFFFFF',
      );
      if (pageImage == null) return '';

      // 3. Escribir a un fichero temporal y reconocer el texto.
      tmpDir = await Directory.systemTemp.createTemp('vierordt_ocr');
      final imgFile = File('${tmpDir.path}/page_$pageNumber.png');
      await imgFile.writeAsBytes(pageImage.bytes);

      final inputImage = InputImage.fromFilePath(imgFile.path);
      final RecognizedText recognizedText =
          await textRecognizer.processImage(inputImage);

      return recognizedText.text;
    } catch (e, stackTrace) {
      _log.severe(
          'Error durante el proceso de OCR en una página.', e, stackTrace);
      return '';
    } finally {
      // Liberar recursos: página, reconocedor y ficheros temporales.
      await page?.close();
      textRecognizer.close();
      if (tmpDir != null && await tmpDir.exists()) {
        try {
          await tmpDir.delete(recursive: true);
        } catch (_) {/* ignorar */}
      }
    }
  }

  /// Intenta detectar y formatear tablas como Markdown.
  /// Esta es una implementación heurística y puede necesitar ajustes.
  static String _processTablesAsMarkdown(String text) {
    // Heurística simple: si una línea tiene múltiples secuencias de espacios largos,
    // podría ser una fila de una tabla.
    final lines = text.split('\n');
    final processedLines = lines.map((line) {
      if (line.contains(RegExp(r'\s{5,}'))) {
        // Reemplaza secuencias de espacios con separadores de celda de Markdown.
        final tableRow = line.trim().replaceAll(RegExp(r'\s{2,}'), ' | ');
        return '| $tableRow |';
      }
      return line;
    }).toList();
    return processedLines.join('\n');
  }

  /// Detecta secciones estructurales y limpia el texto.
  /// Devuelve una tupla: (texto_limpio, nombre_de_seccion_detectada | null).
  static (String, String?) _cleanAndDetectStructure(String text) {
    String? detectedSection;

    // Expresiones regulares para detectar encabezados de sección comunes
    final sectionHeaders = {
      'abstract':
          RegExp(r'^\s*Abstract\b', caseSensitive: false, multiLine: true),
      'introduction':
          RegExp(r'^\s*Introduction\b', caseSensitive: false, multiLine: true),
      'methods': RegExp(r'^\s*Methods\b|Materials and Methods\b',
          caseSensitive: false, multiLine: true),
      'results':
          RegExp(r'^\s*Results\b', caseSensitive: false, multiLine: true),
      'discussion':
          RegExp(r'^\s*Discussion\b', caseSensitive: false, multiLine: true),
      'conclusion':
          RegExp(r'^\s*Conclusion\b', caseSensitive: false, multiLine: true),
      'references': RegExp(r'^\s*References\b|Bibliography\b',
          caseSensitive: false, multiLine: true),
    };

    for (var entry in sectionHeaders.entries) {
      if (entry.value.hasMatch(text)) {
        detectedSection = entry.key;
        _log.fine('Sección detectada: $detectedSection');
        break;
      }
    }

    final cleanedText = text
        // 1. Unir palabras cortadas por guion al final de la línea.
        .replaceAll(RegExp(r'-\s*\n'), '')
        // 2. Reemplazar múltiples saltos de línea con uno doble (marcador de párrafo).
        .replaceAll(RegExp(r'\n\s*\n'), '\n\n')
        // 3. Reemplazar saltos de línea simples con un espacio (une líneas dentro de un párrafo).
        .replaceAll(RegExp(r'(?<!\n)\n(?!\n)'), ' ')
        // 4. Eliminar encabezados y pies de página (más agresivo).
        .replaceAll(
            RegExp(r'Página\s+\d+\s+de\s+\d+', caseSensitive: false), '')
        .replaceAll(RegExp(r'Capítulo\s+\d+', caseSensitive: false), '')
        // Eliminar los propios encabezados de sección para no duplicar información.
        .replaceAll(
            RegExp(
                r'^\s*(Abstract|Introduction|Methods|Results|Discussion|Conclusion|References)\b',
                caseSensitive: false,
                multiLine: true),
            '')
        // 5. Eliminar URLs.
        .replaceAll(RegExp(r'https?://\S+'), '')
        // 6. Eliminar caracteres de control y errores de encoding, preservando acentos y ñ.
        .replaceAll(RegExp(r'[^\w\s\.,\-\(\)áéíóúÁÉÍÓÚñÑ]'), ' ')
        // 7. Comprimir múltiples espacios en uno solo.
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    return (cleanedText, detectedSection);
  }

  // --- NUEVA LÓGICA DE CHUNKING RECURSIVO ---

  /// Crea chunks a partir de un texto usando una estrategia de división recursiva.
  static List<String> _createChunks(String text,
      {required int chunkSize, required int overlap}) {
    final finalChunks = <String>[];
    final initialChunks =
        _recursiveSplit(text, ["\n\n", "\n", ". ", " "], chunkSize);

    String? currentChunk;
    for (final chunk in initialChunks) {
      if (currentChunk == null) {
        currentChunk = chunk;
        continue;
      }

      // Si el chunk actual y el siguiente caben juntos, los fusionamos.
      if (currentChunk.length + chunk.length + 1 <= chunkSize) {
        currentChunk += ' $chunk';
      } else {
        // El chunk actual está lleno, lo añadimos a la lista final.
        finalChunks.add(currentChunk);
        // El nuevo chunk actual empieza con el solapamiento del anterior.
        final overlapIndex = currentChunk.length - overlap;
        final overlapText =
            currentChunk.substring(overlapIndex > 0 ? overlapIndex : 0);
        currentChunk = '$overlapText $chunk';
      }
    }

    if (currentChunk != null) {
      finalChunks.add(currentChunk);
    }

    return finalChunks;
  }

  /// Algoritmo de división recursiva real.
  /// Intenta dividir por una lista de separadores, de más a menos importante.
  static List<String> _recursiveSplit(
      String text, List<String> separators, int chunkSize) {
    // 1. Caso base: si el texto es más pequeño que el tamaño del chunk, lo devolvemos.
    if (text.length <= chunkSize) {
      return [text];
    }

    // 1b. Sin más separadores disponibles pero el texto sigue excediendo el
    //     límite (p. ej. un token larguísimo sin espacios): partimos de forma
    //     dura por tamaño. Evita `StateError: No element` en `separators.first`.
    if (separators.isEmpty) {
      final pieces = <String>[];
      for (var start = 0; start < text.length; start += chunkSize) {
        final end = start + chunkSize;
        pieces.add(text.substring(start, end < text.length ? end : text.length));
      }
      return pieces;
    }

    // 2. Encontrar el mejor separador para este nivel de recursión.
    final separator = separators.first;
    final nextSeparators =
        separators.length > 1 ? separators.sublist(1) : <String>[];

    // 3. Dividir el texto por el separador.
    final splits = text.split(separator);

    // 4. Procesar cada división.
    List<String> goodSplits = [];
    String buffer = "";

    for (final s in splits) {
      // Si la parte es más grande que el chunk, la dividimos recursivamente.
      if (s.length > chunkSize) {
        if (buffer.isNotEmpty) {
          goodSplits.add(buffer.trim());
          buffer = "";
        }
        // Llamada recursiva con los siguientes separadores.
        goodSplits.addAll(_recursiveSplit(s, nextSeparators, chunkSize));
      } else {
        // Si la parte cabe, la añadimos al buffer.
        if ((buffer + separator + s).length > chunkSize) {
          goodSplits.add(buffer.trim());
          buffer = s;
        } else {
          buffer += (buffer.isEmpty ? "" : separator) + s;
        }
      }
    }

    if (buffer.isNotEmpty) {
      goodSplits.add(buffer.trim());
    }

    return goodSplits;
  }
}
