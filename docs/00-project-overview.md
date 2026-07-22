# 00 · Visión general del proyecto

> Toda la información de este documento procede exclusivamente del código fuente del repositorio (`pubspec.yaml`, `lib/`, `android/`, `README.md`, `assets/`).

## Objetivo del proyecto

**Vierordt** es un **asistente médico clínico 100 % offline** con un pipeline **RAG** (Retrieval-Augmented Generation) local.

- Descripción declarada: *"Asistente médico clínico offline con RAG local."* (`pubspec.yaml:2`)
- Público objetivo (definido en el *system prompt*): médicos y personal de salud en **atención primaria rural y medicina de urgencias con recursos limitados** en **Colombia y Latinoamérica** (`lib/services/llm_engine.dart:21-38`).
- Enfoque: ejecución local de un LLM (llama.cpp vía `fllama`) + recuperación de conocimiento médico local, **sin telemetría ni conexión a internet** salvo la descarga de modelos (`lib/screens/settings_screen.dart:209`).

## Estado actual

| Dato | Valor | Fuente |
|------|-------|--------|
| Versión declarada (pubspec) | `1.1.0+1` | `pubspec.yaml:4` |
| Versión mostrada en UI (barra) | `v1.5` | `lib/screens/conversations_screen.dart:44` |
| Versión mostrada en Ajustes | `v1.2 (Offline)` | `lib/screens/settings_screen.dart:201` |
| SDK Dart | `>=3.3.0 <4.0.0` | `pubspec.yaml:7` |
| Plataformas con librerías nativas | Solo `arm64-v8a` | `android/app/src/main/jniLibs/arm64-v8a/` |
| Tests | 1 archivo, 8 casos | `test/widget_test.dart` |

> **Nota:** existe una incoherencia de versionado entre `pubspec` (1.1.0), la barra de conversaciones (v1.5) y Ajustes (v1.2). Ver `docs/09-known-issues.md`.

## Tecnologías

| Área | Tecnología | Fuente |
|------|-----------|--------|
| UI | Flutter + Material 3 (`useMaterial3: true`) | `lib/main.dart:41` |
| Gestión de estado | `provider` (ChangeNotifier) | `pubspec.yaml:14` |
| Base de datos | `drift` sobre SQLite + FTS5 | `lib/services/database/database.dart` |
| LLM on-device | `fllama` (llama.cpp / GGUF) | `pubspec.yaml:20` |
| Embeddings | `onnxruntime` (MiniLM 384-dim) + tokenizer **SentencePiece/Unigram** en Dart | `lib/services/onnx_embedder.dart`, `unigram_tokenizer.dart` |
| PDF / OCR | `syncfusion_flutter_pdf`, `pdfx`, `google_mlkit_text_recognition` | `lib/services/pdf_processor.dart` |
| Internacionalización | `intl` (fechas en español) | `lib/main.dart:18` |

## Flujo general

```mermaid
flowchart TD
    U[Usuario] --> UI[UI Flutter: Chat / Conocimiento / Ajustes]
    UI --> AS[AppState · ChangeNotifier]
    AS -->|1 clasifica intención| IC[_classifyIntent]
    AS -->|2 recuperación| RAG[RagService]
    RAG --> DB[(DatabaseService · Drift + FTS5)]
    RAG --> ONNX[OnnxEmbedder]
    AS -->|3 generación| LLM[LLMEngine]
    LLM --> MM[ModelManager · fllama/GGUF]
    LLM -->|fallback| HEUR[Motor heurístico]
    AS -->|persistencia + auditoría| DB
```

Recorrido de un mensaje (`lib/app_state.dart:174` `sendMessage`):

1. Guarda el mensaje del usuario y actualiza la conversación.
2. Clasifica la intención por palabras clave (`_classifyIntent`).
3. Recupera contexto con `RagService.retrieve(text, topK: 3, category: intent)`.
4. Genera respuesta con `LLMEngine.chat(...)` (stream).
5. Actualiza la UI token a token y persiste la respuesta + registro de auditoría.

## Dependencias principales

| Paquete | Versión | Uso en el código |
|---------|---------|------------------|
| `provider` | ^6.1.2 | Estado global (`main.dart`, `app_state.dart`) |
| `drift` | ^2.15.0 | ORM tipado + FTS5 (`services/database/`) |
| `sqlite3_flutter_libs` | ^0.5.0 | Backend SQLite nativo |
| `fllama` | ^0.0.1 | LLM GGUF on-device (`model_manager.dart`) |
| `onnxruntime` | ^1.4.1 | Inferencia de embeddings (`onnx_embedder.dart`) |
| `syncfusion_flutter_pdf` | ^33.2.0 | Extracción de texto de PDF (`pdf_processor.dart`); 34.x exige Dart ≥3.11 |
| `pdfx` | ^2.6.0 | Rasterización de páginas para OCR (sustituye a `pdf_render`, abandonado) |
| `google_mlkit_text_recognition` | ^0.16.0 | OCR de páginas escaneadas |
| `file_picker` | ^11.0.0 | Selección de PDFs |
| `flutter_markdown` | ^0.7.3 | Render de respuestas (`message_bubble.dart`) |
| `uuid` | ^4.3.0 | IDs de entidades |
| `path` / `path_provider` | ^1.9.0 / ^2.1.5 | Rutas de almacenamiento |
| `http` | ^1.2.1 | Descarga de modelos GGUF (`model_downloader.dart`) |
| `crypto` | ^3.0.0 | Checksum SHA-256 de modelos descargados (`model_downloader.dart`) |
| `unorm_dart` | ^0.3.0 | Normalización NFKC del tokenizer (`unigram_tokenizer.dart`) |
| `intl` | ^0.20.0 | Formato de fechas |
| `logging` | ^1.2.0 | Logging estructurado |

Dev-dependencies destacables: `drift_dev` + `build_runner` (codegen Drift),
`flutter_lints`, `test` (tests de lógica pura con `dart test`),
`flutter_launcher_icons` / `flutter_native_splash` (generación de assets).

> Las dependencias sin uso `shared_preferences` y `syncfusion_flutter_pdfviewer`
> fueron **eliminadas** en la Fase 1 (ver `CHANGELOG.md`).
