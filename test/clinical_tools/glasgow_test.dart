import 'package:test/test.dart';
import 'package:vierordt/services/clinical_tools/glasgow.dart';

void main() {
  group('GlasgowScale', () {
    test('total = suma de componentes', () {
      final r = GlasgowScale.score(eye: 4, verbal: 5, motor: 6);
      expect(r.total, 15);
      expect(r.severity, GlasgowSeverity.leve);
    });

    test('bandas de gravedad y sus límites', () {
      // Leve: 13–15
      expect(GlasgowScale.score(eye: 4, verbal: 4, motor: 5).severity,
          GlasgowSeverity.leve); // 13
      // Moderado: 9–12
      expect(GlasgowScale.score(eye: 3, verbal: 3, motor: 6).severity,
          GlasgowSeverity.moderado); // 12
      expect(GlasgowScale.score(eye: 2, verbal: 3, motor: 4).severity,
          GlasgowSeverity.moderado); // 9
      // Grave: 3–8
      expect(GlasgowScale.score(eye: 2, verbal: 2, motor: 4).severity,
          GlasgowSeverity.grave); // 8
      expect(GlasgowScale.score(eye: 1, verbal: 1, motor: 1).severity,
          GlasgowSeverity.grave); // 3
    });

    test('componentes fuera de rango lanzan ArgumentError', () {
      expect(() => GlasgowScale.score(eye: 5, verbal: 5, motor: 6),
          throwsArgumentError);
      expect(() => GlasgowScale.score(eye: 4, verbal: 6, motor: 6),
          throwsArgumentError);
      expect(() => GlasgowScale.score(eye: 4, verbal: 5, motor: 7),
          throwsArgumentError);
      expect(() => GlasgowScale.score(eye: 0, verbal: 5, motor: 6),
          throwsArgumentError);
    });
  });
}
