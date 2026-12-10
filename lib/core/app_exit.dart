import 'package:flutter/services.dart';

/// Cerrar la app de verdad.
///
/// `SystemNavigator.pop()` solo cierra la pantalla: el servicio de música
/// sigue vivo y la notificación queda (sin controles). Con la configuración
/// de la notificación que usa la app (que siga aunque pauses) el plugin no
/// ofrece una forma de apagarla, así que el lado nativo termina el proceso.
class AppExit {
  AppExit._();

  static const MethodChannel _channel = MethodChannel('resonar/system');

  static Future<void> close() async {
    try {
      await _channel.invokeMethod<bool>('closeApp');
    } catch (_) {
      // Sin lado nativo (pruebas, otra plataforma): al menos cierra la pantalla.
      await SystemNavigator.pop();
    }
  }
}
