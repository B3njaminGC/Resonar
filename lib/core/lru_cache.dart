import 'dart:collection';

/// Memoria de tamaño fijo: guarda las últimas [capacity] cosas usadas y se
/// olvida de la que hace más que no se pide.
class LruCache<K, V> {
  LruCache(this.capacity) : assert(capacity > 0);

  final int capacity;
  final LinkedHashMap<K, V> _items = LinkedHashMap<K, V>();

  int get length => _items.length;

  bool containsKey(K key) => _items.containsKey(key);

  /// El valor guardado (y pasa a ser el más reciente), o `null`.
  V? get(K key) {
    final value = _items.remove(key);
    if (value == null) return null;
    _items[key] = value;
    return value;
  }

  void put(K key, V value) {
    _items.remove(key);
    _items[key] = value;
    while (_items.length > capacity) {
      _items.remove(_items.keys.first);
    }
  }

  void clear() => _items.clear();
}
