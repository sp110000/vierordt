import 'package:test/test.dart';
import 'package:dropgguf/services/clinical_tools/dose_calculator.dart';

void main() {
  group('DoseCalculator', () {
    test('dosis por toma y diaria', () {
      final r = DoseCalculator.calculate(
          weightKg: 10, mgPerKg: 15, timesPerDay: 3);
      expect(r.dosePerAdministrationMg, 150);
      expect(r.dailyDoseMg, 450);
      expect(r.volumePerAdministrationMl, isNull);
    });

    test('volumen cuando se da concentración', () {
      final r = DoseCalculator.calculate(
        weightKg: 20,
        mgPerKg: 10,
        timesPerDay: 2,
        concentrationMgPerMl: 50,
      );
      expect(r.dosePerAdministrationMg, 200);
      expect(r.volumePerAdministrationMl, 4); // 200 / 50
    });

    test('desglose no vacío', () {
      final r = DoseCalculator.calculate(
          weightKg: 10, mgPerKg: 15, timesPerDay: 3);
      expect(r.breakdown, isNotEmpty);
    });

    test('entradas inválidas lanzan ArgumentError', () {
      expect(
          () => DoseCalculator.calculate(
              weightKg: 0, mgPerKg: 15, timesPerDay: 3),
          throwsArgumentError);
      expect(
          () => DoseCalculator.calculate(
              weightKg: 10, mgPerKg: 0, timesPerDay: 3),
          throwsArgumentError);
      expect(
          () => DoseCalculator.calculate(
              weightKg: 10, mgPerKg: 15, timesPerDay: 0),
          throwsArgumentError);
      expect(
          () => DoseCalculator.calculate(
              weightKg: 10,
              mgPerKg: 15,
              timesPerDay: 3,
              concentrationMgPerMl: 0),
          throwsArgumentError);
    });
  });
}
