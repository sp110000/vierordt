// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// ABI 4 con un GGUF real: dispositivos, datos del modelo, caché KV cuantizada,
// gramática GBNF y penalizaciones. Requiere:
//   VIERORDT_LLM_LIB=/ruta/libvierordt_llm.so
//   VIERORDT_TEST_MODEL=/ruta/modelo.gguf   (p. ej. Qwen2.5 0.5B Instruct)
// Sin esas variables se omite.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vierordt_llm/vierordt_llm.dart';

void main() {
  final model = Platform.environment['VIERORDT_TEST_MODEL'];
  final lib = Platform.environment['VIERORDT_LLM_LIB'];
  final skip = (model == null || lib == null)
      ? 'define VIERORDT_LLM_LIB y VIERORDT_TEST_MODEL'
      : null;

  String chat(String pregunta) =>
      '<|im_start|>system\nEres un asistente conciso.<|im_end|>\n'
      '<|im_start|>user\n$pregunta<|im_end|>\n<|im_start|>assistant\n';

  Future<String> generar(LlamaModel m, String prompt, LlamaSampling s) async =>
      (await m.generate(prompt,
              sampling: s, stops: const ['<|im_end|>']).toList())
          .join();

  test('dispositivos: al menos la CPU, con su memoria', () {
    final devs = llamaDevices();
    // ignore: avoid_print
    print(devs.join('\n'));
    expect(devs, isNotEmpty);
    expect(devs.any((d) => d.tipo == 'cpu'), isTrue);
    for (var i = 0; i < devs.length; i++) {
      expect(devs[i].indice, i);
    }
  }, skip: skip);

  test('cabecera del GGUF sin cargar: coincide con el modelo cargado',
      () async {
    final g = (await llamaGgufInfo(model!))!;
    // ignore: avoid_print
    print(g);
    expect(g.tamanoBytes, File(model).lengthSync());
    final m = await LlamaModel.load(model, nCtx: 512);
    try {
      expect(g.nLayer, m.info.nLayer);
      expect(g.nHeadKv, m.info.nHeadKv);
      expect(g.nHead, m.info.nHead);
      expect(g.nEmbd, m.info.nEmbd);
      expect(g.nCtxTrain, m.info.nCtxTrain);
      expect(g.keyLength, greaterThan(0));
    } finally {
      await m.dispose();
    }
    expect(await llamaGgufInfo('/no/existe.gguf'), isNull);
  }, skip: skip);

  test('datos del modelo y carga por defecto (f16, como ABI 3)', () async {
    final m = await LlamaModel.load(model!, nCtx: 1024);
    try {
      // ignore: avoid_print
      print(m.info);
      expect(m.info.nLayer, greaterThan(0));
      expect(m.info.nHeadKv, greaterThan(0));
      expect(m.info.nEmbd, greaterThan(0));
      expect(m.info.nCtx, 1024);
      expect(m.info.tamanoBytes, greaterThan(0));
      expect(m.info.typeK, 'f16');
      expect(m.info.typeV, 'f16');
      expect(m.info.kvRespaldo, isFalse);
    } finally {
      await m.dispose();
    }
  }, skip: skip);

  test('caché KV q8_0: carga, la declara y responde igual de bien', () async {
    final m = await LlamaModel.load(model!,
        nCtx: 1024,
        options: const LlamaLoadOptions(
            typeK: KvCacheType.q8_0, typeV: KvCacheType.q8_0));
    try {
      // ignore: avoid_print
      print(m.info);
      expect(m.info.kvRespaldo, isFalse,
          reason: 'en CPU x86 flash attention admite KV cuantizada');
      expect(m.info.typeK, 'q8_0');
      expect(m.info.typeV, 'q8_0');
      final r = await generar(
          m,
          chat('¿Cuál es la capital de Francia? Responde con una palabra.'),
          const LlamaSampling(temperature: 0, nPredict: 16));
      // ignore: avoid_print
      print('q8_0 → "$r"');
      expect(r.toLowerCase(), contains('par'));
    } finally {
      await m.dispose();
    }
  }, skip: skip);

  group('gramática GBNF', () {
    late LlamaModel m;
    setUpAll(() async {
      if (skip != null) return;
      m = await LlamaModel.load(model!, nCtx: 1024);
    });
    tearDownAll(() async {
      if (skip == null) await m.dispose();
    });

    const gramaticaJson = r'''
root   ::= "{" ws "\"capital\"" ws ":" ws string ws "," ws "\"pais\"" ws ":" ws string ws "}"
string ::= "\"" [A-Za-zÀ-ÿ ]+ "\""
ws     ::= [ ]?
''';

    test('la salida cumple la gramática y es JSON válido', () async {
      final r = await generar(
          m,
          chat('Dame la capital de Francia.'),
          const LlamaSampling(
              temperature: 0, nPredict: 64, grammar: gramaticaJson));
      // ignore: avoid_print
      print('gbnf → $r');
      // La gramática garantiza la FORMA (JSON con esas claves), no que el
      // dato sea correcto: eso depende del modelo (0.5B llega a decir
      // «Bruselas»).
      final j = jsonDecode(r) as Map<String, dynamic>;
      expect(j.keys.toSet(), {'capital', 'pais'});
      expect(j['capital'], isA<String>());
    }, skip: skip);

    test('elección cerrada: solo puede responder sí o no', () async {
      final r = await generar(
          m,
          chat('¿París está en Francia?'),
          const LlamaSampling(
              temperature: 0.8, nPredict: 8, grammar: 'root ::= "sí" | "no"'));
      expect(r, anyOf('sí', 'no'));
    }, skip: skip);

    test('gramática inválida: error claro, el modelo sigue sirviendo',
        () async {
      await expectLater(
          generar(
              m,
              chat('Hola'),
              const LlamaSampling(
                  nPredict: 8, grammar: 'root ::= ( sin cerrar')),
          throwsA(isA<LlamaException>()
              .having((e) => e.message, 'mensaje', contains('gramática'))));
      final r = await generar(
          m,
          chat('¿Cuál es la capital de Francia? Responde con una palabra.'),
          const LlamaSampling(temperature: 0, nPredict: 16));
      expect(r.toLowerCase(), contains('par'));
    }, skip: skip);

    test('penalizaciones de presencia y frecuencia no rompen la generación',
        () async {
      final r = await generar(
          m,
          chat('Escribe una frase sobre el mar.'),
          const LlamaSampling(
              temperature: 0,
              nPredict: 32,
              presencePenalty: 0.5,
              frequencyPenalty: 0.5));
      expect(r.trim(), isNotEmpty);
    }, skip: skip);
  });

  test('dispositivo inexistente: error claro', () async {
    await expectLater(
        LlamaModel.load(model!,
            nCtx: 512,
            nGpuLayers: -1,
            options: const LlamaLoadOptions(gpuDevice: 99)),
        throwsA(isA<LlamaException>()
            .having((e) => e.message, 'mensaje', contains('dispositivo'))));
  }, skip: skip);
}
