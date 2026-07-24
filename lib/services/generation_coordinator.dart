// lib/services/generation_coordinator.dart
//
// Coordinación de generaciones de inferencia **por contexto**. Desacoplada del
// binding nativo (fllama) mediante la interfaz [InferenceEngine], por lo que es
// Dart puro y testeable con un motor falso.
//
// Motivación: cada contexto de llama.cpp admite **una sola** `completion` a la
// vez (el binding lanza "context is busy" si ya está generando) y la generación
// nativa **no se cancela** al cerrar el stream Dart. Este coordinador garantiza
// una generación por contexto y una cancelación determinista vía `stop`.

import 'dart:async';

/// Motor de inferencia nativo abstracto. Una implementación por librería (hoy
/// fllama); mañana podrían coexistir varias bajo un mismo `ModelManager`.
abstract class InferenceEngine {
  /// Ejecuta una generación sobre [contextId] y devuelve el texto completo.
  ///
  /// Si el motor soporta streaming, invoca [onToken] con cada token incremental
  /// a medida que se genera. Puede lanzar si el contexto está ocupado (contrato
  /// de llama.cpp/fllama).
  Future<String?> complete(double contextId, String prompt,
      {void Function(String token)? onToken});

  /// Solicita **abortar** la generación en curso de [contextId] (libera el
  /// contexto de forma determinista).
  Future<void> stop(double contextId);
}

/// Serializa las generaciones **por `contextId`**: nunca lanza una nueva
/// `complete` sobre un contexto cuya generación anterior no haya terminado
/// (natural o abortada). Distintos contextos/modelos se coordinan de forma
/// independiente, por lo que escala a múltiples motores simultáneos.
class GenerationCoordinator {
  GenerationCoordinator(
    this._engine, {
    this.onStateChange,
    this.onStopError,
    Duration inactivityTimeout = const Duration(seconds: 120),
  }) : _inactivityTimeout = inactivityTimeout;

  final InferenceEngine _engine;

  /// Vigilancia de inactividad: si el motor no produce **ningún token** (ni
  /// termina) dentro de este intervalo, la generación se aborta y el stream
  /// emite un [TimeoutException] en lugar de colgar la UI indefinidamente.
  ///
  /// Motivación real: un modelo demasiado pesado para el dispositivo (p. ej.
  /// Phi-3 con paginación por memoria) puede dejar la `completion` nativa sin
  /// resolver nunca; sin este watchdog el botón de "enviar" queda cargando para
  /// siempre. El temporizador se **reinicia con cada token**, así que una
  /// generación sana (que emite tokens) nunca lo dispara.
  final Duration _inactivityTimeout;

  /// Notifica el cambio de estado `(contextId, generando)` para efectos externos
  /// (p. ej. el auto-unload por inactividad del `ModelManager`).
  final void Function(double contextId, bool generating)? onStateChange;

  /// Registro de errores no fatales (p. ej. fallo de `stop`). Inyectable para no
  /// acoplar el coordinador a un logger concreto.
  final void Function(Object error, StackTrace stack)? onStopError;

  final Map<double, _ActiveGeneration> _active = {};

  /// Inicia una generación sobre [contextId]. El stream emite el texto (o un
  /// error) y se cierra al terminar. Cancelar la suscripción **aborta** la
  /// generación nativa.
  Stream<String> generate(double contextId, String prompt) {
    final controller = StreamController<String>();

    controller.onListen = () async {
      // 1. Serialización: aborta y ESPERA cualquier generación previa en este
      //    contexto → el contexto nativo queda libre antes de arrancar.
      await _abort(contextId);
      if (controller.isClosed) return; // cancelado mientras esperábamos

      final gen = _ActiveGeneration();
      _active[contextId] = gen;
      onStateChange?.call(contextId, true);

      var emittedAny = false;
      var finalized = false;
      Timer? watchdog;

      // Cierre idempotente: libera el estado del contexto y cierra el stream.
      // Puede invocarlo tanto el `finally` (fin natural/abortado) como el
      // watchdog (la `completion` nativa nunca resolvió). Los guards evitan
      // dobles notificaciones si ambos lo llaman.
      void finalize() {
        if (finalized) return;
        finalized = true;
        watchdog?.cancel();
        onStateChange?.call(contextId, false);
        if (identical(_active[contextId], gen)) _active.remove(contextId);
        if (!gen.done.isCompleted) gen.done.complete();
        if (!controller.isClosed) controller.close();
      }

      // (Re)arma el watchdog de inactividad. Se llama al iniciar y con cada
      // token; si expira sin actividad, aborta y hace que la UI se recupere.
      void resetWatchdog() {
        watchdog?.cancel();
        watchdog = Timer(_inactivityTimeout, () {
          if (finalized || gen.cancelled) return;
          gen.cancelled = true;
          if (!controller.isClosed) {
            controller.addError(TimeoutException(
              'La generación superó el tiempo de espera sin producir tokens. '
              'El modelo puede ser demasiado pesado para este dispositivo.',
              _inactivityTimeout,
            ));
          }
          // Aborta el contexto en segundo plano: `stop`/stopCompletion puede
          // bloquear (task.join espera a la completion nativa colgada); NO lo
          // esperamos para no re-colgar la recuperación de la UI.
          unawaited(_safeStop(contextId));
          finalize();
        });
      }

      resetWatchdog();
      try {
        final text = await _engine.complete(
          contextId,
          prompt,
          onToken: (tok) {
            // Streaming token a token: emite cada token en cuanto llega.
            if (!controller.isClosed && !gen.cancelled && tok.isNotEmpty) {
              emittedAny = true;
              resetWatchdog(); // hay actividad → reinicia la cuenta atrás
              controller.add(tok);
            }
          },
        );
        // Fallback si el motor NO hizo streaming: emitir el texto completo.
        if (!emittedAny && !controller.isClosed && !gen.cancelled) {
          if (text != null && text.isNotEmpty) {
            controller.add(text);
          } else {
            controller
                .addError(Exception('Respuesta nula del motor de inferencia.'));
          }
        }
      } catch (e, st) {
        if (!controller.isClosed && !gen.cancelled) controller.addError(e, st);
      } finally {
        finalize();
      }
    };

    controller.onCancel = () async {
      final gen = _active[contextId];
      if (gen != null && !gen.cancelled) {
        gen.cancelled = true;
        await _safeStop(contextId);
      }
    };

    return controller.stream;
  }

  /// Aborta la generación activa de [contextId] (si la hay) y espera a que el
  /// contexto quede libre.
  Future<void> _abort(double contextId) async {
    final active = _active[contextId];
    if (active == null) return;
    if (!active.cancelled) {
      active.cancelled = true;
      await _safeStop(contextId);
    }
    try {
      await active.done.future;
    } catch (_) {/* la generación abortada ya quedó gestionada */}
  }

  Future<void> _safeStop(double contextId) async {
    try {
      await _engine.stop(contextId);
    } catch (e, st) {
      onStopError?.call(e, st); // best-effort: un fallo de stop no debe bloquear
    }
  }
}

/// Estado de una generación nativa en curso sobre un contexto concreto.
class _ActiveGeneration {
  final Completer<void> done = Completer<void>();
  bool cancelled = false;
}
