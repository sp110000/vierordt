// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/widgets/vierordt_logo.dart
//
// Logotipo de Vierordt: el oso de anteojos (assets/brand/vierordt-icono.svg),
// dibujado con la MISMA geometría del SVG (lienzo de 200 × 200) para poder
// animarlo sin dependencias nuevas.
//
// `animate: true` (mientras el modelo responde): el oso asiente suavemente,
// mueve las orejas y la V de los anteojos late. Respeta «reducir movimiento»
// del sistema (MediaQuery.disableAnimations): entonces se queda quieto.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_colors.dart';

class VierordtLogo extends StatefulWidget {
  const VierordtLogo({super.key, this.size = 32, this.animate = false});

  final double size;

  /// Anima el oso (p. ej. mientras genera una respuesta).
  final bool animate;

  @override
  State<VierordtLogo> createState() => _VierordtLogoState();
}

class _VierordtLogoState extends State<VierordtLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1400));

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
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.animate && !reduce) {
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
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) => CustomPaint(painter: _OsoPainter(t: _c.value)),
        ),
      ),
    );
  }
}

class _OsoPainter extends CustomPainter {
  _OsoPainter({required this.t});

  /// Fase de la animación (0..1); 0 = reposo.
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 200, size.height / 200);
    final fill = Paint()..color = AppColors.black;
    final white = Paint()..color = AppColors.white;
    Paint stroke(double w) => Paint()
      ..color = AppColors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w;

    // Fondo: cuadrado redondeado negro (no se mueve).
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(0, 0, 200, 200), const Radius.circular(44)),
        fill);

    final wave = math.sin(t * 2 * math.pi);
    // Cabeza: asiente (±3°) y sube/baja 3 unidades, sobre el centro de la cara.
    canvas.save();
    canvas.translate(100, 116 + wave * 3);
    canvas.rotate(wave * 3 * math.pi / 180);
    canvas.translate(-100, -116);

    // Orejas (se levantan un poco a destiempo).
    final ear = math.sin(t * 4 * math.pi) * 2.5;
    for (final cx in [52.0, 148.0]) {
      final c = Offset(cx, 54 - math.max(0.0, cx < 100 ? ear : -ear));
      canvas.drawCircle(c, 22, fill);
      canvas.drawCircle(c, 22, stroke(10));
    }
    // Cara.
    final face = Rect.fromCenter(
        center: const Offset(100, 116), width: 160, height: 136);
    canvas.drawOval(face, fill);
    canvas.drawOval(face, stroke(10));
    // Anteojos.
    final glasses = RRect.fromRectAndRadius(
        const Rect.fromLTWH(36, 88, 128, 50), const Radius.circular(25));
    canvas.drawRRect(glasses, fill);
    canvas.drawRRect(glasses, stroke(8));
    // V naranja: late con la animación.
    final v = Path()
      ..moveTo(84, 100)
      ..lineTo(95, 100)
      ..lineTo(100, 112)
      ..lineTo(105, 100)
      ..lineTo(116, 100)
      ..lineTo(104, 128)
      ..lineTo(96, 128)
      ..close();
    final pulse =
        t == 0 ? 1.0 : 0.65 + 0.35 * (0.5 + 0.5 * math.cos(t * 4 * math.pi));
    final orange = AppColors.orange.withValues(alpha: pulse);
    canvas.drawPath(v, Paint()..color = orange);
    canvas.drawPath(
        v,
        Paint()
          ..color = orange
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeJoin = StrokeJoin.round);
    // Hocico y nariz.
    canvas.drawOval(
        Rect.fromCenter(center: const Offset(100, 160), width: 44, height: 28),
        white);
    canvas.drawOval(
        Rect.fromCenter(center: const Offset(100, 154), width: 14, height: 10),
        fill);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_OsoPainter old) => old.t != t;
}
