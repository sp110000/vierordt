// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// packages/vierordt_core/lib/src/salida/json_schema.dart
//
// Esquema mínimo de salida estructurada + generador de **gramática GBNF**.
//
// Motivación (Fase de salida estructurada / CDS): un modelo pequeño local puede
// forzarse a emitir JSON conformante usando el parámetro `grammar` (GBNF) que
// `fllama.completion` ya expone. Una gramática hace que el decodificador de
// llama.cpp **solo** pueda producir tokens válidos para el esquema → el modelo
// no puede "divagar" ni inventar estructura. Aquí se define un subconjunto de
// esquema (objeto con campos string / número / enum / booleano / objeto anidado)
// y se genera la GBNF correspondiente. Desde B3 (ABI 4) la gramática la aplican
// también `vierordt_llm` (Android, Windows, Linux) y wllama (web) vía
// `Muestreo.gramatica`, no solo `fllama`.
//
// Dart PURO (sin Flutter/ONNX/fllama) para poder generar y validar gramáticas
// con `dart test`. NO contiene ningún valor clínico: solo describe la FORMA.

/// Tipo de un campo del esquema.
enum FieldKind { string, number, boolean, enumString, object }

/// Un campo de un objeto del esquema.
class SchemaField {
  final String name;
  final FieldKind kind;

  /// Valores permitidos si [kind] == enumString.
  final List<String> enumValues;

  /// Sub-esquema si [kind] == object.
  final JsonObjectSchema? object;

  const SchemaField.string(this.name)
      : kind = FieldKind.string,
        enumValues = const [],
        object = null;

  const SchemaField.number(this.name)
      : kind = FieldKind.number,
        enumValues = const [],
        object = null;

  const SchemaField.boolean(this.name)
      : kind = FieldKind.boolean,
        enumValues = const [],
        object = null;

  const SchemaField.enumeration(this.name, this.enumValues)
      : kind = FieldKind.enumString,
        object = null;

  const SchemaField.nested(this.name, JsonObjectSchema this.object)
      : kind = FieldKind.object,
        enumValues = const [];
}

/// Un objeto JSON: lista ORDENADA de campos (el orden fija la gramática, lo que
/// hace la salida totalmente determinista en su estructura).
class JsonObjectSchema {
  final List<SchemaField> fields;
  const JsonObjectSchema(this.fields);
}

/// Genera una gramática **GBNF** que obliga a `llama.cpp` a emitir exactamente
/// el JSON de [schema] (claves y orden fijos). El resultado se pasa tal cual al
/// parámetro `grammar` de `fllama.completion`.
String buildGbnf(JsonObjectSchema schema) {
  final rules = <String>[];
  final buffer = StringBuffer();

  // Reglas base comunes a cualquier esquema.
  const base = r'''
ws ::= [ \t\n]*
string ::= "\"" ( [^"\\] | "\\" ["\\/bfnrt] )* "\""
number ::= "-"? ("0" | [1-9] [0-9]*) ("." [0-9]+)? ([eE] [-+]? [0-9]+)?
boolean ::= "true" | "false"
''';

  // Cada objeto se convierte en su propia regla, con nombres únicos por ruta.
  var counter = 0;
  String objectRule(JsonObjectSchema obj) {
    final ruleName = counter == 0 ? 'obj' : 'obj$counter';
    counter++;
    final parts = <String>[];
    for (var i = 0; i < obj.fields.length; i++) {
      final f = obj.fields[i];
      final key = '"\\"${f.name}\\""';
      final String valueExpr;
      switch (f.kind) {
        case FieldKind.string:
          valueExpr = 'string';
          break;
        case FieldKind.number:
          valueExpr = 'number';
          break;
        case FieldKind.boolean:
          valueExpr = 'boolean';
          break;
        case FieldKind.enumString:
          valueExpr = '(${f.enumValues.map((v) => '"\\"$v\\""').join(' | ')})';
          break;
        case FieldKind.object:
          final childName = objectRule(f.object!);
          valueExpr = childName;
          break;
      }
      final sep = i == 0 ? '' : '"," ws ';
      parts.add('$sep$key ws ":" ws $valueExpr ws');
    }
    rules.add('$ruleName ::= "{" ws ${parts.join(' ')} "}"');
    return ruleName;
  }

  final rootRule = objectRule(schema);
  buffer.writeln('root ::= $rootRule');
  buffer.write(base);
  for (final r in rules) {
    buffer.writeln(r);
  }
  return buffer.toString().trim();
}
