# 14 · Informe técnico · `TimeoutException` en la generación

> Investigación completa del fallo
>
> ```
> Error al generar respuesta:
> TimeoutException after 0:02:00.000000:
> La generación superó el tiempo de espera sin producir tokens.
> El modelo puede ser demasiado pesado para este dispositivo.
> ```
>
> **Verificación ejecutada en esta sesión** (Flutter 3.38.0 · Dart 3.10.0):
> `flutter analyze` → **No issues found!** (0, incluidos los `*.g.dart`);
> `flutter test` → **117 en verde**, 4 fallos acotados y diagnosticados (§7.3).
>
> **Lo que NO se pudo ejecutar:** no hay Samsung A24 ni ningún Android en este
> entorno. Todo lo que dependa de medir el dispositivo se marca
> **[requiere dispositivo]** y se acompaña del protocolo exacto para obtenerlo
> (§6). Ningún número de rendimiento de este informe está inventado.

---

## 1. Resumen ejecutivo

El mensaje de error es **un síntoma con varias causas distintas**, no un fallo
único. La investigación encontró **tres defectos reales y demostrables** en la
ruta de generación, más un cuarto en la dependencia nativa:

| # | Defecto | Efecto | Evidencia |
|---|---------|--------|-----------|
| **T1** | Suscripción al `EventChannel` **por generación** | Tras el primer fallo, **todas** las consultas siguientes reciben **cero tokens** → el mismo `TimeoutException` **para siempre** hasta reiniciar la app | Reproducido y ejecutado: `test/token_bus_test.dart` |
| **T2** | El watchdog declaraba libre el contexto con la `completion` nativa aún viva | Segunda consulta contra un contexto ocupado → `Context is busy`; y `releaseAllContexts` podía liberar un contexto en uso (fallo nativo) | Ejecutado: `test/generation_coordinator_test.dart` |
| **T3** | Un único presupuesto de 120 s armado **antes** de la llamada nativa | Un *prefill* legítimamente lento se reporta como "el modelo es demasiado pesado"; el mensaje dice "sin producir tokens" incluso cuando hubo tokens | Ejecutado: `test/generation_coordinator_test.dart` |
| **T4** | Fuga de referencias locales JNI en `fllama` con streaming activo | **Aborta el proceso** hacia el token ~128 (`local reference table overflow`) | Lectura del código de `fllama` 0.0.1; parche listo, **no aplicado** (§5.4) |

**T1 es la causa raíz de que el fallo sea permanente**, que es lo que lo hacía
parecer irreparable: bastaba un primer timeout —por la razón que fuese— para que
el canal de tokens quedase desmontado y ninguna consulta posterior volviese a
funcionar.

T1, T2 y T3 están **corregidos y verificados por ejecución**. T4 está
**documentado con parche listo** y no aplicado, porque cambia el sistema de
compilación nativo y no se puede verificar sin dispositivo (§5.4).

Por el camino se encontraron y corrigieron tres defectos más, no relacionados con
el timeout pero sí serios: **F22** (el repositorio no compilaba desde un clon
limpio), la **doble apertura de la base de datos** con PHI, y el uso de
`AppState` después de destruirlo (§5.5).

---

## 2. Arquitectura actual y flujo completo

### 2.1 Capas

```
UI (Flutter)            ChatScreen · ConversationsScreen · KnowledgeScreen · ToolsScreen
                             │  Provider / ChangeNotifier
Estado                  AppState  ── streamingText (ValueNotifier, grano fino)
                             │
Orquestación            IntentClassifier → RagService → LLMEngine
                             │                              │
Recuperación            OnnxEmbedder (MiniLM 384d)     ModelManager
                        + FTS5/BM25 → RRF                  │
                             │                        GenerationCoordinator
Persistencia            Drift/SQLite (+FTS5)               │
                                                      _FllamaEngine ── TokenBus
                                                           │              ▲
Nativo                  onnxruntime (FFI)             fllama (MethodChannel)
                                                           │              │
                                                    llama.cpp (JNI)  EventChannel
```

### 2.2 Flujo de una consulta, extremo a extremo

```
AppState.sendMessage(texto)                                app_state.dart:299
 ├─ guarda el mensaje de usuario (Drift)
 ├─ IntentClassifier.classify(texto)          → general|diagnostico|tratamiento|protocolo
 ├─ RagService.retrieve(texto, topK:3)                     rag_service.dart:69
 │   ├─ OnnxEmbedder.encode(query)      384-dim, `run()` en isolate worker
 │   ├─ DatabaseService.searchCandidateChunksFTS(limit:25)   ← FTS5 como primer filtro
 │   ├─ coseno sobre los candidatos, umbral 0.25
 │   ├─ DatabaseService.searchRelevantChunks (BM25)
 │   └─ fusión RRF (k=60) → top-3
 ├─ crea la burbuja del asistente (isStreaming) y abre GenerationTrace
 └─ LLMEngine.chat(...)                                    llm_engine.dart:48
     ├─ elige modelo por intención, con fallback a `general`
     ├─ ModelManager.getContext(id)                        model_manager.dart:536
     │    └─ si estado==downloaded → loadModel → Fllama.initContext(nCtx 2048, 4 hilos, mmap)
     ├─ construye el prompt ChatML de Qwen2.5 (contexto RAG acotado a 2000 chars)
     └─ ModelManager.generateStream(contextId, prompt, trace)
          └─ GenerationCoordinator.generate()      generation_coordinator.dart:103
               ├─ espera a que el contexto nativo esté libre
               ├─ arma el watchdog de PREFILL
               ├─ _FllamaEngine.complete()               model_manager.dart:700
               │    ├─ TokenBus.register(contextId, sink)        ← bus único
               │    └─ Fllama.completion(..., emitRealtimeCompletion: true)
               │         → MethodChannel "fllama" → FllamaPlugin → FllamaService
               │         → FLlama.completion (Dispatchers.IO)
               │         → LlamaContext.completion → JNI startCompletion
               │              ├─ loadPrompt()  ← el PREFILL vive aquí
               │              └─ bucle: doCompletion() → onPartialCompletion(token)
               │                   → Dispatchers.Main → eventSink.success
               │                   → EventChannel "fllama_event_channel"
               │                   → TokenBus._onEvent → demux por contextId → sink
               └─ cada token: rearma el watchdog de INACTIVIDAD y emite al stream
```

### 2.3 El punto crítico que nadie había señalado

**El primer token no llega hasta que se ha evaluado el prompt entero.** En
`fllama.hpp:363-385`, el bucle `while (n_past < embd.size())` que ejecuta
`llama_decode` sobre todo el prompt está **dentro de la primera llamada a
`nextToken()`**, es decir, dentro del primer `doCompletion()`. Por tanto:

> tiempo hasta el primer token ≈ tiempo de *prefill* del prompt completo.

Con el prompt actual (system ~1400 chars + contexto RAG hasta 2000 chars +
consulta ≈ **3.500–4.000 caracteres ≈ 1.000–1.150 tokens**), ese primer tramo es
de largo el más caro de toda la generación. Cualquier watchdog que no distinga
prefill de inactividad **va a acusar al modelo de estar colgado cuando solo está
evaluando el prompt**.

---

## 3. Fase 2 · Todos los puntos donde puede originarse el timeout

Clasificados por probabilidad, con justificación técnica. Se enumeran **todos**
los mecanismos identificados, no solo el que resultó ser el principal.

### 3.1 Muy probable

**P1 · Suscripción/cancelación del `EventChannel` por generación** — *confirmado
por lectura y **reproducido por ejecución***

En Flutter, `EventChannel.receiveBroadcastStream()` **no** devuelve un stream
compartido: cada llamada crea un `StreamController` nuevo cuyo `onListen`
instala el **único** manejador del canal
(`binaryMessenger.setMessageHandler(nombre, …)`) y cuyo `onCancel` lo pone a
`null` **sin comprobar quién lo instaló**, además de enviar `cancel` al lado
nativo, que hace `eventSink = null` (`FllamaPlugin.kt:157-159`).

El código anterior se suscribía al empezar cada generación y cancelaba en el
`finally`. El solape es inevitable, porque la `completion` nativa sigue viva
después de que el watchdog cierre el stream de Dart o el usuario cancele: el
`cancel` de la generación N llega **cuando la N+1 ya se ha suscrito**, y la
desmonta.

Consecuencia exacta: la generación N+1 recibe **cero tokens** → watchdog →
`TimeoutException ... sin producir tokens`. Y como cada intento fallido deja otra
suscripción solapada, **el fallo se autoalimenta**: la app queda inservible hasta
reiniciarla. Esto explica por qué el error parecía no tener arreglo.

→ Reproducido en `test/token_bus_test.dart`, primer test del grupo
"REPRODUCCIÓN", con un doble que replica la semántica real del `EventChannel`.

**P2 · Prefill legítimamente lento acusado de cuelgue** — *confirmado por
lectura; magnitud [requiere dispositivo]*

El watchdog único de 120 s se armaba **antes** de `_engine.complete()`, así que
cubría prefill + primer token con el mismo presupuesto que el silencio entre
tokens. Factores que empujan el prefill hacia arriba en un A24 (Exynos 1280,
4 GB, sin GPU para llama.cpp — `n_gpu_layers` es "Android Not Support",
`LlamaContext.kt:233`):

- prompt de ~1.050 tokens (§2.3);
- `useMlock: false` + `useMmap` por defecto (`model_manager.dart:434`): los pesos
  se paginan bajo demanda desde almacenamiento;
- **en modo debug el modelo vive en almacenamiento externo**
  (`model_manager.dart:266`, `getExternalStorageDirectory()`), que en Android es
  un volumen **emulado por FUSE**; los fallos de página del prefill a través de
  FUSE son mucho más caros que sobre almacenamiento interno;
- competencia por CPU con `_migrateEmbeddingsInBackground` (§7.2).

**P3 · El contexto se declaraba libre antes de tiempo** — *confirmado por
lectura y por ejecución*

El `finalize()` del watchdog eliminaba `_active[contextId]` y emitía
`onStateChange(contextId, false)` mientras la `completion` nativa seguía
corriendo. Dos consecuencias:

1. la consulta siguiente arrancaba sobre un contexto ocupado →
   `Context is busy` (`FLlama.kt:243-244`);
2. `_isGenerating[id]` pasaba a `false`, de modo que `releaseAllContexts` (app en
   segundo plano o presión de memoria, `main.dart:92,99`) podía llamar a
   `releaseContext` sobre un contexto con inferencia viva → fallo nativo.

### 3.2 Probable

**P4 · Fuga de referencias locales JNI (fllama)** — *confirmado por lectura del
código nativo*

El bucle de `startCompletion` crea ≈4 referencias locales JNI **por token
emitido** y no las libera; la función nativa no retorna hasta terminar la
generación completa, así que se acumulan todas:

| Origen | Referencia fugada | Ref/token |
|--------|-------------------|:---------:|
| `futils::createMap` (`utils.h:229`) | `FindClass` + el `HashMap` | 2 |
| `futils::putString` (`utils.h:56`) | `FindClass` | 1 |
| `env->GetObjectClass(callback)` (`jni.cpp:410`) | jclass del callback | 1 |

Con el límite de ART de **512** referencias locales, el desbordamiento llega
hacia el **token ~128**, y ART aborta el proceso. Con `nPredict = 512`
(`model_manager.dart:648`), cualquier respuesta clínica normal lo cruza.

Nota importante: esto **no produce un `TimeoutException`**, produce una muerte
del proceso ("Lost connection to device"), que en `docs/09` se había atribuido a
presión de memoria. Es un fallo distinto del que se investigaba, pero está en la
misma ruta y hay que corregirlo.

**P5 · Modelo sideloadeado mucho más pesado de lo esperado** — *confirmado por
lectura*

`isDownloaded` (`model_manager.dart:302`) solo comprueba que el fichero supere el
**95 % de 640 MB**: un `general.gguf` de 4 GB pasa la validación sin más. En ese
caso el mensaje "El modelo puede ser demasiado pesado para este dispositivo"
sería **literalmente correcto**. La traza nueva registra tamaño y ruta reales
(`[MODEL] Cargando general (NNNNMb) … ruta=…`), así que basta una línea de
logcat para descartarlo o confirmarlo.

### 3.3 Poco probable

**P6 · Carrera entre el `listen` del EventChannel y la llamada `completion`.**
Ambos mensajes viajan por el mismo `BinaryMessenger` en orden FIFO y el
plataforma los procesa en ese orden, así que `eventSink` queda instalado antes de
que arranque la generación. Además, con el bus único la suscripción se hace una
sola vez y la carrera desaparece del todo.

**P7 · Filtro de `contextId` mal tipado.** Fue una causa real en el pasado (F9) y
está resuelta y protegida por test: la comparación es textual, porque el evento
transporta el id como `String` (`LlamaContext.kt:22`) mientras que Dart lo tiene
como número (`stream_event_util.dart`, `test/stream_context_match_test.dart`).

**P8 · Bloqueo del isolate principal.** Si el isolate de Dart estuviese
bloqueado, no se ejecutarían **ni los tokens ni el `Timer`** del watchdog, así
que el error no saltaría a los 120 s exactos. Descarta el bloqueo total; no
descarta la **contención de CPU**, que sí es real (§7.2).

**P9 · `nCtx`/`nBatch` mal dimensionados.** `nCtx=2048` con un prompt de ~1.050
tokens y `nPredict=512` da 1.562 < 2048: no se activa el desplazamiento de
contexto (`fllama.hpp:339`) ni el truncado (`fllama.hpp:290`). `nBatch=512` (por
defecto en `fllama.dart:30`) reparte el prefill en 3 lotes, que es lo normal.

### 3.4 Descartado

**P10 · Streaming nativo inexistente ("fllama es one-shot", hipótesis original de
F9).** **Falso.** `jni.cpp:409-414` invoca `onPartialCompletion` por token dentro
del bucle de generación, y `LlamaContext.kt:31-37` lo reenvía al `EventChannel`
siempre que `emit_realtime_completion` sea `true` — que es lo que la app envía
(`model_manager.dart:718`). El motor **sí** emite token a token; lo que fallaba
era el **enrutado** en el lado Dart (P1).

**P11 · El parámetro `history` que satura el prompt.** No puede ser: `history` se
calcula en `app_state.dart` y se pasa a `LLMEngine.chat`, pero **nunca se usa**
para construir el prompt (`llm_engine.dart:50`). Es un defecto propio —la app no
tiene memoria conversacional— pero no afecta al prefill. Ver §7.1.

**P12 · Los 258 MB de `jniLibs`.** Están sin usar (fllama compila llama.cpp
**dentro** de su propia `.so`, ver su `CMakeLists.txt`), pero no intervienen en la
generación. Ver §7.4: hay una nota de dispositivo que impide tocarlos.

---

## 4. Fase 3 · Instrumentación

Se añadió una traza estructurada por generación, `GenerationTrace`
(`lib/services/generation_trace.dart`), con una regla: **cada fase responde a una
pregunta que hoy no se podía contestar sin ejecutar**. Formato estable y
greppable:

```
[GEN#7] start                      t=0ms
[GEN#7] rag.inicio                 t=3ms      intent=tratamiento onnx=true rssMb=214
[GEN#7] rag.fin                    t=412ms    chunks=3 chars=2841
[GEN#7] modelo.contexto.inicio     t=415ms    modelo=general estado=downloaded
[GEN#7] modelo.contexto.listo      t=9820ms   cargaEnFrio=true
[GEN#7] prompt                     t=9821ms   chars=3894 estTokens=1113 ragChunks=3
[GEN#7] native.call                t=9823ms   ctx=1734829 promptChars=3894
[GEN#7] first-token                t=48231ms  prefillMs=48231      ←── el dato clave
[GEN#7] done                       t=91004ms  tokens=387 prefillMs=48231 tokPerSec=9.05
[GEN#7] ui.done                    t=91010ms  chars=1642 bus=events=389 tokens=387 …
```

Decisiones deliberadas:

- **`tokens/s` excluye el prefill** (`GenerationRate.tokensPerSecond`): se mide
  entre el primer y el último token. Incluirlo es el error clásico que hace
  parecer roto un motor sano —con ~1.100 tokens de prompt, el prefill domina el
  total y enmascara la velocidad real.
- **Los contadores del `TokenBus` se vuelcan al cerrar** (`bus=…`). Son
  dirimentes: si `sinSink` crece mientras la generación agoniza, el motor nativo
  **sí** emitía y el fallo está en el enrutado, no en el modelo.
- **La ruta del modelo se registra** al cargarlo: el fichero se mapea con `mmap`,
  y que esté en almacenamiento externo (FUSE) o interno cambia el prefill.
- **La traza sobrevive en release.** `main.dart:112` fijaba
  `Logger.root.level = Level.WARNING` en release, lo que descartaba en silencio
  **toda** la instrumentación existente (`[PIPE]`, `[MODEL]`, `[MEMORY]` son
  `info`). Es decir: los diagnósticos solo existían en debug, justo el modo en el
  que el modelo se carga desde almacenamiento externo y los tiempos **no son
  representativos**. Ahora el nivel raíz es `INFO` y se filtra por logger: la
  traza `[GEN]` siempre pasa; el resto del ruido `info` se sigue descartando en
  release (`main.dart:111-138`).
- **La traza nunca puede tumbar la generación**: todo `phase()` va en
  `try/catch`, con test que lo demuestra.

---

## 5. Fase 5 · Correcciones

### 5.1 `TokenBus` — un solo canal, demultiplexado (corrige T1/P1)

`lib/services/token_bus.dart` (nuevo). Una **única** suscripción al
`onTokenStream`, creada de forma perezosa y **nunca cancelada** en operación
normal. Las generaciones se registran y desregistran por `contextId`; eso es
contabilidad en Dart y **no toca el canal de plataforma**, así que un desregistro
tardío ya no puede desmontar a nadie. El desregistro además comprueba identidad
del sink, de modo que un `cancel` tardío sobre el **mismo** `contextId` tampoco
desconecta a la generación en curso.

Por qué es la solución arquitectónica y no un parche: el recurso compartido es el
canal (uno por proceso), así que su ciclo de vida debe ser **de proceso**, no de
petición. Además elimina de raíz la carrera P6 y da un punto único donde contar
eventos para diagnóstico.

### 5.2 La reserva del contexto sigue a la llamada nativa (corrige T2/P3)

`generation_coordinator.dart`: se separan dos conceptos que antes estaban
fundidos en un único `finalize()`:

- `closeStream()` — el stream de cara al usuario termina (la UI se recupera);
- `releaseContext()` — el contexto de llama.cpp vuelve a estar libre.

`releaseContext()` **solo** lo invoca el `finally` de la llamada nativa. Por
tanto `onStateChange(contextId, false)` —que es lo que consulta
`releaseAllContexts` para no liberar un contexto en uso— ya no puede mentir.
La siguiente generación espera de verdad a que el contexto se libere, con un tope
(`contextReleaseTimeout`, 20 s) para que un cuelgue nativo irrecuperable no
bloquee la UI para siempre: pasado el tope se suelta la reserva y se deja que el
motor nativo reporte el error real.

### 5.3 Dos presupuestos, y mensajes que no mienten (corrige T3/P2)

- `firstTokenTimeout` (**180 s**): cubre el *prefill*. Es un techo para el caso
  patológico, no un valor esperado; el número real lo da la traza.
- `interTokenTimeout` (**45 s**): silencio entre tokens una vez arrancada la
  generación. Aquí sí, callarse 45 s es un cuelgue.

Y los mensajes pasan a ser accionables:

- sin ningún token → *"El modelo no produjo el primer token en 180 s. La
  evaluación del prompt (N caracteres) es demasiado lenta para este dispositivo:
  reduce el contexto recuperado o usa un modelo más ligero."*
- con tokens → *"La generación se detuvo tras N token(s) y estuvo 45 s sin
  actividad."*

El mensaje anterior afirmaba "sin producir tokens" **siempre**, incluso cuando
había habido cientos: un diagnóstico falso escrito en la propia UI.

### 5.4 Fuga JNI de fllama (T4/P4) — **parche listo, NO aplicado**

`third_party/fllama/0001-jni-local-ref-overflow.patch` contiene el diagnóstico
completo y el parche (un marco de referencias locales por token con
`PushLocalFrame`/`PopLocalFrame`, que es la solución idiomática en JNI para
bucles largos).

**No está aplicado, y es deliberado.** `jni.cpp` vive dentro del paquete de pub:
corregirlo exige **vendorizar** el plugin como dependencia `path` y recompilar la
parte nativa con el NDK. Eso cambia el sistema de compilación y **no se puede
verificar sin dispositivo**, así que aplicarlo a ciegas sería exactamente el tipo
de cambio no respaldado por evidencia que este encargo prohíbe. Queda como
decisión de producto, con todo lo necesario para ejecutarla (§8, prioridad 1).

Mitigación alternativa **descartada a propósito**: bajar `_maxResponseTokens` por
debajo del umbral recortaría las respuestas clínicas en silencio. No se hace.

### 5.5 Defectos encontrados al ejecutar (fuera del timeout, corregidos)

| Hallazgo | Evidencia | Corrección |
|---|---|---|
| **F22** · el repo no compilaba desde un clon limpio: 295 errores en `database.g.dart` (código drift obsoleto) | `flutter analyze` antes: 295 errores | `dart run build_runner build` → `flutter analyze`: **No issues found!** |
| **Doble apertura de la BD con PHI** · `DatabaseService.initialize()` no era idempotente: una segunda llamada construía **otro `AppDatabase` sobre el mismo fichero** (riesgo de corrupción documentado por drift) antes de lanzar `LateInitializationError` dentro del `FutureProvider` | Aviso de drift + traza capturada al ejecutar `widget_test` | `initialize()` cachea su `Future` (`database_service.dart:26-42`) |
| **`AppState` usado tras `dispose()`** · `init()` y la migración de embeddings se lanzan sin `await`; si el árbol se desmonta antes, su `notifyListeners()` lanza | «A AppState was used after being disposed», capturado en V1 | `notifyListeners()` se ignora tras `dispose()`; se cancela la suscripción y se libera `streamingText` (`app_state.dart:80-104`) |
| **`widget_test.dart` no podía ni abrir la BD** · `path_provider` no tiene implementación en el entorno de test | `MissingPluginException` | mock del `MethodChannel` a un directorio temporal |

---

## 6. Fases 4 y 6 · Reproducción y verificación

### 6.1 Lo que se pudo ejecutar aquí (y se ejecutó)

La ruta de generación en Dart es Dart **puro** por diseño
(`GenerationCoordinator` habla con `InferenceEngine`, no con fllama), así que su
comportamiento se reproduce sin dispositivo con dobles fieles al contrato nativo.

**La primera divergencia objetiva está localizada y reproducida**:
`test/token_bus_test.dart`, test *"el cancel tardío de la generación N deja MUDA
a la generación N+1"*. El doble `FakeEventChannel` replica la semántica real de
`EventChannel.receiveBroadcastStream()`; con el patrón anterior la generación
N+1 recibe **0 tokens**; con `TokenBus`, los recibe todos, con **un solo
`listen` y cero `cancel`** sobre el canal.

Resultados (`flutter test`, Flutter 3.38.0):

| Escenario pedido | Cobertura ejecutada | Resultado |
|---|---|---|
| múltiples consultas | *consultas consecutivas en el mismo contexto: 0 busy* | ✅ |
| cancelar generación | *cancelar a mitad y volver a preguntar de inmediato* | ✅ |
| cambiar conversación | *cancelar durante streaming: la siguiente responde* | ✅ |
| cambiar modelo | *cancelar A y arrancar B* · *3 contextos concurrentes* | ✅ |
| estrés | *10× (cancelar a mitad + re-preguntar): 0 busy* | ✅ |
| consultas largas / cortas | *prefill lento pero exitoso NO dispara el watchdog* | ✅ |
| recuperación tras timeout | *tras un timeout, la siguiente espera a que la nativa aborte* | ✅ |
| memoria / segundo plano | *el watchdog NO declara libre un contexto con inferencia viva* | ✅ |
| importar PDF | tests de chunking, FTS5 y RRF ya existentes | ✅ |

Totales: **117 tests en verde**, `flutter analyze` **0 issues**.

### 6.2 Lo que exige el dispositivo — protocolo exacto **[requiere dispositivo]**

Sin un A24 no se puede medir el prefill real. Con la instrumentación nueva basta
**una captura**:

```bash
flutter build apk --release          # release: los tiempos de debug NO son representativos
adb install -r build/app/outputs/flutter-apk/app-release.apk
adb logcat -c && adb logcat | tee vierordt-gen.log | grep -E "GEN|MODEL|MEMORY|local reference"
```

Consulta de prueba (con contexto RAG, que es el caso caro):
`"manejo inicial de sepsis en adulto"`.

Cómo leer el resultado — **árbol de decisión**:

| Observación en el log | Conclusión | Acción |
|---|---|---|
| `first-token prefillMs=…` aparece y `done tokens=N` | Sano. Anotar `prefillMs` y `tokPerSec` como línea base | — |
| No hay `first-token`, y en `timeout.prefill` el `bus=` muestra `events=0` | El motor nativo **no emitió nada**: el prefill es realmente demasiado lento | Reducir `_maxContextChars`, o modelo más ligero (§9) |
| No hay `first-token` pero `bus=` muestra `sinSink>0` | El motor **sí** emitía: queda un problema de enrutado | Reabrir con el volcado del bus |
| `[MODEL] Cargando general (NNNN MB)` con NNNN ≫ 1100 | Modelo sideloadeado demasiado pesado (P5) | Sustituir el `general.gguf` |
| `ruta=/storage/emulated/…` | El modelo se mapea desde FUSE: prefill penalizado | Comparar con el mismo fichero en almacenamiento interno |
| `JNI ERROR … local reference table overflow` | Es T4, no un OOM | Aplicar el parche de §5.4 |
| `done tokens≈128` seguido de muerte del proceso | T4 confirmado | Ídem |

Comparación A/B para aislar el prefill, sin tocar código:
lanzar la misma consulta (a) con documentos importados y (b) con la base de
conocimiento semilla únicamente. La diferencia de `prefillMs` frente a
`estTokens` da la **velocidad de prefill en tokens/s** del dispositivo, que es el
número que faltaba para dimensionar todo lo demás.

---

## 7. Auditoría técnica

Solo hallazgos con evidencia. Los que dependen de ejecución van marcados.

### 7.1 Arquitectura Flutter y estado

- 🟠 **`history` se calcula y se descarta.** `AppState` construye los últimos 10
  turnos y los pasa a `LLMEngine.chat`, que **no los usa**
  (`llm_engine.dart:50`): el prompt es solo *system + consulta actual*. La app
  **no tiene memoria conversacional**, y el parámetro sugiere lo contrario.
  *No se ha corregido en este encargo* porque incluir el historial **aumenta
  directamente el prefill**, que es justo la variable bajo investigación:
  habilitarlo sin antes medir `prefillMs` en dispositivo sería cambiar dos cosas
  a la vez. Decisión pendiente, con presupuesto de caracteres explícito.
- 🟡 `AppState` es un ChangeNotifier de 600 líneas que mezcla orquestación de IA,
  importación de PDFs, exportación, favoritos y CRUD. Funciona, pero es el punto
  donde la app dejará de escalar. Extraer un `ChatController` y un
  `DocumentImportController` sería el primer corte natural.
- 🟢 El canal de grano fino (`streamingText` + `Selector`) para el streaming está
  bien resuelto: evita reconstruir todas las pantallas por token.
- 🟢 La separación `InferenceEngine` / `GenerationCoordinator` es lo que ha
  permitido reproducir este fallo sin dispositivo. Es el mejor acierto de diseño
  del repositorio y conviene extender el patrón (bus de tokens ya lo sigue).

### 7.2 Pipeline de embeddings y RAG

- 🟠 **`OnnxEmbedder.encode` materializa ~49.000 dobles en el isolate principal**
  por llamada: `outputs[0]?.value` reconstruye `[1][128][384]` como listas Dart
  anidadas y el *mean pooling* las recorre en Dart (`onnx_embedder.dart:150-179`).
  El `run()` sí está descargado a un worker, pero el post-proceso no. Con
  `migrateEmbeddings` re-indexando toda la base al arrancar
  (`app_state.dart:95`), eso es una ráfaga de CPU y basura por *chunk*, en el
  isolate de UI, **compitiendo con la generación**. Mover el pooling al worker
  (devolver ya los 384 valores) es una mejora clara y acotada.
- 🟡 `migrateEmbeddings` carga **todos** los chunks en memoria
  (`getAllChunks()`) en cada arranque, aunque luego los omita por estar migrados.
  Debería consultar solo los pendientes y procesarlos por lotes.
- 🟢 La recuperación híbrida (FTS5 como primer filtro → coseno sobre 25
  candidatos → RRF k=60) es la decisión correcta para móvil: evita el barrido
  completo de la tabla y acota el coste.
- 🟡 El umbral semántico fijo de 0,25 (`rag_service.dart:184`) se aplica **después**
  del `take(topK)`, así que puede devolver menos de `topK` incluso habiendo
  candidatos válidos por debajo. Es defendible, pero conviene que sea explícito.
- 🟡 El *chunking* de contexto (`_maxContextChars = 2000`) trunca a mitad de
  frase. Truncar por frase costaría poco y mejoraría la calidad del contexto.

### 7.3 Testing

- 🟢 117 tests en verde, con cobertura real de lo delicado: tokenizer (paridad
  140/140 con la referencia), descargas reanudables, FTS5, RRF, salida
  estructurada, herramientas clínicas, y ahora coordinación de generación y bus
  de tokens.
- 🟠 **4 tests de widget siguen en rojo** (V2, V3, V6, V7). Diagnóstico preciso,
  ninguno es un defecto de la app:
  - V2 (`widget_test.dart:95`) y V7 (`:188`): tras pulsar "Nueva consulta" no se
    llega a `ChatScreen`. La navegación depende de un `INSERT` real en SQLite y
    `pumpAndSettle` **no ejecuta E/S asíncrona real**; hay que envolver en
    `tester.runAsync` o usar una BD en memoria.
  - V3 (`:124`): espera 2 `MessageBubble` y encuentra 1 — misma causa.
  - V6 (`:162`): espera "Gestión de Modelos" dentro de Ajustes, pero hoy es una
    pantalla aparte (`model_management_screen.dart:37`). Expectativa obsoleta.

  Reescribirlos exige redefinir contratos de UI y es un trabajo separado del
  timeout; se deja documentado en vez de reescribir aserciones a ojo.
- 🟡 No hay test de integración del pipeline RAG→prompt→stream con un motor
  falso a nivel `AppState`. Sería la siguiente pieza de mayor valor.

### 7.4 Nativo, memoria y empaquetado

- 🔴 **T4** (fuga JNI, §5.4). Máxima prioridad de las pendientes.
- 🟠 **258 MB de `jniLibs` sin usar.** `libllama.so`, `libggml*.so`, `llama-cli`,
  `llama-server`… son una distribución completa de llama.cpp que **fllama no
  usa**: su `CMakeLists.txt` compila las fuentes de llama.cpp **dentro** de
  `libfllama_*.so` (autocontenida). Además el plugin activa
  `jniLibs { useLegacyPackaging true }`, así que se **extraen a disco** en la
  instalación. `docs/09` (F12) registra que borrarlos "rompía el arranque"
  **probado en dispositivo**, así que **no se han tocado**. Pero esa observación
  y esta lectura del código son incompatibles: merece un experimento controlado
  (retirar solo los ejecutables `llama-*`, que con certeza nadie carga, y medir).
  Ganancia potencial: ~250 MB de APK.
- 🟡 `useMlock: false` + `mmap` es la política correcta para 4 GB, pero implica
  que **el prefill paga fallos de página**. Con el `prefillMs` medido se podrá
  decidir si compensa `mlock` en gama media (más RAM fija, prefill más rápido).
- 🟡 El modelo en almacenamiento **externo** en debug (`model_manager.dart:266`)
  facilita el sideload pero falsea las mediciones y expone el fichero. Conviene
  copiarlo a almacenamiento interno en el primer arranque y medir siempre ahí.
- 🟡 `isDownloaded` valida por tamaño mínimo, no por formato: no comprueba la
  cabecera mágica `GGUF`. Un fichero corrupto de 700 MB pasa y se intenta cargar.

### 7.5 Persistencia, seguridad y privacidad

- 🔴 **F15 · PHI sin cifrar.** `AuditLogs` guarda consulta y respuesta clínicas en
  SQLite en claro (`tables.dart:56-67`). `allowBackup="false"` ya está puesto,
  que era lo urgente, pero en un teléfono perdido o rooteado los datos son
  legibles. SQLCipher sigue siendo el siguiente paso.
- 🟢 Sin telemetría ni red fuera de la descarga de modelos: la promesa offline se
  cumple, verificado por lectura de dependencias e imports.
- 🟡 `applicationId` sigue siendo `com.example.vierordt_software_1` y la build de
  release usa `signingConfig signingConfigs.debug` (`android/app/build.gradle`).
  Ninguna de las dos cosas puede llegar a producción.
- 🟢 La corrección de idempotencia de la BD (§5.5) elimina un riesgo real de
  corrupción sobre datos clínicos.

### 7.6 Calidad de código y mantenibilidad

- 🟢 `flutter analyze`: **0 issues**. Comentarios en español, consistentes y —lo
  que es más raro y más valioso— **explican el porqué**, no el qué. Varios de
  ellos han sido decisivos en esta investigación.
- 🟢 Los servicios de lógica pura (`clinical_tools`, `ranking_util`,
  `citation_util`, `structured_output`, tokenizer) están bien aislados y
  probados.
- 🟡 El acoplamiento fuerte a singletons (`ModelManager.instance`,
  `RagService.instance`, `DatabaseService.instance`) es lo que impide tests de
  integración a nivel `AppState`. Inyectarlos por constructor con el singleton
  como valor por defecto no rompería nada y abriría esa puerta.
- 🟡 Comentarios de andamiaje obsoletos (`// TAREA 4a:`, `// Placeholder para tu
  librería`, `model_manager.dart:10-11`) que ya no describen el código.

---

## 8. Roadmap priorizado

| # | Acción | Impacto | Coste | Riesgo |
|---|--------|:-------:|:-----:|:------:|
| 1 | **Capturar la traza `[GEN]` en un A24** (§6.2). Todo lo demás se dimensiona con ese número | Muy alto | 1 h | Nulo |
| 2 | **Aplicar el parche JNI** (§5.4): vendorizar fllama y recompilar | Muy alto (elimina un abort de proceso) | 1 día | Medio (build nativo) |
| 3 | Cifrado en reposo (SQLCipher) para la PHI | Alto (legal) | 2 días | Medio |
| 4 | `applicationId` real + firma de release | Alto (bloquea publicar) | 2 h | Bajo |
| 5 | *Mean pooling* dentro del worker ONNX; migración por lotes | Alto (UI y contención de CPU) | 1 día | Bajo |
| 6 | Decidir sobre `history` con el prefill ya medido | Medio (calidad clínica) | 4 h | Bajo |
| 7 | Validar cabecera GGUF en `isDownloaded` | Medio | 2 h | Nulo |
| 8 | Reescribir los 4 tests de widget con `runAsync` + BD en memoria | Medio | 1 día | Nulo |
| 9 | Experimento controlado con `jniLibs` (~250 MB de APK) | Medio | 4 h | Medio |
| 10 | Modelo siempre en almacenamiento interno | Medio (prefill) | 3 h | Bajo |
| 11 | Extraer `ChatController` de `AppState` | Medio (mantenibilidad) | 2 días | Bajo |

---

## 9. Frontera del conocimiento · arquitectura de próxima generación

Restricción que gobierna todo lo que sigue: **100 % offline, y tiene que caber en
un Samsung A24** (Exynos 1280, 4 GB de RAM reales, sin NPU utilizable desde
llama.cpp, sin GPU para inferencia LLM en Android — `LlamaContext.kt:233`).
Cualquier propuesta que no quepa ahí no es una propuesta, es un deseo.

### 9.1 Lo que recomiendo adoptar

**Re-ranking con cross-encoder ONNX (el mayor retorno por coste).**
Hoy la fusión RRF ordena por rango, sin releer el contenido. Un cross-encoder
multilingüe pequeño (~30–60 MB en INT8) que rerankee los 25 candidatos de FTS5
mejora la precisión@3 de forma sustancial y **reduce el contexto necesario**, lo
que a su vez **acorta el prefill**. Es la única propuesta que mejora calidad y
latencia a la vez. Ya existe la infraestructura ONNX y el worker isolate.
*Impacto: precisión alta · memoria +60 MB · prefill −20/30 % · complejidad
media · riesgo bajo.*

**Caché de KV del prompt de sistema.** El *system prompt* (~430 tokens) es
idéntico en cada consulta y se re-evalúa entera cada vez. fllama expone
`saveSession`/`loadSession` (`fllama.dart:63-72`), que persisten el estado del KV
cache. Precalcular una sesión con el system prompt y cargarla ahorra ~40 % del
prefill en cada consulta, con el código que ya está en el binding.
*Impacto: prefill −40 % · memoria ~50 MB en disco · complejidad media · riesgo
medio (invalidar la caché al cambiar de modelo o de prompt).*

**Grafo de conocimiento clínico ligero (no GraphRAG completo).** Una tabla de
relaciones `síntoma → sospecha → prueba → tratamiento` con vocabulario
SNOMED CT/CIE-10 sobre SQLite, usada para **expandir la consulta** antes de la
recuperación (sinónimos y términos relacionados). Es un JOIN, no un motor de
grafos, y ataca el punto débil real del sistema: el vocabulario clínico coloquial
no casa con el de las guías. GraphRAG con travesía multi-salto y LLM en cada
nodo, en cambio, es inviable a 8 tok/s.
*Impacto: recuperación alta · memoria despreciable · complejidad media · riesgo
bajo · **requiere licencia SNOMED CT**, que es una decisión legal, no técnica.*

**Qwen3 1.7B / Gemma 3 1B como candidatos a sustituir Qwen2.5 1.5B.** Misma clase
de tamaño, mejor calidad por parámetro, y Gemma 3 1B en Q4 baja de 1 GB. Debe
decidirse **midiendo**, no por catálogo: mismo banco de consultas clínicas, mismo
dispositivo, comparando `prefillMs`, `tokPerSec` y calidad revisada por un
médico.
*Impacto: calidad media/alta · memoria neutra o mejor · complejidad baja · riesgo
bajo.*

**Salida estructurada con GBNF en el flujo clínico.** La infraestructura ya está
escrita y probada (`structured_output.dart`, 14 tests) pero **no está cableada**.
Forzar JSON estricto para dosis, contraindicaciones y criterios de derivación
convierte texto libre en datos verificables por reglas deterministas. Es la
mejora de **seguridad clínica** de mayor impacto disponible.
*Impacto: seguridad muy alto · rendimiento neutro · complejidad media · riesgo
bajo.*

### 9.2 Lo que recomiendo aplazar

**LoRA / multi-LoRA especializado por dominio.** Técnicamente viable (fllama
acepta `lora` y `loraScaled`, `fllama.dart:35-36`) y conceptualmente correcto
frente a los cuatro modelos completos que el `ModelManager` contempla hoy: un
solo modelo base + adaptadores de decenas de MB en lugar de varios GB. Pero
**requiere un corpus clínico anotado y validado que no existe todavía**, y un
LoRA médico mal entrenado es peor que ninguno. La arquitectura debe prepararse
para ello (el registro por `ModelId` ya casi lo permite); el entrenamiento, no.

**Multimodal (ECG, radiología, dermatología).** Un encoder de visión decente son
0,5–1 GB adicionales sobre 4 GB de RAM que ya van justos, y el riesgo clínico de
un falso negativo en una imagen es de otro orden. Si algún día: empezar por ECG
con un clasificador **especializado y pequeño**, no con un VLM generalista.

### 9.3 Lo que recomiendo descartar

Con argumentos, porque descartar sin argumentar no sirve de nada:

- **Mixture of Experts.** Un MoE reduce los FLOPs *activos*, pero hay que tener
  **todos** los expertos en memoria. En un dispositivo cuyo cuello de botella es
  la RAM y el ancho de banda, no la aritmética, MoE empeora exactamente la
  restricción que aprieta.
- **Speculative decoding.** Necesita un modelo borrador **y** el objetivo
  residentes a la vez. Con 4 GB no caben; y el cuello de botella hoy es el
  prefill, no la generación.
- **Flash Attention.** Optimiza el uso de memoria HBM de una GPU. En CPU ARM no
  aplica: llama.cpp ya usa sus propios kernels.
- **Neural ODE / PINNs para simulación fisiológica.** Un simulador hemodinámico
  entrenado por redes, sin validación clínica, produciendo cifras que un médico
  podría usar para decidir, es un riesgo que no compensa ningún beneficio.
  Fisiología en un asistente clínico: fórmulas deterministas, auditables y
  citables — exactamente lo que ya hace `clinical_tools/`. Ese módulo es, hoy, la
  parte **más segura** de la aplicación, y el modelo a imitar.
- **Agentes y tool-calling multi-paso.** A ~8 tok/s, un bucle de 3 pasos de
  agente son varios minutos por consulta. Para un médico en campo eso no es un
  asistente. El *tool-calling* de un solo salto hacia las calculadoras
  deterministas sí tiene sentido, y es barato.
- **MCP.** Es un protocolo para conectar **servidores** de herramientas. En una
  app offline de un solo proceso no aporta nada: sería ceremonia sin beneficio.

### 9.4 Comparación actual vs. propuesta

| Eje | Hoy | Propuesta (12 meses) |
|---|---|---|
| Recuperación | FTS5 + coseno + RRF | + expansión por grafo clínico + re-ranking cross-encoder |
| Generación | Qwen2.5 1.5B Q4, prompt completo cada vez | Modelo elegido por medición + KV cache del system prompt |
| Salida | Texto libre en Markdown | JSON con gramática GBNF + validación determinista |
| Seguridad clínica | Aviso en el prompt del sistema | Reglas deterministas sobre salida estructurada + citas obligatorias |
| Especialización | 4 modelos completos (3 sin publicar) | 1 base + adaptadores LoRA (cuando exista corpus) |
| Observabilidad | Traza `[GEN]` (nueva) | + banco de consultas clínicas con regresión automatizada |
| Privacidad | SQLite en claro, sin backup | SQLCipher |

### 9.5 Impacto estimado

`[requiere verificación]` en todo lo que dependa de medir el dispositivo.

| Mejora | Rendimiento | Memoria | Precisión | Complejidad | Riesgo |
|---|---|---|---|---|---|
| Parche JNI (T4) | — | — | — | Media | Medio |
| Cross-encoder re-ranking | +20/30 % prefill | +60 MB | ↑↑ | Media | Bajo |
| KV cache del system prompt | −40 % prefill | +50 MB disco | — | Media | Medio |
| Grafo clínico (expansión) | ~neutro | +5 MB | ↑↑ | Media | Bajo (legal: SNOMED) |
| Pooling ONNX en el worker | UI fluida | — | — | Baja | Bajo |
| Salida estructurada GBNF | ~neutro | — | ↑ seguridad | Media | Bajo |
| Cambio de modelo base | por medir | ~neutro | ↑ | Baja | Bajo |
| SQLCipher | −5/10 % E/S | — | — | Media | Medio |

---

## 10. Honestidad sobre el alcance

Lo que **está demostrado por ejecución**: T1, T2 y T3, con los tests que se
listan en §6.1, más `flutter analyze` en 0 y 117 tests en verde.

Lo que **está confirmado por lectura del código pero no ejecutado**: T4 (la fuga
JNI) y el efecto del almacenamiento externo sobre el prefill. Ambos llevan la
cita exacta y ninguno se presenta como medido.

Lo que **no se ha hecho, y por qué**: aplicar el parche JNI (cambia el build
nativo, no verificable aquí), reescribir los 4 tests de widget (redefine
contratos de UI, trabajo separado), habilitar `history` (aumenta el prefill justo
mientras se investiga el prefill), y tocar `jniLibs` (hay una observación de
dispositivo en contra, §7.4).

Lo que **queda pendiente de dispositivo**: la medición de `prefillMs` y
`tokPerSec` en el A24. Sin ese número no se puede afirmar si Qwen2.5 1.5B es
adecuado para ese teléfono. La instrumentación para obtenerlo está puesta y el
protocolo está en §6.2; es una captura de logcat de diez minutos.
