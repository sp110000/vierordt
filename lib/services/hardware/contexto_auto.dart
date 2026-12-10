// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/hardware/contexto_auto.dart
//
// Cálculo del CONTEXTO automático (punto 13 de B3) y de la memoria que ocupa la
// caché KV. Dart puro, probado con `dart test`.
//
// Criterio (decisión de ingeniería, B3): en móvil y web se mantiene la regla
// anterior (2048; 4096 con ≥ 7,5 GB) hasta medir en dispositivo, solo que
// ahora se BAJA si la caché no cabe. En escritorio se calcula lo que cabe en
// la memoria, entre 4096 y 8192: más contexto agranda el prompt (historial y
// documentos escalan con él) y el primer token en frío tarda más. Por encima
// de 8192 lo decide el usuario, con el aviso de memoria de la pantalla de
// ajustes.

import 'dart:math' as math;

import 'ajustes_inferencia.dart';

/// Lo que hace falta del modelo para calcular su caché KV (cabecera GGUF).
class PerfilKv {
  final int nLayer;
  final int nHeadKv;
  final int keyLength;
  final int valueLength;
  final int nCtxTrain;
  final int modeloBytes;

  const PerfilKv({
    required this.nLayer,
    required this.nHeadKv,
    required this.keyLength,
    required this.valueLength,
    required this.nCtxTrain,
    required this.modeloBytes,
  });

  bool get valido => nLayer > 0 && nHeadKv > 0 && keyLength > 0;
}

const int contextoMinimo = 2048;
const int contextoMaxAutoEscritorio = 8192;

/// Bytes de caché KV por token de contexto.
int bytesKvPorToken(PerfilKv p, TipoKv k, TipoKv v) => (p.nLayer *
        p.nHeadKv *
        (p.keyLength * k.bytesPorElemento + p.valueLength * v.bytesPorElemento))
    .ceil();

/// MB de caché KV para [contexto] tokens.
int memoriaKvMb(PerfilKv p, int contexto, TipoKv k, TipoKv v) =>
    (bytesKvPorToken(p, k, v) * contexto / (1024 * 1024)).ceil();

/// Regla anterior a B3 (`ModelManager.contextSize`).
int contextoLegado(int? ramMb) =>
    ramMb != null && ramMb >= 7500 ? 4096 : contextoMinimo;

bool esMovil(String plataforma) =>
    plataforma == 'android' || plataforma == 'ios';

/// Contexto (tokens) que cabe en la memoria disponible para la caché KV, o
/// `null` si no se conoce el modelo.
int? contextoQueCabe({
  required String plataforma,
  required int ramMb,
  required PerfilKv? perfil,
  TipoKv tipoK = TipoKv.f16,
  TipoKv tipoV = TipoKv.f16,
}) {
  if (perfil == null || !perfil.valido) return null;
  // Fracción de la RAM para modelo + caché y reserva para el sistema y la app.
  final movil = esMovil(plataforma);
  final fraccion = movil ? 0.45 : 0.6;
  final reservaMb = movil ? 600 : 1024;
  final libreMb =
      ramMb * fraccion - perfil.modeloBytes / (1024 * 1024) - reservaMb;
  if (libreMb <= 0) return 0;
  return (libreMb * 1024 * 1024 / bytesKvPorToken(perfil, tipoK, tipoV))
      .floor();
}

/// Contexto automático para cargar un modelo.
int contextoAuto({
  required String plataforma,
  required int? ramMb,
  PerfilKv? perfil,
  TipoKv tipoK = TipoKv.f16,
  TipoKv tipoV = TipoKv.f16,
}) {
  final legado = contextoLegado(ramMb);
  final entrenado =
      perfil != null && perfil.nCtxTrain > 0 ? perfil.nCtxTrain : 1 << 30;
  final cabe = ramMb == null
      ? null
      : contextoQueCabe(
          plataforma: plataforma,
          ramMb: ramMb,
          perfil: perfil,
          tipoK: tipoK,
          tipoV: tipoV);

  int ctx;
  if (plataforma == 'web' || esMovil(plataforma)) {
    ctx = legado;
    if (cabe != null) ctx = math.min(ctx, math.max(contextoMinimo, cabe));
  } else if (cabe == null) {
    ctx = legado * 2; // escritorio sin datos del modelo: lo de antes
  } else {
    ctx = (cabe ~/ 1024) * 1024;
    ctx = ctx.clamp(4096, contextoMaxAutoEscritorio);
  }
  return math.min(ctx, entrenado);
}

/// Tope del contexto con el que se reparte el prompt cuando el contexto es
/// automático (ver `ModelManager.contextoPrompt`).
const int contextoPromptAuto = 4096;

/// Contexto para repartir el prompt: el [real] si el usuario lo eligió; si
/// no, como mucho [contextoPromptAuto] (el prompt no crece solo).
int contextoParaPrompt(int real, {required bool elegidoPorUsuario}) =>
    elegidoPorUsuario ? real : math.min(real, contextoPromptAuto);
