import 'package:flutter/animation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:play_music_app/core/lru_cache.dart';
import 'package:play_music_app/core/widgets/animated_backdrop.dart';
import 'package:play_music_app/core/widgets/track_artwork.dart';

void main() {
  group('LruCache', () {
    test('guarda y devuelve', () {
      final cache = LruCache<String, int>(2)..put('a', 1);
      expect(cache.get('a'), 1);
      expect(cache.get('b'), isNull);
    });

    test('al pasarse del tope se olvida de la que hace más que no se pide', () {
      final cache = LruCache<String, int>(2)
        ..put('a', 1)
        ..put('b', 2);
      cache.get('a'); // 'a' pasa a ser la más reciente
      cache.put('c', 3);
      expect(cache.containsKey('b'), isFalse);
      expect(cache.get('a'), 1);
      expect(cache.get('c'), 3);
      expect(cache.length, 2);
    });

    test('volver a guardar la misma clave no la duplica', () {
      final cache = LruCache<String, int>(2)
        ..put('a', 1)
        ..put('a', 5);
      expect(cache.length, 1);
      expect(cache.get('a'), 5);
    });
  });

  group('artworkDecodeSize', () {
    test('es el tamaño en píxeles reales de la pantalla', () {
      expect(artworkDecodeSize(45, 3), 135);
      expect(artworkDecodeSize(48, 2.75), 132);
    });

    test('no pasa de un tope razonable', () {
      expect(artworkDecodeSize(1000, 4), 2048);
    });

    test('con un tamaño que no sirve no recorta nada', () {
      expect(artworkDecodeSize(double.infinity, 3), isNull);
      expect(artworkDecodeSize(0, 3), isNull);
    });
  });

  group('quantizedStep y SteppedProgress', () {
    test('redondea hacia abajo y cierra el ciclo en 0', () {
      expect(quantizedStep(0, 100), 0);
      expect(quantizedStep(0.5, 100), 50);
      expect(quantizedStep(0.999, 100), 99);
      expect(quantizedStep(1, 100), 0);
    });

    test('solo avisa al cambiar de paso, no en cada cuadro', () {
      final controller = AnimationController(
        vsync: const TestVSync(),
        duration: const Duration(seconds: 1),
      );
      final stepped = SteppedProgress(controller, 10);
      var notified = 0;
      stepped.addListener(() => notified++);
      controller.value = 0.01;
      controller.value = 0.05;
      controller.value = 0.09;
      expect(notified, 0);
      controller.value = 0.11;
      expect(notified, 1);
      expect(stepped.value, closeTo(0.1, 1e-9));
      stepped.dispose();
      controller.dispose();
    });
  });
}
