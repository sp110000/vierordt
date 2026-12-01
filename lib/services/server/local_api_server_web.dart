// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/server/local_api_server_web.dart
//
// En el navegador no se puede abrir un servidor: todo es no-op.

class LocalApiServer {
  LocalApiServer._();
  static final LocalApiServer instance = LocalApiServer._();

  static const int puertoPorDefecto = 8765;
  String? ultimoError;

  bool get supported => false;
  bool get running => false;
  int get port => puertoPorDefecto;
  String get token => '';
  String get baseUrl => '';

  Future<void> init() async {}
  Future<void> regenerarToken() async {}
  Future<void> setEnabled(bool activo) async {}
  Future<void> start({int? puerto}) async {}
  Future<void> stop() async {}
}
