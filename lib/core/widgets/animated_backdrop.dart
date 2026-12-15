import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';

import '../app_settings.dart';
import '../../theme/accent.dart';
import '../../theme/theme_controller.dart';
import '../../theme/theme_presets.dart';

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

/// Colores de las manchas: los del tema si tiene los suyos, y si no el acento
/// con dos tonos vecinos. Ya llevan la transparencia puesta.
List<Color> backdropColorsFor(
  Color accent,
  ThemePreset? preset, {
  required double alpha,
}) {
  if (preset != null) {
    return [
      for (final color in preset.blobColors) color.withValues(alpha: alpha),
    ];
  }
  return [
    for (var i = 0; i < backdropBlobCount; i++)
      backdropBlobColor(accent, i, alpha: alpha),
  ];
}

/// Cuadros por segundo del fondo animado. El movimiento es lento, así que a
/// 30 se ve igual de fluido que a 60 (o 120) y se dibuja la mitad o menos.
const int backdropFps = 30;

/// Duración de una vuelta completa del fondo.
const Duration backdropCycle = Duration(seconds: 45);

/// En qué paso de [steps] va un avance [progress] (0 a 1). Vuelve a 0 al
/// cerrar el ciclo.
int quantizedStep(double progress, int steps) =>
    (progress * steps).floor() % steps;

/// Avisa solo cuando el avance de [source] pasa al paso siguiente, no en cada
/// cuadro de la pantalla.
class SteppedProgress extends ChangeNotifier {
  SteppedProgress(this._source, this.steps)
    : _step = quantizedStep(_source.value, steps) {
    _source.addListener(_onTick);
  }

  final Animation<double> _source;
  final int steps;
  int _step;

  /// Avance (0 a 1) ya redondeado al paso.
  double get value => _step / steps;

  void _onTick() {
    final next = quantizedStep(_source.value, steps);
    if (next == _step) return;
    _step = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _source.removeListener(_onTick);
    super.dispose();
  }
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
    duration: backdropCycle,
  );
  late final SteppedProgress _progress = SteppedProgress(
    _controller,
    backdropCycle.inSeconds * backdropFps,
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
    _progress.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final preset = AppThemeController.instance.preset;
    final style = preset?.backdrop ?? BackdropStyle.blobs;
    final accent = context.accent;
    return ValueListenableBuilder<bool>(
      valueListenable: BackdropSetting.enabled,
      builder: (context, enabled, child) {
        if (!enabled || style == BackdropStyle.none) return child!;
        final alpha = dark ? 0.30 : 0.20;
        return Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _BackdropPainter(
                    progress: _progress,
                    colors: backdropColorsFor(accent, preset, alpha: alpha),
                    gridColor: style == BackdropStyle.grid
                        ? accent.withValues(alpha: 0.10)
                        : null,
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
    required this.progress,
    required this.colors,
    this.gridColor,
  }) : super(repaint: progress);

  final SteppedProgress progress;

  /// Un color por mancha, con su transparencia.
  final List<Color> colors;

  /// Si no es `null`, se dibuja además una cuadrícula que se desplaza.
  final Color? gridColor;

  static const double _cell = 36;

  void _paintGrid(Canvas canvas, Size size, Color color) {
    // Ocho celdas por ciclo: el desplazamiento cierra justo al repetirse.
    final shift = (progress.value * 8 % 1) * _cell;
    final path = Path();
    for (var x = 0.0; x <= size.width; x += _cell) {
      path
        ..moveTo(x, 0)
        ..lineTo(x, size.height);
    }
    for (var y = shift - _cell; y <= size.height; y += _cell) {
      path
        ..moveTo(0, y)
        ..lineTo(size.width, y);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.longestSide * 0.62;
    for (var i = 0; i < colors.length; i++) {
      final center = backdropBlobCenter(i, progress.value);
      final point = Offset(center.dx * size.width, center.dy * size.height);
      final color = colors[i];
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: point, radius: radius));
      canvas.drawCircle(point, radius, paint);
    }
    final grid = gridColor;
    if (grid != null) _paintGrid(canvas, size, grid);
  }

  @override
  bool shouldRepaint(_BackdropPainter old) =>
      old.gridColor != gridColor || !listEquals(old.colors, colors);
}
