// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// packages/vierordt_core/lib/src/huella.dart
//
// HUELLA de una respuesta: qué la produjo (versión del núcleo, modelo,
// plantilla, contexto, prompt, muestreo, origen de la entrada y fragmentos).
// Con ella se puede demostrar después de dónde salió una respuesta concreta
// (trazabilidad; requisito si el núcleo llega a un producto regulado).
//
// Hoy viaja en la traza `[GEN#n] huella …` (visible también en release). Se
// guardará en la base de datos con la migración de esquema de B2.

import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'chat_template.dart';
import 'entrada.dart';
import 'motor.dart';

/// Versión del núcleo. Súbela con cada cambio que altere las respuestas.
const String versionNucleo =
    '0.2.0'; // B3: muestreo del usuario y presupuesto por contexto

class Huella {
  final String nucleo;
  final String? modelo;
  final ChatTemplate plantilla;
  final int contexto;

  /// SHA-256 (hex) del prompt exacto enviado al motor.
  final String promptSha256;
  final int promptChars;
  final Muestreo muestreo;
  final OrigenEntrada origen;

  /// Identificadores de los fragmentos que entraron como contexto.
  final List<String> fragmentos;
  final DateTime fecha;

  const Huella({
    this.nucleo = versionNucleo,
    required this.modelo,
    required this.plantilla,
    required this.contexto,
    required this.promptSha256,
    required this.promptChars,
    required this.muestreo,
    required this.origen,
    required this.fragmentos,
    required this.fecha,
  });

  /// Huella de [prompt] con el resto de datos de la generación.
  factory Huella.de({
    required String prompt,
    required String? modelo,
    required ChatTemplate plantilla,
    required int contexto,
    required Muestreo muestreo,
    required OrigenEntrada origen,
    required List<String> fragmentos,
    required DateTime fecha,
  }) =>
      Huella(
        modelo: modelo,
        plantilla: plantilla,
        contexto: contexto,
        promptSha256: sha256.convert(utf8.encode(prompt)).toString(),
        promptChars: prompt.length,
        muestreo: muestreo,
        origen: origen,
        fragmentos: List.unmodifiable(fragmentos),
        fecha: fecha,
      );

  Map<String, Object?> toJson() => {
        'nucleo': nucleo,
        'modelo': modelo,
        'plantilla': plantilla.name,
        'contexto': contexto,
        'promptSha256': promptSha256,
        'promptChars': promptChars,
        'muestreo': muestreo.esDelMotor ? 'motor' : muestreo.toJson(),
        'origen': origen.name,
        'fragmentos': fragmentos,
        'fecha': fecha.toIso8601String(),
      };
}
