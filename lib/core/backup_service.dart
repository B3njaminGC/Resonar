import '../features/local/playlist_service.dart';
import '../library/favorites_repository.dart';
import '../library/genre_store.dart';
import 'app_settings.dart';
import 'backup.dart';

/// Arma y aplica copias de seguridad con lo que hay guardado en la app.
class BackupService {
  BackupService._();

  /// Junta listas, favoritas, géneros y ajustes.
  static Future<BackupData> collect() async {
    final playlists = PlaylistService();
    final lists = <String, List<String>>{};
    for (final name in await playlists.getPlaylistNames()) {
      lists[name] = await playlists.getTrackPaths(name);
    }
    final genres = GenreStore.instance;
    return BackupData(
      playlists: lists,
      favorites: FavoritesRepository.instance.entries,
      genreDefs: genres.defsAsText,
      genreAssigned: genres.assignedPaths,
      settings: {
        for (final entry
            in AppSettings.instance.rawValues(backupSettingKeys).entries)
          if (normalizeSettingValue(entry.value) != null)
            entry.key: normalizeSettingValue(entry.value),
      },
      createdMs: DateTime.now().millisecondsSinceEpoch,
    );
  }

  /// Aplica una copia: las listas con el mismo nombre se reemplazan, las
  /// favoritas y los géneros se suman y los ajustes se pisan.
  static Future<void> restore(BackupData data) async {
    final playlists = PlaylistService();
    for (final entry in data.playlists.entries) {
      await playlists.saveTrackOrder(entry.key, entry.value);
    }
    await FavoritesRepository.instance.restoreAll(data.favorites);
    await GenreStore.instance.restoreFrom(
      defs: data.genreDefs,
      assigned: data.genreAssigned,
    );
    await AppSettings.instance.restoreRaw(data.settings);
  }
}
