// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// packages/vierordt_core/lib/src/asistente.dart
//
// ASISTENTE: los pasos de una respuesta, de la pregunta a los tokens.
//
//   memoria («Recuerda que …») → conocimiento (fragmentos + procedencia) →
//   herramientas deterministas → prompt (instrucciones + memoria + historial
//   + contexto) → motor → tokens + huella
//
// Antes vivían repartidos entre `AppState.sendMessage` y `LLMEngine` (app).
// El producto solo configura el asistente ([ConfigAsistente]) y le pone
// interfaz; guardar mensajes y citas sigue siendo cosa del producto.

import 'dart:async';

import 'package:logging/logging.dart';

import 'chat_template.dart';
import 'conocimiento.dart';
import 'entrada.dart';
import 'generation_trace.dart';
import 'herramientas.dart';
import 'huella.dart';
import 'memoria.dart';
import 'motor.dart';
import 'presupuesto.dart';
import 'prompt_builder.dart';

/// Lo que cada producto decide del asistente.
class ConfigAsistente {
  /// Instrucciones de sistema (identidad y reglas del producto).
  final String instrucciones;

  /// Fragmentos que se piden al conocimiento por pregunta.
  final int topK;

  /// Presupuesto máximo de caracteres del CONTEXTO documental en el prompt.
  ///
  /// Acota el tiempo de **prefill** en gama baja: en un Samsung A24 (4 GB,
  /// solo CPU) ~3 fragmentos de 1024 chars hacían que el prefill superase el
  /// watchdog de 120 s antes del primer token. ~2000 chars ≈ 500 tokens deja
  /// sitio a las instrucciones y a la respuesta dentro de `nCtx=2048`.
  /// (El punto 13 lo hará escalar con el contexto.)
  final int maxContextoChars;

  /// Texto que se devuelve cuando no hay modelo, en vez de simular una
  /// respuesta. Recibe los fragmentos encontrados (para decir que los
  /// documentos sí están indexados).
  final String Function(List<Fragmento> fragmentos) mensajeSinModelo;

  const ConfigAsistente({
    required this.instrucciones,
    required this.mensajeSinModelo,
    this.topK = 3,
    this.maxContextoChars = 2000,
  });
}

/// Resultado de [Asistente.responder].
class Respuesta {
  /// Fragmentos recuperados para la pregunta (con su procedencia), en orden
  /// de relevancia. Se conocen antes de generar: la UI puede mostrar las
  /// fuentes mientras llegan los tokens.
  final List<Fragmento> fuentes;

  /// Tokens de la respuesta. Un solo oyente; la carga del modelo y la
  /// generación empiezan al escuchar. Cancelar la suscripción la detiene,
  /// también durante la carga del modelo.
  final Stream<String> tokens;

  /// Huella de la generación; `null` si no la hubo (sin modelo o cancelada
  /// antes de generar).
  final Future<Huella?> huella;

  const Respuesta(
      {required this.fuentes, required this.tokens, required this.huella});
}

class Asistente {
  static final _log = Logger('Asistente');

  final MotorTexto motor;
  final FuenteConocimiento? conocimiento;
  final FuenteMemoria? memoria;
  final ConfigAsistente config;

  /// Reloj inyectable (las herramientas de fecha lo usan).
  final DateTime Function() reloj;

  Asistente({
    required this.motor,
    required this.config,
    this.conocimiento,
    this.memoria,
    DateTime Function()? reloj,
  }) : reloj = reloj ?? DateTime.now;

  /// Responde a [entrada] dentro de [conversacion] (turnos previos; puede
  /// incluir ya la propia pregunta al final: no se duplica).
  ///
  /// Devuelve en cuanto tiene las fuentes; los tokens llegan por
  /// [Respuesta.tokens].
  Future<Respuesta> responder(Entrada entrada, List<ChatTurn> conversacion,
      {GenerationTrace? traza, Muestreo muestreo = Muestreo.delMotor}) async {
    final gtrace = traza ?? GenerationTrace.disabled();
    final texto = entrada.texto;

    // «Recuerda que …»: se guarda antes de responder, así entra ya en este
    // mismo prompt.
    final recuerdo = extraerRecuerdo(texto);
    if (recuerdo != null) await memoria?.recordar(recuerdo);

    // Cuántos fragmentos caben depende del contexto real del motor.
    final topK = presupuesto(motor.contexto).topK;
    final fragmentos =
        await conocimiento?.recuperar(texto, topK: topK, traza: gtrace) ??
            const <Fragmento>[];
    _log.info('[PIPE] Asistente: ${fragmentos.length} fragmento(s); '
        'fuentes=${fuentesDe(fragmentos)}');
    if (fragmentos.isEmpty) {
      // No es un error: sin documentos se responde en modo conversacional.
      _log.info('[RAG] Sin contexto documental — respuesta conversacional.');
    }

    final huella = Completer<Huella?>();
    return Respuesta(
      fuentes: fragmentos,
      huella: huella.future,
      tokens:
          _tokens(entrada, conversacion, fragmentos, muestreo, gtrace, huella),
    );
  }

  /// Nombres de documento distintos, en orden de aparición.
  static List<String> fuentesDe(List<Fragmento> f) =>
      f.map((c) => c.documento).toSet().toList();

  Stream<String> _tokens(
      Entrada entrada,
      List<ChatTurn> conversacion,
      List<Fragmento> fragmentos,
      Muestreo muestreo,
      GenerationTrace traza,
      Completer<Huella?> huella) {
    late final StreamController<String> salida;
    StreamSubscription<String>? interna;
    var cancelada = false;

    void sinGeneracion() {
      if (!huella.isCompleted) huella.complete(null);
    }

    Future<void> arrancar() async {
      bool listo;
      try {
        listo = await motor.preparar(traza: traza);
      } catch (e, st) {
        _log.severe('Error al preparar el modelo.', e, st);
        traza.phase('motor.sin-modelo', data: {'error': e.runtimeType});
        listo = false;
      }
      if (cancelada) {
        // Se detuvo durante la carga: no se llega a generar.
        sinGeneracion();
        return;
      }
      if (!listo) {
        _log.info('[PIPE] Asistente: sin modelo cargado');
        sinGeneracion();
        salida.add(config.mensajeSinModelo(fragmentos));
        await salida.close();
        return;
      }

      final prompt = construirPrompt(
        texto: entrada.texto,
        conversacion: conversacion,
        fragmentos: fragmentos,
        memoria: memoria?.bloque() ?? '',
        contexto: motor.contexto,
        plantilla: motor.plantilla,
        ahora: reloj(),
      );
      // El coste del prefill lo fija el TAMAÑO DEL PROMPT: se registra con
      // una estimación de tokens para interpretar el tiempo al primer token.
      traza.phase('prompt', data: {
        'chars': prompt.length,
        'estTokens': estimarTokens(prompt),
        'ragChunks': fragmentos.length,
        'historyTurns': conversacion.length,
        'plantilla': motor.plantilla.name,
      });
      final h = Huella.de(
        prompt: prompt,
        modelo: motor.modeloId,
        plantilla: motor.plantilla,
        contexto: motor.contexto,
        muestreo: muestreo,
        origen: entrada.origen,
        fragmentos: [for (final f in fragmentos) f.id],
        fecha: reloj(),
      );
      traza.phase('huella', data: h.toJson());
      huella.complete(h);

      interna = motor.generar(prompt, muestreo: muestreo, traza: traza).listen(
            salida.add,
            onError: salida.addError,
            onDone: salida.close,
          );
    }

    salida = StreamController<String>(
      onListen: () {
        arrancar().catchError((Object e, StackTrace st) {
          sinGeneracion();
          if (!salida.isClosed) {
            salida.addError(e, st);
            salida.close();
          }
        });
      },
      onPause: () => interna?.pause(),
      onResume: () => interna?.resume(),
      onCancel: () {
        cancelada = true;
        // Esperar a la cancelación interna = esperar a que el motor libere
        // el contexto (lo garantiza `GenerationCoordinator`).
        return interna?.cancel();
      },
    );
    return salida.stream;
  }

  /// Reparto del prompt para un motor de [contexto] tokens.
  PresupuestoPrompt presupuesto(int contexto) =>
      PresupuestoPrompt.para(contexto,
          topKBase: config.topK, documentosBase: config.maxContextoChars);

  /// Prompt completo en la plantilla [plantilla]. Función pura: sus salidas
  /// están congeladas en `test/fixtures/prompts_b0.json`.
  String construirPrompt({
    required String texto,
    required List<ChatTurn> conversacion,
    required List<Fragmento> fragmentos,
    required String memoria,
    required int contexto,
    required ChatTemplate plantilla,
    required DateTime ahora,
  }) {
    final p = presupuesto(contexto);
    final builder = PromptBuilder(historyBudgetChars: p.historialChars);
    return builder.build(
      // Instrucciones + lo que el usuario pidió recordar.
      systemPrompt: config.instrucciones + memoria,
      history: conversacion,
      userMessage:
          _mensajeCompleto(texto, fragmentos, ahora, p.documentosChars),
      currentUserMessage: texto,
      template: plantilla,
    );
  }

  /// Pregunta + resultados de herramientas + contexto documental acotado.
  ///
  /// El contexto respeta el orden de relevancia: entran los fragmentos mejor
  /// clasificados hasta agotar [max] caracteres (`PresupuestoPrompt`; con
  /// contexto ≤ 4096, [ConfigAsistente.maxContextoChars]) y, si uno cruza el
  /// límite, se trunca.
  String _mensajeCompleto(
      String texto, List<Fragmento> fragmentos, DateTime ahora, int max) {
    // Herramientas deterministas (cálculos, unidades, fecha): resultados
    // exactos que el modelo solo tiene que usar.
    final herramientas =
        Herramientas.bloque(Herramientas.ejecutar(texto, ahora: ahora));
    if (fragmentos.isEmpty) {
      return herramientas.isEmpty ? texto : '$herramientas\nPregunta: $texto';
    }

    final b = StringBuffer();
    if (herramientas.isNotEmpty) b.writeln(herramientas);
    b.writeln('CONTEXTO DE TUS DOCUMENTOS:');
    var usados = 0;
    var incluidos = 0;
    for (final f in fragmentos) {
      if (usados >= max) break; // presupuesto agotado
      var contenido = f.texto;
      final quedan = max - usados;
      if (contenido.length > quedan) {
        contenido = '${contenido.substring(0, quedan)}…'; // trunca el que cruza
      }
      final donde = f.ubicacion;
      b.writeln('Fragmento ${incluidos + 1} '
          '(${f.documento}${donde == null ? '' : ', $donde'}): '
          '$contenido');
      usados += contenido.length;
      incluidos++;
    }
    if (incluidos < fragmentos.length) {
      _log.info('[PIPE] Contexto RAG acotado: $incluidos/${fragmentos.length} '
          'fragmentos ($usados/$max chars) para limitar el prefill.');
    }
    b.writeln('FIN DEL CONTEXTO.');
    // Con código en el contexto: convención para proponer cambios aplicables
    // (el botón «Ver y aplicar» de los bloques la detecta).
    if (fragmentos.any((f) => f.esCodigo)) {
      b.writeln(
          'Si propones cambios en un archivo del contexto, escribe el archivo '
          'COMPLETO en un bloque de código cuya primera línea sea un '
          'comentario con su ruta, por ejemplo: // archivo: lib/main.dart');
    }
    b.writeln();
    b.writeln(
        'Usa el contexto anterior solo si es pertinente para la pregunta. '
        'Responde directamente, sin repetir la pregunta ni comentar sobre el '
        'idioma.');
    b.write('Pregunta: $texto');
    return b.toString();
  }
}
