import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_settings.dart';

/// Que Android no restrinja la batería de la app: sin esto, en un viaje largo
/// con la pantalla apagada el sistema puede dormir la app y cortar la música.
class BatteryExemption {
  BatteryExemption._();

  static const MethodChannel _channel = MethodChannel('resonar/system');

  /// `true` si la app ya está exenta. Si no se puede saber, `true` (mejor no
  /// molestar con algo que no se puede arreglar).
  static Future<bool> isExempt() async {
    try {
      return await _channel.invokeMethod<bool>('batteryExempt') ?? true;
    } catch (_) {
      return true;
    }
  }

  /// Abre el diálogo de Android para permitirlo.
  static Future<void> request() async {
    try {
      await _channel.invokeMethod<bool>('requestBatteryExemption');
    } catch (_) {}
  }
}

/// Pregunta **una sola vez** si quiere que Android no corte la música.
Future<void> askBatteryExemptionOnce(BuildContext context) async {
  final settings = AppSettings.instance;
  if (settings.batteryPromptShown) return;
  if (await BatteryExemption.isExempt()) {
    await settings.setBatteryPromptShown(true);
    return;
  }
  if (!context.mounted) return;
  await settings.setBatteryPromptShown(true);
  final accepted = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: const Text('Que no se corte la música'),
      content: const Text(
        'Con la pantalla apagada, Android a veces duerme las apps para ahorrar '
        'batería y la música se detiene sola, sobre todo en viajes largos. '
        'Permitilo para que Resonar siga sonando.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog, false),
          child: const Text('Ahora no'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialog, true),
          child: const Text('Permitir'),
        ),
      ],
    ),
  );
  if (accepted == true) await BatteryExemption.request();
}
