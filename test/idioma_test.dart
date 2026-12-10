// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// Idioma de la interfaz (B2 · A1).

import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:vierordt/l10n/generado/textos.dart';
import 'package:vierordt/services/idioma/idioma.dart';

void main() {
  test('idioma del sistema → idioma de la interfaz', () {
    expect(Idioma.delSistema(const Locale('pt', 'BR')), 'pt');
    expect(Idioma.delSistema(const Locale('fr', 'SN')), 'fr');
    expect(Idioma.delSistema(const Locale('es', 'AR')), 'es');
    expect(Idioma.delSistema(const Locale('gn', 'PY')), 'es'); // guaraní
    expect(Idioma.delSistema(const Locale('sw', 'KE')), 'en'); // suajili
  });

  test('sin init la interfaz está en español', () {
    expect(t.idiomaSeccion, 'IDIOMA');
  });

  test('todos los idiomas tienen todas las claves de la plantilla', () {
    Map<String, dynamic> arb(String c) =>
        jsonDecode(File('lib/l10n/app_$c.arb').readAsStringSync())
            as Map<String, dynamic>;
    final claves = arb('es').keys.where((k) => !k.startsWith('@')).toSet();
    for (final l in Idioma.soportados) {
      final otras =
          arb(l.languageCode).keys.where((k) => !k.startsWith('@')).toSet();
      expect(otras, claves, reason: 'app_${l.languageCode}.arb');
      expect(lookupTextos(l).localeName, l.languageCode);
    }
  });
}
