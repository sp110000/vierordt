// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/voz/voz_web.dart
//
// Web: `globalThis.vierordt.leer/detener` (web/wllama_glue.js), que usa
// speechSynthesis SOLO con voces `localService` (las de red mandarían el
// texto a un servidor).

import 'dart:js_interop';

@JS('vierordt.vozDisponible')
external bool _vozDisponible();

@JS('vierordt.leer')
external void _leer(String texto);

@JS('vierordt.detenerVoz')
external void _detener();

bool get vozDisponible {
  try {
    return _vozDisponible();
  } catch (_) {
    return false;
  }
}

void leerEnVozAlta(String texto) {
  try {
    _leer(texto);
  } catch (_) {}
}

void detenerVoz() {
  try {
    _detener();
  } catch (_) {}
}
