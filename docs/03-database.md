# 03 · Base de datos

> Fuente: `lib/services/database/tables.dart`, `daos.dart`, `database.dart`, `lib/services/database_service.dart`.

## Motor

- **ORM:** `drift` (^2.15.0) con generación de código (`build_runner` + `drift_dev`).
- **Backend:** SQLite nativo (`NativeDatabase`, `sqlite3_flutter_libs`).
- **Búsqueda de texto completo:** FTS5.
- **Fichero:** `vierordt_v2.db` en `getApplicationDocumentsDirectory()` (`database.dart:79-85`).
- **Versión de esquema:** `schemaVersion = 3` (`onCreate` + `onUpgrade`).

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

Definidos en `database.dart` (`_createKnowledgeFts`, invocado desde `onCreate` y `onUpgrade`):

- Tabla virtual `knowledge_chunks_fts` sobre la columna **`search_text`** (no
  sobre `content`) con `tokenize="unicode61 remove_diacritics 2"` (esquema v3).
  `search_text` la calcula `textoIndexable` (`packages/vierordt_core/lib/src/claves.dart`)
  al guardar cada fragmento (`DatabaseService.saveChunk`): cada palabra
  **plegada** (minúsculas, sin tildes ni ligaduras) seguida de su **raíz**
  cuando difiere («férias pedido» → «ferias fer pedido ped»). Es un stemmer
  ligero de sufijos para es/pt/fr/en: sustituye al `porter` de FTS5, que solo
  conocía el inglés. `content` sigue siendo el texto original que se muestra y
  se pasa al modelo.
- **Triggers de sincronización** (usan el `rowid` **entero** de `knowledge_chunks`):
  - `knowledge_chunks_ai` (AFTER INSERT) → `INSERT ... VALUES (new.rowid, new.content)`.
  - `knowledge_chunks_ad` (AFTER DELETE) → `DELETE FROM ... WHERE rowid = old.rowid`.
  - `knowledge_chunks_au` (AFTER UPDATE) → `DELETE` + `INSERT` por `rowid`.

> ✅ **Corregido (F1):** antes se insertaba `new.id` (UUID de texto) en el `rowid` de
> FTS5 (entero), lo que provocaba `datatype mismatch`. Ahora se indexa por el
> `rowid` entero de `knowledge_chunks`. Ver `docs/09-known-issues.md`.

La búsqueda por palabras clave se hace vía `KnowledgeDao.searchFts`, que mapea el
`rowid` de FTS de vuelta al `id` (UUID) con un `JOIN`:
```sql
SELECT kc.id AS id
FROM knowledge_chunks_fts
JOIN knowledge_chunks kc ON kc.rowid = knowledge_chunks_fts.rowid
WHERE knowledge_chunks_fts MATCH ? ORDER BY knowledge_chunks_fts.rank
```
El query se sanitiza con `buildFtsMatchQuery` (`services/database/fts_query.dart`):
cada término informativo se pliega y se entrecomilla como frase FTS5
(escapando comillas internas), se busca también su raíz (`"ferias" OR "fer"`) y
todos se unen con `OR`; BM25 ordena. Esto evita que la puntuación u operadores de FTS5 (`?`, `:`, `*`,
`AND/OR/NOT`…) rompan la sintaxis del `MATCH` (ver **F18** en
`docs/09-known-issues.md`). Además `searchFts` degrada a lista vacía ante
cualquier fallo del motor FTS5 en vez de propagar la excepción.

## Embeddings y similitud

- Los embeddings se guardan como **JSON string** en `KnowledgeChunks.embedding` (`tables.dart:48`).
- `DatabaseService.generateEmbedding` produce un vector **TF-IDF de 46 dimensiones** sobre términos médicos (`database_service.dart:94-112`).
- `DatabaseService.cosineSimilarity` calcula similitud coseno y **retorna 0 si las longitudes difieren** (`database_service.dart:114-124`).

## Migraciones

- `schemaVersion = 3`. `MigrationStrategy` define `onCreate` (crea tablas + FTS) y
  `onUpgrade`. El bloque `from < 3` (`database.dart:37`) añade la columna
  `search_text`, borra el índice FTS, rellena `search_text` de todas las filas
  en una transacción (`_rellenarSearchText`), recrea el índice y lo reconstruye.
  Sustituye al antiguo v1→v2: la reconstrucción v3 también deja bien una base
  v1 (el `rowid` entero de F1). Probado con una base v2 real
  (`test/fixtures/vierordt_esquema_v2.db`, `test/migracion_v3_test.dart`); sin
  verificar sobre una base web ya poblada (`docs/09` M1).
- El fichero de base de datos es `vierordt_v2.db`.
- Cualquier cambio de esquema futuro exige incrementar `schemaVersion` y añadir el
  bloque `onUpgrade` correspondiente.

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
