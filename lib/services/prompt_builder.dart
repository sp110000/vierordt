// lib/services/prompt_builder.dart
//
// Construcción del prompt en formato ChatML a partir del prompt de sistema, el
// historial de la conversación y el mensaje actual. Lógica pura (sin Flutter ni
// motor), probada en `test/prompt_builder_test.dart`.

/// Un turno de la conversación ya formateable.
class ChatTurn {
  final String role; // 'user' | 'assistant'
  final String content;
  const ChatTurn(this.role, this.content);
}

/// Ensambla el prompt ChatML (`<|im_start|>rol … <|im_end|>`) con **memoria
/// conversacional** acotada.
///
/// El historial se recorta por presupuesto de caracteres empezando por los
/// turnos **más antiguos**, para que el prompt quepa en el contexto del modelo
/// (`nCtx`) sin disparar el tiempo de prefill en gama baja. Se descartan turnos
/// completos, nunca a medias, salvo que un único turno supere el presupuesto.
class PromptBuilder {
  /// Presupuesto por defecto del historial: ~2400 caracteres ≈ 700 tokens
  /// (estimación de `estimarTokens`, 3,5 chars/token). Con el prompt de sistema
  /// y el contexto RAG acotado a 2000 chars, el total queda dentro de
  /// `nCtx=2048` dejando margen para la respuesta.
  static const int defaultHistoryBudgetChars = 2400;

  final int historyBudgetChars;

  const PromptBuilder({this.historyBudgetChars = defaultHistoryBudgetChars});

  /// Selecciona los turnos de [history] que caben en el presupuesto.
  ///
  /// Si el último turno del historial es el mismo mensaje de usuario que
  /// [currentUserMessage] (la UI lo añade antes de generar), se excluye para
  /// no duplicarlo. También se descartan turnos vacíos.
  List<ChatTurn> selectHistory(
      List<ChatTurn> history, String currentUserMessage) {
    var turns = history.where((t) => t.content.trim().isNotEmpty).toList();
    if (turns.isNotEmpty &&
        turns.last.role == 'user' &&
        turns.last.content.trim() == currentUserMessage.trim()) {
      turns = turns.sublist(0, turns.length - 1);
    }

    final selected = <ChatTurn>[];
    var used = 0;
    for (final turn in turns.reversed) {
      final remaining = historyBudgetChars - used;
      if (remaining <= 0) break;
      if (turn.content.length <= remaining) {
        selected.add(turn);
        used += turn.content.length;
      } else {
        // Solo se trunca si ningún turno cabía todavía (el más reciente es
        // enorme): mejor conservar su final que perder todo el contexto.
        if (selected.isEmpty) {
          final c = turn.content;
          selected.add(
              ChatTurn(turn.role, '…${c.substring(c.length - remaining)}'));
        }
        break;
      }
    }
    return selected.reversed.toList();
  }

  /// Construye el prompt completo, dejando abierto el turno del asistente.
  String build({
    required String systemPrompt,
    required List<ChatTurn> history,
    required String userMessage,
    String? currentUserMessage,
  }) {
    final b = StringBuffer('<|im_start|>system\n$systemPrompt<|im_end|>\n');
    for (final t in selectHistory(history, currentUserMessage ?? userMessage)) {
      final role = t.role == 'assistant' ? 'assistant' : 'user';
      b.write('<|im_start|>$role\n${t.content}<|im_end|>\n');
    }
    b.write('<|im_start|>user\n$userMessage<|im_end|>\n');
    b.write('<|im_start|>assistant\n');
    return b.toString();
  }
}
