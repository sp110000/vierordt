// lib/services/llm_engine.dart
// Motor offline puro: fllama (GGUF) o heurístico.

import 'dart:async';
import 'dart:math';
import 'package:logging/logging.dart';
import '../models/knowledge_chunk.dart';
// import 'llm_native.dart'; // Reemplazado por ModelManager
import 'generation_trace.dart';
import 'model_manager.dart'; // Importar el nuevo gestor

/// NOTA: Esta clase ahora asume que ModelManager está disponible.

/// Motor de inferencia lógico.
///
/// Decide qué modelo utilizar para generar la respuesta (Nativo o Heurístico)
/// y gestiona el formateo del Prompt del Sistema médico.
class LLMEngine {
  static final _log = Logger('LLMEngine');

  /// Prompt de sistema que define la personalidad y límites éticos de Vierordt.
  static const String _systemPrompt =
      'Eres Vierordt, un asistente médico clínico especializado en atención '
      'primaria rural y medicina de urgencias con recursos limitados. '
      'Tu misión es apoyar a médicos y personal de salud en zonas rurales de '
      'Colombia y Latinoamérica.\n\n'
      'Principios:\n'
      '- Responde siempre en español, de forma clara y estructurada.\n'
      '- Usa protocolos basados en evidencia (OMS, MSPS Colombia, guías locales).\n'
      '- Basa la respuesta en el CONTEXTO proporcionado cuando sea pertinente y cítalo.\n'
      '- Si el contexto NO responde a la pregunta, dilo explícitamente ("No encontré información específica sobre esto en los documentos") y responde con tu conocimiento clínico general, indicándolo.\n'
      '- Si el contexto parece texto de relleno o no tiene sentido médico, ignóralo.\n'
      '- Indica siempre cuándo derivar o referir al paciente.\n'
      '- Incluye dosis, vías de administración y contraindicaciones relevantes.\n'
      '- Sé conciso: el médico en campo no tiene tiempo para textos largos.\n'
      '- Recuerda que el médico tiene la decisión final. Eres un apoyo, no un reemplazo.\n'
      '- En emergencias, estructura la respuesta con pasos numerados.\n'
      '- Usa negritas (**texto**) para resaltar información crítica.\n\n'
      'Nunca inventes datos clínicos, dosificaciones o estudios. '
      'Si no tienes certeza, dilo claramente.';

  /// Verifica disponibilidad del motor nativo fllama.
  static bool get isNativeAvailable =>
      ModelManager.instance.isModelReady(ModelId.general);

  /// Punto de entrada para obtener una respuesta de la IA.
  ///
  /// Combina el historial, la pregunta actual y los fragmentos RAG.
  static Future<Stream<String>> chat({
    required List<Map<String, String>> history,
    required String userMessage,
    required List<KnowledgeChunk> ragContext,
    required String intent,
    GenerationTrace? trace,
  }) async {
    final gtrace = trace ?? GenerationTrace.disabled();
    final fullMessage = _buildFullMessage(userMessage, ragContext);
    final manager = ModelManager.instance;
    final targetModelId = _intentToModelId(intent);

    // Lógica de selección de modelo con fallback
    ModelId effectiveId = ModelId.general; // Default
    final targetState = manager.getState(targetModelId);

    if (targetState == ModelState.ready ||
        targetState == ModelState.downloaded) {
      effectiveId = targetModelId;
    } else {
      _log.info(
          'Modelo para intent "$intent" (${targetModelId.name}) no disponible. Usando fallback a ${ModelId.general.name}.');
    }

    _log.info('[PIPE] LLM intent="$intent" modelo=${effectiveId.name} '
        'ragContext=${ragContext.length} chunk(s)');

    // 1. Intentar usar un motor nativo (general o especializado)
    try {
      // getContext se encarga del lazy-loading. Se traza aparte porque una
      // carga en frío (mmap de ~1 GB) puede dominar el tiempo percibido y no
      // debe confundirse con un prefill lento.
      final estadoPrevio = manager.getState(effectiveId);
      gtrace.phase('modelo.contexto.inicio',
          data: {'modelo': effectiveId.name, 'estado': estadoPrevio.name});
      final context = await manager.getContext(effectiveId);
      gtrace.phase('modelo.contexto.listo',
          data: {'cargaEnFrio': estadoPrevio != ModelState.ready});

      // Marcar como usado para el auto-unload
      manager.markUsed(effectiveId);

      // Plantilla de chat **ChatML de Qwen2.5**: cada turno se abre con
      // `<|im_start|>{rol}` y se cierra con `<|im_end|>`. (Qwen NO usa `<|end|>`
      // de Phi-3 ni `</s>` de TinyLlama; con la plantilla incorrecta el modelo
      // no distingue los límites de turno y divaga.) El turno del asistente se
      // deja abierto para que el modelo continúe la generación.
      final prompt = '<|im_start|>system\n$_systemPrompt<|im_end|>\n'
          '<|im_start|>user\n$fullMessage<|im_end|>\n'
          '<|im_start|>assistant\n';

      _log.info('[PIPE] LLM: motor NATIVO ${effectiveId.name}, '
          'promptLen=${prompt.length}, contextoIncluido=${ragContext.isNotEmpty}');

      // El coste del prefill lo fija el TAMAÑO DEL PROMPT, así que se registra
      // en la traza junto con una estimación de tokens: es el número con el que
      // se interpreta después el tiempo hasta el primer token.
      gtrace.phase('prompt', data: {
        'chars': prompt.length,
        'estTokens': estimarTokens(prompt),
        'ragChunks': ragContext.length,
      });

      return manager.generateStream(
          contextId: context['contextId'], prompt: prompt, trace: gtrace);
    } catch (e, stackTrace) {
      _log.severe(
          'Error al obtener contexto para ${effectiveId.name}. Reintentando con heurístico.',
          e,
          stackTrace);
      gtrace.phase('motor.fallback-heuristico', data: {'error': e.runtimeType});
      // Si todo falla, caemos al motor de respaldo
    }

    // 2. Offline heurístico (siempre disponible)
    _log.info('[PIPE] LLM: motor HEURÍSTICO (fallback offline)');
    return _offlineDemoStream(userMessage, ragContext);
  }

  /// Presupuesto máximo de caracteres del CONTEXTO RAG inyectado en el prompt.
  ///
  /// Acota el tiempo de **prefill** (evaluación del prompt) en gama baja. En un
  /// Samsung A24 (4 GB, inferencia CPU-only) un contexto de ~3 chunks de 1024
  /// chars hacía que el prefill de un prompt de ~1400 tokens superase el
  /// watchdog de inactividad de 120 s **antes** de emitir el primer token →
  /// `TimeoutException` "sin producir tokens". ~2000 chars ≈ 500 tokens deja
  /// margen holgado para el *system prompt* (~430 tokens) + la respuesta dentro
  /// de `nCtx=2048` y mantiene el prefill manejable sin GPU (prompt total
  /// ≈ 1050 tokens en vez de ~1400).
  ///
  /// FUTURO (docs/10): escalar este presupuesto por **gama de dispositivo**
  /// (más contexto en PC con modelos de frontera; menos en gama baja).
  static const int _maxContextChars = 2000;

  /// Construye el mensaje completo para el LLM, incluyendo el contexto RAG.
  ///
  /// El contexto se **acota** a [_maxContextChars] respetando el orden de
  /// relevancia (RRF): se incluyen los chunks mejor rankeados hasta agotar el
  /// presupuesto y, si un chunk cruza el límite, se trunca. Así el *prefill* no
  /// crece sin control con documentos densos (p. ej. Harrison) en gama baja.
  static String _buildFullMessage(
      String userMessage, List<KnowledgeChunk> ragContext) {
    if (ragContext.isEmpty) return userMessage;

    final buffer = StringBuffer();
    buffer.writeln('CONTEXTO MÉDICO DE APOYO:');
    var usedChars = 0;
    var includedChunks = 0;
    for (int i = 0; i < ragContext.length; i++) {
      if (usedChars >= _maxContextChars) break; // presupuesto agotado
      var content = ragContext[i].content;
      final remaining = _maxContextChars - usedChars;
      if (content.length > remaining) {
        content = '${content.substring(0, remaining)}…'; // trunca el que cruza
      }
      buffer.writeln('Fragmento ${includedChunks + 1}: $content');
      usedChars += content.length;
      includedChunks++;
    }
    if (includedChunks < ragContext.length) {
      _log.info('[PIPE] Contexto RAG acotado: $includedChunks/'
          '${ragContext.length} chunks ($usedChars/$_maxContextChars chars) '
          'para limitar el prefill.');
    }
    buffer.writeln('FIN DEL CONTEXTO.');
    buffer.writeln();
    buffer.writeln(
        'Usa el contexto anterior solo si es clínicamente pertinente. Responde '
        'directamente a la consulta, en español, de forma clínica y concisa. No '
        'repitas la pregunta ni comentes sobre el idioma o la traducción.');
    buffer.write('Consulta médica: $userMessage');
    return buffer.toString();
  }

  /// Mapea el string de intención al enum de modelo correspondiente.
  static ModelId _intentToModelId(String intent) {
    switch (intent) {
      case 'diagnostico':
        return ModelId.diagnostico;
      case 'tratamiento':
        return ModelId.tratamiento;
      case 'protocolo':
        return ModelId.protocolo;
      case 'general':
      default:
        return ModelId.general;
    }
  }

  /// Motor de respaldo (demo/heurístico).
  ///
  /// Simula una respuesta de IA basada en palabras clave predefinidas
  /// y el contenido directo de los fragmentos RAG recuperados.
  static Stream<String> _offlineDemoStream(
      String query, List<KnowledgeChunk> context) async* {
    final response = _buildOfflineResponse(query, context);

    // Simulamos un streaming más natural por caracteres o fragmentos pequeños
    // para evitar problemas con saltos de línea y puntuación.
    final chunks = response.split('');
    String buffer = '';

    for (int i = 0; i < chunks.length; i++) {
      buffer += chunks[i];
      if (i % 4 == 0 || i == chunks.length - 1) {
        // Enviamos grupos de 4 caracteres
        yield buffer;
        buffer = '';
        await Future.delayed(const Duration(milliseconds: 5));
      }
    }
  }

  static String _buildOfflineResponse(
      String query, List<KnowledgeChunk> context) {
    final q = query.toLowerCase();

    if (context.isNotEmpty) {
      final mainContext = context.first.content;
      final extra = context.length > 1
          ? '\n\n**Información adicional:**\n${context[1].content.substring(0, min(250, context[1].content.length))}...'
          : '';
      return '''**Información clínica relevante:**

$mainContext$extra

---
*⚠️ Modo offline básico. Para respuestas más completas, instala el modelo GGUF desde Ajustes.*''';
    }

    if (q.contains('malaria') || q.contains('paludismo')) {
      return '''**Malaria - Protocolo Esencial:**

**Diagnóstico:** Gota gruesa o RDT (test rápido)

**P. vivax no complicada:**
- Cloroquina 25mg/kg en 3 días
- + Primaquina 0.25mg/kg/día x14 días (verificar G6PD)

**P. falciparum no complicada:**
- Artemeter-lumefantrina (Coartem) 6 dosis/3 días

**Criterios de GRAVEDAD → referir urgente:**
- Alteración consciencia, convulsiones
- Anemia severa (Hb <7g/dL)
- Insuficiencia renal, hipoglucemia
- Parasitemia >5%

*Verificar con guías locales del MSPS.*''';
    }

    if (q.contains('sepsis') || q.contains('shock séptico')) {
      return '''**Sepsis - Bundle 1 hora:**

1. **Hemocultivos** (x2 antes de antibióticos)
2. **Antibiótico empírico** de amplio espectro inmediato
3. **Lactato sérico** (>2 = sepsis, >4 = alto riesgo)
4. **Cristaloides** 30ml/kg IV si PAS<90 o lactato>4
5. **Vasopresores** si persiste hipotensión: Norepinefrina

**Metas:**
- PAM ≥65 mmHg
- Diuresis ≥0.5 ml/kg/h
- Lactato en descenso

**⚠️ Referencia urgente si no responde en 2h**''';
    }

    if (q.contains('niño') || q.contains('pediatr') || q.contains('fiebre')) {
      return '''**Fiebre Pediátrica - Evaluación:**

**Por edad:**
- **<3 meses:** Hospitalización SIEMPRE
- **3-36 meses:** Criterios Rochester (riesgo alto/bajo)
- **>36 meses:** Buscar foco clínico

**Antipiréticos:**
- Paracetamol 15mg/kg c/6h
- Ibuprofeno 10mg/kg c/8h (>6 meses)

**Signos de ALARMA:**
- Petequias/púrpura → meningococcemia
- Rigidez nucal, fontanela abombada
- Decaimiento extremo, no consolable
- Fiebre >5 días sin foco''';
    }

    if (q.contains('parto') ||
        q.contains('embarazo') ||
        q.contains('eclampsia')) {
      return '''**Atención del Parto en Zona Rural:**

**Fases:**
- Activa: >4cm + 2 contracciones en 10min
- Expulsivo: pujo con contracciones
- Alumbramiento: oxitocina 10UI IM post-parto

**Señales de alarma materna:**
- PAS>160 o PAD>110
- Cefalea, fosfenos, edema, proteinuria

**Eclampsia:**
- Sulfato de magnesio 4g IV en 20min
- Infusión de mantenimiento 1g/h
- Nifedipino 10mg VO si HTA severa''';
    }

    if (q.contains('dengue')) {
      return '''**Dengue - Manejo por Fase:**

**Fase febril (días 1-3):**
- Paracetamol, NO AINE ni Aspirina
- Hidratación oral abundante

**Fase crítica (días 4-5):**
- Riesgo extravasación plasmática
- Monitoreo hematocrito y plaquetas

**Signos de ALARMA → hospitalizar:**
- Dolor abdominal intenso
- Vómitos persistentes
- Sangrado mucosas
- Decaimiento/letargia
- Hepatomegalia >2cm''';
    }

    return '''**Vierordt — Modo Offline**

Tengo conocimiento médico integrado sobre:
- Trauma y emergencias (ABCDE)
- Sepsis y shock séptico
- Enfermedades tropicales (malaria, dengue)
- Pediatría y deshidratación
- Atención del parto / eclampsia
- Antibióticos esenciales
- Convulsiones y status epiléptico
- Neumonía y EDA
- Mordedura de serpiente

*💡 Para obtener respuestas más completas y razonamiento clínico avanzado, instala el modelo GGUF desde Ajustes.*

*⚠️ Asistente de apoyo clínico. La decisión final es responsabilidad del profesional médico.*''';
  }
}
