import 'dart:convert';

/// Los ajustes que entran en la copia de seguridad. Quedan afuera el estado
/// de la sesión (cola, posición), las colas guardadas y lo de actualizaciones,
/// que no tiene sentido llevar a otro teléfono.
const List<String> backupSettingKeys = [
  'accent_index',
  'dark_mode',
  'theme_mode',
  'theme_preset',
  'animated_backdrop',
  'intro_animation',
  'dynamic_colors',
  'widget_style',
  'widget_opacity',
  'song_sort',
  'included_folders',
  'excluded_folders',
  'pause_on_headphone_disconnect',
  'pause_on_zero_volume',
  'play_on_connect',
  'raise_volume_on_play',
  'swap_button_devices',
  'equalizer_enabled',
  'equalizer_boost',
  'equalizer_gains',
  'lyrics_online',
  'check_updates',
  'level_volume',
];

/// Deja un valor de ajuste en algo que se pueda guardar en el archivo y volver
/// a leer: texto, número, sí/no, o una lista de textos o de números. Devuelve
/// `null` si no sirve.
Object? normalizeSettingValue(Object? value) {
  if (value is bool || value is num || value is String) return value;
  if (value is List) {
    if (value.every((item) => item is String)) {
      return [for (final item in value) item as String];
    }
    if (value.every((item) => item is num)) {
      return [for (final item in value) (item as num).toDouble()];
    }
  }
  return null;
}

/// Todo lo que lleva una copia de seguridad.
class BackupData {
  const BackupData({
    this.playlists = const {},
    this.favorites = const {},
    this.genreDefs = const [],
    this.genreAssigned = const {},
    this.settings = const {},
    this.createdMs = 0,
  });

  /// Nombre de lista → rutas de sus canciones, en orden.
  final Map<String, List<String>> playlists;

  /// Ruta → cuándo se hizo favorita.
  final Map<String, int> favorites;

  /// Géneros propios ("CÓDIGO\tNombre").
  final List<String> genreDefs;

  /// Ruta → género asignado a mano.
  final Map<String, String> genreAssigned;

  final Map<String, Object?> settings;
  final int createdMs;

  static const String appName = 'Resonar';
  static const int formatVersion = 1;

  String toJson() => const JsonEncoder.withIndent('  ').convert({
    'app': appName,
    'version': formatVersion,
    'createdMs': createdMs,
    'playlists': playlists,
    'favorites': favorites,
    'genreDefs': genreDefs,
    'genreAssigned': genreAssigned,
    'settings': settings,
  });

  /// Lee una copia de seguridad. Devuelve `null` si el texto no es una (no es
  /// JSON, no es de Resonar o es de una versión más nueva). Lo que venga mal
  /// armado adentro se descarta en vez de romper todo.
  static BackupData? parse(String text) {
    final Object? root;
    try {
      root = jsonDecode(text);
    } catch (_) {
      return null;
    }
    if (root is! Map || root['app'] != appName) return null;
    final version = root['version'];
    if (version is! num || version > formatVersion) return null;

    final playlists = <String, List<String>>{};
    final rawPlaylists = root['playlists'];
    if (rawPlaylists is Map) {
      rawPlaylists.forEach((name, paths) {
        if (name is String && name.trim().isNotEmpty && paths is List) {
          playlists[name] = paths.whereType<String>().toList();
        }
      });
    }

    final favorites = <String, int>{};
    final rawFavorites = root['favorites'];
    if (rawFavorites is Map) {
      rawFavorites.forEach((path, added) {
        if (path is String && added is num) favorites[path] = added.toInt();
      });
    }

    final assigned = <String, String>{};
    final rawAssigned = root['genreAssigned'];
    if (rawAssigned is Map) {
      rawAssigned.forEach((path, genre) {
        if (path is String && genre is String) assigned[path] = genre;
      });
    }

    final settings = <String, Object?>{};
    final rawSettings = root['settings'];
    if (rawSettings is Map) {
      rawSettings.forEach((key, value) {
        if (key is! String || !backupSettingKeys.contains(key)) return;
        final clean = normalizeSettingValue(value);
        if (clean != null) settings[key] = clean;
      });
    }

    return BackupData(
      playlists: playlists,
      favorites: favorites,
      genreDefs: root['genreDefs'] is List
          ? (root['genreDefs'] as List).whereType<String>().toList()
          : const [],
      genreAssigned: assigned,
      settings: settings,
      createdMs: (root['createdMs'] as num?)?.toInt() ?? 0,
    );
  }

  /// Resumen para mostrar: "3 listas, 12 favoritas, 2 géneros y 9 ajustes".
  String describe() {
    final parts = [
      '${playlists.length} ${playlists.length == 1 ? 'lista' : 'listas'}',
      '${favorites.length} ${favorites.length == 1 ? 'favorita' : 'favoritas'}',
      '${genreDefs.length} ${genreDefs.length == 1 ? 'género' : 'géneros'}',
      '${settings.length} ${settings.length == 1 ? 'ajuste' : 'ajustes'}',
    ];
    return '${parts.take(parts.length - 1).join(', ')} y ${parts.last}';
  }
}
