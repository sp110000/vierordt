// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// packages/vierordt_core/lib/src/generador.dart
//
// GENERACIÓN «A SECAS»: mensajes → tokens, sin instrucciones de Vierordt, sin
// documentos y sin memoria. Es lo que necesita quien trae su propia
// conversación completa (el servidor local compatible con OpenAI que usan
// Continue o Cline): meterle los documentos del usuario filtraría contexto
// privado a herramientas de terceros.

import 'chat_template.dart';
import 'generation_trace.dart';
import 'motor.dart';

class Generador {
  final MotorTexto motor;

  const Generador(this.motor);

  /// Formatea [mensajes] en la plantilla del modelo y genera.
  ///
  /// Devuelve `null` si no hay modelo disponible. Si la carga del modelo
  /// lanza, la excepción se propaga (el servidor la convierte en error HTTP).
  Future<Stream<String>?> generar(List<TemplateTurn> mensajes,
      {Muestreo muestreo = Muestreo.delMotor, GenerationTrace? traza}) async {
    if (!await motor.preparar(traza: traza)) return null;
    final prompt = formatChat(motor.plantilla, mensajes);
    return motor.generar(prompt, muestreo: muestreo, traza: traza);
  }
}
