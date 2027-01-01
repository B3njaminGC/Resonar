import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'vinyl.dart';

/// Los momentos de la animación de inicio, todo en función del avance `t`
/// (0 a 1). Funciones puras para poder probarlas sin dibujar nada.
class IntroTimeline {
  IntroTimeline._();

  /// Duración total.
  static const Duration duration = Duration(milliseconds: 3000);

  static double _span(double t, double from, double to) =>
      ((t - from) / (to - from)).clamp(0.0, 1.0);

  /// El disco sube desde abajo, pasándose un poco antes de acomodarse:
  /// 0 = fuera de la pantalla, 1 = en su lugar.
  static double discRise(double t) =>
      Curves.easeOutBack.transform(_span(t, 0.0, 0.27));

  /// Las notas que deja la pantalla de arranque del sistema se van mientras
  /// llega el disco.
  static double splashNotes(double t) => 1 - _span(t, 0.0, 0.12);

  /// El brazo baja hasta apoyar la púa (0 a 1).
  static double arm(double t) =>
      Curves.easeInOutCubic.transform(_span(t, 0.27, 0.47));

  static double armOpacity(double t) => _span(t, 0.17, 0.27);

  /// Giro del disco, en radianes.
  static double spin(double t) => t * 9;

  /// Onda [index] (0 a 2) que sale del disco: avance 0 a 1.
  static double ring(double t, int index) =>
      _span(t, 0.47 + index * 0.08, 0.80 + index * 0.08);

  /// Opacidad del nombre y de la frase.
  static double text(double t) =>
      Curves.easeOut.transform(_span(t, 0.50, 0.72));

  /// Brillo del color de acento de fondo.
  static double glow(double t) =>
      Curves.easeOut.transform(_span(t, 0.20, 0.60));

  /// Opacidad de toda la animación: se va al final para mostrar la app.
  static double overlay(double t) => 1 - Curves.easeIn.transform(_span(t, 0.90, 1.0));
}

/// Pone la animación de inicio encima de la app, una sola vez por arranque.
class IntroGate extends StatefulWidget {
  const IntroGate({
    super.key,
    required this.enabled,
    required this.accent,
    required this.child,
  });

  /// Si es `false` no se muestra (primer uso, animación apagada).
  final bool enabled;

  /// Color de acento del tema en uso (anillos, barras y resplandor).
  final Color accent;
  final Widget child;

  static bool _alreadyShown = false;

  @override
  State<IntroGate> createState() => _IntroGateState();
}

class _IntroGateState extends State<IntroGate> {
  late bool _visible = widget.enabled && !IntroGate._alreadyShown;

  void _done() {
    IntroGate._alreadyShown = true;
    if (mounted) setState(() => _visible = false);
  }

  @override
  Widget build(BuildContext context) {
    // Con las animaciones del sistema desactivadas no se muestra.
    final skip = MediaQuery.disableAnimationsOf(context);
    final show = _visible && !skip;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (show) IntroSplash(accent: widget.accent, onDone: _done),
      ],
    );
  }
}

/// La animación: un vinilo sube girando, baja la púa, salen ondas del color de
/// acento y aparece el nombre.
class IntroSplash extends StatefulWidget {
  const IntroSplash({super.key, required this.accent, required this.onDone});

  final Color accent;
  final VoidCallback onDone;

  @override
  State<IntroSplash> createState() => _IntroSplashState();
}

class _IntroSplashState extends State<IntroSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: IntroTimeline.duration,
  );

  @override
  void initState() {
    super.initState();
    _controller.forward().whenComplete(widget.onDone);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.accent;
    return GestureDetector(
      // Tocar la pantalla la saltea.
      behavior: HitTestBehavior.opaque,
      onTap: widget.onDone,
      child: LayoutBuilder(
        builder: (context, box) {
          final radius = math.min(box.maxWidth, box.maxHeight) * 0.32;
          final centerY = box.maxHeight * 0.42;
          return AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = _controller.value;
              final text = IntroTimeline.text(t);
              return Opacity(
                opacity: IntroTimeline.overlay(t),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CustomPaint(
                      painter: _IntroPainter(t: t, accent: accent, radius: radius),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      top: centerY + radius * 1.55 + (1 - text) * 14,
                      child: Opacity(
                        opacity: text,
                        child: Column(
                          children: [
                            Text(
                              'Resonar',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 34,
                                fontWeight: FontWeight.w300,
                                letterSpacing: 4 + (1 - text) * 10,
                                decoration: TextDecoration.none,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Tu música, sin conexión',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.6),
                                fontSize: 13,
                                letterSpacing: 1.5,
                                fontWeight: FontWeight.w400,
                                decoration: TextDecoration.none,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _IntroPainter extends CustomPainter {
  _IntroPainter({required this.t, required this.accent, required this.radius});

  final double t;
  final Color accent;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = vinylBackground);
    final color = vinylAccent(accent);
    final center = Offset(size.width / 2, size.height * 0.42);

    // Resplandor del color de acento.
    final glow = IntroTimeline.glow(t);
    if (glow > 0) {
      final reach = size.longestSide * 0.5;
      canvas.drawCircle(
        center,
        reach,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: 0.30 * glow),
              color.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: center, radius: reach)),
      );
    }

    // Ondas que salen del disco.
    for (var i = 0; i < 3; i++) {
      final p = IntroTimeline.ring(t, i);
      if (p <= 0 || p >= 1) continue;
      canvas.drawCircle(
        center,
        radius * (1 + 0.9 * p),
        Paint()
          ..color = color.withValues(alpha: 0.6 * (1 - p))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * (1 - p) + 0.5,
      );
    }

    // Las notas de la pantalla de arranque, que se desvanecen.
    final notes = IntroTimeline.splashNotes(t);
    if (notes > 0) {
      paintIntroNotes(
        canvas,
        Rect.fromCircle(
          center: size.center(Offset.zero),
          radius: size.shortestSide * 0.19,
        ),
        Paint()..color = const Color(0xFFFF7043).withValues(alpha: notes),
      );
    }

    final start = size.height + radius * 1.2;
    final disc = Offset(
      center.dx,
      start + (center.dy - start) * IntroTimeline.discRise(t),
    );
    paintVinylDisc(
      canvas,
      disc,
      radius,
      angle: IntroTimeline.spin(t),
      accent: color,
    );
    paintIntroArm(
      canvas,
      center,
      radius,
      lowered: IntroTimeline.arm(t),
      opacity: IntroTimeline.armOpacity(t),
      accent: color,
    );
  }

  @override
  bool shouldRepaint(_IntroPainter old) =>
      old.t != t || old.accent != accent || old.radius != radius;
}

/// Dibuja ♫ dentro de [box] (la misma figura que el ícono de la app, en
/// coordenadas de 0 a 100).
void paintIntroNotes(Canvas canvas, Rect box, Paint paint) {
  Offset p(double x, double y) =>
      Offset(box.left + x / 100 * box.width, box.top + y / 100 * box.height);

  for (final head in const [Offset(27, 74), Offset(69, 64)]) {
    canvas
      ..save()
      ..translate(p(head.dx, head.dy).dx, p(head.dx, head.dy).dy)
      ..rotate(-22 * math.pi / 180)
      ..drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: 28 / 100 * box.width,
          height: 21 / 100 * box.height,
        ),
        paint,
      )
      ..restore();
  }
  Path polygon(List<Offset> points) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    return path..close();
  }

  canvas
    ..drawPath(polygon([p(36, 72), p(42, 72), p(42, 26), p(36, 26)]), paint)
    ..drawPath(polygon([p(78, 62), p(84, 62), p(84, 17), p(78, 17)]), paint)
    ..drawPath(polygon([p(36, 25), p(84, 14), p(84, 29), p(36, 40)]), paint);
}
