// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'textos.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class TextosEn extends Textos {
  TextosEn([String locale = 'en']) : super(locale);

  @override
  String get idiomaSeccion => 'LANGUAGE';

  @override
  String get idiomaTitulo => 'App language';

  @override
  String get idiomaSistema => 'Same as system';

  @override
  String get idiomaAviso =>
      'Vierordt answers in the language you write in, whatever the interface language.';
}
