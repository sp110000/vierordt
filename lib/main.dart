// lib/main.dart
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:logging/logging.dart';
import 'package:provider/provider.dart';

import 'app_state.dart';
import 'services/database_service.dart';
import 'services/diagnostics.dart';
import 'services/generation_trace.dart';
import 'services/model_manager.dart';
import 'screens/conversations_screen.dart';
import 'screens/chat_screen.dart';
import 'screens/knowledge_screen.dart';
import 'screens/tools/tools_screen.dart';
import 'screens/settings_screen.dart';

void main() {
  // Toda la app corre dentro de una zona protegida para capturar CUALQUIER
  // error asíncrono no controlado (que antes moría en silencio).
  runZonedGuarded<Future<void>>(() async {
    WidgetsFlutterBinding.ensureInitialized();

    // Enrutar los logs del paquete `logging` a la consola (logcat / `flutter logs`).
    // Sin esto, todos los `Logger(...)` del proyecto se descartaban en silencio.
    _setupLogging();
    _setupCrashHandlers();
    logMemory('startup');
    WidgetsBinding.instance.addObserver(_DiagnosticsObserver());

    // Inicializar el sistema de internacionalización de fechas
    await initializeDateFormatting();

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );

    // Bloquear la orientación **solo en móvil**. En escritorio y web es un
    // defecto: dropGGUF se usa en ventanas anchas y la app debe adaptarse a
    // cualquier tamaño. `defaultTargetPlatform` no basta por sí solo en web
    // (informa del SO subyacente), así que se descarta la web explícitamente.
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
    }

    runApp(DropGgufApp(databaseService: DatabaseService.instance));
  }, (error, stack) {
    Logger('CRASH')
        .severe('[CRASH] Error no capturado en la zona raíz', error, stack);
  });
}

/// Instala manejadores globales para que ningún error muera en silencio: se
/// registran con `[CRASH]` y stack completo. NO oculta errores (en debug se
/// sigue mostrando la pantalla roja de Flutter).
void _setupCrashHandlers() {
  final crashLog = Logger('CRASH');
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    crashLog.severe(
        '[CRASH] FlutterError: ${details.exceptionAsString()} | '
        'rss=${currentRssMb()}MB',
        details.exception,
        details.stack);
    previous?.call(details); // conserva el comportamiento por defecto
  };
  // Errores asíncronos del motor (antes terminaban el proceso sin traza).
  WidgetsBinding.instance.platformDispatcher.onError = (error, stack) {
    crashLog.severe(
        '[CRASH] Error asíncrono no capturado | rss=${currentRssMb()}MB',
        error,
        stack);
    return true; // registrado con stack: se evita la terminación silenciosa
  };
}

/// Observa el ciclo de vida de Android y la presión de memoria del sistema
/// (señal fuerte de OOM inminente).
class _DiagnosticsObserver with WidgetsBindingObserver {
  final Logger _log = Logger('LIFECYCLE');

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _log.info('[LIFECYCLE] ${state.name}');
    logMemory('lifecycle:${state.name}');
    // En segundo plano se liberan los contextos del LLM (~1,1 GB cada uno). Sin
    // esto, Android mata el proceso al primer apretón de memoria y se pierde la
    // sesión ("Lost connection to device"). La recarga es bajo demanda.
    if (state == AppLifecycleState.paused) {
      unawaited(ModelManager.instance
          .releaseAllContexts(reason: 'app en segundo plano'));
    }
  }

  @override
  void didHaveMemoryPressure() {
    Logger('MEMORY').warning(
        '[MEMORY] ⚠️ PRESIÓN DE MEMORIA del sistema (posible OOM inminente)');
    logMemory('memory-pressure');
    // Señal fuerte del sistema: liberar YA todo lo que no esté generando.
    unawaited(ModelManager.instance
        .releaseAllContexts(reason: 'presión de memoria del sistema'));
  }
}

/// Configura la salida de logs. En debug muestra todo (incluido el trazado
/// `[PIPE]` del pipeline de IA); en release, solo avisos y errores **más la
/// traza de generación**.
///
/// ⚠️ El nivel raíz en release era `Level.WARNING`, lo que descartaba en
/// silencio **toda** la instrumentación del pipeline (todos los `_log.info`,
/// incluidos `[PIPE]`, `[MODEL]` y `[MEMORY]`). Es decir: los diagnósticos solo
/// existían en debug, justo el modo en el que el modelo se carga desde
/// almacenamiento externo y los tiempos no son representativos. Para poder
/// diagnosticar un fallo de generación sobre una build real, el nivel raíz se
/// baja a `INFO` y se filtra por logger: la traza `[GEN]` siempre pasa; el resto
/// del ruido `info` se descarta en release.
void _setupLogging() {
  // El nivel raíz debe dejar pasar los `info` para que el filtro por logger
  // pueda decidir; el recorte real se hace abajo.
  Logger.root.level = Level.INFO;
  Logger.root.onRecord.listen((record) {
    final isTrace = record.loggerName == kGenerationTraceLoggerName;
    // En release solo se emiten la traza de generación y los avisos/errores.
    if (!kDebugMode && !isTrace && record.level < Level.WARNING) return;
    final err = record.error != null ? ' | ${record.error}' : '';
    debugPrint('[${record.level.name}] ${record.loggerName}: '
        '${record.message}$err');
  });

  // Conecta la traza estructurada de generación con el sistema de logs.
  final traceLog = Logger(kGenerationTraceLoggerName);
  GenerationTrace.sink = traceLog.info;
}

class DropGgufApp extends StatelessWidget {
  const DropGgufApp({super.key, required this.databaseService});
  final DatabaseService databaseService;

  ThemeData _buildTheme() {
    const seed = Color(0xFF006B5B);
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: seed,
        brightness: Brightness.dark,
        surface: const Color(0xFF0D1B1E),
        onSurface: const Color(0xFFE8F5F3),
      ),
      scaffoldBackgroundColor: const Color(0xFF0D1B1E),
      fontFamily: 'Roboto',
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF0D1B1E),
        foregroundColor: Color(0xFFE8F5F3),
        elevation: 0,
      ),
      cardTheme: const CardThemeData(
        color: Color(0xFF152226),
        elevation: 0,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 1. FutureProvider se encarga de la inicialización asíncrona de DatabaseService.
    return FutureProvider<DatabaseService>(
      initialData: databaseService,
      create: (_) async {
        await databaseService.initialize();
        return databaseService;
      },
      // 2. ChangeNotifierProvider ahora envuelve a MaterialApp.
      child: ChangeNotifierProvider(
        create: (context) => AppState()..init(),
        child: MaterialApp(
          title: 'dropGGUF',
          debugShowCheckedModeBanner: false,
          theme: _buildTheme(),
          // 3. MainScreenWrapper ya no necesita crear el provider.
          home: const MainScreenWrapper(),
        ),
      ),
    );
  }
}

/// Widget que actúa como puente entre la inicialización de servicios y la UI principal.
class MainScreenWrapper extends StatelessWidget {
  const MainScreenWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    // `watch` asegura que este widget se reconstruya cuando DatabaseService esté listo.
    context.watch<DatabaseService>(); // Sigue esperando a que la DB esté lista.
    // Ahora simplemente muestra la pantalla principal, AppState ya está disponible arriba.
    return const MainScreen();
  }
}

/// Widget principal que gestiona la navegación inferior y las pantallas principales.
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Navega a la pantalla de chat. Esta función se pasa a ConversationsScreen.
    void openChat(String conversationId) {
      Navigator.of(context).push(MaterialPageRoute(
        // ChatScreen obtendrá AppState desde Provider, por lo que no es necesario pasarlo.
        builder: (_) => ChatScreen(conversationId: conversationId),
      ));
    }

    // Las pantallas se definen aquí para poder pasarles callbacks.
    // Usamos IndexedStack para preservar el estado de cada pantalla al cambiar de pestaña.
    final List<Widget> widgetOptions = <Widget>[
      ConversationsScreen(onOpenChat: openChat),
      const KnowledgeScreen(),
      const ToolsScreen(),
      const SettingsScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: widgetOptions,
      ),
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.chat_bubble_outline_rounded),
            activeIcon: Icon(Icons.chat_bubble_rounded),
            label: 'Chat',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.menu_book_outlined),
            activeIcon: Icon(Icons.menu_book_rounded),
            label: 'Conocimiento',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.calculate_outlined),
            activeIcon: Icon(Icons.calculate_rounded),
            label: 'Herramientas',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings_outlined),
            activeIcon: Icon(Icons.settings_rounded),
            label: 'Ajustes',
          ),
        ],
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        backgroundColor: theme.colorScheme.surface,
        selectedItemColor: theme.colorScheme.primary,
        unselectedItemColor: theme.colorScheme.onSurface.withValues(alpha: 0.7),
        type: BottomNavigationBarType.fixed,
        showUnselectedLabels: false,
        showSelectedLabels: false,
      ),
    );
  }
}
