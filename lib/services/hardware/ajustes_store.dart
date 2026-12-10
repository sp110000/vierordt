// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/hardware/ajustes_store.dart
//
// Perfiles de ajustes de inferencia: uno GENERAL y uno por modelo (por nombre
// de fichero), como los perfiles por modelo de LM Studio. El efectivo es el
// del modelo sobre el general. Se guardan en `ajustes_inferencia` (mismo
// almacén que el catálogo: fichero en nativo, almacenamiento del navegador en
// web).

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';

import '../catalog/catalog_persistence.dart';
import 'ajustes_inferencia.dart';

class AjustesStore extends ChangeNotifier {
  AjustesStore._();
  static final AjustesStore instance = AjustesStore._();
  static final _log = Logger('AjustesStore');
  static const _fichero = 'ajustes_inferencia';

  AjustesInferencia _general = AjustesInferencia.automaticos;
  final Map<String, AjustesInferencia> _porModelo = {};

  AjustesInferencia get general => _general;
  AjustesInferencia delModelo(String modelo) =>
      _porModelo[modelo] ?? AjustesInferencia.automaticos;

  /// Ajustes con los que se carga y genera [modelo].
  AjustesInferencia efectivos(String? modelo) =>
      modelo == null ? _general : delModelo(modelo).sobre(_general);

  Future<void> cargar() async {
    try {
      final raw = await readCatalogFile(_fichero);
      if (raw == null || raw.trim().isEmpty) return;
      final j = jsonDecode(raw) as Map<String, dynamic>;
      _general = AjustesInferencia.fromJson(
          (j['general'] as Map?)?.cast<String, dynamic>() ?? const {});
      _porModelo.clear();
      final m = (j['modelos'] as Map?)?.cast<String, dynamic>() ?? const {};
      for (final e in m.entries) {
        _porModelo[e.key] = AjustesInferencia.fromJson(
            (e.value as Map).cast<String, dynamic>());
      }
    } catch (e) {
      // Un fichero ilegible no debe impedir arrancar: se vuelve a automático.
      _log.warning(
          'Ajustes de inferencia ilegibles; se usan los automáticos: $e');
    }
  }

  Future<void> guardarGeneral(AjustesInferencia a) async {
    _general = a;
    await _persistir();
  }

  Future<void> guardarModelo(String modelo, AjustesInferencia a) async {
    if (a.esAutomatico) {
      _porModelo.remove(modelo);
    } else {
      _porModelo[modelo] = a;
    }
    await _persistir();
  }

  /// «Restaurar valores recomendados»: [modelo] o, sin él, todo.
  Future<void> restaurar([String? modelo]) async {
    if (modelo == null) {
      _general = AjustesInferencia.automaticos;
      _porModelo.clear();
    } else {
      _porModelo.remove(modelo);
    }
    await _persistir();
  }

  Future<void> _persistir() async {
    notifyListeners();
    try {
      await writeCatalogFile(
          _fichero,
          jsonEncode({
            'general': _general.toJson(),
            'modelos': {
              for (final e in _porModelo.entries) e.key: e.value.toJson()
            },
          }));
    } catch (e) {
      _log.warning('No se pudieron guardar los ajustes de inferencia: $e');
    }
  }

  @visibleForTesting
  void reiniciarParaPruebas() {
    _general = AjustesInferencia.automaticos;
    _porModelo.clear();
  }
}
