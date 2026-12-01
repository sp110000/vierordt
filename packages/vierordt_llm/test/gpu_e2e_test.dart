// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// GPU (Vulkan) con modelo real. Requiere VIERORDT_LLM_LIB (compilada con
// -DVLLM_VULKAN=ON), VIERORDT_TEST_MODEL y VIERORDT_TEST_GPU=1. Sin GPU real
// sirve lavapipe/llvmpipe de Mesa (Vulkan por software): prueba la ruta
// completa (carga del módulo, reparto de capas, generación), no la velocidad.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vierordt_llm/vierordt_llm.dart';

void main() {
  final model = Platform.environment['VIERORDT_TEST_MODEL'];
  final on = Platform.environment['VIERORDT_TEST_GPU'] == '1';
  final off = Platform.environment['VIERORDT_TEST_GPU'] == '0';

  // Con la GPU NO permitida, el módulo Vulkan ni se abre (un driver defectuoso
  // no puede afectar al modo CPU) y el modelo carga y genera en CPU.
  test('sin permiso: no carga Vulkan y funciona en CPU', () async {
    llamaConfigure(allowGpu: false);
    expect(llamaGpuInfo(), isEmpty);
    expect(llamaCppBuild(), isNot(contains('vulkan')));
    final m = await LlamaModel.load(model!, nCtx: 512, nGpuLayers: -1);
    expect(await m.generate('Hola', sampling: const LlamaSampling(nPredict: 2)).join(),
        isNotEmpty);
    await m.dispose();
  }, skip: (model == null || !off) ? 'sin VIERORDT_TEST_GPU=0' : false);

  test('GPU: detecta el dispositivo y genera con todas las capas en GPU',
      () async {
    llamaConfigure(allowGpu: true);
    final gpus = llamaGpuInfo();
    // ignore: avoid_print
    print('gpus="$gpus" build=${llamaCppBuild()}');
    expect(gpus, isNotEmpty);
    // Mismo prompt y muestreo voraz en GPU y en CPU: deben coincidir (salvo
    // diferencias numéricas mínimas, que en 12 tokens no cambian el texto).
    const prompt = '<|im_start|>system\nYou are a helpful assistant.<|im_end|>\n'
        '<|im_start|>user\nWhat is the capital of France? Answer in one word.'
        '<|im_end|>\n<|im_start|>assistant\n';
    Future<String> run(int layers) async {
      final m = await LlamaModel.load(model!, nCtx: 1024, nGpuLayers: layers);
      final out = await m
          .generate(prompt,
              sampling: const LlamaSampling(nPredict: 12, temperature: 0),
              stops: const ['<|im_end|>'])
          .join();
      await m.dispose();
      return out;
    }

    final gpu = await run(-1);
    final cpu = await run(0);
    // ignore: avoid_print
    print('gpu="$gpu" cpu="$cpu"');
    expect(gpu, cpu);
    expect(gpu.toLowerCase(), contains('paris'));
  },
      skip: (model == null || !on) ? 'sin VIERORDT_TEST_GPU=1' : false,
      timeout: const Timeout(Duration(minutes: 5)));
}
