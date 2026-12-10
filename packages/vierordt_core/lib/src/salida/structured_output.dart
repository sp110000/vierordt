// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// packages/vierordt_core/lib/src/salida/structured_output.dart
//
// Validación estricta de la salida JSON de un modelo contra un [JsonObjectSchema]
// + degradación elegante. Segunda línea de defensa DESPUÉS de la gramática GBNF:
// aunque GBNF fuerza la forma, este validador (a) tolera texto basura alrededor
// del JSON, (b) rechaza tipos/valores fuera del esquema, y (c) sustituye por el
// centinela `DATOS_INSUFICIENTES` los campos string ausentes, para que la
// interfaz nunca muestre un dato inventado ni se rompa por un campo faltante.
//
// Dart PURO (solo `dart:convert`): testeable con `dart test`. Sin valores
// clínicos: opera sobre la ESTRUCTURA, no sobre el contenido médico.

import 'dart:convert';

import 'json_schema.dart';

/// Centinela para campos string requeridos que el modelo no proporcionó.
const String kInsufficientData = 'DATOS_INSUFICIENTES';

/// Resultado de validar la salida de un modelo contra un esquema.
class StructuredResult {
  /// Datos conformes al esquema (con centinelas donde faltaban strings). `null`
  /// si el texto no contenía un objeto JSON parseable.
  final Map<String, dynamic>? data;

  /// Errores de validación (tipos incorrectos, enum inválido, no-JSON, …).
  final List<String> errors;

  const StructuredResult(this.data, this.errors);

  bool get isValid => data != null && errors.isEmpty;
}

/// Extrae el primer objeto JSON balanceado de [text] (tolera prólogo/epílogo del
/// modelo). Devuelve `null` si no hay un objeto `{...}` bien balanceado.
String? extractFirstJsonObject(String text) {
  final start = text.indexOf('{');
  if (start < 0) return null;
  var depth = 0;
  var inString = false;
  var escape = false;
  for (var i = start; i < text.length; i++) {
    final c = text[i];
    if (inString) {
      if (escape) {
        escape = false;
      } else if (c == r'\') {
        escape = true;
      } else if (c == '"') {
        inString = false;
      }
      continue;
    }
    if (c == '"') {
      inString = true;
    } else if (c == '{') {
      depth++;
    } else if (c == '}') {
      depth--;
      if (depth == 0) return text.substring(start, i + 1);
    }
  }
  return null; // llaves sin balancear
}

/// Valida [modelOutput] contra [schema]. Nunca lanza: los problemas se reportan
/// en `errors` y los strings ausentes se rellenan con [kInsufficientData].
StructuredResult validateStructuredOutput(
    String modelOutput, JsonObjectSchema schema) {
  final jsonStr = extractFirstJsonObject(modelOutput);
  if (jsonStr == null) {
    return const StructuredResult(
        null, ['La salida no contiene un objeto JSON.']);
  }

  dynamic decoded;
  try {
    decoded = jsonDecode(jsonStr);
  } catch (e) {
    return StructuredResult(null, ['JSON inválido: $e']);
  }
  if (decoded is! Map) {
    return const StructuredResult(null, ['La raíz no es un objeto JSON.']);
  }

  final errors = <String>[];
  final result =
      _validateObject(Map<String, dynamic>.from(decoded), schema, r'$', errors);
  return StructuredResult(result, errors);
}

Map<String, dynamic> _validateObject(
  Map<String, dynamic> input,
  JsonObjectSchema schema,
  String path,
  List<String> errors,
) {
  final out = <String, dynamic>{};
  for (final field in schema.fields) {
    final fieldPath = '$path.${field.name}';
    final present = input.containsKey(field.name);
    final value = input[field.name];

    switch (field.kind) {
      case FieldKind.string:
        if (!present || value == null) {
          out[field.name] = kInsufficientData; // degradación elegante
        } else if (value is String) {
          out[field.name] = value;
        } else {
          errors.add('$fieldPath: se esperaba string.');
          out[field.name] = kInsufficientData;
        }
        break;
      case FieldKind.number:
        if (value is num) {
          out[field.name] = value;
        } else {
          errors.add('$fieldPath: se esperaba número.');
        }
        break;
      case FieldKind.boolean:
        if (value is bool) {
          out[field.name] = value;
        } else {
          errors.add('$fieldPath: se esperaba booleano.');
        }
        break;
      case FieldKind.enumString:
        if (value is String && field.enumValues.contains(value)) {
          out[field.name] = value;
        } else {
          errors.add('$fieldPath: valor fuera del enum '
              '${field.enumValues} (recibido: $value).');
        }
        break;
      case FieldKind.object:
        if (value is Map) {
          out[field.name] = _validateObject(Map<String, dynamic>.from(value),
              field.object!, fieldPath, errors);
        } else {
          errors.add('$fieldPath: se esperaba objeto.');
        }
        break;
    }
  }
  return out;
}
