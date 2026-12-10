// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/widgets/code_block.dart
//
// Bloques de código de las respuestas: lenguaje, botón «Copiar» y colores de
// sintaxis (paquete `highlight`, puro Dart y sin red). Se enchufa en
// `MarkdownBody` como constructor del elemento `pre`.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:highlight/highlight_core.dart' show Highlight, Node;
import 'package:highlight/languages/bash.dart' as l_bash;
import 'package:highlight/languages/cpp.dart' as l_cpp;
import 'package:highlight/languages/cs.dart' as l_cs;
import 'package:highlight/languages/css.dart' as l_css;
import 'package:highlight/languages/dart.dart' as l_dart;
import 'package:highlight/languages/dockerfile.dart' as l_docker;
import 'package:highlight/languages/go.dart' as l_go;
import 'package:highlight/languages/java.dart' as l_java;
import 'package:highlight/languages/javascript.dart' as l_js;
import 'package:highlight/languages/json.dart' as l_json;
import 'package:highlight/languages/kotlin.dart' as l_kotlin;
import 'package:highlight/languages/php.dart' as l_php;
import 'package:highlight/languages/powershell.dart' as l_ps;
import 'package:highlight/languages/python.dart' as l_python;
import 'package:highlight/languages/r.dart' as l_r;
import 'package:highlight/languages/ruby.dart' as l_ruby;
import 'package:highlight/languages/rust.dart' as l_rust;
import 'package:highlight/languages/sql.dart' as l_sql;
import 'package:highlight/languages/swift.dart' as l_swift;
import 'package:highlight/languages/typescript.dart' as l_ts;
import 'package:highlight/languages/xml.dart' as l_xml;
import 'package:highlight/languages/yaml.dart' as l_yaml;
import 'package:markdown/markdown.dart' as md;

import '../app_colors.dart';
import '../screens/aplicar_cambios_screen.dart';
import '../services/code/ficheros_proyecto.dart';
import '../services/code/line_diff.dart';
import '../services/idioma/idioma.dart';

/// Resaltador con un juego acotado de lenguajes (registrar todos engorda la
/// app web sin aportar).
final Highlight _resaltador = Highlight()..registerLanguages(_lenguajes);

final _lenguajes = {
  'bash': l_bash.bash,
  'cpp': l_cpp.cpp,
  'cs': l_cs.cs,
  'css': l_css.css,
  'dart': l_dart.dart,
  'dockerfile': l_docker.dockerfile,
  'go': l_go.go,
  'java': l_java.java,
  'javascript': l_js.javascript,
  'json': l_json.json,
  'kotlin': l_kotlin.kotlin,
  'php': l_php.php,
  'powershell': l_ps.powershell,
  'python': l_python.python,
  'r': l_r.r,
  'ruby': l_ruby.ruby,
  'rust': l_rust.rust,
  'sql': l_sql.sql,
  'swift': l_swift.swift,
  'typescript': l_ts.typescript,
  'xml': l_xml.xml,
  'yaml': l_yaml.yaml,
};

/// Alias habituales en los bloques ```lenguaje.
const _alias = {
  'sh': 'bash',
  'shell': 'bash',
  'zsh': 'bash',
  'c': 'cpp',
  'c++': 'cpp',
  'h': 'cpp',
  'csharp': 'cs',
  'c#': 'cs',
  'js': 'javascript',
  'jsx': 'javascript',
  'ts': 'typescript',
  'tsx': 'typescript',
  'py': 'python',
  'kt': 'kotlin',
  'rs': 'rust',
  'html': 'xml',
  'yml': 'yaml',
  'ps1': 'powershell',
  'docker': 'dockerfile',
};

/// Lenguaje registrado para la etiqueta [etiqueta] (o `null`).
String? lenguajeResaltado(String? etiqueta) {
  if (etiqueta == null || etiqueta.isEmpty) return null;
  final l = etiqueta.toLowerCase();
  final nombre = _alias[l] ?? l;
  return _lenguajes.containsKey(nombre) ? nombre : null;
}

/// Colores por clase de token (tema claro sobre fondo gris muy suave).
const _colores = <String, Color>{
  'keyword': Color(0xFFB4235B),
  'built_in': Color(0xFF7C3AED),
  'type': Color(0xFF7C3AED),
  'literal': Color(0xFF0E7490),
  'number': Color(0xFF0E7490),
  'string': Color(0xFF15803D),
  'subst': Color(0xFF15803D),
  'comment': Color(0xFF737373),
  'meta': Color(0xFF92400E),
  'title': Color(0xFFC2410C),
  'function': Color(0xFFC2410C),
  'attr': Color(0xFF1D4ED8),
  'attribute': Color(0xFF1D4ED8),
  'variable': Color(0xFF1D4ED8),
  'params': Color(0xFF262626),
  'tag': Color(0xFFB4235B),
  'name': Color(0xFFB4235B),
  'symbol': Color(0xFF0E7490),
  'regexp': Color(0xFF15803D),
};

/// Spans con color para [codigo] en [lenguaje] (texto plano si no se conoce).
List<TextSpan> resaltar(String codigo, String? lenguaje) {
  final l = lenguajeResaltado(lenguaje);
  if (l == null) return [TextSpan(text: codigo)];
  try {
    final nodos = _resaltador.parse(codigo, language: l).nodes ?? const [];
    return _spans(nodos, null);
  } catch (_) {
    return [TextSpan(text: codigo)];
  }
}

List<TextSpan> _spans(List<Node> nodos, Color? heredado) {
  final out = <TextSpan>[];
  for (final n in nodos) {
    final color = _colores[n.className] ?? heredado;
    if (n.value != null) {
      out.add(TextSpan(
        text: n.value,
        style: color == null ? null : TextStyle(color: color),
      ));
    } else if (n.children != null) {
      out.addAll(_spans(n.children!, color));
    }
  }
  return out;
}

/// Constructor de `pre` para `MarkdownBody`.
class CodeBlockBuilder extends MarkdownElementBuilder {
  @override
  Widget? visitElementAfter(md.Element element, TextStyle? preferredStyle) {
    var codigo = element.textContent;
    if (codigo.endsWith('\n')) codigo = codigo.substring(0, codigo.length - 1);
    String? lenguaje;
    final hijo = element.children?.whereType<md.Element>().firstOrNull;
    final clase = hijo?.attributes['class'];
    if (clase != null && clase.startsWith('language-')) {
      lenguaje = clase.substring('language-'.length);
    }
    return CodeBlock(codigo: codigo, lenguaje: lenguaje);
  }
}

/// Bloque de código con cabecera (lenguaje + Copiar) y desplazamiento
/// horizontal para líneas largas.
class CodeBlock extends StatelessWidget {
  const CodeBlock({super.key, required this.codigo, this.lenguaje});

  final String codigo;
  final String? lenguaje;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceGrey,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 2, 2, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    (lenguaje == null || lenguaje!.isEmpty)
                        ? 'código'
                        : lenguaje!,
                    style: const TextStyle(
                        color: AppColors.textMuted, fontSize: 11.5),
                  ),
                ),
                // El modelo indica el fichero con `// archivo: ruta` en la
                // primera línea: en escritorio se puede ver el cambio y
                // aplicarlo (con aprobación).
                if (ficherosProyectoDisponibles &&
                    MarcaArchivo.ruta(codigo) != null)
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.text,
                      visualDensity: VisualDensity.compact,
                      textStyle: const TextStyle(fontSize: 12),
                    ),
                    icon: const Icon(Icons.difference_outlined, size: 15),
                    label: Text(t.codigoVerAplicar),
                    onPressed: () => AplicarCambiosScreen.abrir(
                      context,
                      MarcaArchivo.ruta(codigo)!,
                      MarcaArchivo.sinMarca(codigo),
                    ),
                  ),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.text,
                    visualDensity: VisualDensity.compact,
                    textStyle: const TextStyle(fontSize: 12),
                  ),
                  icon: const Icon(Icons.copy_rounded, size: 15),
                  label: Text(t.copiar),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: codigo));
                    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                      SnackBar(
                        content: Text(t.codigoCopiado),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.line),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(12),
            child: SelectableText.rich(
              TextSpan(
                style: const TextStyle(
                  fontFamily: 'JetBrainsMono',
                  fontSize: 12.5,
                  height: 1.45,
                  color: AppColors.text,
                ),
                children: resaltar(codigo, lenguaje),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
