// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// packages/vierordt_core/test/generador_test.dart

import 'package:test/test.dart';
import 'package:vierordt_core/vierordt_core.dart';

import 'motor_falso.dart';

void main() {
  const mensajes = [
    TemplateTurn('system', 'Sistema del cliente'),
    TemplateTurn('user', 'Hola'),
  ];

  test('formatea con la plantilla del modelo y genera, sin añadir nada',
      () async {
    final motor = MotorFalso(plantilla: ChatTemplate.phi3);
    final s = await Generador(motor).generar(mensajes);
    expect(await s!.join(), 'Hola mundo');
    expect(motor.prompts.single, formatChat(ChatTemplate.phi3, mensajes));
    // Ni instrucciones de Vierordt ni documentos ni memoria.
    expect(motor.prompts.single, isNot(contains('Vierordt')));
  });

  test('sin modelo devuelve null', () async {
    final s = await Generador(MotorFalso(hayModelo: false)).generar(mensajes);
    expect(s, isNull);
  });

  test('un fallo al cargar el modelo se propaga', () async {
    final motor = MotorFalso(errorAlPreparar: StateError('x'));
    expect(Generador(motor).generar(mensajes), throwsA(isA<StateError>()));
  });

  test('pasa el muestreo pedido al motor', () async {
    final motor = MotorFalso();
    await (await Generador(motor)
            .generar(mensajes, muestreo: const Muestreo(maxTokens: 64)))!
        .drain<void>();
    expect(motor.muestreos.single.maxTokens, 64);
  });
}
