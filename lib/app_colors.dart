// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/app_colors.dart
//
// Paleta de Vierordt (design/vierordt/DISENO.md): solo negro, blanco y el
// naranja de historiasclinicas.net, más grises neutros. Los nombres antiguos
// (teal, surface…) se conservan como alias para no tocar cada pantalla: ahora
// apuntan a la paleta nueva.
import 'package:flutter/material.dart';

class AppColors {
  // ── Tokens del diseño ─────────────────────────────────────────────────────
  static const black = Color(0xFF000000);
  static const white = Color(0xFFFFFFFF);
  static const orange = Color(0xFFFF6A13);

  /// Texto sobre los botones naranjas (blanco, por decisión de diseño).
  static const onOrange = white;
  static const sidebarRaised = Color(0xFF171717);
  static const sidebarActive = Color(0xFF262626);
  static const onBlackMuted = Color(0xFFA3A3A3);
  static const onBlackText = Color(0xFFD4D4D4);
  static const muted = Color(0xFF525252);
  static const placeholder = Color(0xFF737373);
  static const line = Color(0xFFE5E5E5);
  static const lineStrong = Color(0xFFD4D4D4);
  static const surfaceGrey = Color(0xFFF5F5F5);

  // ── Alias usados por la app ───────────────────────────────────────────────
  static const bg = white;
  static const surface = surfaceGrey;
  static const surface2 = white;
  static const teal = orange; // acento
  static const tealDark = black; // fondos de iconos y estados activos
  static const tealLight = orange;
  static const text = black;
  static const textMuted = muted;
  static const userBubble = surfaceGrey;
  static const aiBubble = white;
  static const danger = Color(0xFFB42318);
  static const warning = Color(0xFFB45309);
  static const success = Color(0xFF15803D);
  static const divider = line;
}
