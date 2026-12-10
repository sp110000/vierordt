// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'textos.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class TextosEs extends Textos {
  TextosEs([String locale = 'es']) : super(locale);

  @override
  String get idiomaSeccion => 'IDIOMA';

  @override
  String get idiomaTitulo => 'Idioma de la aplicación';

  @override
  String get idiomaSistema => 'Como el sistema';

  @override
  String get idiomaAviso =>
      'Vierordt responde en el idioma en que le escribas, sea cual sea el de la interfaz.';
}
