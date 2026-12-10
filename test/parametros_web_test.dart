// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// Ajustes de B3 → parámetros de wllama (motor web). Dart puro.

import 'package:test/test.dart';
import 'package:vierordt/services/engine/parametros_web.dart';
import 'package:vierordt/services/hardware/ajustes_inferencia.dart';
import 'package:vierordt_core/vierordt_core.dart';

void main() {
  test('sin ajustes: exactamente lo que enviaba el motor web antes de B3', () {
    expect(muestreoWeb(Muestreo.delMotor), {
      'max_tokens': 512,
      'temperature': 0.3,
      'penalty_repeat': 1.1,
      'penalty_last_n': 256,
    });
    expect(cargaWeb(AjustesInferencia.automaticos), isEmpty);
  });

  test('gramática y muestreo completo con los nombres de wllama', () {
    final m = muestreoWeb(const Muestreo(
        temperatura: 0,
        maxTokens: 64,
        topK: 20,
        topP: 0.9,
        minP: 0.05,
        presencia: 0.2,
        frecuencia: 0.1,
        semilla: 7,
        gramatica: 'root ::= "si" | "no"'));
    expect(m['temperature'], 0.0);
    expect(m['max_tokens'], 64);
    expect(m['top_k'], 20);
    expect(m['top_p'], 0.9);
    expect(m['min_p'], 0.05);
    expect(m['penalty_present'], 0.2);
    expect(m['penalty_freq'], 0.1);
    expect(m['seed'], 7);
    expect(m['grammar'], 'root ::= "si" | "no"');
  });

  test('carga: caché KV y flash attention con los tipos de wllama', () {
    expect(
        cargaWeb(const AjustesInferencia(
            tipoK: TipoKv.q8_0,
            tipoV: TipoKv.q8_0,
            flashAttn: true,
            hilos: 4,
            lote: 256,
            mlock: true,
            capasGpu: -1)),
        {
          'tipoK': 'q8_0',
          'tipoV': 'q8_0',
          'flashAttn': true,
          'hilos': 4,
          'lote': 256,
        });
  });
}
