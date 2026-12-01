import 'package:just_audio/just_audio.dart';

import '../library/playlist_stats.dart';

/// Nombre de la lista guardada que tiene **exactamente** las canciones de la
/// cola, sin importar el orden (mezclar no cambia qué canciones son). `null` si
/// ninguna lista coincide: ahí tiene sentido ofrecer "Guardar como lista".
String? playlistMatching(
  Iterable<String> queuePaths,
  Map<String, List<String>> playlists,
) {
  final wanted = queuePaths.toSet();
  if (wanted.isEmpty) return null;
  final names = playlists.keys.toList()..sort();
  for (final name in names) {
    final songs = playlists[name]!.toSet();
    if (songs.length == wanted.length && songs.containsAll(wanted)) return name;
  }
  return null;
}

/// Cuánto falta para terminar la cola (o para dar la vuelta): lo que queda de
/// la canción actual más las que siguen. `null` si falta conocer alguna
/// duración: mejor no mostrar nada que un total a medias.
Duration? queueTimeLeft({
  required Duration? currentRemaining,
  required Duration? followingTotal,
}) {
  if (currentRemaining == null || followingTotal == null) return null;
  return currentRemaining + followingTotal;
}

/// La línea de la cola que cuenta cuánto falta, o `null` si no hay nada que
/// contar.
///
///  * Con el bucle apagado: "Faltan 8 canciones · termina en 31 min".
///  * Con "repetir cola": "Faltan 8 canciones para dar la vuelta · vuelve a
///    empezar en 31 min".
///  * Con "repetir una": "Repitiendo esta canción".
///
/// [index] es la canción que suena; las que "faltan" son las que vienen
/// después. [timeLeft] incluye lo que resta de la actual (ver [queueTimeLeft]).
String? queueProgressText({
  required int length,
  required int index,
  required LoopMode loop,
  Duration? timeLeft,
}) {
  if (length <= 0 || index < 0 || index >= length) return null;
  if (loop == LoopMode.one) return 'Repitiendo esta canción';
  final wraps = loop == LoopMode.all;
  final after = length - 1 - index;
  final String head;
  if (after == 0) {
    head = 'Última canción';
  } else {
    final count = after == 1 ? 'Falta 1 canción' : 'Faltan $after canciones';
    head = wraps ? '$count para dar la vuelta' : count;
  }
  if (timeLeft == null) return head;
  final time = formatTotalDuration(timeLeft);
  return wraps
      ? '$head · vuelve a empezar en $time'
      : '$head · termina en $time';
}
