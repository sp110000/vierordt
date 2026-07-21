# 02 · Estructura de carpetas

> Mapa derivado del árbol real del repositorio. Solo se documentan carpetas y archivos con contenido relevante para el desarrollo.

## Raíz

| Carpeta / archivo | Qué contiene |
|-------------------|--------------|
| `lib/` | Código Dart de la aplicación |
| `test/` | Pruebas (`widget_test.dart`) |
| `assets/models/` | Modelo ONNX y tokenizer (vía Git LFS para `*.onnx`) |
| `scripts/` | `export_minilm_to_onnx.py` (utilidad de exportación del modelo) |
| `android/` | Proyecto Android + librerías nativas en `jniLibs/arm64-v8a/` |
| `ios/`, `macos/`, `linux/`, `windows/`, `web/` | Runners de plataforma generados por Flutter |
| `pubspec.yaml` | Dependencias y assets |
| `analysis_options.yaml` | Configuración de lints (`package:flutter_lints`) |
| `.gitattributes` | Reglas Git LFS (`*.onnx`, `*.so`, `*.dll`, `*.dylib`) |
| `README.md` | Documentación general (arquitectura v2.0 multi-motor) |

## `lib/` — árbol comentado

```
lib/
├─ main.dart                     Punto de entrada, tema, Providers, BottomNav (MainScreen)
├─ app_state.dart                Estado global (ChangeNotifier) — orquestador
├─ app_colors.dart               Paleta de colores centralizada (AppColors)
│
├─ models/
│  ├─ conversation.dart          Conversation (id, title, createdAt, updatedAt, messageCount)
│  ├─ message.dart               ChatMessage + enum MessageRole {user, assistant, system}
│  ├─ knowledge_chunk.dart       KnowledgeChunk + KnowledgeDocument
│  └─ processing_result.dart     ProcessingResult (chunks + errorMessage)
│
├─ screens/
│  ├─ conversations_screen.dart  Lista de consultas, crear/borrar (Dismissible)
│  ├─ chat_screen.dart           Conversación, input, streaming, badges
│  ├─ knowledge_screen.dart      Biblioteca de PDFs, añadir/eliminar
│  ├─ settings_screen.dart       Estado del motor, arquitectura, info
│  ├─ model_management_screen.dart  Descarga/carga/unload de modelos GGUF
│  └─ home_screen.dart           ⚠️ NO USADO (el propio archivo lo indica, línea 20-22)
│
├─ widgets/
│  ├─ message_bubble.dart        Burbuja de mensaje (usa flutter_markdown)
│  ├─ streaming_dots.dart        Animación "escribiendo…"
│  └─ simple_markdown.dart       ⚠️ NO USADO (sin referencias en lib/)
│
└─ services/
   ├─ database_exports.dart      Barrel file (re-exporta database/, tables/, daos/)
   ├─ database_service.dart      Fachada Drift + TF-IDF + coseno + semilla
   ├─ rag_service.dart           Pipeline RAG (ONNX + FTS + RRF)
   ├─ onnx_embedder.dart         Wrapper onnxruntime (384-dim)
   ├─ onnx_tokenizer.dart        Tokenizer WordPiece en Dart
   ├─ model_manager.dart         Ciclo de vida de modelos GGUF (fllama)
   ├─ llm_engine.dart            Prompt de sistema + selección de motor + heurístico
   ├─ pdf_processor.dart         ETL de PDFs (extracción, OCR, chunking)
   └─ database/
      ├─ tables.dart             5 tablas Drift
      ├─ daos.dart               3 DAOs + searchFts
      ├─ database.dart           AppDatabase, FTS5, triggers, migración
      ├─ database.g.dart         Generado por drift_dev (build_runner)
      └─ daos.g.dart             Generado por drift_dev (build_runner)
```

## Archivos importantes (detalle)

| Archivo | Puntos clave |
|---------|--------------|
| `main.dart` | `FutureProvider<DatabaseService>` inicializa la DB; `ChangeNotifierProvider(AppState()..init())`; `MainScreen` con `IndexedStack` + `BottomNavigationBar` de 3 pestañas |
| `app_state.dart` | 397 líneas; toda la orquestación de chat/RAG/LLM/persistencia; `StreamSubscription` para cancelar generación |
| `services/database/database.dart` | Creación de FTS5 `knowledge_chunks_fts` + 3 triggers; `schemaVersion = 1`; fichero `vierordt_v2.db` |
| `services/rag_service.dart` | Búsqueda híbrida + RRF (`k = 60`); umbral coseno `0.25`; `migrateEmbeddings` (no invocado en `lib/`) |
| `services/model_manager.dart` | 492 líneas; `enum ModelId`, `enum ModelState`; descarga HTTP en streaming; auto-unload cada 5 min |
| `services/pdf_processor.dart` | Chunking recursivo (`chunkSize 1024`, `overlap 200`); OCR condicional; detección de tablas y secciones |
| `assets/models/tokenizer_config.json` | Config del tokenizer: `vocab_size 250002`, tokens `<s>/</s>/<pad>/<unk>`, `max_length 128` |

## Assets

| Asset | Descripción | Fuente |
|-------|-------------|--------|
| `assets/models/minilm.onnx` | Modelo de embeddings (Git LFS, ~470 MB reales) | `.gitattributes`, `pubspec.yaml:67` |
| `assets/models/tokenizer_vocab.json` | Vocabulario (250.002 tokens, ~5,9 MB) | `pubspec.yaml:68` |
| `assets/models/tokenizer_config.json` | Configuración del tokenizer | `pubspec.yaml:69` |

## Nativos (Android)

`android/app/src/main/jniLibs/arm64-v8a/` contiene las librerías de llama.cpp (`libllama.so`, `libggml*.so`, `libmtmd.so`, …) usadas por `fllama`, **más varios ejecutables CLI** (`llama-server`, `llama-cli`, `llama-bench`, etc.). Ver nota en `docs/09-known-issues.md`.
