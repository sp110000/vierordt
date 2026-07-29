// web/wllama_glue.js
//
// Puente JS entre Vierordt (Flutter web) y **wllama** (llama.cpp compilado a
// WebAssembly, que lee el MISMO fichero GGUF). Expone una API mínima y estable
// en `globalThis.vierordtWllama` a la que se enlaza `web_llama_engine.dart` con
// `dart:js_interop`. Toda la parte específica de la versión de wllama vive AQUÍ,
// para que ajustarla no toque el código Dart.
//
// ⚠️ NO VERIFICADO en navegador. Supuestos a confirmar contra la versión de
// wllama instalada (ver README de https://github.com/ngxson/wllama):
//   - la ruta del import ESM y de los .wasm (abajo),
//   - la forma del objeto `sampling` de `createCompletion`,
//   - la firma de `onNewToken(token, piece, currentText, optionals)` y si
//     devolver `false` detiene la generación,
//   - el mecanismo de aborto (aquí se usa detección de secuencias de parada).
//
// PREPARACIÓN (con toolchain):
//   1. `flutter create --platforms=web .` para generar el runner web.
//   2. Vendorizar wllama en `web/wllama/` (los .wasm y el ESM) — offline por
//      diseño: no cargar desde CDN en producción.
//   3. En `web/index.html`, antes de `flutter_bootstrap.js`, añadir:
//        <script type="module" src="wllama_glue.js"></script>
//   4. Servir con cabeceras **COOP/COEP** (multi-hilo/SharedArrayBuffer):
//        Cross-Origin-Opener-Policy: same-origin
//        Cross-Origin-Embedder-Policy: require-corp

import { Wllama } from './wllama/esm/index.js';

// Rutas de los binarios WASM de wllama (vendorizados en web/wllama/).
const CONFIG_PATHS = {
  'single-thread/wllama.wasm': './wllama/esm/single-thread/wllama.wasm',
  'multi-thread/wllama.wasm': './wllama/esm/multi-thread/wllama.wasm',
};

// Secuencias de fin de turno de Qwen2.5 (ChatML), iguales que en el motor nativo.
const STOP_SEQUENCES = ['<|im_end|>', '<|endoftext|>', '<|im_start|>'];

let wllama = null;

/// Carga el modelo GGUF desde [modelUrl]. Devuelve true si quedó cargado.
async function load(modelUrl, nCtx, nThreads) {
  if (wllama) {
    try { await wllama.exit(); } catch (_) { /* ignorar */ }
    wllama = null;
  }
  wllama = new Wllama(CONFIG_PATHS);
  await wllama.loadModelFromUrl(modelUrl, {
    n_ctx: nCtx,
    // n_threads: 0 => que wllama decida (según núcleos disponibles).
    n_threads: nThreads > 0 ? nThreads : undefined,
  });
  return typeof wllama.isModelLoaded === 'function' ? wllama.isModelLoaded() : true;
}

/// Carga el modelo GGUF desde sus BYTES (p. ej. un fichero elegido por el
/// usuario). Se envuelve en un Blob y se pasa a wllama.loadModel([blob]).
async function loadFromBytes(bytes, nCtx, nThreads) {
  if (wllama) {
    try { await wllama.exit(); } catch (_) { /* ignorar */ }
    wllama = null;
  }
  wllama = new Wllama(CONFIG_PATHS);
  const blob = new Blob([bytes]);
  await wllama.loadModel([blob], {
    n_ctx: nCtx,
    n_threads: nThreads > 0 ? nThreads : undefined,
  });
  return typeof wllama.isModelLoaded === 'function' ? wllama.isModelLoaded() : true;
}

/// Genera a partir de [prompt], invocando onToken(piece) por cada token.
/// Devuelve el texto final (recortado en la primera secuencia de parada).
async function complete(prompt, nPredict, temp, penaltyRepeat, penaltyLastN, onToken) {
  if (!wllama) throw new Error('wllama: no hay modelo cargado');
  let full = '';
  let stopped = false;

  const result = await wllama.createCompletion(prompt, {
    nPredict: nPredict,
    sampling: {
      temp: temp,
      penalty_repeat: penaltyRepeat,
      penalty_last_n: penaltyLastN,
    },
    onNewToken: (token, piece, currentText, optionals) => {
      if (stopped) return;
      // `piece` puede ser string o Uint8Array según la versión.
      const text = typeof piece === 'string'
        ? piece
        : new TextDecoder().decode(piece);
      full += text;
      if (onToken) onToken(text);
      // Parada por secuencia ChatML: abortar en cuanto aparezca.
      if (STOP_SEQUENCES.some((s) => full.includes(s))) {
        stopped = true;
        if (optionals && typeof optionals.abortSignal === 'function') {
          optionals.abortSignal();
        }
        return false; // algunas versiones detienen al devolver false
      }
    },
  });

  // Texto final sin la cola a partir de la primera secuencia de parada.
  let out = typeof result === 'string' ? result : full;
  for (const s of STOP_SEQUENCES) {
    const i = out.indexOf(s);
    if (i >= 0) out = out.slice(0, i);
  }
  return out;
}

/// Solicita detener la generación en curso (best-effort).
async function stop() {
  // wllama no siempre expone un abort directo fuera de onNewToken; la parada
  // efectiva se hace por secuencia dentro de `complete`. `exit()` libera todo.
  // Se deja como no-op para no descargar el modelo en una simple cancelación.
}

/// Descarga el modelo de memoria.
async function unload() {
  if (wllama) {
    try { await wllama.exit(); } catch (_) { /* ignorar */ }
    wllama = null;
  }
}

globalThis.vierordtWllama = { load, loadFromBytes, complete, stop, unload };
