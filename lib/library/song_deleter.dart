import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../core/audio_service.dart';
import '../features/local/playlist_service.dart';
import 'favorites_repository.dart';
import 'library_repository.dart';

/// Borrar canciones del dispositivo (de verdad, no solo de la app).
class SongDeleter {
  SongDeleter._();

  static const MethodChannel _channel = MethodChannel('resonar/files');

  /// Pide borrar los archivos. Android puede pedir confirmación con su propio
  /// diálogo. Devuelve las rutas que **ya no existen** después.
  static Future<List<String>> deleteFromDevice(List<String> paths) async {
    final result = await _channel.invokeMethod<List<Object?>>('deleteAudio', {
      'paths': paths,
    });
    return [for (final path in result ?? const <Object?>[]) path! as String];
  }

  /// Saca de la app todo rastro de canciones que ya no existen: biblioteca,
  /// favoritas, listas y cola.
  ///
  /// [replacements] (copia → canción que se queda) es para cuando lo que se
  /// borra son copias de una canción: las listas y favoritas pasan a la que
  /// queda en vez de perderla.
  static Future<void> forget(
    List<String> deleted, {
    Map<String, String> replacements = const {},
  }) async {
    if (deleted.isEmpty) return;
    try {
      final swaps = {
        for (final path in deleted)
          if (replacements[path] != null) path: replacements[path]!,
      };
      if (swaps.isNotEmpty) {
        await PlaylistService().replacePathsEverywhere(swaps);
        await FavoritesRepository.instance.carryOver(swaps);
      }
      await AudioService().removePathsFromQueue(deleted.toSet());
      await LibraryRepository.instance.removePaths(deleted);
      await FavoritesRepository.instance.removeAll(deleted);
      await PlaylistService().removeTracksEverywhere(deleted);
    } catch (error) {
      debugPrint('No se pudo limpiar lo borrado: $error');
    }
  }

  /// Cómo contarle a la persona lo que pasó con un borrado.
  static String outcomeMessage({
    required int asked,
    required int deleted,
    String? firstTitle,
  }) {
    if (deleted == 0) {
      return 'No se eliminó nada: cancelaste o Android no lo permitió.';
    }
    if (deleted == asked) {
      return asked == 1
          ? 'Se eliminó "${firstTitle ?? 'la canción'}" del dispositivo.'
          : 'Se eliminaron $deleted canciones del dispositivo.';
    }
    return 'Se eliminaron $deleted de $asked. Android no dejó borrar el resto.';
  }
}
