// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// packages/vierordt_core/lib/src/presupuesto.dart
//
// Reparto del prompt según el CONTEXTO real del motor (B3, punto 13): cuántos
// fragmentos se recuperan, cuántos caracteres de documentos entran y cuánto
// historial cabe.
//
// Hasta 4096 tokens el reparto es EXACTAMENTE el anterior a B3 (los prompts
// congelados de `prompts_b0.json` no cambian). Por encima, documentos y
// fragmentos crecen con el contexto —un modelo con 8 k o 16 k puede leer más
// de tus documentos— y el historial se queda con el resto.

import 'dart:math' as math;

import 'prompt_builder.dart';

class PresupuestoPrompt {
  /// Fragmentos a recuperar.
  final int topK;

  /// Caracteres de documentos en el prompt.
  final int documentosChars;

  /// Caracteres de historial.
  final int historialChars;

  const PresupuestoPrompt({
    required this.topK,
    required this.documentosChars,
    required this.historialChars,
  });

  /// Contexto a partir del cual el reparto crece.
  static const int contextoBase = 4096;

  /// Reparto para [nCtx] tokens sobre la configuración base ([topKBase],
  /// [documentosBase]: los de `ConfigAsistente`).
  factory PresupuestoPrompt.para(int nCtx,
      {required int topKBase, required int documentosBase}) {
    final historialBase = PromptBuilder.budgetForContext(nCtx);
    if (nCtx <= contextoBase) {
      return PresupuestoPrompt(
          topK: topKBase,
          documentosChars: documentosBase,
          historialChars: historialBase);
    }
    final f = nCtx / contextoBase;
    // Documentos: proporcionales al contexto, como mucho ×4 (a 16 k).
    final documentos = (documentosBase * math.min(f, 4)).floor();
    final topK = topKBase + (f >= 2 ? 2 : 0) + (f >= 4 ? 3 : 0);
    // El historial cede a los documentos lo que estos crecen.
    final historial = math.max(PromptBuilder.defaultHistoryBudgetChars,
        historialBase - (documentos - documentosBase));
    return PresupuestoPrompt(
        topK: topK, documentosChars: documentos, historialChars: historial);
  }

  @override
  String toString() =>
      'PresupuestoPrompt(topK=$topK, docs=$documentosChars, hist=$historialChars)';
}
