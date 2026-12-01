import 'package:flutter_test/flutter_test.dart';
import 'package:play_music_app/library/song_deleter.dart';

void main() {
  group('SongDeleter.outcomeMessage', () {
    test('una canción borrada dice cuál', () {
      expect(
        SongDeleter.outcomeMessage(asked: 1, deleted: 1, firstTitle: 'Tema'),
        'Se eliminó "Tema" del dispositivo.',
      );
    });

    test('varias borradas dicen cuántas', () {
      expect(
        SongDeleter.outcomeMessage(asked: 5, deleted: 5),
        'Se eliminaron 5 canciones del dispositivo.',
      );
    });

    test('si Android dejó borrar solo algunas, lo dice', () {
      expect(
        SongDeleter.outcomeMessage(asked: 5, deleted: 3),
        'Se eliminaron 3 de 5. Android no dejó borrar el resto.',
      );
    });

    test('si no se borró nada, no afirma que se borró', () {
      final message = SongDeleter.outcomeMessage(asked: 2, deleted: 0);
      expect(message, contains('No se eliminó nada'));
    });
  });
}
