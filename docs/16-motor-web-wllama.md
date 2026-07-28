# 16 · Motor web (wllama / WebAssembly)

> **Estado: NO VERIFICADO.** El código de esta pieza (`web_llama_engine.dart` +
> `web/wllama_glue.js`) **no se ha compilado ni ejecutado** en un navegador. Se
> escribió sin toolchain de Flutter disponible; la API de wllama es específica de
> versión. Trátalo como un **borrador funcional que requiere depuración** en un
> entorno con Flutter web, no como algo confirmado (criterio de `docs/09`:
> "hipótesis / requiere ejecución").

## Qué es

Contrapartida **web** de `FllamaEngine`: implementa la misma interfaz
`InferenceEngine` usando **wllama** (llama.cpp compilado a WebAssembly, que lee
**el mismo GGUF**). La selecciona `engine/engine_factory.dart` cuando
`dart:js_interop` está disponible (Flutter web).

```
Flutter Web
   ↓  createInferenceEngine()  → WebLlamaEngine   (lib/services/engine/web_llama_engine.dart)
   ↓  dart:js_interop
globalThis.vierordtWllama      (web/wllama_glue.js)   ← aísla la API de wllama
   ↓
wllama (WASM)  →  modelo.gguf
```

- **`web_llama_engine.dart`**: enlace `dart:js_interop` estable. Sin lógica de
  wllama.
- **`web/wllama_glue.js`**: todo lo específico de wllama (rutas WASM, forma de
  `sampling`, `onNewToken`, aborto por secuencia de parada). Ajustar aquí sin
  tocar Dart.

## Preparación (con toolchain)

1. **Generar el runner web** (la carpeta `web/` se retiró; ver `docs/10`):
   ```bash
   flutter create --platforms=web .
   ```
2. **Vendorizar wllama** en `web/wllama/` (offline por diseño; no CDN en
   producción): el ESM (`esm/index.js`) y los `.wasm`
   (`esm/single-thread/`, `esm/multi-thread/`). Ajustar `CONFIG_PATHS` en
   `wllama_glue.js` si la estructura difiere.
3. **Cargar el glue** en `web/index.html`, antes de `flutter_bootstrap.js`:
   ```html
   <script type="module" src="wllama_glue.js"></script>
   ```
4. **Servir con cabeceras COOP/COEP** (necesarias para SharedArrayBuffer /
   multi-hilo de wllama):
   ```
   Cross-Origin-Opener-Policy: same-origin
   Cross-Origin-Embedder-Policy: require-corp
   ```
5. `flutter run -d chrome` / `flutter build web`.

## Supuestos a verificar (probables puntos de fallo)

Ordenados por riesgo; todos en `web/wllama_glue.js` salvo indicación:

1. **Ruta del import ESM y de los `.wasm`** (`CONFIG_PATHS`): dependen de cómo se
   vendorice wllama.
2. **Forma de `createCompletion`**: el objeto `sampling` (`temp`,
   `penalty_repeat`, `penalty_last_n`) y la firma de
   `onNewToken(token, piece, currentText, optionals)`. Confirmar contra la
   versión instalada.
3. **Parada**: se aborta detectando las secuencias ChatML (`<|im_end|>`, …) en el
   texto acumulado y devolviendo `false` en `onNewToken`. Si esa versión no
   detiene con `false`, usar el `abortSignal` de wllama.
4. **`flutter analyze`** sobre `web_llama_engine.dart` (importa `dart:js_interop`):
   debería tolerarse porque el archivo solo se compila en web (imports
   condicionales del factory), pero **verificar**.

## Gaps conocidos para el flujo extremo a extremo

- **Fuente del modelo (URL).** En web, `loadContext(path)` interpreta `path` como
  la **URL del GGUF**. `ModelManager.loadModel` obtiene ese `path` de
  `ModelStore.locate(fileName)`, pero `WebModelStore.locate` es hoy un esqueleto
  que lanza `UnimplementedError`. Para que el motor reciba una URL real, falta que
  `WebModelStore` devuelva la URL del modelo (necesita acceso a `ModelConfig.url`;
  hoy `locate` solo recibe `fileName`). wllama ya descarga y cachea desde URL, así
  que el rol de "almacén" en web queda en buena parte subsumido por wllama.
- **Memoria.** Un GGUF de ~1 GB roza el techo de memoria de WASM y el límite de
  RAM de la pestaña; puede requerir un modelo más pequeño o cuantización mayor en
  web.
- **RAG y DB en web** siguen bloqueados (`onnxruntime` sin web, `drift`/WASM) —
  ver `docs/10`. Este motor **no** habilita la app en web por sí solo.

## Pruebas

- No hay test de VM para `WebLlamaEngine` (se retiró `test/web_llama_engine_test.dart`):
  el motor depende de `dart:js_interop` y del glue, así que solo es ejercitable en
  **navegador**. El contrato de `InferenceEngine` se sigue cubriendo en VM con los
  motores falsos de `test/generation_coordinator_test.dart`.
