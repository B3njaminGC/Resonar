import 'dart:io';

import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../core/audio_service.dart';
import '../../core/queue_store.dart';
import '../../core/widgets/mini_player.dart';
import '../../core/widgets/track_artwork.dart';
import '../../library/playlist_stats.dart';
import '../../library/track_index.dart';
import '../../theme/accent.dart';
import 'playlist_service.dart';
import 'playlist_transfer.dart';
import 'smart_lists.dart';
import 'widgets/playlist_header.dart';
import 'widgets/track_selection.dart';
import 'widgets/track_tile.dart';
import '../../theme/notice.dart';

class PlaylistLibraryScreen extends StatelessWidget {
  const PlaylistLibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Box<List>>(
      valueListenable: Hive.box<List>(PlaylistService.boxName).listenable(),
      builder: (context, box, _) {
        final names = box.keys.whereType<String>().toList()..sort();
        return ListView.builder(
          padding: const EdgeInsets.only(bottom: 96),
          itemCount: names.length + 1,
          itemBuilder: (context, position) {
            if (position == 0) {
              return Column(
                children: [
                  const SmartListsSection(),
                  if (names.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Creá una lista para organizar tu música.',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                ],
              );
            }
            final index = position - 1;
            final name = names[index];
            final storedPaths = box.get(name);
            final paths = storedPaths?.cast<String>().toList() ?? <String>[];
            final firstTrack = paths
                .map(File.new)
                .where((file) => file.existsSync())
                .firstOrNull;
            return ListTile(
              leading: firstTrack == null
                  ? CircleAvatar(
                      backgroundColor: Color(0x22FF5722),
                      child: Icon(Icons.queue_music, color: context.accent),
                    )
                  : LocalTrackArtwork(
                      file: firstTrack,
                      size: 48,
                      borderRadius: 8,
                    ),
              title: Text(name),
              subtitle: Text('${paths.length} canciones'),
              trailing: PopupMenuButton<String>(
                tooltip: 'Opciones de la lista',
                onSelected: (value) {
                  if (value == 'rename') {
                    showRenamePlaylistDialog(context, name);
                  } else {
                    confirmDeletePlaylist(context, name);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'rename', child: Text('Cambiar nombre')),
                  PopupMenuItem(value: 'delete', child: Text('Eliminar')),
                ],
              ),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => PlaylistDetailScreen(name: name),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class PlaylistDetailScreen extends StatefulWidget {
  const PlaylistDetailScreen({super.key, required this.name});

  final String name;

  @override
  State<PlaylistDetailScreen> createState() => _PlaylistDetailScreenState();
}

class _PlaylistDetailScreenState extends State<PlaylistDetailScreen> {
  final PlaylistService _playlistService = PlaylistService();
  final AudioService _audioService = AudioService();
  late String _name = widget.name;
  List<String> _paths = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadTracks();
  }

  Future<void> _loadTracks() async {
    final storedPaths = await _playlistService.getTrackPaths(_name);
    final paths = storedPaths.where((path) => File(path).existsSync()).toList();
    if (paths.length != storedPaths.length) {
      await _playlistService.saveTrackOrder(_name, paths);
    }
    if (!mounted) return;
    setState(() {
      _paths = paths;
      _loading = false;
    });
    // La duración total se lee del archivo, así que llega después.
    await PlaylistDurations.load(paths);
    if (mounted) setState(() {});
  }

  Future<void> _reorderTracks(int oldIndex, int newIndex) async {
    final paths = List<String>.of(_paths);
    final path = paths.removeAt(oldIndex);
    paths.insert(newIndex, path);
    setState(() => _paths = paths);
    await _playlistService.saveTrackOrder(_name, paths);
  }

  Future<void> _removeTrack(String path) async {
    setState(() => _paths = _paths.where((p) => p != path).toList());
    await _playlistService.removeTrack(_name, path);
  }

  Future<void> _removeTracks(Iterable<String> paths) async {
    final removed = paths.toSet();
    if (removed.isEmpty) return;
    setState(() => _paths = [
      for (final path in _paths)
        if (!removed.contains(path)) path,
    ]);
    for (final path in removed) {
      await _playlistService.removeTrack(_name, path);
    }
    if (!mounted) return;
    showNotice(
      context,
      removed.length == 1
          ? 'Se quitó de la lista'
          : 'Se quitaron ${removed.length}',
    );
  }

  /// Mueve una canción al principio o al final de la lista.
  Future<void> _moveTrack(int index, {required bool toTop}) async {
    final paths = List<String>.of(_paths);
    final path = paths.removeAt(index);
    if (toTop) {
      paths.insert(0, path);
    } else {
      paths.add(path);
    }
    setState(() => _paths = paths);
    await _playlistService.saveTrackOrder(_name, paths);
  }

  Future<void> _confirmDelete() async {
    final deleted = await confirmDeletePlaylist(context, _name);
    if (!deleted || !mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _rename() async {
    final newName = await showRenamePlaylistDialog(context, _name);
    if (newName == null || !mounted) return;
    setState(() => _name = newName);
  }

  List<TrackInfo> _infos() => [
    for (final path in _paths)
      TrackIndex.instance.infoFor(path) ?? TrackInfo.fromFile(File(path)),
  ];

  @override
  Widget build(BuildContext context) {
    final songs = _paths.map(File.new).toList();
    final header = PlaylistHeader(
      name: _name,
      tracks: _infos(),
      total: PlaylistDurations.totalOf(_paths),
      onPlay: () => _audioService.setPlaylistAndPlay(
        songs,
        0,
        label: _name,
        sourceKey: listSourceOf('playlist', _name),
      ),
      onShuffle: () => _audioService.playShuffled(
        songs,
        label: _name,
        sourceKey: listSourceOf('playlist', _name),
      ),
    );
    return Scaffold(
      appBar: AppBar(
        // El nombre y el aleatorio están en el encabezado grande.
        actions: [
          if (songs.isNotEmpty)
            IconButton(
              tooltip: 'Exportar como .m3u',
              icon: const Icon(Icons.ios_share),
              onPressed: () => exportPlaylistAsM3u(context, _name, _paths),
            ),
          IconButton(
            tooltip: 'Cambiar nombre',
            icon: const Icon(Icons.edit_outlined),
            onPressed: _rename,
          ),
          IconButton(
            tooltip: 'Eliminar lista',
            icon: const Icon(Icons.delete_outline),
            onPressed: _confirmDelete,
          ),
        ],
      ),
      bottomNavigationBar: const SafeArea(child: MiniPlayer()),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : songs.isEmpty
          ? ListView(
              children: [
                header,
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(
                    child: Text('Esta lista todavía no tiene canciones.'),
                  ),
                ),
              ],
            )
          : TrackSelectionScope(
              origin: _name,
              tracks: _infos(),
              extraActions: [
                SelectionAction(
                  label: 'Quitar de la lista',
                  onSelected: (tracks) =>
                      _removeTracks(tracks.map((track) => track.path)),
                ),
              ],
              builder: (context, selection) => ReorderableListView.builder(
                header: header,
                itemCount: songs.length,
                onReorderItem: _reorderTracks,
                // Solo las rayitas arrastran. Acá además evita que el arrastre
                // por defecto pelee con el mantener apretado para seleccionar.
                buildDefaultDragHandles: false,
                itemBuilder: (context, index) {
                  final file = songs[index];
                  final info =
                      TrackIndex.instance.infoFor(file.path) ??
                      TrackInfo.fromFile(file);
                  final selected = selection.contains(file.path);
                  return Dismissible(
                    key: ValueKey(file.path),
                    direction: selection.active
                        ? DismissDirection.none
                        : DismissDirection.endToStart,
                    background: const ColoredBox(
                      color: Colors.redAccent,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Padding(
                          padding: EdgeInsets.only(right: 20),
                          child: Icon(
                            Icons.delete_outline,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    onDismissed: (_) => _removeTrack(file.path),
                    child: ListTile(
                      selected: selected,
                      selectedTileColor: context.accent.withValues(alpha: 0.12),
                      leading: LocalTrackArtwork(
                        file: file,
                        size: 48,
                        borderRadius: 8,
                      ),
                      title: Text(
                        info.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        info.artistLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      // Al seleccionar, la tilde ocupa el lugar del asa de
                      // arrastrar: la carátula queda a la vista para
                      // reconocer las canciones de un vistazo.
                      trailing: selection.active
                          ? Icon(
                              selected
                                  ? Icons.check_circle
                                  : Icons.radio_button_unchecked,
                              color: selected ? context.accent : Colors.grey,
                              size: 30,
                            )
                          : ReorderableDragStartListener(
                              index: index,
                              child: const Padding(
                                // Zona de agarre: las rayitas solas son un
                                // blanco chico para un dedo.
                                padding: EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 14,
                                ),
                                child: Icon(Icons.drag_handle),
                              ),
                            ),
                      // Mantener apretado abre el menú de la canción.
                      onLongPress: selection.active
                          ? null
                          : () => showTrackSheet(
                              context,
                              track: info,
                              onPlay: () => _audioService.setPlaylistAndPlay(
                                songs,
                                index,
                                label: _name,
                                sourceKey: listSourceOf('playlist', _name),
                              ),
                              onSelect: () => selection.toggle(file.path),
                              extraActions: [
                                if (index > 0)
                                  TrackSheetAction(
                                    icon: Icons.vertical_align_top,
                                    label: 'Mover al principio',
                                    onSelected: () =>
                                        _moveTrack(index, toTop: true),
                                  ),
                                if (index < songs.length - 1)
                                  TrackSheetAction(
                                    icon: Icons.vertical_align_bottom,
                                    label: 'Mover al final',
                                    onSelected: () =>
                                        _moveTrack(index, toTop: false),
                                  ),
                                TrackSheetAction(
                                  icon: Icons.remove_circle_outline,
                                  label: 'Quitar de la lista',
                                  onSelected: () => _removeTrack(file.path),
                                ),
                              ],
                            ),
                      onTap: selection.active
                          ? () => selection.toggle(file.path)
                          : () =>
                                _audioService.setPlaylistAndPlay(
                                  songs,
                                  index,
                                  label: _name, sourceKey: listSourceOf('playlist', _name),
                                ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
