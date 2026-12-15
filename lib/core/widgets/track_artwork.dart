import 'dart:io';

import 'package:audio_metadata_reader/audio_metadata_reader.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../lru_cache.dart';

Uint8List? _readLocalArtwork(String path) {
  try {
    return readMetadata(File(path), getImage: true).pictures.firstOrNull?.bytes;
  } catch (error) {
    debugPrint('No se pudo leer la miniatura de $path: $error');
    return null;
  }
}

class TrackArtwork extends StatelessWidget {
  const TrackArtwork({
    super.key,
    required this.size,
    this.artworkBytes,
    this.borderRadius = 12,
  });

  final double size;
  final Uint8List? artworkBytes;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final decodeSize = artworkDecodeSize(
      size,
      MediaQuery.devicePixelRatioOf(context),
    );
    final image = artworkBytes != null
        ? Image.memory(
            artworkBytes!,
            width: size,
            height: size,
            // Se decodifica al tamaño con que se dibuja y no al de la imagen
            // original: una tapa de 1500 px en un renglón de 45 ocupaba unos
            // 9 MB en memoria por canción.
            cacheWidth: decodeSize,
            cacheHeight: decodeSize,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => _placeholder(context),
          )
        : _placeholder(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: image,
    );
  }

  Widget _placeholder(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color.withValues(alpha: 0.2), color.withValues(alpha: 0.06)],
        ),
      ),
      alignment: Alignment.center,
      child: Icon(Icons.graphic_eq_rounded, color: color, size: size * 0.38),
    );
  }
}

final LruCache<String, Future<Uint8List?>> _localArtworkCache = LruCache(80);

/// A cuántos píxeles conviene decodificar una carátula que se dibuja con
/// [logicalSize] en una pantalla de densidad [pixelRatio]; `null` si el
/// tamaño no es finito (que se decodifique entera).
int? artworkDecodeSize(double logicalSize, double pixelRatio) {
  if (!logicalSize.isFinite || logicalSize <= 0) return null;
  return (logicalSize * pixelRatio).ceil().clamp(1, 2048);
}

class LocalTrackArtwork extends StatefulWidget {
  const LocalTrackArtwork({
    super.key,
    required this.file,
    required this.size,
    this.borderRadius = 8,
  });

  final File file;
  final double size;
  final double borderRadius;

  @override
  State<LocalTrackArtwork> createState() => _LocalTrackArtworkState();
}

class _LocalTrackArtworkState extends State<LocalTrackArtwork> {
  late Future<Uint8List?> _artwork;

  @override
  void initState() {
    super.initState();
    _loadArtwork();
  }

  @override
  void didUpdateWidget(covariant LocalTrackArtwork oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.file.path != widget.file.path) _loadArtwork();
  }

  /// Carátula incrustada en el archivo (se lee en un isolate). Las últimas se
  /// recuerdan, así volver a pasar por una lista no lanza otra lectura por
  /// cada renglón.
  void _loadArtwork() {
    final path = widget.file.path;
    var future = _localArtworkCache.get(path);
    if (future == null) {
      future = compute(_readLocalArtwork, path);
      _localArtworkCache.put(path, future);
    }
    _artwork = future;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List?>(
      future: _artwork,
      builder: (context, snapshot) => TrackArtwork(
        size: widget.size,
        borderRadius: widget.borderRadius,
        artworkBytes: snapshot.data,
      ),
    );
  }
}
