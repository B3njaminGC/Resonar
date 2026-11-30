import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';

import 'app_settings.dart';
import 'audio_log.dart';

/// Si conectar este tipo de salida puede arrancar la música sola: auriculares
/// (con cable, bluetooth, USB), audífonos para oír y parlantes bluetooth.
///
/// Quedan afuera las que aparecen sin que la persona haga nada o por otro
/// motivo: el canal bluetooth de llamadas (aparece al grabar un audio o
/// atender), HDMI, accesorios USB, bases de carga, salidas virtuales.
bool isAutoPlayDevice(String typeName) {
  final type = typeName.toLowerCase();
  return type.contains('wiredhead') ||
      type.contains('a2dp') ||
      type.contains('usbheadset') ||
      type.contains('usbaudio') ||
      type.contains('hearingaid') ||
      type.contains('bleheadset') ||
      type.contains('blespeaker');
}

/// Por dónde está saliendo el audio ahora mismo (auriculares, parlante
/// bluetooth, cable…), sin contar el parlante del propio teléfono.
///
/// Sirve para que un ajuste valga solo con ciertos auriculares: hay modelos
/// que mandan "siguiente" donde debería ir "anterior", y eso no tiene que
/// afectar al resto de los dispositivos.
class AudioOutputs {
  AudioOutputs._();

  static final AudioOutputs instance = AudioOutputs._();

  /// Salidas conectadas, sin el parlante ni el auricular del teléfono.
  final ValueNotifier<List<AudioDevice>> outputs =
      ValueNotifier<List<AudioDevice>>(const []);

  Future<void> start() async {
    try {
      final session = await AudioSession.instance;
      _apply(await session.getDevices(includeInputs: false));
      session.devicesStream.listen(_apply);
    } catch (error) {
      debugPrint('No se pudieron leer las salidas de audio: $error');
    }
  }

  /// Vuelve a preguntarle a Android por dónde sale el audio.
  ///
  /// `devicesStream` no siempre avisa cuando se conectan unos auriculares
  /// bluetooth, y entonces la lista quedaba como estaba al abrir la app: por
  /// eso había que entrar a Ajustes a mano para que la inversión de botones se
  /// activara. Preguntar de nuevo cuesta una llamada y saca la duda.
  Future<void> refresh() async {
    try {
      final session = await AudioSession.instance;
      _apply(await session.getDevices(includeInputs: false));
    } catch (error) {
      debugPrint('No se pudieron releer las salidas de audio: $error');
    }
  }

  /// Se llama cuando se enchufa o se conecta una salida que antes no estaba.
  ///
  /// No se dispara al abrir la app con los auriculares ya puestos: solo en el
  /// momento de conectarlos, que es cuando la persona hizo algo.
  void Function(String name)? onConnected;

  bool _seenOnce = false;

  /// Cuánto se espera para confirmar que la salida sigue conectada. El
  /// bluetooth parpadea (aparece y desaparece en un instante) y eso no es que
  /// alguien se haya puesto los auriculares.
  static const Duration _confirmAfter = Duration(seconds: 3);

  void _apply(Set<AudioDevice> devices) {
    final next = [
      for (final device in devices)
        if (device.isOutput && !_isBuiltIn(device)) device,
    ];
    final before = {for (final device in outputs.value) device.name};
    final appeared = [
      for (final device in next)
        if (!before.contains(device.name) &&
            isAutoPlayDevice(device.type.name))
          device,
    ];
    outputs.value = next;
    if (appeared.isNotEmpty && _seenOnce) {
      final first = appeared.first;
      Timer(_confirmAfter, () {
        // Sigue ahí: ahora sí se tomó como una conexión de verdad.
        if (outputs.value.any((device) => device.name == first.name)) {
          AudioLog.add('se conectó "${first.name}" (${first.type.name})');
          onConnected?.call(first.name);
        }
      });
    }
    _seenOnce = true;
  }

  /// El parlante o el auricular del teléfono: no son un accesorio.
  static bool _isBuiltIn(AudioDevice device) {
    final type = device.type.name.toLowerCase();
    return type.contains('builtin') ||
        type.contains('speaker') ||
        type.contains('earpiece') ||
        type.contains('telephony');
  }

  /// Nombres de lo que hay conectado ahora.
  List<String> get connectedNames => [
    for (final device in outputs.value) device.name,
  ];

  /// ¿Hay que invertir siguiente y anterior con lo que está conectado?
  bool get shouldSwapButtons {
    final chosen = AppSettings.instance.swapButtonDevices;
    if (chosen.isEmpty) return false;
    return outputs.value.any((device) => chosen.contains(device.name));
  }
}
