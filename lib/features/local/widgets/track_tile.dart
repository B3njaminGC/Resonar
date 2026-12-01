import 'package:flutter/material.dart';

import '../../../core/audio_service.dart';
import '../../../core/widgets/track_artwork.dart';
import '../../../library/favorites_repository.dart';
import '../../../library/track_index.dart';
import 'delete_songs.dart';
import '../../../library/track_source.dart';
import '../genre_dialogs.dart';
import '../playlist_dialogs.dart';
import '../../../theme/accent.dart';
import '../../../theme/notice.dart';

/// Fila de canción: carátula, título y artista. Mantener apretado abre su menú.
class TrackTile extends StatelessWidget {
  const TrackTile({
    super.key,
    required this.track,
    required this.onTap,
    this.onSelect,
    this.extraActions = const [],
    this.selecting = false,
    this.selected = false,
  });

  final TrackInfo track;
  final VoidCallback onTap;

  /// Marca esta canción y empieza la selección múltiple. Aparece como
  /// "Seleccionar" en el menú que se abre al mantener apretado.
  final VoidCallback? onSelect;

  /// Opciones propias de la pantalla, al final del menú.
  final List<TrackSheetAction> extraActions;

  /// Hay una selección en curso: el toque marca/desmarca.
  final bool selecting;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      selected: selected,
      selectedTileColor: context.accent.withValues(alpha: 0.14),
      // La carátula queda siempre a la vista: al seleccionar, la tilde va
      // a la derecha en vez de tapar la portada.
      leading: LocalTrackArtwork(file: track.file, size: 45, borderRadius: 8),
      title: Text(
        track.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        TrackSource.isKnownApp(track.source)
            ? '${track.artistLabel} · ${track.source}'
            : track.artistLabel,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 12, color: Colors.grey),
      ),
      trailing: selecting
          ? Icon(
              selected ? Icons.check_circle : Icons.radio_button_unchecked,
              color: selected ? context.accent : Colors.grey,
              size: 30,
            )
          : null,
      onTap: onTap,
      // Mantener apretado abre el menú de la canción (no hay botón ⋮).
      onLongPress: selecting
          ? null
          : () => showTrackSheet(
              context,
              track: track,
              onPlay: onTap,
              onSelect: onSelect,
              extraActions: extraActions,
            ),
    );
  }
}

/// Una opción más en el menú de una canción.
class TrackSheetAction {
  const TrackSheetAction({
    required this.icon,
    required this.label,
    required this.onSelected,
  });

  final IconData icon;
  final String label;
  final Future<void> Function() onSelected;
}

/// El menú de una canción, que se abre al mantenerla apretada: reproducir, a
/// continuación, cola, lista, favorita, género, y "Seleccionar" para empezar
/// la selección múltiple.
Future<void> showTrackSheet(
  BuildContext context, {
  required TrackInfo track,
  VoidCallback? onPlay,
  VoidCallback? onSelect,
  List<TrackSheetAction> extraActions = const [],
}) async {
  final messenger = ScaffoldMessenger.of(context);
  void say(String text) => showNoticeOn(messenger, text);
  final audio = AudioService();
  final favorites = FavoritesRepository.instance;
  final file = track.file;

  // Se cierra la hoja y recién después se actúa: algunas acciones abren sus
  // propios diálogos, que no pueden quedar debajo de ella.
  Future<void> run(BuildContext sheet, Future<void> Function() action) async {
    Navigator.pop(sheet);
    await action();
  }

  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheet) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: LocalTrackArtwork(file: file, size: 45, borderRadius: 8),
              title: Text(
                track.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                track.artistLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Divider(height: 1),
            if (onSelect != null)
              ListTile(
                leading: const Icon(Icons.check_circle_outline),
                title: const Text('Seleccionar'),
                onTap: () => run(sheet, () async => onSelect()),
              ),
            if (onPlay != null)
              ListTile(
                leading: const Icon(Icons.play_arrow),
                title: const Text('Reproducir'),
                onTap: () => run(sheet, () async => onPlay()),
              ),
            ListTile(
              leading: const Icon(Icons.playlist_play),
              title: const Text('Reproducir a continuación'),
              onTap: () => run(sheet, () async {
                await audio.playNextInQueue(file);
                say('Sonará a continuación.');
              }),
            ),
            ListTile(
              leading: const Icon(Icons.queue_music),
              title: const Text('Añadir a la cola'),
              onTap: () => run(sheet, () async {
                await audio.addToQueue(file);
                say('Añadida a la cola.');
              }),
            ),
            ListTile(
              leading: const Icon(Icons.playlist_add),
              title: const Text('Añadir a lista'),
              onTap: () => run(
                sheet,
                () => showAddToPlaylistDialog(context, file),
              ),
            ),
            ListTile(
              leading: Icon(
                favorites.isFavorite(file.path)
                    ? Icons.favorite
                    : Icons.favorite_border,
              ),
              title: Text(
                favorites.isFavorite(file.path)
                    ? 'Quitar de favoritas'
                    : 'Añadir a favoritas',
              ),
              onTap: () => run(sheet, () async {
                final was = favorites.isFavorite(file.path);
                await favorites.toggle(file.path);
                say(was ? 'Quitada de favoritas.' : 'Añadida a favoritas.');
              }),
            ),
            ListTile(
              leading: const Icon(Icons.category_outlined),
              title: const Text('Cambiar género'),
              onTap: () => run(sheet, () => showSongGenreDialog(context, file)),
            ),
            for (final extra in extraActions)
              ListTile(
                leading: Icon(extra.icon),
                title: Text(extra.label),
                onTap: () => run(sheet, extra.onSelected),
              ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.delete_forever, color: Colors.redAccent),
              title: const Text(
                'Eliminar del dispositivo',
                style: TextStyle(color: Colors.redAccent),
              ),
              onTap: () => run(sheet, () async {
                await deleteSongsFromDevice(context, [track]);
              }),
            ),
          ],
        ),
      ),
    ),
  );
}
