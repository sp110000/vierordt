// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/voz/texto_plano.dart
//
// Quita la sintaxis Markdown más común para que no se lea en voz alta (misma
// regla que `textoPlano` de web/wllama_glue.js).

String textoPlano(String md) => md
    .replaceAll(RegExp(r'```[\s\S]*?```'), ' (bloque de código) ')
    .replaceAllMapped(RegExp(r'`([^`]*)`'), (m) => m[1]!)
    .replaceAll(RegExp(r'[*_#>|]'), '')
    .replaceAllMapped(RegExp(r'\[([^\]]*)\]\([^)]*\)'), (m) => m[1]!);

/// Voz para leer SIN red: la española que no requiera conexión, o cualquiera
/// que no la requiera; `null` si todas requieren red (entonces no se lee).
Map<String, String>? elegirVozLocal(List<Map<String, String>> voces) {
  final locales = [
    for (final v in voces)
      if (v['network_required'] != '1') v,
  ];
  if (locales.isEmpty) return null;
  return locales.firstWhere(
    (v) => (v['locale'] ?? '').toLowerCase().startsWith('es'),
    orElse: () => locales.first,
  );
}
