# Vierordt — Asistente Médico Offline

Vierordt es una aplicación médica desarrollada en Flutter, diseñada como un asistente de apoyo clínico para profesionales de la salud en entornos con conectividad limitada o nula. Su arquitectura se centra en la ejecución local de modelos de lenguaje (LLMs) y un pipeline de **Recuperación Aumentada por Generación (RAG)** para proporcionar respuestas rápidas y basadas en evidencia.

## Arquitectura General (v2.0 - Multi-Motor + Drift/FTS5)

La versión actual implementa una arquitectura **multi-motor** que permite utilizar diferentes LLMs especializados según la intención de la consulta del usuario. Esto optimiza tanto la precisión de la respuesta como el uso de los recursos del dispositivo. La base de datos ha sido migrada a **Drift** para seguridad de tipos y utiliza **FTS5** para búsquedas de texto ultrarrápidas.

```bash
┌───────────────────────────────────────────────────────────────────────────┐
│                                  Vierordt App UI                          │
│                      (Chat, Knowledge Base, Settings)                     │
└───────────────────────────────────┬───────────────────────────────────────┘
                                    │
                                    ▼
┌───────────────────────────────────────────────────────────────────────────┐
│                                AppState (Provider)                        │
│                      Orquesta el flujo de la aplicación                     │
└───────────────────────────────────┬───────────────────────────────────────┘
                                    │ 1. _classifyIntent(query)
                                    │
                                    ├───────────────────────────────────────┐
                                    │                                       │
                                    ▼ 2. RAG                                ▼ 3. LLM
┌──────────────────────────────┐  ┌───────────────────────────┐   ┌──────────────────────────┐
│          RagService          │  │         LLMEngine         │   │       ModelManager       │
│ (Búsqueda Híbrida: ONNX/FTS5)│  │ (Formateo de Prompt/Lógica) │   │ (Gestor de Ciclo de Vida)│
└──────────────┬───────────────┘  └─────────────┬─────────────┘   └─────────────┬────────────┘
               │                                │ 3a. Selecciona              │
               │ 2a. retrieve(query,            │     ModelId                 │
               │      category=intent)          │                             │
               │                                │                             │ 3b. getContext(id)
               ▼                                ▼                             │    (Lazy Loading)
┌──────────────────────────────┐  ┌───────────────────────────┐   ┌──────────────────────────┐
│       DatabaseService        │  │      Motor Heurístico     │   │      Motores Nativos     │
│   (Drift + FTS5 + SQLite)    │  │ (Fallback si todo falla)  │   │ (llama.cpp via `fllama`) │
└──────────────────────────────┘  └───────────────────────────┘   └──────────────────────────┘
```

## Componentes destacados

- **RAG híbrido**: recuperación semántica (embeddings ONNX MiniLM, 384-dim) + FTS5,
  fusionados con *Reciprocal Rank Fusion*.
- **Tokenizer SentencePiece/Unigram** (`UnigramTokenizer`): normalización NFKC +
  segmentación por Viterbi con los *scores* del modelo. Validado idéntico a la
  referencia de SentencePiece.
- **Descarga de modelos GGUF** (`ModelDownloader`): reanudable (HTTP Range),
  verificación de checksum SHA-256, URLs configurables por modelo.
- **100% offline**: sin telemetría; la única red es la descarga de modelos.

## Estado

Fase 1 de estabilización cerrada (bugs críticos F1/F2/F6 corregidos y verificados;
`flutter analyze` sin issues). Ver `CHANGELOG.md` y `docs/09-known-issues.md`.

## Documentación

La documentación técnica vive en [`docs/`](docs/README.md): arquitectura, base de
datos, pipeline RAG, sistema LLM, servicios, estado, navegación, problemas
conocidos, roadmap y reglas de desarrollo. Guía para Claude Code en `CLAUDE.md`.

## Desarrollo

```bash
flutter pub get                                          # dependencias
dart run build_runner build --delete-conflicting-outputs # regenerar Drift (*.g.dart)
dart format .                                            # formato
flutter analyze                                          # análisis estático
dart test test/unigram_tokenizer_test.dart               # tests de lógica pura
flutter test                                             # tests de widget (requiere sqlite3 nativo)
git lfs pull                                             # materializar modelos .onnx y librerías .so
```

Regeneración de assets del modelo/tokenizer (opcional, en PC con Python):

```bash
pip install transformers torch sentencepiece onnx onnxruntime
python scripts/export_minilm_to_onnx.py
```