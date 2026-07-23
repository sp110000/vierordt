// lib/services/clinical_tools/dose_calculator.dart
//
// Calculadora de dosis por peso. Aritmética PURA y genérica: el profesional
// aporta la dosis por kg de su propio protocolo/guía; esta herramienta NO
// incrusta dosis de fármacos concretos (la responsabilidad clínica es del
// profesional).

/// Resultado del cálculo de dosis por peso.
class DoseResult {
  /// Dosis por toma (mg) = peso × mg/kg.
  final double dosePerAdministrationMg;

  /// Dosis diaria (mg) = dosis por toma × tomas/día.
  final double dailyDoseMg;

  /// Volumen por toma (mL) = dosis por toma ÷ concentración. `null` si no se
  /// proporcionó concentración.
  final double? volumePerAdministrationMl;

  /// Desglose legible del cálculo (para trazabilidad en la UI).
  final List<String> breakdown;

  const DoseResult({
    required this.dosePerAdministrationMg,
    required this.dailyDoseMg,
    required this.volumePerAdministrationMl,
    required this.breakdown,
  });
}

class DoseCalculator {
  /// Calcula la dosis por peso.
  ///
  /// - [weightKg] > 0 (peso del paciente).
  /// - [mgPerKg] > 0 (dosis por kg **según el protocolo del profesional**).
  /// - [timesPerDay] >= 1 (número de tomas al día).
  /// - [concentrationMgPerMl] opcional (> 0) para obtener el volumen por toma.
  ///
  /// Lanza [ArgumentError] ante entradas fuera de rango (la UI valida antes).
  static DoseResult calculate({
    required double weightKg,
    required double mgPerKg,
    required int timesPerDay,
    double? concentrationMgPerMl,
  }) {
    if (weightKg <= 0) throw ArgumentError('El peso debe ser mayor que 0.');
    if (mgPerKg <= 0) {
      throw ArgumentError('La dosis por kg debe ser mayor que 0.');
    }
    if (timesPerDay < 1) {
      throw ArgumentError('Las tomas por día deben ser al menos 1.');
    }

    final perDose = weightKg * mgPerKg;
    final daily = perDose * timesPerDay;

    double? volume;
    final breakdown = <String>[
      '$weightKg kg × $mgPerKg mg/kg = ${perDose.toStringAsFixed(1)} mg por toma',
      '${perDose.toStringAsFixed(1)} mg × $timesPerDay tomas/día = '
          '${daily.toStringAsFixed(1)} mg/día',
    ];

    if (concentrationMgPerMl != null) {
      if (concentrationMgPerMl <= 0) {
        throw ArgumentError('La concentración debe ser mayor que 0.');
      }
      volume = perDose / concentrationMgPerMl;
      breakdown.add(
        '${perDose.toStringAsFixed(1)} mg ÷ $concentrationMgPerMl mg/mL = '
        '${volume.toStringAsFixed(1)} mL por toma',
      );
    }

    return DoseResult(
      dosePerAdministrationMg: perDose,
      dailyDoseMg: daily,
      volumePerAdministrationMl: volume,
      breakdown: breakdown,
    );
  }
}
