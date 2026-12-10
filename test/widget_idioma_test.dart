// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// La app real arrancada en portugués y en francés (B2 · A1).

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vierordt/app_state.dart';
import 'package:vierordt/main.dart';
import 'package:vierordt/services/database_service.dart';
import 'package:vierordt/services/idioma/idioma.dart';

void main() {
  late Directory tmp;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tmp = await Directory.systemTemp.createTemp('vierordt_idioma_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => tmp.path,
    );
    await DatabaseService.instance.initialize();
    AppState.testMode = true;
  });

  tearDownAll(() async {
    await Idioma.instance.elegir('es');
    try {
      await tmp.delete(recursive: true);
    } catch (_) {/* limpieza best-effort */}
  });

  Future<void> lanzar(WidgetTester tester, String idioma) async {
    await tester.runAsync(() => Idioma.instance.elegir(idioma));
    await tester.runAsync(() async {
      runApp(VierordtApp(databaseService: DatabaseService.instance));
    });
    await tester.pumpAndSettle();
  }

  testWidgets('portugués: conversaciones y ajustes', (tester) async {
    await lanzar(tester, 'pt');
    expect(find.text('Ainda não há conversas'), findsOneWidget);
    expect(find.text('Sin conversaciones aún'), findsNothing);
    await tester.tap(find.text('Ajustes').last); // en pt también «Ajustes»
    await tester.pumpAndSettle();
    expect(find.text('Idioma do aplicativo'), findsOneWidget);
    expect(find.text('MOTOR DE IA ATIVO'), findsOneWidget);
  });

  testWidgets('francés: navegación, fuentes y selector', (tester) async {
    await lanzar(tester, 'fr');
    expect(find.text('Aucune conversation pour l\'instant'), findsOneWidget);
    await tester.tap(find.text('Sources').last);
    await tester.pumpAndSettle();
    expect(find.text('Rechercher des documents…'), findsNothing); // sin docs
    expect(find.textContaining('Vous n\'avez encore ajouté'), findsOneWidget);
    await tester.tap(find.text('Réglages').last);
    await tester.pumpAndSettle();
    expect(find.text('Langue de l\'application'), findsOneWidget);
    expect(find.text('Français'), findsOneWidget); // opción elegida
  });
}
