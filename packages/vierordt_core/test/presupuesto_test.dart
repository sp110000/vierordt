// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:test/test.dart';
import 'package:vierordt_core/vierordt_core.dart';

void main() {
  PresupuestoPrompt p(int n) =>
      PresupuestoPrompt.para(n, topKBase: 3, documentosBase: 2000);

  test('hasta 4096: idéntico al reparto anterior a B3', () {
    for (final n in [1024, 2048, 3000, 4096]) {
      final r = p(n);
      expect(r.topK, 3);
      expect(r.documentosChars, 2000);
      expect(r.historialChars, PromptBuilder.budgetForContext(n));
    }
  });

  test('8192: el doble de documentos y 5 fragmentos', () {
    final r = p(8192);
    expect(r.topK, 5);
    expect(r.documentosChars, 4000);
    expect(r.historialChars, PromptBuilder.budgetForContext(8192) - 2000);
  });

  test('16 k y más: documentos ×4 como tope y 8 fragmentos', () {
    expect(p(16384).topK, 8);
    expect(p(16384).documentosChars, 8000);
    expect(p(65536).documentosChars, 8000);
    expect(p(65536).topK, 8);
  });

  test('el total cabe en el contexto (≈3,5 caracteres por token)', () {
    for (final n in [6144, 8192, 16384, 32768]) {
      final r = p(n);
      // instrucciones ~430 tok + respuesta ~512: el resto para docs e historial.
      final tokens = (r.documentosChars + r.historialChars) / 3.5;
      expect(tokens, lessThan(n - 900), reason: '$n');
    }
  });

  test('el historial nunca baja del mínimo', () {
    expect(p(4097).historialChars,
        greaterThanOrEqualTo(PromptBuilder.defaultHistoryBudgetChars));
  });
}
