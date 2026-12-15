import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_settings.dart';
import '../../theme/accent.dart';

/// Si el fondo animado está prendido (Ajustes → Apariencia). Es un aviso en
/// vivo para que prenderlo o apagarlo se note al volver a la Biblioteca.
class BackdropSetting {
  BackdropSetting._();

  static final ValueNotifier<bool> enabled = ValueNotifier<bool>(
    AppSettings.instance.animatedBackdrop,
  );

  static Future<void> set(bool value) async {
    enabled.value = value;
    await AppSettings.instance.setAnimatedBackdrop(value);
  }
}

/// Cuántas manchas se dibujan.
const int backdropBlobCount = 3;

/// Dónde está la mancha [index] en el instante [t] (0 a 1), como fracción del
/// ancho y del alto. Cada una da vueltas enteras por ciclo, así que en `t = 1`
/// queda donde empezó y el movimiento no tiene saltos al repetirse.
Offset backdropBlobCenter(int index, double t) {
  const turnsX = [1, 2, 1];
  const turnsY = [1, 1, 2];
  const phaseX = [0.00, 0.33, 0.66];
  const phaseY = [0.25, 0.60, 0.10];
  const baseX = [0.25, 0.80, 0.50];
  const baseY = [0.20, 0.45, 0.85];
  final i = index % backdropBlobCount;
  final dx = 0.22 * math.sin(2 * math.pi * (t * turnsX[i] + phaseX[i]));
  final dy = 0.18 * math.cos(2 * math.pi * (t * turnsY[i] + phaseY[i]));
  return Offset(baseX[i] + dx, baseY[i] + dy);
}

/// Color de la mancha [index]: el acento, y dos vecinos de tono para que no
/// sea una sola mancha plana.
Color backdropBlobColor(Color accent, int index, {required double alpha}) {
  final hsl = HSLColor.fromColor(accent);
  const shifts = [0.0, 28.0, -28.0];
  final shifted = hsl.withHue((hsl.hue + shifts[index % shifts.length]) % 360);
  return shifted.toColor().withValues(alpha: alpha);
}

/// Fondo con manchas de luz del color de acento que se mueven despacio.
///
/// Es barato: tres degradados radiales en un solo `CustomPaint` aislado en su
/// propia capa; no hay desenfoques. Se frena solo cuando la pantalla queda
/// tapada (los tickers se apagan) y no se mueve si el teléfono tiene las
/// animaciones desactivadas o si se apaga en Ajustes.
class AnimatedBackdrop extends StatefulWidget {
  const AnimatedBackdrop({super.key, required this.child});

  final Widget child;

  @override
  State<AnimatedBackdrop> createState() => _AnimatedBackdropState();
}

class _AnimatedBackdropState extends State<AnimatedBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 45),
  );
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    BackdropSetting.enabled.addListener(_sync);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    _sync();
  }

  void _sync() {
    final shouldRun = BackdropSetting.enabled.value && !_reduceMotion;
    if (shouldRun && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!shouldRun && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    BackdropSetting.enabled.removeListener(_sync);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ValueListenableBuilder<bool>(
      valueListenable: BackdropSetting.enabled,
      builder: (context, enabled, child) {
        if (!enabled) return child!;
        return Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _BackdropPainter(
                    animation: _controller,
                    accent: context.accent,
                    alpha: dark ? 0.30 : 0.20,
                  ),
                ),
              ),
            ),
            child!,
          ],
        );
      },
      child: widget.child,
    );
  }
}

class _BackdropPainter extends CustomPainter {
  _BackdropPainter({
    required this.animation,
    required this.accent,
    required this.alpha,
  }) : super(repaint: animation);

  final Animation<double> animation;
  final Color accent;
  final double alpha;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.longestSide * 0.62;
    for (var i = 0; i < backdropBlobCount; i++) {
      final center = backdropBlobCenter(i, animation.value);
      final point = Offset(center.dx * size.width, center.dy * size.height);
      final color = backdropBlobColor(accent, i, alpha: alpha);
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: point, radius: radius));
      canvas.drawCircle(point, radius, paint);
    }
  }

  @override
  bool shouldRepaint(_BackdropPainter old) =>
      old.accent != accent || old.alpha != alpha;
}
