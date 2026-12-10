// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/hardware/ajustes_inferencia.dart
//
// Ajustes de carga y de generación que el usuario puede fijar (B3, paridad con
// LM Studio): contexto, caché KV, flash attention, hilos, lotes, GPU, mlock y
// muestreo. Dart PURO (sin Flutter ni FFI) para que web lo compile y se pruebe
// con `dart test`.
//
// Todo campo `null` significa «automático / valor del motor»: un perfil vacío
// reproduce exactamente el comportamiento anterior a B3.

import 'package:vierordt_core/vierordt_core.dart' show Muestreo;

/// Tipo de la caché KV. Mismo orden que `VLLM_KV_*` y `KvCacheType`.
enum TipoKv {
  f16,
  q8_0,
  q4_0;

  /// Bytes por elemento (los cuantizados llevan una escala cada 32 valores).
  double get bytesPorElemento => switch (this) {
        TipoKv.f16 => 2.0,
        TipoKv.q8_0 => 34 / 32,
        TipoKv.q4_0 => 18 / 32,
      };

  static TipoKv? deNombre(String? n) {
    for (final t in TipoKv.values) {
      if (t.name == n) return t;
    }
    return null;
  }
}

class AjustesInferencia {
  // ── Carga (cambiarlos exige recargar el modelo) ──
  /// Tokens de contexto; `null` = automático (`contextoAuto`).
  final int? contexto;
  final TipoKv? tipoK;
  final TipoKv? tipoV;
  final bool? flashAttn;
  final int? hilos;
  final int? hilosPrefill;
  final int? lote;
  final int? loteFisico;

  /// Capas a GPU (-1 = todas). `null` = según el interruptor de GPU.
  final int? capasGpu;

  /// Índice de dispositivo (`llamaDevices`) para usar solo ese; `null` = todos.
  final int? dispositivoGpu;
  final bool? mlock;
  final bool? mmap;

  // ── Generación (se aplican en la siguiente respuesta) ──
  final double? temperatura;
  final int? maxTokens;
  final double? topP;
  final int? topK;
  final double? minP;
  final double? repeticion;
  final double? presencia;
  final double? frecuencia;
  final int? semilla;

  const AjustesInferencia({
    this.contexto,
    this.tipoK,
    this.tipoV,
    this.flashAttn,
    this.hilos,
    this.hilosPrefill,
    this.lote,
    this.loteFisico,
    this.capasGpu,
    this.dispositivoGpu,
    this.mlock,
    this.mmap,
    this.temperatura,
    this.maxTokens,
    this.topP,
    this.topK,
    this.minP,
    this.repeticion,
    this.presencia,
    this.frecuencia,
    this.semilla,
  });

  static const AjustesInferencia automaticos = AjustesInferencia();

  bool get esAutomatico => toJson().isEmpty;

  /// Muestreo del usuario para el núcleo (los `null` los pone el motor).
  Muestreo get muestreo => Muestreo(
        temperatura: temperatura,
        maxTokens: maxTokens,
        topP: topP,
        topK: topK,
        minP: minP,
        repeticion: repeticion,
        presencia: presencia,
        frecuencia: frecuencia,
        semilla: semilla,
      );

  /// Estos ajustes con los huecos rellenos con [base] (perfil del modelo
  /// sobre el perfil general).
  AjustesInferencia sobre(AjustesInferencia base) => AjustesInferencia(
        contexto: contexto ?? base.contexto,
        tipoK: tipoK ?? base.tipoK,
        tipoV: tipoV ?? base.tipoV,
        flashAttn: flashAttn ?? base.flashAttn,
        hilos: hilos ?? base.hilos,
        hilosPrefill: hilosPrefill ?? base.hilosPrefill,
        lote: lote ?? base.lote,
        loteFisico: loteFisico ?? base.loteFisico,
        capasGpu: capasGpu ?? base.capasGpu,
        dispositivoGpu: dispositivoGpu ?? base.dispositivoGpu,
        mlock: mlock ?? base.mlock,
        mmap: mmap ?? base.mmap,
        temperatura: temperatura ?? base.temperatura,
        maxTokens: maxTokens ?? base.maxTokens,
        topP: topP ?? base.topP,
        topK: topK ?? base.topK,
        minP: minP ?? base.minP,
        repeticion: repeticion ?? base.repeticion,
        presencia: presencia ?? base.presencia,
        frecuencia: frecuencia ?? base.frecuencia,
        semilla: semilla ?? base.semilla,
      );

  /// ¿Cambia algo que obliga a recargar el modelo?
  bool cambiaCarga(AjustesInferencia o) =>
      contexto != o.contexto ||
      tipoK != o.tipoK ||
      tipoV != o.tipoV ||
      flashAttn != o.flashAttn ||
      hilos != o.hilos ||
      hilosPrefill != o.hilosPrefill ||
      lote != o.lote ||
      loteFisico != o.loteFisico ||
      capasGpu != o.capasGpu ||
      dispositivoGpu != o.dispositivoGpu ||
      mlock != o.mlock ||
      mmap != o.mmap;

  Map<String, Object?> toJson() => {
        if (contexto != null) 'contexto': contexto,
        if (tipoK != null) 'tipoK': tipoK!.name,
        if (tipoV != null) 'tipoV': tipoV!.name,
        if (flashAttn != null) 'flashAttn': flashAttn,
        if (hilos != null) 'hilos': hilos,
        if (hilosPrefill != null) 'hilosPrefill': hilosPrefill,
        if (lote != null) 'lote': lote,
        if (loteFisico != null) 'loteFisico': loteFisico,
        if (capasGpu != null) 'capasGpu': capasGpu,
        if (dispositivoGpu != null) 'dispositivoGpu': dispositivoGpu,
        if (mlock != null) 'mlock': mlock,
        if (mmap != null) 'mmap': mmap,
        if (temperatura != null) 'temperatura': temperatura,
        if (maxTokens != null) 'maxTokens': maxTokens,
        if (topP != null) 'topP': topP,
        if (topK != null) 'topK': topK,
        if (minP != null) 'minP': minP,
        if (repeticion != null) 'repeticion': repeticion,
        if (presencia != null) 'presencia': presencia,
        if (frecuencia != null) 'frecuencia': frecuencia,
        if (semilla != null) 'semilla': semilla,
      };

  /// Tolerante: un valor de tipo inesperado se ignora (queda automático) en
  /// vez de invalidar el perfil entero.
  factory AjustesInferencia.fromJson(Map<String, dynamic> j) {
    int? i(String k) => j[k] is int ? j[k] as int : null;
    double? d(String k) => j[k] is num ? (j[k] as num).toDouble() : null;
    bool? b(String k) => j[k] is bool ? j[k] as bool : null;
    return AjustesInferencia(
      contexto: i('contexto'),
      tipoK: TipoKv.deNombre(j['tipoK'] as String?),
      tipoV: TipoKv.deNombre(j['tipoV'] as String?),
      flashAttn: b('flashAttn'),
      hilos: i('hilos'),
      hilosPrefill: i('hilosPrefill'),
      lote: i('lote'),
      loteFisico: i('loteFisico'),
      capasGpu: i('capasGpu'),
      dispositivoGpu: i('dispositivoGpu'),
      mlock: b('mlock'),
      mmap: b('mmap'),
      temperatura: d('temperatura'),
      maxTokens: i('maxTokens'),
      topP: d('topP'),
      topK: i('topK'),
      minP: d('minP'),
      repeticion: d('repeticion'),
      presencia: d('presencia'),
      frecuencia: d('frecuencia'),
      semilla: i('semilla'),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AjustesInferencia && _mapEq(toJson(), other.toJson());

  @override
  int get hashCode => Object.hashAll(toJson().entries.map((e) => e.key));

  static bool _mapEq(Map<String, Object?> a, Map<String, Object?> b) =>
      a.length == b.length && a.keys.every((k) => a[k] == b[k]);

  @override
  String toString() => toJson().toString();
}
