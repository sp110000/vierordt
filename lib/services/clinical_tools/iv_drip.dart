// lib/services/clinical_tools/iv_drip.dart
//
// Cálculo de goteo IV. Aritmética PURA estándar:
//   gotas/min = (volumen_mL × factor_goteo) / tiempo_min
//   mL/h      = volumen_mL × 60 / tiempo_min
// El factor de goteo (gotas/mL) depende del equipo:
//   macrogotero 10 / 15 / 20 · microgotero 60.

/// Resultado del cálculo de goteo IV.
class IvDripResult {
  /// Ritmo en gotas por minuto.
  final double dropsPerMinute;

  /// Ritmo equivalente en mL por hora.
  final double mlPerHour;

  /// Desglose legible del cálculo (para trazabilidad en la UI).
  final List<String> breakdown;

  const IvDripResult({
    required this.dropsPerMinute,
    required this.mlPerHour,
    required this.breakdown,
  });
}

class IvDripCalculator {
  /// Factores de goteo habituales (gotas/mL).
  static const List<int> commonDropFactors = [10, 15, 20, 60];

  /// Calcula el ritmo de goteo.
  ///
  /// - [volumeMl] > 0 (volumen a infundir).
  /// - [timeMinutes] > 0 (tiempo total de infusión, en minutos).
  /// - [dropFactor] > 0 (gotas/mL del equipo).
  ///
  /// Lanza [ArgumentError] ante entradas fuera de rango (la UI valida antes).
  static IvDripResult calculate({
    required double volumeMl,
    required double timeMinutes,
    required int dropFactor,
  }) {
    if (volumeMl <= 0) throw ArgumentError('El volumen debe ser mayor que 0.');
    if (timeMinutes <= 0) {
      throw ArgumentError('El tiempo debe ser mayor que 0.');
    }
    if (dropFactor <= 0) {
      throw ArgumentError('El factor de goteo debe ser mayor que 0.');
    }

    final drops = (volumeMl * dropFactor) / timeMinutes;
    final mlPerHour = volumeMl * 60 / timeMinutes;

    return IvDripResult(
      dropsPerMinute: drops,
      mlPerHour: mlPerHour,
      breakdown: [
        '($volumeMl mL × $dropFactor gotas/mL) ÷ $timeMinutes min = '
            '${drops.toStringAsFixed(0)} gotas/min',
        '$volumeMl mL × 60 ÷ $timeMinutes min = '
            '${mlPerHour.toStringAsFixed(1)} mL/h',
      ],
    );
  }
}
