// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// Búsqueda por significado activada por defecto: cuándo se descarga sola.

import 'package:test/test.dart';
import 'package:vierordt/services/embedding/embedding_model.dart';

void main() {
  test('por defecto (sin elección) se descarga sola con RAM suficiente', () {
    expect(
        EmbeddingModel.debeAutoInstalar(
            preferencia: null, instalado: false, ramMb: 8192),
        isTrue);
    expect(
        EmbeddingModel.debeAutoInstalar(
            preferencia: true, instalado: false, ramMb: 3072),
        isTrue);
  });

  test('si el usuario la desactivó, nunca se descarga sola', () {
    expect(
        EmbeddingModel.debeAutoInstalar(
            preferencia: false, instalado: false, ramMb: 16384),
        isFalse);
  });

  test('gama baja: no se impone, se ofrece', () {
    expect(
        EmbeddingModel.debeAutoInstalar(
            preferencia: null, instalado: false, ramMb: 2048),
        isFalse);
  });

  test('ya instalada: no se vuelve a descargar', () {
    expect(
        EmbeddingModel.debeAutoInstalar(
            preferencia: null, instalado: true, ramMb: 8192),
        isFalse);
  });
}
