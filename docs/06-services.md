# 06 · Servicios

> Fuente: `lib/services/`. Todos los servicios son *singletons* o clases con métodos estáticos.

## Inventario

| Servicio | Tipo | Archivo |
|----------|------|---------|
| `DatabaseService` | Singleton (`.instance`) | `database_service.dart` |
| `RagService` | Singleton (`.instance`) | `rag_service.dart` |
| `OnnxEmbedder` | Singleton (`.instance` / `create()`) | `onnx_embedder.dart` |
| `OnnxTokenizer` | Singleton (`.instance` / `create()`) | `onnx_tokenizer.dart` |
| `UnigramTokenizer` | Clase Dart puro (sin Flutter) | `unigram_tokenizer.dart` |
| `IntentClassifier` | Clasificación de intención/categoría (fuente única, Dart puro) | `intent_classifier.dart` |
| `VectorMath` | Similitud de coseno (rama semántica ONNX, Dart puro) | `vector_math.dart` |
| `orderByIds` | Preserva el orden BM25 al cargar chunks (Dart puro) | `ranking_util.dart` |
| `buildFtsMatchQuery` | Construye el `MATCH` de FTS5 (`OR` + sanitización) | `database/fts_query.dart` |
| `ModelManager` | Singleton + `ChangeNotifier` | `model_manager.dart` |
| `GenerationCoordinator` | Serializa/aborta generaciones por contexto (evita "context is busy"); Dart puro | `generation_coordinator.dart` |
| `ConversationExporter` | Exporta una consulta a PDF/texto (Fase 4C) | `conversation_exporter.dart` |
| `FavoritesStore` | Favoritos de consultas en JSON propio (Fase 4D, sin esquema) | `favorites_store.dart` |
| `ModelDownloader` | Descarga reanudable + checksum | `model_downloader.dart` |
| `NucleoApp` | Singleton: `Asistente` + `Generador` del núcleo configurados para la app | `core/nucleo_app.dart` |
| `MotorApp`, `ConocimientoApp`, `MemoriaApp` | Singletons: adaptadores de las interfaces del núcleo | `core/` |
| `PDFProcessor` | Clase con miembros `static` | `pdf_processor.dart` |

## Responsabilidades

### `DatabaseService`
Fachada sobre Drift. Métodos principales:
- Conversaciones: `getConversations`, `createConversation`, `updateConversationTitle`, `deleteConversation`.
- Mensajes: `getMessages`, `saveMessage`, `saveAuditLog`.
- Conocimiento: `searchRelevantChunks`, `searchCandidateChunksFTS`, `getDocuments`, `createDocument`, `saveChunk`, `getAllChunks`, `updateChunkEmbedding`, `deleteDocument`.
- Citas (Fase 4A): `getMessageCitations(messageId)` → `List<SourceCitation>` reutilizando `AuditLogs.ragChunksIds` + `knowledge_chunks` (sin duplicar datos; ver `citation_util.dart` para la lógica pura de parseo/orden).
- Recuperación léxica **BM25** (`searchRelevantChunks`, `searchCandidateChunksFTS` vía FTS5); estático `cosineSimilarity` (rama semántica). *(Se eliminó `generateEmbedding`/TF-IDF de vocabulario fijo — fase RAG-1.)*
- `initialize` + `_seedMedicalKnowledge` (semilla de 15 fragmentos).

### `RagService`
- `init` (carga ONNX), `retrieve` (híbrido + RRF), `_retrieveOnnx`, `encodeText`, `migrateEmbeddings`, `buildContext`, `getSources`, `engineLabel`, `isOnnxActive`.

### `OnnxEmbedder` / `OnnxTokenizer` / `UnigramTokenizer`
- `OnnxEmbedder.encode(text)` → 384-dim (mean pooling + L2).
- `OnnxTokenizer.create()` carga `tokenizer_spm.json` y delega en `UnigramTokenizer`.
- `UnigramTokenizer.encode(text)` → `input_ids`, `attention_mask`, `token_type_ids`
  con tokenización **SentencePiece/Unigram** (NFKC + Viterbi).

### `ModelDownloader`
- `download(...)` descarga reanudable (HTTP Range) + verificación SHA-256 +
  escritura atómica (`.part` → destino). Errores tipificados (`DownloadException`).
  Usado por `ModelManager.downloadModel`. Ver `docs/05-llm-system.md`.

### `ModelManager`
- Descarga/carga/unload de GGUF; auto-unload; `generateStream`. Ver `docs/05-llm-system.md`.

### Núcleo (`packages/vierordt_core`) y `services/core/`
- `NucleoApp.instance.asistente.responder(Entrada, conversación)` → fuentes + tokens + huella (lo usa `AppState.sendMessage`).
- `NucleoApp.instance.generador.generar(mensajes)` → tokens sin instrucciones ni documentos (lo usa `LocalApiServer`).
- Detalle en `docs/01-architecture.md` § Núcleo y `packages/vierordt_core/README.md`.

### `PDFProcessor`
- `processFile(file, fileName)` → `ProcessingResult` (chunks).
- Sub-pasos: extracción (`syncfusion_flutter_pdf`), OCR condicional (`pdfx` rasteriza a PNG + ML Kit vía `InputImage.fromFilePath`), detección de tablas/secciones, limpieza con RegExp, chunking recursivo (`_createChunks` / `_recursiveSplit`), categorización (`IntentClassifier`).

## Dependencias entre servicios

```mermaid
flowchart LR
    AS[AppState] --> DBS[DatabaseService]
    AS --> RAG[RagService]
    AS --> CORE[NucleoApp / Asistente]
    AS --> PDF[PDFProcessor]
    RAG --> DBS
    RAG --> OE[OnnxEmbedder]
    OE --> OT[OnnxTokenizer]
    CORE --> MM[ModelManager]
    CORE --> RAG
    PDF --> DBS
    DBS --> DRIFT[(Drift)]
    MM --> FLLAMA[fllama]
    OE --> ORT[onnxruntime]
```

## Acoplamientos a tener en cuenta

- `RagService` usa métodos **estáticos** de `DatabaseService` (`cosineSimilarity`, `generateEmbedding`) — la lógica de similitud/embedding TF-IDF vive en el servicio de BD (`rag_service.dart:144,172`).
- La clasificación por palabras clave está **duplicada** en `AppState._classifyIntent`, `PDFProcessor._inferCategory` y `DatabaseService._seedMedicalKnowledge.inferCategory` (ver `docs/09-known-issues.md`).
- Todos los consumidores acceden a los servicios por `.instance` (no hay inyección de dependencias).

## Flujo típico de un servicio (importar PDF)

```mermaid
sequenceDiagram
    participant KS as KnowledgeScreen
    participant AS as AppState
    participant PDF as PDFProcessor
    participant RAG as RagService
    participant DBS as DatabaseService

    KS->>AS: pickAndProcessDocument()
    AS->>DBS: createDocument(fileName)
    AS->>PDF: processFile(file, fileName)
    PDF-->>AS: ProcessingResult(chunks)
    loop por cada chunk
        AS->>RAG: encodeText(chunk.content)
        RAG-->>AS: embedding
        AS->>DBS: saveChunk(chunk + embedding)
    end
    AS->>DBS: loadDocuments()
```
