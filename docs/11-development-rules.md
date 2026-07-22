# 11 · Reglas de desarrollo

> Convenciones **observadas en el código actual** + principios recomendados para mantener la coherencia. Cuando una regla es una recomendación (no una práctica ya presente), se indica.

## Convenciones del proyecto (observadas)

| Convención | Evidencia |
|-----------|-----------|
| Idioma de comentarios y textos de UI: **español** | Todo `lib/` |
| Nombres de tipos/métodos: inglés (con algún campo en español, p. ej. `categoria`) | `models/`, `services/` |
| IDs de entidades: **UUID v4** (`package:uuid`) | `database_service.dart`, `app_state.dart` |
| Servicios como **singletons** (`static final instance`, constructor `._()`) | `database_service.dart:15`, `rag_service.dart:34`, `model_manager.dart:39` |
| Estado con **`ChangeNotifier` + Provider** | `app_state.dart`, `main.dart` |
| Persistencia con **Drift**; modelos con `fromDriftEntry`/`toDriftEntry\|Companion` | `models/*`, `services/database/` |
| **Logging** con `package:logging` (no `print`) | `Logger('...')` en cada servicio |
| Colores centralizados en `AppColors` | `app_colors.dart` |
| Embeddings serializados como **JSON en TEXT** | `tables.dart:48`, `knowledge_chunk.dart` |
| Lints: `package:flutter_lints` | `analysis_options.yaml` |
| Assets de modelo/nativos: **Git LFS** | `.gitattributes` |

## Comandos de build (Drift)

El código de base de datos se **genera**. Tras modificar `tables.dart` / `daos.dart` / `database.dart`:

```bash
dart run build_runner build --delete-conflicting-outputs
```

Los archivos `*.g.dart` (`database.g.dart`, `daos.g.dart`) **no se editan a mano**.

## Formato y pruebas

```bash
dart format .                                # formato consistente (ejecutar antes de commitear)
flutter analyze                              # objetivo: "No issues found!"
dart test test/unigram_tokenizer_test.dart   # lógica pura sin Flutter
dart test test/model_downloader_test.dart    # ídem
flutter test                                 # tests de widget/DB (requiere backend nativo sqlite3)
```

- La **lógica pura** (sin dependencias de Flutter) debe ir en clases testeables con
  `dart test` — p. ej. `UnigramTokenizer` y `ModelDownloader`. Es la vía preferida
  para nueva lógica de negocio: no depende del *build* de assets nativos.
- Los tests de widget/DB usan `flutter_test` y requieren que el backend nativo de
  `sqlite3` se pueda construir en el entorno.

## Principios SOLID aplicados al proyecto

- **SRP** — un archivo, una responsabilidad. `AppState` y `ModelManager` ya están sobredimensionados; **no añadir** más responsabilidades ahí. Extraer lógica nueva a un servicio propio.
- **OCP** — para un nuevo *intent*/modelo, hoy hay que tocar varios sitios (`enum ModelId`, `_intentToModelId`, listas de palabras clave). Al ampliar, centralizar en un único punto (ver "clasificación de intención").
- **DIP** — evitar crear nuevas dependencias directas por `.instance` en widgets; preferir pasar el servicio o (a futuro) inyectarlo.
- **DRY** — la clasificación por palabras clave está unificada en `IntentClassifier` (`intent_classifier.dart`); usa esa fuente única, no crees copias.

## Buenas prácticas del repositorio

- Cancelar suscripciones de stream en `dispose`/al salir (patrón de `chat_screen.dart` + `AppState.resetGeneration`).
- Liberar recursos nativos: tensores ONNX (`onnx_embedder.dart`), `TextRecognizer.close()` (`pdf_processor.dart`), contextos y timers (`ModelManager.dispose`).
- Usar `try/catch` con `_log.severe(..., e, stackTrace)` en operaciones de IO/IA.
- Evitar `assert` para control de flujo de runtime (ver F3).

## Cómo agregar una nueva funcionalidad

1. Identificar la capa: ¿UI, estado, servicio o persistencia?
2. Si hay lógica de negocio, va en un **servicio** (no en el widget ni, si se puede evitar, en `AppState`).
3. Exponer el estado necesario en `AppState` y notificar con `notifyListeners()`.
4. Si toca datos persistentes, actualizar `tables.dart` → regenerar Drift → incrementar `schemaVersion` y añadir `onUpgrade`.
5. Añadir/actualizar la documentación en `docs/` correspondiente.
6. Añadir pruebas (mínimo, lógica pura del servicio).

## Cómo escribir un nuevo servicio

```dart
// lib/services/mi_servicio.dart
import 'package:logging/logging.dart';

class MiServicio {
  static final MiServicio instance = MiServicio._();
  MiServicio._();

  final _log = Logger('MiServicio');

  Future<void> init() async {
    // inicialización asíncrona si aplica
  }

  Future<Resultado> hacerAlgo(Entrada e) async {
    try {
      // ... lógica ...
    } catch (err, st) {
      _log.severe('Fallo en hacerAlgo', err, st);
      rethrow; // o retornar un resultado de error explícito
    }
  }
}
```

Reglas:
- Constructor privado + `instance` (coherente con el resto).
- Un `Logger` con el nombre de la clase.
- No mezclar responsabilidades de otra capa (p. ej. no construir widgets).
- Si expone estado observable para la UI de una pantalla concreta, valorar `ChangeNotifier` (como `ModelManager`).

## Cómo escribir una nueva pantalla

```dart
// lib/screens/mi_pantalla.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_colors.dart';
import '../app_state.dart';

class MiPantalla extends StatelessWidget {
  const MiPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: const Text('Mi pantalla')),
      body: /* ... usar `state` ... */ const SizedBox(),
    );
  }
}
```

Reglas:
- Usar `AppColors` (no colores literales dispersos).
- Preferir **una sola** vía de escucha del estado: `context.watch<AppState>()` **o** `ListenableBuilder`, no ambas para el mismo objeto (evitar reconstrucciones dobles, ver `docs/07`).
- Navegar con `Navigator.push(MaterialPageRoute(...))` mientras no se migre a `go_router`.
- Registrar la pantalla en el punto de navegación adecuado (BottomNav en `main.dart` o `push` desde otra pantalla).

## Añadir un nuevo modelo GGUF

1. Añadir/editar la entrada en `ModelManager` (`_defaultModels`) con `fileName`,
   **`url`** (URL completa de descarga), **`sha256`** (checksum, recomendado en
   producción), `displayName`, `estimatedSizeMb` e `isRequired`.
2. Alternativamente, sin recompilar: `ModelManager.instance.configureModels({...})`.
3. Si aplica a un *intent*, mapearlo en `LLMEngine._intentToModelId`.
4. La descarga (reanudable + checksum) la gestiona `ModelDownloader`
   automáticamente. Fija `sha256` para activar la verificación de integridad.

## Manejo de datos sensibles

- No añadir telemetría ni llamadas de red salvo la descarga de modelos (coherente con el enfoque offline declarado).
- Datos clínicos (`AuditLogs`) contienen PHI: no exportarlos sin cifrado ni enviarlos a servicios externos (ver F15).
