import 'package:flutter_test/flutter_test.dart';
import 'package:play_music_app/library/duplicates.dart';

DuplicateCandidate song(
  String path,
  String title, {
  String? artist,
  int size = 4000000,
  int? ms = 180000,
  int modified = 0,
}) => DuplicateCandidate(
  path: path,
  title: title,
  artist: artist,
  sizeBytes: size,
  durationMs: ms,
  modified: modified,
);

void main() {
  group('normalizeSongKey', () {
    test('ignora mayúsculas, acentos y signos', () {
      expect(
        normalizeSongKey('Canción: Nueva!', 'Él'),
        normalizeSongKey('cancion nueva', 'el'),
      );
    });

    test('las marcas de copia no cuentan', () {
      final base = normalizeSongKey('Penny For Your Thoughts', 'Faaris');
      expect(normalizeSongKey('Penny For Your Thoughts (1)', 'Faaris'), base);
      expect(normalizeSongKey('Penny For Your Thoughts - copia', 'Faaris'), base);
      expect(normalizeSongKey('Penny For Your Thoughts (copy 2)', 'Faaris'), base);
    });

    test('las versiones distintas no se mezclan', () {
      expect(
        normalizeSongKey('SURGE (Slowed)', null),
        isNot(normalizeSongKey('SURGE', null)),
      );
      expect(
        normalizeSongKey('FUNK ETERNO (Slowed)', null),
        isNot(normalizeSongKey('FUNK ETERNO (Sped Up)', null)),
      );
    });

    test('el artista distingue canciones con el mismo título', () {
      expect(
        normalizeSongKey('Home', 'A'),
        isNot(normalizeSongKey('Home', 'B')),
      );
    });

    test('un título demasiado corto no sirve de clave', () {
      expect(normalizeSongKey('a', null), '');
      expect(normalizeSongKey('  ', null), '');
    });

    test('sirve con otros alfabetos', () {
      expect(
        normalizeSongKey('ロールプレイングゲーム', 'ふまふま'),
        isNot(''),
      );
    });
  });

  group('findDuplicateGroups', () {
    test('mismo archivo con otro nombre (mismo peso)', () {
      final groups = findDuplicateGroups([
        song('/a/uno.mp3', 'Uno', size: 3111222),
        song('/b/otro nombre.mp3', 'Otro nombre', size: 3111222),
        song('/c/tres.mp3', 'Tres', size: 5000000),
      ]);
      expect(groups, hasLength(1));
      expect(groups.single.items, hasLength(2));
    });

    test('mismo nombre y misma duración', () {
      final groups = findDuplicateGroups([
        song('/a/x.mp3', 'Penny', artist: 'Faaris', size: 3000000, ms: 181000),
        song('/b/x (1).mp3', 'Penny (1)', artist: 'Faaris', size: 4200000, ms: 181500),
      ]);
      expect(groups, hasLength(1));
    });

    test('mismo nombre pero duración distinta no es repetida', () {
      final groups = findDuplicateGroups([
        song('/a/x.mp3', 'Penny', artist: 'Faaris', size: 3000000, ms: 181000),
        song('/b/y.mp3', 'Penny', artist: 'Faaris', size: 4200000, ms: 240000),
      ]);
      expect(groups, isEmpty);
    });

    test('mismo nombre sin poder leer la duración no se arriesga', () {
      final groups = findDuplicateGroups([
        song('/a/x.mp3', 'Penny', size: 3000000, ms: null),
        song('/b/y.mp3', 'Penny', size: 4200000, ms: null),
      ]);
      expect(groups, isEmpty);
    });

    test('mismo peso pero duraciones muy distintas no es repetida', () {
      final groups = findDuplicateGroups([
        song('/a/x.mp3', 'Uno', size: 3000000, ms: 100000),
        song('/b/y.mp3', 'Dos', size: 3000000, ms: 250000),
      ]);
      expect(groups, isEmpty);
    });

    test('archivos muy chicos no se comparan por peso', () {
      final groups = findDuplicateGroups([
        song('/a/x.mp3', 'Uno', size: 1000, ms: null),
        song('/b/y.mp3', 'Dos', size: 1000, ms: null),
      ]);
      expect(groups, isEmpty);
    });

    test('la relación es transitiva', () {
      final groups = findDuplicateGroups([
        song('/a.mp3', 'Tema', size: 3000000, ms: 200000),
        song('/b.mp3', 'Tema (1)', size: 3000000, ms: 200000),
        song('/c.mp3', 'Otro nombre', size: 3000000, ms: 200500),
      ]);
      expect(groups, hasLength(1));
      expect(groups.single.items, hasLength(3));
    });

    test('sin canciones o sin repetidas devuelve vacío', () {
      expect(findDuplicateGroups(const []), isEmpty);
      expect(
        findDuplicateGroups([
          song('/a.mp3', 'Uno', size: 3000000),
          song('/b.mp3', 'Dos', size: 3100000),
        ]),
        isEmpty,
      );
    });
  });

  group('quién se queda', () {
    test('primero la más pesada', () {
      final group = findDuplicateGroups([
        song('/a.mp3', 'Tema', artist: 'X', size: 3000000, ms: 200000),
        song('/b.mp3', 'Tema', artist: 'X', size: 9000000, ms: 200000),
      ]).single;
      expect(group.keeper.path, '/b.mp3');
      expect(group.copies.single.path, '/a.mp3');
    });

    test('a igual peso, la que tiene artista', () {
      final group = findDuplicateGroups([
        song('/a.mp3', 'Tema', size: 3000000, ms: 200000),
        song('/b.mp3', 'Tema', artist: 'X', size: 3000000, ms: 200000),
      ]).single;
      expect(group.keeper.path, '/b.mp3');
    });

    test('a igual todo, la más vieja', () {
      final group = findDuplicateGroups([
        song('/nueva.mp3', 'Tema', size: 3000000, ms: 200000, modified: 500),
        song('/vieja.mp3', 'Tema', size: 3000000, ms: 200000, modified: 100),
      ]).single;
      expect(group.keeper.path, '/vieja.mp3');
    });
  });

  group('listas', () {
    test('dedupePaths deja la primera aparición y el orden', () {
      expect(dedupePaths(['a', 'b', 'a', 'c', 'b']), ['a', 'b', 'c']);
      expect(dedupePaths(const <String>[]), isEmpty);
    });

    test('replaceAndDedupe pasa la copia a la que queda sin repetir', () {
      expect(
        replaceAndDedupe(['x', 'copia', 'y', 'x'], {'copia': 'x'}),
        ['x', 'y'],
      );
      expect(
        replaceAndDedupe(['a', 'copia', 'b'], {'copia': 'orig'}),
        ['a', 'orig', 'b'],
      );
      expect(replaceAndDedupe(['a', 'b'], const {}), ['a', 'b']);
    });
  });

  group('formato', () {
    test('tamaño y duración', () {
      expect(formatFileSize(4404019), '4,2 MB');
      expect(formatFileSize(850 * 1024), '850 KB');
      expect(formatDurationMs(187000), '3:07');
      expect(formatDurationMs(null), '');
      expect(formatDurationMs(0), '');
    });
  });
}
