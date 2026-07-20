// lib/services/database_service.dart
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:uuid/uuid.dart';
import 'package:logging/logging.dart';
import 'package:drift/drift.dart';

import 'database_exports.dart' as drift;
import '../models/conversation.dart';
import '../models/message.dart';
import '../models/knowledge_chunk.dart';

class DatabaseService {
  static final DatabaseService instance = DatabaseService._();
  DatabaseService._();

  final _log = Logger('DatabaseService');

  late final drift.AppDatabase _db;

  Future<void> initialize() async {
    _db = drift.AppDatabase();
    // Comprobar si el conocimiento semilla ya existe para evitar duplicados.
    final countExp = _db.documents.id.count();
    final docCount = await (_db.selectOnly(_db.documents)..addColumns([countExp])).map((row) => row.read(countExp)).getSingle();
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

    await _db.knowledgeDao.insertDocument(drift.DocumentEntry(
      id: docId,
      name: 'Guía de Atención Primaria Rural',
      path: 'internal://seed',
      chunkCount: 15,
      addedAt: now,
      sizeKb: 128,
    ));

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

    String inferCategory(String text) {
      final t = text.toLowerCase();
      if (['dosis', 'tratamiento', 'medicamento', 'antibiótico', 'fármaco', 'prescribir', 'amoxicilina', 'cloroquina', 'artemeter', 'sulfato de magnesio'].any(t.contains)) return 'tratamiento';
      if (['diagnóstico', 'diferencial', 'síntomas', 'etiología', 'criterios', 'signos de alarma'].any(t.contains)) return 'diagnostico';
      if (['protocolo', 'guía', 'manejo', 'procedimiento', 'algoritmo', 'abcde', 'bundle'].any(t.contains)) return 'protocolo';
      return 'general';
    }

    for (int i = 0; i < medicalChunks.length; i++) {
      final chunkId = uuid.v4();
      final emb = generateEmbedding(medicalChunks[i]);
      final category = inferCategory(medicalChunks[i]);
      await _db.into(_db.knowledgeChunks).insert(drift.KnowledgeChunksCompanion.insert(
        id: chunkId,
        documentId: docId,
        documentName: 'Guía de Atención Primaria Rural',
        content: medicalChunks[i],
        chunkIndex: i,
        embedding: jsonEncode(emb),
        categoria: Value(category),
        metadata: const Value(null), // Usar Value() para campos nulos
      ));
    }
  }

  /// TF-IDF embedding sobre términos médicos clave.
  static List<double> generateEmbedding(String text) {
    final medTerms = [
      'trauma', 'sepsis', 'shock', 'infarto', 'hipertensión', 'deshidratación',
      'malaria', 'dengue', 'parto', 'antibiótico', 'convulsión', 'neumonía',
      'herida', 'diarrea', 'serpiente', 'fiebre', 'dolor', 'sangrado', 'pediatría',
      'emergencia', 'diagnóstico', 'tratamiento', 'dosis', 'medicamento', 'síntoma',
      'signo', 'manejo', 'protocolo', 'hospitalización', 'urgente', 'mg', 'ml',
      'presión', 'arterial', 'oxígeno', 'hidratación', 'IV', 'IM', 'glucosa',
      'temperatura', 'corazón', 'pulmón', 'riñón', 'hígado', 'cerebro', 'niño',
    ];
    final lower = text.toLowerCase();
    final emb = medTerms.map((term) {
      final count = RegExp(term).allMatches(lower).length;
      return count.toDouble();
    }).toList();
    final norm = sqrt(emb.fold(0.0, (s, v) => s + v * v));
    if (norm == 0) return emb;
    return emb.map((v) => v / norm).toList();
  }

  static double cosineSimilarity(List<double> a, List<double> b) {
    if (a.length != b.length) return 0;
    double dot = 0, normA = 0, normB = 0;
    for (int i = 0; i < a.length; i++) {
      dot += a[i] * b[i];
      normA += a[i] * a[i];
      normB += b[i] * b[i];
    }
    final denom = sqrt(normA) * sqrt(normB);
    return denom == 0 ? 0 : dot / denom;
  }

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
      final doc = await (_db.select(_db.documents)..where((t) => t.id.equals(id))).getSingleOrNull();
      // Si el documento no existe, no hay nada que hacer.
      if (doc == null) return;
      
      final path = doc.path;

      // 2. Eliminar el archivo físico si no es un recurso semilla (internal://)
      if (!path.startsWith('internal://')) {
        final file = File(path);
        if (await file.exists()) {
          await file.delete();
        }
      }

      // 3. Eliminar de la base de datos (los chunks primero por la clave foránea)
      await (_db.delete(_db.knowledgeChunks)..where((t) => t.documentId.equals(id))).go();
      await (_db.delete(_db.documents)..where((t) => t.id.equals(id))).go();
    } catch (e, stackTrace) {
      _log.severe('Error al eliminar documento', e, stackTrace);
      rethrow;
    }
  }

  // ─── Messages ──────────────────────────────────────────
  Future<List<ChatMessage>> getMessages(String conversationId) async {
    final entries = await _db.conversationsDao.getMessagesForConversation(conversationId);
    return entries.map(ChatMessage.fromDriftEntry).toList();
  }

  Future<void> saveMessage(ChatMessage msg) async {
    await _db.conversationsDao.insertMessage(msg.toDriftEntry());
    
    // Actualizar contador y fecha de la conversación
    final countExp = _db.messages.id.count(filter: _db.messages.conversationId.equals(msg.conversationId));
    final count = await (_db.selectOnly(_db.messages)..addColumns([countExp])).map((row) => row.read(countExp)).getSingle() ?? 0;

    await _db.conversationsDao.updateConversation(drift.ConversationsCompanion(
      id: Value(msg.conversationId),
      updatedAt: Value(DateTime.now()),
      messageCount: Value(count),
    ));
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
  Future<List<KnowledgeChunk>> searchRelevantChunks(String query, {int topK = 3, String? category}) async {
    final queryEmb = generateEmbedding(query);

    // 1. Búsqueda ultrarrápida con FTS5 para obtener los IDs de los candidatos.
    //    NOTA: searchFts no soporta 'limit'. El filtrado se hace en Dart.
    //    Pedimos más candidatos para luego re-rankear.
    var candidateIds = await _db.knowledgeDao.searchFts(query);
    candidateIds = candidateIds.take(topK * 5).toList();
    if (candidateIds.isEmpty) return [];

    // 2. Cargar solo los chunks candidatos, aplicando el filtro de categoría.
    final queryBuilder = _db.select(_db.knowledgeChunks)..where((t) => t.id.isIn(candidateIds));
    if (category != null && category != 'general') {
      queryBuilder.where((t) => t.categoria.equals(category));
    }
    final entries = await queryBuilder.get();

    final chunks = entries.map(KnowledgeChunk.fromDriftEntry).toList();

    final scored = chunks.map((c) => MapEntry(c, cosineSimilarity(queryEmb, c.embedding)))
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return scored
        .take(topK)
        .where((e) => e.value > 0.15) // Mayor exigencia para evitar ruido de la guía base
        .map((e) => e.key)
        .toList();
  }

  /// OPTIMIZACIÓN PARA ONNX: Usa FTS5 para obtener una lista de chunks candidatos.
  ///
  /// Este método actúa como un primer filtro rápido y eficiente. En lugar de
  /// cargar todos los chunks de la base de datos en memoria, solo recupera
  /// aquellos que tienen una alta probabilidad de ser relevantes según la
  /// búsqueda de texto completo. El `RagService` luego puede realizar el
  /// re-ranking semántico (cosine similarity) en esta lista mucho más pequeña.
  Future<List<KnowledgeChunk>> searchCandidateChunksFTS(String query, {int limit = 25, String? category}) async {
    // NOTA: searchFts no soporta 'limit'. El filtrado se hace en Dart.
    var candidateIds = await _db.knowledgeDao.searchFts(query);
    candidateIds = candidateIds.take(limit).toList();
    if (candidateIds.isEmpty) return [];

    final queryBuilder = _db.select(_db.knowledgeChunks)..where((t) => t.id.isIn(candidateIds));
    if (category != null && category != 'general') {
      queryBuilder.where((t) => t.categoria.equals(category));
    }
    final entries = await queryBuilder.get();
    return entries.map(KnowledgeChunk.fromDriftEntry).toList();
  }

  Future<List<KnowledgeDocument>> getDocuments() async {
    final entries = await _db.knowledgeDao.getAllDocuments();
    return entries.map(KnowledgeDocument.fromDriftEntry).toList();
  }

  Future<int> getTotalChunks() async {
    final countExp = _db.knowledgeChunks.id.count();
    final result = await (_db.selectOnly(_db.knowledgeChunks)..addColumns([countExp])).map((row) => row.read(countExp)).getSingle() ?? 0;
    return result;
  }

  /// Crea un nuevo registro de documento en la base de datos (v1.3).
  Future<KnowledgeDocument> createDocument(String name, {String path = ''}) async {
    final id = const Uuid().v4();
    final now = DateTime.now();
    final entry = drift.DocumentEntry(
      id: id,
      name: name,
      path: path,
      chunkCount: 0,
      addedAt: now,
      sizeKb: 0,
    );
    await _db.knowledgeDao.insertDocument(entry);
    return KnowledgeDocument.fromDriftEntry(entry);
  }

  /// Guarda un fragmento de conocimiento individualmente (v1.3).
  /// Esto permite al AppState generar embeddings uno a uno con ONNX.
  Future<void> saveChunk(KnowledgeChunk chunk) async {
    await _db.into(_db.knowledgeChunks).insert(chunk.toDriftCompanion());
    
    // Actualizamos el contador de fragmentos en la tabla de documentos
    final countExp = _db.knowledgeChunks.id.count(filter: _db.knowledgeChunks.documentId.equals(chunk.documentId));
    final count = await (_db.selectOnly(_db.knowledgeChunks)..addColumns([countExp])).map((row) => row.read(countExp)).getSingle() ?? 0;
    
    await (_db.update(_db.documents)..where((t) => t.id.equals(chunk.documentId))).write(drift.DocumentsCompanion(
      chunkCount: Value(count),
    ));
  }

  /// Inserta un documento y sus chunks en la base de datos
  Future<void> insertDocumentWithChunks({
    required String name,
    required String path,
    required List<KnowledgeChunk> chunks,
    required int sizeKb,
  }) async {
    const uuid = Uuid();
    final docId = uuid.v4();
    final now = DateTime.now();

    await _db.knowledgeDao.insertDocument(drift.DocumentEntry(id: docId, name: name, path: path, chunkCount: chunks.length, addedAt: now, sizeKb: sizeKb));

    for (int i = 0; i < chunks.length; i++) {
      await _db.into(_db.knowledgeChunks).insert(chunks[i].copyWith(documentId: docId).toDriftCompanion());
    }
  }

  // ── NUEVOS MÉTODOS PARA ONNX ──────────────────────────────

  /// Obtiene todos los chunks de conocimiento (útil para re-embedding)
  Future<List<KnowledgeChunk>> getAllChunks({String? category}) async {
    final entries = await _db.knowledgeDao.getAllChunks(category: category);
    return entries.map(KnowledgeChunk.fromDriftEntry).toList();
  }

  /// Actualiza el embedding de un chunk específico
  Future<void> updateChunkEmbedding(String chunkId, List<double> embedding) async {
    await (_db.update(_db.knowledgeChunks)..where((t) => t.id.equals(chunkId))).write(
      drift.KnowledgeChunksCompanion(embedding: Value(jsonEncode(embedding)))
    );
  }
}