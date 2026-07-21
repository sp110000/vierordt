# 10 · Roadmap

> Prioridades derivadas de `docs/09-known-issues.md`. Los identificadores `Fx` referencian ese documento.

## Prioridad global

```mermaid
flowchart LR
    QW[Quick Wins] --> SMALL[Mejoras pequeñas]
    SMALL --> MED[Mejoras medianas]
    MED --> REFAC[Refactor grande]
    REFAC --> FUTURE[Mejoras futuras]
```

## Quick Wins (&lt; 1 hora)

| Acción | Referencia |
|--------|-----------|
| Reemplazar `assert(results.isNotEmpty…)` por un log | F3 · `rag_service.dart:154` |
| Corregir `'IV'`/`'IM'` (mayúsculas) en `medTerms` | F4 · `database_service.dart:100` |
| Eliminar código muerto: `home_screen.dart`, `simple_markdown.dart` | F11 |
| Quitar dependencias sin uso: `shared_preferences`, `syncfusion_flutter_pdfviewer` | F11 |
| Mover `flutter_launcher_icons` / `flutter_native_splash` a `dev_dependencies` | `pubspec.yaml:40-41` |
| Unificar el versionado (pubspec / UI) | Versionado incoherente |
| Retirar el receiver `flutter_downloader` del manifest (o añadir la dep) | F10 |

## Mejoras pequeñas (1–4 horas)

| Acción | Referencia |
|--------|-----------|
| Purgar ejecutables `llama-*` de `jniLibs`, dejar solo `.so` requeridos | F12 |
| Corregir URL/nombre del modelo general y ocultar en UI los motores no disponibles | F2 |
| Persistir el `path` real de los PDFs y copiarlos a almacenamiento propio | F7 |
| Unificar la clasificación de intención en un único `IntentClassifier` | duplicación (`app_state.dart`, `pdf_processor.dart`, `database_service.dart`) |

## Mejoras medianas (1–3 días)

| Acción | Referencia |
|--------|-----------|
| Resolver el bug FTS5 `rowid`/UUID + tests de insert→trigger→search | F1 |
| Corregir el tokenizer (SentencePiece/Unigram) o cambiar a un modelo BERT coherente con WordPiece | F6 |
| Invocar `migrateEmbeddings` al activar ONNX y re-indexar la semilla a 384-dim | F5, F14 |
| Mover embeddings/inferencia a isolates (`compute`) | Rendimiento |
| Verificación por checksum (SHA-256) de los modelos descargados | Seguridad |
| Evaluar cifrado de la base de auditoría | F15 |

## Refactor grande (1–2 semanas)

| Acción | Referencia |
|--------|-----------|
| Introducir inyección de dependencias (get_it/Riverpod), eliminar singletons y `AppState.testMode` | Arquitectura |
| Descomponer `AppState` (397 líneas) y `ModelManager` (492 líneas) por responsabilidad | SRP |
| Suite de tests unitarios (tokenizer, chunking, RRF, máquina de estados) + integración | `docs/09` §Testing |
| Migrar navegación a `go_router` | `docs/08` |

## Mejoras futuras

| Acción | Referencia |
|--------|-----------|
| Streaming real token a token si `fllama` lo soporta | F9 |
| Índice vectorial nativo (p. ej. sqlite-vec) en lugar de coseno en Dart | Rendimiento |
| Soporte multi-ABI (`armeabi-v7a`, `x86_64`) y verificación de compatibilidad | `jniLibs` solo arm64 |
| `notifyListeners` de grano fino / `Selector` para el streaming | Rendimiento |
| Objetivo estratégico declarado: fine-tuning de modelos médicos latinoamericanos | `settings_screen.dart:213` |
