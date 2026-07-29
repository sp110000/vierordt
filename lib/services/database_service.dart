// lib/services/database_service.dart
import 'dart:convert';
import 'package:uuid/uuid.dart';
import 'package:logging/logging.dart';
import 'package:drift/drift.dart';

import 'database_exports.dart' as drift;
import '../models/conversation.dart';
import '../models/message.dart';
import '../models/knowledge_chunk.dart';
import 'intent_classifier.dart';
import 'platform/file_ops.dart';
import 'vector_math.dart';
import 'ranking_util.dart';
import 'citation_util.dart';
import '../models/source_citation.dart';

class DatabaseService {
  static final DatabaseService instance = DatabaseService._();
  DatabaseService._();

  final _log = Logger('DatabaseService');

  late final drift.AppDatabase _db;

  /// Inicialización en curso o terminada. Hace [initialize] **idempotente**.
  ///
  /// Sin esto, una segunda llamada construía un `AppDatabase` **nuevo sobre el
  /// mismo fichero** antes de fallar al reasignar el `late final`. Drift avisa
  /// de ello por un motivo serio: dos instancias sobre el mismo ejecutor
  /// producen condiciones de carrera que pueden **corromper la base de datos**,
  /// que aquí contiene información clínica (PHI). Además, la reasignación
  /// lanzaba `LateInitializationError` dentro del `FutureProvider` de
  /// `main.dart`, dejando la app sin arrancar.
  Future<void>? _initialization;

  /// Abre la base de datos y siembra el conocimiento médico si hace falta.
  /// Llamarla varias veces es seguro: devuelve siempre la misma inicialización.
  Future<void> initialize() => _initialization ??= _initializeOnce();

  Future<void> _initializeOnce() async {
    _db = drift.AppDatabase();
    // Comprobar si el conocimiento semilla ya existe para evitar duplicados.
    final countExp = _db.documents.id.count();
    final docCount = await (_db.selectOnly(_db.documents)
          ..addColumns([countExp]))
        .map((row) => row.read(countExp))
        .getSingle();
    if (docCount == 0) {
      await _seedMedicalKnowledge();
    }
  }

  // Mantiene la instancia de la DB de Drift para tests si es necesario.
  drift.AppDatabase get db => _db;

  Future<void> _seedMedicalKnowledge() async {
    const uuid = Uuid();
    final docId = uuid.v4();
    final now = DateTime.now();

    final medicalChunks = [
      // Contenido de los chunks... (se mantiene igual)
      'TRAUMA Y EMERGENCIAS: En trauma mayor, aplicar protocolo ABCDE. Airway: mantener vía aérea permeable, usar maniobra frente-mentón o tracción mandibular si hay sospecha de lesión cervical. Breathing: evaluar ventilación, buscar neumotórax a tensión (desviación traqueal, ausencia unilateral de murmullo vesicular). Circulation: control de hemorragias externas con presión directa, acceso venoso periférico 2 vías de grueso calibre.',
      'SEPSIS Y SHOCK SÉPTICO: Criterios SOFA. Manejo inicial (Bundle 1h): hemocultivos antes de antibióticos, antibioticoterapia empírica de amplio espectro, lactato sérico, resucitación con cristaloides 30ml/kg IV si hipotensión o lactato >4mmol/L. Norepinefrina como vasopresor de primera línea. Meta: PAM >65mmHg, diuresis >0.5ml/kg/h.',
      'INFARTO AGUDO DE MIOCARDIO (IAM): Síntomas: dolor precordial irradiado, diaforesis, náuseas, disnea. ECG: supra ST en ≥2 derivadas contiguas. Manejo MONA: Morfina (dolor severo), Oxígeno (si SatO2<94%), Nitratos (contraindicado si PAS<90 o uso de sildenafil), Aspirina 300mg masticada. HBPM o heparina no fraccionada. Traslado urgente para reperfusión.',
      'CRISIS HIPERTENSIVA: Urgencia: PAS>180 o PAD>120 sin daño orgánico agudo. Reducir 25% en primeras 2h con captopril 25mg SL o labetalol VO. Emergencia: mismas cifras CON daño orgánico (ACV, EAP, disección aórtica). Nitroprusiato IV o labetalol IV. Reducir no más del 25% en primera hora. NUNCA reducción brusca.',
      'DESHIDRATACIÓN EN PEDIATRÍA: Leve (<5%): TRO. Moderada (5-10%): TRO intensiva 50-100ml/kg en 2-4h. Severa (>10%): SSN 20ml/kg IV en 20min, repetir hasta estabilizar. Signos de alarma: ojos hundidos, fontanela deprimida, signo del pliegue positivo, llanto sin lágrimas, oliguria. Calcular déficit: peso actual - peso estimado sano.',
      'MALARIA: Diagnóstico: gota gruesa o test rápido (RDT). Malaria no complicada P. vivax: cloroquina 25mg/kg en 3 días + primaquina (verificar G6PD). P. falciparum no complicada: artemeter-lumefantrina (Coartem) 6 dosis en 3 días. Malaria grave: artesunato IV 2.4mg/kg a las 0, 12, 24h, luego cada 24h. Criterios gravedad: alteración conciencia, convulsiones, anemia severa Hb<7, insuficiencia renal.',
      'DENGUE: Fases: febril (días 1-3), crítica (días 4-5, riesgo extravasación), recuperación (días 6-7). Signos alarma: dolor abdominal intenso, vómitos persistentes, sangrado mucosas, letargia, hepatomegalia >2cm, hematocrito elevado + caída plaquetas. Dengue grave: extravasación severa, sangrado mayor, afectación orgánica. Manejo: hidratación, monitoreo estricto, NO AINE ni aspirina.',
      'ATENCIÓN DEL PARTO: Fase activa: >4cm + 2 contracciones en 10min. Expulsivo: pujo con contracciones. Alumbramiento: activo (oxitocina 10UI IM tras salida fetal, tracción controlada del cordón, masaje uterino). Signos alarma materna: PAS>160 o PAD>110, cefalea, fosfenos, edema, proteinuria. Eclampsia: sulfato de magnesio 4g IV en 20min + infusión 1g/h.',
      'ANTIBIÓTICOS ESENCIALES EN ÁREA RURAL: Amoxicilina: infecciones respiratorias, otitis, sinusitis. Penicilina benzatínica: faringitis estreptocócica, sífilis. Ciprofloxacino: ITU complicada, infecciones gastrointestinales. Metronidazol: infecciones anaerobias, Giardia, Trichomonas. Doxiciclina: rickettsia, brucelosis, Chlamydia. Ceftriaxona: meningitis, gonorrea, infecciones graves ambulatorias.',
      'CONVULSIONES Y STATUS EPILÉPTICO: Primera medida: posición lateral de seguridad, proteger de traumatismos, NO introducir objetos en boca. Si >5min: diazepam 0.3mg/kg IV (máx 10mg) o midazolam 10mg IM. Si persiste >10min: fenitoína 20mg/kg IV a 50mg/min o valproato 40mg/kg IV. Investigar causa: glucemia, electrolitos, temperatura, tóxicos.',
      'NEUMONÍA ADQUIRIDA EN COMUNIDAD: Adultos: evaluar CURB-65 (confusión, urea>7, FR>30, PA<90/60, edad>65). Score 0-1: ambulatorio amoxicilina 1g c/8h. Score 2: hospitalización. Score ≥3: UCI. Niños: amoxicilina VO en la mayoría. Signos hospitalización: SatO2<92%, taquipnea severa, tiraje, apnea, mala tolerancia oral.',
      'MANEJO DE HERIDAS EN CAMPO: Limpieza: irrigación coposa con SSN a presión. Desbridamiento de tejido necrótico. Cierre primario: heridas limpias <6h. Cierre diferido: heridas sucias, mordeduras, >6h. Profilaxis tetánica: si >5 años desde última dosis o herida sucia. Antibióticos profilácticos: mordeduras (amoxicilina-clavulanato), heridas contaminadas con tierra/heces.',
      'ENFERMEDAD DIARREICA AGUDA: EDA acuosa: TRO (SRO), zinc 20mg/día por 10-14 días en <5 años. EDA con sangre (disentería): ciprofloxacino 500mg c/12h x5días o azitromicina 500mg x3días. Cólera sospechado: tetraciclina 500mg c/6h x3días o azitromicina. Indicaciones hospitalización: deshidratación grave, íleo paralítico, paciente >70 años o inmunocomprometido.',
      'MORDEDURA DE SERPIENTE: Inmovilizar miembro, retirar anillos/ropa ajustada. NO torniquete, NO incisión-succión, NO hielo. Trasladar urgente manteniendo miembro a nivel del corazón. Suero antiofídico (SAO): indicado si hay signos sistémicos (coagulopatía, neurotoxicidad, necrosis progresiva). Dosis SAO: 5-20 viales IV según gravedad, diluido en SSN 250ml a pasar en 1h.',
      'FIEBRE EN PEDIATRÍA: <3 meses: hospitalización y estudio completo siempre. 3-36 meses sin foco: evaluar riesgo alto/bajo con criterios Rochester. Antipiréticos: paracetamol 15mg/kg c/6h o ibuprofeno 10mg/kg c/8h (>6m). Señales alarma: petequias/púrpura (meningococcemia), rigidez nucal, fontanela abombada, decaimiento extremo, fiebre >5 días sin foco.',
    ];

    // Semilla ATÓMICA: documento + 15 fragmentos en una sola transacción.
    // Si la app se cierra a mitad, la transacción no se confirma y `docCount`
    // sigue en 0, por lo que la semilla se reintenta COMPLETA en el próximo
    // arranque. Antes el documento se insertaba primero (chunkCount=15) y un
    // cierre a mitad dejaba un documento con menos fragmentos reales que nunca
    // se reparaba (docCount>0 impedía volver a sembrar).
    await _db.transaction(() async {
      await _db.knowledgeDao.insertDocument(drift.DocumentEntry(
        id: docId,
        name: 'Guía de Atención Primaria Rural',
        path: 'internal://seed',
        chunkCount: 15,
        addedAt: now,
        sizeKb: 128,
      ));

      for (int i = 0; i < medicalChunks.length; i++) {
        final chunkId = uuid.v4();
        final category = IntentClassifier.classify(medicalChunks[i]);
        await _db
            .into(_db.knowledgeChunks)
            .insert(drift.KnowledgeChunksCompanion.insert(
              id: chunkId,
              documentId: docId,
              documentName: 'Guía de Atención Primaria Rural',
              content: medicalChunks[i],
              chunkIndex: i,
              // Sin embedding semántico en la siembra: la recuperación léxica
              // (FTS5/BM25) ya encuentra estos chunks. `migrateEmbeddings`
              // rellena el vector ONNX (384-dim) cuando el motor semántico
              // se active.
              embedding: jsonEncode(const <double>[]),
              categoria: Value(category),
              metadata: const Value(null), // Usar Value() para campos nulos
            ));
      }
    });
  }

  /// Similitud de coseno para la rama semántica (embeddings ONNX).
  /// Delega en `VectorMath` (Dart puro).
  static double cosineSimilarity(List<double> a, List<double> b) =>
      VectorMath.cosineSimilarity(a, b);

  // ─── Conversations ─────────────────────────────────────
  Future<List<Conversation>> getConversations() async {
    final entries = await _db.conversationsDao.getAllConversations();
    return entries.map(Conversation.fromDriftEntry).toList();
  }

  Future<Conversation> createConversation(String title) async {
    const uuid = Uuid();
    final entry = drift.ConversationEntry(
      id: uuid.v4(),
      title: title,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      messageCount: 0, // Argumento requerido que faltaba
    );
    await _db.conversationsDao.insertConversation(entry);
    return Conversation.fromDriftEntry(entry);
  }

  Future<void> updateConversationTitle(String id, String title) async {
    await _db.conversationsDao.updateConversation(
      drift.ConversationsCompanion(
        id: Value(id),
        title: Value(title),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> deleteConversation(String id) async {
    await _db.conversationsDao.deleteConversation(id);
  }

  /// Elimina un documento y todos sus fragmentos asociados de la base de datos.
  Future<void> deleteDocument(String id) async {
    try {
      // 1. Obtener la ruta del archivo antes de borrar los registros
      final doc = await (_db.select(_db.documents)
            ..where((t) => t.id.equals(id)))
          .getSingleOrNull();
      // Si el documento no existe, no hay nada que hacer.
      if (doc == null) return;

      final path = doc.path;

      // 2. Eliminar el archivo físico si no es un recurso semilla (internal://).
      //    En web es un no-op (no hay ficheros en disco); ver platform/file_ops.
      if (!path.startsWith('internal://')) {
        await deleteFileIfExists(path);
      }

      // 3. Eliminar de la base de datos (los chunks primero por la clave foránea)
      await (_db.delete(_db.knowledgeChunks)
            ..where((t) => t.documentId.equals(id)))
          .go();
      await (_db.delete(_db.documents)..where((t) => t.id.equals(id))).go();
    } catch (e, stackTrace) {
      _log.severe('Error al eliminar documento', e, stackTrace);
      rethrow;
    }
  }

  // ─── Messages ──────────────────────────────────────────
  Future<List<ChatMessage>> getMessages(String conversationId) async {
    final entries =
        await _db.conversationsDao.getMessagesForConversation(conversationId);
    return entries.map(ChatMessage.fromDriftEntry).toList();
  }

  /// Guarda un mensaje y devuelve el número real de mensajes de la conversación
  /// (fuente única para mantener sincronizado el contador en memoria).
  Future<int> saveMessage(ChatMessage msg) async {
    await _db.conversationsDao.insertMessage(msg.toDriftEntry());

    // Actualizar contador y fecha de la conversación
    final countExp = _db.messages.id
        .count(filter: _db.messages.conversationId.equals(msg.conversationId));
    final count = await (_db.selectOnly(_db.messages)..addColumns([countExp]))
            .map((row) => row.read(countExp))
            .getSingle() ??
        0;

    await _db.conversationsDao.updateConversation(drift.ConversationsCompanion(
      id: Value(msg.conversationId),
      updatedAt: Value(DateTime.now()),
      messageCount: Value(count),
    ));
    return count;
  }

  /// Recupera las citas (documento + fragmento + id de chunk) que respaldan una
  /// respuesta del asistente.
  ///
  /// **Reutiliza** los IDs de chunk ya guardados en la auditoría
  /// (`AuditLogs.ragChunksIds`) y resuelve el contenido vivo desde
  /// `knowledge_chunks`; no se duplica ningún dato. Si un fragmento ya no existe
  /// (documento borrado) se omite. Devuelve `[]` si no hay auditoría todavía
  /// (p. ej. respuesta aún en streaming) o si el mensaje no usó RAG.
  Future<List<SourceCitation>> getMessageCitations(String messageId) async {
    // 1. Localizar el registro de auditoría más reciente del mensaje.
    final audit = await (_db.select(_db.auditLogs)
          ..where((t) => t.messageId.equals(messageId))
          ..orderBy([
            (t) =>
                OrderingTerm(expression: t.timestamp, mode: OrderingMode.desc)
          ])
          ..limit(1))
        .getSingleOrNull();

    final ids = parseCitedChunkIds(audit?.ragChunksIds);
    if (ids.isEmpty) return [];

    // 2. Cargar solo los fragmentos aún presentes.
    final rows = await (_db.select(_db.knowledgeChunks)
          ..where((t) => t.id.isIn(ids)))
        .get();

    final byId = {
      for (final r in rows)
        r.id: SourceCitation(
          chunkId: r.id,
          documentName: r.documentName,
          content: r.content,
        )
    };

    // 3. Devolver en el orden original (relevancia del RAG).
    return orderCitations(audit?.ragChunksIds, byId);
  }

  /// Guarda un registro detallado para auditoría clínica.
  Future<void> saveAuditLog(Map<String, dynamic> log) async {
    await _db.auditDao.insertAuditLog(drift.AuditLogEntry(
      id: log['id'],
      messageId: log['message_id'],
      userQuery: log['user_query'],
      aiResponse: log['ai_response'],
      modelUsed: log['model_used'],
      ragChunksIds: log['rag_chunks_ids'],
      timestamp: DateTime.parse(log['timestamp']),
    ));
  }

  // ─── Knowledge / RAG ───────────────────────────────────
  /// Recuperación **léxica por BM25** (FTS5). Funciona con cualquier término que
  /// aparezca en los documentos importados —sin vocabulario codificado— porque
  /// BM25 pondera cada palabra por su rareza en el corpus (IDF).
  ///
  /// `searchFts` devuelve los IDs ya ordenados por `rank` (BM25); aquí se cargan
  /// los chunks y se **preserva ese orden** (SQL `IN` no lo garantiza),
  /// limitando a [topK].
  ///
  /// NOTA: [category] ya **no filtra** la recuperación. Filtrar por la categoría
  /// inferida (clasificador de palabras clave) descartaba el fragmento correcto
  /// cuando su categoría no coincidía con la intención de la consulta (p. ej.
  /// "cómo *manejo* una angina" → intención `protocolo` → excluía el fragmento
  /// de angina categorizado como `diagnostico`). La relevancia la decide el
  /// ranking (BM25 + reranking semántico), no la categoría.
  Future<List<KnowledgeChunk>> searchRelevantChunks(String query,
      {int topK = 3, String? category}) async {
    final rankedIds = await _db.knowledgeDao.searchFts(query);
    _log.info(
        '[PIPE] searchRelevantChunks: BM25 candidatos=${rankedIds.length}');
    if (rankedIds.isEmpty) return [];

    final topIds = rankedIds.take(topK * 5).toList();
    final entries = await (_db.select(_db.knowledgeChunks)
          ..where((t) => t.id.isIn(topIds)))
        .get();
    final chunks = entries.map(KnowledgeChunk.fromDriftEntry).toList();

    // Reordenar por el ranking BM25 de FTS5 y limitar a topK.
    final result = orderByIds(chunks, topIds, (c) => c.id).take(topK).toList();
    _log.info(
        '[PIPE] searchRelevantChunks -> ${result.length} chunk(s) por BM25');
    return result;
  }

  /// OPTIMIZACIÓN PARA ONNX: Usa FTS5 para obtener una lista de chunks candidatos.
  ///
  /// Este método actúa como un primer filtro rápido y eficiente. En lugar de
  /// cargar todos los chunks de la base de datos en memoria, solo recupera
  /// aquellos que tienen una alta probabilidad de ser relevantes según la
  /// búsqueda de texto completo. El `RagService` luego puede realizar el
  /// re-ranking semántico (cosine similarity) en esta lista mucho más pequeña.
  Future<List<KnowledgeChunk>> searchCandidateChunksFTS(String query,
      {int limit = 25, String? category}) async {
    // NOTA: searchFts no soporta 'limit'. El filtrado se hace en Dart.
    var candidateIds = await _db.knowledgeDao.searchFts(query);
    _log.info('[PIPE] searchCandidateChunksFTS: FTS candidatos='
        '${candidateIds.length}');
    candidateIds = candidateIds.take(limit).toList();
    if (candidateIds.isEmpty) return [];

    // Sin filtro de categoría: la relevancia la decide el reranking semántico
    // (ver nota en searchRelevantChunks).
    final entries = await (_db.select(_db.knowledgeChunks)
          ..where((t) => t.id.isIn(candidateIds)))
        .get();
    return entries.map(KnowledgeChunk.fromDriftEntry).toList();
  }

  Future<List<KnowledgeDocument>> getDocuments() async {
    final entries = await _db.knowledgeDao.getAllDocuments();
    return entries.map(KnowledgeDocument.fromDriftEntry).toList();
  }

  /// Crea un nuevo registro de documento en la base de datos (v1.3).
  Future<KnowledgeDocument> createDocument(String name,
      {String path = '', int sizeKb = 0}) async {
    final id = const Uuid().v4();
    final now = DateTime.now();
    final entry = drift.DocumentEntry(
      id: id,
      name: name,
      path: path,
      chunkCount: 0,
      addedAt: now,
      sizeKb: sizeKb,
    );
    await _db.knowledgeDao.insertDocument(entry);
    return KnowledgeDocument.fromDriftEntry(entry);
  }

  /// Guarda un fragmento de conocimiento individualmente (v1.3).
  /// Esto permite al AppState generar embeddings uno a uno con ONNX.
  Future<void> saveChunk(KnowledgeChunk chunk) async {
    await _db.into(_db.knowledgeChunks).insert(chunk.toDriftCompanion());

    // Actualizamos el contador de fragmentos en la tabla de documentos
    final countExp = _db.knowledgeChunks.id
        .count(filter: _db.knowledgeChunks.documentId.equals(chunk.documentId));
    final count = await (_db.selectOnly(_db.knowledgeChunks)
              ..addColumns([countExp]))
            .map((row) => row.read(countExp))
            .getSingle() ??
        0;

    await (_db.update(_db.documents)
          ..where((t) => t.id.equals(chunk.documentId)))
        .write(drift.DocumentsCompanion(
      chunkCount: Value(count),
    ));
  }

  // ── NUEVOS MÉTODOS PARA ONNX ──────────────────────────────

  /// Obtiene todos los chunks de conocimiento (útil para re-embedding)
  Future<List<KnowledgeChunk>> getAllChunks({String? category}) async {
    final entries = await _db.knowledgeDao.getAllChunks(category: category);
    return entries.map(KnowledgeChunk.fromDriftEntry).toList();
  }

  /// Actualiza el embedding de un chunk específico
  Future<void> updateChunkEmbedding(
      String chunkId, List<double> embedding) async {
    await (_db.update(_db.knowledgeChunks)..where((t) => t.id.equals(chunkId)))
        .write(drift.KnowledgeChunksCompanion(
            embedding: Value(jsonEncode(embedding))));
  }
}
