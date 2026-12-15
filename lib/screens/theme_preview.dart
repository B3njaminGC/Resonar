import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/theme_presets.dart';

/// La "carátula" de un tema: una miniatura de la app pintada con sus colores,
/// su tipografía, la redondez de sus formas y el estilo de su fondo.
class ThemePreview extends StatelessWidget {
  const ThemePreview({
    super.key,
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final ThemePreset preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final outer = math.min(preset.radius + 6, 22).toDouble();
    final inner = math.max(outer - 3, 0).toDouble();
    return Semantics(
      label: 'Tema ${preset.name}',
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 0.78,
              child: Container(
                decoration: BoxDecoration(
                  color: preset.background,
                  borderRadius: BorderRadius.circular(outer),
                  border: Border.all(
                    color: selected
                        ? preset.accent
                        : Colors.grey.withValues(alpha: 0.45),
                    width: selected ? 3 : 1,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(inner),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CustomPaint(painter: _PreviewBackdropPainter(preset)),
                      _PreviewContent(preset: preset),
                      if (selected)
                        Positioned(
                          right: 6,
                          top: 34,
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: preset.accent,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.check,
                              size: 14,
                              color: preset.onAccent,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              preset.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: selected ? FontWeight.bold : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewContent extends StatelessWidget {
  const _PreviewContent({required this.preset});

  final ThemePreset preset;

  Widget _bar(double width, Color color, {double height = 5}) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(3),
    ),
  );

  Widget _row(double art) {
    final artRadius = math.min(preset.radius, 8).toDouble();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      child: Row(
        children: [
          Container(
            width: art,
            height: art,
            decoration: BoxDecoration(
              color: preset.accent.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(artRadius),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _bar(54, preset.text.withValues(alpha: 0.85)),
                const SizedBox(height: 4),
                _bar(34, preset.text.withValues(alpha: 0.4), height: 4),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final rows = box.maxHeight >= 170 ? 3 : 2;
        final playerRadius = math.min(preset.radius, 10).toDouble();
        return Column(
          children: [
            Container(
              height: 28,
              width: double.infinity,
              color: preset.appBar,
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                'Resonar',
                style: TextStyle(
                  color: preset.onAppBar,
                  fontFamily: preset.fontFamily,
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                ),
              ),
            ),
            const SizedBox(height: 4),
            for (var i = 0; i < rows; i++) _row(24),
            const Spacer(),
            Container(
              margin: const EdgeInsets.all(6),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              height: 26,
              decoration: BoxDecoration(
                color: preset.surface,
                borderRadius: BorderRadius.circular(playerRadius),
                border: preset.bordered
                    ? Border.all(color: preset.text.withValues(alpha: 0.35))
                    : null,
              ),
              child: Row(
                children: [
                  Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: preset.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _bar(40, preset.text.withValues(alpha: 0.6), height: 4),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// El fondo de la miniatura: las manchas del tema (fijas) y, si lo tiene, su
/// cuadrícula.
class _PreviewBackdropPainter extends CustomPainter {
  _PreviewBackdropPainter(this.preset);

  final ThemePreset preset;

  @override
  void paint(Canvas canvas, Size size) {
    if (preset.backdrop == BackdropStyle.none) return;
    const spots = [Offset(0.2, 0.3), Offset(0.85, 0.5), Offset(0.5, 0.95)];
    final radius = size.longestSide * 0.55;
    final colors = preset.blobColors;
    for (var i = 0; i < math.min(colors.length, spots.length); i++) {
      final point = Offset(spots[i].dx * size.width, spots[i].dy * size.height);
      final color = colors[i].withValues(alpha: 0.35);
      canvas.drawCircle(
        point,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
          ).createShader(Rect.fromCircle(center: point, radius: radius)),
      );
    }
    if (preset.backdrop == BackdropStyle.grid) {
      final path = Path();
      for (var x = 0.0; x <= size.width; x += 18) {
        path
          ..moveTo(x, 0)
          ..lineTo(x, size.height);
      }
      for (var y = 0.0; y <= size.height; y += 18) {
        path
          ..moveTo(0, y)
          ..lineTo(size.width, y);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = preset.accent.withValues(alpha: 0.12)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }
  }

  @override
  bool shouldRepaint(_PreviewBackdropPainter old) => old.preset != preset;
}
