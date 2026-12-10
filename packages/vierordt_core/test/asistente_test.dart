// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// packages/vierordt_core/test/asistente_test.dart

import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:test/test.dart';
import 'package:vierordt_core/vierordt_core.dart';

import 'motor_falso.dart';

const _frag = Fragmento(
  id: 'f1',
  documentoId: 'd1',
  documento: 'contrato.pdf',
  texto: 'La renovación es anual.',
  metadata: {'pagina': 4},
);

Asistente _asistente(MotorFalso motor,
        {List<Fragmento> fragmentos = const [], MemoriaFalsa? memoria}) =>
    Asistente(
      motor: motor,
      conocimiento: ConocimientoFalso(fragmentos),
      memoria: memoria,
      config: ConfigAsistente(
        instrucciones: 'Eres una prueba.',
        mensajeSinModelo: (f) => 'SIN MODELO (${f.length})',
      ),
      reloj: () => DateTime(2026, 12, 9, 10, 30),
    );

void main() {
  test('genera con fuentes, procedencia y tokens', () async {
    final motor = MotorFalso();
    final r = await _asistente(motor, fragmentos: [_frag])
        .responder(const Entrada('¿Se renueva?'), const []);
    expect(r.fuentes.single.procedencia.pagina, 4);
    expect(r.fuentes.single.ubicacion, 'pág. 4');
    // La carga y la generación esperan al oyente.
    expect(motor.preparaciones, 0);
    expect(await r.tokens.join(), 'Hola mundo');
    expect(
        motor.prompts.single, contains('Fragmento 1 (contrato.pdf, pág. 4)'));
  });

  test('topK de la configuración llega al conocimiento', () async {
    final conocimiento = ConocimientoFalso([_frag, _frag, _frag, _frag]);
    final a = Asistente(
      motor: MotorFalso(),
      conocimiento: conocimiento,
      config: ConfigAsistente(
          instrucciones: '', mensajeSinModelo: (_) => '', topK: 2),
    );
    final r = await a.responder(const Entrada('x'), const []);
    expect(conocimiento.ultimoTopK, 2);
    expect(r.fuentes, hasLength(2));
  });

  test('con más contexto se recuperan más fragmentos (B3)', () async {
    final conocimiento = ConocimientoFalso(List.filled(8, _frag));
    final a = Asistente(
      motor: MotorFalso(contexto: 8192),
      conocimiento: conocimiento,
      config: ConfigAsistente(instrucciones: '', mensajeSinModelo: (_) => ''),
    );
    await a.responder(const Entrada('x'), const []);
    expect(conocimiento.ultimoTopK, 5);
  });

  test('sin conocimiento ni memoria responde en modo conversacional', () async {
    final motor = MotorFalso();
    final a = Asistente(
      motor: motor,
      config: ConfigAsistente(instrucciones: 'S', mensajeSinModelo: (_) => ''),
    );
    final r = await a.responder(const Entrada('Hola'), const []);
    expect(r.fuentes, isEmpty);
    await r.tokens.drain<void>();
    expect(motor.prompts.single, isNot(contains('CONTEXTO')));
  });

  test('sin modelo devuelve el mensaje del producto y huella nula', () async {
    final motor = MotorFalso(hayModelo: false);
    final r = await _asistente(motor, fragmentos: [_frag])
        .responder(const Entrada('Hola'), const []);
    expect(await r.tokens.join(), 'SIN MODELO (1)');
    expect(await r.huella, isNull);
    expect(motor.prompts, isEmpty);
  });

  test('si la carga del modelo lanza, se trata como «sin modelo»', () async {
    final lineas = <String>[];
    final motor = MotorFalso(errorAlPreparar: StateError('no disponible'));
    final r = await _asistente(motor).responder(const Entrada('Hola'), const [],
        traza: GenerationTrace.start(sink: lineas.add));
    expect(await r.tokens.join(), 'SIN MODELO (0)');
    expect(lineas.any((l) => l.contains('motor.sin-modelo')), isTrue);
  });

  test('«Recuerda que …» se guarda y entra en el mismo prompt', () async {
    final motor = MotorFalso();
    final memoria = MemoriaFalsa();
    final r = await _asistente(motor, memoria: memoria)
        .responder(const Entrada('Recuerda que uso Flutter.'), const []);
    await r.tokens.drain<void>();
    expect(memoria.recuerdos, ['Uso Flutter']);
    expect(motor.prompts.single, contains('Recuerdos:\nUso Flutter'));
  });

  test('la huella describe exactamente la generación', () async {
    final lineas = <String>[];
    final motor = MotorFalso(plantilla: ChatTemplate.llama3, contexto: 4096);
    final r = await _asistente(motor, fragmentos: [_frag]).responder(
        const Entrada('¿Se renueva?', origen: OrigenEntrada.dictado), const [],
        traza: GenerationTrace.start(sink: lineas.add),
        muestreo: const Muestreo(temperatura: 0.1));
    await r.tokens.drain<void>();
    final h = (await r.huella)!;
    expect(h.nucleo, versionNucleo);
    expect(h.modelo, 'sha-modelo');
    expect(h.plantilla, ChatTemplate.llama3);
    expect(h.contexto, 4096);
    expect(h.origen, OrigenEntrada.dictado);
    expect(h.fragmentos, ['f1']);
    expect(h.muestreo.temperatura, 0.1);
    expect(h.promptSha256,
        sha256.convert(utf8.encode(motor.prompts.single)).toString());
    expect(h.promptChars, motor.prompts.single.length);
    expect(motor.muestreos.single.temperatura, 0.1);
    expect(
        lineas
            .any((l) => l.contains(' huella ') && l.contains('origen=dictado')),
        isTrue);
    expect(h.toJson()['muestreo'], {'temperatura': 0.1});
  });

  test('parar durante la carga del modelo: no se llega a generar', () async {
    final motor = MotorFalso()..carga = Completer<void>();
    final r =
        await _asistente(motor).responder(const Entrada('Hola'), const []);
    final sub = r.tokens.listen((_) {});
    await Future<void>.delayed(Duration.zero);
    // La cancelación no espera a que termine la carga.
    await sub.cancel().timeout(const Duration(seconds: 1));
    motor.carga!.complete();
    await Future<void>.delayed(Duration.zero);
    expect(motor.prompts, isEmpty);
    expect(await r.huella, isNull);
  });

  test('parar durante la generación cancela el motor', () async {
    final motor = MotorFalso()..sinFin = true;
    final r =
        await _asistente(motor).responder(const Entrada('Hola'), const []);
    final recibidos = <String>[];
    final sub = r.tokens.listen(recibidos.add);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(recibidos, ['Hola', ' mundo']);
    await sub.cancel();
    expect(motor.cancelaciones, 1);
  });

  test('un error del motor llega al oyente', () async {
    final a = Asistente(
      motor: _MotorQueFalla(),
      config: ConfigAsistente(instrucciones: '', mensajeSinModelo: (_) => ''),
    );
    final r = await a.responder(const Entrada('Hola'), const []);
    expect(r.tokens.join(), throwsA(isA<StateError>()));
  });

  test('fuentesDe: documentos distintos en orden', () {
    const otro = Fragmento(
        id: 'f2', documentoId: 'd2', documento: 'otro.pdf', texto: '');
    expect(Asistente.fuentesDe([_frag, otro, _frag]),
        ['contrato.pdf', 'otro.pdf']);
  });
}

class _MotorQueFalla extends MotorFalso {
  @override
  Stream<String> generar(String prompt,
          {Muestreo muestreo = Muestreo.delMotor, GenerationTrace? traza}) =>
      Stream.error(StateError('motor roto'));
}
