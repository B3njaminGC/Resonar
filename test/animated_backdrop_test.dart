import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:play_music_app/core/widgets/animated_backdrop.dart';

void main() {
  group('backdropBlobCenter', () {
    test('al cerrar el ciclo queda donde empezó (sin salto al repetir)', () {
      for (var i = 0; i < backdropBlobCount; i++) {
        final start = backdropBlobCenter(i, 0);
        final end = backdropBlobCenter(i, 1);
        expect((start - end).distance, lessThan(1e-9));
      }
    });

    test('se mueve de verdad entre un instante y otro', () {
      for (var i = 0; i < backdropBlobCount; i++) {
        final a = backdropBlobCenter(i, 0);
        final b = backdropBlobCenter(i, 0.25);
        expect((a - b).distance, greaterThan(0.05));
      }
    });

    test('nunca se aleja mucho de la pantalla', () {
      for (var i = 0; i < backdropBlobCount; i++) {
        for (var step = 0; step <= 100; step++) {
          final point = backdropBlobCenter(i, step / 100);
          expect(point.dx, inInclusiveRange(-0.1, 1.1));
          expect(point.dy, inInclusiveRange(-0.1, 1.1));
        }
      }
    });
  });

  group('backdropBlobColor', () {
    const accent = Color(0xFF1DB954);

    test('la primera mancha es el acento, con la transparencia pedida', () {
      final color = backdropBlobColor(accent, 0, alpha: 0.3);
      expect(color.a, closeTo(0.3, 0.01));
      expect(color.r, closeTo(accent.r, 0.01));
      expect(color.g, closeTo(accent.g, 0.01));
      expect(color.b, closeTo(accent.b, 0.01));
    });

    test('las otras cambian de tono', () {
      final base = backdropBlobColor(accent, 0, alpha: 1);
      expect(backdropBlobColor(accent, 1, alpha: 1), isNot(base));
      expect(backdropBlobColor(accent, 2, alpha: 1), isNot(base));
    });
  });
}
