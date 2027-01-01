import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'intro_splash.dart' show paintIntroNotes;

/// Fondo de las pantallas con vinilo (el mismo de la pantalla de arranque).
const Color vinylBackground = Color(0xFF140C08);

const Color _armColor = Color(0xFFD9CFC9);

/// El color de acento, aclarado si sobre el fondo oscuro no se vería (el
/// tema Papel usa casi negro).
Color vinylAccent(Color accent) =>
    accent.computeLuminance() < 0.08 ? const Color(0xFFE8E8E8) : accent;

/// Dibuja el disco con surcos, brillos y etiqueta. [angle] es el giro.
void paintVinylDisc(
  Canvas canvas,
  Offset center,
  double radius, {
  required double angle,
  required Color accent,
  bool notes = true,
}) {
  final k = radius / 120;
  canvas
    ..save()
    ..translate(center.dx, center.dy)
    ..rotate(angle)
    ..drawCircle(Offset.zero, radius, Paint()..color = const Color(0xFF0A0605));
  final groove = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1
    ..color = Colors.white.withValues(alpha: 0.09);
  for (var r = 54.0; r < 116; r += 6) {
    canvas.drawCircle(Offset.zero, r * k, groove);
  }
  final shine = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 14 * k
    ..color = Colors.white.withValues(alpha: 0.22);
  final shineRect = Rect.fromCircle(center: Offset.zero, radius: 85 * k);
  canvas
    ..drawArc(shineRect, -0.25, 0.5, false, shine)
    ..drawArc(shineRect, math.pi - 0.25, 0.5, false, shine)
    ..drawCircle(Offset.zero, 48 * k, Paint()..color = accent);
  if (notes) {
    final light =
        ThemeData.estimateBrightnessForColor(accent) == Brightness.dark;
    paintIntroNotes(
      canvas,
      Rect.fromCircle(center: Offset.zero, radius: 29 * k),
      Paint()..color = light ? Colors.white : vinylBackground,
    );
  }
  canvas.restore();
}

/// El brazo del tocadiscos al empezar: gira desde afuera ([lowered] 0) hasta
/// apoyarse en el disco ([lowered] 1).
void paintIntroArm(
  Canvas canvas,
  Offset center,
  double radius, {
  required double lowered,
  required double opacity,
  required Color accent,
}) {
  if (opacity <= 0) return;
  final k = radius / 120;
  final arm = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 5 * k
    ..strokeCap = StrokeCap.round
    ..color = _armColor.withValues(alpha: opacity);
  canvas
    ..save()
    ..translate(center.dx + 135 * k, center.dy - 130 * k)
    ..rotate(-0.5 + 0.85 * lowered)
    ..drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(0, 95 * k)
        ..lineTo(-18 * k, 130 * k),
      arm,
    )
    ..drawCircle(
      Offset.zero,
      13 * k,
      Paint()..color = _armColor.withValues(alpha: opacity),
    )
    ..translate(-20 * k, 133 * k)
    ..rotate(0.5)
    ..drawRect(
      Rect.fromLTWH(-8 * k, -6 * k, 16 * k, 24 * k),
      Paint()..color = accent.withValues(alpha: opacity),
    )
    ..restore();
}

/// El disco de la descarga: la púa avanza hacia el centro y va "grabando"
/// los surcos; al terminar aparece un tilde.
class VinylProgress extends StatefulWidget {
  const VinylProgress({
    super.key,
    required this.value,
    required this.done,
    required this.accent,
    required this.size,
  });

  /// Avance de 0 a 1.
  final double value;
  final bool done;
  final Color accent;

  /// Ancho y alto del dibujo.
  final double size;

  @override
  State<VinylProgress> createState() => _VinylProgressState();
}

class _VinylProgressState extends State<VinylProgress>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1960),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _spin.stop();
    } else if (!_spin.isAnimating) {
      _spin.repeat();
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: widget.value),
      duration: const Duration(milliseconds: 250),
      builder: (context, value, _) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: widget.done ? 1 : 0),
        duration: const Duration(milliseconds: 500),
        builder: (context, check, _) => AnimatedBuilder(
          animation: _spin,
          builder: (context, _) => CustomPaint(
            size: Size.square(widget.size),
            painter: _ProgressPainter(
              value: value,
              check: check,
              angle: _spin.value * 2 * math.pi,
              accent: widget.accent,
            ),
          ),
        ),
      ),
    );
  }
}

class _ProgressPainter extends CustomPainter {
  _ProgressPainter({
    required this.value,
    required this.check,
    required this.angle,
    required this.accent,
  });

  final double value;
  final double check;
  final double angle;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2.6;
    final k = radius / 128;
    paintVinylDisc(
      canvas,
      center,
      radius,
      angle: angle,
      accent: accent,
      notes: check <= 0,
    );

    // Surcos ya grabados y posición de la púa.
    final needle = radius - 6 * k - (radius - 62 * k) * value;
    final outer = radius - 4 * k;
    if (outer - needle > 0.5) {
      canvas.drawCircle(
        center,
        (outer + needle) / 2,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = outer - needle
          ..color = accent.withValues(alpha: 0.42),
      );
    }

    if (check > 0) {
      final s = 48 * k;
      final path = Path()
        ..moveTo(center.dx - s * 0.45, center.dy)
        ..lineTo(center.dx - s * 0.12, center.dy + s * 0.32)
        ..lineTo(center.dx + s * 0.48, center.dy - s * 0.32);
      final metric = path.computeMetrics().first;
      final light =
          ThemeData.estimateBrightnessForColor(accent) == Brightness.dark;
      canvas.drawPath(
        metric.extractPath(0, metric.length * check),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.16
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = light ? Colors.white : vinylBackground,
      );
    }

    final pivot = center + Offset(135 * k, -130 * k);
    final tip = center + Offset(math.cos(-0.6), math.sin(-0.6)) * needle;
    canvas
      ..drawPath(
        Path()
          ..moveTo(pivot.dx, pivot.dy)
          ..quadraticBezierTo(
            pivot.dx + 4 * k,
            (pivot.dy + tip.dy) / 2,
            tip.dx,
            tip.dy,
          ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5 * k
          ..strokeCap = StrokeCap.round
          ..color = _armColor,
      )
      ..drawCircle(pivot, 13 * k, Paint()..color = _armColor)
      ..drawCircle(tip, 8 * k, Paint()..color = accent);
  }

  @override
  bool shouldRepaint(_ProgressPainter old) =>
      old.value != value ||
      old.check != check ||
      old.angle != angle ||
      old.accent != accent;
}
