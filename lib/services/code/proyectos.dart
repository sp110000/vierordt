// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/code/proyectos.dart
//
// Carpetas de proyecto importadas (escritorio): nombre → ruta raíz. Es lo que
// permite aplicar a un fichero real el cambio que propone el modelo, siempre
// DENTRO de una de estas carpetas y con aprobación del usuario.

import 'dart:convert';

import '../catalog/catalog_persistence.dart';

class Proyecto {
  final String nombre;
  final String raiz;
  const Proyecto(this.nombre, this.raiz);

  Map<String, String> toJson() => {'nombre': nombre, 'raiz': raiz};
}

class Proyectos {
  Proyectos._();
  static final Proyectos instance = Proyectos._();
  static const _clave = 'proyectos_codigo.json';

  List<Proyecto> _lista = [];
  bool _cargado = false;

  Future<List<Proyecto>> lista() async {
    if (!_cargado) {
      _cargado = true;
      try {
        final s = await readCatalogFile(_clave);
        if (s != null) {
          _lista = [
            for (final m in (jsonDecode(s) as List).cast<Map>())
              Proyecto('${m['nombre']}', '${m['raiz']}'),
          ];
        }
      } catch (_) {
        _lista = [];
      }
    }
    return List.unmodifiable(_lista);
  }

  Future<void> registrar(Proyecto p) async {
    await lista();
    _lista
      ..removeWhere((x) => x.raiz == p.raiz)
      ..add(p);
    await writeCatalogFile(
        _clave, jsonEncode([for (final x in _lista) x.toJson()]));
  }
}
