// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'textos.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class TextosFr extends Textos {
  TextosFr([String locale = 'fr']) : super(locale);

  @override
  String get idiomaSeccion => 'LANGUE';

  @override
  String get idiomaTitulo => 'Langue de l\'application';

  @override
  String get idiomaSistema => 'Comme le système';

  @override
  String get idiomaAviso =>
      'Vierordt répond dans la langue dans laquelle vous écrivez, quelle que soit celle de l\'interface.';
}
