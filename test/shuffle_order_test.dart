import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:play_music_app/core/shuffle_order.dart';

void main() {
  group('reshuffledFrom', () {
    test('la que suena queda primera y no se pierde ninguna', () {
      final queue = List<int>.generate(20, (i) => i);
      final result = reshuffledFrom(queue, 19, math.Random(1));
      expect(result.first, 19);
      expect(result.length, 20);
      expect(result.toSet(), queue.toSet());
    });

    test('el resto cambia de orden respecto de la vuelta anterior', () {
      final queue = List<int>.generate(30, (i) => i);
      final result = reshuffledFrom(queue, 29, math.Random(7));
      expect(result.sublist(1), isNot(queue.sublist(0, 29)));
    });

    test('con un índice fuera de rango mezcla todo', () {
      final queue = List<int>.generate(10, (i) => i);
      final result = reshuffledFrom(queue, 99, math.Random(2));
      expect(result.toSet(), queue.toSet());
    });

    test('no modifica la lista original', () {
      final queue = [1, 2, 3, 4];
      reshuffledFrom(queue, 3, math.Random(3));
      expect(queue, [1, 2, 3, 4]);
    });
  });

  group('shouldReshuffleOnLast', () {
    bool check({
      bool shuffle = true,
      bool loopAll = true,
      int length = 5,
      int index = 4,
    }) => shouldReshuffleOnLast(
      shuffle: shuffle,
      loopAll: loopAll,
      length: length,
      index: index,
    );

    test('sí: aleatorio, repetir cola y arrancó la última', () {
      expect(check(), isTrue);
    });

    test('no si no es la última', () {
      expect(check(index: 3), isFalse);
    });

    test('no sin aleatorio o sin repetir cola', () {
      expect(check(shuffle: false), isFalse);
      expect(check(loopAll: false), isFalse);
    });

    test('no con dos canciones o menos', () {
      expect(check(length: 2, index: 1), isFalse);
      expect(check(length: 1, index: 0), isFalse);
    });
  });

  group('shuffledAfterEnd', () {
    test('no arranca con la que acaba de sonar', () {
      final queue = List<int>.generate(6, (i) => i);
      for (var seed = 0; seed < 50; seed++) {
        final result = shuffledAfterEnd(queue, 5, math.Random(seed));
        expect(result.first, isNot(5));
        expect(result.toSet(), queue.toSet());
      }
    });

    test('con una sola canción la devuelve', () {
      expect(shuffledAfterEnd([1], 1, math.Random(0)), [1]);
    });
  });
}
