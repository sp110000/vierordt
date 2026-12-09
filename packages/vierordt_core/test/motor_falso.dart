// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// packages/vierordt_core/test/motor_falso.dart
//
// Dobles de prueba del núcleo: motor, conocimiento y memoria en memoria.

import 'dart:async';

import 'package:vierordt_core/vierordt_core.dart';

class MotorFalso implements MotorTexto {
  MotorFalso({
    this.hayModelo = true,
    this.errorAlPreparar,
    this.tokens = const ['Hola', ' mundo'],
    this.plantilla = ChatTemplate.chatml,
    this.contexto = 2048,
    this.modeloId = 'sha-modelo',
  });

  bool hayModelo;
  Object? errorAlPreparar;
  List<String> tokens;

  /// Si no es null, `preparar` espera a que se complete (simula una carga).
  Completer<void>? carga;

  /// Si es true, `generar` emite los tokens y NO cierra (generación larga).
  bool sinFin = false;

  @override
  ChatTemplate plantilla;
  @override
  int contexto;
  @override
  String? modeloId;

  final prompts = <String>[];
  final muestreos = <Muestreo>[];
  int preparaciones = 0;
  int cancelaciones = 0;

  @override
  Future<bool> preparar({GenerationTrace? traza}) async {
    preparaciones++;
    if (carga != null) await carga!.future;
    if (errorAlPreparar != null) throw errorAlPreparar!;
    return hayModelo;
  }

  @override
  Stream<String> generar(String prompt,
      {Muestreo muestreo = Muestreo.delMotor, GenerationTrace? traza}) {
    prompts.add(prompt);
    muestreos.add(muestreo);
    late final StreamController<String> c;
    c = StreamController<String>(
      onListen: () {
        for (final t in tokens) {
          c.add(t);
        }
        if (!sinFin) c.close();
      },
      onCancel: () => cancelaciones++,
    );
    return c.stream;
  }
}

class ConocimientoFalso implements FuenteConocimiento {
  ConocimientoFalso(this.fragmentos);
  final List<Fragmento> fragmentos;
  final consultas = <String>[];
  int? ultimoTopK;

  @override
  Future<List<Fragmento>> recuperar(String consulta,
      {required int topK, GenerationTrace? traza}) async {
    consultas.add(consulta);
    ultimoTopK = topK;
    return fragmentos.take(topK).toList();
  }
}

class MemoriaFalsa implements FuenteMemoria {
  final recuerdos = <String>[];

  @override
  String bloque() =>
      recuerdos.isEmpty ? '' : '\n\nRecuerdos:\n${recuerdos.join('\n')}';

  @override
  Future<void> recordar(String texto) async => recuerdos.add(texto);
}
