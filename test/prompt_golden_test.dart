// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// test/prompt_golden_test.dart
//
// CARACTERIZACIÓN del prompt (bloque B0). Congela, byte a byte, el prompt que
// produce hoy `LLMEngine.construirPrompt` para un conjunto de casos. El núcleo
// (`packages/vierordt_core`) debe reproducir exactamente estos textos: si el
// prompt cambia, el modelo responde distinto y se pierde la reutilización de
// la caché KV del prefijo (P1/P2 de docs/09, verificada en el S22).
//
// Regenerar (solo si el cambio del prompt es intencionado):
//   VIERORDT_GOLDEN_UPDATE=1 flutter test test/prompt_golden_test.dart

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vierordt/models/knowledge_chunk.dart';
import 'package:vierordt/services/chat_template.dart';
import 'package:vierordt/services/llm_engine.dart';

const _fixture = 'packages/vierordt_core/test/fixtures/prompts_b0.json';

/// Casos de entrada. Solo datos JSON, para que el núcleo los pueda leer sin
/// depender de la app.
List<Map<String, dynamic>> casos() {
  Map<String, dynamic> frag(String id, String doc, String texto,
          [Map<String, dynamic>? meta]) =>
      {'id': id, 'documento': doc, 'texto': texto, 'metadata': meta};
  final largo =
      List.filled(40, 'texto denso de un documento técnico').join(' ');
  final historialLargo = [
    for (var i = 0; i < 30; i++) ...[
      {'role': 'user', 'content': 'Pregunta número $i sobre el proyecto ' * 3},
      {'role': 'assistant', 'content': 'Respuesta número $i con detalle ' * 6},
    ],
  ];
  const ahora = '2026-12-09T10:30:00.000';
  Map<String, dynamic> caso(String nombre, String pregunta,
          {List<Map<String, dynamic>> historial = const [],
          List<Map<String, dynamic>> fragmentos = const [],
          String memoria = '',
          int contexto = 2048,
          String plantilla = 'chatml'}) =>
      {
        'nombre': nombre,
        'pregunta': pregunta,
        'historial': historial,
        'fragmentos': fragmentos,
        'memoria': memoria,
        'contexto': contexto,
        'plantilla': plantilla,
        'ahora': ahora,
      };
  const mem = '\n\nLo que el usuario te pidió recordar (tenlo en cuenta '
      'cuando sea pertinente):\n- Trabajo en Flutter';
  return [
    caso('conversacional', 'Hola, ¿quién eres?'),
    caso('herramienta-calculo', '¿Cuánto es 12*7 + 3?'),
    caso('herramienta-fecha', '¿Qué día es hoy?'),
    caso('rag-pagina', '¿Qué dice el contrato sobre la renovación?',
        fragmentos: [
          frag('c1', 'contrato.pdf', 'La renovación es automática cada año.',
              {'pagina': 4, 'section': 'Cláusulas'}),
        ]),
    caso('rag-recorte', 'Resume el documento', fragmentos: [
      frag('a', 'manual.pdf', largo, {'pagina': 1}),
      frag('b', 'manual.pdf', largo, {'pagina': 2}),
      frag('c', 'otro.pdf', largo),
    ]),
    caso('rag-codigo', '¿Qué hace main?', fragmentos: [
      frag('k', 'app', 'void main() => runApp(const App());', {
        'tipo': 'codigo',
        'ruta': 'lib/main.dart',
        'lineaInicio': 1,
        'lineaFin': 3,
      }),
    ]),
    caso('rag-y-herramienta', '¿Cuánto es el 15% de 80 según la tabla?',
        fragmentos: [frag('t', 'tabla.pdf', 'Descuento del 15 %.', null)]),
    caso('memoria', '¿Qué lenguaje uso?', memoria: mem),
    caso('historial-largo-2048', 'Sigue', historial: historialLargo),
    caso('historial-largo-4096', 'Sigue',
        historial: historialLargo, contexto: 4096),
    caso('historial-deduplica', 'Y ahora?', historial: [
      {'role': 'user', 'content': 'Primera'},
      {'role': 'assistant', 'content': 'Respuesta'},
      {'role': 'user', 'content': 'Y ahora?'},
    ]),
    for (final t in ['llama3', 'gemma', 'phi3', 'mistral'])
      caso('plantilla-$t', 'Explica RAG',
          historial: [
            {'role': 'user', 'content': 'Hola'},
            {'role': 'assistant', 'content': 'Hola, ¿en qué te ayudo?'},
          ],
          fragmentos: [
            frag('r', 'notas.pdf', 'RAG = recuperación + generación.')
          ],
          memoria: mem,
          plantilla: t),
  ];
}

String promptActual(Map<String, dynamic> c) => LLMEngine.construirPrompt(
      history: [
        for (final m in (c['historial'] as List).cast<Map>())
          {'role': '${m['role']}', 'content': '${m['content']}'},
      ],
      userMessage: c['pregunta'] as String,
      ragContext: [
        for (final (i, f) in (c['fragmentos'] as List).cast<Map>().indexed)
          KnowledgeChunk(
            id: '${f['id']}',
            documentId: 'doc-${f['documento']}',
            documentName: '${f['documento']}',
            content: '${f['texto']}',
            chunkIndex: i,
            embedding: const [],
            metadata: (f['metadata'] as Map?)?.cast<String, dynamic>(),
          ),
      ],
      memoria: c['memoria'] as String,
      contextSize: c['contexto'] as int,
      template: ChatTemplate.values.byName(c['plantilla'] as String),
      ahora: DateTime.parse(c['ahora'] as String),
    );

void main() {
  test('el prompt actual coincide con las fixtures congeladas', () {
    final generados = [
      for (final c in casos())
        {
          ...c,
          'instrucciones': LLMEngine.systemPrompt,
          'prompt': promptActual(c)
        },
    ];
    final f = File(_fixture);
    if (Platform.environment['VIERORDT_GOLDEN_UPDATE'] == '1') {
      f.parent.createSync(recursive: true);
      f.writeAsStringSync(
          '${const JsonEncoder.withIndent('  ').convert(generados)}\n');
    }
    final congelados = (jsonDecode(f.readAsStringSync()) as List).cast<Map>();
    expect(congelados.length, generados.length);
    for (var i = 0; i < generados.length; i++) {
      expect(generados[i]['prompt'], congelados[i]['prompt'],
          reason: 'caso ${congelados[i]['nombre']}');
    }
  });
}
