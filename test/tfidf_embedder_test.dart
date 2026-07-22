// Tests del embedder TF-IDF de respaldo y utilidades vectoriales (Dart puro).
// Ejecutar con: dart test test/tfidf_embedder_test.dart

import 'dart:math';

import 'package:test/test.dart';
import 'package:vierordt/services/tfidf_embedder.dart';

void main() {
  test('embed produce un vector normalizado L2 de la dimensión correcta', () {
    final v = TfidfEmbedder.embed('sepsis y shock con antibiótico');
    expect(v.length, TfidfEmbedder.dimensions);
    final norm = sqrt(v.fold<double>(0.0, (s, x) => s + x * x));
    expect(norm, closeTo(1.0, 1e-9));
  });

  test('embed de texto sin términos médicos es todo ceros', () {
    final v = TfidfEmbedder.embed('hola qué tal');
    expect(v.every((x) => x == 0.0), isTrue);
  });

  test('cosineSimilarity de un vector consigo mismo es 1', () {
    final v = TfidfEmbedder.embed('malaria dengue fiebre');
    expect(VectorMath.cosineSimilarity(v, v), closeTo(1.0, 1e-9));
  });

  test('cosineSimilarity retorna 0 si las longitudes difieren', () {
    expect(VectorMath.cosineSimilarity([1, 2, 3], [1, 2]), 0);
  });

  test('cosineSimilarity de vectores ortogonales es 0', () {
    expect(VectorMath.cosineSimilarity([1, 0], [0, 1]), 0);
  });
}
