# 19 · Banco de evaluación (bloque B1)

Mide **cuánto acierta Vierordt** con una cifra reproducible, para que cada
cambio posterior (búsqueda independiente del idioma, reranker, motor nuevo,
modelos Gideon) se juzgue con números y no con impresiones.

## Qué mide

| Sección | Qué pone a prueba | Métricas |
|---|---|---|
| Búsqueda | `ConocimientoApp` (el mismo camino que usa el chat) sobre documentos de prueba | recall@3, MRR, por idioma y por tipo (`literal`, `morfologia`, `parafrasis`) |
| Herramientas | `Herramientas.ejecutar` con fecha fija | aciertos por idioma |
| Respuestas | El asistente completo (`Asistente.responder` con `configVierordt`) y un modelo real | correctas, repite instrucciones (Q1), fuente en el prompt, 1.er token, tokens/s |

- **Correcta:** la respuesta contiene alguno de los valores esperados como
  palabras completas, sin distinguir mayúsculas ni acentos («22» no casa con
  «220»). Es un criterio deliberadamente simple: no juzga estilo ni idioma de la
  respuesta.
- **Repite instrucciones:** la respuesta comparte 8 palabras seguidas con las
  instrucciones de sistema (el síntoma de Q1).
- **Menciona la fuente:** solo informativo. La app muestra las citas en la
  interfaz a partir de `AuditLogs`, no exige al modelo que las escriba; un 0 %
  no es un fallo.
- **1.er token y tokens/s** dependen de la máquina: compáralos solo entre
  ejecuciones en el mismo equipo.

## El banco

`packages/vierordt_core/eval/banco_v1.json`: textos **originales y ficticios**
escritos para la prueba (sin derechos de terceros) en español, portugués,
inglés y francés: 12 documentos de 4 fragmentos con página, 33 casos de
búsqueda, 16 de respuesta (4 sin documentos: obediencia básica) y 20 de
herramientas.

Es **dato**, no código: para añadir un idioma (p. ej. suajili, quechua, yoruba)
basta con añadir documentos y casos con su código ISO 639 y pasar
`dart test test/evaluacion_test.dart` en el núcleo, que valida referencias e
identificadores. No cambies casos existentes de `banco_v1`: crea `banco_v2` para
que las cifras sigan siendo comparables.

## Cómo se ejecuta

```bash
# Búsqueda y herramientas (sin modelo, segundos):
flutter test test/eval/banco_test.dart

# Con modelo real y con informe (Linux/Windows/macOS con vierordt_llm compilado):
VIERORDT_LLM_LIB=/ruta/libvierordt_llm.so \
VIERORDT_TEST_MODEL=/ruta/modelo.gguf \
VIERORDT_EVAL_OUT=/tmp/informe \
flutter test test/eval/banco_test.dart
```

Variables opcionales:

- `VIERORDT_BANCO=/ruta/banco.json`: otro banco. `banco_v1_control.json` son 20
  casos de búsqueda escritos **después** de ajustar A2, para detectar
  sobreajuste al banco v1.
- `VIERORDT_EMBED_MODEL=/ruta/multilingual-e5-small-q5_0.gguf` (con
  `VIERORDT_LLM_LIB`): mide la búsqueda **híbrida** (BM25 + e5), la que usa la
  app cuando el usuario activa la búsqueda por significado.
- `VIERORDT_CTX` (por defecto 2048) y `VIERORDT_KV` (`f16`, `q8_0`, `q4_0`;
  por defecto `f16`): contexto y caché KV del motor (B3). El informe anota el
  contexto real y la caché.

Escribe `informe.md` (legible) e `informe.json` (para comparar ejecuciones). El
código del banco está en el núcleo (`packages/vierordt_core/lib/src/evaluacion/`)
y no depende de Flutter: el mismo banco servirá para medir otros motores.

Las aserciones del test son **suelos**, no objetivos de calidad: que los casos
literales de búsqueda sigan ≥ 75 % y que la aritmética funcione en todos los
idiomas. Si un cambio los rompe, es una regresión.

## Línea base (09/12/2026, Linux x86-64, 4 núcleos, CPU)

Informes completos en `packages/vierordt_core/eval/informes/`.

### Búsqueda (BM25 de la app, sin embeddings)

| Grupo | recall@3 |
|---|---|
| Total | 64 % |
| es / pt / en / fr | 67 % / 50 % / 88 % / 50 % |
| literal | **100 %** |
| morfología | 64 % |
| paráfrasis | **27 %** |

Lectura: la búsqueda encuentra lo que se pregunta con las mismas palabras del
documento, en cualquier idioma. Falla cuando cambian las formas de las palabras
fuera del inglés (el `porter` de FTS5 solo sabe inglés: por eso `en` saca 88 %)
y, sobre todo, con otras palabras para lo mismo. Es exactamente lo que ataca
**A2** (búsqueda independiente del idioma, B2). Sin medir: la búsqueda híbrida
con e5 (requiere el modelo de embeddings en la prueba; pendiente para A2).

### Herramientas

65 % en total: **es 100 %**, pt 60 %, en 60 %, fr 40 %. Fallan, por estar
escritas solo en español: la raíz cuadrada fuera del español, la fecha fuera
del español, «para» (pt) como conector de conversión y «livres» (fr) como
unidad. Es el alcance de **A3** (B2).

### Respuestas (asistente completo)

| Modelo | correctas | repite instrucciones | fuente en el prompt | 1.er token (mediana) | tokens/s (mediana) |
|---|---|---|---|---|---|
| Qwen2.5 0.5B Q4_K_M | 88 % | 6 % (1/16) | 92 % | 515 ms | 25,5 |
| **Qwen2.5 3B Q4_K_M** (catálogo, SHA verificado) | **94 %** | **0 %** | 92 % | 1.688 ms | 6,5 |

Lectura:

- Con el modelo de referencia (3B) el único fallo (`r-fr-14`) **no es del
  modelo**: la búsqueda no recuperó el fragmento («préchauffer» frente a
  «Préchauffez»), y el modelo hizo lo correcto, no inventar la temperatura.
- **Q1** (repetir las instrucciones) aparece con 0.5B en 1 de 16 casos en el
  motor nativo y en ninguno con 3B. Apunta al tamaño del modelo más que al
  formato de las instrucciones; en web era sistemático con 0.5B, lo que deja
  abierta la parte del muestreo de wllama (ver `docs/09` Q1).
- 1.er token y tokens/s son de esta máquina de CI (CPU sin GPU), no de un
  teléfono.

## Tras B2 (10/12/2026, misma máquina)

Corrección de datos: en `h-pt-09` el nombre de herramienta esperado era
«conversão»; la herramienta se llama «conversión» en todos los idiomas (es un
identificador, no texto para el usuario). Corregido en el banco; no cambia la
pregunta ni la respuesta esperada.

### Búsqueda

| | sin embeddings (antes → B2) | híbrida con e5 (B2) |
|---|---|---|
| Total banco v1 | 64 % → **82 %** | **97 %** |
| es / pt / en / fr | 67/50/88/50 → 89/75/88/75 % | |
| literal | 100 % → 100 % | |
| morfología | 64 % → **100 %** | |
| paráfrasis | 27 % → 45 % | 91 % |
| Control (20 casos nuevos) | 85 % → 90 % | 100 % |

Lectura: A2 resuelve las variantes de palabra en los cuatro idiomas. La causa no
eran las tildes (el `unicode61` anterior ya las quitaba por defecto) sino el
`porter`, solo inglés, y el filtro de términos. Con otras palabras para lo mismo
(paráfrasis) solo la búsqueda por significado llega lejos: el código anterior con
e5 ya daba 97 %, así que A2 importa sobre todo **sin** e5, que es opcional.

### Herramientas

65 % → **100 %** (los 20 casos, en los cuatro idiomas).

### Respuestas

| Modelo | correctas | repite instrucciones | fuente en el prompt | 1.er token | tokens/s |
|---|---|---|---|---|---|
| Qwen2.5 0.5B | 81 % (antes 88 %) | 6 % (1/16) | 100 % | 516 ms | 22,7 |
| **Qwen2.5 3B** | **100 %** (antes 94 %) | 0 % | 100 % | 1.743 ms | 5,9 |
| Qwen2.5 3B + e5 | 88 % | 0 % | 100 % | 2.428 ms | 5,6 |

Lectura: con 16 casos, un caso es un 6 %. Los fallos de 0.5B (`r-es-01` repite
instrucciones, `r-pt-05` inventa «Tres dias», `r-fr-14` responde «deux cents
trente», correcto pero en letras, y el criterio exige «230») y de 3B + e5
(«Tokio» frente a «Tokyo»; «six semaines» por un fragmento que distrae) son
casos sueltos, no un patrón. **Hace falta un banco de respuestas más grande**
(`banco_v2`) antes de sacar conclusiones finas sobre respuestas.

## Tras B3 (10/12/2026, misma máquina)

Desde B3 el banco carga **exactamente** 2048 de contexto: antes el motor de
escritorio lo duplicaba a escondidas (4096), así que las cifras anteriores son
con 4096.

| Qwen2.5 3B, contexto 2048 | correctas | repite instrucciones | fuente en el prompt | 1.er token | tokens/s |
|---|---|---|---|---|---|
| Caché KV f16 | **100 %** | 0 % | 100 % | 1.790 ms | 6,1 |
| Caché KV q8_0 | **100 %** | 0 % | 100 % | 2.143 ms | 5,8 |

Memoria y velocidad fuera del banco (`packages/vierordt_llm/tool/medir.dart`,
un proceso por configuración, prompt de relleno, 35 tokens de respuesta):

| Contexto | Caché | Prompt | RSS tras cargar | 1.er token | tokens/s |
|---|---|---|---|---|---|
| 4096 | f16 | ~1000 tokens | 3.827 MB | 21,6 s | 4,4 |
| 4096 | q8_0 | ~1000 tokens | 3.763 MB | 36,4 s | 4,6 |
| 8192 | f16 | ~1000 tokens | 3.976 MB | 23,2 s | 4,8 |
| 8192 | q8_0 | ~1000 tokens | 3.844 MB | 33,9 s | 4,0 |
| 8192 | f16 | ~6000 tokens | 3.971 MB | **216,9 s** | 3,2 |
| 8192 | q8_0 | ~6000 tokens | 3.839 MB | **685,1 s** | 3,0 |
| 32768 | f16 | ~1000 tokens | 4.841 MB | 21,9 s | 5,5 |
| 32768 | q8_0 | ~1000 tokens | 4.304 MB | 29,7 s | 5,2 |

Lectura:
- **q8_0 no mejora la calidad ni la velocidad en CPU: la empeora al leer el
  prompt**, y más cuanto más largo: +34–68 % con ~1000 tokens y **×3,2** con
  ~6000 (685 s frente a 217 s). La generación queda igual dentro del ruido.
  Ahorra memoria: ~130 MB a 8192 y **537 MB a 32 k** con este modelo (el
  cálculo de `memoriaKvMb` predice 540). Por eso no va por defecto en CPU: es
  para cuando falta memoria, no para ganar velocidad.
- Un prompt largo a 8192 supera el vigilante de 180 s: con contexto automático
  el prompt se reparte como mucho para 4096 (`contextoParaPrompt`).
- El RSS (~3,8 GB) es mayor que el fichero (2,0 GB). Hipótesis sin verificar:
  pesos reorganizados para la CPU además de los mapeados; no cambia con la
  caché. Hay que medirlo antes de ajustar la reserva de `contextoQueCabe`.
- El primer token del banco (1,8 s) es mucho menor que el de la tabla (21 s).
  Explicación probable, sin aislar: el banco reutiliza la caché KV entre
  preguntas (P1: las instrucciones, comunes a todas, ya están evaluadas) y la
  herramienta mide siempre en frío, con un relleno de ~4.800 caracteres. El
  número que importa para el usuario es el **frío**: la primera pregunta tras
  cargar o cambiar de conversación.

## Lo que el banco NO mide todavía

- Web (wllama) y Android/iOS: el banco corre hoy en la VM de Dart con
  `vierordt_llm`. Medir en dispositivo requiere ejecutarlo allí.
- Conversaciones de varios turnos y memoria («Recuerda que…»).
- Calidad de redacción, idioma de la respuesta y alucinaciones sutiles: el
  criterio de acierto solo comprueba que el dato esperado aparece.
- Documentos reales (PDF): el banco inserta fragmentos ya troceados; el
  troceado de PDF tiene sus propias pruebas.
