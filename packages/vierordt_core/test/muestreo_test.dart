// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// Muestreo de B3: campos nuevos, combinación y su rastro en la huella.

import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:test/test.dart';
import 'package:vierordt_core/vierordt_core.dart';

import 'motor_falso.dart';

void main() {
  test('cualquier campo fijado deja de ser «del motor»', () {
    expect(Muestreo.delMotor.esDelMotor, isTrue);
    for (final m in const [
      Muestreo(topK: 20),
      Muestreo(minP: 0.1),
      Muestreo(repeticion: 1.2),
      Muestreo(presencia: 0.5),
      Muestreo(frecuencia: 0.5),
      Muestreo(semilla: 7),
      Muestreo(gramatica: 'root ::= "a"'),
    ]) {
      expect(m.esDelMotor, isFalse, reason: '${m.toJson()}');
    }
  });

  test('sobre: la petición manda y los huecos vienen del usuario', () {
    const usuario = Muestreo(temperatura: 0.7, topK: 30, maxTokens: 800);
    const peticion =
        Muestreo(temperatura: 0, gramatica: 'root ::= "sí" | "no"');
    final m = peticion.sobre(usuario);
    expect(m.temperatura, 0);
    expect(m.topK, 30);
    expect(m.maxTokens, 800);
    expect(m.gramatica, 'root ::= "sí" | "no"');
    expect(Muestreo.delMotor.sobre(Muestreo.delMotor).esDelMotor, isTrue);
  });

  test('la huella guarda el SHA-256 de la gramática, no el texto', () {
    const g = 'root ::= "sí" | "no"';
    final j = const Muestreo(gramatica: g, semilla: 1).toJson();
    expect(j['gramaticaSha256'], sha256.convert(utf8.encode(g)).toString());
    expect(j.containsKey('gramatica'), isFalse);
    expect(j['semilla'], 1);
  });

  test('una gramática generada desde un esquema llega intacta al motor',
      () async {
    final gramatica = buildGbnf(const JsonObjectSchema([
      SchemaField.string('capital'),
      SchemaField.enumeration('confianza', ['alta', 'baja']),
    ]));
    final motor = MotorFalso(tokens: const ['{"capital": "París"}']);
    final asistente = Asistente(
      motor: motor,
      config: ConfigAsistente(
          instrucciones: 'Sé breve.', mensajeSinModelo: (_) => ''),
    );
    final r = await asistente.responder(
        const Entrada('Capital de Francia'), const [],
        muestreo: Muestreo(gramatica: gramatica, temperatura: 0));
    await r.tokens.drain<void>();
    expect(motor.muestreos.single.gramatica, gramatica);
    expect((await r.huella)!.toJson()['muestreo'],
        containsPair('gramaticaSha256', isA<String>()));
  });
}
