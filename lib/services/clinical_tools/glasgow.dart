// lib/services/clinical_tools/glasgow.dart
//
// Escala de Coma de Glasgow (GCS). Definición estándar y universal:
//   Apertura ocular (1–4) + Respuesta verbal (1–5) + Respuesta motora (1–6)
//   = total 3–15.
// Clasificación de gravedad del TCE (estándar):
//   13–15 leve · 9–12 moderado · 3–8 grave.
// Lógica PURA (sin dependencias).

enum GlasgowSeverity { leve, moderado, grave }

class GlasgowResult {
  final int eye;
  final int verbal;
  final int motor;

  /// Total (3–15).
  final int total;
  final GlasgowSeverity severity;

  const GlasgowResult({
    required this.eye,
    required this.verbal,
    required this.motor,
    required this.total,
    required this.severity,
  });

  String get severityLabel => switch (severity) {
        GlasgowSeverity.leve => 'Leve',
        GlasgowSeverity.moderado => 'Moderado',
        GlasgowSeverity.grave => 'Grave',
      };
}

class GlasgowScale {
  /// Rango válido de cada componente (mín, máx).
  static const (int, int) eyeRange = (1, 4);
  static const (int, int) verbalRange = (1, 5);
  static const (int, int) motorRange = (1, 6);

  /// Calcula el total y la gravedad. Lanza [ArgumentError] si algún componente
  /// está fuera de rango (la UI ofrece solo valores válidos).
  static GlasgowResult score({
    required int eye,
    required int verbal,
    required int motor,
  }) {
    _check('ocular', eye, eyeRange);
    _check('verbal', verbal, verbalRange);
    _check('motora', motor, motorRange);

    final total = eye + verbal + motor;
    final severity = total >= 13
        ? GlasgowSeverity.leve
        : total >= 9
            ? GlasgowSeverity.moderado
            : GlasgowSeverity.grave;

    return GlasgowResult(
      eye: eye,
      verbal: verbal,
      motor: motor,
      total: total,
      severity: severity,
    );
  }

  static void _check(String name, int value, (int, int) range) {
    if (value < range.$1 || value > range.$2) {
      throw ArgumentError(
          'La respuesta $name debe estar entre ${range.$1} y ${range.$2}.');
    }
  }
}
