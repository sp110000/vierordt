// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// test/widget_test.dart
// Batería de tests de widget para Vierordt (offline).
//
// Requiere que el backend nativo de `sqlite3` (vía drift/NativeDatabase) esté
// disponible en el entorno de ejecución (normal en escritorio/CI con red).
// Para lógica pura sin ese requisito, ver los tests ejecutables con `dart test`:
// intent_classifier_test, unigram_tokenizer_test, model_downloader_test,
// tfidf_embedder_test.
//
// Ejecutar: flutter test test/widget_test.dart

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:vierordt/main.dart';
import 'package:vierordt/services/database_service.dart';
import 'package:vierordt/services/rag_service.dart';
import 'package:vierordt/app_state.dart';
import 'package:vierordt/widgets/message_bubble.dart';

void main() {
  late Directory tempDir;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();

    // `path_provider` es un plugin: en el entorno de test (VM, sin plataforma)
    // su MethodChannel no tiene implementación y `getApplicationDocumentsDirectory`
    // lanza `MissingPluginException`, que impedía siquiera abrir la BD. Se
    // resuelve a un directorio temporal, así los tests son herméticos y no
    // tocan datos reales.
    tempDir = await Directory.systemTemp.createTemp('vierordt_test_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => tempDir.path,
    );

    // Inicializa la base de datos (Drift/NativeDatabase). Requiere el binario
    // nativo de sqlite3 disponible en el entorno de test.
    await DatabaseService.instance.initialize();
  });

  tearDownAll(() async {
    try {
      await tempDir.delete(recursive: true);
    } catch (_) {/* limpieza best-effort */}
  });

  setUp(() async {
    // Limpiar la base de datos de conversaciones y mensajes para cada test
    final db = DatabaseService.instance.db;
    await db.delete(db.messages).go();
    await db.delete(db.conversations).go();
    // Reiniciar testMode para cada test
    AppState.testMode = true;
  });

  // `ElevatedButton.icon` construye una subclase privada
  // (`_ElevatedButtonWithIcon`) y `find.byType` compara el tipo EXACTO en
  // tiempo de ejecución, así que no la encuentra. Se busca por jerarquía.
  final botonElevado = find.byWidgetPredicate((w) => w is ElevatedButton);

  Future<void> launchApp(WidgetTester tester) async {
    AppState.testMode = true;
    await tester.runAsync(() async {
      runApp(VierordtApp(databaseService: DatabaseService.instance));
    });
    await tester.pumpAndSettle();
  }

  // ── V1: Smoke test ──────────────────────────────────────────
  testWidgets('V1 - App arranca y muestra pantalla principal', (tester) async {
    await launchApp(tester);
    expect(find.text('Vierordt'), findsOneWidget);
    expect(find.byType(BottomNavigationBar), findsOneWidget);
  });

  // ── V2: Crear conversación y navegar ────────────────────────
  testWidgets('V2 - Crear conversación y navegar', (tester) async {
    await launchApp(tester);

    expect(find.text('Sin consultas aún'), findsOneWidget);
    final botonNueva = botonElevado;
    expect(botonNueva, findsOneWidget);
    await tester.tap(botonNueva);
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_ios_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Nueva conversación'), findsOneWidget);
  });

  // ── V3: Enviar mensaje y recibir respuesta offline ──────────
  testWidgets('V3 - Enviar mensaje y recibir respuesta offline',
      (tester) async {
    await launchApp(tester);

    expect(find.text('Sin consultas aún'), findsOneWidget);
    final botonNueva = botonElevado;
    expect(botonNueva, findsOneWidget);
    await tester.tap(botonNueva);
    await tester.pumpAndSettle();

    final textField = find.byType(TextField);
    expect(textField, findsOneWidget);
    await tester.enterText(textField, '¿Cómo trato la malaria?');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pump();

    // Esperar hasta 12 segundos a que aparezca el texto
    for (int i = 0; i < 120; i++) {
      if (find.textContaining('Malaria').evaluate().isNotEmpty) break;
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpAndSettle();

    expect(find.byType(MessageBubble), findsNWidgets(2));
    expect(find.textContaining('Malaria'), findsOneWidget);
    expect(find.textContaining('Cloroquina'), findsOneWidget);
  });

  // ── V4: RAG unitario ────────────────────────────────────────
  test('V4 - RAG recupera fragmentos relevantes', () async {
    final chunks = await DatabaseService.instance
        .searchRelevantChunks('malaria en niños', topK: 3);
    expect(chunks.isNotEmpty, true);
    expect(chunks.first.content.toLowerCase(), contains('malaria'));
  });

  // ── V5: Estado del motor offline (sin API key) ──────────────
  test('V5 - AppState detecta motor offline correctamente', () async {
    // Forzamos el modo test para que no intente descargar/cargar modelos reales
    AppState.testMode = true;
    final state = AppState();
    await state.init();

    // En testMode no hay modelo nativo GGUF; la etiqueta depende de si el motor
    // semántico pudo cargarse en este entorno.
    final expected = RagService.instance.isOnnxActive
        ? 'RAG con Búsqueda Semántica'
        : 'Modo Offline Básico';
    expect(state.engineLabel, expected);
  });

  // ── V6: Pantalla de gestión de modelos se carga ────────────
  testWidgets('V6 - Pantalla de gestión de modelos se carga sin errores',
      (tester) async {
    await launchApp(tester);

    // Ir a Ajustes
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();

    // Verificar que se muestra la nueva pantalla de gestión de modelos
    expect(find.text('Gestión de Modelos'), findsOneWidget);
    // Verificar que se muestra al menos el modelo general
    expect(find.textContaining('Motor General'), findsOneWidget);

    // Verificar que no hay referencias al antiguo sistema de API Key
    expect(find.text('CLAVE API'), findsNothing);
  });

  // ── V7: Contador de mensajes se actualiza ───────────────────
  testWidgets('V7 - Contador de mensajes se actualiza tras enviar mensaje',
      (tester) async {
    await launchApp(tester);

    // 1. Crear una nueva conversación
    await tester.tap(botonElevado);
    await tester.pumpAndSettle();

    // 2. Enviar un mensaje
    await tester.enterText(find.byType(TextField), 'Test de contador');
    await tester.tap(find.byIcon(Icons.send_rounded));

    // Esperar a que la respuesta se complete
    await tester.pumpAndSettle(const Duration(seconds: 5));

    // 3. Volver a la lista de conversaciones
    await tester.tap(find.byIcon(Icons.arrow_back_ios_rounded));
    await tester.pumpAndSettle();

    // 4. Verificar que el contador de mensajes es correcto.
    // Se espera '2 mensajes' (1 del usuario, 1 de la IA).
    // El título también debería haberse actualizado.
    expect(find.textContaining('Test de contador'), findsOneWidget);
    expect(find.text('2 mensajes'), findsOneWidget);
  });

  // ── V8: FTS5 search ────────────────────────────────────────
  test('V8 - FTS5 search retrieves chunks via keyword matching', () async {
    // Esta consulta debe coincidir con el fragmento sembrado sobre crisis hipertensiva.
    const query = 'crisis hipertensiva';

    // searchRelevantChunks ahora usa FTS5 internamente para la parte de palabras clave de la búsqueda híbrida.
    final chunks =
        await DatabaseService.instance.searchRelevantChunks(query, topK: 1);

    // Verificar que encontramos al menos un fragmento.
    expect(chunks.isNotEmpty, isTrue,
        reason:
            'FTS5 debería encontrar un fragmento para "crisis hipertensiva"');

    // Verificar que el contenido es relevante.
    final content = chunks.first.content.toLowerCase();
    expect(content, contains('crisis hipertensiva'));
  });
}
