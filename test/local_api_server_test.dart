// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// Servidor local compatible con OpenAI: protecciones de seguridad y rutas.
// La generación con un modelo real no se prueba aquí (requiere un GGUF).

import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vierordt/services/server/local_api_server.dart';

void main() {
  late Directory tmp;
  final api = LocalApiServer.instance;
  const puerto = 18765;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    // El binding de test sustituye HttpClient por uno falso (todo 400): aquí
    // se necesita la conexión real a 127.0.0.1.
    HttpOverrides.global = null;
    tmp = await Directory.systemTemp.createTemp('vierordt_api_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => tmp.path,
    );
    await api.regenerarToken();
    await api.start(puerto: puerto);
  });

  tearDownAll(() async {
    await api.stop();
    await tmp.delete(recursive: true);
  });

  Future<(int, Map<String, dynamic>)> pedir(
    String metodo,
    String ruta, {
    Map<String, String> cabeceras = const {},
    Object? cuerpo,
    String host = '127.0.0.1',
  }) async {
    final c = HttpClient();
    try {
      final req =
          await c.openUrl(metodo, Uri.parse('http://127.0.0.1:$puerto$ruta'));
      req.headers.host = host;
      req.headers.port = puerto;
      cabeceras.forEach(req.headers.set);
      if (cuerpo != null) req.write(jsonEncode(cuerpo));
      final res = await req.close();
      final texto = await utf8.decodeStream(res);
      return (res.statusCode, jsonDecode(texto) as Map<String, dynamic>);
    } finally {
      c.close();
    }
  }

  test('escucha solo en el propio equipo', () {
    expect(api.running, isTrue);
    expect(api.baseUrl, 'http://127.0.0.1:$puerto/v1');
  });

  test('sin token → 401', () async {
    final (code, _) = await pedir('GET', '/v1/models');
    expect(code, 401);
  });

  test('desde una página web (Origin) → 403 aunque lleve token', () async {
    final (code, _) = await pedir('GET', '/v1/models', cabeceras: {
      'authorization': 'Bearer ${api.token}',
      'origin': 'https://ejemplo.com',
    });
    expect(code, 403);
  });

  test('Host no local (DNS rebinding) → 403', () async {
    final (code, _) = await pedir('GET', '/v1/models',
        host: 'ataque.example',
        cabeceras: {'authorization': 'Bearer ${api.token}'});
    expect(code, 403);
  });

  test('con token: lista el modelo', () async {
    final (code, j) = await pedir('GET', '/v1/models',
        cabeceras: {'authorization': 'Bearer ${api.token}'});
    expect(code, 200);
    expect(j['data'][0]['id'], 'vierordt');
  });

  test('chat sin mensajes → 400', () async {
    final (code, _) = await pedir('POST', '/v1/chat/completions',
        cabeceras: {'authorization': 'Bearer ${api.token}'},
        cuerpo: {'messages': []});
    expect(code, 400);
  });

  test('ruta desconocida → 404', () async {
    final (code, _) = await pedir('GET', '/v1/nada',
        cabeceras: {'authorization': 'Bearer ${api.token}'});
    expect(code, 404);
  });
}
