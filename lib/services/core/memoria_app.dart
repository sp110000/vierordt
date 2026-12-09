// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/core/memoria_app.dart
//
// Adaptador de la MEMORIA del núcleo sobre `Memoria` (fichero local; se ve y
// se borra en Ajustes → Memoria).

import 'package:vierordt_core/vierordt_core.dart';

import '../memoria/memoria.dart';

class MemoriaApp implements FuenteMemoria {
  MemoriaApp._();
  static final MemoriaApp instance = MemoriaApp._();

  @override
  String bloque() => Memoria.instance.bloque();

  @override
  Future<void> recordar(String texto) => Memoria.instance.agregar(texto);
}
