import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_settings.dart';
import '../core/widgets/vinyl.dart';
import '../theme/accent.dart';
import 'update_checker.dart';
import 'update_installer.dart';

/// Al abrir la app: si está activado y pasaron unas horas desde la última
/// vez, busca una versión nueva y, si la hay, avisa. Nunca molesta si falla.
Future<void> checkForUpdateOnLaunch(BuildContext context) async {
  final settings = AppSettings.instance;
  if (!settings.checkUpdates) return;
  final now = DateTime.now().millisecondsSinceEpoch;
  // Se mira casi en cada arranque: es una consulta chica y la gracia es
  // enterarse al abrir la app, no seis horas después.
  const minGap = 15 * 60 * 1000;
  final installed = UpdateChecker.installedBuild;
  // Si se acaba de instalar una versión nueva, se mira igual: si no, tras
  // actualizar había que esperar seis horas para enterarse de la siguiente.
  final justUpdated = installed != settings.lastCheckedFromBuild;
  if (!justUpdated && now - settings.lastUpdateCheckMs < minGap) return;
  try {
    final update = await UpdateChecker.instance.check();
    await settings.setLastUpdateCheck(now);
    await settings.setLastCheckedFromBuild(installed);
    // La versión omitida deja de estarlo una vez que quedó vieja.
    if (settings.skippedBuild <= installed) await settings.setSkippedBuild(0);
    if (update == null || update.build == settings.skippedBuild) return;
    if (!context.mounted) return;
    await showUpdateDialog(context, update);
  } catch (_) {
    // Sin internet o GitHub no disponible: se ignora en silencio.
  }
}

/// Aviso de versión nueva con opciones Descargar / Más tarde / Omitir.
Future<void> showUpdateDialog(BuildContext context, UpdateInfo update) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Row(
        children: [
          Icon(Icons.system_update, color: context.accent),
          SizedBox(width: 8),
          Expanded(child: Text('Hay una versión nueva')),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Resonar (build ${update.build}) ya está disponible. '
              'Se descarga desde GitHub y se instala encima de la actual, '
              'sin perder tus listas ni ajustes.',
            ),
            if (update.notes.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text(
                'Novedades',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(update.notes),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () async {
            await AppSettings.instance.setSkippedBuild(update.build);
            if (dialogContext.mounted) Navigator.of(dialogContext).pop();
          },
          child: const Text('Omitir esta'),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Más tarde'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.of(dialogContext).pop();
            showDialog<void>(
              context: context,
              barrierDismissible: false,
              builder: (_) => _DownloadDialog(update: update),
            );
          },
          child: const Text('Descargar'),
        ),
      ],
    ),
  );
}

/// Descarga el APK dentro de la app (con progreso) y abre el instalador.
class _DownloadDialog extends StatefulWidget {
  const _DownloadDialog({required this.update});

  final UpdateInfo update;

  @override
  State<_DownloadDialog> createState() => _DownloadDialogState();
}

class _DownloadDialogState extends State<_DownloadDialog> {
  DownloadProgress? _progress;
  String? _error;
  bool _cancelled = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    setState(() {
      _error = null;
      _progress = null;
      _done = false;
    });
    try {
      final path = await UpdateInstaller.download(
        widget.update.downloadUrl,
        onProgress: (progress) {
          if (mounted && !_cancelled) setState(() => _progress = progress);
        },
        isCancelled: () => _cancelled,
      );
      if (!mounted || _cancelled) return;
      // Un momento para que se vea el tilde antes de abrir el instalador.
      setState(() => _done = true);
      await Future<void>.delayed(const Duration(milliseconds: 900));
      if (!mounted || _cancelled) return;
      final problem = await UpdateInstaller.install(path);
      if (!mounted || _cancelled) return;
      if (problem != null) {
        setState(() => _error = problem);
        return;
      }
      Navigator.of(context).pop();
    } catch (error) {
      debugPrint('Falló la descarga de la actualización: $error');
      if (!mounted || _cancelled) return;
      setState(
        () => _error = error is SocketException
            ? '${error.message} Revisá tu conexión y probá de nuevo.'
            : 'No se pudo descargar: $error',
      );
    }
  }

  Future<void> _openInBrowser() async {
    Navigator.of(context).pop();
    await launchUrl(
      Uri.parse(widget.update.pageUrl),
      mode: LaunchMode.externalApplication,
    );
  }

  @override
  void dispose() {
    // También si se sale con el botón "atrás".
    _cancelled = true;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    final progress = _progress;
    final accent = vinylAccent(context.accent);
    final fraction = _done ? 1.0 : progress?.fraction;
    final status = error != null
        ? 'No se pudo instalar'
        : _done
        ? '¡Listo! Abriendo el instalador…'
        : progress == null
        ? 'Conectando con GitHub…'
        : 'Descargando Resonar…';
    const soft = TextStyle(color: Colors.white70, fontSize: 16);
    return Dialog.fullscreen(
      backgroundColor: vinylBackground,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  VinylProgress(
                    value: fraction ?? 0,
                    done: _done,
                    accent: accent,
                    size: math.min(box.maxWidth - 48, box.maxHeight * 0.5),
                  ),
                  const SizedBox(height: 16),
                  if (error == null && fraction != null)
                    Text(
                      '${(fraction * 100).floor()} %',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 48,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  const SizedBox(height: 4),
                  Text(status, style: soft, textAlign: TextAlign.center),
                  const SizedBox(height: 6),
                  if (error != null)
                    Text(
                      error,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white60),
                    )
                  else if (progress != null)
                    Text(
                      '$progress',
                      style: const TextStyle(color: Colors.white54),
                    ),
                  const SizedBox(height: 24),
                  if (error != null) ...[
                    FilledButton(
                      onPressed: _start,
                      child: const Text('Reintentar'),
                    ),
                    TextButton(
                      onPressed: _openInBrowser,
                      style: TextButton.styleFrom(foregroundColor: accent),
                      child: const Text('Abrir en el navegador'),
                    ),
                  ],
                  if (!_done)
                    TextButton(
                      onPressed: () {
                        _cancelled = true;
                        Navigator.of(context).pop();
                      },
                      style: TextButton.styleFrom(foregroundColor: accent),
                      child: Text(error == null ? 'Cancelar' : 'Cerrar'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
