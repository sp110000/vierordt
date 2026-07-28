// lib/services/engine/web_llama_engine.dart
//
// Implementación de [InferenceEngine] para Flutter **WEB**. ESQUELETO: hoy no
// ejecuta inferencia; existe para materializar la costura multiplataforma y
// demostrar que la interfaz es implementable **fuera de fllama** (que es un
// binding nativo y no compila en el navegador).
//
// ─── Cómo sería una implementación real ─────────────────────────────────────
//
// El navegador no puede cargar la librería nativa de llama.cpp. Necesita un
// motor compilado a **WebAssembly** (p. ej. `wllama`, que es el propio
// llama.cpp en WASM y lee **el mismo archivo GGUF**) o basado en **WebGPU**.
// Puntos a resolver cuando se aborde de verdad:
//   1. Carga del modelo: en web NO hay sistema de ficheros (`dart:io`). El GGUF
//      va a IndexedDB/OPFS o a memoria; `loadContext` recibiría una URL/handle,
//      no una ruta de disco. Un modelo de ~1 GB roza el techo de memoria de WASM
//      y el límite de RAM de la pestaña.
//   2. Interoperabilidad Dart↔JS (`dart:js_interop`/`package:web`) para invocar
//      el motor WASM y recibir los tokens (streaming) que aquí se reenviarían
//      por `onToken`, igual que hace el `TokenBus` en el lado nativo.
//   3. Aceleración por WebGPU si el navegador la soporta; si no, CPU (mucho más
//      lento que el nativo).
//
// Mientras tanto, los métodos que requieren un motor lanzan [UnimplementedError]
// con un mensaje claro (no un fallo silencioso), y los de limpieza son no-ops
// seguros para poder invocarlos sin condicionar por plataforma.

import '../generation_coordinator.dart';
import '../token_bus.dart';

/// Motor de inferencia para el navegador. **No funcional todavía** (ver cabecera).
class WebLlamaEngine implements InferenceEngine {
  static const String _noImplementado =
      'El motor de inferencia para web (GGUF en WebAssembly/WebGPU) todavía no '
      'está implementado. Ver lib/services/engine/web_llama_engine.dart.';

  @override
  TokenBusStats get tokenBusStats => TokenBusStats();

  @override
  Future<double?> loadContext(String path,
      {required int nCtx, required int nThreads, required bool useMlock}) async {
    throw UnimplementedError(_noImplementado);
  }

  @override
  Future<void> releaseContext(double contextId) async {
    // No-op: sin contexto cargado no hay nada que liberar.
  }

  @override
  Future<String?> complete(double contextId, String prompt,
      {void Function(String token)? onToken}) async {
    throw UnimplementedError(_noImplementado);
  }

  @override
  Future<void> stop(double contextId) async {
    // No-op: no hay generación nativa que abortar.
  }
}
