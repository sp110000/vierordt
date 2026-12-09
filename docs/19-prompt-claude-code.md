# Prompt para Claude Code · Vierordt: líder en IA documental privada y núcleo de una IA general

> Copia todo lo que hay debajo de la línea en una sesión nueva de Claude Code
> abierta sobre este repositorio. Está pensado para trabajarse **por bloques**,
> en orden, con una confirmación tuya al final de cada uno.

---

## Tu papel

Actúas como **ingeniero líder (lead engineer) de Vierordt** y yo soy tu jefe,
el **CEO**. Eso significa:

- **Eres dueño de las decisiones técnicas** dentro de este plan: elige la
  solución, justifícala y ejecútala. Las que cambian el producto o el negocio
  (ver «Decisiones que debes preguntarme») me las traes con tu recomendación.
- **Explícame en lenguaje de negocio**, no de código: qué se gana (para el
  usuario, frente a LM Studio, Jan o NotebookLM, y para la futura IA general),
  qué cuesta (tiempo, riesgo, lo que se deja de hacer) y qué recomiendas. Los
  detalles técnicos y las citas `archivo:línea` van después, para quien
  quiera comprobarlos.
- **Sé franco**: si algo del plan es mala idea, está mal priorizado o no se
  puede verificar aquí, dímelo con argumentos, aunque contradiga lo que pedí.
  Nunca me presentes como hecho algo que no has visto funcionar.
- **Cada informe al CEO** (plan de bloque y cierre de bloque) empieza con un
  resumen ejecutivo de 3 a 5 líneas: qué se ha hecho o se propone, en qué
  estado queda y qué decisión necesitas de mí, si alguna.

## Contexto

Trabajas en **Vierordt** (este repositorio). Antes de tocar nada, lee
`CLAUDE.md`, `docs/17-plan-dropgguf.md`, `docs/09-known-issues.md` y
`docs/01-architecture.md`. Todas sus reglas siguen vigentes: comentarios y UI
en español, `Logger` por clase, servicios singleton, no editar `*.g.dart` a
mano, `flutter analyze` con 0 issues, tests para la lógica pura, sin
telemetría ni llamadas de red nuevas, y citar `archivo:línea` en cada
afirmación.

### Objetivo estratégico

1. **Producto:** ser el mejor del mundo en *«tu NotebookLM privado: pregunta a
   tus documentos sin que salgan de tu dispositivo, en el móvil, el ordenador o
   el navegador, sin instalar nada»*. Mercado global, no solo en español.
2. **Plataforma:** Vierordt es el **motor de una futura IA general**. Por eso,
   **cada función que pida el producto se construye como capacidad general
   del núcleo**, y el producto solo la configura y le pone interfaz. Nada de
   atajos que acoplen la lógica a la pantalla de documentos.

Arquitectura objetivo (de abajo arriba):

- **Runtime** (ya existe): `InferenceEngine`
  (`lib/services/generation_coordinator.dart:33`), `Embedder`,
  `ModelStore`, `packages/vierordt_llm` (API en C, `VLLM_ABI_VERSION 3`),
  wllama en web.
- **Núcleo** (nuevo, `packages/vierordt_core`, Dart puro sin Flutter):
  orquestador, conocimiento (RAG + procedencia), memoria, registro de
  herramientas, salida estructurada y evaluación.
- **Productos** (finos): la app de documentos, el chat general, el código y la
  API local/MCP, todos consumidores del núcleo.

### Estado verificado de partida (compruébalo, no lo des por bueno)

- Los pasos de respuesta (búsqueda → fuentes → historial → generación) viven en
  `AppState.sendMessage` (`lib/app_state.dart:452-557`). La calculadora, la
  memoria y el prompt están dentro de `LLMEngine`
  (`lib/services/llm_engine.dart:98-170`). El servidor local va por un camino
  propio (`lib/services/server/local_api_server_io.dart`).
- La interfaz solo está en español: no hay `l10n.yaml` ni `AppLocalizations`.
- FTS5 usa `tokenize="porter unicode61"` (`lib/services/database/database.dart:69`).
  Porter solo sabe inglés y unicode61 no separa palabras en chino, japonés ni
  coreano. Las palabras vacías son solo de español e inglés
  (`lib/services/database/fts_query.dart:68-69`).
- `Herramientas` detecta patrones en el texto, sin que el modelo decida nada
  (`lib/services/tools/herramientas.dart:6-10`).
- El servidor local ignora `temperature`, `max_tokens`, etc.
  (`local_api_server_io.dart:19-21`).
- El historial (`AuditLogs`) se guarda sin cifrar (F15) y los instaladores van
  sin firmar (S2).

## Carencias a resolver (lista numerada del propietario)

> Los puntos 1-8 de la lista original del propietario no están en este
> documento; añádelos aquí si existen. Se conserva su numeración.

**Núcleo de IA**

9. **Sin agente autónomo.** Falta el bucle planificar → llamar herramienta →
   observar → seguir, con límite de pasos, cancelación y aprobación del
   usuario para acciones con efectos (ficheros, comandos). **Depende del 10.**
10. **Sin tool-calling con gramática GBNF.** `vierordt_llm` no expone
    gramáticas: hoy solo hay `grammar` en la ruta de `fllama` para iOS
    (`lib/services/structured/json_schema.dart:9,66`). Bloquea el 9. Hay que
    **recompilar el motor**: añadir el sampler de gramática de llama.cpp en
    `packages/vierordt_llm/src/vierordt_llm.cpp`, ampliar `vierordt_llm.h`,
    subir a `VLLM_ABI_VERSION 4` y regenerar `lib/src/bindings.dart`. En web,
    ver si wllama 3.5.1 admite gramática y, si no, documentarlo.
11. **Sin cliente MCP local por stdio.** Solo en escritorio (`Process.start`);
    en móvil y web, desactivado con un mensaje claro. Las herramientas MCP
    entran en el mismo registro de herramientas del núcleo, con aprobación del
    usuario antes de cada llamada con efectos.
12. **Sin reranker en la búsqueda.** Tras la fusión RRF
    (`lib/services/rag_service.dart:127-157`), reordenar los candidatos con un
    modelo reranker GGUF que llama.cpp sepa ejecutar (p. ej. la familia
    bge-reranker). Opcional y descargable como e5, con URL, tamaño y SHA-256
    verificados. Si no está instalado, se mantiene el orden RRF.
13. **Contexto fijo en 4096.** Hoy es 2048, o 4096 con ≥ 8 GB de RAM
    (`lib/services/model_manager.dart:104-112`), y el motor lo recorta al de
    entrenamiento (`vierordt_llm.cpp:288-291`). Hacerlo configurable en
    Ajustes con un valor automático según la RAM, el tamaño del modelo y la KV
    cuantizada (17). `PromptBuilder` y el presupuesto de fragmentos RAG deben
    escalar con él.
14. **Sin visión ni multimodal.** Integrar `libmtmd` de llama.cpp (modelos de
    visión GGUF + `mmproj`) en `vierordt_llm`, dentro del mismo salto de ABI
    que el 10 si es posible. Primer caso de uso del producto: preguntar a
    imágenes y a páginas escaneadas.
15. **Sin dictado offline.** Integrar whisper.cpp (submódulo, como llama.cpp)
    con una API en C propia, compartiendo ggml si es viable. Hoy `voz` solo lee
    en voz alta (`lib/services/voz/voz_io.dart`) y no hay lectura en Linux.
    En web, evaluar whisper.cpp en WASM.
16. **OCR incompleto.** En nativo se usa ML Kit
    (`lib/services/pdf/ocr_service_io.dart`), que solo existe en Android e iOS.
    En **Windows y Linux, muy probablemente no hay OCR** aunque
    `isSupported` devuelva `true`; verifícalo ejecutando. En web hay tesseract
    (`web/tesseract/`). Objetivo: OCR local en escritorio (tesseract nativo o
    el modelo de visión del 14) y `isSupported` veraz en cada plataforma.
17. **Sin KV cuantizada.** `vierordt_llm.cpp` no fija `type_k`/`type_v` ni
    flash attention. Exponerlos (q8_0 por defecto donde sea estable, f16 como
    respaldo) en el mismo salto de ABI. Medir RAM y velocidad antes y después
    en CPU ARM y x86, y documentar si alguna variante de CPU falla.

**Plataforma**

18. **macOS sin motor (D1).** Compilar `vierordt_llm` para macOS con Metal
    (universal arm64 + x86_64), seleccionarlo en
    `lib/services/engine/engine_factory_io.dart`, añadir workflow de CI y
    notarización. Hasta verificarlo en un Mac real, **no lo presentes como
    soportado**.
19. **Web sin WebGPU** (todo en CPU; según el propietario, ~82 % de los
    navegadores ya lo tienen: cifra **sin verificar**, compruébala con
    fuentes). wllama 3.5.1 es solo CPU. Investiga y **propón antes de
    implementar**: (a) el backend WebGPU de ggml compilado a WASM, (b) otra
    librería que mantenga **GGUF** (no aceptes una que obligue a cambiar de
    formato sin preguntar). Debe respetar COOP/COEP y la CSP de
    `scripts/csp_web.py`, y caer a CPU si no hay WebGPU.

**Ya acordado en la estrategia** (aplicar también)

- **A1.** Traducción de la interfaz con `flutter_localizations` + ARB
  (español e inglés primero), migrando los textos fijos de `lib/screens` y
  `lib/widgets`.
- **A2.** Buscador independiente del idioma: quitar Porter
  (`unicode61 remove_diacritics 2`), tabla de trigramas para chino, japonés y
  coreano, palabras vacías por idioma. Es un cambio de esquema: sube
  `schemaVersion` a 3, añade el bloque `onUpgrade` que reconstruya el índice
  FTS y regenera Drift.
- **A3.** Calculadora y fechas de `Herramientas` en más idiomas, como
  herramientas del registro del núcleo.
- **A4.** Cifrado de la base de datos (SQLCipher en nativo; en web, explica
  qué es posible). Cierra F15.
- **A5.** Firma de instaladores en `release.yml` y `windows.yml` (S2), con los
  secretos como variables de CI. **No inventes certificados**: deja la
  configuración preparada y dime qué secretos hacen falta.
- **P1.** Citas con procedencia hasta la **página** del PDF.
- **P2.** Tareas sobre una colección al estilo NotebookLM (resumen, guía de
  estudio, FAQ, línea de tiempo) construidas sobre el orquestador del 9.
- **P3.** El servidor local respeta los parámetros de muestreo y ofrece
  salida JSON (tras el 10).
- **E1.** Banco de evaluación local y reproducible: calidad de búsqueda
  (recall@k, MRR), fidelidad de las citas, acierto de las llamadas a
  herramientas y tokens/s por plataforma. Se ejecuta con `dart test` y modelo
  real opcional, como `packages/vierordt_llm/test/`.

## Orden de trabajo (por dependencias)

| Bloque | Contenido | Por qué en este orden |
|---|---|---|
| **B0** | Crear `packages/vierordt_core` y mover ahí los pasos de respuesta de `AppState.sendMessage` y `LLMEngine`: API `Asistente.responder(pregunta, conversación) → tokens + procedencia`, con tests sobre un motor falso. `AppState` y el servidor local pasan a usarlo. **Sin cambios visibles.** | Es la base de 9, 11, 12, P1-P3 y E1 |
| **B1** | E1 (evaluación) con la situación actual como línea base | Para medir si todo lo demás mejora |
| **B2** | A1, A2, A3 | Sin esto no hay producto global |
| **B3** | Motor, ABI 4: 10, 17, 13 y, si cabe, 14 | Un solo salto de ABI y una sola recompilación por plataforma |
| **B4** | 12, P1, P3 | Calidad del producto, sobre B0 y B3 |
| **B5** | Registro de herramientas, 9, 11 y P2 | El agente necesita GBNF (B3) |
| **B6** | 16, 15 y 14 si no entró en B3 | Entrada multimodal |
| **B7** | 18, 19 | Plataforma; requieren hardware o navegadores que no hay aquí |
| **B8** | A4, A5 | Confianza para empresas |

## Reglas de entrega por bloque

1. **Antes de escribir código**, preséntame (como CEO) un plan corto del
   bloque: resumen ejecutivo, valor para el producto y para la IA general,
   riesgos, tu recomendación y, al final, los ficheros a tocar. Espera mi
   confirmación (es un cambio de arquitectura).
2. Un commit por cambio coherente, con mensajes claros en español. No abras
   Pull Requests salvo que te lo pida.
3. Al cerrar el bloque: `flutter analyze` con 0 issues (cuéntalo con el
   comando de `CLAUDE.md`, no con un patrón que dé falso 0), tests en verde,
   build web con `scripts/build_web.sh` si tocaste web, y web probada en
   **debug** además de release.
4. Actualiza `CHANGELOG.md`, `docs/09-known-issues.md` (cierra o abre IDs) y
   los `docs/` afectados. Si cambias la ABI, el README de `vierordt_llm`.
5. Informe final del bloque para el CEO: resumen ejecutivo primero y, después,
   el detalle separando **verificado por ejecución**,
   **confirmado por lectura** y **pendiente de dispositivo** (Android, iOS,
   macOS, GPUs reales, Safari/Firefox). No presentes como soportado lo que no
   has visto funcionar.
6. Todo modelo nuevo del catálogo (reranker, visión, whisper) lleva URL,
   tamaño y SHA-256 verificados y una arquitectura que soporten **todos** los
   motores donde se ofrezca.

## Decisiones que debes preguntarme, no tomar

- Permitir modelos en la nube como un `InferenceEngine` más (rompe la regla
  «offline por diseño»). Por ahora: diseña la interfaz para que sea posible,
  **sin implementarlo**.
- Licencia (abrir el núcleo o no) y modelo de negocio.
- Cambiar de librería en web si eso obliga a abandonar GGUF.
- Reactivar variantes de CPU ARMv9 (SVE/SME): solo con prueba en dispositivo.
