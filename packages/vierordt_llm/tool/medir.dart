// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// Medición de B3: memoria y velocidad según el contexto y la caché KV.
//
//   VIERORDT_LLM_LIB=/ruta/libvierordt_llm.so \
//   dart run tool/medir.dart modelo.gguf <contexto> <f16|q8_0|q4_0> [tokensPrompt]
//
// Una configuración por proceso, para que el RSS sea el de esa carga. Imprime
// una línea JSON: carga, RSS, prefill (= primer token) y tokens/s.

import 'dart:convert';
import 'dart:io';

import 'package:vierordt_llm/vierordt_llm.dart';

Future<void> main(List<String> args) async {
  if (args.length < 3) {
    stderr.writeln('uso: medir.dart modelo.gguf contexto kv [tokensPrompt]');
    exit(2);
  }
  final ruta = args[0];
  final nCtx = int.parse(args[1]);
  final kv = KvCacheType.values.byName(args[2]);
  final tokensPrompt = args.length > 3 ? int.parse(args[3]) : 1000;

  final rss0 = ProcessInfo.currentRss;
  final sw = Stopwatch()..start();
  final m = await LlamaModel.load(ruta,
      nCtx: nCtx, options: LlamaLoadOptions(typeK: kv, typeV: kv));
  final cargaMs = sw.elapsedMilliseconds;
  final rssCarga = ProcessInfo.currentRss;

  // Texto de relleno variado (~1 token por palabra corta) en ChatML.
  const frase = 'El río baja por el valle y la gente del pueblo lo cruza '
      'cada mañana para ir al mercado, donde venden pan, fruta y queso. ';
  final palabras = frase.split(' ').length;
  final relleno = List.filled((tokensPrompt / palabras).ceil(), frase).join();
  final prompt = '<|im_start|>user\n$relleno\nResume el texto en una frase.'
      '<|im_end|>\n<|im_start|>assistant\n';

  sw.reset();
  int? primerMs;
  var tokens = 0;
  await for (final _ in m.generate(prompt,
      sampling: const LlamaSampling(nPredict: 64, temperature: 0),
      stops: const ['<|im_end|>'])) {
    primerMs ??= sw.elapsedMilliseconds;
    tokens++;
  }
  final totalMs = sw.elapsedMilliseconds;
  final rssFin = ProcessInfo.currentRss;
  final genMs = totalMs - (primerMs ?? totalMs);
  stdout.writeln(jsonEncode({
    'contexto': m.nCtx,
    'kv': '${m.info.typeK}/${m.info.typeV}',
    'kvRespaldo': m.info.kvRespaldo,
    'cargaMs': cargaMs,
    'rssCargaMb': (rssCarga - rss0) ~/ (1 << 20),
    'rssFinMb': rssFin ~/ (1 << 20),
    'chars': prompt.length,
    'primerTokenMs': primerMs,
    'tokens': tokens,
    'tokPorSeg': tokens > 1 && genMs > 0
        ? double.parse(((tokens - 1) * 1000 / genMs).toStringAsFixed(2))
        : null,
  }));
  await m.dispose();
}
