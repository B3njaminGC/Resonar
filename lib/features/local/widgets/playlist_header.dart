import 'package:flutter/material.dart';

import '../../../core/widgets/track_artwork.dart';
import '../../../library/playlist_stats.dart';
import '../../../library/track_index.dart';
import '../../../theme/accent.dart';

/// Encabezado de una lista: portada grande, nombre, datos (cuántas canciones,
/// cuánto dura, géneros) y los botones de reproducir.
class PlaylistHeader extends StatelessWidget {
  const PlaylistHeader({
    super.key,
    required this.name,
    required this.tracks,
    required this.total,
    required this.onPlay,
    required this.onShuffle,
  });

  final String name;
  final List<TrackInfo> tracks;

  /// Duración total, o `null` mientras se lee.
  final Duration? total;
  final VoidCallback onPlay;
  final VoidCallback onShuffle;

  static const double _coverSize = 190;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final genres = topGenresOf([for (final track in tracks) track.genre]);
    final specs = [
      countLabel(tracks.length),
      if (tracks.isNotEmpty && total != null) formatTotalDuration(total!),
    ].join(' · ');

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [context.accent.withValues(alpha: 0.30), Colors.transparent],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      child: Column(
        children: [
          Container(
            width: _coverSize,
            height: _coverSize,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x66000000),
                  blurRadius: 18,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: _Cover(tracks: tracks),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            name,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            specs,
            style: theme.textTheme.bodyMedium?.copyWith(color: Colors.grey),
          ),
          if (genres.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              genres.join(' · '),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: context.accent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (tracks.isNotEmpty) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onPlay,
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Reproducir'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onShuffle,
                    icon: const Icon(Icons.shuffle),
                    label: const Text('Aleatorio'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// La portada: mosaico de cuatro carátulas, una sola o un ícono si está vacía.
class _Cover extends StatelessWidget {
  const _Cover({required this.tracks});

  final List<TrackInfo> tracks;

  @override
  Widget build(BuildContext context) {
    final picks = coverTracksFor(tracks);
    if (picks.isEmpty) {
      return ColoredBox(
        color: context.accent.withValues(alpha: 0.18),
        child: Center(
          child: Icon(
            Icons.queue_music,
            size: 72,
            color: context.accent,
          ),
        ),
      );
    }
    const size = PlaylistHeader._coverSize;
    if (picks.length == 1) {
      return LocalTrackArtwork(file: picks.first.file, size: size, borderRadius: 0);
    }
    return Column(
      children: [
        for (var row = 0; row < 2; row++)
          Row(
            children: [
              for (var col = 0; col < 2; col++)
                LocalTrackArtwork(
                  file: picks[row * 2 + col].file,
                  size: size / 2,
                  borderRadius: 0,
                ),
            ],
          ),
      ],
    );
  }
}
