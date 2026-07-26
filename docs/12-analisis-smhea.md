# 12 · Análisis de la propuesta SMHEA (Sistema Médico Híbrido de Especialistas Adaptativos)

> **Propósito.** Analizar, evaluar la viabilidad y comparar con la arquitectura
> actual de Vierordt la propuesta **SMHEA**, y proponer una hoja de ruta realista
> que reconcilie su visión con las restricciones del proyecto (offline, on-device,
> gama baja↔frontera en PC, seguridad clínica).
>
> **Método y límites de este informe.**
> - Las afirmaciones sobre el **estado actual** de Vierordt están **verificadas por
>   lectura del código** y se citan como `archivo:línea`.
> - Las afirmaciones sobre **SMHEA** y el estado del arte son **análisis técnico**;
>   donde dependan de datos que no puedo verificar (benchmarks concretos, licencias,
>   rendimiento en un dispositivo real) se marcan como **[requiere verificación]**.
> - No se ejecutó la app ni ningún modelo en dispositivo para este informe.
> - Corte de conocimiento del analista: enero 2026. Cualquier release posterior de
>   Qwen, llama.cpp, Unsloth, etc. puede alterar conclusiones puntuales.
> - Vierordt es **software de apoyo clínico**: la responsabilidad final es del
>   profesional. Este análisis no valida ninguna afirmación médica; evalúa
>   arquitectura de software e IA.

---

## 1 · Resumen ejecutivo

**Veredicto en una frase:** SMHEA es una **visión arquitectónica valiosa y en la
dirección correcta** (razonamiento causal + simulación + trazabilidad + agente),
pero es, en conjunto, una **arquitectura de servidor / PC de gama alta**, no
ejecutable en el objetivo primario actual de Vierordt (Samsung A24, 4 GB, inferencia
CPU-only). Su valor real para Vierordt es como **destino "frontera en PC"** de una
estrategia **multi-gama**, adoptando sus ideas por capas y de forma incremental,
nunca como un salto único.

**Contexto que ancla el análisis (verificado esta sesión):** hoy Vierordt corre un
**Qwen2.5-1.5B (~1.1 GB)** en el A24 y, aun así, un prompt RAG sin acotar podía
agotar el watchdog de 120 s **en el prefill** (ver `CHANGELOG` · "contexto RAG
acotado" y **F9** en `docs/09`). Es decir: el dispositivo objetivo apenas sostiene
**un** modelo de 1.5B con prompts pequeños. SMHEA propone un base de **4–8B + varios
LoRA de ~300 MB + un simulador diferenciable + un grafo + un bucle de agente**. La
brecha con el hardware objetivo es de **uno o dos órdenes de magnitud**.

### Tabla de veredictos por componente

| # | Componente SMHEA | Valor de la idea | Viable on-device (gama baja) | Viable en PC/servidor | Veredicto para Vierordt |
|---|---|:---:|:---:|:---:|---|
| 1 | Base Qwen3 4B/8B (thinking, MoE) | Alto | ❌ (4B no cabe con holgura en 4 GB) | ✅ | **Adoptar por tier**: gama baja sigue en 1.5B; PC usa 4–8B+ |
| 2 | LoRA-especialistas + router causal | Alto | ⚠️ Parcial (LoRA sí; "MoE de LoRA" cooperativo no) | ✅ | **Adoptar la parte tractable** (1 LoRA + router), diferir el MoE cooperativo |
| 3 | Motor fisiológico diferenciable (Neural ODE/PINN) | Muy alto (diferenciador real) | ❌ | ⚠️ (I+D) | **Explorar como herramienta separada** (no LLM), PC primero |
| 4 | Grafo de conocimiento causal (SNOMED/UMLS) | Alto (trazabilidad) | ⚠️ (tamaño/licencia) | ✅ | **Adoptar subconjunto curado**, resolver licencias primero |
| 5 | Agente orquestador con tool use | Alto | ❌ (1.5B no orquesta fiable) | ✅ | **PC/alta gama**; en gama baja, pipeline fijo (no agente) |

Leyenda: ✅ viable · ⚠️ viable con condiciones/I+D · ❌ inviable con el objetivo actual.

---

## 2 · Punto de partida: arquitectura actual de Vierordt (verificada)

| Capa | Implementación actual | Referencia |
|---|---|---|
| Recuperación léxica | SQLite + **FTS5/BM25** con sanitización | `services/database/daos.dart`, `fts_query.dart` |
| Recuperación semántica | Embeddings **ONNX MiniLM (384-dim)** + coseno | `services/onnx_embedder.dart`, `onnx_tokenizer.dart` |
| Fusión | **RRF** (Reciprocal Rank Fusion) híbrido | `services/rag_service.dart` |
| Enrutado por intención | **Palabras clave** unificadas en `IntentClassifier` | `services/rag_service.dart:_intentToModelId`, `llm_engine.dart:134` |
| Generación | **fllama (llama.cpp) GGUF**, Qwen2.5-1.5B ChatML | `services/llm_engine.dart:86`, `model_manager.dart:596` |
| Multi-modelo | `ModelManager` (general + especializados, lazy-load, auto-unload) | `services/model_manager.dart` |
| Coordinación | `GenerationCoordinator` (1 generación/contexto, watchdog) | `services/generation_coordinator.dart` |
| Contexto acotado | `_maxContextChars=2000` para limitar prefill | `services/llm_engine.dart` |
| Diseño | **100 % offline**, sin telemetría; única red = descarga de modelos | `docs/00`, `docs/11` |

**Lectura clave:** Vierordt ya tiene los *cimientos* que SMHEA da por supuestos —
RAG híbrido, multi-modelo, enrutado por intención, salida estructurada incipiente
(GBNF, ver `CHANGELOG`)— pero en su forma **más ligera posible**. SMHEA propone
sustituir cada cimiento por una versión **mucho más pesada**.

---

## 3 · Restricciones de diseño no negociables

Cualquier evolución debe respetar (de `CLAUDE.md`, `docs/00`, `docs/11`):

1. **Offline por diseño.** Sin red nueva ni telemetría; los datos pueden ser PHI.
2. **Cobertura multi-gama.** Debe funcionar en gama baja (A24, 4 GB) y aprovechar PC.
3. **Determinismo en lo crítico.** La detección de contraindicaciones / dosis **no**
   se delega a un LLM (ver `CHANGELOG` · "núcleo de salida estructurada").
4. **Trazabilidad y responsabilidad profesional.** La decisión es del médico; toda
   afirmación debería ser auditable.
5. **Estabilidad.** Ediciones mínimas, cero regresiones, cada cambio compila.

SMHEA se evalúa contra estas cinco restricciones en cada componente.

---

## 4 · Análisis por componente

> Plantilla uniforme: **Descripción · Estado del arte · Viabilidad on-device ·
> Encaje con Vierordt · Riesgos · Veredicto**.

### 4.1 · Base Qwen3 (4B/8B) con thinking + MoE

- **Descripción.** Sustituir Qwen2.5-1.5B por Qwen3-4B/8B por su razonamiento nativo
  ("thinking") y MoE en variantes grandes.
- **Estado del arte.** La familia Qwen3 y el "thinking mode" existen y la dirección
  (más razonamiento con menos parámetros) es real. La afirmación concreta *"Qwen3-4B
  QLoRA supera a 7B previos en razonamiento médico"* es **[requiere verificación]**
  con un benchmark médico reproducible (p. ej. MedQA/MedMCQA/PubMedQA) antes de
  tratarla como hecho.
- **Viabilidad on-device.** Un 4B en Q4 ≈ **2.4–3 GB** de pesos + KV cache. En el A24
  (4 GB) **no cabe con holgura**; ya vimos que un 1.5B (~1.1 GB) va justo (paginación
  con `useMlock=false`, `model_manager.dart:418`). El "thinking mode" además **gasta
  muchos tokens** de razonamiento intermedio → más *decode* → peor latencia en CPU.
- **Encaje.** Encaja perfectamente como **modelo de tier alto**: en PC/servidor,
  Qwen3-4B/8B (o mayor) es el destino natural; en gama baja hay que quedarse en
  1.5B/3B o inferior. `ModelManager` ya soporta multi-modelo (`model_manager.dart`),
  así que la selección por tier es una extensión natural, no un rediseño.
- **Riesgos.** El "thinking" puede **empeorar** la UX en móvil (latencia, divagación
  si no se filtra el bloque de razonamiento). Debe truncarse/ocultarse el CoT.
- **Veredicto.** ✅ **Adoptar por tier.** Añadir Qwen3-4B/8B como modelo de PC en
  `ModelManager`; mantener 1.5B (o probar un 0.5–3B) en gama baja. **No** convertirlo
  en el default global.

### 4.2 · LoRA-especialistas como "MoE" + router causal

- **Descripción.** Un base + varios adaptadores **LoRA** (~300 MB c/u) como expertos
  médicos, activados por un **router causal** que interpreta la cadena fisiopatológica.
- **Estado del arte.** LoRA/QLoRA y Unsloth son reales y maduros; llama.cpp **soporta
  cargar adaptadores LoRA** sobre un GGUF. Pero conviene separar dos cosas:
  - *Tractable hoy:* **un** LoRA médico entrenado con QLoRA y cargado sobre el base.
  - *Investigación:* un **"MoE de LoRA" cooperativo** donde varios adaptadores se
    **combinan** en la misma inferencia y un **router causal** decide pesos. Esto
    no es un patrón estándar soportado por llama.cpp/fllama; hoy lo natural es
    **conmutar** un adaptador (uno a la vez), no mezclarlos como expertos por token.
- **Viabilidad on-device.** 300 MB por LoRA es **mucho** para un móvil de 4 GB si se
  pretende tener varios cargados a la vez. Conmutar adaptadores implica recargar
  contexto → latencia. En PC es cómodo.
- **Encaje.** El **enrutado** ya existe en Vierordt (`IntentClassifier`, palabras
  clave). El salto de "palabras clave" a "**router causal**" es valioso pero es, en
  sí mismo, **otro modelo/clasificador** a entrenar y validar; no es gratis y puede
  introducir errores de enrutado con impacto clínico.
- **Riesgos.** (1) Un router causal erróneo activa el especialista equivocado. (2)
  Mantener N LoRA sincronizados con el base y entre sí. (3) Coste de validación
  clínica **por cada** LoRA.
- **Veredicto.** ⚠️ **Adoptar la parte tractable.** Fase realista: **1 LoRA** (p. ej.
  el de pulmón que propone la hoja de ruta) + evolucionar `IntentClassifier` hacia un
  clasificador ligero entrenado (no "causal" aún). Diferir el **MoE cooperativo de
  LoRA** a I+D en PC; hoy no hay soporte de runtime maduro on-device.

### 4.3 · Motor fisiológico diferenciable (Neural ODE / PINN)

- **Descripción.** Un simulador de fisiología (p. ej. mecánica pulmonar, intercambio
  gaseoso) que **calcula** en vez de "recordar": el LLM recibe los números y los
  interpreta.
- **Estado del arte.** Neural ODEs y **PINNs** son campos reales y activos; existen
  modelos PINN cardiovasculares/respiratorios en la literatura. **[requiere
  verificación]** que exista un modelo fisiológico *validado clínicamente* y
  *ligero* listo para empaquetar.
- **Viabilidad on-device.** Un PINN pequeño **podría** correr en móvil (ONNX/TFLite),
  pero el **reto no es correrlo, es validarlo**: un simulador que produce cifras
  (PaO₂, volúmenes) con pretensión clínica es, en la práctica, un **dispositivo
  médico** y exige verificación rigurosa. El coste está en la ciencia y la
  regulación, no en el runtime.
- **Encaje.** Es el componente con **mayor potencial diferenciador** y el que mejor
  respeta la restricción de **determinismo en lo crítico** (§3.3): un cálculo físico
  es más auditable que una "intuición" del LLM. Pero encaja mejor como **herramienta
  separada** (un módulo numérico que el pipeline invoca), no como parte del LLM.
- **Riesgos.** Cifras plausibles pero **incorrectas** presentadas con autoridad =
  riesgo clínico alto. Requiere rango de validez explícito y *disclaimers*.
- **Veredicto.** ⚠️ **Explorar como I+D separada, PC primero.** Empezar por **una**
  ecuación bien acotada (p. ej. mecánica pulmonar) como módulo numérico independiente
  con rango de validez, **desacoplado del LLM**, y sólo pasar los números al LLM para
  redacción. No prometer un "simulador fisiológico" general.

### 4.4 · Grafo de conocimiento causal (SNOMED CT / UMLS / HPO)

- **Descripción.** Grafo estructurado con relaciones **causales** explícitas; cada
  conclusión del LLM se ancla a nodos → trazabilidad ("¿por qué descartaste X?").
- **Estado del arte.** SNOMED CT, UMLS y HPO existen y son estándar. **Advertencias
  [requiere verificación]:** UMLS exige **licencia** (UMLS Metathesaurus License);
  SNOMED CT tiene **licencia por país** (afiliación al SNOMED International / acuerdo
  nacional — verificar el estatus de Colombia). Las **relaciones causales explícitas**
  ricas **no** vienen "de fábrica" en SNOMED (es sobre todo taxonómico/"is-a" y
  algunas relaciones); habría que **construir/curar** la capa causal, que es
  justamente lo difícil.
- **Viabilidad on-device.** Un subconjunto curado (no el UMLS completo, que es enorme)
  cabe en SQLite y es **muy compatible** con la arquitectura actual (ya usamos
  Drift/SQLite). Consultas de grafo sobre SQLite son viables.
- **Encaje.** **Excelente** con las restricciones: aporta **trazabilidad y
  determinismo** sin depender del LLM, y reutiliza la base SQLite existente
  (`docs/03`). Es, probablemente, **el componente de SMHEA con mejor relación
  valor/esfuerzo** para Vierordt.
- **Riesgos.** Licencias; coste de curación de la capa causal; mantenimiento.
- **Veredicto.** ✅ **Adoptar un subconjunto curado**, tras resolver licencias.
  Empezar pequeño (un dominio, p. ej. respiratorio) con relaciones causales curadas
  a mano/semiautomáticas, ancladas a los chunks del RAG para trazabilidad.

### 4.5 · Agente orquestador con tool use

- **Descripción.** Un agente autónomo que formula hipótesis, llama herramientas
  (grafo → simulador → RAG), **contrasta** resultados y genera un informe con nivel
  de confianza.
- **Estado del arte.** El patrón "agente + tool use + contraste" es real y potente
  **con modelos capaces** (varios B a decenas de B, o APIs). Con un **1.5B local** el
  *tool-calling* fiable y el razonamiento multi-paso son **frágiles**: errores en
  cadena, bucles, formato de herramienta inválido.
- **Viabilidad on-device.** Un bucle de agente multi-paso sobre 1.5B en CPU es
  **lento e inestable**. En PC con 8B+ es razonable.
- **Encaje.** El **contraste** (p. ej. "el simulador dice PaO₂ 85 pero el caso dice
  55 → discrepancia") es exactamente el tipo de **verificación determinista** que
  Vierordt quiere. Pero puede implementarse como **pipeline fijo** (pasos codificados)
  en vez de un **agente autónomo**, ganando fiabilidad y perdiendo poca capacidad en
  gama baja.
- **Riesgos.** No determinismo, latencia, dificultad de validación clínica de un
  agente que "decide solo".
- **Veredicto.** ⚠️ **Pipeline fijo en gama baja; agente sólo en PC/alta gama.**
  Codificar el orden herramienta-a-herramienta (grafo→simulador→RAG→redacción) como
  flujo determinista; reservar la orquestación autónoma para el tier alto.

---

## 5 · Comparativa punto por punto (revisando la tabla de la propuesta)

La tabla original contrapone "LoRA+RAG" vs "SMHEA". Matices realistas:

| Dimensión | Estado **actual** de Vierordt | SMHEA (propuesto) | Matiz honesto |
|---|---|---|---|
| Razonamiento | LLM 1.5B sobre RAG híbrido | Cadenas causales + simulación | SMHEA es superior **si** el grafo causal y el simulador están **validados**; sin validación, sólo mueve el riesgo de sitio |
| Hipoxemia | El LLM "recuerda" | Simula intercambio gaseoso, calcula PaO₂ | Real y diferenciador, **pero** un simulador clínico es casi un dispositivo médico (validación/regulación) |
| Trazabilidad | Cita **documentos/fuentes** (RAG) | Ancla a **nodos del grafo** | SMHEA mejora granularidad; el grafo es el componente más adoptable ya |
| Especialidades | `IntentClassifier` por palabras clave | Router causal + LoRA cooperativos | El enrutado ya existe; el salto a "causal + cooperativo" es I+D, no configuración |
| Evidencia | RAG recupera chunks | Agente contrasta simulación/grafo/literatura | El **contraste** es valioso; puede ser pipeline fijo sin agente autónomo |
| Multimodal | Sólo texto (+OCR de PDF) | ECG, espirometría, imagen + texto | Salto grande; cada modalidad es un subproyecto con su validación |

**Conclusión de la comparativa:** SMHEA gana en casi todas las dimensiones **en el
papel**, pero cada ventaja **traslada el esfuerzo a validación clínica, licencias y
hardware**, no a "escribir el código". La ventaja neta real depende de ejecutar bien
esa validación — que es donde está el 80 % del coste.

---

## 6 · Encaje con "todas las gamas ↔ frontera en PC"

El objetivo declarado (multi-gama) **encaja mejor con una arquitectura por tiers que
con SMHEA-como-monolito**. Propuesta de mapa:

| Tier | Hardware | Modelo base | Componentes SMHEA aplicables |
|---|---|---|---|
| **Bajo** | A24, 4 GB, CPU | 0.5–1.5B GGUF | RAG híbrido (actual) + **grafo causal curado** + pipeline fijo. Sin agente, sin simulador pesado. |
| **Medio** | 8 GB, CPU/NPU | 3–4B GGUF | + 1 **LoRA** especialista + simulador numérico ligero (1 dominio) |
| **Alto/PC** | 16 GB+, GPU | Qwen3-8B+ / frontera local | + **agente** orquestador + **MoE de LoRA** + simulador diferenciable + multimodal |

Esto reutiliza lo que Vierordt ya tiene (`ModelManager` multi-modelo, RAG, SQLite) y
convierte SMHEA en el **techo** del tier alto, no en un requisito para el móvil. Es la
lectura que ya se sembró en el código esta sesión: `_maxContextChars` y `nCtx`
constantes conservadoras hoy, marcados para **escalar por gama** (ver `docs/10` ·
"Inferencia adaptativa por gama de dispositivo").

---

## 7 · Seguridad clínica y regulatoria (transversal)

Este eje es el que SMHEA **subestima** y el que más condiciona la viabilidad:

- **Simulador = casi dispositivo médico.** Emitir cifras fisiológicas con pretensión
  clínica exige validación y, según jurisdicción, puede activar marcos regulatorios
  (p. ej. software como dispositivo médico). Mantenerlo como "estimación educativa"
  con rango de validez y *disclaimer* explícito.
- **Determinismo en lo crítico (§3.3).** Dosis y contraindicaciones **no** deben salir
  de un LLM ni de un agente; deben venir de tablas/grafo deterministas. SMHEA es
  compatible con esto **si** el grafo/simulador son la fuente de verdad y el LLM sólo
  redacta.
- **Trazabilidad.** El anclaje a grafo es una mejora real de auditabilidad frente a
  "el modelo dice…". Alinéalo con `AuditLogs` (PHI, `docs/09` F15) sin exfiltrar datos.
- **Licencias de datos.** UMLS/SNOMED requieren gestión de licencias antes de
  distribuir; no incluir dumps sin permiso.
- **Responsabilidad.** Mantener el *disclaimer* de apoyo clínico en toda salida.

---

## 8 · Hoja de ruta integrada y realista

Reordena la hoja de ruta de SMHEA para **respetar estabilidad y multi-gama**, con
criterios de salida objetivos. No sustituye a `docs/10`; lo complementa.

| Fase | Objetivo | Entregable | Criterio de salida | Tier |
|---|---|---|---|---|
| **0** | Estabilizar gama baja (en curso) | Contexto acotado + streaming fino + validación Qwen2.5-1.5B en A24 | 0 timeouts; respuestas token-a-token | Bajo |
| **1** | Selección de modelo por tier | `ModelManager` elige base según RAM/plataforma (1.5B móvil / 4–8B PC) | Mismo binario corre 1.5B en A24 y 8B en PC | Todos |
| **2** | Grafo causal curado (1 dominio) | Subconjunto SNOMED + relaciones causales en SQLite, anclado al RAG | "¿por qué descartaste X?" traza un camino real | Todos |
| **3** | 1 LoRA especialista (PC) | LoRA de pulmón (QLoRA/Unsloth) sobre el base, conmutable | Mejora medible en un set médico de razonamiento **[verificar]** | Medio/Alto |
| **4** | Router entrenado (evolución de `IntentClassifier`) | Clasificador ligero que elige modelo/LoRA | Menos errores de enrutado que las palabras clave | Todos |
| **5** | Simulador numérico (1 ecuación) | Módulo mecánica pulmonar con rango de validez, desacoplado del LLM | Cifras dentro de rango vs referencia **[verificar]** | Medio/Alto |
| **6** | Pipeline de contraste (no agente) | Flujo fijo grafo→simulador→RAG→redacción con detección de discrepancias | Detecta discrepancia simulada vs caso | Medio/Alto |
| **7** | Agente + MoE de LoRA + multimodal | Orquestación autónoma en PC | Sólo tras validar 2–6 | Alto/PC |

Regla transversal: **ninguna fase entra en gama baja sin pasar `flutter analyze` (0
fuera de `.g.dart`), tests, y validación en A24** (política de `CLAUDE.md`).

---

## 9 · Recomendaciones finales

**Adoptar ya (bajo riesgo, alto valor):**
1. **Selección de modelo por gama** (Fase 1): es la traducción directa de "todas las
   gamas ↔ frontera en PC" y reutiliza `ModelManager`.
2. **Grafo causal curado** (Fase 2): mejor relación valor/esfuerzo de SMHEA; refuerza
   trazabilidad y determinismo con la SQLite existente.

**Adoptar de forma acotada (I+D, PC primero):**
3. **1 LoRA + router entrenado** (Fases 3–4): tractable; evita el "MoE cooperativo".
4. **Simulador de 1 ecuación + pipeline de contraste** (Fases 5–6): el diferenciador
   real, pero como módulo numérico desacoplado y validado, no como "simulador general".

**Diferir / descartar en el objetivo actual:**
5. **MoE cooperativo de LoRA** y **agente autónomo** en gama baja: sin soporte de
   runtime maduro on-device y con 1.5B poco fiables. Reservar para el tier PC.
6. **Multimodal (ECG/imagen)**: cada modalidad es un subproyecto con validación propia;
   no antes de consolidar 1–6.

**Qué NO hacer:**
- Convertir Qwen3-4B/8B en el **default global** (rompe la gama baja).
- Presentar cifras del simulador como clínicas sin rango de validez y *disclaimer*.
- Delegar dosis/contraindicaciones al LLM o al agente (viola §3.3).
- Incluir dumps de UMLS/SNOMED sin resolver licencias.

**Síntesis.** SMHEA no es "mejor" ni "peor" que el enfoque actual: es el **horizonte**
del mismo. La vía sensata es **evolucionar Vierordt por tiers**, absorbiendo los
componentes de SMHEA en orden de **valor/riesgo** (grafo → tier de modelos → LoRA →
simulador → agente), manteniendo intacto el principio de que la gama baja siempre
funcione offline y de forma segura.

---

## 10 · Referencias y afirmaciones a verificar

Marcadas como **[requiere verificación]** por depender de datos externos o de
ejecución (no verificables por lectura del código, corte de conocimiento ene-2026):

- Benchmark concreto "Qwen3-4B QLoRA > 7B previos en razonamiento médico".
- Existencia de un modelo fisiológico PINN **validado clínicamente** y ligero.
- Estatus de **licencia SNOMED CT en Colombia** y términos de **UMLS** para
  distribución offline.
- Soporte real de **combinación (no conmutación) de múltiples LoRA** en
  llama.cpp/fllama en la versión objetivo.
- Rendimiento de prefill/decode de un 4B en el A24 (medición en dispositivo).
- Fiabilidad de *tool-calling* de un modelo ≤3B local para el bucle de agente.

Fuentes internas (verificadas por lectura): `docs/00`–`docs/11`, `CHANGELOG.md`,
`services/llm_engine.dart`, `services/model_manager.dart`,
`services/generation_coordinator.dart`, `services/rag_service.dart`.
