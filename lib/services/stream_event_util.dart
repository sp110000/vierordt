// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// Utilidad pura (sin Flutter) para el filtrado de eventos de streaming de
// `fllama`. Aislada aquí para poder cubrirla con `dart test`.

/// ¿Pertenece un evento de `onTokenStream` al contexto [contextId]?
///
/// **Comparación en forma de texto, a propósito.** Verificado sobre el código de
/// `fllama` 0.0.1: el id del contexto es un entero (`LlamaContext.kt:9`,
/// `private val id: Int`) y el evento lo transporta como **String**
/// (`LlamaContext.kt:22`, `event["contextId"] = id.toString()`).
///
/// ⚠️ **No cambiar a comparación numérica.** Castear ese valor con `as num?`
/// lanza `TypeError` dentro del listener: no se emite ningún token y la
/// generación muere en el watchdog con "sin producir tokens" (hallazgo **F9**).
/// Cubierto por `test/stream_context_match_test.dart`.
bool eventMatchesContext(Object? eventContextId, double contextId) =>
    '$eventContextId' == contextId.toInt().toString();
