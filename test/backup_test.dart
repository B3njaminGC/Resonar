import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:play_music_app/core/backup.dart';

void main() {
  const sample = BackupData(
    playlists: {
      'Gym': ['/m/a.mp3', '/m/b.mp3'],
      'Auto': [],
    },
    favorites: {'/m/a.mp3': 1700000000000},
    genreDefs: ['CB\tCumbia'],
    genreAssigned: {'/m/b.mp3': 'Cumbia'},
    settings: {
      'accent_index': 3,
      'dark_mode': true,
      'swap_button_devices': ['Auriculares X'],
      'equalizer_gains': [0.0, 1.5, -2.0],
    },
    createdMs: 1700000001000,
  );

  group('BackupData', () {
    test('lo que se guarda se lee igual', () {
      final back = BackupData.parse(sample.toJson())!;
      expect(back.playlists, sample.playlists);
      expect(back.favorites, sample.favorites);
      expect(back.genreDefs, sample.genreDefs);
      expect(back.genreAssigned, sample.genreAssigned);
      expect(back.settings['accent_index'], 3);
      expect(back.settings['dark_mode'], true);
      expect(back.settings['swap_button_devices'], ['Auriculares X']);
      expect(back.settings['equalizer_gains'], [0.0, 1.5, -2.0]);
      expect(back.createdMs, sample.createdMs);
    });

    test('un archivo que no es JSON no es una copia', () {
      expect(BackupData.parse('hola'), isNull);
      expect(BackupData.parse(''), isNull);
    });

    test('un JSON de otra cosa no es una copia', () {
      expect(BackupData.parse('{"playlists": {}}'), isNull);
      expect(BackupData.parse('[1, 2, 3]'), isNull);
      expect(BackupData.parse('{"app": "Otra", "version": 1}'), isNull);
    });

    test('una copia de una versión más nueva se rechaza, no se adivina', () {
      expect(
        BackupData.parse('{"app": "Resonar", "version": 99}'),
        isNull,
      );
    });

    test('lo mal armado adentro se descarta sin romper lo demás', () {
      final text = jsonEncode({
        'app': 'Resonar',
        'version': 1,
        'playlists': {
          'Buena': ['/m/a.mp3', 5, null],
          'Mala': 'no es una lista',
          '': ['/m/x.mp3'],
        },
        'favorites': {'/m/a.mp3': 'ayer', '/m/b.mp3': 10},
        'settings': {
          'accent_index': 2,
          'cola_secreta': ['/m/a.mp3'], // no está permitida
          'dark_mode': {'raro': 1},
        },
      });
      final back = BackupData.parse(text)!;
      expect(back.playlists.keys, ['Buena']);
      expect(back.playlists['Buena'], ['/m/a.mp3']);
      expect(back.favorites, {'/m/b.mp3': 10});
      expect(back.settings.keys, ['accent_index']);
    });

    test('los ajustes de sesión y de colas nunca entran', () {
      for (final key in [
        'saved_queues',
        'active_queue_id',
        'last_index',
        'last_position_ms',
        'queue_before_shuffle',
        'skipped_build',
      ]) {
        expect(backupSettingKeys, isNot(contains(key)), reason: key);
      }
    });

    test('describe cuenta cada cosa con su plural', () {
      expect(
        sample.describe(),
        '2 listas, 1 favorita, 1 género y 4 ajustes',
      );
      expect(
        const BackupData().describe(),
        '0 listas, 0 favoritas, 0 géneros y 0 ajustes',
      );
    });
  });

  group('normalizeSettingValue', () {
    test('acepta lo simple y las listas de textos o de números', () {
      expect(normalizeSettingValue(true), true);
      expect(normalizeSettingValue(3), 3);
      expect(normalizeSettingValue('x'), 'x');
      expect(normalizeSettingValue(<dynamic>['a', 'b']), ['a', 'b']);
      expect(normalizeSettingValue(<dynamic>[1, 2.5]), [1.0, 2.5]);
    });

    test('rechaza mezclas y objetos raros', () {
      expect(normalizeSettingValue(<dynamic>['a', 1]), isNull);
      expect(normalizeSettingValue({'a': 1}), isNull);
      expect(normalizeSettingValue(null), isNull);
    });
  });
}
