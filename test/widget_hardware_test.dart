// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// Pantalla «Hardware y parámetros» (B3): guardar, persistir y restaurar.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vierordt/screens/hardware_screen.dart';
import 'package:vierordt/services/hardware/ajustes_inferencia.dart';
import 'package:vierordt/services/hardware/ajustes_store.dart';
import 'package:vierordt/services/idioma/idioma.dart';

void main() {
  late Directory tmp;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tmp = await Directory.systemTemp.createTemp('vierordt_hw_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => tmp.path,
    );
  });

  tearDownAll(() async {
    await Idioma.instance.elegir('es');
    try {
      await tmp.delete(recursive: true);
    } catch (_) {/* limpieza best-effort */}
  });

  Future<void> abrir(WidgetTester tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: HardwareScreen()));
    await tester.pumpAndSettle();
  }

  Future<void> elegir(WidgetTester tester, String actual, String nuevo) async {
    await tester.tap(find.text(actual).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(nuevo).last);
    await tester.pumpAndSettle();
  }

  testWidgets('guarda el perfil general, lo persiste y lo restaura',
      (tester) async {
    await tester.runAsync(() => Idioma.instance.elegir('es'));
    AjustesStore.instance.reiniciarParaPruebas();
    await abrir(tester);
    expect(find.text('Hardware y parámetros'), findsOneWidget);

    // Contexto y caché KV (los dos desplegables empiezan en «Automático»).
    await elegir(tester, 'Automático', '8192');
    await elegir(tester, 'Automático', 'q8_0');
    await tester.enterText(
        find.widgetWithText(
            TextField, 'Longitud máxima de la respuesta (tokens)'),
        '256');
    await tester.pump();
    await tester.tap(find.text('Guardar'));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();

    final g = AjustesStore.instance.general;
    expect(g.contexto, 8192);
    expect(g.tipoK, TipoKv.q8_0);
    expect(g.tipoV, TipoKv.q8_0);
    expect(g.maxTokens, 256);
    expect(g.muestreo.maxTokens, 256);

    // Persistido: otra lectura del fichero da lo mismo.
    AjustesStore.instance.reiniciarParaPruebas();
    await tester.runAsync(AjustesStore.instance.cargar);
    expect(AjustesStore.instance.general, g);

    await tester.tap(find.text('Restaurar recomendados'));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();
    expect(AjustesStore.instance.general.esAutomatico, isTrue);
  });

  testWidgets('en inglés y con «Avanzado» desplegado', (tester) async {
    await tester.runAsync(() => Idioma.instance.elegir('en'));
    AjustesStore.instance.reiniciarParaPruebas();
    await abrir(tester);
    expect(find.text('Hardware and parameters'), findsOneWidget);
    await tester.tap(find.text('Advanced'));
    await tester.pumpAndSettle();
    expect(find.text('Flash attention'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Seed'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'GPU layers (-1 = all)'),
        findsOneWidget);
  });
}
