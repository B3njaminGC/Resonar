/// Detectar canciones repetidas. Todo lo de este archivo es lógica pura (sin
/// leer archivos), para poder probarla.
library;

import 'package:flutter/foundation.dart';

/// Dos duraciones se consideran "la misma canción" si difieren menos que esto.
const int durationToleranceMs = 2000;

/// Los archivos más chicos que esto (bytes) no se comparan por tamaño: un
/// archivo casi vacío coincide con cualquier otro casi vacío.
const int minComparableSize = 64 * 1024;

String _stripAccents(String text) {
  const from = 'áàäâéèëêíìïîóòöôúùüû';
  const to = 'aaaaeeeeiiiioooouuuu';
  final out = StringBuffer();
  for (final rune in text.runes) {
    final char = String.fromCharCode(rune);
    final at = from.indexOf(char);
    out.write(at < 0 ? char : to[at]);
  }
  return out.toString();
}

String _normalize(String text) {
  var t = _stripAccents(text.toLowerCase().trim());
  // "Canción (1)", "Canción - copia", "Canción (copy 2)": copias de descarga.
  t = t.replaceAll(
    RegExp(
      r'(?:\s+|\s*[-–_]\s*)[\(\[]?\s*(?:copia|copy)(?:\s*\d+)?\s*[\)\]]?\s*$',
    ),
    '',
  );
  t = t.replaceAll(RegExp(r'\s*[\(\[]\s*\d{1,2}\s*[\)\]]\s*$'), '');
  t = t.replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ').trim();
  return t;
}

/// Clave para decidir si dos canciones tienen el mismo nombre: título y
/// artista sin mayúsculas, acentos, signos ni marcas de copia. Devuelve `''`
/// si el título es demasiado corto para fiarse.
///
/// "(Slowed)", "(Sped Up)" y similares **no** se quitan: son versiones
/// distintas y no tienen que contarse como repetidas.
String normalizeSongKey(String title, String? artist) {
  final titleKey = _normalize(title);
  if (titleKey.length < 2) return '';
  return '$titleKey|${_normalize(artist ?? '')}';
}

/// Saca las rutas repetidas de una lista, dejando la primera aparición.
List<String> dedupePaths(Iterable<String> paths) {
  final seen = <String>{};
  return [
    for (final path in paths)
      if (seen.add(path)) path,
  ];
}

/// Cambia rutas según [swaps] (copia → la que se queda) y saca las repetidas
/// que resulten, respetando el orden.
List<String> replaceAndDedupe(Iterable<String> paths, Map<String, String> swaps) =>
    dedupePaths([for (final path in paths) swaps[path] ?? path]);

/// Una canción tal como la ve el detector.
@immutable
class DuplicateCandidate {
  const DuplicateCandidate({
    required this.path,
    required this.title,
    this.artist,
    this.sizeBytes = 0,
    this.durationMs,
    this.modified = 0,
  });

  final String path;
  final String title;

  /// Artista de las etiquetas, `null` si no tiene.
  final String? artist;
  final int sizeBytes;

  /// Duración en ms, `null` si no se pudo leer.
  final int? durationMs;
  final int modified;

  String get key => normalizeSongKey(title, artist);
}

/// Canciones que son la misma, con la que conviene quedarse primero.
@immutable
class DuplicateGroup {
  const DuplicateGroup(this.items);

  /// Ordenadas: la primera es la recomendada para quedarse.
  final List<DuplicateCandidate> items;

  DuplicateCandidate get keeper => items.first;
  List<DuplicateCandidate> get copies => items.sublist(1);
}

bool _closeDurations(int? a, int? b, {required bool unknownMatches}) {
  if (a == null || b == null) return unknownMatches;
  return (a - b).abs() <= durationToleranceMs;
}

/// De dos copias, cuál conviene conservar: la de más peso (suele ser mejor
/// calidad), después la que tiene artista, después la más vieja (la original).
int compareKeeper(DuplicateCandidate a, DuplicateCandidate b) {
  final bySize = b.sizeBytes.compareTo(a.sizeBytes);
  if (bySize != 0) return bySize;
  final aArtist = (a.artist ?? '').trim().isNotEmpty;
  final bArtist = (b.artist ?? '').trim().isNotEmpty;
  if (aArtist != bArtist) return aArtist ? -1 : 1;
  final byDate = a.modified.compareTo(b.modified);
  if (byDate != 0) return byDate;
  final byLength = a.path.length.compareTo(b.path.length);
  return byLength != 0 ? byLength : a.path.compareTo(b.path);
}

/// Agrupa las canciones repetidas. Dos canciones se consideran la misma si:
///  * pesan exactamente lo mismo (y sus duraciones, si se conocen, coinciden):
///    es el mismo archivo con otro nombre; o
///  * tienen el mismo título y artista **y** la misma duración (se exige
///    conocerla: sin ella, dos canciones con el mismo nombre podrían ser
///    versiones distintas).
/// La relación es transitiva (A=B y B=C junta a las tres).
List<DuplicateGroup> findDuplicateGroups(List<DuplicateCandidate> candidates) {
  final count = candidates.length;
  final parent = List<int>.generate(count, (i) => i);
  int find(int i) {
    while (parent[i] != i) {
      parent[i] = parent[parent[i]];
      i = parent[i];
    }
    return i;
  }

  void union(int a, int b) {
    final rootA = find(a);
    final rootB = find(b);
    if (rootA != rootB) parent[rootB] = rootA;
  }

  final bySize = <int, List<int>>{};
  final byKey = <String, List<int>>{};
  for (var i = 0; i < count; i++) {
    final item = candidates[i];
    if (item.sizeBytes >= minComparableSize) {
      bySize.putIfAbsent(item.sizeBytes, () => []).add(i);
    }
    final key = item.key;
    if (key.isNotEmpty) byKey.putIfAbsent(key, () => []).add(i);
  }

  void linkBuckets(Iterable<List<int>> buckets, {required bool unknownMatches}) {
    for (final bucket in buckets) {
      for (var a = 0; a < bucket.length; a++) {
        for (var b = a + 1; b < bucket.length; b++) {
          if (_closeDurations(
            candidates[bucket[a]].durationMs,
            candidates[bucket[b]].durationMs,
            unknownMatches: unknownMatches,
          )) {
            union(bucket[a], bucket[b]);
          }
        }
      }
    }
  }

  linkBuckets(bySize.values, unknownMatches: true);
  linkBuckets(byKey.values, unknownMatches: false);

  final groups = <int, List<DuplicateCandidate>>{};
  for (var i = 0; i < count; i++) {
    groups.putIfAbsent(find(i), () => []).add(candidates[i]);
  }
  final result = [
    for (final items in groups.values)
      if (items.length > 1) DuplicateGroup(items..sort(compareKeeper)),
  ];
  result.sort(
    (a, b) => a.keeper.title.toLowerCase().compareTo(b.keeper.title.toLowerCase()),
  );
  return result;
}

/// "4,2 MB" / "850 KB".
String formatFileSize(int bytes) {
  if (bytes >= 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1).replaceAll('.', ',')} MB';
  }
  return '${(bytes / 1024).round()} KB';
}

/// "3:07"; vacío si no se conoce.
String formatDurationMs(int? ms) {
  if (ms == null || ms <= 0) return '';
  final total = (ms / 1000).round();
  final seconds = (total % 60).toString().padLeft(2, '0');
  return '${total ~/ 60}:$seconds';
}
