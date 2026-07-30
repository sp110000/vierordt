// lib/services/engine/web_llama_engine.dart
//
// Implementación de [InferenceEngine] para Flutter **WEB** con **wllama**
// (llama.cpp compilado a WebAssembly, que lee el MISMO fichero GGUF que el
// motor nativo). Es la contrapartida web de `FllamaEngine`: misma interfaz,
// implementación distinta. La selecciona `engine_factory_web.dart`.
//
// ⚠️ NO VERIFICADO en navegador (este código no se ha compilado ni ejecutado).
// La lógica específica de la versión de wllama vive en `web/wllama_glue.js`,
// que expone `globalThis.vierordtWllama`; aquí solo hay enlace `dart:js_interop`.
// Ver ese fichero y `docs/16-motor-web-wllama.md` para la preparación (vendorizar
// wllama, index.html, cabeceras COOP/COEP).
//
// Diferencias de contrato respecto al nativo (documentadas, no rupturas):
//   - `loadContext(path)`: en web, `path` es la **URL del GGUF** (no una ruta de
//     disco); wllama lo descarga y cachea. `ModelManager` obtiene ese `path` de
//     `ModelStore.locate`, así que para el flujo extremo a extremo `WebModelStore`
//     debe devolver la URL del modelo (hoy es un esqueleto; ver `web_model_store.dart`).
//   - wllama gestiona **un solo contexto** por instancia, así que `contextId` es
//     un valor sintético fijo.
//   - No hay `TokenBus` (el streaming llega por callback JS directo), de modo que
//     `tokenBusStats` devuelve contadores en cero.

import 'dart:js_interop';
import 'dart:typed_data';

import '../generation_coordinator.dart';
import '../token_bus.dart';

/// Enlace al puente `web/wllama_glue.js` (`globalThis.vierordtWllama`). Es `null`
/// si el script no se ha cargado en `index.html`.
@JS('vierordtWllama')
external _WllamaGlue? get _glue;

/// Superficie JS estable expuesta por `wllama_glue.js`.
extension type _WllamaGlue._(JSObject _) implements JSObject {
  /// Carga el GGUF desde [modelUrl]; resuelve a `true` si quedó cargado.
  external JSPromise<JSBoolean> load(String modelUrl, int nCtx, int nThreads);

  /// Carga el GGUF desde sus bytes (fichero elegido por el usuario).
  external JSPromise<JSBoolean> loadFromBytes(
      JSUint8Array bytes, int nCtx, int nThreads);

  /// Genera desde [prompt] invocando [onToken] por token; resuelve al texto final.
  external JSPromise<JSString> complete(String prompt, int nPredict,
      double temp, double penaltyRepeat, int penaltyLastN, JSFunction onToken);

  /// Solicita detener la generación en curso (best-effort).
  external JSPromise<JSAny?> stop();

  /// Descarga el modelo de memoria.
  external JSPromise<JSAny?> unload();
}

/// Motor de inferencia para el navegador (wllama / WASM).
class WebLlamaEngine implements InferenceEngine {
  /// Tope de tokens por respuesta (mismo criterio que el motor nativo).
  static const int _maxResponseTokens = 512;

  /// Temperatura baja: favorece respuestas factuales y reproducibles.
  static const double _temperature = 0.3;

  /// Penalización por repetición (evita bucles de degeneración).
  static const double _penaltyRepeat = 1.1;

  /// Ventana de la penalización por repetición.
  static const int _penaltyLastN = 256;

  /// wllama mantiene un único contexto por instancia: `contextId` sintético.
  static const double _webContextId = 1.0;

  bool _loaded = false;

  _WllamaGlue _requireGlue() {
    final glue = _glue;
    if (glue == null) {
      throw StateError(
          'wllama no está disponible: falta cargar web/wllama_glue.js en '
          'index.html (ver docs/16-motor-web-wllama.md).');
    }
    return glue;
  }

  @override
  Future<double?> loadContext(String path,
      {required int nCtx,
      required int nThreads,
      required bool useMlock}) async {
    // En web `path` es la URL del GGUF (no una ruta de disco). `useMlock` no
    // aplica en el navegador y se ignora.
    final ok = (await _requireGlue().load(path, nCtx, nThreads).toDart).toDart;
    _loaded = ok;
    return ok ? _webContextId : null;
  }

  @override
  Future<double?> loadContextFromBytes(Uint8List bytes,
      {required int nCtx, required int nThreads}) async {
    // El usuario eligió un .gguf local: se pasan sus bytes al glue, que los
    // envuelve en un Blob para wllama. `useMlock` no aplica en web.
    final ok =
        (await _requireGlue().loadFromBytes(bytes.toJS, nCtx, nThreads).toDart)
            .toDart;
    _loaded = ok;
    return ok ? _webContextId : null;
  }

  @override
  Future<String?> complete(double contextId, String prompt,
      {void Function(String token)? onToken}) async {
    if (!_loaded) {
      throw StateError('wllama: no hay modelo cargado.');
    }
    void handle(JSString token) {
      if (onToken != null) onToken(token.toDart);
    }

    final result = await _requireGlue()
        .complete(prompt, _maxResponseTokens, _temperature, _penaltyRepeat,
            _penaltyLastN, handle.toJS)
        .toDart;
    return result.toDart;
  }

  @override
  Future<void> stop(double contextId) async {
    final glue = _glue;
    if (glue != null) await glue.stop().toDart;
  }

  @override
  Future<void> releaseContext(double contextId) async {
    final glue = _glue;
    if (glue != null) await glue.unload().toDart;
    _loaded = false;
  }

  @override
  TokenBusStats get tokenBusStats => TokenBusStats();
}
