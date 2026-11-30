import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:play_music_app/library/playlist_stats.dart';
import 'package:play_music_app/library/track_index.dart';

TrackInfo _track(String path, {String? album, String? genre}) => TrackInfo(
  file: File(path),
  title: path,
  album: album,
  tagGenre: genre,
);

void main() {
  group('countLabel y formatTotalDuration', () {
    test('singular y plural', () {
      expect(countLabel(1), '1 canción');
      expect(countLabel(12), '12 canciones');
      expect(countLabel(0), '0 canciones');
    });

    test('minutos, horas y mezcla', () {
      expect(formatTotalDuration(const Duration(minutes: 45)), '45 min');
      expect(formatTotalDuration(const Duration(minutes: 60)), '1 h');
      expect(formatTotalDuration(const Duration(minutes: 125)), '2 h 5 min');
      expect(formatTotalDuration(const Duration(seconds: 20)), 'menos de 1 min');
    });

    test('redondea los segundos al minuto más cercano', () {
      expect(formatTotalDuration(const Duration(minutes: 3, seconds: 40)), '4 min');
    });
  });

  group('topGenresOf', () {
    test('ordena por cantidad y corta en el límite', () {
      expect(
        topGenresOf(['Rock', 'Pop', 'Rock', 'Cumbia', 'Pop', 'Rock', 'Jazz']),
        ['Rock', 'Pop', 'Cumbia'],
      );
    });

    test('a igual cantidad, queda primero el que apareció antes', () {
      expect(topGenresOf(['Pop', 'Rock', 'Rock', 'Pop']), ['Pop', 'Rock']);
    });

    test('Sin género no cuenta', () {
      expect(topGenresOf(['Sin género', 'Sin género']), isEmpty);
    });
  });

  group('coverTracksFor', () {
    test('vacía: nada', () {
      expect(coverTracksFor(const []), isEmpty);
    });

    test('cuatro álbumes distintos: mosaico de cuatro', () {
      final tracks = [
        for (final a in ['A', 'B', 'C', 'D', 'E']) _track('/m/$a.mp3', album: a),
      ];
      expect(coverTracksFor(tracks).length, 4);
    });

    test('pocos álbumes distintos: una sola, para no repetir la imagen', () {
      final tracks = [
        _track('/m/1.mp3', album: 'A'),
        _track('/m/2.mp3', album: 'A'),
        _track('/m/3.mp3', album: 'B'),
      ];
      final cover = coverTracksFor(tracks);
      expect(cover.length, 1);
      expect(cover.first.path, '/m/1.mp3');
    });
  });

  group('PlaylistDurations.totalOf', () {
    test('suma lo leído y las ilegibles no suman', () {
      PlaylistDurations.seed({'/a': 180000, '/b': 60000, '/c': -1});
      expect(
        PlaylistDurations.totalOf(['/a', '/b', '/c']),
        const Duration(minutes: 4),
      );
    });

    test('si falta leer alguna, no hay total (mejor nada que uno a medias)', () {
      PlaylistDurations.seed({'/a': 180000});
      expect(PlaylistDurations.totalOf(['/a', '/b']), isNull);
    });
  });
}
