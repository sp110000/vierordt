// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// test/prompt_golden_test.dart
//
// NO REGRESIÓN del prompt de la app (bloque B0). Las fixtures
// (`packages/vierordt_core/test/fixtures/prompts_b0.json`) se congelaron desde
// `LLMEngine` ANTES de extraer el núcleo. Aquí se comprueba, con la
// configuración REAL de la app (`configVierordt`), que el núcleo produce
// exactamente los mismos prompts: mismas instrucciones, mismo contexto y misma
// plantilla. Si cambia, el modelo responde distinto y se pierde la
// reutilización de la caché KV del prefijo (P1/P2 de docs/09).
//
// El test del núcleo (`asistente_prompt_test.dart`) cubre la lógica; este cubre
// que la app la configura igual que antes.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vierordt/services/core/nucleo_app.dart';
import 'package:vierordt_core/vierordt_core.dart';

const _fixture = 'packages/vierordt_core/test/fixtures/prompts_b0.json';

/// Motor que nunca se usa: solo se construye el prompt.
class _SinMotor implements MotorTexto {
  @override
  noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

void main() {
  final casos = (jsonDecode(File(_fixture).readAsStringSync()) as List)
      .cast<Map<String, dynamic>>();

  test('las instrucciones de la app son las congeladas', () {
    for (final c in casos) {
      expect(instruccionesVierordt, c['instrucciones']);
    }
  });

  test('la app produce los prompts congelados', () {
    final asistente = Asistente(motor: _SinMotor(), config: configVierordt);
    expect(casos, hasLength(15));
    for (final c in casos) {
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
      expect(prompt, c['prompt'], reason: 'caso ${c['nombre']}');
    }
  });

  test('mensaje sin modelo: igual que antes de B0', () {
    const f = Fragmento(id: 'a', documentoId: 'd', documento: 'x', texto: '');
    expect(
        mensajeSinModeloVierordt(const []),
        '**No hay ningún modelo cargado.**\n\n'
        'Arrastra un archivo `.gguf` sobre el chat o selecciónalo con el botón '
        'de carga para empezar a conversar. Todo se procesa en tu dispositivo: '
        'el modelo no se sube a ningún servidor.\n');
    expect(
        mensajeSinModeloVierordt(const [f]),
        endsWith('se encontraron 1 fragmento(s) relevantes para esta pregunta '
            'y se usarán como contexto en cuanto haya un modelo disponible.\n'));
  });
}
