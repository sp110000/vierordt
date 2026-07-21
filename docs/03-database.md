# 03 · Base de datos

> Fuente: `lib/services/database/tables.dart`, `daos.dart`, `database.dart`, `lib/services/database_service.dart`.

## Motor

- **ORM:** `drift` (^2.15.0) con generación de código (`build_runner` + `drift_dev`).
- **Backend:** SQLite nativo (`NativeDatabase`, `sqlite3_flutter_libs`).
- **Búsqueda de texto completo:** FTS5.
- **Fichero:** `vierordt_v2.db` en `getApplicationDocumentsDirectory()` (`database.dart:79-85`).
- **Versión de esquema:** `schemaVersion = 1` (`database.dart:36`).

## Tablas

Definidas en `tables.dart`. Todas usan `id` de tipo `TEXT` como clave primaria (UUID generado con `uuid`).

### `Conversations` (`ConversationEntry`)
| Columna | Tipo | Notas |
|---------|------|-------|
| id | TEXT | PK |
| title | TEXT | |
| createdAt | DateTime | |
| updatedAt | DateTime | |
| messageCount | INTEGER | default 0 |

### `Messages` (`MessageEntry`)
| Columna | Tipo | Notas |
|---------|------|-------|
| id | TEXT | PK |
| conversationId | TEXT | FK → Conversations.id |
| role | TEXT | `user` / `assistant` / `system` |
| content | TEXT | |
| timestamp | DateTime | |
| sources | TEXT? | JSON con nombres de documentos fuente |

### `Documents` (`DocumentEntry`)
| Columna | Tipo | Notas |
|---------|------|-------|
| id | TEXT | PK |
| name | TEXT | |
| path | TEXT | ruta física o `internal://seed` |
| chunkCount | INTEGER | default 0 |
| addedAt | DateTime | |
| sizeKb | INTEGER | default 0 |

### `KnowledgeChunks` (`KnowledgeChunkEntry`)
| Columna | Tipo | Notas |
|---------|------|-------|
| id | TEXT | PK |
| documentId | TEXT | FK → Documents.id |
| documentName | TEXT | desnormalizado |
| content | TEXT | texto del fragmento |
| chunkIndex | INTEGER | |
| embedding | TEXT | **vector serializado como JSON** |
| categoria | TEXT? | `tratamiento` / `diagnostico` / `protocolo` / `general` |
| metadata | TEXT? | JSON (p. ej. `{"section": ...}`) |

### `AuditLogs` (`AuditLogEntry`)
| Columna | Tipo | Notas |
|---------|------|-------|
| id | TEXT | PK |
| messageId | TEXT | FK → Messages.id |
| userQuery | TEXT | consulta del usuario |
| aiResponse | TEXT | respuesta generada |
| modelUsed | TEXT | etiqueta del motor |
| ragChunksIds | TEXT? | IDs de chunks usados (CSV) |
| timestamp | DateTime | |

## Relaciones

```mermaid
erDiagram
    Conversations ||--o{ Messages : contiene
    Documents ||--o{ KnowledgeChunks : contiene
    Messages ||--o| AuditLogs : audita
    KnowledgeChunks ||..|| knowledge_chunks_fts : "indexado por trigger"
```

- `Messages.conversationId → Conversations.id`
- `KnowledgeChunks.documentId → Documents.id`
- `AuditLogs.messageId → Messages.id`

## Índices y FTS5

Definidos en `database.dart` dentro de `MigrationStrategy.onCreate`:

- Tabla virtual `knowledge_chunks_fts` con `content` y `tokenize="porter unicode61"` (`database.dart:47-51`).
- **Triggers de sincronización**:
  - `knowledge_chunks_ai` (AFTER INSERT) → inserta en el índice FTS.
  - `knowledge_chunks_ad` (AFTER DELETE) → elimina del índice FTS.
  - `knowledge_chunks_au` (AFTER UPDATE) → elimina + reinserta.

> ⚠️ Los triggers insertan `new.id` (UUID de texto) en el `rowid` de FTS5 (entero). Ver defecto **F1** en `docs/09-known-issues.md`.

La búsqueda por palabras clave se hace vía `KnowledgeDao.searchFts` (`daos.dart:50-57`):
```sql
SELECT rowid FROM knowledge_chunks_fts WHERE content MATCH ? ORDER BY rank
```
El query se transforma uniendo palabras con `AND`.

## Embeddings y similitud

- Los embeddings se guardan como **JSON string** en `KnowledgeChunks.embedding` (`tables.dart:48`).
- `DatabaseService.generateEmbedding` produce un vector **TF-IDF de 46 dimensiones** sobre términos médicos (`database_service.dart:94-112`).
- `DatabaseService.cosineSimilarity` calcula similitud coseno y **retorna 0 si las longitudes difieren** (`database_service.dart:114-124`).

## Migraciones

- `schemaVersion = 1`; `MigrationStrategy` solo define `onCreate` (no hay `onUpgrade`).
- La estrategia de "migración" aplicada fue **renombrar el fichero** a `vierordt_v2.db` para forzar una base nueva (`database.dart:82-84`).
- Cualquier cambio de esquema futuro requerirá incrementar `schemaVersion` e implementar `onUpgrade`.

## Semilla de conocimiento

En el primer arranque, si no hay documentos, se cargan **15 fragmentos médicos** y un documento `Guía de Atención Primaria Rural` con `path: internal://seed` (`database_service.dart:35-91`). La categoría de cada fragmento se infiere por palabras clave (`inferCategory`, `database_service.dart:68-74`).

## Flujo de persistencia

```mermaid
flowchart TD
    A[AppState] -->|createDocument / saveChunk| DBS[DatabaseService]
    A -->|saveMessage / saveAuditLog| DBS
    DBS -->|DAO| DAO[ConversationsDao / KnowledgeDao / AuditDao]
    DAO --> DB[(SQLite)]
    DB -->|trigger AFTER INSERT/UPDATE/DELETE| FTS[(knowledge_chunks_fts)]
    RAG[RagService] -->|searchFts / searchCandidateChunksFTS| DBS
```

Puntos de escritura relevantes:
- `saveMessage` recalcula `messageCount` de la conversación por conteo real (`database_service.dart:192-204`).
- `saveChunk` actualiza `chunkCount` del documento (`database_service.dart:300-310`).
- `deleteDocument` borra chunks (FK) y, si el `path` no es `internal://`, intenta borrar el fichero físico (`database_service.dart:160-184`).
