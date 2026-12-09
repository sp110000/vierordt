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
| Núcleo (`packages/vierordt_core`, Dart puro) | `Asistente`, `Generador`, `Huella`, `PromptBuilder`, `Herramientas` + interfaces `MotorTexto`, `FuenteConocimiento`, `FuenteMemoria` | Forma de responder: memoria → conocimiento → herramientas → prompt → motor. Sin Flutter; cada producto lo configura (ver sección «Núcleo») |
| Dominio / Servicios | `RagService`, adaptadores del núcleo (`services/core/`), `ModelManager`, `ModelDownloader`, `PDFProcessor`, `OnnxEmbedder`, `OnnxTokenizer`, `UnigramTokenizer` | Lógica RAG, IA, procesamiento PDF, descargas |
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
| `services/core/nucleo_app.dart` | Núcleo configurado para la app: instrucciones de Vierordt, mensaje «sin modelo», `Asistente` y `Generador` |
| `services/core/{motor,conocimiento,memoria}_app.dart` | Adaptadores de las interfaces del núcleo sobre `ModelManager`, `RagService` y `Memoria` |
| `services/pdf_processor.dart` | Extracción PDF, OCR, limpieza, chunking recursivo, categorización |
| `models/*` | `Conversation`, `ChatMessage`, `KnowledgeChunk`, `KnowledgeDocument`, `ProcessingResult` |

## Núcleo (`packages/vierordt_core`) — bloque B0

Desde B0 la forma de responder vive en un paquete **Dart puro** que no conoce
Flutter ni ninguna pantalla. Cada producto (la app, el servidor local y, más
adelante, el agente o un dispositivo) lo **configura** e implementa sus
interfaces:

```
Productos   AppState (chat con documentos) · LocalApiServer (OpenAI local)
              │ adaptadores: lib/services/core/ (MotorApp, ConocimientoApp, MemoriaApp, NucleoApp)
Núcleo      Asistente · Generador · Huella · Herramientas · PromptBuilder · chat_template
              │ interfaces
Runtime     MotorTexto → ModelManager → InferenceEngine (llama.cpp / fllama / wllama)
            FuenteConocimiento → RagService (FTS5 + e5 + RRF) · FuenteMemoria → Memoria
```

- `Asistente.responder(Entrada, conversación)` hace memoria → búsqueda y
  devuelve **ya** las fuentes (con procedencia: documento, página, líneas); la
  carga del modelo y la generación empiezan al escuchar `Respuesta.tokens`.
  Cancelar la suscripción la detiene, también durante la carga del modelo.
- `Generador.generar(mensajes)` es la generación «a secas» del servidor local:
  la conversación del cliente tal cual, **sin** instrucciones de Vierordt, sin
  documentos y sin memoria del usuario.
- Cada generación produce una `Huella` (versión del núcleo, modelo, plantilla,
  contexto, SHA-256 del prompt, muestreo, origen de la entrada y fragmentos),
  emitida en la traza `[GEN#n] huella …`.
- El prompt está **congelado** por tests (`packages/vierordt_core/test/fixtures/prompts_b0.json`):
  la extracción no cambió ni un byte.
- Guardar mensajes, títulos y citas (`AuditLogs`) sigue en `AppState`: es del
  producto, no del núcleo.

## Flujo de datos (envío de mensaje)

```mermaid
sequenceDiagram
    participant UI as ChatScreen
    participant AS as AppState
    participant A as Asistente (núcleo)
    participant K as ConocimientoApp → RagService
    participant M as MotorApp → ModelManager

    UI->>AS: sendMessage(text)
    AS->>AS: saveMessage(userMsg) + historial
    AS->>A: responder(Entrada(text), historial)
    A->>A: «Recuerda que …» → MemoriaApp
    A->>K: recuperar(text, topK=3)
    K-->>A: List<Fragmento> (con procedencia)
    A-->>AS: Respuesta(fuentes, tokens, huella)
    AS->>UI: burbuja con fuentes
    AS->>A: listen(tokens)
    A->>M: preparar() (carga perezosa)
    A->>A: prompt (instrucciones + memoria + historial + herramientas + contexto)
    A->>M: generar(prompt)
    M-->>AS: tokens (streamingText)
    AS->>AS: saveMessage(final) + saveAuditLog (citas)
```

## Patrones utilizados (presentes en el código)

- **Singleton**: `DatabaseService.instance`, `RagService.instance`, `ModelManager.instance`, `OnnxEmbedder`/`OnnxTokenizer` (constructor privado `._()`).
- **Observer / ChangeNotifier + Provider**: `AppState`, `ModelManager` extienden `ChangeNotifier`.
- **DAO**: `ConversationsDao`, `KnowledgeDao`, `AuditDao` (`@DriftAccessor`).
- **Facade**: `DatabaseService` envuelve la API de Drift.
- **Puertos y adaptadores**: el núcleo define `MotorTexto`, `FuenteConocimiento` y `FuenteMemoria`; la app los implementa en `services/core/`. Un motor remoto sería otra implementación de `MotorTexto` (no existe ni está decidido).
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
    AS --> CORE[Asistente · vierordt_core]
    AS --> PDF[PDFProcessor]
    AS --> DBS[DatabaseService]
    RAG --> DBS
    RAG --> OE[OnnxEmbedder]
    OE --> OT[OnnxTokenizer]
    CORE --> MM
    CORE --> RAG
    PDF --> DBS
    DBS --> DRIFT[(Drift / SQLite / FTS5)]
```

## Observaciones arquitectónicas

- Acoplamiento fuerte por *singletons* concretos → dificulta el *testing* (mitigado con el flag `AppState.testMode`, `app_state.dart:40`).
- El modelo de dominio `KnowledgeChunk` importa `package:drift` (`models/knowledge_chunk.dart:3`) → fuga de infraestructura hacia el dominio.
- `AppState` concentraba la orquestación de la respuesta; desde B0 delega en el núcleo (`Asistente`) y conserva la persistencia y el estado de la UI. Ver `docs/09-known-issues.md` y `docs/11-development-rules.md`.
- El núcleo no usa `KnowledgeChunk` (que importa drift): trabaja con su propio `Fragmento`, y `ConocimientoApp.fragmentoDe` traduce.
