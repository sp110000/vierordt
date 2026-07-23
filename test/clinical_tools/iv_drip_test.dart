import 'package:test/test.dart';
import 'package:vierordt/services/clinical_tools/iv_drip.dart';

void main() {
  group('IvDripCalculator', () {
    test('gotas/min y mL/h con macrogotero', () {
      // 1000 mL en 480 min (8 h), factor 20 gtt/mL.
      final r = IvDripCalculator.calculate(
          volumeMl: 1000, timeMinutes: 480, dropFactor: 20);
      expect(r.dropsPerMinute, closeTo(41.67, 0.01)); // 1000*20/480
      expect(r.mlPerHour, closeTo(125, 0.001)); // 1000*60/480
    });

    test('microgotero (60 gtt/mL): gotas/min == mL/h', () {
      final r = IvDripCalculator.calculate(
          volumeMl: 500, timeMinutes: 120, dropFactor: 60);
      expect(r.dropsPerMinute, closeTo(250, 0.001)); // 500*60/120
      expect(r.mlPerHour, closeTo(250, 0.001)); // 500*60/120
    });

    test('factores de goteo comunes disponibles', () {
      expect(IvDripCalculator.commonDropFactors, containsAll([10, 15, 20, 60]));
    });

    test('entradas inválidas lanzan ArgumentError', () {
      expect(
          () => IvDripCalculator.calculate(
              volumeMl: 0, timeMinutes: 480, dropFactor: 20),
          throwsArgumentError);
      expect(
          () => IvDripCalculator.calculate(
              volumeMl: 1000, timeMinutes: 0, dropFactor: 20),
          throwsArgumentError);
      expect(
          () => IvDripCalculator.calculate(
              volumeMl: 1000, timeMinutes: 480, dropFactor: 0),
          throwsArgumentError);
    });
  });
}
