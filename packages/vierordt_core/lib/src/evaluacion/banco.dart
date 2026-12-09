// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// packages/vierordt_core/lib/src/evaluacion/banco.dart
//
// BANCO DE EVALUACIÓN (bloque B1): documentos de prueba y casos con su
// respuesta conocida, en varios idiomas. Es DATO, no código: vive en JSON
// (`packages/vierordt_core/eval/banco_v1.json`) para que hablantes nativos
// puedan añadir casos (lenguas africanas, indígenas…) sin tocar Dart.

import 'dart:convert';
import 'dart:io';

/// Un fragmento de un documento de prueba (equivale a un chunk indexado).
class FragmentoBanco {
  final String id;
  final String texto;
  final int? pagina;

  const FragmentoBanco({required this.id, required this.texto, this.pagina});

  factory FragmentoBanco.desdeJson(Map<String, dynamic> j) => FragmentoBanco(
        id: j['id'] as String,
        texto: j['texto'] as String,
        pagina: j['pagina'] as int?,
      );
}

/// Un documento de prueba.
class DocumentoBanco {
  final String id;
  final String nombre;
  final String idioma;
  final List<FragmentoBanco> fragmentos;

  const DocumentoBanco({
    required this.id,
    required this.nombre,
    required this.idioma,
    required this.fragmentos,
  });

  factory DocumentoBanco.desdeJson(Map<String, dynamic> j) => DocumentoBanco(
        id: j['id'] as String,
        nombre: j['nombre'] as String,
        idioma: j['idioma'] as String,
        fragmentos: [
          for (final f
              in (j['fragmentos'] as List).cast<Map<String, dynamic>>())
            FragmentoBanco.desdeJson(f),
        ],
      );
}

/// Pregunta cuya respuesta está en fragmentos conocidos.
///
/// [tipo] dice qué pone a prueba: `literal` (mismas palabras que el texto),
/// `morfologia` (plural, conjugación, acentos) o `parafrasis` (otras
/// palabras, mismo sentido).
class CasoBusqueda {
  final String id;
  final String idioma;
  final String tipo;
  final String pregunta;
  final List<String> relevantes;

  const CasoBusqueda({
    required this.id,
    required this.idioma,
    required this.tipo,
    required this.pregunta,
    required this.relevantes,
  });

  factory CasoBusqueda.desdeJson(Map<String, dynamic> j) => CasoBusqueda(
        id: j['id'] as String,
        idioma: j['idioma'] as String,
        tipo: j['tipo'] as String,
        pregunta: j['pregunta'] as String,
        relevantes: (j['relevantes'] as List).cast<String>(),
      );
}

/// Pregunta para el asistente completo (búsqueda + modelo).
///
/// [esperado]: la respuesta es correcta si contiene ALGUNO de estos textos
/// (sin distinguir mayúsculas ni acentos). [fuente]: fragmento donde está la
/// respuesta; `null` = pregunta sin documentos (obediencia básica).
class CasoRespuesta {
  final String id;
  final String idioma;
  final String pregunta;
  final List<String> esperado;
  final String? fuente;

  const CasoRespuesta({
    required this.id,
    required this.idioma,
    required this.pregunta,
    required this.esperado,
    this.fuente,
  });

  factory CasoRespuesta.desdeJson(Map<String, dynamic> j) => CasoRespuesta(
        id: j['id'] as String,
        idioma: j['idioma'] as String,
        pregunta: j['pregunta'] as String,
        esperado: (j['esperado'] as List).cast<String>(),
        fuente: j['fuente'] as String?,
      );
}

/// Pregunta que una herramienta determinista debería resolver.
///
/// Acierta si alguna herramienta llamada [herramienta] devuelve un resultado
/// que contiene [esperado].
class CasoHerramienta {
  final String id;
  final String idioma;
  final String pregunta;
  final String herramienta;
  final String esperado;

  const CasoHerramienta({
    required this.id,
    required this.idioma,
    required this.pregunta,
    required this.herramienta,
    required this.esperado,
  });

  factory CasoHerramienta.desdeJson(Map<String, dynamic> j) => CasoHerramienta(
        id: j['id'] as String,
        idioma: j['idioma'] as String,
        pregunta: j['pregunta'] as String,
        herramienta: j['herramienta'] as String,
        esperado: j['esperado'] as String,
      );
}

/// El banco completo.
class Banco {
  final String version;

  /// Fecha fija para las herramientas de fecha (reproducibilidad).
  final DateTime ahora;
  final List<DocumentoBanco> documentos;
  final List<CasoBusqueda> busqueda;
  final List<CasoRespuesta> respuestas;
  final List<CasoHerramienta> herramientas;

  const Banco({
    required this.version,
    required this.ahora,
    required this.documentos,
    required this.busqueda,
    required this.respuestas,
    required this.herramientas,
  });

  factory Banco.desdeJson(Map<String, dynamic> j) {
    List<Map<String, dynamic>> l(String k) =>
        (j[k] as List? ?? const []).cast<Map<String, dynamic>>();
    return Banco(
      version: j['version'] as String,
      ahora: DateTime.parse(j['ahora'] as String),
      documentos: [
        for (final d in l('documentos')) DocumentoBanco.desdeJson(d)
      ],
      busqueda: [for (final c in l('busqueda')) CasoBusqueda.desdeJson(c)],
      respuestas: [for (final c in l('respuestas')) CasoRespuesta.desdeJson(c)],
      herramientas: [
        for (final c in l('herramientas')) CasoHerramienta.desdeJson(c),
      ],
    );
  }

  static Banco cargar(String ruta) => Banco.desdeJson(
      jsonDecode(File(ruta).readAsStringSync()) as Map<String, dynamic>);

  /// Idiomas presentes, en orden de aparición.
  List<String> get idiomas => {
        for (final d in documentos) d.idioma,
        for (final c in busqueda) c.idioma,
      }.toList();

  /// Problemas de coherencia del banco (ids repetidos, referencias rotas).
  /// Vacío = banco válido.
  List<String> validar() {
    final errores = <String>[];
    final fragmentos = <String>{};
    for (final d in documentos) {
      for (final f in d.fragmentos) {
        if (!fragmentos.add(f.id)) errores.add('fragmento repetido: ${f.id}');
      }
    }
    final ids = <String>{};
    for (final id in [
      ...busqueda.map((c) => c.id),
      ...respuestas.map((c) => c.id),
      ...herramientas.map((c) => c.id),
    ]) {
      if (!ids.add(id)) errores.add('caso repetido: $id');
    }
    for (final c in busqueda) {
      if (c.relevantes.isEmpty) errores.add('${c.id}: sin relevantes');
      for (final r in c.relevantes) {
        if (!fragmentos.contains(r)) errores.add('${c.id}: no existe $r');
      }
    }
    for (final c in respuestas) {
      if (c.fuente != null && !fragmentos.contains(c.fuente)) {
        errores.add('${c.id}: no existe ${c.fuente}');
      }
      if (c.esperado.isEmpty) errores.add('${c.id}: sin esperado');
    }
    return errores;
  }
}
