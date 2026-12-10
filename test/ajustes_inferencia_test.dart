// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// Ajustes de inferencia y contexto automático (B3, punto 13). Dart puro.

import 'package:test/test.dart';
import 'package:vierordt/services/hardware/ajustes_inferencia.dart';
import 'package:vierordt/services/hardware/contexto_auto.dart';

/// Qwen2.5 3B Q4_K_M: 36 capas, 2 cabezas KV de 128 (cabecera real).
const qwen3b = PerfilKv(
    nLayer: 36,
    nHeadKv: 2,
    keyLength: 128,
    valueLength: 128,
    nCtxTrain: 32768,
    modeloBytes: 2104932768);

/// Qwen2.5 0.5B Q4_K_M (cabecera leída con vllm_gguf_info).
const qwen05 = PerfilKv(
    nLayer: 24,
    nHeadKv: 2,
    keyLength: 64,
    valueLength: 64,
    nCtxTrain: 32768,
    modeloBytes: 491400032);

void main() {
  group('caché KV', () {
    test('bytes por token: f16 y la mitad (aprox.) con q8_0', () {
      // 36 capas × 2 cabezas × (128 + 128) × 2 bytes = 36864
      expect(bytesKvPorToken(qwen3b, TipoKv.f16, TipoKv.f16), 36864);
      expect(bytesKvPorToken(qwen3b, TipoKv.q8_0, TipoKv.q8_0), 19584);
      expect(bytesKvPorToken(qwen3b, TipoKv.q4_0, TipoKv.q4_0), 10368);
    });

    test('MB de KV para un contexto', () {
      expect(memoriaKvMb(qwen3b, 4096, TipoKv.f16, TipoKv.f16), 144);
      expect(memoriaKvMb(qwen3b, 32768, TipoKv.f16, TipoKv.f16), 1152);
    });
  });

  group('contexto automático', () {
    test('móvil y web: la regla anterior si la caché cabe', () {
      expect(contextoAuto(plataforma: 'android', ramMb: 7800, perfil: qwen3b),
          4096);
      expect(contextoAuto(plataforma: 'android', ramMb: 4000, perfil: qwen05),
          2048);
      expect(contextoAuto(plataforma: 'web', ramMb: null), 2048);
      expect(contextoAuto(plataforma: 'ios', ramMb: 8192), 4096);
    });

    test('móvil: nunca por debajo del mínimo aunque no quepa', () {
      expect(contextoAuto(plataforma: 'android', ramMb: 3000, perfil: qwen3b),
          contextoMinimo);
    });

    test('escritorio sin datos del modelo: lo de antes (el doble)', () {
      expect(contextoAuto(plataforma: 'linux', ramMb: 16000), 8192);
      expect(contextoAuto(plataforma: 'windows', ramMb: 4000), 4096);
    });

    test('escritorio con datos: lo que cabe, entre 4096 y 8192', () {
      expect(contextoAuto(plataforma: 'linux', ramMb: 16000, perfil: qwen3b),
          8192);
      // 6 GB: 3686 − 2007 − 1024 = 655 MB → 18 k tokens → tope 8192
      expect(contextoAuto(plataforma: 'windows', ramMb: 6144, perfil: qwen3b),
          8192);
      // 4 GB: no cabe casi nada → suelo de 4096
      expect(contextoAuto(plataforma: 'windows', ramMb: 4096, perfil: qwen3b),
          4096);
    });

    test('nunca más que el contexto de entrenamiento', () {
      const corto = PerfilKv(
          nLayer: 12,
          nHeadKv: 12,
          keyLength: 64,
          valueLength: 64,
          nCtxTrain: 2048,
          modeloBytes: 100 << 20);
      expect(
          contextoAuto(plataforma: 'linux', ramMb: 32000, perfil: corto), 2048);
    });

    test('con KV q8_0 cabe más contexto', () {
      final f16 =
          contextoQueCabe(plataforma: 'windows', ramMb: 6144, perfil: qwen3b)!;
      final q8 = contextoQueCabe(
          plataforma: 'windows',
          ramMb: 6144,
          perfil: qwen3b,
          tipoK: TipoKv.q8_0,
          tipoV: TipoKv.q8_0)!;
      expect(q8, greaterThan(f16 * 1.8));
    });
  });

  test('prompt: con contexto automático no pasa de 4096', () {
    expect(contextoParaPrompt(8192, elegidoPorUsuario: false), 4096);
    expect(contextoParaPrompt(2048, elegidoPorUsuario: false), 2048);
    expect(contextoParaPrompt(8192, elegidoPorUsuario: true), 8192);
  });

  group('ajustes', () {
    test('vacíos = automáticos, y su muestreo es el del motor', () {
      expect(AjustesInferencia.automaticos.esAutomatico, isTrue);
      expect(AjustesInferencia.automaticos.muestreo.esDelMotor, isTrue);
    });

    test('el perfil del modelo manda sobre el general', () {
      const general = AjustesInferencia(temperatura: 0.5, contexto: 4096);
      const modelo = AjustesInferencia(temperatura: 0.9, tipoK: TipoKv.q8_0);
      final e = modelo.sobre(general);
      expect(e.temperatura, 0.9);
      expect(e.contexto, 4096);
      expect(e.tipoK, TipoKv.q8_0);
      expect(e.muestreo.temperatura, 0.9);
    });

    test('JSON de ida y vuelta, tolerante a valores raros', () {
      const a = AjustesInferencia(
          contexto: 8192,
          tipoK: TipoKv.q8_0,
          tipoV: TipoKv.q4_0,
          flashAttn: true,
          capasGpu: -1,
          dispositivoGpu: 1,
          temperatura: 0.7,
          semilla: 42);
      expect(AjustesInferencia.fromJson(a.toJson()), a);
      final raro = AjustesInferencia.fromJson(
          {'contexto': 'mucho', 'tipoK': 'q2', 'temperatura': 1});
      expect(raro.contexto, isNull);
      expect(raro.tipoK, isNull);
      expect(raro.temperatura, 1.0);
    });

    test('solo los ajustes de carga obligan a recargar', () {
      const a = AjustesInferencia(temperatura: 0.2);
      expect(a.cambiaCarga(const AjustesInferencia(temperatura: 0.9)), isFalse);
      expect(a.cambiaCarga(const AjustesInferencia(contexto: 8192)), isTrue);
    });
  });
}
