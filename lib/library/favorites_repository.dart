import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// Canciones favoritas (caja Hive `favorites`: ruta → fecha en ms).
class FavoritesRepository {
  FavoritesRepository._();

  static final FavoritesRepository instance = FavoritesRepository._();

  static const String _boxName = 'favorites';

  late Box _box;

  /// Rutas favoritas; notifica cada vez que cambian.
  final ValueNotifier<Set<String>> paths = ValueNotifier<Set<String>>(
    const <String>{},
  );

  Future<void> init() async {
    _box = await Hive.openBox(_boxName);
    _publish();
  }

  bool isFavorite(String path) => paths.value.contains(path);

  Future<void> toggle(String path) async {
    if (_box.containsKey(path)) {
      await _box.delete(path);
    } else {
      await _box.put(path, DateTime.now().millisecondsSinceEpoch);
    }
    _publish();
  }

  /// Ruta → momento en que se hizo favorita, para la copia de seguridad.
  Map<String, int> get entries => {
    for (final key in _box.keys.whereType<String>())
      key: (_box.get(key) as num?)?.toInt() ?? 0,
  };

  /// Suma favoritas de una copia de seguridad.
  Future<void> restoreAll(Map<String, int> restored) async {
    for (final entry in restored.entries) {
      if (!_box.containsKey(entry.key)) await _box.put(entry.key, entry.value);
    }
    _publish();
  }

  /// Si una copia era favorita, lo pasa a la canción que se queda (con la
  /// misma fecha). [swaps] es copia → la que se queda.
  Future<void> carryOver(Map<String, String> swaps) async {
    for (final entry in swaps.entries) {
      if (!_box.containsKey(entry.key) || _box.containsKey(entry.value)) {
        continue;
      }
      await _box.put(entry.value, _box.get(entry.key));
    }
    _publish();
  }

  /// Saca de favoritas canciones que ya no existen.
  Future<void> removeAll(Iterable<String> removed) async {
    for (final path in removed) {
      await _box.delete(path);
    }
    _publish();
  }

  /// Rutas favoritas, la más reciente primero.
  List<String> get recentFirst {
    final keys = _box.keys.whereType<String>().toList();
    int addedAt(String key) => (_box.get(key) as int?) ?? 0;
    keys.sort((a, b) => addedAt(b).compareTo(addedAt(a)));
    return keys;
  }

  void _publish() {
    paths.value = Set<String>.unmodifiable(_box.keys.whereType<String>());
  }
}
