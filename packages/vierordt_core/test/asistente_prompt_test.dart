// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// packages/vierordt_core/test/asistente_prompt_test.dart
//
// El núcleo reproduce BYTE A BYTE el prompt que producía la app antes de B0
// (`test/fixtures/prompts_b0.json`, congelado desde `LLMEngine`). Si este test
// falla, el modelo respondería distinto y se perdería la reutilización de la
// caché KV del prefijo.
//
// Si el cambio del prompt es INTENCIONADO, regenera y revisa el diff:
//   VIERORDT_GOLDEN_UPDATE=1 dart test test/asistente_prompt_test.dart

import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:vierordt_core/vierordt_core.dart';

import 'motor_falso.dart';

void main() {
  final casos =
      (jsonDecode(File('test/fixtures/prompts_b0.json').readAsStringSync())
              as List)
          .cast<Map<String, dynamic>>();

  test('hay casos congelados', () => expect(casos, hasLength(15)));

  final actualizar = Platform.environment['VIERORDT_GOLDEN_UPDATE'] == '1';
  final nuevos = <Map<String, dynamic>>[];
  if (actualizar) {
    tearDownAll(() => File('test/fixtures/prompts_b0.json').writeAsStringSync(
        '${const JsonEncoder.withIndent('  ').convert(nuevos)}\n'));
  }

  for (final c in casos) {
    test('prompt idéntico: ${c['nombre']}', () {
      final asistente = Asistente(
        motor: MotorFalso(),
        config: ConfigAsistente(
          instrucciones: c['instrucciones'] as String,
          mensajeSinModelo: (_) => '',
        ),
      );
      final prompt = asistente.construirPrompt(
        texto: c['pregunta'] as String,
        conversacion: [
          for (final m in (c['historial'] as List).cast<Map>())
            ChatTurn('${m['role']}', '${m['content']}'),
        ],
        fragmentos: [
          for (final f in (c['fragmentos'] as List).cast<Map>())
            Fragmento(
              id: '${f['id']}',
              documentoId: 'doc-${f['documento']}',
              documento: '${f['documento']}',
              texto: '${f['texto']}',
              metadata: (f['metadata'] as Map?)?.cast<String, dynamic>(),
            ),
        ],
        memoria: c['memoria'] as String,
        contexto: c['contexto'] as int,
        plantilla: ChatTemplate.values.byName(c['plantilla'] as String),
        ahora: DateTime.parse(c['ahora'] as String),
      );
      if (actualizar) nuevos.add({...c, 'prompt': prompt});
      expect(prompt, c['prompt']);
    });
  }
}
