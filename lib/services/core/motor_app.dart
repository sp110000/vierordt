// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/core/motor_app.dart
//
// Adaptador del MOTOR del núcleo (`MotorTexto`) sobre el `ModelManager` de la
// app: carga perezosa del modelo activo, plantilla detectada, contexto y
// generación serializada por `GenerationCoordinator`.

import 'package:logging/logging.dart';
import 'package:vierordt_core/vierordt_core.dart';

import '../model_manager.dart';

class MotorApp implements MotorTexto {
  MotorApp._();
  static final MotorApp instance = MotorApp._();
  static final _log = Logger('MotorApp');

  /// Un único modelo activo. La elección entre varios es trabajo del futuro
  /// `ModelRouter` (`docs/17-plan-dropgguf.md` §5.4).
  static const ModelId _id = ModelId.general;

  ModelManager get _manager => ModelManager.instance;

  /// Contexto obtenido en el último [preparar].
  double? _contextId;

  @override
  Future<bool> preparar({GenerationTrace? traza}) async {
    final t = traza ?? GenerationTrace.disabled();
    // getContext se encarga de la carga perezosa. Se traza aparte porque una
    // carga en frío (mmap de ~1 GB) puede dominar el tiempo percibido y no
    // debe confundirse con un prefill lento.
    final estadoPrevio = _manager.getState(_id);
    t.phase('modelo.contexto.inicio',
        data: {'modelo': _id.name, 'estado': estadoPrevio.name});
    final ctx = await _manager.getContext(_id);
    t.phase('modelo.contexto.listo',
        data: {'cargaEnFrio': estadoPrevio != ModelState.ready});
    // Marcar como usado para el auto-unload.
    _manager.markUsed(_id);
    _contextId = ctx;
    _log.info('[PIPE] motor ${_id.name} contexto=${ctx != null}');
    return ctx != null;
  }

  /// Plantilla de la familia del modelo cargado (ChatML, Llama 3, Gemma,
  /// Phi-3, Mistral), detectada al cargarlo.
  @override
  ChatTemplate get plantilla => _manager.activeTemplate;

  /// Contexto con el que el núcleo reparte el prompt (`contextoPrompt`).
  @override
  int get contexto => _manager.contextoPrompt;

  /// Nombre y tamaño del fichero. El SHA-256 del modelo cargado no se conoce
  /// hoy (hashear varios GB en cada carga no es aceptable): llegará cuando el
  /// almacén lo guarde al descargar o importar.
  @override
  String? get modeloId {
    final m = _manager.activeModel;
    return m == null ? null : '${m.name}#${m.sizeBytes}';
  }

  /// [muestreo] llega al motor: `vierordt_llm` (ABI 4) lo aplica entero;
  /// wllama y fllama, lo que admiten (ver cada motor).
  @override
  Stream<String> generar(String prompt,
          {Muestreo muestreo = Muestreo.delMotor, GenerationTrace? traza}) =>
      _manager.generateStream(
          contextId: _contextId,
          prompt: prompt,
          trace: traza,
          muestreo: muestreo);
}
