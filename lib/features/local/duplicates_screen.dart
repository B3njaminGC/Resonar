import 'package:flutter/material.dart';

import '../../library/duplicate_scanner.dart';
import '../../library/duplicates.dart';
import '../../library/track_index.dart';
import '../../library/track_source.dart';
import '../../theme/accent.dart';
import 'widgets/delete_songs.dart';

/// Canciones repetidas: muestra los grupos de copias y deja quedarse con una
/// de cada grupo. Las listas y favoritas pasan a la que queda.
class DuplicatesScreen extends StatefulWidget {
  const DuplicatesScreen({super.key});

  @override
  State<DuplicatesScreen> createState() => _DuplicatesScreenState();
}

class _DuplicatesScreenState extends State<DuplicatesScreen> {
  bool _scanning = true;
  List<DuplicateGroup> _groups = const [];

  /// Grupo → ruta de la canción que se queda (por defecto la recomendada).
  final Map<int, String> _keep = {};

  @override
  void initState() {
    super.initState();
    _scan();
  }

  Future<void> _scan() async {
    setState(() => _scanning = true);
    List<DuplicateGroup> groups;
    try {
      groups = await DuplicateScanner.scan(TrackIndex.instance.tracks);
    } catch (_) {
      groups = const [];
    }
    if (!mounted) return;
    setState(() {
      _groups = groups;
      _keep
        ..clear()
        ..addEntries([
          for (var i = 0; i < groups.length; i++)
            MapEntry(i, groups[i].keeper.path),
        ]);
      _scanning = false;
    });
  }

  /// Copia → la que se queda, de todos los grupos.
  Map<String, String> get _removals => {
    for (var i = 0; i < _groups.length; i++)
      for (final item in _groups[i].items)
        if (item.path != _keep[i]) item.path: _keep[i]!,
  };

  Future<void> _removeCopies() async {
    final removals = _removals;
    final tracks = <TrackInfo>[
      for (final path in removals.keys)
        if (TrackIndex.instance.infoFor(path) != null)
          TrackIndex.instance.infoFor(path)!,
    ];
    final deleted = await deleteSongsFromDevice(
      context,
      tracks,
      replacements: removals,
    );
    if (!mounted || !deleted) return;
    // Se vuelve a buscar: lo que no se pudo borrar sigue en la lista.
    await _scan();
  }

  @override
  Widget build(BuildContext context) {
    final removals = _removals;
    return Scaffold(
      appBar: AppBar(title: const Text('Canciones repetidas')),
      body: _scanning
          ? const Center(child: CircularProgressIndicator())
          : _groups.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'No hay canciones repetidas.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'Encontré ${_groups.length} '
                    '${_groups.length == 1 ? 'canción repetida' : 'canciones repetidas'}. '
                    'Elegí con cuál quedarte en cada una: las demás se borran '
                    'del teléfono, y tus listas y favoritas pasan a la que '
                    'elijas.',
                  ),
                ),
                for (var i = 0; i < _groups.length; i++) _groupCard(i),
              ],
            ),
      floatingActionButton: removals.isEmpty
          ? null
          : FloatingActionButton.extended(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.delete_outline),
              label: Text(
                removals.length == 1
                    ? 'Eliminar 1 copia'
                    : 'Eliminar ${removals.length} copias',
              ),
              onPressed: _removeCopies,
            ),
    );
  }

  Widget _groupCard(int index) {
    final group = _groups[index];
    final keep = _keep[index];
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Text(
                group.keeper.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            for (final item in group.items)
              ListTile(
                dense: true,
                leading: Icon(
                  item.path == keep
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: item.path == keep ? context.accent : null,
                ),
                title: Text(
                  item.path == keep ? 'Me quedo con esta' : 'Se borra',
                  style: TextStyle(
                    color: item.path == keep ? null : Colors.redAccent,
                  ),
                ),
                subtitle: Text(
                  [
                    TrackSource.of(item.path),
                    formatFileSize(item.sizeBytes),
                    formatDurationMs(item.durationMs),
                  ].where((part) => part.isNotEmpty).join(' · '),
                ),
                onTap: () => setState(() => _keep[index] = item.path),
              ),
          ],
        ),
      ),
    );
  }
}
