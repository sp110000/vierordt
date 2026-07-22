// Tests de IntentClassifier (Dart puro).
// Ejecutar con: dart test test/intent_classifier_test.dart

import 'package:test/test.dart';
import 'package:vierordt/services/intent_classifier.dart';

void main() {
  test('clasifica tratamiento por palabras clave', () {
    expect(IntentClassifier.classify('¿Dosis de amoxicilina en niños?'),
        IntentClassifier.tratamiento);
    expect(IntentClassifier.classify('tratamiento con cloroquina'),
        IntentClassifier.tratamiento);
  });

  test('clasifica protocolo', () {
    expect(IntentClassifier.classify('Protocolo de manejo de la sepsis'),
        IntentClassifier.protocolo);
    expect(IntentClassifier.classify('algoritmo ABCDE en trauma'),
        IntentClassifier.protocolo);
  });

  test('clasifica diagnostico', () {
    expect(IntentClassifier.classify('diagnóstico diferencial de fiebre'),
        IntentClassifier.diagnostico);
    expect(IntentClassifier.classify('criterios y signos de alarma'),
        IntentClassifier.diagnostico);
  });

  test('devuelve general cuando no hay coincidencias', () {
    expect(IntentClassifier.classify('hola, ¿cómo estás?'),
        IntentClassifier.general);
    expect(IntentClassifier.classify(''), IntentClassifier.general);
  });

  test('prioridad: tratamiento gana sobre las demás', () {
    // Contiene keywords de tratamiento ("dosis") y de protocolo ("manejo").
    expect(IntentClassifier.classify('manejo y dosis del paciente'),
        IntentClassifier.tratamiento);
  });

  test('es insensible a mayúsculas', () {
    expect(IntentClassifier.classify('PROTOCOLO'), IntentClassifier.protocolo);
  });
}
