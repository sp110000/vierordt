// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/idioma/idioma.dart
//
// IDIOMA DE LA INTERFAZ (B2 · A1). Textos en lib/l10n/*.arb (generados en
// lib/l10n/generado con `flutter gen-l10n`, que también lanza `pub get`).
//
// `t` da los textos sin `BuildContext`, así los usan también los servicios
// (mensajes de estado y errores). Al cambiar de idioma, `VierordtApp` se
// reconstruye entera (ver main.dart).
//
// El idioma de la interfaz NO decide el de las respuestas: las instrucciones
// del asistente piden responder en el idioma de la persona.

import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';

import '../../l10n/generado/textos.dart';
import '../catalog/catalog_persistence.dart';

/// Textos de la interfaz en el idioma actual.
Textos get t => Idioma.instance.textos;

class Idioma extends ChangeNotifier {
  static final Idioma instance = Idioma._();
  Idioma._();

  static final _log = Logger('Idioma');
  static const _kFichero = 'idioma';

  /// Idiomas de la interfaz, en el orden en que se ofrecen.
  static const soportados = [
    Locale('es'),
    Locale('pt'),
    Locale('fr'),
    Locale('en'),
  ];

  /// Nombre de cada idioma en su propia lengua (para el selector).
  static const nombres = {
    'es': 'Español',
    'pt': 'Português',
    'fr': 'Français',
    'en': 'English',
  };

  /// Lenguas del sistema sin traducción propia → idioma más cercano para
  /// quien las habla (guaraní, quechua y aimara → español). El resto, inglés.
  static const _cercano = {
    'gn': 'es',
    'qu': 'es',
    'ay': 'es',
    'gl': 'es',
    'ca': 'es',
    'eu': 'es'
  };

  Locale _locale = const Locale('es');
  String? _elegido;
  Textos _textos = lookupTextos(const Locale('es'));

  Locale get locale => _locale;
  Textos get textos => _textos;

  /// Código elegido por la persona, o `null` si sigue al sistema.
  String? get elegido => _elegido;

  /// Lee la elección guardada; sin ella, el idioma del sistema. Se llama en
  /// `main()` antes de `runApp` (los tests no lo llaman: quedan en español).
  Future<void> init() async {
    try {
      final g = (await readCatalogFile(_kFichero))?.trim();
      _elegido = (g != null && nombres.containsKey(g)) ? g : null;
    } catch (e, st) {
      _log.warning('No se pudo leer el idioma guardado', e, st);
    }
    _aplicar();
  }

  /// [codigo] `null` = como el sistema.
  Future<void> elegir(String? codigo) async {
    _elegido = (codigo != null && nombres.containsKey(codigo)) ? codigo : null;
    try {
      await writeCatalogFile(_kFichero, _elegido ?? '');
    } catch (e, st) {
      _log.warning('No se pudo guardar el idioma', e, st);
    }
    _aplicar();
  }

  void _aplicar() {
    final codigo = _elegido ?? delSistema(PlatformDispatcher.instance.locale);
    _locale = Locale(codigo);
    _textos = lookupTextos(_locale);
    _log.info('Idioma de la interfaz: $codigo'
        '${_elegido == null ? ' (del sistema)' : ''}');
    notifyListeners();
  }

  /// Idioma soportado para un locale del sistema.
  @visibleForTesting
  static String delSistema(Locale sistema) {
    final c = sistema.languageCode.toLowerCase();
    if (nombres.containsKey(c)) return c;
    return _cercano[c] ?? 'en';
  }
}
