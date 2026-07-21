# 05 · Sistema LLM

> Fuente: `lib/services/model_manager.dart`, `lib/services/llm_engine.dart`.

## Componentes

| Componente | Responsabilidad |
|-----------|-----------------|
| `ModelManager` | Ciclo de vida de modelos GGUF: descarga, carga en memoria, unload, auto-unload, generación (fllama) |
| `LLMEngine` | *System prompt*, selección de modelo por intención, construcción de prompt, motor de respaldo heurístico |

## Modelos (GGUF vía `fllama`)

`ModelManager` define un registro de 4 modelos (`model_manager.dart:47-79`):

| `ModelId` | fileName | remoteFileName | displayName | ~MB | isRequired |
|-----------|----------|----------------|-------------|-----|-----------|
| `general` | general.gguf | tinyllama-1.1b-chat-v1.0.Q4_K_M.gguf | Motor General (TinyLlama) | 640 | ✅ |
| `diagnostico` | diagnostico.gguf | diag-model-q4.gguf | Motor de Diagnóstico | 640 | ❌ |
| `tratamiento` | tratamiento.gguf | treat-model-q4.gguf | Motor de Tratamiento | 800 | ❌ |
| `protocolo` | protocolo.gguf | protocol-model-q4.gguf | Motor de Protocolos | 800 | ❌ |

- URL base de descarga: `https://huggingface.co/microsoft/Phi-3-mini-4k-instruct-gguf/resolve/main/` (`model_manager.dart:45`).

> ⚠️ La URL base (Phi-3) y `remoteFileName` (TinyLlama / nombres ficticios) no son coherentes para la auto-descarga. Ver defecto **F2** en `docs/09-known-issues.md`.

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

## Descarga

`downloadModel` (`model_manager.dart:205-266`):
- Usa `http.Client().send` con lectura por **stream** (`response.stream`).
- Reporta progreso (`_downloadProgress` + `notifyListeners`).
- Permite cancelación comprobando el estado en cada chunk; `cancelDownload` cierra el cliente y borra el archivo parcial (`:268-289`).
- **Validación de integridad por tamaño**: `isDownloaded` exige que el fichero supere el 95 % del tamaño estimado (`:190-202`).

## Carga en memoria e inferencia

- `loadModel` (`:300-331`): `Fllama.instance()?.initContext(path, nCtx: 4096, nThreads: 4)`; guarda el `context` y pasa a `ready`.
- `getContext` (`:356-372`): *lazy-loading* — si el modelo está `downloaded`, lo carga; si está `loading`, espera hasta 30 s.
- `generateStream` (`:380-437`): llama a `Fllama.instance()?.completion(contextId, prompt, nPredict: 2048)` y emite el resultado por un `StreamController`.

> ⚠️ `completion` devuelve el texto **completo** de una sola vez; el "stream" emite un único chunk (no es streaming token a token). Ver defecto **F9** en `docs/09-known-issues.md`.

## Auto-unload por inactividad

`_startAutoUnloadTimer` (`:440-457`):
- `Timer.periodic` cada **5 minutos**.
- Descarga de memoria los modelos **no requeridos**, `ready`, no generando y con última utilización anterior a **10 minutos** (`markUsed` registra el último uso).

## Selección de motor por intención

`LLMEngine.chat` (`llm_engine.dart:46-90`):

```mermaid
flowchart TD
    I[intent] --> MAP[_intentToModelId]
    MAP --> TARGET{estado del modelo objetivo}
    TARGET -->|ready o downloaded| USE[usar modelo objetivo]
    TARGET -->|otro| FB[fallback a general]
    USE --> CTX[getContext + generateStream]
    FB --> CTX
    CTX -->|excepción| HEUR[_offlineDemoStream heurístico]
```

Mapeo `_intentToModelId` (`llm_engine.dart:110-122`):
| intent | ModelId |
|--------|---------|
| diagnostico | diagnostico |
| tratamiento | tratamiento |
| protocolo | protocolo |
| general / otro | general |

## System prompt

Constante `_systemPrompt` (`llm_engine.dart:21-38`): define a Vierordt como asistente de atención primaria rural, respuestas en español, uso de protocolos basados en evidencia (OMS, MSPS Colombia), indicación de derivación, dosis/vías/contraindicaciones, y la advertencia de que el médico tiene la decisión final.

## Motor de respaldo heurístico

`_offlineDemoStream` / `_buildOfflineResponse` (`llm_engine.dart:129-275`):
- Si hay contexto RAG, devuelve el contenido de los fragmentos.
- Si no, responde con textos médicos **predefinidos** por palabra clave (malaria, sepsis, fiebre pediátrica, parto/eclampsia, dengue) o un mensaje genérico.
- Simula streaming emitiendo grupos de 4 caracteres con `Future.delayed(5ms)`.

## Etiqueta de motor activo

`AppState.engineLabel` (`app_state.dart:392-397`):
| Condición | Etiqueta |
|-----------|----------|
| `nativeModelAvailable` | `Motor IA Local` |
| `RagService.isOnnxActive` | `RAG con Búsqueda Semántica` |
| en otro caso | `Modo Offline Básico` |
