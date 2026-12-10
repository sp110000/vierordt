# 04 · Pipeline RAG

> Fuente: `lib/services/rag_service.dart`, `onnx_embedder.dart`, `onnx_tokenizer.dart`, `database_service.dart`, `packages/vierordt_core/lib/src/asistente.dart`.

## Visión general

El RAG combina **dos motores de recuperación** y los fusiona con **Reciprocal Rank Fusion (RRF)**:

1. **Semántico** — embeddings ONNX (MiniLM, 384-dim) + similitud coseno.
2. **Léxico** — **FTS5 con ranking BM25** (`ORDER BY rank`), sin vocabulario codificado.

Si ONNX no está disponible, el sistema cae de forma transparente a la ruta
**léxica BM25** (`rag_service.dart`), que **funciona con cualquier término** que
aparezca en los documentos importados (BM25 pondera cada palabra por su rareza en
el corpus / IDF). La consulta se expande con `OR` entre términos y BM25 decide la
relevancia.

**Independiente del idioma (B2, esquema v3):** el índice FTS5 no guarda el texto
tal cual sino `search_text`: cada palabra plegada (sin tildes, minúsculas) y su
raíz, calculadas por `packages/vierordt_core/lib/src/claves.dart` (stemmer ligero
es/pt/fr/en). La consulta busca cada término plegado **o** su raíz, así que
«ferias» encuentra «férias» y «pedir» encuentra «pedido». El filtro posterior
(`countTermHits`, `services/database/fts_query.dart`) usa las mismas claves.
Detalle y cifras: `docs/03-database.md` y `docs/19-evaluacion.md`.

> **Histórico:** hasta la fase RAG-1 la rama léxica usaba un embedding **TF-IDF de
> vocabulario fijo (46 términos médicos)**; cualquier consulta fuera de esa lista
> (VIH, diabetes, tuberculosis, lupus…) producía un vector todo-ceros → coseno 0 →
> recuperación vacía → alucinación y sin citas. Se **eliminó** por completo y se
> sustituyó por BM25. Ver `CHANGELOG.md` y `docs/09-known-issues.md`.

## Componentes

| Componente | Rol | Archivo |
|-----------|-----|---------|
| `RagService` | Orquesta recuperación híbrida, RRF, encode, migración | `rag_service.dart` |
| `OnnxEmbedder` | Texto → vector 384-dim (mean pooling + L2) | `onnx_embedder.dart` |
| `OnnxTokenizer` | Carga el asset y delega en el tokenizer | `onnx_tokenizer.dart` |
| `UnigramTokenizer` | Tokenización **SentencePiece/Unigram** en Dart (Viterbi + NFKC) | `unigram_tokenizer.dart` |
| `DatabaseService` | Recuperación léxica **BM25** (FTS5) + coseno semántico | `database_service.dart` |
| `VectorMath` | Similitud de coseno (rama semántica) | `vector_math.dart` |
| `orderByIds` | Preserva el orden BM25 al cargar los chunks | `ranking_util.dart` |

## Embeddings

### ONNX (semántico)
- Modelo: `assets/models/minilm.onnx`; salida `last_hidden_state` `(1, seqLen, 384)`.
- Proceso (`onnx_embedder.dart:68-148`):
  1. Tokenizar (`OnnxTokenizer.encode`).
  2. Construir tensores `input_ids`, `attention_mask`, `token_type_ids` (`Int64List`, batch 1).
  3. Inferencia `OrtSession.run`.
  4. **Mean pooling** sobre tokens con `attention_mask == 1`.
  5. **Normalización L2**.
- Dimensión: `384` (`_embeddingDim`).
- **Inferencia en worker isolate (Fase 4E):** `OrtSession.run` es síncrona y
  bloqueaba el hilo de UI (crítico al indexar PDFs, un `encode` por fragmento).
  Ahora `run()` se descarga a un **isolate dedicado** (`OrtRunIsolate` en
  `embedding_isolate.dart`). Diseño seguro tomado del propio paquete
  (`OrtIsolateSession`): la sesión se crea **en el isolate principal** (camino
  probado) y al worker se le pasa su **dirección nativa**; el worker la
  reconstruye con `OrtSession.fromAddress` y ejecuta `run` vía FFI (el runtime es
  FFI puro, sin `MethodChannel`). Si el worker no arranca, `run` corre en el
  principal sobre la misma sesión (sin regresión). Pendiente: validar rendimiento
  en dispositivo.

### TF-IDF (léxico / fallback)
- `DatabaseService.generateEmbedding` (`database_service.dart:94-112`): cuenta apariciones de **46 términos médicos** y normaliza L2.
- Dimensión: `46`.

El tokenizer es **SentencePiece/Unigram** (correcto para XLM-RoBERTa): normaliza
NFKC, añade el prefijo `▁` y segmenta por **Viterbi** maximizando la suma de
*scores* (log-probs) de las piezas del modelo. Los datos provienen de
`assets/models/tokenizer_spm.json` (pieza → id HF → score), generado desde
`sentencepiece.bpe.model`. Verificado **idéntico** a `sp.EncodeAsPieces`
(ver `test/unigram_tokenizer_test.dart`). Antes se usaba WordPiece BERT (`##`),
incompatible con el vocab; corregido en **F6** (ver `docs/09-known-issues.md`).

## Recuperación híbrida

`RagService.retrieve(query, topK = 3, category)` (`rag_service.dart:68-111`):

```mermaid
flowchart TD
    Q[Query] --> CHK{ONNX listo?}
    CHK -->|No| KW[searchRelevantChunks · TF-IDF + FTS]
    CHK -->|Sí| SEM[_retrieveOnnx · semántico]
    CHK -->|Sí| KW2[searchRelevantChunks · léxico]
    SEM --> RRF[Reciprocal Rank Fusion]
    KW2 --> RRF
    RRF --> TOPK[take topK]
    KW --> OUT[Chunks]
    TOPK --> OUT
```

### Ruta semántica (`_retrieveOnnx`, `rag_service.dart:116-163`)
1. `OnnxEmbedder.encode(query)` → vector 384-dim.
2. `searchCandidateChunksFTS(query, limit: 25, category)` → candidatos vía FTS5 (primer filtro rápido).
3. `cosineSimilarity(queryEmb, chunk.embedding)` sobre los candidatos.
4. `take(topK)` y filtro por **umbral `> 0.25`**.

### Ruta léxica (`searchRelevantChunks`, `database_service.dart:220-248`)
1. `searchFts(query)` → IDs candidatos (se toman `topK * 5`).
2. Carga de chunks candidatos (con filtro por `categoria` si no es `general`).
3. Coseno con embedding TF-IDF y filtro por **umbral `> 0.15`**.

## Reciprocal Rank Fusion (RRF)

Definido en `retrieve` (`rag_service.dart:83-108`):

- Constante de suavizado `k = 60`.
- Para cada lista (semántica y léxica), a cada chunk en la posición `rank` (1-indexado) se le suma `1 / (k + rank)`.
- Se ordenan los IDs por puntuación RRF acumulada y se toman los `topK` primeros.

```
score(chunk) = Σ_listas  1 / (k + rank_en_lista)
```

## Filtrado por categoría / intención

- La intención se calcula en `AppState._classifyIntent` (`app_state.dart:154-168`) y se pasa como `category` a `retrieve`.
- En las consultas SQL, si `category != 'general'` se filtra `KnowledgeChunks.categoria == category` (`database_service.dart:232-234`, `264-266`).

## Prompt final

Desde B0 lo construye el núcleo: `Asistente.construirPrompt`
(`packages/vierordt_core/lib/src/asistente.dart`). El mensaje del usuario se
arma así:

1. Resultados de las herramientas deterministas (`Herramientas`), si aplican.
2. `CONTEXTO DE TUS DOCUMENTOS:` con cada fragmento como
   `Fragmento N (documento, pág. P): texto`, acotado a 2000 caracteres
   (`ConfigAsistente.maxContextoChars`) en orden de relevancia; `FIN DEL CONTEXTO.`
3. Si hay código, la convención `// archivo: ruta` para «Ver y aplicar».
4. `Pregunta: <texto>`.

Las instrucciones de Vierordt (`instruccionesVierordt`, en
`lib/services/core/nucleo_app.dart`) + la memoria van como turno de sistema, y
`PromptBuilder` añade el historial recortado en la plantilla del modelo. El
resultado exacto está congelado en `packages/vierordt_core/test/fixtures/prompts_b0.json`.

## Flujo Mermaid completo

```mermaid
sequenceDiagram
    participant AS as AppState
    participant RAG as RagService
    participant OE as OnnxEmbedder
    participant DB as DatabaseService
    participant LLM as Asistente (vierordt_core)

    AS->>RAG: retrieve(text, topK=3, category)
    alt ONNX activo
        RAG->>OE: encode(query) -> 384-dim
        RAG->>DB: searchCandidateChunksFTS(limit=25)
        RAG->>RAG: coseno + umbral 0.25 (semántico)
        RAG->>DB: searchRelevantChunks (léxico)
        RAG->>RAG: RRF (k=60) -> topK
    else ONNX inactivo
        RAG->>DB: searchRelevantChunks (TF-IDF + FTS)
    end
    RAG-->>AS: List<KnowledgeChunk>
    AS->>LLM: chat(history, text, ragContext, intent)
    LLM->>LLM: _buildFullMessage + system prompt
```

## Migración de embeddings

`RagService.migrateEmbeddings` (`rag_service.dart:181-204`) re-indexa los chunks con dimensión distinta de 384 usando ONNX. **No se invoca desde ningún punto de `lib/`** (ver defecto **F14** en `docs/09-known-issues.md`).
