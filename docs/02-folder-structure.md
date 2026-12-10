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
├─ l10n/                         Textos de la interfaz (gen-l10n, configurado en l10n.yaml)
│  ├─ app_es.arb                 Plantilla: español (fuente de las claves)
│  ├─ app_pt.arb · app_fr.arb · app_en.arb
│  └─ generado/                  Clase `Textos` generada (versionada; no editar a mano)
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
│  └─ model_management_screen.dart  Descarga/carga/unload de modelos GGUF
│
├─ widgets/
│  ├─ message_bubble.dart        Burbuja de mensaje (usa flutter_markdown)
│  └─ streaming_dots.dart        Animación "escribiendo…"
│
└─ services/
   ├─ database_exports.dart      Barrel file (re-exporta database/, tables/, daos/)
   ├─ database_service.dart      Fachada Drift + TF-IDF + coseno + semilla
   ├─ rag_service.dart           Pipeline RAG (ONNX + FTS + RRF)
   ├─ onnx_embedder.dart         Wrapper onnxruntime (384-dim)
   ├─ onnx_tokenizer.dart        Carga el asset SPM y delega en UnigramTokenizer
   ├─ unigram_tokenizer.dart     Tokenizer SentencePiece/Unigram (NFKC + Viterbi)
   ├─ model_manager.dart         Ciclo de vida de modelos GGUF (fllama)
   ├─ model_downloader.dart      Descarga reanudable + checksum SHA-256
   ├─ idioma/idioma.dart         Idioma de la interfaz (sistema o elegido), getter global `t`
   ├─ core/                      Núcleo configurado para la app (NucleoApp) y adaptadores
   │                             MotorApp · ConocimientoApp · MemoriaApp
   ├─ pdf_processor.dart         ETL de PDFs (extracción, OCR, chunking)
   └─ database/
      ├─ tables.dart             5 tablas Drift
      ├─ daos.dart               3 DAOs + searchFts
      ├─ database.dart           AppDatabase, FTS5, triggers, migración
      ├─ database.g.dart         Generado por drift_dev (build_runner)
      └─ daos.g.dart             Generado por drift_dev (build_runner)
```

### Paquetes (`packages/`)

```
packages/
├─ vierordt_llm/                 Motor llama.cpp por FFI (Android, Windows, Linux)
└─ vierordt_core/                Núcleo en Dart puro (sin Flutter), bloque B0
   ├─ lib/vierordt_core.dart     Exporta la API pública
   ├─ lib/src/asistente.dart     Asistente.responder: memoria → conocimiento → prompt → motor
   ├─ lib/src/generador.dart     Generación «a secas» (servidor local)
   ├─ lib/src/motor.dart         Interfaz MotorTexto + Muestreo
   ├─ lib/src/conocimiento.dart  Fragmento, Procedencia, FuenteConocimiento
   ├─ lib/src/memoria.dart       FuenteMemoria, extraerRecuerdo
   ├─ lib/src/entrada.dart       Entrada + OrigenEntrada
   ├─ lib/src/huella.dart        Huella de cada generación
   ├─ lib/src/prompt_builder.dart, chat_template.dart, herramientas.dart, generation_trace.dart
   └─ test/                      dart test (motor falso + prompts congelados en fixtures/)
```

## Archivos importantes (detalle)

| Archivo | Puntos clave |
|---------|--------------|
| `main.dart` | `FutureProvider<DatabaseService>` inicializa la DB; `ChangeNotifierProvider(AppState()..init())`; `MainScreen` con `IndexedStack` + `BottomNavigationBar` de 3 pestañas |
| `app_state.dart` | 397 líneas; toda la orquestación de chat/RAG/LLM/persistencia; `StreamSubscription` para cancelar generación |
| `services/database/database.dart` | Creación de FTS5 `knowledge_chunks_fts` + 3 triggers; `schemaVersion = 2` (`onCreate` + `onUpgrade`); fichero `vierordt_v2.db` |
| `services/rag_service.dart` | Búsqueda híbrida + RRF (`k = 60`); umbral coseno `0.25`; `migrateEmbeddings` (no invocado en `lib/`) |
| `services/model_manager.dart` | `enum ModelId`, `enum ModelState`; delega la descarga en `ModelDownloader`; auto-unload cada 5 min |
| `services/pdf_processor.dart` | Chunking recursivo (`chunkSize 1024`, `overlap 200`); OCR condicional; detección de tablas y secciones |
| `assets/models/tokenizer_spm.json` | Tokenizer SentencePiece/Unigram: `[pieza, id HF, score]` + ids especiales |

## Assets

| Asset | Descripción | Bundle |
|-------|-------------|--------|
| `assets/models/minilm.onnx` | Modelo de embeddings (Git LFS, ~470 MB reales) | ✅ |
| `assets/models/tokenizer_spm.json` | Tokenizer SentencePiece/Unigram (~8,4 MB) | ✅ |
| `assets/models/tokenizer_vocab.json` | Vocabulario HF (250.002 tokens, ~5,9 MB) — **intermedio** del script de exportación | ❌ |
| `assets/models/tokenizer_config.json` | Metadatos — **intermedio** del script de exportación | ❌ |

Solo `minilm.onnx` y `tokenizer_spm.json` se incluyen en el bundle (`pubspec.yaml`);
`tokenizer_vocab.json` y `tokenizer_config.json` quedan como intermedios que
produce `scripts/export_minilm_to_onnx.py` (no se cargan en runtime).

## Nativos (Android)

`android/app/src/main/jniLibs/arm64-v8a/` contiene las librerías de llama.cpp (`libllama.so`, `libggml*.so`, `libmtmd.so`, …) usadas por `fllama`, **más varios ejecutables CLI** (`llama-server`, `llama-cli`, `llama-bench`, etc.). Ver nota en `docs/09-known-issues.md`.
