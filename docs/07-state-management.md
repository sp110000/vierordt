# 07 · Gestión de estado

> Fuente: `lib/main.dart`, `lib/app_state.dart`, y consumidores en `lib/screens/`.

## Mecanismo

- Librería: **`provider`** (`ChangeNotifier` + `ChangeNotifierProvider` / `FutureProvider`).
- Store principal: `AppState extends ChangeNotifier` (`app_state.dart:22`).
- Además, `ModelManager` es un `ChangeNotifier` observado directamente por `ModelManagementScreen` (fuera del árbol de Provider).

## Registro de Providers (`main.dart:63-84`)

```mermaid
flowchart TD
    FP[FutureProvider&lt;DatabaseService&gt;] --> CNP[ChangeNotifierProvider&lt;AppState&gt;]
    CNP --> MA[MaterialApp]
    MA --> MSW[MainScreenWrapper]
    MSW -->|watch DatabaseService| MS[MainScreen]
```

- `FutureProvider<DatabaseService>` ejecuta `databaseService.initialize()` (`main.dart:66-71`).
- `ChangeNotifierProvider(create: (_) => AppState()..init())` (`main.dart:73`).
- `MainScreenWrapper` hace `context.watch<DatabaseService>()` para esperar a que la DB esté lista (`main.dart:94`).

## Estado global expuesto por `AppState`

| Campo | Tipo | Descripción |
|-------|------|-------------|
| `conversations` | `List<Conversation>` | Conversaciones cargadas en memoria |
| `activeConversationId` | `String?` | Conversación abierta |
| `documents` | `List<KnowledgeDocument>` | PDFs de la base de conocimiento |
| `activeMessages` | `List<ChatMessage>` | Mensajes (incluye streaming) |
| `isLoading` | `bool` | Generación/carga en curso |
| `currentIntent` | `String?` | Intención detectada (badge) |
| `nativeModelAvailable` | `bool` | Modelo GGUF general listo |
| `testMode` (static) | `bool` | Evita cargar modelos reales en tests |

## Ciclo de vida (`AppState.init`, `app_state.dart:46-62`)

1. `loadConversations()` + `loadDocuments()`.
2. `RagService.instance.init()` (carga ONNX si está disponible).
3. Si no es `testMode`: `ModelManager.instance.initialize()` y fija `nativeModelAvailable`.
4. `notifyListeners()`.

## Flujo de eventos (envío de mensaje)

```mermaid
sequenceDiagram
    participant UI as ChatScreen
    participant AS as AppState

    UI->>AS: sendMessage(text)
    AS->>AS: isLoading = true; notifyListeners()
    AS->>AS: guarda userMsg; notifyListeners()
    AS->>AS: currentIntent = _classifyIntent(); notifyListeners()
    AS->>AS: retrieve RAG; añade placeholder IA; streamingMessageId=id; notifyListeners()
    loop por cada token del stream
        AS->>AS: copia content al ChatMessage (sin notify); streamingText.value = texto
        AS-->>UI: solo la burbuja activa (ValueListenableBuilder) + auto-scroll
    end
    AS->>AS: onDone: persiste + auditoría; _cleanupGenerationState()
    AS->>UI: notifyListeners()
```

## `notifyListeners` — puntos de emisión

`AppState` invoca `notifyListeners()` en, entre otros: `init`, `loadConversations`, `loadDocuments`, `newConversation`, `loadMessages`, `sendMessage` (al iniciar, tras guardar el mensaje del usuario, al fijar la intención, al añadir el placeholder, en `onDone`/`onError`), `_cleanupGenerationState`, `deleteConversation`.

> ✅ **Grano fino en el streaming (Fase 4E):** la actualización **por token** ya
> **no** emite `notifyListeners()` global (antes reconstruía todos los widgets
> con `watch<AppState>()`, incluidas las pestañas del `IndexedStack` montadas
> bajo el chat). Ahora el token viaja por `AppState.streamingText`
> (`ValueNotifier`), al que escucha solo la **burbuja activa**
> (`ValueListenableBuilder`) y el auto-scroll; el contenido se copia además al
> `ChatMessage` (fuente de verdad para cancelar/finalizar). La `ChatScreen` usa
> un `Selector` de firma mínima para su "cromática". Por token se reconstruye una
> sola burbuja.

## Consumo desde la UI

| Pantalla | Mecanismo |
|----------|-----------|
| `ConversationsScreen` | `context.watch<AppState>()` |
| `ChatScreen` | `context.watch<AppState>()` **y** `state.addListener(_onStateChange)` **y** `ListenableBuilder` |
| `KnowledgeScreen` | `context.watch<AppState>()` + `ListenableBuilder` |
| `SettingsScreen` | `context.watch<AppState>()` + `ListenableBuilder` |
| `ModelManagementScreen` | `_modelManager.addListener(setState)` (observa `ModelManager`, no `AppState`) |

## Cancelación de generación

`AppState` guarda `_currentStreamSubscription` y expone `resetGeneration` / `clearActiveConversation` (`app_state.dart:342-361`). `ChatScreen` cancela al salir vía `PopScope` y en `dispose` (`chat_screen.dart:34-42,78-82`).

## Consideraciones de escalabilidad

- Todo el estado (`conversations`, `documents`, `activeMessages`) se mantiene **en memoria y sin paginación** (`app_state.dart:26-32`).
- Fuentes de verdad duplicadas: el contador `messageCount` se edita en memoria y se recalcula en DB (ver defecto **F8** en `docs/09-known-issues.md`).
