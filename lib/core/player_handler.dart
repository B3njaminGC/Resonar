import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import 'app_exit.dart';
import 'audio_outputs.dart';

import '../library/favorites_repository.dart';

/// Puente entre el reproductor (just_audio) y el sistema: notificación, panel
/// de medios de Android y pantalla de bloqueo.
///
/// Muestra carátula, título, artista, barra de progreso y los botones
/// ♥ favorita · anterior · reproducir/pausa · siguiente · cerrar.
///
/// El ■ corta la reproducción, guarda la cola y cierra la app (con su
/// notificación).
class PlayerHandler extends BaseAudioHandler with SeekHandler {
  PlayerHandler({
    required AudioPlayer player,
    required Future<void> Function() onNext,
    required Future<void> Function() onPrevious,
    required Future<void> Function() onStop,
    required Future<void> Function() onPlay,
    required String? Function() currentPath,
  }) : _player = player,
       _onNext = onNext,
       _onPrevious = onPrevious,
       _onStop = onStop,
       _onPlay = onPlay,
       _currentPath = currentPath {
    _player.playbackEventStream.listen(
      (_) => _broadcast(),
      onError: (Object _, StackTrace _) {},
    );
    _player.playingStream.listen((_) => _broadcast());
    _player.durationStream.listen(_onDuration);
    // Si se marca/desmarca ♥ (desde la app o desde la notificación), el botón
    // se actualiza solo.
    FavoritesRepository.instance.paths.addListener(_broadcast);
  }

  final AudioPlayer _player;
  final Future<void> Function() _onNext;
  final Future<void> Function() _onPrevious;
  final Future<void> Function() _onStop;
  final Future<void> Function() _onPlay;
  final String? Function() _currentPath;

  static const String _toggleFavorite = 'toggleFavorite';

  /// Publica la canción actual (título, artista, carátula…).
  void setItem(MediaItem item) {
    final duration = _player.duration;
    mediaItem.add(duration == null ? item : item.copyWith(duration: duration));
    _broadcast();
  }

  void clearItem() {
    mediaItem.add(null);
    _broadcast();
  }

  void _onDuration(Duration? duration) {
    final item = mediaItem.value;
    if (item == null || duration == null || item.duration == duration) return;
    mediaItem.add(item.copyWith(duration: duration));
  }

  bool get _isFavorite {
    final path = _currentPath();
    return path != null && FavoritesRepository.instance.isFavorite(path);
  }

  bool _stopping = false;

  void _broadcast() {
    // Mientras se detiene, no se vuelve a publicar nada: si no, los avisos
    // del reproductor reviven la notificación recién cerrada.
    if (_stopping) return;
    final playing = _player.playing;
    final favorite = _isFavorite;
    playbackState.add(
      PlaybackState(
        controls: [
          MediaControl.custom(
            androidIcon: favorite
                ? 'drawable/ic_heart'
                : 'drawable/ic_heart_outline',
            label: favorite ? 'Quitar de favoritas' : 'Añadir a favoritas',
            name: _toggleFavorite,
          ),
          MediaControl.skipToPrevious,
          if (playing) MediaControl.pause else MediaControl.play,
          MediaControl.skipToNext,
          MediaControl.stop,
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
        },
        androidCompactActionIndices: const [1, 2, 3],
        processingState: switch (_player.processingState) {
          ProcessingState.idle => AudioProcessingState.idle,
          ProcessingState.loading => AudioProcessingState.loading,
          ProcessingState.buffering => AudioProcessingState.buffering,
          ProcessingState.ready => AudioProcessingState.ready,
          ProcessingState.completed => AudioProcessingState.completed,
        },
        playing: playing,
        updatePosition: _player.position,
        bufferedPosition: _player.bufferedPosition,
        speed: _player.speed,
        queueIndex: _player.currentIndex,
      ),
    );
  }

  // `_player.play()` termina recién al pausar: no se espera.
  @override
  Future<void> play() async {
    // Pasa por AudioService y no por el reproductor pelado: si la app la
    // resucitó el sistema (un botón del auricular con la app cerrada) la cola
    // puede estar todavía vacía, y ahí hay que retomar la sesión antes de
    // darle play a la nada.
    unawaited(_onPlay());
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  /// Botones del cable o de los auriculares. Algunos modelos mandan
  /// "siguiente" donde debería ir "anterior": se invierten solo con los
  /// dispositivos elegidos en Ajustes (los de la notificación no se tocan).
  @override
  Future<void> click([MediaButton button = MediaButton.media]) async {
    var pressed = button;
    // Se relee la salida en el momento del botonazo: si los auriculares se
    // conectaron con la app abierta, la lista guardada puede estar vieja.
    await AudioOutputs.instance.refresh();
    if (AudioOutputs.instance.shouldSwapButtons) {
      pressed = switch (button) {
        MediaButton.next => MediaButton.previous,
        MediaButton.previous => MediaButton.next,
        MediaButton.media => MediaButton.media,
      };
    }
    switch (pressed) {
      case MediaButton.media:
        if (_player.playing) {
          await pause();
        } else {
          await play();
        }
      case MediaButton.next:
        await skipToNext();
      case MediaButton.previous:
        await skipToPrevious();
    }
  }

  @override
  Future<void> skipToNext() => _onNext();

  @override
  Future<void> skipToPrevious() => _onPrevious();

  /// Botón ■ de la notificación: corta la reproducción, guarda la cola y
  /// cierra la app. La notificación no se puede quitar sin terminar el
  /// proceso (ver [AppExit]).
  @override
  Future<void> stop() async {
    // Tocar el ■ varias veces seguidas no repite el cierre.
    if (_stopping) return;
    _stopping = true;
    try {
      // Con tope de tiempo: si guardar se traba, se cierra igual.
      await _onStop().timeout(const Duration(seconds: 3));
    } catch (error) {
      debugPrint('■: no se pudo guardar todo antes de cerrar: $error');
    } finally {
      mediaItem.add(null);
      playbackState.add(
        PlaybackState(
          processingState: AudioProcessingState.idle,
          playing: false,
        ),
      );
      await super.stop();
      // Y cierra la app pase lo que pase: antes un error al guardar la dejaba
      // abierta, con la notificación puesta.
      await AppExit.close();
      _stopping = false;
    }
  }

  @override
  Future<dynamic> customAction(String name, [Map<String, dynamic>? extras]) async {
    if (name == _toggleFavorite) {
      final path = _currentPath();
      if (path != null) await FavoritesRepository.instance.toggle(path);
      return null;
    }
    return super.customAction(name, extras);
  }
}
