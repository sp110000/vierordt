// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// packages/vierordt_core/lib/src/motor.dart
//
// MOTOR de texto visto desde el núcleo: prepara el modelo y genera tokens a
// partir de un prompt ya formateado. En la app lo implementa un adaptador
// sobre `ModelManager` (llama.cpp nativo, fllama en iOS, wllama en web).
//
// Es la costura por la que, si algún día se decide, entraría un motor remoto:
// el núcleo no asume que el motor sea local. Esa decisión NO está tomada
// (Vierordt es offline por diseño) y no hay ninguna implementación remota.

import 'chat_template.dart';
import 'generation_trace.dart';

/// Parámetros de muestreo pedidos para una generación.
///
/// `null` en un campo = el valor del motor. ⚠️ Hoy los motores de la app usan
/// valores fijos y **no** aplican estos campos (se conectan en P3, tras el
/// salto de ABI de B3); se registran en la huella como lo pedido.
class Muestreo {
  final double? temperatura;
  final int? maxTokens;
  final double? topP;

  const Muestreo({this.temperatura, this.maxTokens, this.topP});

  /// Los valores del motor.
  static const Muestreo delMotor = Muestreo();

  bool get esDelMotor =>
      temperatura == null && maxTokens == null && topP == null;

  Map<String, Object?> toJson() => {
        if (temperatura != null) 'temperatura': temperatura,
        if (maxTokens != null) 'maxTokens': maxTokens,
        if (topP != null) 'topP': topP,
      };
}

/// Lo que el núcleo necesita de un motor de inferencia.
abstract interface class MotorTexto {
  /// Prepara el modelo para generar (carga perezosa si hace falta).
  ///
  /// Devuelve `false` si no hay modelo disponible. Puede lanzar si la carga
  /// falla; quien llama decide si eso es «sin modelo» o un error.
  Future<bool> preparar({GenerationTrace? traza});

  /// Plantilla de chat del modelo cargado (válida tras [preparar]).
  ChatTemplate get plantilla;

  /// Tamaño de contexto del modelo, en tokens.
  int get contexto;

  /// Identidad del modelo cargado para la huella: el SHA-256 si se conoce,
  /// si no su nombre; `null` si no hay modelo.
  String? get modeloId;

  /// Genera a partir de [prompt] (ya en la plantilla del modelo).
  ///
  /// Cancelar la suscripción detiene la generación.
  Stream<String> generar(String prompt,
      {Muestreo muestreo = Muestreo.delMotor, GenerationTrace? traza});
}
