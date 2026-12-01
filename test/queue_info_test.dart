import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:play_music_app/core/queue_info.dart';

void main() {
  group('playlistMatching', () {
    final lists = {
      'Gym': ['/a.mp3', '/b.mp3', '/c.mp3'],
      'Auto': ['/x.mp3', '/y.mp3'],
      'Vacía': <String>[],
    };

    test('la cola con las mismas canciones es esa lista', () {
      expect(playlistMatching(['/x.mp3', '/y.mp3'], lists), 'Auto');
    });

    test('el orden no importa (mezclar no la hace otra lista)', () {
      expect(playlistMatching(['/c.mp3', '/a.mp3', '/b.mp3'], lists), 'Gym');
    });

    test('una canción repetida en la cola no cambia cuál es la lista', () {
      expect(
        playlistMatching(['/x.mp3', '/y.mp3', '/x.mp3'], lists),
        'Auto',
      );
    });

    test('si falta o sobra una canción, ya no es esa lista', () {
      expect(playlistMatching(['/a.mp3', '/b.mp3'], lists), isNull);
      expect(
        playlistMatching(['/a.mp3', '/b.mp3', '/c.mp3', '/d.mp3'], lists),
        isNull,
      );
      expect(playlistMatching(['/a.mp3', '/b.mp3', '/z.mp3'], lists), isNull);
    });

    test('una cola vacía no coincide ni con una lista vacía', () {
      expect(playlistMatching(const [], lists), isNull);
    });

    test('sin listas no hay coincidencia', () {
      expect(playlistMatching(['/a.mp3'], const {}), isNull);
    });

    test('si dos listas tienen lo mismo, gana la primera por nombre', () {
      expect(
        playlistMatching(['/a.mp3'], {'B': ['/a.mp3'], 'A': ['/a.mp3']}),
        'A',
      );
    });
  });

  group('queueTimeLeft', () {
    test('suma lo que resta de la actual y lo que sigue', () {
      expect(
        queueTimeLeft(
          currentRemaining: const Duration(minutes: 1),
          followingTotal: const Duration(minutes: 30),
        ),
        const Duration(minutes: 31),
      );
    });

    test('si falta un dato no inventa un total', () {
      expect(
        queueTimeLeft(
          currentRemaining: null,
          followingTotal: const Duration(minutes: 3),
        ),
        isNull,
      );
      expect(
        queueTimeLeft(
          currentRemaining: const Duration(minutes: 3),
          followingTotal: null,
        ),
        isNull,
      );
    });
  });

  group('queueProgressText', () {
    test('sin bucle: cuántas faltan y cuándo termina', () {
      expect(
        queueProgressText(
          length: 10,
          index: 1,
          loop: LoopMode.off,
          timeLeft: const Duration(minutes: 31),
        ),
        'Faltan 8 canciones · termina en 31 min',
      );
    });

    test('con repetir cola: faltan para dar la vuelta y cuándo vuelve', () {
      expect(
        queueProgressText(
          length: 10,
          index: 1,
          loop: LoopMode.all,
          timeLeft: const Duration(hours: 1, minutes: 5),
        ),
        'Faltan 8 canciones para dar la vuelta · vuelve a empezar en 1 h 5 min',
      );
    });

    test('con repetir una canción no cuenta nada de la cola', () {
      expect(
        queueProgressText(length: 10, index: 1, loop: LoopMode.one),
        'Repitiendo esta canción',
      );
    });

    test('singular y última canción', () {
      expect(
        queueProgressText(length: 3, index: 1, loop: LoopMode.off),
        'Falta 1 canción',
      );
      expect(
        queueProgressText(length: 3, index: 2, loop: LoopMode.off),
        'Última canción',
      );
      expect(
        queueProgressText(
          length: 3,
          index: 2,
          loop: LoopMode.all,
          timeLeft: const Duration(minutes: 2),
        ),
        'Última canción · vuelve a empezar en 2 min',
      );
    });

    test('sin duraciones todavía muestra solo la cuenta', () {
      expect(
        queueProgressText(length: 5, index: 0, loop: LoopMode.all),
        'Faltan 4 canciones para dar la vuelta',
      );
    });

    test('una cola vacía o una posición inválida no muestran nada', () {
      expect(queueProgressText(length: 0, index: 0, loop: LoopMode.off), isNull);
      expect(queueProgressText(length: 3, index: 3, loop: LoopMode.off), isNull);
      expect(queueProgressText(length: 3, index: -1, loop: LoopMode.off), isNull);
    });
  });
}
