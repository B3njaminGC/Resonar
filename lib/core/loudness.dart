import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:hive/hive.dart';

/// Sonoridad (RMS, en dBFS) a la que se nivelan las canciones. Las que suenan
/// más fuerte que esto se bajan hasta acá; las más bajas no se tocan.
const double loudnessTargetDb = -14;

/// Lo más que se baja una canción (0,25 son unos 12 dB).
const double minLevelGain = 0.25;

/// Cuánto hay que multiplicar el volumen de una canción de [db] dBFS para
/// nivelarla. Solo baja (nunca más de 1): subir no se puede sin distorsionar y
/// un cálculo equivocado no debería poder volver loca la música.
double gainForLoudness(
  double db, {
  double target = loudnessTargetDb,
  double minGain = minLevelGain,
}) {
  if (db.isNaN || db.isInfinite || db <= target) return 1.0;
  final gain = math.pow(10, (target - db) / 20).toDouble();
  return gain.clamp(minGain, 1.0);
}

/// Sonoridad de cada canción, medida una vez (en segundo plano, con el
/// decodificador de Android) y guardada.
class LoudnessStore {
  LoudnessStore._();

  static final LoudnessStore instance = LoudnessStore._();

  static const String _boxName = 'loudness';
  static const MethodChannel _channel = MethodChannel('resonar/loudness');

  /// Valor guardado para "no se pudo medir": evita reintentar siempre.
  static const double _unreadable = -1000;

  Box<dynamic>? _box;
  final Map<String, Future<double?>> _inFlight = <String, Future<double?>>{};

  Future<void> init() async {
    try {
      _box = await Hive.openBox<dynamic>(_boxName);
    } catch (error) {
      debugPrint('No se pudo abrir la caja de sonoridad: $error');
    }
  }

  /// Sonoridad de [file] en dBFS, o `null` si no se pudo medir. La primera vez
  /// tarda un instante (lee unos segundos del archivo); después sale del disco.
  Future<double?> loudnessOf(File file) {
    return _inFlight.putIfAbsent(file.path, () async {
      try {
        return await _load(file);
      } finally {
        _inFlight.remove(file.path);
      }
    });
  }

  Future<double?> _load(File file) async {
    final int length;
    try {
      length = await file.length();
    } catch (_) {
      return null;
    }
    final cached = _box?.get(file.path);
    if (cached is List && cached.length == 2 && cached[1] == length) {
      final value = (cached[0] as num?)?.toDouble();
      return value == null || value <= _unreadable + 1 ? null : value;
    }
    double? db;
    try {
      db = await _channel.invokeMethod<double>('measure', {'path': file.path});
    } catch (error) {
      debugPrint('No se pudo medir la sonoridad: $error');
      return null;
    }
    await _box?.put(file.path, [db ?? _unreadable, length]);
    return db;
  }
}
