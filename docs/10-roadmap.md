# 10 · Roadmap

> Prioridades derivadas de `docs/09-known-issues.md`. Los identificadores `Fx` referencian ese documento.

## Estado (tras Fase 1 de estabilización)

**✅ Completado y verificado:**
- Fase 1: F1 (FTS5 `rowid`), F2 (descarga reanudable + checksum + URLs
  configurables), F3 (`assert`), F6/F17 (tokenizer SentencePiece/Unigram), F10,
  F11, build en Flutter stable y limpieza de avisos.
- Fase 2: unificación de `IntentClassifier`, F5+F14 (re-indexado ONNX), F7
  (persistencia de PDFs), F8 (contador), extracción de TF-IDF/coseno a módulo
  puro testeable. `flutter analyze` → 0 issues.

**⏳ Pendiente (Fase 3 en adelante):** F4 (`IV`/`IM`), F9 (streaming real),
F12 (binarios `llama-*`), F15 (cifrado de auditoría), versionado incoherente,
refactors de `AppState`/`ModelManager` (DI), isolates para embeddings/inferencia,
saneo ejecutable de `widget_test.dart`.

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
| ✅ Reemplazar `assert(results.isNotEmpty…)` por un log | F3 |
| ⏳ Corregir `'IV'`/`'IM'` (mayúsculas) en `medTerms` | F4 · `database_service.dart` |
| ✅ Eliminar código muerto: `home_screen.dart`, `simple_markdown.dart` | F11 |
| ✅ Quitar dependencias sin uso: `shared_preferences`, `syncfusion_flutter_pdfviewer` | F11 |
| ✅ Mover `flutter_launcher_icons` / `flutter_native_splash` a `dev_dependencies` | F11 |
| ⏳ Unificar el versionado (pubspec / UI) | Versionado incoherente |
| ✅ Retirar el receiver `flutter_downloader` del manifest | F10 |

## Mejoras pequeñas (1–4 horas)

| Acción | Referencia |
|--------|-----------|
| ⏳ Purgar ejecutables `llama-*` de `jniLibs`, dejar solo `.so` requeridos | F12 |
| ✅ Corregir URL/nombre del modelo general (descarga reanudable + checksum) | F2 |
| ✅ Persistir el `path` real de los PDFs y copiarlos a almacenamiento propio | F7 |
| ✅ Unificar la clasificación de intención en un único `IntentClassifier` | (Fase 2) |

## Mejoras medianas (1–3 días)

| Acción | Referencia |
|--------|-----------|
| ✅ Resolver el bug FTS5 `rowid`/UUID (verificado a nivel SQL) | F1 |
| ✅ Tokenizer SentencePiece/Unigram correcto (paridad 140/140) | F6 |
| ✅ Invocar `migrateEmbeddings` al activar ONNX y re-indexar la semilla a 384-dim | F5, F14 |
| ⏳ Mover embeddings/inferencia a isolates (`compute`) | Rendimiento |
| ✅ Verificación por checksum (SHA-256) de los modelos descargados | F2 |
| ⏳ Evaluar cifrado de la base de auditoría | F15 |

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
