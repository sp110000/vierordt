# CLAUDE.md

Guía para Claude Code al trabajar en el repositorio **Vierordt** (asistente médico clínico offline con RAG local, Flutter).

## Qué es este proyecto

- App Flutter offline: chat clínico con RAG local (Drift/SQLite + FTS5), embeddings ONNX (MiniLM) y LLM on-device GGUF vía `fllama`.
- Documentación técnica completa en `docs/` (léela antes de cambios no triviales):
  - `docs/00-project-overview.md` · visión general y dependencias
  - `docs/01-architecture.md` · arquitectura, módulos, patrones
  - `docs/02-folder-structure.md` · mapa de carpetas/archivos
  - `docs/03-database.md` · Drift, tablas, FTS5, migraciones
  - `docs/04-rag-pipeline.md` · embeddings, recuperación híbrida, RRF
  - `docs/05-llm-system.md` · ModelManager, LLMEngine, GGUF
  - `docs/06-services.md` · servicios y dependencias
  - `docs/07-state-management.md` · Provider / AppState
  - `docs/08-navigation.md` · pantallas y flujo
  - `docs/09-known-issues.md` · problemas conocidos (IDs `Fx`)
  - `docs/10-roadmap.md` · prioridades
  - `docs/11-development-rules.md` · convenciones y plantillas

## Reglas de comportamiento

### Fuente de verdad
- **Basa toda afirmación en el código.** No inventes comportamiento, dependencias ni rutas de archivo.
- Al describir un hallazgo, **cita `archivo:línea`**.
- Si algo no se puede verificar leyendo el código (depende de runtime, de red o de un asset LFS no materializado), **dilo explícitamente** y no lo presentes como confirmado.
- Distingue entre "confirmado por lectura", "muy probable (requiere ejecución)", "hipótesis" y "falso positivo" (mismo criterio que `docs/09-known-issues.md`).

### Alcance de los cambios
- No hagas cambios fuera de lo pedido. Prefiere ediciones mínimas y localizadas.
- Antes de "arreglar" algo, comprueba si ya está catalogado en `docs/09-known-issues.md` y respeta su categoría/confianza.
- No elimines la guía médica semilla ni los documentos `internal://` (rompen el RAG mínimo).
- No añadas telemetría ni llamadas de red nuevas: el proyecto es offline por diseño; la única red esperada es la descarga de modelos.
- Los datos de `AuditLogs` pueden contener información clínica (PHI): no los exfiltres ni los envíes a servicios externos.

### Código generado (Drift)
- **No edites** `*.g.dart` (`database.g.dart`, `daos.g.dart`) a mano.
- Tras tocar `services/database/tables.dart|daos.dart|database.dart`, regenera:
  ```bash
  dart run build_runner build --delete-conflicting-outputs
  ```
- Cualquier cambio de esquema exige incrementar `schemaVersion` y añadir `onUpgrade` (hoy solo hay `onCreate`).

### Convenciones (ver `docs/11-development-rules.md`)
- Comentarios y UI en **español**; `Logger` por clase (no `print`).
- Servicios como singletons (`static final instance` + `._()`).
- Estado observable en `AppState` con `notifyListeners()`.
- Colores desde `AppColors`; navegación con `Navigator.push(MaterialPageRoute(...))`.
- No dupliques la clasificación por palabras clave (ya existe en 3 sitios); si trabajas ahí, propón unificarla.
- Una sola vía de escucha del estado por widget (evita `context.watch` + `ListenableBuilder` sobre el mismo objeto).

### Calidad
- Ejecuta análisis estático cuando modifiques Dart:
  ```bash
  flutter analyze
  ```
- Añade o actualiza pruebas para lógica pura (tokenizer, chunking, RRF, máquina de estados de modelos). Los tests están en `test/`.
- No introduzcas `assert` para controlar flujo de runtime (ver `docs/09` F3).

### Antes de dar algo por corregido
- Los defectos F1 (FTS5 `rowid`), F2 (URL de modelo) y F9 (streaming) **requieren ejecución** para confirmarse. No afirmes que están resueltos sin una verificación real (test o ejecución); si no puedes ejecutar, indícalo.

## Comandos útiles

```bash
flutter pub get                                   # dependencias
dart run build_runner build --delete-conflicting-outputs  # regenerar Drift
flutter analyze                                   # lints/estático
flutter test                                      # pruebas
git lfs pull                                      # materializar modelos .onnx y .so
```

## Git

- Rama de trabajo designada: `claude/vierordt-architecture-analysis-s8rw99` (no hagas push a otras ramas sin permiso).
- Commits claros y descriptivos. No abras Pull Requests salvo que se pida explícitamente.
- Assets grandes van por Git LFS (`*.onnx`, `*.so`, `*.dll`, `*.dylib`).

## Límites

- Este es software de **apoyo clínico**: no cambies textos médicos, dosis o protocolos del código sin instrucción explícita del usuario; la responsabilidad clínica es del profesional.
- Si una petición es ambigua o implica un cambio arquitectónico grande, pregunta antes de proceder.
