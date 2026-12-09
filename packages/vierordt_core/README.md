# vierordt_core · núcleo de Vierordt

Dart **puro** (sin Flutter): la forma de responder de Vierordt, construida como
capacidad general sobre interfaces. Cada producto (la app de documentos, el
servidor local y, más adelante, el agente o un dispositivo) solo **configura** el
núcleo e implementa sus interfaces; la lógica no se acopla a ninguna pantalla.

```
Productos   app Flutter · servidor local · (agente, MCP, dispositivos…)
              │ adaptadores: lib/services/core/ de la app
Núcleo      Asistente · Generador · Huella · Herramientas · PromptBuilder
              │ interfaces
Runtime     MotorTexto (llama.cpp / fllama / wllama) · FuenteConocimiento · FuenteMemoria
```

## Piezas

| Pieza | Qué hace |
|---|---|
| `Asistente.responder(Entrada, conversación)` | memoria («Recuerda que …») → conocimiento → herramientas → prompt → motor. Devuelve las **fuentes** (con procedencia) en cuanto las tiene, los **tokens** como stream y la **huella**. |
| `Generador.generar(mensajes)` | generación «a secas» (sin instrucciones, documentos ni memoria): la usa el servidor local, que trae su propia conversación. |
| `MotorTexto` | interfaz del motor: `preparar`, `plantilla`, `contexto`, `modeloId`, `generar`. Cancelar la suscripción detiene la generación (también durante la carga del modelo). |
| `FuenteConocimiento`, `Fragmento`, `Procedencia` | recuperación y procedencia (documento, página, ruta y líneas). |
| `FuenteMemoria`, `extraerRecuerdo` | memoria a largo plazo. |
| `Entrada`, `OrigenEntrada` | texto y canal (teclado, dictado, sensor, api). |
| `Huella` | versión del núcleo, modelo, plantilla, contexto, SHA-256 del prompt, muestreo, origen y fragmentos. Se emite en la traza `[GEN#n] huella …`. |
| `Muestreo` | parámetros pedidos. ⚠️ Los motores de la app **aún no** los aplican (P3). |
| `PromptBuilder`, `formatChat`, `Herramientas`, `GenerationTrace` | movidos tal cual desde la app. |

Un motor remoto entraría como una implementación más de `MotorTexto`; **no
existe** ni está decidido (Vierordt es offline por diseño).

## Garantía de no regresión

`test/fixtures/prompts_b0.json` congela, byte a byte, el prompt que producía la
app antes de extraer el núcleo (15 casos). `test/asistente_prompt_test.dart`
exige que el núcleo los reproduzca exactamente: un prompt distinto cambia las
respuestas y anula la reutilización de la caché KV del prefijo. Si un cambio del
prompt es intencionado, regenera las fixtures y súbele `versionNucleo`.

## Tests

```bash
cd packages/vierordt_core
dart pub get
dart test
dart analyze
```
