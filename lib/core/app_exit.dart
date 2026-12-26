import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Cerrar la app de verdad.
///
/// `SystemNavigator.pop()` solo cierra la pantalla: el servicio de música
/// sigue vivo y la notificación queda (sin controles). Con la configuración
/// de la notificación que usa la app (que siga aunque pauses) el plugin no
/// ofrece una forma de apagarla, así que hay que terminar el proceso.
class AppExit {
  AppExit._();

  static const MethodChannel _channel = MethodChannel('resonar/system');

  /// Cómo se termina el proceso; las pruebas lo reemplazan.
  @visibleForTesting
  static void Function(int code) exitProcess = exit;

  static Future<void> close() async {
    try {
      // El lado nativo además la saca de las apps recientes. Solo existe si
      // hubo pantalla: si la app la arrancaron los auriculares, no está.
      await _channel
          .invokeMethod<bool>('closeApp')
          .timeout(const Duration(milliseconds: 400));
    } catch (_) {
      // Sin canal o sin respuesta: se cierra igual, abajo.
    }
    await Future<void>.delayed(const Duration(milliseconds: 150));
    // El fin del proceso se pide desde Dart para que no dependa de que haya
    // pantalla; con él Android retira la notificación.
    exitProcess(0);
  }
}
