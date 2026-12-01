import 'dart:async';

import 'package:flutter/material.dart';

import '../../theme/accent.dart';

/// Letra (A–Z) con la que se ordena [text], o `#` si no empieza con una
/// letra. Las vocales con tilde y la ñ cuentan como su letra sin marca.
String sectionLetterOf(String text) {
  final trimmed = text.trimLeft();
  if (trimmed.isEmpty) return '#';
  const accents = {
    'Á': 'A', 'À': 'A', 'Ä': 'A', 'Â': 'A',
    'É': 'E', 'È': 'E', 'Ë': 'E', 'Ê': 'E',
    'Í': 'I', 'Ì': 'I', 'Ï': 'I', 'Î': 'I',
    'Ó': 'O', 'Ò': 'O', 'Ö': 'O', 'Ô': 'O',
    'Ú': 'U', 'Ù': 'U', 'Ü': 'U', 'Û': 'U',
    'Ñ': 'N',
  };
  final first = trimmed.substring(0, 1).toUpperCase();
  final letter = accents[first] ?? first;
  final code = letter.codeUnitAt(0);
  return code >= 65 && code <= 90 ? letter : '#';
}

/// Qué fracción (0 a 1) de la lista se recorrió.
double scrollFraction(double offset, double maxExtent) =>
    maxExtent <= 0 ? 0 : (offset / maxExtent).clamp(0.0, 1.0);

/// Alto del tirador: proporcional a lo que se ve, pero nunca tan chico que no
/// se pueda agarrar con el dedo.
double thumbExtentFor({
  required double track,
  required double viewport,
  required double content,
  double min = 52,
}) {
  if (content <= 0) return track;
  return (track * viewport / content).clamp(min, track);
}

/// A qué posición de la lista (0 a 1) corresponde el dedo en [dy], dentro de
/// una pista de [track] con un tirador de [thumb] (el dedo queda al centro).
double fractionFromDrag({
  required double dy,
  required double track,
  required double thumb,
}) {
  final free = track - thumb;
  if (free <= 0) return 0;
  return ((dy - thumb / 2) / free).clamp(0.0, 1.0);
}

/// Número de fila que está arriba de todo con [offset].
int itemIndexAt({
  required double offset,
  required double itemExtent,
  required int count,
}) {
  if (count <= 0 || itemExtent <= 0) return 0;
  return (offset / itemExtent).floor().clamp(0, count - 1);
}

/// Barra al costado de una lista larga: muestra por dónde vas y se puede
/// arrastrar para saltar. Mientras se arrastra aparece un globito con
/// [labelFor] (la letra, o el número de canción).
///
/// Solo funciona con filas de alto fijo ([itemExtent]), que es como están
/// armadas las listas largas de la app.
class FastScrollbar extends StatefulWidget {
  const FastScrollbar({
    super.key,
    required this.controller,
    required this.itemCount,
    required this.itemExtent,
    required this.labelFor,
    required this.child,
  });

  final ScrollController controller;
  final int itemCount;
  final double itemExtent;
  final String Function(int index) labelFor;
  final Widget child;

  @override
  State<FastScrollbar> createState() => _FastScrollbarState();
}

class _FastScrollbarState extends State<FastScrollbar> {
  bool _visible = false;
  bool _dragging = false;
  Timer? _hide;

  void _show() {
    _hide?.cancel();
    if (!_visible) setState(() => _visible = true);
    if (!_dragging) {
      _hide = Timer(const Duration(milliseconds: 1500), () {
        if (mounted && !_dragging) setState(() => _visible = false);
      });
    }
  }

  @override
  void dispose() {
    _hide?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.metrics.axis == Axis.vertical &&
            notification is ScrollUpdateNotification &&
            notification.metrics.maxScrollExtent > 0) {
          _show();
        }
        return false;
      },
      child: Stack(
        children: [
          widget.child,
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, box) => ListenableBuilder(
                listenable: widget.controller,
                builder: (context, _) => _bar(context, box.maxHeight),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bar(BuildContext context, double track) {
    final controller = widget.controller;
    if (!controller.hasClients || !controller.position.hasContentDimensions) {
      return const SizedBox.shrink();
    }
    final position = controller.position;
    final max = position.maxScrollExtent;
    if (max <= 0) return const SizedBox.shrink();

    final thumb = thumbExtentFor(
      track: track,
      viewport: position.viewportDimension,
      content: position.viewportDimension + max,
    );
    final fraction = scrollFraction(position.pixels, max);
    final top = fraction * (track - thumb);
    final index = itemIndexAt(
      offset: position.pixels,
      itemExtent: widget.itemExtent,
      count: widget.itemCount,
    );
    final accent = context.accent;

    void jumpTo(double dy) {
      final target = fractionFromDrag(dy: dy, track: track, thumb: thumb) * max;
      controller.jumpTo(target);
    }

    return IgnorePointer(
      ignoring: !_visible && !_dragging,
      child: AnimatedOpacity(
        opacity: _visible || _dragging ? 1 : 0,
        duration: const Duration(milliseconds: 200),
        child: Stack(
          children: [
            if (_dragging)
              Positioned(
                right: 44,
                top: (top + thumb / 2 - 28).clamp(0.0, track - 56),
                child: Container(
                  constraints: const BoxConstraints(minWidth: 56),
                  height: 56,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: const [
                      BoxShadow(color: Color(0x55000000), blurRadius: 8),
                    ],
                  ),
                  child: Text(
                    widget.labelFor(index),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            Positioned(
              right: 0,
              top: top,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onVerticalDragStart: (_) {
                  _hide?.cancel();
                  setState(() => _dragging = true);
                },
                onVerticalDragUpdate: (details) =>
                    jumpTo(top + details.localPosition.dy),
                onVerticalDragEnd: (_) {
                  setState(() => _dragging = false);
                  _show();
                },
                onVerticalDragCancel: () {
                  setState(() => _dragging = false);
                  _show();
                },
                // Zona de agarre ancha; la rayita que se ve es más finita.
                child: SizedBox(
                  width: 36,
                  height: thumb,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Container(
                      width: _dragging ? 8 : 5,
                      height: thumb - 8,
                      margin: const EdgeInsets.only(right: 3),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: _dragging ? 1 : 0.7),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
