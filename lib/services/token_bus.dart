// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/token_bus.dart
//
// Demultiplexor de los eventos de streaming del motor nativo. Dart **puro**
// (solo `dart:async`): la fuente de eventos se inyecta como un factory, así que
// se puede probar entero con `dart test` sin Flutter ni `fllama`.
//
// ─── Por qué existe (causa raíz de un fallo real) ───────────────────────────
//
// El binding de `fllama` publica los tokens por un **EventChannel** de Flutter
// (`fllama_event_channel`, `fllama_method_channel.dart:10`). En Flutter,
// `EventChannel.receiveBroadcastStream()` NO es un stream compartido: cada
// llamada construye un `StreamController` nuevo cuyo `onListen` instala el
// manejador **global del canal** (`binaryMessenger.setMessageHandler(name, …)`)
// y cuyo `onCancel` lo pone a `null` y envía `cancel` al lado nativo (que hace
// `eventSink = null`, `FllamaPlugin.kt:157-159`).
//
// Como el manejador está indexado por **nombre de canal**, dos suscripciones
// solapadas al mismo EventChannel se destruyen mutuamente: el `cancel` tardío
// de la generación N desmonta el manejador que acaba de instalar la generación
// N+1 y anula el `eventSink` nativo. Resultado: la generación N+1 **no recibe
// ni un token**, el watchdog salta a los 120 s con "La generación superó el
// tiempo de espera sin producir tokens" y, como cada intento fallido deja otra
// suscripción solapada, el fallo se vuelve **permanente hasta reiniciar la app**.
//
// El solape ocurre de forma natural: la `completion` nativa sigue viva después
// de que el watchdog cierre el stream de Dart (y después de una cancelación del
// usuario), así que su `sub.cancel()` llega tarde, ya iniciada la siguiente.
//
// ─── Diseño ────────────────────────────────────────────────────────────────
//
// Una **única** suscripción por proceso, creada de forma perezosa y **nunca
// cancelada** en operación normal. Los consumidores se registran/desregistran
// por `contextId`; eso es contabilidad en Dart y no toca el canal de plataforma,
// por lo que el solape deja de ser destructivo (y además desaparece la carrera
// entre el `listen` y el `completion` del arranque de cada generación).

import 'dart:async';

import 'stream_event_util.dart';

/// Consumidor de tokens de un contexto concreto.
typedef TokenSink = void Function(String token);

/// Contadores de diagnóstico del bus. Su valor probatorio: si
/// [eventsWithoutSink] crece mientras una generación agoniza, el motor nativo
/// **sí** está emitiendo y el problema está en el enrutado (no en el modelo).
class TokenBusStats {
  int events = 0;
  int tokensDelivered = 0;
  int eventsWithoutSink = 0;
  int eventsIgnoredByFunction = 0;
  int malformedEvents = 0;
  int sourceErrors = 0;

  @override
  String toString() => 'events=$events tokens=$tokensDelivered '
      'sinSink=$eventsWithoutSink otraFuncion=$eventsIgnoredByFunction '
      'malformados=$malformedEvents erroresFuente=$sourceErrors';
}

/// Bus de tokens: una sola suscripción a la fuente nativa, repartida por
/// `contextId` entre las generaciones activas.
class TokenBus {
  TokenBus({
    required Stream<Map<Object?, dynamic>>? Function() source,
    void Function(String message, [Object? error, StackTrace? stack])? onLog,
  })  : _source = source,
        _onLog = onLog;

  final Stream<Map<Object?, dynamic>>? Function() _source;
  final void Function(String message, [Object? error, StackTrace? stack])?
      _onLog;

  StreamSubscription<Map<Object?, dynamic>>? _subscription;
  final Map<double, TokenSink> _sinks = {};

  final TokenBusStats stats = TokenBusStats();

  /// ¿Hay una suscripción viva a la fuente nativa?
  bool get isAttached => _subscription != null;

  /// Número de generaciones registradas ahora mismo.
  int get sinkCount => _sinks.length;

  /// Registra [sink] para los tokens de [contextId] y garantiza que el bus está
  /// enganchado a la fuente. Si ya había un sink para ese contexto se sustituye
  /// (una generación por contexto: lo garantiza `GenerationCoordinator`).
  void register(double contextId, TokenSink sink) {
    _attach();
    _sinks[contextId] = sink;
  }

  /// Desregistra [sink] de [contextId]. Es **idempotente** y solo elimina el
  /// sink si sigue siendo el mismo objeto: así un `cancel` tardío de una
  /// generación anterior no puede desconectar a la generación en curso.
  ///
  /// No cancela la suscripción a la fuente: ese es justamente el punto.
  void unregister(double contextId, TokenSink sink) {
    if (identical(_sinks[contextId], sink)) _sinks.remove(contextId);
  }

  void _attach() {
    if (_subscription != null) return;
    final stream = _source();
    if (stream == null) {
      _onLog?.call('[BUS] La fuente de tokens no está disponible: el streaming '
          'quedará mudo y la respuesta llegará de una sola vez.');
      return;
    }
    _subscription = stream.listen(
      _onEvent,
      onError: (Object e, StackTrace st) {
        stats.sourceErrors++;
        _onLog?.call('[BUS] Error en la fuente de tokens', e, st);
      },
      // El EventChannel puede cerrarse (p. ej. al recrearse el engine). Se
      // suelta la suscripción para que el siguiente `register` reenganche.
      onDone: () {
        _onLog?.call('[BUS] La fuente de tokens se cerró; se reenganchará en '
            'la próxima generación.');
        _subscription = null;
      },
    );
  }

  void _onEvent(Map<Object?, dynamic> event) {
    // Un fallo aquí dejaría el streaming mudo sin ninguna pista: se contabiliza
    // y se registra en vez de propagarse en silencio.
    try {
      stats.events++;
      if (event['function'] != 'completion') {
        stats.eventsIgnoredByFunction++;
        return;
      }
      final result = event['result'];
      if (result is! Map) {
        stats.malformedEvents++;
        return;
      }
      final token = result['token'];
      if (token is! String || token.isEmpty) {
        stats.malformedEvents++;
        return;
      }
      final sink = _sinkFor(event['contextId']);
      if (sink == null) {
        stats.eventsWithoutSink++;
        return;
      }
      stats.tokensDelivered++;
      sink(token);
    } catch (e, st) {
      stats.malformedEvents++;
      _onLog?.call('[BUS] Error procesando un evento de token', e, st);
    }
  }

  TokenSink? _sinkFor(Object? rawContextId) {
    for (final entry in _sinks.entries) {
      if (eventMatchesContext(rawContextId, entry.key)) return entry.value;
    }
    return null;
  }

  /// Suelta la suscripción a la fuente. Solo para apagado/pruebas: en operación
  /// normal el bus vive todo el proceso.
  Future<void> dispose() async {
    _sinks.clear();
    final sub = _subscription;
    _subscription = null;
    await sub?.cancel();
  }
}
