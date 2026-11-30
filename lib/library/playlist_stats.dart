import 'dart:io';

import 'package:audio_metadata_reader/audio_metadata_reader.dart';
import 'package:flutter/foundation.dart';

import 'genre_store.dart';
import 'track_index.dart';

/// "1 canción" / "12 canciones".
String countLabel(int count) => '$count ${count == 1 ? 'canción' : 'canciones'}';

/// Duración total para mostrar: "45 min", "1 h", "2 h 5 min".
String formatTotalDuration(Duration total) {
  final minutes = (total.inSeconds / 60).round();
  if (minutes < 1) return 'menos de 1 min';
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  if (hours == 0) return '$rest min';
  if (rest == 0) return '$hours h';
  return '$hours h $rest min';
}

/// Los géneros que más se repiten, del más al menos frecuente (a igual
/// cantidad, el que apareció primero). "Sin género" no cuenta.
List<String> topGenresOf(Iterable<String> genres, {int limit = 3}) {
  final counts = <String, int>{};
  for (final genre in genres) {
    if (genre == unknownGenreLabel || genre.trim().isEmpty) continue;
    counts[genre] = (counts[genre] ?? 0) + 1;
  }
  final firstSeen = {
    for (final (i, genre) in counts.keys.indexed) genre: i,
  };
  final order = counts.keys.toList()
    ..sort((a, b) {
      final byCount = counts[b]!.compareTo(counts[a]!);
      // `sort` de Dart no es estable: el desempate es explícito.
      return byCount != 0 ? byCount : firstSeen[a]!.compareTo(firstSeen[b]!);
    });
  return order.take(limit).toList();
}

/// Las canciones cuya carátula arma la portada de una lista: una sola, o
/// cuatro de **álbumes distintos** para el mosaico. Si hay menos de cuatro
/// álbumes distintos un mosaico repetiría la misma imagen, y se usa una sola.
List<TrackInfo> coverTracksFor(List<TrackInfo> tracks) {
  if (tracks.isEmpty) return const [];
  final seen = <String>{};
  final distinct = <TrackInfo>[];
  for (final track in tracks) {
    final key = track.album ?? track.path;
    if (seen.add(key)) distinct.add(track);
    if (distinct.length == 4) return distinct;
  }
  return [tracks.first];
}

/// Duraciones de las canciones, leídas del archivo en segundo plano y
/// guardadas para no repetir la lectura.
class PlaylistDurations {
  PlaylistDurations._();

  /// Milisegundos por ruta; -1 si el archivo no se pudo leer.
  static final Map<String, int> _cache = <String, int>{};

  @visibleForTesting
  static void seed(Map<String, int> values) => _cache
    ..clear()
    ..addAll(values);

  /// La suma de las duraciones de [paths], o `null` si todavía falta leer
  /// alguna (mejor no mostrar nada que un total a medias). Las que no se
  /// pudieron leer no suman.
  static Duration? totalOf(Iterable<String> paths) {
    var millis = 0;
    for (final path in paths) {
      final value = _cache[path];
      if (value == null) return null;
      if (value > 0) millis += value;
    }
    return Duration(milliseconds: millis);
  }

  /// Lee las duraciones que faltan, de a tandas y fuera del hilo principal.
  static Future<void> load(Iterable<String> paths) async {
    final missing = [
      for (final path in paths)
        if (!_cache.containsKey(path)) path,
    ];
    for (var i = 0; i < missing.length; i += 40) {
      final batch = missing.sublist(i, (i + 40).clamp(0, missing.length));
      try {
        _cache.addAll(await compute(_readDurations, batch));
      } catch (error) {
        debugPrint('No se pudieron leer las duraciones: $error');
        return;
      }
    }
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
