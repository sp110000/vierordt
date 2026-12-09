# 17 · Plan de refactorización y evolución a dropGGUF

> **Estado: fases 0 y 1 ejecutadas y verificadas.** Este documento nació como
> diseño previo, escrito sin toolchain; hoy el SDK está instalado (§7 Q1) y las
> fases 0 y 1 están implementadas, con la verificación en navegador en §4.7.
>
> El diagnóstico original se **conserva** —incluido un análisis que resultó
> erróneo y causó una regresión (§4.5)— porque explica por qué el código es como
> es. Lo que cambió de estado está marcado en su apartado. Criterio de confianza
> igual que `docs/09-known-issues.md`.

Este documento responde a la *Instrucción final* de la especificación maestra:
(1) análisis de acoplamiento, (2) diseño de interfaces y estrategia de migración
por fases, (3) puntos que necesitan decisión antes de tocar código.

---

## 0 · Resumen ejecutivo

El repositorio está **más avanzado** de lo que sugiere la especificación: el
puerto a Flutter Web ya existe (commit `b34aa15`), con abstracciones por
plataforma para el motor de inferencia, el almacén de modelos, los embeddings, la
base de datos, la importación de documentos y la exportación. La costura correcta
ya está puesta.

Lo que **no** funciona es la implementación web concreta detrás de esa costura, y
sí se ha podido verificar sin navegador leyendo el código de wllama 3.5.1
vendorizado:

1. **La inferencia en web no puede cargar ningún modelo hoy.** El puente
   `web/wllama_glue.js` está escrito contra la API de **wllama 2.x**; el paquete
   vendorizado es **3.5.1**, con una API distinta e incompatible en los tres
   puntos que usa el puente (§4.1–4.3). Falla en la construcción del objeto
   `Wllama`, antes de leer un solo byte del modelo.
2. **La ruta de carga de modelos viola el requisito central de la
   especificación.** El flujo actual materializa el `.gguf` completo en memoria
   **tres veces** (§4.4). Con el rango objetivo de 2–8 GB no es lento: es
   imposible.
3. **La capa OPFS que pide la especificación ya existe dentro de wllama 3.5.1**
   (`CacheManager` sobre `OPFSBackend`, con escritura por `ReadableStream`).
   Envolverla es mucho menos código —y mucho más robusto— que reimplementarla
   (§5.3).

Además, la especificación contiene **tres afirmaciones que el código contradice**
(§1) y este entorno **no tiene toolchain de Flutter** (§2), lo que impide el
"compilar al final de cada fase" que la propia especificación exige. Ambas cosas
necesitan decisión del usuario antes de empezar.

---

## 1 · Correcciones factuales a la especificación

La especificación pide "basar toda afirmación en el código". Estas tres no se
sostienen, y cada una cambia el trabajo a realizar.

### 1.1 El estado NO se gestiona con Riverpod, sino con `provider`

> «Mantener la Clean Architecture, SOLID, separación por capas y el manejo de
> estado actual **con Riverpod**.»

- `pubspec.yaml:12` — `provider: ^6.1.2`. No hay ninguna dependencia de
  `flutter_riverpod` / `riverpod`.
- `lib/main.dart:171-188` — `FutureProvider<DatabaseService>` +
  `ChangeNotifierProvider` (ambos del paquete `provider`).
- `lib/app_state.dart:28` — `class AppState extends ChangeNotifier`.
- Las pantallas usan `context.watch` / `context.read` / `Selector` de `provider`
  (p. ej. `lib/screens/chat_screen.dart:174`, `main.dart:199`).

«Mantener el estado actual» y «con Riverpod» son objetivos incompatibles.

**Recomendación: mantener `provider`.** Migrar a Riverpod obligaría a reescribir
las ~8 pantallas y `AppState` sin cambiar **nada** que el usuario perciba, en
mitad de una refactorización que sí tiene valor de producto. Contradice el
principio explícito del propio documento de filosofía: *«si existen dos
soluciones técnicamente equivalentes, elegir siempre la más simple»* y *«no
introducir patrones… únicamente por elegancia técnica»*. Si se quiere Riverpod de
todas formas, debe ser una fase 5 aislada, después de que el producto funcione, y
no mezclada con las fases 1–4.

### 1.2 El proyecto NO es Clean Architecture

No existen capas de dominio, entidades, casos de uso ni repositorios. La
estructura real (`lib/`) es de tres niveles:

```
screens/ · widgets/     UI (Material, Provider)
app_state.dart          ChangeNotifier único (641 líneas) con la orquestación
services/               singletons (static final instance) + abstracciones por plataforma
models/                 DTOs planos (Conversation, ChatMessage, KnowledgeChunk…)
```

Es una arquitectura por capas con servicios singleton, perfectamente razonable
para esta app, pero **no** Clean Architecture. «Mantener la Clean Architecture» no
es literalmente ejecutable. Lo que sí se puede comprometer, y es lo que este plan
asume: **conservar la separación por capas existente y no degradarla**, en
particular la costura de imports condicionales por plataforma, que es la pieza
mejor diseñada del repositorio.

### 1.3 «Cero código desechable» choca con el rebranding del dominio clínico

La app actual no es un cliente GGUF genérico con una piel médica: la lógica
clínica está **incrustada en el núcleo**.

| Pieza | Ubicación | Naturaleza |
|---|---|---|
| Prompt de sistema clínico (fijo) | `lib/services/llm_engine.dart:22-40` | médica |
| Enum de modelos por rol clínico | `lib/services/model_manager.dart:20` | médica |
| Clasificador de intención por palabras clave | `lib/services/intent_classifier.dart` | médica |
| Motor heurístico de respaldo (malaria, sepsis, dengue, parto…) | `lib/services/llm_engine.dart:222-351` | médica |
| Calculadoras clínicas (Glasgow, CURB-65, dosis, goteo IV) | `lib/services/clinical_tools/`, `lib/screens/tools/` | médica |
| Auditoría médica (PHI) | `lib/app_state.dart:539-559`, tabla `AuditLogs` | médica |
| Guía médica semilla + documentos `internal://` | `lib/services/database_service.dart` | médica |

`dropGGUF.com` —«plataforma universal de IA local»— no tiene uso para ninguna de
ellas. Y `CLAUDE.md` prohíbe explícitamente tocar los textos médicos y la guía
semilla sin instrucción del usuario, mientras que el prompt de sistema fijo es
**incompatible** con ejecutar un modelo GGUF arbitrario (un Qwen genérico
respondiendo como «asistente médico clínico rural de Colombia» a «resume este
contrato» es un fallo de producto).

Esto no se resuelve solo; es la **decisión Q3** de §7.

---

## 2 · Bloqueo de entorno: no hay toolchain de Flutter

> **Resuelto.** Se instaló Flutter 3.38.10 en `/opt/flutter` (decisión Q1), así
> que `analyze`, `dart test` y los builds de web y escritorio **sí** se ejecutan.
> Se conserva el apartado porque su advertencia se cumplió: escribir código web
> sin poder ejecutarlo produjo el motor roto de §4.1–4.3 — y verificar **solo en
> release** dejó pasar la regresión de §4.5. Sigue sin haber SDK de Android.

```
$ which flutter dart      → (vacío)
$ flutter --version       → command not found
```

No hay Flutter ni Dart en este contenedor, ni SDK en `/opt` o `/usr/local`. Por
tanto **no puedo ejecutar** `flutter analyze`, `flutter build web`,
`flutter test`, `dart test` ni `dart run build_runner`. La especificación exige
«mantener la aplicación compilando al final de cada fase y verificar la
compatibilidad con Flutter Web, Android y Desktop antes de avanzar»: en este
entorno **eso no es verificable**.

Esto no es teórico. `docs/16-motor-web-wllama.md` ya se escribió así
—declarándolo honestamente— y el resultado es el motor web roto que documenta §4:
un puente contra la versión equivocada de la API que nadie pudo ejecutar. Repetir
el mismo procedimiento produciría el mismo tipo de defecto.

Lo que **sí** puedo verificar sin toolchain, y he usado para este análisis:

- lectura del código Dart y de los contratos entre capas;
- **el lado JS contra el código fuente real de la dependencia vendorizada**
  (`node_modules/@wllama/wllama/{src,esm}` 3.5.1) — así se encontró §4;
- coherencia de `pubspec.yaml` / `pubspec.lock` / assets;
- lógica pura por revisión (tokenizer, RRF, chunking…).

Ver decisión **Q1** en §7.

---

## 3 · Análisis de acoplamiento

### 3.1 Lo que ya está bien: la costura por plataforma

Seis subsistemas usan el mismo patrón —interfaz Dart puro + `export … if
(dart.library.js_interop)`— y es el patrón correcto (`kIsWeb` no serviría: es una
constante de *runtime*, obligaría a que ambas ramas compilaran en las dos
plataformas, y `fllama`/`onnxruntime` no compilan a web):

| Subsistema | Interfaz | Nativo | Web | Estado web |
|---|---|---|---|---|
| Inferencia | `services/generation_coordinator.dart` (`InferenceEngine`) | `FllamaEngine` | `WebLlamaEngine` | **roto** (§4.1–4.3) |
| Almacén de modelos | `services/storage/model_store.dart` | `IoModelStore` | `WebModelStore` | **esqueleto** (`locate` lanza) |
| Embeddings | `services/embedding/embedder.dart` | `NativeEmbedder` (ONNX) | `WebEmbedder` | `isAvailable=false` → RAG léxico |
| Base de datos | `services/database/connection/` | FFI `sqlite3` | `WasmDatabase` | plausible (assets presentes) |
| Importación docs | `services/import/document_importer.dart` | OCR + disco | bytes + syncfusion | funcional (sin OCR) |
| Exportación | `services/conversation_exporter*.dart` | fichero | no soportado | declarado |

**Esta costura se conserva íntegra.** Todo el trabajo web de las fases 1–2 entra
por la rama `_web` de estas interfaces; ninguna pantalla necesita saber en qué
plataforma corre. Es el activo más valioso del repositorio y el plan se apoya en
él en lugar de reemplazarlo.

### 3.2 Puntos de fricción reales (ordenados por coste)

**F-A · `ModelId` es un enum cerrado de roles clínicos.**
`lib/services/model_manager.dart:20` —
`enum ModelId { general, diagnostico, tratamiento, protocolo }`. Un modelo que el
usuario suelta en el navegador **no tiene sitio en ese enum**: no hay valor que
lo represente, y `_defaultModels` (`model_manager.dart:95-138`) es un mapa
`const` indexado por él. Es el bloqueo estructural nº 1 para el `ModelRegistry`.

Buena noticia: el acoplamiento es **menor de lo esperado** — `ModelId` aparece en
solo 4 ficheros de `lib/` (`model_manager.dart`, `llm_engine.dart`,
`app_state.dart`, `chat_screen.dart`), 23 usos en total. La sustitución es
abordable en una fase.

**F-B · `LLMEngine` es una clase `static` con tres responsabilidades fundidas.**
`lib/services/llm_engine.dart` mezcla, sin poder inyectarse ni testearse:
el enrutado intención→modelo (`_intentToModelId`, :184-196), la plantilla de chat
**ChatML de Qwen fija** (:96-98), el prompt de sistema clínico fijo (:22-40) y el
presupuesto de contexto RAG (:141). Es exactamente el lugar donde debe vivir el
`ModelRouter`, y hoy es un `static` — hay que convertirlo en instancia.

La plantilla fija es un defecto de producto en cuanto el usuario aporta el
modelo: un GGUF de Llama 3 o Mistral con etiquetas `<|im_start|>` de Qwen produce
salida degradada. wllama 3.5.1 expone `getChatTemplate()` (plantilla Jinja del
propio GGUF) y `createChatCompletion()`, que resuelve esto correctamente
(§5.4).

**F-C · `AppState` es un objeto-dios de 641 líneas.**
`lib/app_state.dart` reúne conversaciones, documentos, mensajes, streaming,
importación, exportación, favoritos, intención y selección de modelo. Las fases 1
y 3 quieren añadirle cosas (drag & drop de modelos, fuentes por conversación).
Sin dividirlo antes, cada fase lo empeora. División propuesta en §5.5 —
incremental, sin tocar las pantallas de golpe.

**F-D · `contextId` tipado `double` en toda la cadena.**
`InferenceEngine.loadContext → double?`, `_contexts: Map<ModelId, double>`,
`GenerationCoordinator` indexado por `double`, `generateStream({dynamic
contextId})` con `(contextId as num).toDouble()`
(`model_manager.dart:598-609`). Es una fuga del tipo del handle FFI de `fllama`
hacia una interfaz que pretende ser neutral; wllama tiene que inventarse un
`1.0` sintético (`web_llama_engine.dart:70`).

**Decisión: no tocarlo en las fases 1–3.** El `double` es *real* en el lado
nativo (el `EventChannel` entrega ese `contextId` y `TokenBus` demultiplexa por
él — es la corrección T1, la única parte del pipeline de generación verificada en
dispositivo). Envolverlo en un `ContextHandle` opaco sería abstracción por
elegancia, tocando lo único que se sabe que funciona. Se registra como **deuda
aceptada** (§8), no como tarea.

**F-E · Rebranding: `name: vierordt` es el nombre del paquete Dart.**
`pubspec.yaml:1`. Cambiarlo invalida los 28 imports `package:vierordt/...`
(1 fichero en `lib/` — `screens/model_management_screen.dart` — y 19 de `test/`).
Mecánico pero hay que hacerlo de una vez. Además: `web/index.html` (`<title>`,
`apple-mobile-web-app-title`, `meta description` = «A new Flutter project»),
`web/manifest.json` (`name`, `short_name`, `description`, `theme_color` =
`#0175C2`, el azul por defecto de Flutter), `VierordtApp` y `title: 'Vierordt'`
(`main.dart:140,181`), `AppColors` (`app_colors.dart`, paleta *teal*), el saludo
«Hola Santiago, soy Vierordt» (`chat_screen.dart:375`) y el nombre de la BD
`vierordt_v2` (`connection_web.dart:33`).

⚠️ El nombre de la BD web **no debe cambiarse a la ligera**: renombrarlo hace
inaccesible la base OPFS/IndexedDB existente de cualquier usuario. Se mantiene
`vierordt_v2` (es un identificador interno, invisible) o se migra
explícitamente. Se conserva.

**F-F · Orientación forzada a retrato.**
`main.dart:45-48` — `setPreferredOrientations([portraitUp, portraitDown])`. Para
un producto SaaS de escritorio/web es un defecto. Debe limitarse a Android/iOS.

**F-G · Higiene del repositorio.**
`node_modules/` está **versionado** (90 ficheros en `git ls-files`, 18 MB) y en
la raíz hay artefactos de compilación versionados (`out.js`, `out.js.deps`,
`out.js.map` — el compilado que se copió a `web/drift_worker.js`). Ninguno
debería estar en el árbol. Tarea de la fase 0.

---

## 4 · Defectos verificados en la ruta web actual

> **Actualización: los cuatro defectos de §4.1–4.4 están CORREGIDOS y la
> corrección está verificada en Chromium.** Se conserva el diagnóstico porque
> explica por qué el código es como es. Resultados de la ejecución en §4.7; dos
> defectos nuevos que solo aparecieron al ejecutar, en §4.8 y §4.9.

Diagnóstico original, obtenido **leyendo el código fuente de wllama 3.5.1
vendorizado**. El paquete vendorizado en `web/wllama/esm/index.js` es idéntico
byte a byte a `node_modules/@wllama/wllama/esm/index.js` (`diff -q`), y
`package.json` fija `@wllama/wllama: ^3.5.1`.

### 4.1 `CONFIG_PATHS` no tiene la clave `default` → falla al cargar

`web/wllama_glue.js:30-33` declara:

```js
const CONFIG_PATHS = {
  'single-thread/wllama.wasm': './wllama/esm/single-thread/wllama.wasm',
  'multi-thread/wllama.wasm': './wllama/esm/multi-thread/wllama.wasm',
};
```

Contra wllama 3.5.1:

- Esas dos claves están marcadas **deprecadas** en favor de `default`
  (`src/wllama.ts:95-96`), y `loadModel` lanza si falta `default`:
  `src/wllama.ts:471-476` → `WllamaError('"default" is missing from pathConfig')`.
  Mismo control en `src/wllama.ts:892`.
- **Esas rutas no existen.** El único `.wasm` vendorizado es
  `web/wllama/esm/wasm/wllama.wasm` (7,3 MB); no hay directorios
  `single-thread/` ni `multi-thread/`. El README del propio paquete documenta
  `{ default: './esm/wasm/wllama.wasm' }`.

**Consecuencia: la carga de modelo en web falla siempre**, en la primera línea
útil, con un error de wllama y no del modelo. Corrección: clave única
`default: './wllama/esm/wasm/wllama.wasm'`.

### 4.2 `createCompletion` usa la firma de wllama 2.x

`web/wllama_glue.js:78-102` llama `wllama.createCompletion(prompt, { nPredict,
sampling: {temp, penalty_repeat, penalty_last_n}, onNewToken })` — **dos
argumentos**.

En 3.5.1 la API es compatible con OpenAI y toma **un solo objeto**
(`esm/wllama.d.ts:346-352`):

```ts
createCompletion(options: RawCompletionParams & { stream?: false }): Promise<RawCompletionResponse>;
createCompletion(options: RawCompletionParams & StreamParams<RawCompletionChunk>): Promise<void>;
```

con `RawCompletionParams` (`esm/types/oai-compat.d.ts:183-202`):
`{ prompt, stream?, abortSignal?, max_tokens?, temperature?, top_p?, stop?, … }
& SamplingParams`, y el streaming por `StreamParams` (`esm/types/types.d.ts:103-106`):
`{ stream: true, onData: (chunk) => void }`.

No existen `nPredict`, `sampling` ni `onNewToken`. Además el puente
depende de detalles que en 3.5.1 son innecesarios:

- **Parada:** `wllama_glue.js:36,94-100` escanea el texto acumulado buscando
  `<|im_end|>` y confía en que devolver `false` desde `onNewToken` detenga la
  generación. 3.5.1 acepta `stop: string | string[]` nativo — el hack se elimina.
- **Recorte del resultado:** `wllama_glue.js:104-110` recorta la cola por
  secuencia de parada. Innecesario con `stop` nativo.

### 4.3 `stop()` es un no-op pese a haber cancelación real

`web/wllama_glue.js:114-118` deja `stop()` vacío («wllama no siempre expone un
abort directo»). En 3.5.1 sí: `RawCompletionParams.abortSignal?: AbortSignal`
(`esm/types/oai-compat.d.ts:187`). Con un `AbortController` por generación,
`InferenceEngine.stop(contextId)` se implementa de verdad. Hoy, cancelar en la UI
(salir del chat, `chat_screen.dart:45`) **no detiene el cómputo WASM**: sigue
quemando CPU hasta agotar `max_tokens`.

### 4.4 La carga del modelo materializa el fichero completo en RAM tres veces

Éste es el defecto que la especificación prohíbe de forma explícita
(«queda **estrictamente prohibido** utilizar `readAsBytes()` o volcar archivos
completos a la memoria RAM de JS/Dart»). Cadena actual:

| Paso | Código | Ubicación | Coste |
|---|---|---|---|
| 1 | `FilePicker.pickFiles(..., withData: true)` | `lib/app_state.dart:266-270` | **copia 1** — todo el GGUF en el heap de Dart (`Uint8List`) |
| 2 | `bytes.toJS` | `lib/services/engine/web_llama_engine.dart:100` | **copia 2** — a un `JSUint8Array` |
| 3 | `new Blob([bytes])` | `web/wllama_glue.js:63` | **copia 3** — buffer del `Blob` |

Para el rango objetivo (2–8 GB) se piden del orden de **3× el tamaño del
modelo** en asignaciones simultáneas, en una pestaña cuyo techo práctico de
`ArrayBuffer` está en torno a 2–4 GB. No es una cuestión de rendimiento: **no
puede funcionar** para el caso de uso declarado. `dart:js_interop` no ofrece una
vista *zero-copy* de `Uint8List` (`toJS` copia).

Lo mismo aplica al selector de PDF (`document_importer_web.dart:27-31`,
`withData: true`), aunque ahí el tamaño típico lo hace tolerable.

### 4.5 COOP/COEP y el CDN de pdf.js son mutuamente excluyentes

> ⚠️ **Este apartado contenía un análisis ERRÓNEO que causó una regresión.** Se
> conserva el error, marcado, porque la corrección es la parte instructiva. La
> conclusión correcta está en §4.5.1.

`web/index.html:34-44` carga `pdfjs-dist` desde `cdn.jsdelivr.net`. Dos problemas
reales, y estos siguen siendo ciertos:

1. Viola el «sin dependencias cloud / offline por diseño» del proyecto.
2. Es **incompatible** con `Cross-Origin-Embedder-Policy: require-corp`, que la
   fase 1 debe activar: un script de otro origen sin cabecera CORP queda
   bloqueado.

~~Verificado que **es código muerto**: ningún fichero Dart usa pdf.js. […] Son
restos de `flutter create` y de la documentación de `pdfx`. **Se eliminan**:
desbloquea COEP sin perder nada.~~ ← **FALSO.**

### 4.5.1 Por qué era falso · pdf.js es obligatorio aunque no se use

Dos afirmaciones del análisis anterior eran incorrectas:

**«Son restos de `flutter create`.»** No: los inyecta la herramienta del propio
paquete, `flutter pub run pdfx:install_web`, cuyo `bin/install_web.dart` contiene
literalmente esas etiquetas apuntando a `cdn.jsdelivr.net`.

**«Es código muerto.»** Lo era en la ruta de **datos** —eso sí se comprobó bien:
`WebPdfRasterizer.isSupported => false` y la extracción de texto la hace
syncfusion— pero **no en la de arranque**. `pdfx` declara un **plugin de web** en
su `pubspec.yaml`:

```yaml
platforms:
  web:
    pluginClass: PdfxPlugin
    fileName: src/renderer/web/pdfx_plugin.dart
```

Flutter genera entonces un registrante de plugins que llama a
`PdfxPlugin.registerWith(registrar)` **al arrancar la app**. Comprobado en el
fichero generado (`.dart_tool/.../web_plugin_registrant.dart`). La registración la
decide la **dependencia del pubspec**, no nuestros imports: da igual que ningún
`.dart` nuestro toque pdfx en web.

Y `registerWith` construye `PdfxWeb()`, cuyo constructor hace
(`pdfx/src/renderer/web/platform.dart:28-31`):

```dart
assert(checkPdfjsLibInstallation(),
    'pdf.js not added in web/index.html. Run «flutter pub run pdfx:install_web»…');
```

con `checkPdfjsLibInstallation() => _pdfjsLib != null`, es decir
`globalThis.pdfjsLib` (`pdfjs.dart:25-28`) — precisamente lo que definían las
etiquetas retiradas.

**Por qué la fase 1 lo dio por bueno:** `assert` se ejecuta en **debug** y Dart lo
**elimina en release**. Toda la verificación de §4.7 se hizo con
`flutter build web --release`, donde el assert no existe. `flutter run -d chrome`
es debug, y ahí la app **no arranca**: el assert falla antes de montar el primer
widget. Reproducido con `flutter build web --debug`:

```
Assertion failed: "pdf.js not added in web/index.html. Run «flutter pub run
pdfx:install_web» or add script manually"
```

Es una lección de método, no solo un bug: **verificar solo en release deja ciego a
todo lo que dependa de `assert`.**

**Corrección aplicada.** pdf.js se **vendoriza** en `web/pdfjs/` (pdfjs-dist
**4.6.82**, la versión que pdfx 2.9.2 espera y verifica) y `web/index.html` lo
carga con rutas relativas. Así la precondición del plugin es genuinamente cierta,
sin CDN y sin romper COEP ni el diseño offline. Detalle y procedimiento de
actualización en `web/pdfjs/README.md`.

Dos detalles que solo aparecieron al ejecutar:

- **`pdfRenderOptions` hay que asignarlo a `globalThis`, no con `var`.** Dentro de
  un `<script type="module">` el ámbito es el del módulo, así que un `var` no crea
  la propiedad global. La plantilla de `pdfx:install_web` usa `var` y **tiene ese
  mismo defecto**: comprobado, deja `globalThis.pdfRenderOptions` en `undefined`.
- **Y asignarlo importa**, porque si falta, pdfx cae en
  `Constants.defaultPdfjsRenderOptions`, que apunta los cMaps a
  `cdn.jsdelivr.net` (`constants.dart:5`) y reintroduce el CDN por la puerta de
  atrás. Ahora apunta a `pdfjs/cmaps/`.

Verificado tras la corrección, en **debug y en release**: `globalThis.pdfjsLib`
presente, la app monta, `crossOriginIsolated` sigue `true`, **cero peticiones a
otros orígenes**, y el worker de pdf.js (1,4 MB) **no** se descarga en el arranque
porque es perezoso. La importación de PDF en web sigue funcionando extremo a
extremo (extracción → fragmentación → indexado en SQLite/WASM → visible en
«Fuentes»).

### 4.6 Hallazgo que *de-riesga* el despliegue: wllama 3.x degrada a un hilo

`docs/16` y la especificación dan por necesario SharedArrayBuffer (y por tanto
COOP/COEP) para la web. En 3.5.1 **no es un requisito duro**: hay un único `.wasm`
unificado y la decisión es en *runtime*
(`src/wllama.ts:481-486`, `src/utils.ts:217-224`):

```ts
const supportMultiThread = await isSupportMultiThread();   // sonda SharedArrayBuffer
this.useMultiThread = supportMultiThread && nbThreads > 1;
// → ProxyToWorker(..., this.useMultiThread ? nbThreads : 0)   // 0 = pthread desactivado
```

Sin aislamiento *cross-origin*, wllama cae a **un hilo** en lugar de fallar.
Consecuencia práctica, importante para el objetivo de negocio:

- **Cloudflare Pages** permite cabeceras propias (`_headers`) → COOP/COEP →
  multihilo.
- **GitHub Pages** *no permite* cabeceras personalizadas → un hilo (lento pero
  **funcional**), o el truco del *service worker* (`coi-serviceworker`) para
  simular el aislamiento.

Es decir: la fase 1 puede desplegarse en ambos destinos, con rendimiento distinto
y **sin** que GitHub Pages sea un bloqueo. Conviene además no fijar `n_threads`
en web, para que wllama use su heurística (`hardwareConcurrency / 2`,
`src/wllama.ts:483`).

### 4.7 Verificación en navegador real (Chromium)

Con el SDK instalado (§7 Q1) se sirvió `build/web` con las cabeceras COOP/COEP de
producción y se ejercitó con Chromium. Resultados, que convierten esta pieza de
«hipótesis» a **confirmado por ejecución**:

| Comprobación | Resultado |
|---|---|
| `crossOriginIsolated` / `SharedArrayBuffer` | `true` / disponible → multihilo activo |
| `globalThis.dropGguf` | presente, 10 métodos |
| `new Wllama({default: …})` | construye (con el `pathConfig` anterior lanzaba) |
| `listStored()` sobre OPFS vacío | `[]`, sin lanzar |
| Flutter monta y pinta | `flutter-view` + `flt-glass-pane`, WebGL activo |
| `.wasm` servido | `application/wasm` |
| Peticiones a otros orígenes | **ninguna** |

**Importación por streaming**, con un fichero de 300 MB:

- 6,6 s, 171 llamadas de progreso, la última exactamente `314572800`;
- **crecimiento del heap de JS: 20 MB.** Es la prueba de que §4.4 está corregido:
  la ruta anterior habría pedido ~900 MB (3 × 300 MB). 20 MB son los búferes
  internos del stream y no crecen con el tamaño del fichero;
- `navigator.storage.estimate()` → 334 MB usados: el fichero está de verdad en
  OPFS.

**Extremo a extremo con un GGUF real** (`stories260K.gguf`, 1,2 MB):

```
importFile → OPFS → load → complete
  cargado: true
  tokens: 24, primeros 3: [",", " there", " was"]      ← streaming token a token
  texto: ", there was a little girl named Lily. She loved to play outside…"
  117 ms

stop() a mitad de una generación de 400 tokens
  116 tokens al abortar → 117 finales, resuelto 14 ms después
  se detuvo muy por debajo del tope                     ← el aborto es real

tras recargar la página
  listStored() encuentra el modelo en OPFS → load → 8 tokens generados
                                                        ← auto-detección OK
```

Cero errores de página en todo el recorrido.

### 4.8 Defecto NUEVO · el renderizador se descargaba de un CDN

Solo visible al ejecutar. El build por defecto de Flutter web carga **CanvasKit**
—el propio renderizador— de `https://www.gstatic.com`, y la fuente **Roboto** de
`https://fonts.gstatic.com`. Es el mismo problema que las etiquetas de pdf.js
(§4.5), pero en el camino crítico:

- Sin CanvasKit, **la app no pinta nada**:
  `TypeError: Failed to fetch dynamically imported module: …/canvaskit.js`.
- Sin Roboto, CanvasKit no tiene con qué rasterizar glifos y pinta la interfaz
  **entera sin texto**: solo iconos y rectángulos de color. Comprobado por
  captura de pantalla.

Ambas peticiones fallan si el usuario está sin conexión o si `COEP: require-corp`
bloquea un subrecurso de otro origen sin cabecera CORP — es decir, justo en la
configuración que la fase 1 necesita. Y contradicen el diseño offline del
proyecto.

Corregido:
- `--no-web-resources-cdn` usa la copia local de CanvasKit que `flutter build` ya
  deja en `build/web/canvaskit/`. Al ser un flag, se olvida: por eso existe
  `scripts/build_web.sh`, que además verifica que estén todos los assets.
- Roboto se **empaqueta** (`assets/fonts/`, Apache-2.0, tomada del propio SDK) y
  se declara en `pubspec.yaml`.

Tras la corrección: **ninguna** petición a otro origen en el arranque.

### 4.9 Defecto NUEVO · wllama acepta un GGUF inválido sin rechazar

También solo visible al ejecutar, y es un defecto de wllama del que hay que
defenderse. Con un fichero de bytes aleatorios, llama.cpp registra en consola:

```
gguf_init_from_reader: invalid magic characters: '?TL?', expected 'GGUF'
llama_model_load: error loading model
common_init_from_params: failed to load model
```

…pero `loadModel()` **resuelve** y `isModelLoaded()` devuelve `true`. El fallo
aparece más tarde, en la primera generación, como
`RangeError: Invalid typed array length: 1163217991` (basura interpretada como
longitud). Para el usuario: suelta un fichero corrupto, la app dice «Modelo
cargado. Ya puedes chatear.» y luego revienta con un error incomprensible. Y en
el camino se habrían copiado varios GB a OPFS.

Corregido comprobando la firma `GGUF` (4 bytes, lectura gratuita sobre un `Blob`)
**antes** de escribir en OPFS, y de nuevo al cargar desde OPFS —para cubrir lo
escrito por versiones anteriores del puente y las escrituras interrumpidas—. El
mensaje de error dice qué bytes se encontraron y sugiere la causa. Verificado: el
fichero inválido se rechaza sin escribir nada.

---

## 5 · Diseño objetivo

Principio rector, tomado del documento de filosofía: **envolver lo que ya existe
y funciona antes que construir capas nuevas.**

### 5.1 `ModelDescriptor` + `ModelRegistry` (sustituye a `ModelId`)

El enum cerrado se reemplaza por un identificador opaco y un descriptor de datos.
Sin jerarquías ni herencia: son datos.

```dart
// lib/services/models/model_descriptor.dart   (Dart puro, testeable en VM)

/// Identificador opaco y estable de un modelo dentro del registro.
/// Para los modelos semilla es un nombre de rol ('general'); para los que aporta
/// el usuario, la clave del almacén (derivada del nombre + tamaño del fichero).
typedef ModelRef = String;

/// De dónde viene el fichero del modelo. Determina quién sabe abrirlo.
enum ModelOrigin {
  bundled,   // servido junto a la app (web/models/…)
  userLocal, // el usuario lo soltó o lo eligió; vive en OPFS o en disco
  remoteUrl, // descargable (HuggingFace, espejo)
}

/// Plantilla de chat con la que hay que formatear el prompt.
/// `fromGguf` delega en la plantilla Jinja incrustada en el propio GGUF
/// (wllama `getChatTemplate()`); es el valor por defecto para modelos del usuario.
enum ChatTemplate { fromGguf, chatml, llama3, mistral, plain }

class ModelDescriptor {
  final ModelRef ref;
  final String displayName;
  final ModelOrigin origin;

  /// Localizador que entiende el motor de ESTA plataforma: ruta de disco en
  /// nativo, clave OPFS o URL en web. Contrato emparejado por plataforma
  /// (ambos lados los elige el mismo factory), documentado en `ModelStore`.
  final String locator;

  final int sizeBytes;
  final ChatTemplate template;
  final String? sha256;

  /// RAM estimada para cargarlo (pesos + KV cache). La usa el ModelManager para
  /// decidir si hace falta liberar otro modelo antes (RAM safety).
  final int estimatedRamMb;
}
```

`ModelRegistry`: `ChangeNotifier` con `Map<ModelRef, ModelDescriptor>`,
persistido; para web se **reconstruye desde OPFS** al arrancar
(`ModelManager.getModels()` de wllama, §5.3), lo que satisface directamente el
requisito «si ya existía un modelo previamente autorizado, la app debe detectarlo
y cargarlo automáticamente».

Compatibilidad: se conserva un adaptador con las claves `'general'`,
`'diagnostico'`, `'tratamiento'`, `'protocolo'` para que `llm_engine.dart`,
`app_state.dart` y las pantallas de gestión compilen mientras se migran.

### 5.2 Referencia de fichero sin bytes: `ModelFileRef`

Corrección de §4.4. La regla de diseño es: **los bytes del modelo no entran
nunca en el heap de Dart.** Dart maneja solo un *token*.

```dart
// lib/services/storage/model_file_ref.dart

/// Referencia a un fichero elegido por el usuario, SIN sus bytes.
///
/// En web, `token` indexa un objeto `File` retenido en el lado JS (el `File` del
/// evento de drop o del selector); Dart nunca ve el contenido. En nativo,
/// `token` es la ruta del fichero en disco.
class ModelFileRef {
  final String token;
  final String fileName;
  final int sizeBytes;
}

/// Obtiene una [ModelFileRef] por selección o por drag & drop. Implementación
/// por plataforma (misma costura que el resto de `services/`).
abstract class ModelSourcePicker {
  bool get isSupported;

  /// Abre el selector de ficheros nativo del sistema/navegador.
  Future<ModelFileRef?> pick();

  /// Ficheros soltados sobre la ventana. En web lo alimenta el listener JS de
  /// `dragover`/`drop`; en escritorio, el canal de drop de la plataforma.
  Stream<ModelFileRef> get dropped;
}
```

En web el drop se atiende **enteramente en JS** (el glue guarda el `File` en un
registro y emite `{token, name, size}` a Dart). Es deliberado: los paquetes Dart
de drag & drop entregan bytes o `Uint8List`, exactamente lo que hay que evitar.
`file_picker` con `withData: true` desaparece de la ruta de modelos.

### 5.3 Almacenamiento web: envolver el OPFS de wllama, no reimplementarlo

La especificación pide una capa OPFS con escritura por bloques. **Ya está
implementada dentro de wllama 3.5.1**, verificada por lectura:

| Capacidad requerida | API de wllama 3.5.1 | Evidencia |
|---|---|---|
| Escritura por *stream* a OPFS | `CacheManager.write(key, ReadableStream, metadata)` → `OPFSBackend.write` | `esm/cache-manager.d.ts`; `src/cache-manager.ts:114-122` |
| OPFS por defecto | «Manages cached model files… Defaults to OPFS» | `esm/cache-manager.d.ts` |
| Listar lo ya guardado | `ModelManager.getModels()` | `src/model-manager.ts:289-309` |
| Abrir sin copiar a RAM | `Model.open() → Blob[]` → `wllama.loadModel(blobs)` | `esm/model-manager.d.ts`; `esm/wllama.d.ts:313` |
| Descarga con progreso y reanudación | `CacheManager.download(url, {progressCallback, signal})` | `esm/cache-manager.d.ts` |
| Validación de integridad | `Model.validate()` (compara `metadata.originalSize` con el tamaño real) | `src/model-manager.ts:139-156` |

El camino completo del drag & drop es entonces, sin una sola copia íntegra:

```
drop → File (JS)  ──file.stream()──▶  CacheManager.write(key, stream, meta)  ──▶  OPFS
                                                                                    │
arranque: ModelManager.getModels() ──▶ Model.open(): Blob[] ──▶ wllama.loadModel(blobs)
```

`Blob` es un handle perezoso respaldado por OPFS, no un buffer: es la razón por la
que este camino escala a 8 GB y el de §4.4 no.

Un detalle verificado que hay que respetar: `Model.validate()` exige
`metadata.originalSize === file.size` y la identidad del modelo es su
`metadata.originalURL` (`src/model-manager.ts:151, 293-301`). Para un fichero
local se sintetiza un `originalURL` estable (p. ej. `local://<nombre>-<tamaño>`)
y un `etag` propio; así el modelo aparece en `getModels()` y valida, sin que
`refresh()` (que reintentaría una descarga) se invoque jamás sobre él.

`WebModelStore` deja de ser un esqueleto y pasa a ser una fachada Dart sobre esa
superficie JS. `ModelStore` gana dos métodos y documenta el contrato de `locate`
como **emparejado por plataforma**:

```dart
/// Importa un modelo desde [ref] SIN materializar sus bytes (web: `ReadableStream`
/// del `File` a OPFS; nativo: copia por bloques a disco). [onProgress] recibe
/// (bytes escritos, total | null).
Future<ModelDescriptor> importLocal(ModelFileRef ref,
    {void Function(int done, int? total)? onProgress});

/// Modelos ya presentes en el almacén (web: OPFS; nativo: directorio de modelos).
/// Alimenta la auto-detección al arrancar.
Future<List<ModelDescriptor>> listStored();
```

### 5.4 `ModelRouter`: extracción de `LLMEngine`

> **Actualización (bloque B0):** `LLMEngine` ya se extrajo, pero no a
> `ModelRouter`: su lógica vive en el núcleo `packages/vierordt_core`
> (`Asistente`, `Generador`, `PromptBuilder`) detrás de la interfaz
> `MotorTexto`. El `ModelRouter` (elegir entre varios modelos) sigue pendiente
> y encajaría como implementación de `MotorTexto`. Ver `docs/01-architecture.md` § Núcleo.

`LLMEngine` (static) se divide en dos piezas inyectables:

```dart
/// Decide QUÉ modelo atiende una petición y con qué contexto.
/// Entrada: petición + estado del registro + presupuesto de RAM.
/// No formatea prompts y no habla con el motor: solo decide.
abstract class ModelRouter {
  Future<RoutingDecision> route(ChatRequest request);
}

class RoutingDecision {
  final ModelRef model;
  final List<KnowledgeChunk> ragContext; // vacío = conversación sin documentos
  final String reason;                   // trazabilidad y UI ("modo manual")
}
```

- **Modo automático:** el router elige (documentos presentes → RAG; si no,
  conversación directa). **Modo manual:** `ModelRouter` devuelve el override del
  usuario sin deliberar.
- **`PromptBuilder`** se queda con el formateo, y aquí se corrige F-B: para
  `ChatTemplate.fromGguf` no construimos ChatML a mano, se usa
  `wllama.createChatCompletion({messages})`, que aplica la plantilla Jinja del
  propio GGUF (`getChatTemplate()`, `esm/wllama.d.ts:280-290, 333-341`). Es
  menos código y correcto para cualquier modelo, no solo Qwen.
- **RAM safety (*swap* secuencial):** ya existe la maquinaria —
  `unloadModel(force:)`, `releaseAllContexts`, auto-unload por inactividad, no
  interrumpir generaciones en curso (`model_manager.dart:454-473, 547-564,
  613-632`). Falta la **política**: antes de cargar, si
  `estimatedRamMb` del candidato no cabe, liberar el menos usado
  recientemente. Se implementa **sobre** lo existente; no se reescribe.

### 5.5 División de `AppState` (incremental, sin big-bang)

Se extraen colaboradores y `AppState` los delega, conservando su API pública para
que las pantallas no cambien de golpe:

| Nuevo | Responsabilidad | Sale de |
|---|---|---|
| `ChatController` | mensajes, streaming, cancelación, auditoría | `app_state.dart:318-514, 539-584` |
| `LibraryController` | documentos y fuentes por conversación (fase 3) | `app_state.dart:160-255, 617-633` |
| `ModelController` | selección/carga/estado de modelos, drag & drop | `app_state.dart:261-283` |

`AppState` queda como fachada delgada durante la transición y se retira cuando
las pantallas ya lean el controlador que les toca. Ninguna fase «arregla
`AppState`» como objetivo aislado: cada una se lleva su parte.

---

## 6 · Plan de migración por fases

Cada fase termina con: `flutter analyze` limpio fuera de `*.g.dart`, `dart test`
en verde para la lógica pura, y build de web + Android sin regresiones —
**sujeto a la decisión Q1 (§7)**, porque en este entorno no puedo ejecutar
ninguna de las tres cosas.

### Fase 0 · Preparación (nueva; no está en la especificación)

Necesaria porque las fases siguientes se apoyan en ella.

1. Higiene: dejar de versionar `node_modules/` y `out.js*` (F-G).
2. Rebranding mecánico: `pubspec.yaml:1` `name: dropgguf` + los 28 imports
   `package:vierordt/…`; `web/index.html` y `web/manifest.json`;
   `VierordtApp` → `DropGgufApp`. **Se conserva** el nombre de la BD web
   `vierordt_v2` (F-E) para no dejar inaccesibles las bases existentes.
3. Eliminar las etiquetas de pdf.js de `web/index.html` (§4.5, código muerto que
   bloquea COEP).
4. Limitar `setPreferredOrientations` a móvil (F-F).

*Criterio de aceptación:* la app compila y arranca igual que antes; ni una sola
cadena «Vierordt» visible al usuario, salvo el identificador interno de la BD.

### Fase 1 · Núcleo web y despliegue (prioridad alta)

Objetivo mínimo desplegable: entrar, soltar un `.gguf`, conversar.

1. **Reescribir `web/wllama_glue.js` contra la API 3.5.1** (§4.1–4.3):
   `{default: …}`, `createCompletion({prompt, stream:true, onData, max_tokens,
   temperature, stop, abortSignal})`, `stop()` real vía `AbortController`,
   eliminar el escaneo manual de secuencias de parada, `n_threads` a la
   heurística de wllama.
2. **Almacén OPFS** (§5.3): `store.importFromStream`, `listStored`, `open` en el
   glue; `WebModelStore` como fachada. Ninguna copia íntegra en memoria.
3. **Drag & drop y selector sin bytes** (§5.2): `ModelSourcePicker`, drop
   atendido en JS, `ModelFileRef` a Dart. Se retira
   `FilePicker(withData:true)` de la ruta de modelos.
4. **Auto-detección al arrancar**: `listStored()` → cargar el último usado.
5. **Cabeceras y despliegue**: `web/_headers` con COOP/COEP para Cloudflare
   Pages; documentar que GitHub Pages queda en un hilo (§4.6) y cómo activar el
   *shim* de service worker si se quiere multihilo ahí.
6. **UI de la zona de drop** en el chat, con progreso de importación.

*Criterio de aceptación:* soltar un `.gguf` lo importa a OPFS sin picos de memoria
proporcionales al fichero, sobrevive a un refresco de página y responde en
streaming.

**Estado: cumplido y verificado en Chromium** (§4.7): 300 MB importados con 20 MB
de crecimiento del heap, generación token a token con un GGUF real, cancelación
efectiva y auto-detección tras recargar. Lo que queda **sin** verificar es el
extremo superior del rango de tamaños: se probó con 300 MB y con un modelo de
1,2 MB, no con uno de 8 GB. El consumo de memoria de la importación es
independiente del tamaño por construcción (streaming), pero la cuota de OPFS del
navegador y el techo de memoria de WASM al cargar un modelo así **no** están
medidos.

### Fase 2 · Multi-motor y router

1. `ModelDescriptor` + `ModelRegistry`; retirada de `ModelId` con adaptador de
   compatibilidad (F-A).
2. `ModelRouter` + `PromptBuilder` extraídos de `LLMEngine`; plantilla desde el
   GGUF (F-B, §5.4).
3. Política de RAM safety sobre el `ModelManager` existente.
4. Modo automático / manual, con el `reason` de la decisión visible.

*Criterio de aceptación:* dos modelos registrados, cambio entre ellos sin fugas
de contexto; con RAM insuficiente se libera el menos usado en vez de fallar.
Tests de VM para el router y la política (lógica pura, sin Flutter).

### Fase 3 · RAG y UX estilo NotebookLM

1. Drag & drop de PDF a la caja del chat (reutiliza `ModelSourcePicker`).
2. Fuentes **por conversación**: requiere esquema — tabla de unión
   conversación↔documento, `schemaVersion` a **3** y bloque `onUpgrade`
   (obligatorio por `CLAUDE.md`), regenerar `*.g.dart` con `build_runner`.
3. Contenedor visual «Cuaderno de contexto» agrupado por conversación.
4. Conectar la recuperación con el `ModelRouter` (sin documentos →
   conversacional; con documentos → RAG).

*Criterio de aceptación:* dos conversaciones con documentos distintos no se
contaminan entre sí; la migración v2→v3 conserva los datos existentes.

### Fase 4 · Acabado visual y PWA

1. Paleta oscura con acento naranja sustituyendo el *teal* de `AppColors`.
2. Service worker y PWA offline.
3. Repaso final de las tres plataformas.

---

## 7 · Decisiones (confirmadas por el usuario)

**Q1 · Verificación → instalar el SDK de Flutter en el entorno.** Hecho: Flutter
3.38.10 (stable) en `/opt/flutter`. A partir de aquí `flutter analyze`,
`dart test` y `flutter build web` **sí** se ejecutan, y cada fase se cierra con su
salida real. Se mantiene la distinción: lo que exige navegador o dispositivo
(inferencia WASM, OPFS con un fichero de GB, `fllama` en Android) sigue siendo
*no verificado* aquí, y se marcará como tal.

**Q2 · Estado → se mantiene `provider`.** No se migra a Riverpod en ninguna fase
de este plan.

**Q3 · Dominio clínico → se retira del árbol principal.** dropGGUF queda como
cliente GGUF genérico. Esta decisión del usuario **prevalece** sobre la
prohibición de `CLAUDE.md` («no elimines la guía médica semilla ni los documentos
`internal://`»); se registra aquí de forma explícita porque contradice una
instrucción del repositorio. Consecuencia buscada, además, alineada con la
especificación («sin documentos: el modelo responde en modo conversacional
estándar»): sin guía semilla, una instalación nueva no tiene contexto RAG hasta
que el usuario aporta documentos, que es el comportamiento correcto del producto.

Alcance de la retirada, delimitado por lectura del código:

| Se retira | Ubicación |
|---|---|
| Prompt de sistema clínico → prompt neutral | `services/llm_engine.dart:22-40` |
| Motor heurístico con protocolos (malaria, sepsis, dengue, parto…) | `services/llm_engine.dart:198-351` |
| `IntentClassifier` (taxonomía por palabras clave médicas) y sus 3 usos | `services/intent_classifier.dart`; `database_service.dart:99`, `pdf_processor.dart:99`, `app_state.dart:364` |
| Roles clínicos del enum de modelos (`diagnostico`, `tratamiento`, `protocolo`) | `services/model_manager.dart:20,117-137` |
| Calculadoras clínicas y sus pantallas | `services/clinical_tools/`, `screens/tools/` (+ pestaña «Herramientas» de `main.dart:249-270`) |
| Guía médica semilla y documentos `internal://` | `services/database_service.dart:43-91` |
| Textos de bienvenida y sugerencias clínicas | `screens/chat_screen.dart:342-347, 375-396` |

**Se conserva** (verificado: no es clínico o no es sustituible sin coste):

- **La tabla `AuditLogs` y su DAO.** No es un registro médico muerto: es lo que
  alimenta las **citas** de la UI. `database_service.dart:219-225` lee
  `ragChunksIds` para reconstruir `SourceCitation` con el contenido vivo de
  `knowledge_chunks` (`citation_util.dart`, `widgets/source_citations.dart`), y
  eso es precisamente la atribución de fuentes estilo NotebookLM que pide la
  fase 3. Se mantiene el esquema (**sin migración**) y se renombra el concepto de
  «auditoría médica» a traza de citas.
- **La columna `KnowledgeChunks.categoria`.** Es `nullable`
  (`tables.dart:49`), así que dejar de escribirla y de filtrar por ella **no
  requiere migración**; queda disponible para una futura categorización genérica.
- `structured_output.dart` / `json_schema.dart`: operan sobre la estructura, no
  sobre contenido médico (así lo declara su cabecera). Hoy ningún fichero de
  `lib/` los importa; se dejan como están (retirar código no clínico sin usar
  queda fuera del alcance de esta decisión).

Consecuencia importante: **no hay cambio de esquema en la fase 0.** Se evita un
`schemaVersion` a 3 y un `onUpgrade` que no aportaban nada.

**Q4 · Nombre de la BD web → se mantiene `vierordt_v2`** (identificador interno,
invisible; renombrarlo dejaría inaccesibles las bases OPFS/IndexedDB existentes).

### Decisiones originales, para referencia

**Q1 — Verificación (bloqueante).** No hay Flutter en este entorno (§2). Opciones:
(a) instalar el SDK en el contenedor si la política de red lo permite —
preferible, es lo que hace verificable el resto; (b) trabajar sin verificar,
marcando cada fase como *no verificada* (es lo que produjo el motor roto de §4);
(c) apoyarse en CI (no veo workflows en el repositorio); (d) el usuario compila
localmente al final de cada fase y me pasa la salida de `flutter analyze` /
`build`. **Recomiendo (a), con (d) como respaldo.**

**Q2 — Riverpod (§1.1).** Confirmar que se mantiene `provider`. Recomiendo
mantenerlo y, si se quiere Riverpod, tratarlo como fase 5 aislada.

**Q3 — Qué pasa con el dominio clínico (§1.3).** `dropGGUF` genérico y el
asistente médico son productos distintos. Tres caminos:
(a) **Conservar todo tras una bandera de producto** — «modo clínico» opcional; el
prompt de sistema, el clasificador de intención y las herramientas quedan
desactivados por defecto. Nada se borra (respeta «cero código desechable» y la
prohibición de `CLAUDE.md` de tocar textos médicos), y el prompt por defecto pasa
a ser neutral, que es lo que el producto necesita.
(b) Retirar el dominio clínico del árbol principal.
(c) Dejarlo activo tal cual — a mi juicio incorrecto: un GGUF arbitrario
respondiendo como asistente médico rural colombiano es un fallo de producto.
**Recomiendo (a).**

**Q4 — Alcance del rebranding en la BD.** Confirmar que se mantiene
`vierordt_v2` como nombre interno de la base web (F-E), para no dejar
inaccesibles las bases existentes.

---

## 8 · Deuda técnica aceptada explícitamente

No se aborda en las fases 1–4, y es deliberado:

- **`contextId` como `double`** (F-D): funcional; es la parte verificada en
  dispositivo del pipeline (T1/`TokenBus`). Tocarla sería riesgo sin beneficio
  para el usuario.
- **T4 · fuga de referencias locales JNI en `fllama`** (`CLAUDE.md`,
  `docs/09`): aborta el proceso nativo hacia el token ~128. Exige vendorizar el
  plugin y recompilar el nativo; independiente de este plan y **sigue siendo el
  bloqueo crítico de Android**. dropGGUF en web no lo sufre (otro motor).
- **Sin embeddings semánticos en web** (`WebEmbedder.isAvailable = false`): el
  RAG web usa recuperación léxica FTS5/BM25. Mejorable con `onnxruntime-web`;
  fuera de alcance.
- **Sin OCR en web** (`google_mlkit` es solo nativo): los PDF escaneados dan un
  error claro. Aceptado.
