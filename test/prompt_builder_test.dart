// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:test/test.dart';
import 'package:vierordt/services/prompt_builder.dart';

void main() {
  const builder = PromptBuilder(historyBudgetChars: 20);

  test('sin historial: sistema + usuario + asistente abierto', () {
    final p = const PromptBuilder()
        .build(systemPrompt: 'SYS', history: const [], userMessage: 'hola');
    expect(
        p,
        '<|im_start|>system\nSYS<|im_end|>\n'
        '<|im_start|>user\nhola<|im_end|>\n'
        '<|im_start|>assistant\n');
  });

  test('incluye los turnos previos en orden', () {
    final p = const PromptBuilder().build(
      systemPrompt: 'S',
      history: const [
        ChatTurn('user', 'me llamo Ana'),
        ChatTurn('assistant', 'hola Ana')
      ],
      userMessage: '¿cómo me llamo?',
    );
    expect(p.indexOf('me llamo Ana'), lessThan(p.indexOf('hola Ana')));
    expect(p.indexOf('hola Ana'), lessThan(p.indexOf('¿cómo me llamo?')));
    expect('<|im_start|>assistant\nhola Ana<|im_end|>'.allMatches(p).length, 1);
  });

  test('no duplica el mensaje actual si ya está al final del historial', () {
    final turns = builder.selectHistory(
        const [ChatTurn('assistant', 'a'), ChatTurn('user', 'pregunta')],
        'pregunta');
    expect(turns.map((t) => t.content), ['a']);
  });

  test('recorta por presupuesto descartando primero los más antiguos', () {
    final turns = builder.selectHistory(const [
      ChatTurn('user', 'aaaaaaaaaa'), // 10, el más antiguo
      ChatTurn('assistant', 'bbbbbbbbbb'), // 10
      ChatTurn('user', 'cccccccccc'), // 10
    ], 'nuevo');
    expect(turns.map((t) => t.content), ['bbbbbbbbbb', 'cccccccccc']);
  });

  test('un turno reciente enorme se trunca conservando su final', () {
    final turns = builder
        .selectHistory([ChatTurn('assistant', 'x' * 50 + 'FIN')], 'nuevo');
    expect(turns, hasLength(1));
    expect(turns.single.content, endsWith('FIN'));
    expect(turns.single.content.length, 21); // '…' + 20
  });

  test('descarta turnos vacíos', () {
    final turns = builder.selectHistory(
        const [ChatTurn('user', '  '), ChatTurn('assistant', 'ok')], 'n');
    expect(turns.map((t) => t.content), ['ok']);
  });
}
