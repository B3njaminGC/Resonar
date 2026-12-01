import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../core/app_settings.dart';
import '../core/audio_service.dart';
import '../core/backup.dart';
import '../core/backup_service.dart';
import '../core/battery_exemption.dart';
import '../theme/accent.dart';
import '../theme/notice.dart';

/// Interruptor de "nivelar volumen entre canciones".
class LevelVolumeTile extends StatefulWidget {
  const LevelVolumeTile({super.key});

  @override
  State<LevelVolumeTile> createState() => _LevelVolumeTileState();
}

class _LevelVolumeTileState extends State<LevelVolumeTile> {
  bool _on = AppSettings.instance.levelVolume;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      secondary: Icon(Icons.graphic_eq, color: context.accent),
      title: const Text('Nivelar volumen entre canciones'),
      subtitle: const Text(
        'Baja las que suenan mucho más fuerte que el resto. Cada canción se '
        'mide la primera vez que suena.',
      ),
      value: _on,
      onChanged: (value) async {
        setState(() => _on = value);
        await AppSettings.instance.setLevelVolume(value);
        AudioService().relevel();
      },
    );
  }
}

/// "Que Android no corte la música": estado y atajo para permitirlo.
class BatteryTile extends StatefulWidget {
  const BatteryTile({super.key});

  @override
  State<BatteryTile> createState() => _BatteryTileState();
}

class _BatteryTileState extends State<BatteryTile>
    with WidgetsBindingObserver {
  bool? _exempt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Al volver del diálogo de Android se vuelve a mirar.
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final exempt = await BatteryExemption.isExempt();
    if (mounted) setState(() => _exempt = exempt);
  }

  @override
  Widget build(BuildContext context) {
    final exempt = _exempt ?? true;
    return ListTile(
      leading: Icon(Icons.battery_charging_full, color: context.accent),
      title: const Text('Que no se corte la música'),
      subtitle: Text(
        exempt
            ? 'Listo: Android no va a dormir la app con la pantalla apagada.'
            : 'Android puede detener la música con la pantalla apagada. '
                  'Tocá para permitirlo.',
      ),
      trailing: exempt
          ? const Icon(Icons.check_circle, color: Colors.green)
          : const Icon(Icons.chevron_right),
      onTap: exempt ? null : BatteryExemption.request,
    );
  }
}

/// Guardar y restaurar una copia de seguridad (listas, favoritas, géneros y
/// ajustes) en un archivo.
class BackupCard extends StatelessWidget {
  const BackupCard({super.key});

  String _fileName() {
    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    return 'resonar-copia-${now.year}-${two(now.month)}-${two(now.day)}.json';
  }

  Future<void> _save(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final data = await BackupService.collect();
      final saved = await FilePicker.saveFile(
        fileName: _fileName(),
        bytes: Uint8List.fromList(utf8.encode(data.toJson())),
        mimeType: 'application/json',
        dialogTitle: 'Guardar copia de seguridad',
      );
      if (saved == null) return; // canceló
      showNoticeOn(messenger, 'Copia guardada: ${data.describe()}.');
    } catch (error) {
      showNoticeOn(messenger, 'No se pudo guardar la copia: $error');
    }
  }

  Future<void> _restore(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final picked = await FilePicker.pickFile(
        dialogTitle: 'Elegí la copia de seguridad (.json)',
      );
      if (picked == null) return; // canceló
      final bytes = await picked.xFile.readAsBytes();
      final data = BackupData.parse(utf8.decode(bytes, allowMalformed: true));
      if (data == null) {
        showNoticeOn(messenger, 'Ese archivo no es una copia de Resonar.');
        return;
      }
      if (!context.mounted) return;
      final ok = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const Text('Restaurar copia'),
          content: Text(
            'La copia tiene ${data.describe()}.\n\n'
            'Las listas con el mismo nombre se reemplazan, las favoritas y '
            'los géneros se suman, y los ajustes se pisan. Las canciones '
            'tienen que estar en las mismas carpetas que en el otro teléfono.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Restaurar'),
            ),
          ],
        ),
      );
      if (ok != true) return;
      await BackupService.restore(data);
      showNoticeOn(
        messenger,
        'Copia restaurada. Cerrá y abrí la app para ver todos los ajustes.',
      );
    } catch (error) {
      showNoticeOn(messenger, 'No se pudo restaurar: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: Icon(Icons.backup_outlined, color: context.accent),
            title: const Text('Guardar copia de seguridad'),
            subtitle: const Text(
              'Tus listas, favoritas, géneros y ajustes, en un archivo.',
            ),
            onTap: () => _save(context),
          ),
          ListTile(
            leading: Icon(Icons.restore, color: context.accent),
            title: const Text('Restaurar copia de seguridad'),
            subtitle: const Text('Elegí un archivo guardado antes.'),
            onTap: () => _restore(context),
          ),
        ],
      ),
    );
  }
}
