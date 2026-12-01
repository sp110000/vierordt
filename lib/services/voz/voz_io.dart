// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// Nativo: aún sin lectura en voz alta (requiere un plugin de TTS por
// plataforma que no se ha probado en Windows).

import 'package:flutter/foundation.dart';

final ValueNotifier<String?> textoLeyendo = ValueNotifier<String?>(null);
bool get vozDisponible => false;
void leerEnVozAlta(String texto) {}
void detenerVoz() {}
