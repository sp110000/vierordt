// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// packages/vierordt_core/lib/src/conocimiento.dart
//
// CONOCIMIENTO: fragmentos de los documentos del usuario y su PROCEDENCIA
// (documento, página, líneas). El núcleo no sabe cómo se guardan ni cómo se
// buscan: lo decide la [FuenteConocimiento] que le da cada producto (en la app,
// Drift + FTS5 + embeddings, ver `lib/services/core/`).

import 'generation_trace.dart';

/// De dónde sale un fragmento: lo que hace falta para citarlo y comprobarlo.
class Procedencia {
  /// Identificador del fragmento en su almacén.
  final String fragmentoId;
  final String documentoId;

  /// Nombre legible del documento.
  final String documento;

  /// Página del PDF (1 = primera), si se conoce.
  final int? pagina;

  /// Ruta y líneas, para fragmentos de código.
  final String? ruta;
  final int? lineaInicio;
  final int? lineaFin;

  const Procedencia({
    required this.fragmentoId,
    required this.documentoId,
    required this.documento,
    this.pagina,
    this.ruta,
    this.lineaInicio,
    this.lineaFin,
  });

  /// Procedencia a partir de los metadatos de un fragmento.
  factory Procedencia.de(
      String id, String documentoId, String documento, Map? m) {
    final esCodigo = m?['tipo'] == 'codigo';
    return Procedencia(
      fragmentoId: id,
      documentoId: documentoId,
      documento: documento,
      pagina: m?['pagina'] is int ? m!['pagina'] as int : null,
      ruta: esCodigo ? m!['ruta'] as String? : null,
      lineaInicio: esCodigo ? m!['lineaInicio'] as int? : null,
      lineaFin: esCodigo ? m!['lineaFin'] as int? : null,
    );
  }

  /// Dónde está dentro del documento («pág. 12», «lib/a.dart · líneas
  /// 10–42»), o `null` si no se sabe (fragmentos indexados antes).
  ///
  /// Es el texto que entra en el prompt y en las citas de la UI: no cambiar
  /// su formato sin regenerar las fixtures (`test/asistente_prompt_test.dart`).
  static String? ubicacionDe(Map? m) {
    if (m == null) return null;
    if (m['tipo'] == 'codigo' && m['ruta'] != null) {
      return '${m['ruta']} · líneas ${m['lineaInicio']}–${m['lineaFin']}';
    }
    if (m['pagina'] != null) return 'pág. ${m['pagina']}';
    return null;
  }
}

/// Un fragmento de conocimiento recuperado para una pregunta.
class Fragmento {
  final String id;
  final String documentoId;
  final String documento;
  final String texto;

  /// Metadatos libres del almacén (`pagina`, `tipo`, `ruta`, …).
  final Map<String, dynamic>? metadata;

  const Fragmento({
    required this.id,
    required this.documentoId,
    required this.documento,
    required this.texto,
    this.metadata,
  });

  Procedencia get procedencia =>
      Procedencia.de(id, documentoId, documento, metadata);

  /// «pág. 4», «lib/a.dart · líneas 1–3» o `null`.
  String? get ubicacion => Procedencia.ubicacionDe(metadata);

  /// ¿Es un fragmento de código fuente?
  bool get esCodigo => metadata?['tipo'] == 'codigo';
}

/// Lo que el núcleo necesita de un almacén de conocimiento.
abstract interface class FuenteConocimiento {
  /// Los [topK] fragmentos más relevantes para [consulta], del más al menos
  /// relevante. Lista vacía = sin documentos o sin coincidencias (no es un
  /// error: se responde en modo conversacional).
  ///
  /// [traza] permite a la fuente anotar sus propias fases (`rag.inicio`,
  /// `rag.fin`) con los datos que solo ella conoce.
  Future<List<Fragmento>> recuperar(String consulta,
      {required int topK, GenerationTrace? traza});
}
