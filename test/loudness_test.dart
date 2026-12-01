import 'package:flutter_test/flutter_test.dart';
import 'package:play_music_app/core/loudness.dart';

void main() {
  group('gainForLoudness', () {
    test('una canción que ya está en el objetivo o más baja no se toca', () {
      expect(gainForLoudness(-14), 1.0);
      expect(gainForLoudness(-20), 1.0);
      expect(gainForLoudness(-40), 1.0);
    });

    test('una más fuerte se baja la diferencia', () {
      // 6 dB más fuerte que el objetivo: la mitad del volumen, más o menos.
      expect(gainForLoudness(-8), closeTo(0.5, 0.01));
      expect(gainForLoudness(-11), closeTo(0.708, 0.01));
    });

    test('nunca se baja de golpe más del mínimo', () {
      expect(gainForLoudness(0), minLevelGain);
      expect(gainForLoudness(-1), greaterThanOrEqualTo(minLevelGain));
    });

    test('nunca sube el volumen', () {
      for (var db = -60.0; db <= 0; db += 3) {
        expect(gainForLoudness(db), lessThanOrEqualTo(1.0), reason: '$db');
      }
    });

    test('un dato roto no mueve nada', () {
      expect(gainForLoudness(double.nan), 1.0);
      expect(gainForLoudness(double.infinity), 1.0);
      expect(gainForLoudness(double.negativeInfinity), 1.0);
    });
  });
}
