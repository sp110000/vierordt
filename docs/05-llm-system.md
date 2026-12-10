# 05 · Sistema LLM

> Fuente: `lib/services/model_manager.dart`, `packages/vierordt_core/`, `lib/services/core/`.

## Componentes

| Componente | Responsabilidad |
|-----------|-----------------|
| `ModelManager` | Ciclo de vida de modelos GGUF: descarga, carga en memoria, unload, auto-unload, generación (fllama) |
| `Asistente` / `Generador` (`packages/vierordt_core`) | Prompt (instrucciones + memoria + historial + herramientas + contexto), carga perezosa y generación a través de `MotorTexto`; huella de cada generación |
| `NucleoApp` (`lib/services/core/`) | Configuración de Vierordt (instrucciones, mensaje «sin modelo») y adaptadores |

## Modelos (GGUF vía `fllama`)

`ModelManager` define un registro de 4 modelos (`model_manager.dart:47-79`):

Cada modelo se describe con un `ModelConfig` que lleva su **`url`** y su
**`sha256`** (checksum opcional), además de `fileName`, `displayName`,
`estimatedSizeMb` e `isRequired` (`model_manager.dart`).

| `ModelId` | fileName | url | displayName | ~MB | isRequired |
|-----------|----------|-----|-------------|-----|-----------|
| `general` | general.gguf | Qwen2.5-1.5B-Instruct (GGUF, repo oficial de Qwen) | Motor General (Qwen2.5 1.5B) | 640¹ | ✅ |
| `diagnostico` | diagnostico.gguf | *(sin configurar)* | Motor de Diagnóstico | 640 | ❌ |
| `tratamiento` | tratamiento.gguf | *(sin configurar)* | Motor de Tratamiento | 800 | ❌ |
| `protocolo` | protocolo.gguf | *(sin configurar)* | Motor de Protocolos | 800 | ❌ |

> ¹ `estimatedSizeMb` se deja bajo a propósito: `isDownloaded` solo lo usa como
> suelo para descartar descargas truncadas, de modo que acepta cualquier
> cuantización ya presente (incluida una cargada a mano). La **plantilla de chat**
> (ChatML) y las **secuencias de parada** están afinadas para **Qwen2.5**
> (`<|im_start|>`/`<|im_end|>`, `<|endoftext|>`), no para Phi-3 (`<|end|>`) ni
> TinyLlama (`</s>`) — ver `chat_template.dart` en `packages/vierordt_core`. Qwen2.5 1.5B (~1 GB en Q4_K_M) es ligero y
> apto para gama media (Samsung A24), a diferencia de Phi-3 Mini (3.8B).

- Las URLs y checksums son **configurables**: editando `_defaultModels` o en
  runtime con `ModelManager.configureModels({...})`.
- Los motores especializados no traen URL por defecto: un intento de descarga
  produce un error claro *"modelo no configurado"* (no un 404 silencioso).
- **Nota de producción:** fija el `sha256` real de cada modelo para activar la
  verificación de integridad (con `sha256: null` la descarga funciona pero no se
  verifica y se registra un aviso por log).

## Máquina de estados

`enum ModelState { notDownloaded, downloading, downloaded, loading, ready, unloading, error }` (`model_manager.dart:17`).

```mermaid
stateDiagram-v2
    [*] --> notDownloaded
    notDownloaded --> downloading: downloadModel()
    downloading --> downloaded: descarga OK
    downloading --> notDownloaded: cancelDownload()
    downloading --> error: fallo de red
    downloaded --> loading: loadModel()
    loading --> ready: initContext OK
    loading --> error: contexto inválido
    ready --> unloading: unloadModel() (no required)
    unloading --> downloaded
    downloaded --> notDownloaded: deleteModel()
    error --> downloading: reintento
```

## Descarga y almacenamiento

`ModelManager` no toca el sistema de ficheros directamente: delega en la
interfaz **`ModelStore`** (`services/storage/model_store.dart`),
**seleccionada por plataforma** por `model_store_factory.dart` (imports
condicionales, igual que el motor): `IoModelStore` (disco vía `dart:io` +
`path_provider` + `ModelDownloader`) en escritorio/móvil, `WebModelStore`
(esqueleto IndexedDB/OPFS) en web. Gracias a esto `ModelManager` **no importa
`dart:io`** y es web-compilable (aunque la app aún no: ver `docs/10`).

En nativo, `IoModelStore` usa **`ModelDownloader`** (`services/model_downloader.dart`),
responsable único de la descarga robusta:

- **Reanudable**: escribe en `${destino}.gguf.part` y reanuda con `Range: bytes=<offset>-`
  (HTTP 206). Si el servidor ignora el Range (200), reinicia limpio.
- **Verificación de integridad**: si el `ModelConfig` tiene `sha256`, se calcula
  el SHA-256 del fichero descargado (streaming) y se compara; si no coincide,
  borra el `.part` y lanza error de checksum.
- **Escritura atómica**: solo tras verificar, renombra `.part` → destino final.
- **Cancelación cooperativa**: `cancelDownload` cambia el estado (que el
  descargador consulta) y cierra el cliente; **conserva el `.part`** para poder
  reanudar. `deleteModel` elimina el destino y el `.part`.
- **Errores tipificados** (`DownloadException` con `network` / `checksum` / `io`
  / `notConfigured`) traducidos a mensajes claros para el usuario.
- **Validación adicional por tamaño**: `isDownloaded` exige que el fichero final
  supere el 95 % del tamaño estimado.

> Verificado con `dart test` (`test/model_downloader_test.dart`): descarga
> completa + checksum, checksum inválido, reanudación por Range y URL vacía.

## Carga en memoria e inferencia

- `loadModel`: llama a `_engine.loadContext(path, nCtx: <contexto decidido>, nThreads: 4, useMlock: false, ajustes: …)` (B3: ver «Contexto, caché KV y ajustes del usuario») (la interfaz `InferenceEngine`; el adaptador `_FllamaEngine` es quien invoca `Fllama.instance()?.initContext`), guarda el `contextId` devuelto y pasa a `ready`. **`useMlock=false` y `nCtx=2048` son críticos en móvil**: con `useMlock=true` (default) y `nCtx=4096`, Phi-3 (~2.3 GB) fijaba ~4.5 GB residentes → OOM → cierre de la app. Instrumentado con `[MODEL]` + `[MEMORY]`.
- **Toda** la interacción de `ModelManager` con el backend de inferencia (cargar/soltar contexto, generar, abortar) pasa por la interfaz `InferenceEngine` (`generation_coordinator.dart`); las llamadas a `Fllama` están confinadas al adaptador `FllamaEngine` (`services/engine/fllama_engine.dart`), única pieza que importa `package:fllama`.
- **Selección de motor por plataforma** (`services/engine/engine_factory.dart`): `ModelManager` obtiene su motor con `createInferenceEngine()`, que elige la implementación mediante **imports condicionales** (`export … if (dart.library.js_interop) …`) — `FllamaEngine` (nativo) por defecto, `WebLlamaEngine` (wllama/WASM, `web_llama_engine.dart`, **NO verificado** — ver `docs/16`) en Flutter web. No es `kIsWeb` (runtime) a propósito: así el bundle de web no arrastra el binding nativo. **Web no funciona todavía**: quedan los bloqueos de `onnxruntime`/`drift` y del resto del grafo (ver `docs/10`).
- `getContext`: *lazy-loading* — si el modelo está `downloaded`, lo carga; si está `loading`, espera hasta 30 s. Devuelve el `contextId` (`double?`).
- `generateStream`: delega en `GenerationCoordinator` (`generation_coordinator.dart`), que **serializa por `contextId`** y **aborta** con `stopCompletion` al cancelar. Cada contexto de llama.cpp solo admite una `completion` a la vez; el coordinador garantiza que nunca se lanza una nueva sobre un contexto ocupado → **evita `context is busy` (BUG 2)**. El adaptador `_FllamaEngine` implementa la interfaz `InferenceEngine`, por lo que la coordinación es testeable sin el binding nativo y está preparada para **múltiples modelos/contextos**.
- **Watchdog de inactividad** (`generation_coordinator.dart`): un `Timer` (por defecto **120 s**) que se **reinicia con cada token**. Si la `completion` nativa no emite ningún token ni termina dentro del intervalo (síntoma de un modelo demasiado pesado que pagina por memoria), el coordinador **aborta la generación en segundo plano** y emite un `TimeoutException` por el stream, de modo que la UI se recupera (`isLoading→false`) en lugar de quedar cargando indefinidamente. Una generación sana nunca lo dispara. Es una **red de seguridad**: se añadió cuando el modelo por defecto era Phi-3 Mini (3.8B), demasiado pesado para un móvil modesto; con Qwen2.5 1.5B (~1 GB) el watchdog se mantiene como salvaguarda ante cualquier cuelgue nativo.

> ⚠️ `completion` devuelve el texto **completo** de una sola vez; el "stream" emite un único chunk (no es streaming token a token). Ver defecto **F9** en `docs/09-known-issues.md`.

## Auto-unload por inactividad

`_startAutoUnloadTimer` (`:440-457`):
- `Timer.periodic` cada **5 minutos**.
- Descarga de memoria los modelos **no requeridos**, `ready`, no generando y con última utilización anterior a **10 minutos** (`markUsed` registra el último uso).

## Del mensaje a los tokens (núcleo, bloque B0)

`LLMEngine` se retiró en B0. Hoy:

- `MotorApp.preparar` (`lib/services/core/motor_app.dart`) traza
  `modelo.contexto.inicio/listo`, llama a `ModelManager.getContext(ModelId.general)`
  (carga perezosa) y marca el modelo como usado. Un único modelo activo: la
  elección entre varios es del futuro `ModelRouter` (`docs/17` §5.4).
- `Asistente` construye el prompt, traza `prompt` (chars, `estTokens`,
  fragmentos, turnos, plantilla) y `huella`, y genera con
  `ModelManager.generateStream`.
- Si no hay modelo (o su carga lanza), devuelve `mensajeSinModeloVierordt`:
  explica qué falta, **no** simula una respuesta.
- El servidor local usa `Generador`: la conversación del cliente en la
  plantilla del modelo, sin instrucciones de Vierordt ni documentos.
- `Muestreo` (temperatura, máximo de tokens, top-k/p, min-p, penalizaciones,
  semilla y gramática GBNF) viaja del chat al motor (B3, P3 resuelto): lo fija
  el usuario en «Hardware y parámetros» (`ModelManager.muestreoUsuario`) o una
  petición concreta; los huecos (`null`) los rellena cada motor con sus valores
  de siempre (`LlamaCppEngine.samplingFor`, `parametros_web.dart`).

## Contexto, caché KV y ajustes del usuario (B3)

- **Una sola fuente del contexto.** `ModelManager._cargarContexto` decide el
  contexto antes de cargar y `contextSize` devuelve el **real** del modelo
  cargado. Antes de B3 `LlamaCppEngine` lo duplicaba en escritorio sin avisar:
  el núcleo creía 4096 y el motor usaba 8192.
- **Contexto automático** (`lib/services/hardware/contexto_auto.dart`), con la
  cabecera GGUF (`vllm_gguf_info`: capas, cabezas KV, dimensiones, contexto de
  entrenamiento) y la RAM:
  - móvil y web: la regla anterior (2048; 4096 con ≥ 7,5 GB), rebajada si la
    caché no cabe (mínimo 2048). En web no se lee la cabecera.
  - escritorio: lo que cabe en el 60 % de la RAM menos el modelo y 1 GB de
    reserva, redondeado a 1024 y acotado a **[4096, 8192]**. Más arriba lo
    decide el usuario, con la memoria estimada en pantalla.
  - nunca más que `n_ctx_train`.
- **Perfiles** (`AjustesStore`, fichero `ajustes_inferencia`): uno general y uno
  por modelo (nombre del fichero); el efectivo es el del modelo sobre el
  general. Todo `null` = automático = comportamiento anterior a B3.
- Los ajustes de **carga** (contexto, KV, flash attention, hilos, lotes, GPU,
  mlock, mmap) se aplican al recargar (`recargarModelo`, nunca durante una
  respuesta); los de **muestreo**, en la siguiente respuesta.
- **Presupuesto del prompt** (`PresupuestoPrompt`, núcleo): hasta 4096 tokens el
  reparto es el de siempre (3 fragmentos, 2000 caracteres de documentos,
  historial `budgetForContext`); por encima, documentos ×f (tope ×4),
  fragmentos +2 desde 8192 y +5 desde 16 384, y el historial cede lo que
  crecen los documentos.
- **Con contexto automático el prompt NO crece** (`contextoParaPrompt`): el
  núcleo reparte como mucho para 4096 aunque el motor cargue 8192 (margen para
  la respuesta). Medido en este entorno (Qwen2.5 3B Q4_K_M, 4 núcleos, CPU): un
  prompt de ~6000 tokens a 8192 tarda **217 s** hasta el primer token, más que
  el vigilante de 180 s. El reparto mayor solo se usa si el usuario fija el
  contexto a propósito.
- **Caché KV cuantizada:** q8_0 necesita flash attention. Si no se puede crear
  el contexto, el motor nativo (`kv_respaldo`) y el puente web reintentan en
  f16: pedir menos memoria nunca deja sin modelo.

## Instrucciones de sistema

`instruccionesVierordt` (`lib/services/core/nucleo_app.dart`): presenta al
asistente como Vierordt, IA general local; responder en el idioma de la persona,
usar el contexto documental si es pertinente, no inventar datos ni fuentes. Sin
contenido de dominio (médico, legal…).

## Etiqueta de motor activo

`AppState.engineLabel` (`app_state.dart:392-397`):
| Condición | Etiqueta |
|-----------|----------|
| `nativeModelAvailable` | `Motor IA Local` |
| `RagService.isOnnxActive` | `RAG con Búsqueda Semántica` |
| en otro caso | `Modo Offline Básico` |
