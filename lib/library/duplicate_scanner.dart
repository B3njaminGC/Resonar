import 'dart:io';
import 'dart:math' as math;

import 'package:audio_metadata_reader/audio_metadata_reader.dart';
import 'package:flutter/foundation.dart';

import 'duplicates.dart';
import 'track_index.dart';

/// Busca canciones repetidas en la biblioteca.
///
/// Mira el peso de todos los archivos (barato) y las duraciones solo de los
/// que podrían ser repetidos (más lento, por eso en otro hilo).
class DuplicateScanner {
  DuplicateScanner._();

  static const int _statBatch = 64;

  static Future<List<DuplicateGroup>> scan(List<TrackInfo> tracks) async {
    final sizes = <String, int>{};
    for (var start = 0; start < tracks.length; start += _statBatch) {
      final chunk = tracks.sublist(
        start,
        math.min(start + _statBatch, tracks.length),
      );
      final lengths = await Future.wait([
        for (final track in chunk)
          track.file.length().then<int>((value) => value, onError: (_) => 0),
      ]);
      for (var i = 0; i < chunk.length; i++) {
        sizes[chunk[i].path] = lengths[i];
      }
    }

    // Candidatos: mismo peso o mismo nombre que otra canción.
    final bySize = <int, List<TrackInfo>>{};
    final byKey = <String, List<TrackInfo>>{};
    for (final track in tracks) {
      final size = sizes[track.path] ?? 0;
      if (size >= minComparableSize) {
        bySize.putIfAbsent(size, () => []).add(track);
      }
      final key = normalizeSongKey(track.title, track.artist);
      if (key.isNotEmpty) byKey.putIfAbsent(key, () => []).add(track);
    }
    final suspects = <String, TrackInfo>{
      for (final bucket in [...bySize.values, ...byKey.values])
        if (bucket.length > 1)
          for (final track in bucket) track.path: track,
    };
    if (suspects.isEmpty) return const [];

    Map<String, int> durations;
    try {
      durations = await compute(_readDurations, suspects.keys.toList());
    } catch (error) {
      debugPrint('No se pudieron leer las duraciones: $error');
      durations = const {};
    }

    return findDuplicateGroups([
      for (final track in suspects.values)
        DuplicateCandidate(
          path: track.path,
          title: track.title,
          artist: track.artist,
          sizeBytes: sizes[track.path] ?? 0,
          durationMs: (durations[track.path] ?? -1) > 0
              ? durations[track.path]
              : null,
          modified: track.modified,
        ),
    ]);
  }
}

Map<String, int> _readDurations(List<String> paths) {
  final result = <String, int>{};
  for (final path in paths) {
    try {
      final duration = readMetadata(File(path), getImage: false).duration;
      result[path] = duration?.inMilliseconds ?? -1;
    } catch (_) {
      result[path] = -1;
    }
  }
  return result;
}
