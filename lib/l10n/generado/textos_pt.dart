// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'textos.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class TextosPt extends Textos {
  TextosPt([String locale = 'pt']) : super(locale);

  @override
  String get idiomaSeccion => 'IDIOMA';

  @override
  String get idiomaTitulo => 'Idioma do aplicativo';

  @override
  String get idiomaSistema => 'Igual ao sistema';

  @override
  String get idiomaAviso =>
      'O Vierordt responde no idioma em que você escrever, seja qual for o da interface.';
}
