// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// Integración real del motor de escritorio con el pipeline de prompt de la app.
// Requiere VIERORDT_LLM_LIB y VIERORDT_TEST_MODEL (ver
// packages/vierordt_llm/test/llama_e2e_test.dart); sin ellas se omite.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vierordt_core/vierordt_core.dart';
import 'package:vierordt/services/engine/llama_cpp_engine.dart';
import 'package:vierordt/services/core/nucleo_app.dart';

void main() {
  test('muestreo sobre los valores del motor (sin modelo)', () {
    final base = LlamaCppEngine.samplingFor(Muestreo.delMotor);
    expect(base.temperature, 0.3);
    expect(base.nPredict, 1024);
    expect(base.grammar, isNull);
    final m = LlamaCppEngine.samplingFor(const Muestreo(
        temperatura: 0.9,
        topK: 12,
        semilla: 5,
        presencia: 0.4,
        gramatica: 'root ::= "a"'));
    expect(m.temperature, 0.9);
    expect(m.topK, 12);
    expect(m.seed, 5);
    expect(m.presencePenalty, 0.4);
    expect(m.grammar, 'root ::= "a"');
    expect(m.nPredict, 1024, reason: 'lo no fijado queda como en el motor');
    expect(m.repeatPenalty, base.repeatPenalty);
  });

  final model = Platform.environment['VIERORDT_TEST_MODEL'];
  final skip =
      (model == null || Platform.environment['VIERORDT_LLM_LIB'] == null)
          ? 'define VIERORDT_LLM_LIB y VIERORDT_TEST_MODEL'
          : null;

  test('pipeline completo: plantilla del GGUF + memoria + motor llama.cpp',
      () async {
    final engine = LlamaCppEngine();
    final id = await engine.loadContext(model!,
        nCtx: 2048, nThreads: 0, useMlock: false);
    expect(id, isNotNull);

    final template =
        resolveTemplate(jinja: await engine.readChatTemplate(model), name: '');
    expect(template, ChatTemplate.chatml); // detectado del GGUF, no del nombre

    final prompt = const PromptBuilder().build(
      systemPrompt: instruccionesVierordt,
      history: const [
        ChatTurn('user', 'Me llamo Lucía y vivo en Bogotá.'),
        ChatTurn('assistant', 'Encantado, Lucía.'),
      ],
      userMessage: '¿En qué ciudad vivo? Responde solo con la ciudad.',
      template: template,
    );

    final tokens = <String>[];
    final text = await engine.complete(id!, prompt, onToken: tokens.add);
    // ignore: avoid_print
    print('respuesta="$text"');
    expect(tokens, isNotEmpty);
    expect(text!.toLowerCase(), contains('bogot')); // memoria conversacional
    for (final s in allStopSequences) {
      expect(text, isNot(contains(s)));
    }
    await engine.releaseContext(id);
  }, skip: skip, timeout: const Timeout(Duration(minutes: 3)));

  test('gramática del núcleo aplicada por el motor de la app (ABI 4)',
      () async {
    final engine = LlamaCppEngine();
    final id = await engine.loadContext(model!,
        nCtx: 1024, nThreads: 0, useMlock: false);
    final gramatica = buildGbnf(const JsonObjectSchema([
      SchemaField.enumeration('respuesta', ['si', 'no']),
    ]));
    final prompt = const PromptBuilder().build(
      systemPrompt: 'Responde en JSON.',
      history: const [],
      userMessage: '¿El agua moja?',
      template: ChatTemplate.chatml,
    );
    final text = await engine.complete(id!, prompt,
        muestreo: Muestreo(gramatica: gramatica, maxTokens: 32));
    // ignore: avoid_print
    print('gramática → $text');
    final r = validateStructuredOutput(
        text!,
        const JsonObjectSchema([
          SchemaField.enumeration('respuesta', ['si', 'no']),
        ]));
    expect(r.isValid, isTrue, reason: '${r.errors}');
    await engine.releaseContext(id);
  }, skip: skip, timeout: const Timeout(Duration(minutes: 3)));
}
