// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// packages/vierordt_core/lib/src/generation_trace.dart
//
// Traza estructurada del pipeline de generación. Dart **puro** (`dart:async`
// para nada más que el reloj monótono), por lo que se puede probar con
// `dart test`.
//
// ─── Objetivo ──────────────────────────────────────────────────────────────
//
// Que una sola captura de `adb logcat` baste para localizar la **primera
// divergencia objetiva** cuando una generación falla: si el problema está en la
// carga del modelo, en el prefill, en el enrutado de tokens o en el ritmo de
// generación. Nada de logs decorativos: cada fase responde a una pregunta que
// hoy no se puede contestar sin ejecutar.
//
// Formato (una línea por fase, greppable y estable):
//
//   [GEN#7] first-token t=48231ms ctx=123456 promptChars=3820 estTokens=1091
//
// `t` es el tiempo desde el inicio de ESA generación, así que las fases se leen
// como una línea de tiempo sin restar marcas de reloj a mano.
//
// ⚠️ La traza se emite por un `Logger` con nombre propio (`GEN`) para que
// `main.dart` pueda mantenerla visible en **release** sin subir el nivel global
// de logs (hoy `Logger.root.level = Level.WARNING` en release descarta todos
// los `info`, es decir: toda la instrumentación existente es invisible
// justamente donde ocurre el fallo que se investiga).

/// Nombre del logger de la traza. `main.dart` lo usa para dejarlo visible en
/// release sin abrir el resto de los logs.
const String kGenerationTraceLoggerName = 'GEN';

/// Sumidero de las líneas de traza. Inyectable para poder capturarlas en tests
/// sin depender de `logging` ni de Flutter.
typedef TraceSink = void Function(String line);

/// Traza de **una** generación, con reloj monótono propio.
class GenerationTrace {
  GenerationTrace._(this.id, this._sink) : _sw = Stopwatch()..start();

  static int _seq = 0;

  /// Sumidero global; `ModelManager` lo conecta al `Logger('GEN')`.
  static TraceSink sink = (_) {};

  /// Abre una traza nueva con un id correlativo. Todas las líneas de una misma
  /// generación comparten `[GEN#id]`, así que se aíslan con un solo `grep`.
  factory GenerationTrace.start({TraceSink? sink}) {
    final trace = GenerationTrace._(++_seq, sink);
    trace.phase('start');
    return trace;
  }

  /// Traza inerte para caminos donde no interesa instrumentar (p. ej. tests de
  /// otras capas). No emite nada y no reserva id.
  factory GenerationTrace.disabled() => GenerationTrace._(0, (_) {});

  final int id;
  final TraceSink? _sink;
  final Stopwatch _sw;

  /// Milisegundos transcurridos desde el inicio de esta generación.
  int get elapsedMs => _sw.elapsedMilliseconds;

  /// Emite una fase con datos opcionales. Nunca lanza: una traza rota jamás
  /// puede tumbar una generación.
  void phase(String name, {Map<String, Object?> data = const {}}) {
    try {
      final buffer =
          StringBuffer('[GEN#$id] $name t=${_sw.elapsedMilliseconds}ms');
      for (final entry in data.entries) {
        if (entry.value == null) continue;
        buffer.write(' ${entry.key}=${entry.value}');
      }
      final line = buffer.toString();
      (_sink ?? sink)(line);
    } catch (_) {
      // La instrumentación nunca debe romper el pipeline que observa.
    }
  }

  /// Cierra la traza registrando el desenlace.
  void end(String outcome, {Map<String, Object?> data = const {}}) {
    phase(outcome, data: data);
    _sw.stop();
  }

  /// Reinicia el contador de ids. Solo para tests deterministas.
  static void resetIdsForTest() => _seq = 0;
}

/// Estimación **aproximada** del número de tokens de [texto] para un tokenizador
/// BPE tipo Qwen2.5 sobre texto en español (~3,5 caracteres por token).
///
/// Sirve para interpretar el tiempo de prefill en la traza, no para presupuestar
/// el contexto: para eso habría que tokenizar de verdad (`fllama.tokenize`, que
/// cuesta una llamada nativa por consulta). Se marca como estimación en el log
/// (`estTokens`) precisamente para que nadie la confunda con el valor real.
int estimarTokens(String texto) => (texto.length / 3.5).round();

/// Estadísticas de ritmo de una generación: tiempo hasta el primer token
/// (prefill) y velocidad de generación posterior.
///
/// Separar ambos números es lo que permite decidir si un fallo es "el modelo es
/// pesado para el dispositivo" (prefill lento) o "el modelo genera pero algo
/// corta el flujo" (prefill sano, tokens/s razonable, corte abrupto).
class GenerationRate {
  int tokens = 0;
  int? firstTokenMs;
  int? lastTokenMs;

  /// Registra un token recibido en el instante [elapsedMs] de la generación.
  void onToken(int elapsedMs) {
    tokens++;
    firstTokenMs ??= elapsedMs;
    lastTokenMs = elapsedMs;
  }

  /// Tokens por segundo **de generación pura**, excluyendo el prefill: se mide
  /// entre el primer y el último token. `null` si no hay suficientes datos.
  ///
  /// Incluir el prefill aquí es el error clásico que hace parecer lento a un
  /// modelo que genera bien: con un prompt RAG de ~1.1k tokens el prefill domina
  /// el total y enmascara la velocidad real.
  double? get tokensPerSecond {
    final first = firstTokenMs;
    final last = lastTokenMs;
    if (first == null || last == null || tokens < 2) return null;
    final spanMs = last - first;
    if (spanMs <= 0) return null;
    return (tokens - 1) * 1000 / spanMs;
  }

  /// Representación compacta para la línea de cierre de la traza.
  Map<String, Object?> toTraceData() => {
        'tokens': tokens,
        'prefillMs': firstTokenMs,
        'tokPerSec': tokensPerSecond?.toStringAsFixed(2),
      };
}
