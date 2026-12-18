import 'dart:math' as math;

import 'package:flutter/material.dart';


/// Los momentos de la animación de inicio, todo en función del avance `t`
/// (0 a 1). Funciones puras para poder probarlas sin dibujar nada.
class IntroTimeline {
  IntroTimeline._();

  /// Duración total.
  static const Duration duration = Duration(milliseconds: 2400);

  static double _span(double t, double from, double to) =>
      ((t - from) / (to - from)).clamp(0.0, 1.0);

  /// El logo sube desde el centro (donde lo deja la pantalla de arranque del
  /// sistema) hasta su lugar: 0 = centro, 1 = arriba.
  static double logoLift(double t) =>
      Curves.easeInOutCubic.transform(_span(t, 0.04, 0.34));

  /// Anillo [index] (0 a 2) que se expande desde el logo: avance 0 a 1.
  static double ring(double t, int index) =>
      Curves.easeOut.transform(_span(t, 0.16 + index * 0.12, 0.62 + index * 0.12));

  /// Cuánto se mueven las barras en este momento (aparecen y se apagan).
  static double barsEnvelope(double t) {
    final rise = _span(t, 0.26, 0.40);
    final fall = 1 - _span(t, 0.78, 0.90);
    return math.min(rise, fall);
  }

  /// Altura de la barra [index] (0 a 1).
  static double bar(double t, int index) {
    final wave = math.sin(2 * math.pi * (t * 2.4 + index * 0.17)).abs();
    return barsEnvelope(t) * (0.3 + 0.7 * wave);
  }

  /// Opacidad del nombre y de la frase.
  static double text(double t) =>
      Curves.easeOut.transform(_span(t, 0.36, 0.56));

  /// Brillo del color de acento de fondo.
  static double glow(double t) =>
      Curves.easeOut.transform(_span(t, 0.10, 0.60)) *
      (1 - _span(t, 0.86, 1.0));

  /// Opacidad de toda la animación: se va al final para mostrar la app.
  static double overlay(double t) => 1 - Curves.easeIn.transform(_span(t, 0.86, 1.0));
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

/// La animación: las notas del logo suben, laten anillos del color de acento,
/// barras de ecualizador se mueven y aparece el nombre.
class IntroSplash extends StatefulWidget {
  const IntroSplash({super.key, required this.accent, required this.onDone});

  final Color accent;
  final VoidCallback onDone;

  @override
  State<IntroSplash> createState() => _IntroSplashState();
}

class _IntroSplashState extends State<IntroSplash>
    with SingleTickerProviderStateMixin {
  static const Color _background = Color(0xFF140C08);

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
          final side = math.min(box.maxWidth, box.maxHeight) * 0.38;
          final centerY = box.maxHeight * 0.40;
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
                      painter: _IntroPainter(t: t, accent: accent, side: side),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      top: centerY + side * 0.5 + 56 + (1 - text) * 14,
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
  _IntroPainter({required this.t, required this.accent, required this.side});

  final double t;
  final Color accent;
  final double side;

  static const Color _orangeTop = Color(0xFFFF7043);
  static const Color _orangeBottom = Color(0xFFE64A19);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = _IntroSplashState._background,
    );
    final lift = IntroTimeline.logoLift(t);
    final centerY = _lerp(size.height * 0.5, size.height * 0.40, lift);
    final center = Offset(size.width / 2, centerY);

    // Resplandor del color de acento.
    final glow = IntroTimeline.glow(t);
    if (glow > 0) {
      final radius = size.longestSide * 0.7;
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              accent.withValues(alpha: 0.38 * glow),
              accent.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }

    // Anillos que se expanden.
    for (var i = 0; i < 3; i++) {
      final p = IntroTimeline.ring(t, i);
      if (p <= 0 || p >= 1) continue;
      canvas.drawCircle(
        center,
        side * (0.35 + 1.15 * p),
        Paint()
          ..color = accent.withValues(alpha: 0.55 * (1 - p))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5 * (1 - p) + 0.5,
      );
    }

    // Barras de ecualizador, debajo del logo.
    final envelope = IntroTimeline.barsEnvelope(t);
    if (envelope > 0) {
      const count = 9;
      const barWidth = 6.0;
      const gap = 7.0;
      const maxHeight = 34.0;
      final total = count * barWidth + (count - 1) * gap;
      final baseline = centerY + side * 0.5 + 40;
      for (var i = 0; i < count; i++) {
        final height = math.max(3.0, maxHeight * IntroTimeline.bar(t, i));
        final left = center.dx - total / 2 + i * (barWidth + gap);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(left, baseline - height, barWidth, height),
            const Radius.circular(3),
          ),
          Paint()..color = accent.withValues(alpha: 0.9),
        );
      }
    }

    // El logo: las notas.
    paintIntroNotes(
      canvas,
      Rect.fromCenter(center: center, width: side, height: side),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_orangeTop, _orangeBottom],
        ).createShader(
          Rect.fromCenter(center: center, width: side, height: side),
        ),
    );
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;

  @override
  bool shouldRepaint(_IntroPainter old) =>
      old.t != t || old.accent != accent || old.side != side;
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
