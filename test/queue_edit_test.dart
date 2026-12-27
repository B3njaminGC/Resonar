import 'package:flutter_test/flutter_test.dart';
import 'package:play_music_app/core/queue_edit.dart';

void main() {
  test('coincide con lo que pasa al mover de verdad en una lista', () {
    const length = 5;
    for (var current = 0; current < length; current++) {
      for (var from = 0; from < length; from++) {
        for (var to = 0; to < length; to++) {
          final list = List<int>.generate(length, (i) => i);
          list.insert(to, list.removeAt(from));
          expect(
            indexAfterMove(current, from, to),
            list.indexOf(current),
            reason: 'suena $current, mueve $from a $to',
          );
        }
      }
    }
  });
}
