# 08 · Navegación

> Fuente: `lib/main.dart`, `lib/screens/`.

## Modelo de navegación

- **Imperativo**, con `Navigator.push(MaterialPageRoute(...))`. **No** se usan rutas nombradas ni `go_router`.
- Contenedor raíz: `MainScreen` con `BottomNavigationBar` de 4 destinos sobre `IndexedStack` (preserva el estado de cada pestaña) — `main.dart`.

## Pantallas

| Pantalla | Archivo | Rol | Se abre desde |
|----------|---------|-----|---------------|
| `MainScreen` | `main.dart` | Contenedor con BottomNav | Raíz (`home:`) |
| `ConversationsScreen` | `conversations_screen.dart` | Lista de consultas (crear/borrar) | Pestaña 0 |
| `KnowledgeScreen` | `knowledge_screen.dart` | Biblioteca de PDFs | Pestaña 1 |
| `ToolsScreen` | `tools/tools_screen.dart` | Índice de herramientas clínicas | Pestaña 2 |
| `SettingsScreen` | `settings_screen.dart` | Estado del motor / info | Pestaña 3 |
| `ChatScreen` | `chat_screen.dart` | Conversación + input | `push` desde ConversationsScreen (`onOpenChat`) |
| Pantallas de herramientas | `tools/*_screen.dart` | Dosis / Glasgow / CURB-65 / Goteo IV | `push` desde ToolsScreen |
| `ModelManagementScreen` | `model_management_screen.dart` | Gestión de modelos GGUF | `push` desde SettingsScreen |

## Pestañas del BottomNavigationBar (`main.dart:142-167`)

| Índice | Icono | Etiqueta |
|--------|-------|----------|
| 0 | `chat_bubble` | Chat |
| 1 | `menu_book` | Conocimiento |
| 2 | `calculate` | Herramientas |
| 3 | `settings` | Ajustes |

## Mapa de navegación

```mermaid
flowchart TD
    MS[MainScreen · BottomNav]
    MS -->|tab 0| CONV[ConversationsScreen]
    MS -->|tab 1| KNOW[KnowledgeScreen]
    MS -->|tab 2| SET[SettingsScreen]
    CONV -->|onOpenChat push| CHAT[ChatScreen]
    SET -->|push| MODELS[ModelManagementScreen]
    CHAT -->|pop / PopScope| CONV
    MODELS -->|pop| SET
```

## Flujo de usuario

### Iniciar una consulta
1. Pestaña **Chat** → botón `+` (`conversations_screen.dart:50-53`) → `_newChat` crea la conversación y llama `onOpenChat`.
2. `MainScreen.openChat` hace `push` a `ChatScreen(conversationId)` (`main.dart:122-127`).
3. En `ChatScreen`, `initState` carga los mensajes y añade un listener (`chat_screen.dart:26-31`).
4. Al escribir y pulsar enviar → `AppState.sendMessage`.
5. Al salir, `PopScope`/`dispose` cancela la generación en curso (`chat_screen.dart:34-42,78-82`).

### Gestionar conocimiento
1. Pestaña **Conocimiento** → FAB "Añadir PDF" → `AppState.pickAndProcessDocument`.
2. Eliminación con diálogo de confirmación; los documentos `internal://` no se pueden borrar (candado) — `knowledge_screen.dart:48-75`.

### Gestionar modelos
1. Pestaña **Ajustes** → "Gestionar Modelos de IA" → `push` a `ModelManagementScreen` (`settings_screen.dart:125-129`).
2. Botones según estado del modelo (Descargar / Cancelar / Cargar / Eliminar / Reintentar).

## Notas

- El paso de navegación a `ChatScreen` se hace por *callback* (`onOpenChat`), no por rutas.
- `ChatScreen` obtiene `AppState` desde Provider (no recibe el estado por parámetro) — `main.dart:124-125`.
