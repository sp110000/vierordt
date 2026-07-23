import 'package:test/test.dart';
import 'package:vierordt/services/clinical_tools/curb65.dart';

void main() {
  group('Curb65', () {
    test('ningún criterio -> 0 puntos, riesgo bajo', () {
      final r = Curb65.score(
        confusion: false,
        ureaOver7mmolL: false,
        respiratoryRate: 18,
        systolicBp: 120,
        diastolicBp: 80,
        age: 40,
      );
      expect(r.points, 0);
      expect(r.risk, Curb65Risk.bajo);
      expect(r.metCriteria, isEmpty);
    });

    test('todos los criterios -> 5 puntos, riesgo alto', () {
      final r = Curb65.score(
        confusion: true,
        ureaOver7mmolL: true,
        respiratoryRate: 32,
        systolicBp: 85,
        diastolicBp: 55,
        age: 70,
      );
      expect(r.points, 5);
      expect(r.risk, Curb65Risk.alto);
    });

    test('límites de cada criterio', () {
      // Edad 65 cuenta; 64 no.
      expect(
          Curb65.score(
                  confusion: false,
                  ureaOver7mmolL: false,
                  respiratoryRate: 18,
                  systolicBp: 120,
                  diastolicBp: 80,
                  age: 65)
              .points,
          1);
      expect(
          Curb65.score(
                  confusion: false,
                  ureaOver7mmolL: false,
                  respiratoryRate: 18,
                  systolicBp: 120,
                  diastolicBp: 80,
                  age: 64)
              .points,
          0);
      // FR 30 cuenta; 29 no.
      expect(
          Curb65.score(
                  confusion: false,
                  ureaOver7mmolL: false,
                  respiratoryRate: 30,
                  systolicBp: 120,
                  diastolicBp: 80,
                  age: 40)
              .points,
          1);
      // PAD 60 cuenta (≤ 60); sistólica 90 no cuenta (< 90).
      expect(
          Curb65.score(
                  confusion: false,
                  ureaOver7mmolL: false,
                  respiratoryRate: 18,
                  systolicBp: 90,
                  diastolicBp: 60,
                  age: 40)
              .points,
          1);
    });

    test('2 puntos -> riesgo intermedio', () {
      final r = Curb65.score(
        confusion: true,
        ureaOver7mmolL: true,
        respiratoryRate: 18,
        systolicBp: 120,
        diastolicBp: 80,
        age: 40,
      );
      expect(r.points, 2);
      expect(r.risk, Curb65Risk.intermedio);
    });

    test('valores negativos lanzan ArgumentError', () {
      expect(
          () => Curb65.score(
              confusion: false,
              ureaOver7mmolL: false,
              respiratoryRate: -1,
              systolicBp: 120,
              diastolicBp: 80,
              age: 40),
          throwsArgumentError);
    });
  });
}
