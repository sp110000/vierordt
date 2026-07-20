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