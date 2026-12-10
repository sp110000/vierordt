# 10 · Roadmap

> Prioridades derivadas de `docs/09-known-issues.md`. Los identificadores `Fx` referencian ese documento.

## Principio rector: «la vía panamericana de la IA» (dirección, 10/12/2026)

> Vierordt (nombre en clave) debe ser la **infraestructura de IA de confianza de
> Latinoamérica**: una carretera común sobre la que la región pueda construir,
> no solo una app.

**Criterios con los que se revisa cada bloque:**

1. **Otros pueden construir encima.** Núcleo sin Flutter
   (`packages/vierordt_core`), servidor local compatible con OpenAI, salidas
   con formato garantizado (B3), herramientas y MCP (B5). Las interfaces
   públicas se diseñan para terceros, no solo para la app.
2. **La confianza se puede comprobar.** Funciona sin conexión y en el equipo del
   usuario; huella de cada respuesta; banco de evaluación con cifras publicables;
   instaladores firmados (A5) y datos cifrados (A4, F15).
   **Recomendación pendiente de decisión:** adelantar la firma (A5) en cuanto
   haya certificados.
3. **No depende de infraestructura de fuera de la región.** Hoy los modelos se
   descargan de GitHub (e5) y de Hugging Face (catálogo). Objetivo: un servidor
   propio de modelos (historiasclinicas.net o espejos regionales) con la misma
   verificación SHA-256. Implica costos de alojamiento: decisión de dirección.
4. **Habla como la región y corre en sus equipos.** es/pt/fr/en hechos (B2),
   pendientes de revisión nativa (docs/09 I1). Guaraní, quechua y aimara aún
   **no** están soportados (caen al español): medirlos en el banco antes de
   afirmar nada; es un posible diferencial de los modelos propios (Gideon). Falta
   verificar en un teléfono de gama baja.

**Licencia (decisión de dirección, 10/12/2026):** por ahora Vierordt es un
**proyecto de investigación privado, de inversión propia**, y mantiene la
licencia propietaria (`LICENSE`). Dirección la revisará más adelante; hasta
entonces no se cambia la licencia ni se publica código bajo otra. El criterio 1
se cumple a nivel técnico (interfaces listas para abrirse) sin abrir nada.

## Estado (tras Fase 1 de estabilización)

**✅ Completado y verificado:**
- Fase 1: F1 (FTS5 `rowid`), F2 (descarga reanudable + checksum + URLs
  configurables), F3 (`assert`), F6/F17 (tokenizer SentencePiece/Unigram), F10,
  F11, build en Flutter stable y limpieza de avisos.
- Fase 2: unificación de `IntentClassifier`, F5+F14 (re-indexado ONNX), F7
  (persistencia de PDFs), F8 (contador), extracción de TF-IDF/coseno a módulo
  puro testeable. `flutter analyze` → 0 issues.

**⏳ Pendiente (Fase 3 en adelante):** F4 (`IV`/`IM`), F9 (streaming real),
F12 (binarios `llama-*`), F15 (cifrado de auditoría), versionado incoherente,
refactors de `AppState`/`ModelManager` (DI), isolates para embeddings/inferencia,
saneo ejecutable de `widget_test.dart`.

## 🚨 URGENTE · Estado real por plataforma (multiplataforma)

> Verificado **por lectura** (carpetas de plataforma + dependencias nativas en
> `pubspec.yaml`), no por ejecución. Las 6 carpetas (`android/ios/windows/macos/
> linux/web`) existen, pero "carpeta presente" ≠ "funciona".

| Plataforma | Estado | Base |
|-----------|--------|------|
| **Android** (arm64) | ✅ Objetivo primario | `fllama`, `onnxruntime`, `sqlite3_flutter_libs` soportan Android; `jniLibs` **solo arm64** (no x86/armv7 → no emuladores x86 ni 32-bit) |
| **Windows / macOS / Linux** (escritorio) | 🟡 Plausible, **sin verificar en ejecución** | `fllama` (llama.cpp), `onnxruntime` y `sqlite3` soportan escritorio; falta build+run real |
| **iOS** | 🟡 Plausible, **sin verificar** (requiere Mac para compilar) | Mismas deps soportan iOS |
| **Web** | ⛔ **RETIRADO** | No funcional para el núcleo (`onnxruntime` sin soporte web, `fllama` sin inferencia GGUF en navegador, `drift`/web sin WASM sqlite). Se eliminó `web/` y la entrada en `.metadata` para no dar falsa sensación de soporte |

**Tareas urgentes derivadas:**
- ✅ **[Web] Retirado**: eliminada la carpeta `web/` y la plataforma en `.metadata`. Reintroducir solo si en el futuro se rediseña el motor (WASM o cliente-servidor).
- 🟡 **[Web · motor+almacenamiento] Costura de plataforma lista (pasos 2–3)**: el motor LLM (`services/engine/engine_factory.dart`) y el almacenamiento de modelos (`services/storage/model_store_factory.dart`) se seleccionan por plataforma con imports condicionales. `ModelManager` ya **no importa `dart:io`** (es web-compilable).
- 🟠 **[Web · motor wllama] Implementado pero NO VERIFICADO (paso 4)**: `WebLlamaEngine` sobre wllama (llama.cpp→WASM, mismo GGUF) con puente `web/wllama_glue.js` y `dart:js_interop`. **Sin compilar ni ejecutar** (borrador que requiere depuración en navegador); supuestos, preparación y gaps en **`docs/16-motor-web-wllama.md`**. **Sigue sin habilitar web**: falta (a) `WebModelStore.locate`→URL real + almacén IndexedDB/OPFS, y (b) portar `onnxruntime` (RAG), `drift` (DB) y el resto del grafo (`app_state`, pantallas) a web.
- **[Escritorio]** Verificar por ejecución Windows/macOS/Linux (build + carga de modelo + RAG); documentar resultado.
- **[Android]** Evaluar multi-ABI (`armeabi-v7a`, `x86_64`) — hoy solo arm64 (ver "Mejoras futuras").

## Estrategia de inferencia · mediano plazo (modelo propio en centro de datos)

> **Posibilidad estratégica declarada.** En el mediano plazo se contempla alojar
> un **modelo de IA propio de frontera** en un centro de datos propio y que
> Vierordt pueda **acceder a él de forma remota**, además (no en lugar) del motor
> on-device.

**Sí es viable, y la arquitectura ya está preparada para ello.** La coordinación
de inferencia se hace contra la interfaz **`InferenceEngine`**
(`generation_coordinator.dart`), no contra el binding nativo directamente; hoy la
implementa `_FllamaEngine` (llama.cpp on-device). Un modelo remoto sería
**otra implementación** de esa misma interfaz (p. ej. `RemoteInferenceEngine`
sobre HTTPS/streaming) seleccionada por `ModelManager` — sin reescribir el chat,
el RAG ni la UI.

**Modelo de despliegue previsto (híbrido, no excluyente):**
- **On-device** como base offline garantizada (zonas sin conectividad).
- **Remoto (centro de datos propio)** cuando haya red y el usuario/consultorio lo
  habilite: mayor calidad (modelo de frontera) con el mismo pipeline RAG.
- Selección por **capacidad + conectividad + configuración**, con *fallback*
  automático a on-device si no hay red.

**Condiciones de habilitación (bloqueantes, deben resolverse ANTES):**
1. **Seguridad y PHI (Fase 4F, hoy diferida):** enviar consultas a un servidor
   saca datos clínicos del dispositivo. Exige TLS, autenticación, minimización de
   PHI y política de retención. Choca con el principio "offline por diseño" de
   `CLAUDE.md`, por lo que debe ser una **decisión de producto explícita** y
   opcional (opt-in), no un cambio silencioso.
2. **Abstracción de red:** nueva implementación de `InferenceEngine` + gestión de
   errores/timeout/reconexión (el watchdog de inactividad ya existente aplica).
3. **Infraestructura propia:** el centro de datos, el modelo y su servido
   (throughput, disponibilidad) son prerequisito externo al repositorio.

> Mientras tanto, **no** se añade red nueva al proyecto (sigue offline). Esta
> sección solo **deja constancia** de la dirección estratégica; su implementación
> se planifica cuando exista la infraestructura y se aborde la Fase 4F.

## Control del hardware y de los parámetros de inferencia (CUDA, elección de dispositivo)

> **Requisito de producto (dirección, 10/12/2026).** Vierordt debe poder usar
> **CUDA** y el usuario debe poder decidir **CPU o GPU, qué GPU** y todos los
> parámetros de carga y generación que ofrecen los competidores directos.
> Referencia de paridad: **LM Studio** (aplicación local, como Vierordt).
> NotebookLM es un servicio en la nube de Google: no ofrece elegir hardware; su
> referencia es la experiencia sobre documentos (fuentes y citas), no esta.

**Estado actual (confirmado por lectura):**
- Un solo interruptor de GPU, experimental y apagado por defecto
  (`lib/services/gpu/gpu_settings.dart`), que solo cuenta al arrancar la app.
- Solo **Vulkan** (`packages/vierordt_llm/src/CMakeLists.txt:38-56`); **no hay
  CUDA** ni ROCm. macOS sin motor (D1; Metal va en B7).
- Con GPU se envían **todas** las capas (`nGpuLayers: -1`,
  `lib/services/engine/llama_cpp_engine.dart:54`) a los dispositivos que elija
  ggml: el usuario **no** elige GPU ni cuántas capas.
- Hilos automáticos (`nThreads: 0`), contexto fijado por la RAM
  (`model_manager.dart:103-111`), `mmap` siempre, caché KV en f16 y muestreo
  fijo del motor (`Muestreo` del núcleo aún no se aplica: P3).
- La ABI 3 ya transporta `n_threads`, `n_gpu_layers` y `use_mmap`
  (`packages/vierordt_llm/src/vierordt_llm.h:35-40`); falta elegir dispositivo,
  KV, batch, flash attention, etc.

**Parámetros objetivo (lista de trabajo; confirmar contra la versión vigente de
LM Studio antes de cerrar B3):**

| Grupo | Parámetros |
|---|---|
| Hardware | Backend (CPU, Vulkan, **CUDA**; ROCm y Metal según plataforma) · **qué GPU** y orden/reparto entre varias · capas a GPU (0…todas) · caché KV en GPU sí/no · límite de VRAM |
| CPU y memoria | Hilos · `mmap` · `mlock` (mantener en RAM) · descargar por inactividad |
| Contexto | Longitud de contexto · tamaño de batch · **cuantización de la caché KV** (f16, q8_0, q4_0) · flash attention · RoPE (base y escala) · expertos activos en MoE |
| Generación | Temperatura, top-k, top-p, min-p, penalización de repetición/presencia, semilla, máximo de tokens, secuencias de parada, salida estructurada (GBNF/JSON) |
| Perfiles | Ajustes guardados **por modelo** · valores recomendados automáticos según el equipo · restaurar valores por defecto |

**Estado de B3 (10/12/2026): implementado.** GBNF (10), caché KV (17), contexto
automático (13), ABI 4 con dispositivos, pantalla «Hardware y parámetros» con
perfiles por modelo y muestreo del usuario (P3). Quedan de la lista: RoPE, MoE,
límite de VRAM, KV en GPU, paradas del usuario y descarga por inactividad
configurable (`docs/09` H2). Medido (`docs/19`): en CPU la caché q8_0 **frena**
la lectura del prompt (+34 % a ×3,2 según su longitud); no va por defecto.

**Dónde entra en el plan por bloques:**
- **B3 (motor, ABI 4)** se amplía (aprobado el 10/12/2026; la **visión (14) pasa
  a B6**): además de GBNF (10), cuantización KV (17) y contexto (13), expone **todos** los parámetros de la tabla en la ABI,
  enumeración de dispositivos con su memoria, elección de dispositivo y capas, y
  una pantalla «Hardware y parámetros» con perfiles por modelo. El muestreo del
  usuario llega al motor (P3) por `Muestreo`, que ya existe en el núcleo.
- **B3b · CUDA** (nuevo sub-bloque, tras B3): módulo `ggml-cuda` cargado como
  el de Vulkan (`GGML_BACKEND_DL`: solo se abre si hay GPU NVIDIA y driver),
  Windows y Linux x86-64; compilación en CI con el CUDA Toolkit; protección
  contra cierres del driver como la actual (`gpu_pending`); medición con el
  banco B1 (CPU vs Vulkan vs CUDA, mismo modelo).

**Riesgos y decisiones abiertas de B3b:**
- **Tamaño y licencia:** las bibliotecas de ejecución de CUDA (cuBLAS, cudart)
  pesan cientos de MB y se rigen por la licencia de NVIDIA para redistribución.
  Opciones: incluirlas, ofrecerlas como **descarga aparte** (como hace LM Studio
  con sus *runtimes*) o exigir el toolkit instalado. Decisión de producto y
  legal: se consultará a dirección con recomendación antes de implementar.
- **Verificación:** este entorno de desarrollo no tiene GPU NVIDIA. CUDA no se
  presentará como soportado hasta probarlo en hardware real (mismo criterio que
  Vulkan, hoy solo verificado con llvmpipe).
- Android, iOS y web no usan CUDA: allí la elección es CPU/GPU del propio
  dispositivo (Vulkan/Metal/WebGPU, B7).

## Prioridad global

```mermaid
flowchart LR
    QW[Quick Wins] --> SMALL[Mejoras pequeñas]
    SMALL --> MED[Mejoras medianas]
    MED --> REFAC[Refactor grande]
    REFAC --> FUTURE[Mejoras futuras]
```

## Quick Wins (&lt; 1 hora)

| Acción | Referencia |
|--------|-----------|
| ✅ Reemplazar `assert(results.isNotEmpty…)` por un log | F3 |
| ⏳ Corregir `'IV'`/`'IM'` (mayúsculas) en `medTerms` | F4 · `database_service.dart` |
| ✅ Eliminar código muerto: `home_screen.dart`, `simple_markdown.dart` | F11 |
| ✅ Quitar dependencias sin uso: `shared_preferences`, `syncfusion_flutter_pdfviewer` | F11 |
| ✅ Mover `flutter_launcher_icons` / `flutter_native_splash` a `dev_dependencies` | F11 |
| ⏳ Unificar el versionado (pubspec / UI) | Versionado incoherente |
| ✅ Retirar el receiver `flutter_downloader` del manifest | F10 |

## Mejoras pequeñas (1–4 horas)

| Acción | Referencia |
|--------|-----------|
| ❌ **Purgar ficheros de `jniLibs` — REVERTIDO**: el borrado rompía el arranque (probado en A24). Directorio intacto (252 MB). Requiere prueba en dispositivo antes de reintentar | F12 |
| ✅ Corregir URL/nombre del modelo general (descarga reanudable + checksum) | F2 |
| ✅ Persistir el `path` real de los PDFs y copiarlos a almacenamiento propio | F7 |
| ✅ Unificar la clasificación de intención en un único `IntentClassifier` | (Fase 2) |

## Mejoras medianas (1–3 días)

| Acción | Referencia |
|--------|-----------|
| ✅ Resolver el bug FTS5 `rowid`/UUID (verificado a nivel SQL) | F1 |
| ✅ Tokenizer SentencePiece/Unigram correcto (paridad 140/140) | F6 |
| ✅ Invocar `migrateEmbeddings` al activar ONNX y re-indexar la semilla a 384-dim | F5, F14 |
| 🟡 Inferencia ONNX descargada a **isolate** (`OrtRunIsolate`) — sesión creada en el principal (patrón `OrtIsolateSession`), `run` por dirección; *fallback* en-hilo; **validar rendimiento en dispositivo (A24)** | Rendimiento (Fase 4E) |
| ✅ Verificación por checksum (SHA-256) de los modelos descargados | F2 |
| ⏳ Evaluar cifrado de la base de auditoría | F15 |
| ⏳ **Inferencia adaptativa por gama de dispositivo** (cobertura "todas las gamas" ↔ "frontera en PC"): detectar RAM/plataforma y escalar `_maxContextChars`, `nCtx`, `nThreads`, `topK` y el modelo por defecto. Hoy son constantes fijas conservadoras para gama baja (`llm_engine.dart:_maxContextChars=2000`, `model_manager.dart:nCtx=2048/nThreads=4`). Palancas: presupuesto de contexto ↑ y modelo mayor (Qwen2.5-7B/14B, Llama) en PC; ↓ en gama baja. Considerar *offload* GPU (`nGpuLayers`) donde el backend lo soporte. | Rendimiento / F9 |
| ⏳ **Watchdog consciente del *prefill***: hoy el temporizador de inactividad (120 s) incluye la evaluación del prompt; en gama baja un prompt grande puede agotar los 120 s antes del primer token. Alternativa: presupuesto de *primer token* separado del inter-token, o barra "procesando prompt…". Mitigado de raíz acotando el contexto, pero conviene formalizarlo. | Rendimiento / F9 |

## Refactor grande (1–2 semanas)

| Acción | Referencia |
|--------|-----------|
| Introducir inyección de dependencias (get_it/Riverpod), eliminar singletons y `AppState.testMode` | Arquitectura |
| Descomponer `AppState` (397 líneas) y `ModelManager` (492 líneas) por responsabilidad | SRP |
| Suite de tests unitarios (tokenizer, chunking, RRF, máquina de estados) + integración | `docs/09` §Testing |
| Migrar navegación a `go_router` | `docs/08` |

## Mejoras futuras

| Acción | Referencia |
|--------|-----------|
| Streaming real token a token si `fllama` lo soporta | F9 |
| Índice vectorial nativo (p. ej. sqlite-vec) en lugar de coseno en Dart | Rendimiento |
| Soporte multi-ABI (`armeabi-v7a`, `x86_64`) y verificación de compatibilidad | `jniLibs` solo arm64 |
| ⚠️ **Decisión de cobertura pendiente:** `jniLibs/` solo trae `arm64-v8a`, pero `android/app/build.gradle:56` declara `abiFilters "arm64-v8a", "x86_64"`. Un APK x86_64 se generaría **sin** las `.so` nativas de llama.cpp → fallo al cargar el LLM en emuladores/dispositivos x86_64. Decidir: (a) quitar `x86_64` de `abiFilters` para reflejar la realidad, o (b) añadir las `.so` x86_64. No corre en 32 bits (`armeabi-v7a`) por diseño. | `jniLibs` solo arm64 |
| ✅ `notifyListeners` de grano fino / `Selector` para el streaming (canal `streamingText` + `Selector` en `ChatScreen`) — validar en dispositivo | Rendimiento (Fase 4E) |
| Objetivo estratégico declarado: fine-tuning de modelos médicos latinoamericanos | `settings_screen.dart:213` |
| Motor remoto opcional: modelo propio de frontera en centro de datos (nueva impl. de `InferenceEngine`, híbrido con fallback on-device) — requiere Fase 4F | Ver §"Estrategia de inferencia · mediano plazo" |
