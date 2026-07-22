# 01 · Arquitectura

> Basado exclusivamente en el código de `lib/`.

## Patrón arquitectónico

El proyecto usa una **arquitectura por capas con Provider (MVVM ligero)**:

- **UI declarativa** en `screens/` y `widgets/`.
- Un **ViewModel/estado global** único: `AppState extends ChangeNotifier` (`lib/app_state.dart:22`).
- **Servicios de dominio** como *singletons* en `services/`.
- **Persistencia** con Drift (`services/database/`).

No es Clean Architecture estricta (no hay capa de casos de uso ni interfaces de repositorio; los servicios son concretos y accedidos vía `.instance`).

## Capas y responsabilidades

| Capa | Componentes | Responsabilidad |
|------|-------------|-----------------|
| Presentación | `screens/*`, `widgets/*`, `app_colors.dart` | Render, entrada de usuario, navegación |
| Estado | `AppState` | Orquesta el flujo, expone estado observable, notifica a la UI |
| Dominio / Servicios | `RagService`, `LLMEngine`, `ModelManager`, `ModelDownloader`, `PDFProcessor`, `OnnxEmbedder`, `OnnxTokenizer`, `UnigramTokenizer` | Lógica RAG, IA, procesamiento PDF, descargas |
| Persistencia | `DatabaseService`, `services/database/*` | CRUD, FTS5, embeddings TF-IDF, similitud coseno |
| Modelos | `models/*` | Entidades de dominio + mapeo a/desde Drift |

### Responsabilidad de cada módulo (por archivo)

| Archivo | Responsabilidad concreta |
|---------|--------------------------|
| `app_state.dart` | Estado global; carga conversaciones/documentos; `sendMessage`, streaming, auditoría, `_classifyIntent` |
| `services/database_service.dart` | Fachada sobre Drift; `generateEmbedding` (TF-IDF), `cosineSimilarity`, semilla médica, búsqueda FTS+coseno |
| `services/database/tables.dart` | Definición de 5 tablas Drift |
| `services/database/daos.dart` | 3 DAOs (Conversations, Knowledge, Audit) + `searchFts` |
| `services/database/database.dart` | `AppDatabase`, creación FTS5 + triggers, apertura de conexión |
| `services/rag_service.dart` | Recuperación híbrida (ONNX + FTS), Reciprocal Rank Fusion, `encodeText`, `migrateEmbeddings` |
| `services/onnx_embedder.dart` | Inferencia ONNX → vector 384-dim (mean pooling + L2) |
| `services/onnx_tokenizer.dart` | Carga el asset SPM y delega en `UnigramTokenizer` |
| `services/unigram_tokenizer.dart` | Tokenización SentencePiece/Unigram en Dart puro (NFKC + Viterbi) |
| `services/model_manager.dart` | Ciclo de vida de modelos GGUF: estado, carga, unload, auto-unload, generación |
| `services/model_downloader.dart` | Descarga reanudable (HTTP Range) + checksum SHA-256 + escritura atómica |
| `services/llm_engine.dart` | *System prompt*, selección de modelo por intención, construcción de prompt, fallback heurístico |
| `services/pdf_processor.dart` | Extracción PDF, OCR, limpieza, chunking recursivo, categorización |
| `models/*` | `Conversation`, `ChatMessage`, `KnowledgeChunk`, `KnowledgeDocument`, `ProcessingResult` |

## Flujo de datos (envío de mensaje)

```mermaid
sequenceDiagram
    participant UI as ChatScreen
    participant AS as AppState
    participant RAG as RagService
    participant DB as DatabaseService
    participant LLM as LLMEngine
    participant MM as ModelManager

    UI->>AS: sendMessage(text)
    AS->>DB: saveMessage(userMsg)
    AS->>AS: _classifyIntent(text)
    AS->>RAG: retrieve(text, topK, category)
    RAG->>DB: searchCandidateChunksFTS / searchRelevantChunks
    RAG->>RAG: Reciprocal Rank Fusion
    RAG-->>AS: List<KnowledgeChunk>
    AS->>LLM: chat(history, text, ragContext, intent)
    LLM->>MM: getContext(modelId) + generateStream(prompt)
    MM-->>LLM: Stream<String>
    LLM-->>AS: Stream<String>
    AS->>UI: notifyListeners() (token a token)
    AS->>DB: saveMessage(final) + saveAuditLog
```

## Patrones utilizados (presentes en el código)

- **Singleton**: `DatabaseService.instance`, `RagService.instance`, `ModelManager.instance`, `OnnxEmbedder`/`OnnxTokenizer` (constructor privado `._()`).
- **Observer / ChangeNotifier + Provider**: `AppState`, `ModelManager` extienden `ChangeNotifier`.
- **DAO**: `ConversationsDao`, `KnowledgeDao`, `AuditDao` (`@DriftAccessor`).
- **Facade**: `DatabaseService` envuelve la API de Drift.
- **Strategy / Fallback**: `LLMEngine.chat` selecciona motor nativo o heurístico; `RagService` usa ONNX o TF-IDF.
- **DTO / Mapper**: cada modelo implementa `fromDriftEntry` / `toDriftEntry|Companion`.
- **State machine**: `ModelManager` con `enum ModelState` (7 estados).

## Diagrama de dependencias entre módulos

```mermaid
flowchart LR
    subgraph UI
        CS[ChatScreen]
        KS[KnowledgeScreen]
        SS[SettingsScreen]
        MMS[ModelManagementScreen]
    end
    CS --> AS[AppState]
    KS --> AS
    SS --> AS
    MMS --> MM[ModelManager]
    AS --> RAG[RagService]
    AS --> LLM[LLMEngine]
    AS --> PDF[PDFProcessor]
    AS --> DBS[DatabaseService]
    RAG --> DBS
    RAG --> OE[OnnxEmbedder]
    OE --> OT[OnnxTokenizer]
    LLM --> MM
    PDF --> DBS
    DBS --> DRIFT[(Drift / SQLite / FTS5)]
```

## Observaciones arquitectónicas

- Acoplamiento fuerte por *singletons* concretos → dificulta el *testing* (mitigado con el flag `AppState.testMode`, `app_state.dart:40`).
- El modelo de dominio `KnowledgeChunk` importa `package:drift` (`models/knowledge_chunk.dart:3`) → fuga de infraestructura hacia el dominio.
- `AppState` concentra mucha lógica (orquestación + reglas de negocio médicas). Ver `docs/09-known-issues.md` y `docs/11-development-rules.md`.
