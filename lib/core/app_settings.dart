import 'package:hive_flutter/hive_flutter.dart';

import '../library/song_sort.dart';

/// Preferencias de la app (caja Hive `settings_box`, la misma de siempre).
/// Llama a [init] una vez al arrancar; después todo es síncrono.
class AppSettings {
  AppSettings._();

  static final AppSettings instance = AppSettings._();

  static const String _boxName = 'settings_box';

  Box get _box => Hive.box(_boxName);

  Future<void> init() async {
    await Hive.openBox(_boxName);
  }

  List<String> get includedFolders => _stringList('included_folders');
  List<String> get excludedFolders => _stringList('excluded_folders');

  Future<void> setIncludedFolders(List<String> folders) =>
      _box.put('included_folders', folders);

  Future<void> setExcludedFolders(List<String> folders) =>
      _box.put('excluded_folders', folders);

  bool get pauseOnHeadphoneDisconnect =>
      _box.get('pause_on_headphone_disconnect', defaultValue: true) == true;

  Future<void> setPauseOnHeadphoneDisconnect(bool value) =>
      _box.put('pause_on_headphone_disconnect', value);

  bool get darkMode => _box.get('dark_mode', defaultValue: false) == true;

  Future<void> setDarkMode(bool value) => _box.put('dark_mode', value);

  /// 'system' | 'light' | 'dark' | 'amoled'. Si nunca se eligió, respeta el
  /// antiguo interruptor de modo oscuro.
  String get themeMode =>
      (_box.get('theme_mode') as String?) ?? (darkMode ? 'dark' : 'light');

  Future<void> setThemeMode(String value) => _box.put('theme_mode', value);

  /// Tema completo elegido ('clasico' = el de siempre, con modo y acento).
  String get themePreset =>
      (_box.get('theme_preset') as String?) ?? 'clasico';

  Future<void> setThemePreset(String value) => _box.put('theme_preset', value);

  int get accentIndex => (_box.get('accent_index') as num?)?.toInt() ?? 0;

  Future<void> setAccentIndex(int value) => _box.put('accent_index', value);

  /// En "Sonando", usar el color de la carátula como acento y de fondo.
  bool get dynamicColors =>
      _box.get('dynamic_colors', defaultValue: true) == true;

  Future<void> setDynamicColors(bool value) => _box.put('dynamic_colors', value);

  /// Ya se ajustaron los valores de fábrica a este teléfono (ver
  /// `DeviceProfile`).
  bool get deviceDefaultsApplied =>
      _box.get('device_defaults_applied', defaultValue: false) == true;

  Future<void> setDeviceDefaultsApplied(bool value) =>
      _box.put('device_defaults_applied', value);

  /// Animación al abrir la app.
  bool get introAnimation =>
      _box.get('intro_animation', defaultValue: true) == true;

  Future<void> setIntroAnimation(bool value) =>
      _box.put('intro_animation', value);

  /// Fondo de la Biblioteca con manchas del color de acento que se mueven.
  bool get animatedBackdrop =>
      _box.get('animated_backdrop', defaultValue: true) == true;

  Future<void> setAnimatedBackdrop(bool value) =>
      _box.put('animated_backdrop', value);



  /// Empezar a sonar solo al conectar unos auriculares o un parlante.
  /// Va en true por simetría con [pauseOnHeadphoneDisconnect]: si sacarse los
  /// auriculares pausa, ponérselos reanuda.
  bool get playOnHeadphoneConnect =>
      _box.get('play_on_connect', defaultValue: true) == true;

  Future<void> setPlayOnHeadphoneConnect(bool value) =>
      _box.put('play_on_connect', value);

  /// Fondo de los widgets: 'dark' | 'light' | 'accent' | 'artwork'.
  String get widgetStyle =>
      (_box.get('widget_style') as String?) ?? 'dark';

  Future<void> setWidgetStyle(String value) => _box.put('widget_style', value);

  /// Opacidad del fondo de los widgets, de 0 a 100.
  int get widgetOpacity => (_box.get('widget_opacity') as num?)?.toInt() ?? 90;

  Future<void> setWidgetOpacity(int value) =>
      _box.put('widget_opacity', value.clamp(0, 100));

  /// Dispositivos cuyos botones de siguiente y anterior hay que invertir.
  /// Se guarda por nombre: el ajuste vale solo con esos auriculares.
  List<String> get swapButtonDevices => [
    for (final value in (_box.get('swap_button_devices') as List? ?? const []))
      value as String,
  ];

  Future<void> setSwapButtonDevices(List<String> value) =>
      _box.put('swap_button_devices', value);

  /// Aleatorio y bucle, para dejarlos como estaban al volver a entrar.
  bool get shuffleOn => _box.get('shuffle_on', defaultValue: false) == true;

  Future<void> setShuffleOn(bool value) => _box.put('shuffle_on', value);

  /// 'off' | 'all' | 'one'.
  String get loopMode => (_box.get('loop_mode') as String?) ?? 'off';

  Future<void> setLoopMode(String value) => _box.put('loop_mode', value);

  /// Orden de la cola antes de mezclar, para poder volver a él.
  List<String> get queueBeforeShuffle => [
    for (final value in (_box.get('queue_before_shuffle') as List? ?? const []))
      value as String,
  ];

  Future<void> setQueueBeforeShuffle(List<String> value) =>
      _box.put('queue_before_shuffle', value);

  /// Última versión cuyas novedades ya se mostraron.
  int get lastSeenChangelogBuild =>
      (_box.get('last_seen_changelog') as num?)?.toInt() ?? 0;

  Future<void> setLastSeenChangelogBuild(int value) =>
      _box.put('last_seen_changelog', value);

  /// Valores crudos de [keys] (los que existan), para la copia de seguridad.
  Map<String, Object?> rawValues(Iterable<String> keys) => {
    for (final key in keys)
      if (_box.containsKey(key)) key: _box.get(key) as Object?,
  };

  /// Guarda valores crudos de una copia de seguridad.
  Future<void> restoreRaw(Map<String, Object?> values) async {
    for (final entry in values.entries) {
      await _box.put(entry.key, entry.value);
    }
  }

  /// Nivelar el volumen entre canciones: baja las que suenan mucho más fuerte
  /// que el resto.
  bool get levelVolume => _box.get('level_volume', defaultValue: true) == true;

  Future<void> setLevelVolume(bool value) => _box.put('level_volume', value);

  /// Ya se le preguntó una vez si quiere que Android no corte la música.
  bool get batteryPromptShown =>
      _box.get('battery_prompt_shown', defaultValue: false) == true;

  Future<void> setBatteryPromptShown(bool value) =>
      _box.put('battery_prompt_shown', value);

  /// Pausar cuando el volumen de multimedia llega a cero.
  bool get pauseOnZeroVolume =>
      _box.get('pause_on_zero_volume', defaultValue: true) == true;

  Future<void> setPauseOnZeroVolume(bool value) =>
      _box.put('pause_on_zero_volume', value);

  /// Al darle a reproducir con el volumen en cero, subirlo una rayita.
  bool get raiseVolumeOnPlay =>
      _box.get('raise_volume_on_play', defaultValue: true) == true;

  Future<void> setRaiseVolumeOnPlay(bool value) =>
      _box.put('raise_volume_on_play', value);

  /// Ecualizador propio de la app.
  bool get equalizerEnabled =>
      _box.get('equalizer_enabled', defaultValue: false) == true;

  Future<void> setEqualizerEnabled(bool value) =>
      _box.put('equalizer_enabled', value);

  /// Ganancia de cada banda, en decibeles.
  List<double> get equalizerGains => [
    for (final value in (_box.get('equalizer_gains') as List? ?? const []))
      (value as num).toDouble(),
  ];

  Future<void> setEqualizerGains(List<double> values) =>
      _box.put('equalizer_gains', values);

  /// Refuerzo de volumen extra, en decibeles (0 = apagado).
  double get equalizerBoost =>
      (_box.get('equalizer_boost') as num?)?.toDouble() ?? 0;

  Future<void> setEqualizerBoost(double value) =>
      _box.put('equalizer_boost', value.clamp(0, 10));

  /// Buscar letras en internet (lrclib.net) cuando la canción no las trae.
  bool get lyricsOnline => _box.get('lyrics_online', defaultValue: true) == true;

  Future<void> setLyricsOnline(bool value) => _box.put('lyrics_online', value);

  /// Avisar cuando hay una versión nueva en GitHub Releases.
  bool get checkUpdates => _box.get('check_updates', defaultValue: true) == true;

  Future<void> setCheckUpdates(bool value) => _box.put('check_updates', value);

  int get lastUpdateCheckMs =>
      (_box.get('last_update_check') as num?)?.toInt() ?? 0;

  Future<void> setLastUpdateCheck(int ms) => _box.put('last_update_check', ms);

  /// Build que la persona eligió omitir ("Omitir esta").
  /// Compilación instalada la última vez que se buscaron novedades: si
  /// cambió, hay que volver a mirar aunque no hayan pasado las 6 horas.
  int get lastCheckedFromBuild =>
      (_box.get('last_checked_from_build') as num?)?.toInt() ?? -1;

  Future<void> setLastCheckedFromBuild(int value) =>
      _box.put('last_checked_from_build', value);

  int get skippedBuild => (_box.get('skipped_build') as num?)?.toInt() ?? 0;

  Future<void> setSkippedBuild(int build) => _box.put('skipped_build', build);

  /// Ya se explicó cómo activar las notificaciones desde Ajustes del sistema.
  bool get notificationHintShown =>
      _box.get('notification_hint_shown', defaultValue: false) == true;

  Future<void> setNotificationHintShown(bool value) =>
      _box.put('notification_hint_shown', value);

  SongSort get songSort => SongSort.fromName(_box.get('song_sort'));

  Future<void> setSongSort(SongSort value) => _box.put('song_sort', value.name);

  // ---- última sesión de reproducción (para retomarla al reabrir la app)

  List<String> get lastQueue => _stringList('last_queue');
  int get lastIndex => (_box.get('last_index') as num?)?.toInt() ?? 0;
  int get lastPositionMs => (_box.get('last_position_ms') as num?)?.toInt() ?? 0;

  /// Asegura en disco lo que se haya escrito (antes de cerrar a la fuerza).
  Future<void> flush() => _box.flush();

  Future<void> saveSession({List<String>? queue, int? index, int? positionMs}) =>
      _box.putAll(<String, Object>{
        'last_queue': ?queue,
        'last_index': ?index,
        'last_position_ms': ?positionMs,
      });

  // ---- colas de reproducción guardadas (ver `QueueStore`)

  List<Object?> get savedQueues {
    final raw = _box.get('saved_queues');
    return raw is List ? List<Object?>.of(raw) : <Object?>[];
  }

  Future<void> setSavedQueues(List<Map<String, Object>> value) =>
      _box.put('saved_queues', value);

  String get activeQueueId => (_box.get('active_queue_id') as String?) ?? '';

  Future<void> setActiveQueueId(String value) =>
      _box.put('active_queue_id', value);

  List<String> _stringList(String key) {
    final raw = _box.get(key);
    return raw is List ? raw.whereType<String>().toList() : <String>[];
  }
}
