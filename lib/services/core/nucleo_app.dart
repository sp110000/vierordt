// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/core/nucleo_app.dart
//
// El núcleo (`packages/vierordt_core`) CONFIGURADO para la app Vierordt: su
// identidad, el mensaje de «sin modelo» y los adaptadores de motor,
// conocimiento y memoria. Sustituye a `LLMEngine`.

import 'package:vierordt_core/vierordt_core.dart';

import '../idioma/idioma.dart';

import 'conocimiento_app.dart';
import 'memoria_app.dart';
import 'motor_app.dart';

/// Prompt de sistema: **identidad de Vierordt**, IA general local.
///
/// Vierordt ejecuta el modelo GGUF que aporta el usuario, así que el prompt no
/// asume un dominio. Fija el nombre y el carácter del asistente, y dos reglas
/// que aplican a todo modelo: honestidad sobre lo que no sabe y uso del
/// contexto documental cuando existe.
///
/// ⚠️ Forma parte del prompt congelado (`test/prompt_golden_test.dart`).
const String instruccionesVierordt =
    'Eres Vierordt, una inteligencia artificial de propósito general que se '
    'ejecuta de forma local y privada en el dispositivo de la persona, sin '
    'conexión a internet. Si te preguntan quién eres, preséntate como '
    'Vierordt.\n\n'
    '- Responde en el mismo idioma en el que te escriba la persona.\n'
    '- Ten en cuenta los mensajes anteriores de la conversación.\n'
    '- Si se te proporciona un CONTEXTO de documentos, básate en él y cítalo '
    'cuando sea pertinente.\n'
    '- Si el contexto no contiene la respuesta, dilo explícitamente y '
    'responde con tu conocimiento general, indicando que lo haces.\n'
    '- Si el contexto no guarda relación con la pregunta, ignóralo.\n'
    '- No inventes datos, cifras, citas ni fuentes. Si no tienes certeza, '
    'dilo claramente. No tienes acceso a internet ni a información en tiempo '
    'real.\n'
    '- Sé conciso; usa listas o pasos numerados cuando aporten claridad y '
    'negritas (**texto**) para lo esencial.';

/// Mensaje cuando no hay modelo: dice **qué falta y cómo resolverlo**, en vez
/// de simular una respuesta del modelo. Si se encontraron fragmentos, aclara
/// que los documentos sí están indexados.
String mensajeSinModeloVierordt(List<Fragmento> fragmentos) {
  final b = StringBuffer()
    ..writeln(t.sinModeloTitulo)
    ..writeln()
    ..writeln(t.sinModeloTexto);
  if (fragmentos.isNotEmpty) {
    b
      ..writeln()
      ..writeln(t.sinModeloDocs(fragmentos.length));
  }
  return b.toString();
}

const ConfigAsistente configVierordt = ConfigAsistente(
  instrucciones: instruccionesVierordt,
  mensajeSinModelo: mensajeSinModeloVierordt,
);

/// El núcleo de la app: un asistente (chat con documentos) y un generador
/// «a secas» (servidor local), sobre el mismo motor.
class NucleoApp {
  NucleoApp._();
  static final NucleoApp instance = NucleoApp._();

  late final Asistente asistente = Asistente(
    motor: MotorApp.instance,
    conocimiento: ConocimientoApp.instance,
    memoria: MemoriaApp.instance,
    config: configVierordt,
  );

  late final Generador generador = Generador(MotorApp.instance);
}
