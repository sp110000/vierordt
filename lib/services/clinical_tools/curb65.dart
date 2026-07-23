// lib/services/clinical_tools/curb65.dart
//
// Score CURB-65 para neumonía adquirida en comunidad. Definición estándar,
// 1 punto por criterio (0–5):
//   C  Confusión
//   U  Urea > 7 mmol/L  (equivale a BUN > 19 mg/dL)
//   R  Frecuencia respiratoria ≥ 30/min
//   B  Presión arterial: sistólica < 90  o  diastólica ≤ 60 mmHg
//   65 Edad ≥ 65 años
// Estratificación de riesgo estándar: 0–1 bajo · 2 intermedio · 3–5 alto.
// Lógica PURA (sin dependencias). La conducta clínica es del profesional.

enum Curb65Risk { bajo, intermedio, alto }

class Curb65Result {
  /// Puntos (0–5).
  final int points;
  final Curb65Risk risk;

  /// Criterios cumplidos (texto legible), en orden CURB-65.
  final List<String> metCriteria;

  const Curb65Result({
    required this.points,
    required this.risk,
    required this.metCriteria,
  });

  String get riskLabel => switch (risk) {
        Curb65Risk.bajo => 'Riesgo bajo',
        Curb65Risk.intermedio => 'Riesgo intermedio',
        Curb65Risk.alto => 'Riesgo alto',
      };
}

class Curb65 {
  /// Calcula el score a partir de los valores clínicos crudos.
  ///
  /// [respiratoryRate], [systolicBp], [diastolicBp] y [age] no pueden ser
  /// negativos. [confusion] y [ureaOver7mmolL] los evalúa el profesional
  /// (la urea se pide como booleano por la variabilidad de unidades).
  static Curb65Result score({
    required bool confusion,
    required bool ureaOver7mmolL,
    required int respiratoryRate,
    required int systolicBp,
    required int diastolicBp,
    required int age,
  }) {
    if (respiratoryRate < 0 ||
        systolicBp < 0 ||
        diastolicBp < 0 ||
        age < 0) {
      throw ArgumentError('Los valores clínicos no pueden ser negativos.');
    }

    final met = <String>[];
    if (confusion) met.add('Confusión');
    if (ureaOver7mmolL) met.add('Urea > 7 mmol/L');
    if (respiratoryRate >= 30) met.add('FR ≥ 30/min');
    if (systolicBp < 90 || diastolicBp <= 60) {
      met.add('PAS < 90 o PAD ≤ 60 mmHg');
    }
    if (age >= 65) met.add('Edad ≥ 65');

    final points = met.length;
    final risk = points <= 1
        ? Curb65Risk.bajo
        : points == 2
            ? Curb65Risk.intermedio
            : Curb65Risk.alto;

    return Curb65Result(points: points, risk: risk, metCriteria: met);
  }
}
