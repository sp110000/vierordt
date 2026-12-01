// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/diagnostico/diagnostico_navegador_io.dart
//
// Variante nativa: sin diagnóstico del navegador.

const bool diagnosticoDisponible = false;

Future<Map<String, dynamic>?> leerDiagnostico() async => null;

Future<Map<String, dynamic>?> probarEscritura(int mb) async => null;

void borrarErroresAnotados() {}

void anotarEnNavegador(String contexto, String mensaje) {}
