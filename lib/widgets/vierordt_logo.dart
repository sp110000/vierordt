// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/widgets/vierordt_logo.dart
//
// Logotipo de Vierordt: el oso de anteojos con una V naranja en cada lente,
// dibujado con la geometría de assets/brand/vierordt-icono.svg (lienzo de
// 200 × 200) para animarlo sin dependencias nuevas.
//
// Se mueve TODO el tiempo (`animate: true`, por defecto): la cabeza se
// balancea, las orejas se sacuden a destiempo, los ojos brillan y parpadean,
// un reflejo cruza los anteojos y el hocico olfatea. Se queda quieto con
// «reducir movimiento» del sistema y en las pruebas (una animación infinita
// no deja terminar `pumpAndSettle`).

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_colors.dart';

class VierordtLogo extends StatefulWidget {
  const VierordtLogo({super.key, this.size = 32, this.animate = true});

  final double size;

  /// Anima el oso. `false`: el logo quieto.
  final bool animate;

  @override
  State<VierordtLogo> createState() => _VierordtLogoState();
}

/// Ciclo común de todos los movimientos (s): múltiplo de 4; 2,4; 5; 3,5 y
/// 1,6, así ninguno da un salto al reiniciar.
const double _ciclo = 840;

class _VierordtLogoState extends State<VierordtLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 840));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(VierordtLogo old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final animar = widget.animate &&
        WidgetsBinding.instance is WidgetsFlutterBinding &&
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (animar) {
      if (!_c.isAnimating) _c.repeat();
    } else if (_c.isAnimating || _c.value != 0) {
      _c
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Vierordt',
      image: true,
      child: SizedBox.square(
        dimension: widget.size,
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, __) =>
                CustomPaint(painter: OsoPainter(segundos: _c.value * _ciclo)),
          ),
        ),
      ),
    );
  }
}

/// Fase (0..1) de un movimiento de [periodo] segundos.
double _fase(double s, double periodo) => (s % periodo) / periodo;

/// Interpola por tramos: [puntos] son pares (fase, valor) ordenados.
double _tramos(double f, List<(double, double)> puntos) {
  for (var i = 1; i < puntos.length; i++) {
    final (f0, v0) = puntos[i - 1];
    final (f1, v1) = puntos[i];
    if (f <= f1) {
      final k = f1 == f0 ? 0.0 : (f - f0) / (f1 - f0);
      final suave = k * k * (3 - 2 * k);
      return v0 + (v1 - v0) * suave;
    }
  }
  return puntos.last.$2;
}

class OsoPainter extends CustomPainter {
  OsoPainter({required this.segundos});

  /// Tiempo de la animación (s); 0 = reposo.
  final double segundos;

  @override
  void paint(Canvas canvas, Size size) {
    final s = segundos;
    canvas.scale(size.width / 200, size.height / 200);
    final negro = Paint()..color = AppColors.black;
    final blanco = Paint()..color = AppColors.white;
    Paint trazo(double w) => Paint()
      ..color = AppColors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w;

    // Fondo: cuadrado redondeado negro (no se mueve).
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(0, 0, 200, 200), const Radius.circular(44)),
        negro);
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 200, 200), const Radius.circular(44)));

    // Cabeza: se balancea (±4°) cada 4 s, girando sobre la barbilla.
    final fb = _fase(s, 4);
    final giro =
        _tramos(fb, const [(0, 0), (.25, -4), (.5, 0), (.75, 4), (1, 0)]);
    final alto =
        _tramos(fb, const [(0, 0), (.25, -2), (.5, 1), (.75, -2), (1, 0)]);
    canvas.translate(100, 170 + alto);
    canvas.rotate(giro * math.pi / 180);
    canvas.translate(-100, -170);

    // Orejas: sacudón cada 2,4 s, la derecha 0,6 s después.
    double oreja(double desfase) => _tramos(_fase(s - desfase, 2.4),
        const [(0, 0), (.7, 0), (.8, -12), (.9, 8), (1, 0)]);
    for (final (cx, giroOreja) in [(52.0, oreja(0)), (148.0, oreja(.6))]) {
      canvas.save();
      final pivote = Offset(cx < 100 ? 62 : 138, 68);
      canvas.translate(pivote.dx, pivote.dy);
      canvas.rotate(giroOreja * math.pi / 180);
      canvas.translate(-pivote.dx, -pivote.dy);
      canvas.drawCircle(Offset(cx, 54), 22, negro);
      canvas.drawCircle(Offset(cx, 54), 22, trazo(10));
      canvas.restore();
    }
    // Cara.
    final cara = Rect.fromCenter(
        center: const Offset(100, 116), width: 160, height: 136);
    canvas.drawOval(cara, negro);
    canvas.drawOval(cara, trazo(10));
    // Anteojos.
    final anteojos = RRect.fromRectAndRadius(
        const Rect.fromLTWH(36, 88, 128, 50), const Radius.circular(25));
    canvas.drawRRect(anteojos, negro);
    canvas.drawRRect(anteojos, trazo(8));

    // Ojos (las dos V): brillan (2 s ida y vuelta) y parpadean cada 5 s.
    final brillo = 0.5 - 0.5 * math.cos(_fase(s, 4) * 4 * math.pi);
    final naranja =
        Color.lerp(AppColors.orange, const Color(0xFFFF8A43), brillo)!;
    final parpado =
        _tramos(_fase(s, 5), const [(0, 1), (.92, 1), (.95, .1), (1, 1)]);
    canvas.save();
    canvas.translate(0, 114);
    canvas.scale(1, parpado);
    canvas.translate(0, -114);
    for (final dx in [-30.0, 30.0]) {
      final v = Path()
        ..moveTo(84 + dx, 100)
        ..lineTo(95 + dx, 100)
        ..lineTo(100 + dx, 112)
        ..lineTo(105 + dx, 100)
        ..lineTo(116 + dx, 100)
        ..lineTo(104 + dx, 128)
        ..lineTo(96 + dx, 128)
        ..close();
      canvas.drawPath(v, Paint()..color = naranja);
      canvas.drawPath(
          v,
          Paint()
            ..color = naranja
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..strokeJoin = StrokeJoin.round);
    }
    canvas.restore();

    // Reflejo que cruza los anteojos cada 3,5 s.
    final fr = _fase(s, 3.5);
    final opacidad = _tramos(
        fr, const [(0, 0), (.55, 0), (.6, .55), (.85, .55), (.9, 0), (1, 0)]);
    if (opacidad > 0 && s > 0) {
      final x = _tramos(fr, const [(0, -90), (.55, -90), (.85, 110), (1, 110)]);
      canvas.save();
      canvas.clipRRect(RRect.fromRectAndRadius(
          const Rect.fromLTWH(40, 92, 120, 42), const Radius.circular(21)));
      final reflejo = Path()
        ..moveTo(80 + x, 80)
        ..lineTo(94 + x, 80)
        ..lineTo(69 + x, 150)
        ..lineTo(55 + x, 150)
        ..close();
      canvas.drawPath(reflejo,
          Paint()..color = AppColors.white.withValues(alpha: opacidad));
      canvas.restore();
    }

    // Hocico y nariz (olfatea cada 1,6 s).
    canvas.drawOval(
        Rect.fromCenter(center: const Offset(100, 160), width: 44, height: 28),
        blanco);
    final fn = _fase(s, 1.6);
    final ancho = _tramos(
        fn, const [(0, 1), (.6, 1), (.7, 1.25), (.8, 1), (.9, 1.2), (1, 1)]);
    final altoNariz = _tramos(
        fn, const [(0, 1), (.6, 1), (.7, .85), (.8, 1), (.9, .9), (1, 1)]);
    canvas.drawOval(
        Rect.fromCenter(
            center: const Offset(100, 154),
            width: 14 * ancho,
            height: 10 * altoNariz),
        negro);
    canvas.restore();
  }

  @override
  bool shouldRepaint(OsoPainter old) => old.segundos != segundos;
}
