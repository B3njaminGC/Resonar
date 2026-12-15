import 'package:flutter/services.dart';

import 'app_settings.dart';
import 'widgets/animated_backdrop.dart';

/// Ajusta por única vez los valores de fábrica según el teléfono: en uno con
/// poca memoria (los que Android marca como "de poca RAM") el fondo animado
/// arranca apagado. Se puede prender en Personalización cuando se quiera.
class DeviceProfile {
  DeviceProfile._();

  static const MethodChannel _channel = MethodChannel('resonar/system');

  static Future<void> applyDefaults() async {
    final settings = AppSettings.instance;
    if (settings.deviceDefaultsApplied) return;
    try {
      final lowRam = await _channel.invokeMethod<bool>('isLowRam') ?? false;
      if (lowRam) await BackdropSetting.set(false);
    } catch (_) {
      // Sin lado nativo (pruebas): se queda con los valores de siempre.
    }
    await settings.setDeviceDefaultsApplied(true);
  }
}
