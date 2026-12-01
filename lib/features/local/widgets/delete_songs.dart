import 'package:flutter/material.dart';

import '../../../library/song_deleter.dart';
import '../../../library/track_index.dart';
import '../../../theme/notice.dart';

/// Pregunta y borra canciones del dispositivo. Devuelve `true` si se borró al
/// menos una.
///
/// Es irreversible, así que antes hay una confirmación nuestra; además, en
/// Android 11 o más, el sistema muestra la suya.
///
/// [replacements] (copia → canción que se queda) se usa al quitar repetidas:
/// las listas y favoritas pasan a la que queda.
Future<bool> deleteSongsFromDevice(
  BuildContext context,
  List<TrackInfo> tracks, {
  Map<String, String> replacements = const {},
}) async {
  if (tracks.isEmpty) return false;
  final messenger = ScaffoldMessenger.of(context);
  final one = tracks.length == 1;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(
        one ? 'Eliminar del dispositivo' : 'Eliminar ${tracks.length} canciones',
      ),
      content: Text(
        '${one ? '"${tracks.first.title}"' : 'Estas canciones'} se '
        '${one ? 'borra' : 'borran'} del teléfono, no solo de Resonar. '
        'No se puede deshacer.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog, false),
          child: const Text('Cancelar'),
        ),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
          onPressed: () => Navigator.pop(dialog, true),
          child: const Text('Eliminar'),
        ),
      ],
    ),
  );
  if (confirmed != true) return false;

  List<String> deleted;
  try {
    deleted = await SongDeleter.deleteFromDevice([
      for (final track in tracks) track.path,
    ]);
  } catch (error) {
    showNoticeOn(messenger, 'No se pudo eliminar: $error');
    return false;
  }
  await SongDeleter.forget(deleted, replacements: replacements);
  showNoticeOn(
    messenger,
    SongDeleter.outcomeMessage(
      asked: tracks.length,
      deleted: deleted.length,
      firstTitle: tracks.first.title,
    ),
  );
  return deleted.isNotEmpty;
}
