import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:audio_service/audio_service.dart' as media;
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';

import '../library/track_index.dart';
import '../theme/app_theme.dart';
import 'app_settings.dart';
import 'audio_log.dart';
import 'loudness.dart';
import 'artwork_cache.dart';
import 'equalizer.dart';
import 'player_handler.dart';
import 'queue_edit.dart';
import 'queue_store.dart';
import 'shuffle_order.dart';

/// Canal con el código nativo de Android para las cosas de audio que Flutter
/// no puede hacer solo: subir el volumen, abrir el ecualizador del sistema y
/// preguntar si hay una llamada en curso.
const MethodChannel _audioChannel = MethodChannel('resonar/audio');

/// Si esta lectura parece un reproductor trabado al final de la pista.
///
/// Existe porque hay archivos (sobre todo bajados) que se clavan en el último
/// segundo en vez de terminar, y la cola se quedaba muda. Pero saltar de más
/// es peor que no saltar: cortaría una canción que estaba sonando bien. Por
/// eso pide que se cumpla todo a la vez, y aun así el vigilante espera dos
/// lecturas seguidas antes de hacer nada.
///
/// En particular, si el reproductor está cargando ([ProcessingState.buffering]
/// y compañía) que la posición no avance es normal y no cuenta como trabado.
bool looksStuckAtEnd({
  required bool playing,
  required ProcessingState state,
  required Duration? duration,
  required Duration position,
  required Duration lastPosition,
}) {
  if (!playing || state != ProcessingState.ready) return false;
  if (duration == null || duration <= Duration.zero) return false;
  final moved =
      (position - lastPosition).abs() > const Duration(milliseconds: 400);
  if (moved) return false;
  return duration - position <= const Duration(seconds: 2);
}

/// Volumen (0 a 1) que queda al bajar [percent] por ciento: 15 de bajada son
/// 0,85 de volumen, y 75 de bajada son 0,25. Ojo: el porcentaje es cuánto se
/// **baja**, no el volumen que queda.
double duckFactorFor(int percent) => 1.0 - percent.clamp(0, 100) / 100;

/// Si una interrupción terminó **antes** de que se tocara el volumen.
///
/// No alcanza con mirar si la espera de [AudioService._duckAfter] sigue
/// pendiente. Una app de video pide el audio varias veces seguidas (al pasar
/// de un video a otro, por ejemplo): la música ya está agachada por la primera
/// vez, la segunda arma una espera nueva y, si termina enseguida, se la
/// tomaba por un sonido corto y no se devolvía el volumen. La música quedaba
/// reproduciéndose al 15 % para siempre. Si el volumen ya estaba abajo (o
/// bajando) hay que devolverlo igual.
bool endedBeforeDucking({
  required bool delayPending,
  required double duckFactor,
  required bool ramping,
}) => delayPending && duckFactor >= 1.0 && !ramping;

/// Hasta cuánto puede durar una pausa por interrupción (una llamada) para que
/// la música arranque sola al terminar. Pasado esto, la persona ya se fue a
/// otra cosa y que suene de golpe sería una sorpresa: queda en pausa.
const Duration resumeAfterInterruptionWithin = Duration(minutes: 2);

bool shouldResumeAfterInterruption(Duration? lasted) =>
    lasted == null || lasted <= resumeAfterInterruptionWithin;

/// Hasta cuánto puede durar la grabación de otra app (un audio de mensajería)
/// para que la música arranque sola al terminar. Un audio largo dura minutos;
/// pasada esta marca la persona seguramente se fue a otra cosa.
const Duration resumeAfterRecordingWithin = Duration(minutes: 10);

/// Si la música, pausada porque otra app grababa con el micrófono, tiene que
/// seguir sola cuando la grabación terminó tras [lasted].
bool shouldResumeAfterRecording(Duration? lasted) =>
    lasted == null || lasted <= resumeAfterRecordingWithin;

/// Dónde va la próxima canción puesta "a continuación".
///
/// Si se ponen varias seguidas, cada una va **después de la anterior** y no
/// delante: quedan en el orden en que se eligieron. [anchor] es la pista
/// actual la última vez que se puso una, y [ahead] cuántas de las puestas
/// entonces siguen por delante de la actual (si ya se pasó a alguna, ya no).
/// Si la cola cambió de otra forma (se pasó de largo, se reordenó), se
/// empieza de cero y va justo después de la actual.
({int index, int ahead}) playNextSlot({
  required int current,
  required int anchor,
  required int ahead,
  required int length,
}) {
  var pending = 0;
  if (anchor >= 0) {
    final moved = current - anchor;
    if (moved >= 0 && moved <= ahead) pending = ahead - moved;
  }
  final index = current + 1 + pending;
  return (index: index > length ? length : index, ahead: pending + 1);
}

/// Convierte el modo de bucle guardado en Ajustes al del reproductor.
///
/// Se guarda con `LoopMode.name`, así que los nombres tienen que coincidir:
/// un cambio en el paquete dejaría el bucle siempre apagado sin avisar.
LoopMode loopModeFromName(String? name) => switch (name) {
  'all' => LoopMode.all,
  'one' => LoopMode.one,
  _ => LoopMode.off,
};

/// Reproductor de música local (solo archivos del dispositivo).
///
/// Es un singleton: todas las pantallas comparten cola, estado y notifiers.
class AudioService {
  static final AudioService _instance = AudioService._internal();

  factory AudioService() => _instance;

  AudioService._internal() {
    _player.currentIndexStream.listen(_onIndexChanged);
    _player.playbackEventStream.listen((event) {
      if (event.processingState == ProcessingState.ready) {
        _consecutiveErrors = 0;
      }
    }, onError: (Object error, StackTrace _) => _onPlayerError(error));
    _player.playingStream.listen((playing) {
      if (!playing) _persistPosition();
    });
    // Mientras suena, la posición se guarda cada tanto para retomarla al reabrir.
    Timer.periodic(const Duration(seconds: 5), (_) {
      if (_player.playing) _persistPosition();
    });
    unawaited(_configureAudioSession());
  }

  static const int _artworkWindowBefore = 2;
  static const int _artworkWindowAfter = 12;
  static const int _maxConsecutiveErrors = 3;

  // El ecualizador se engancha al crear el reproductor: no se puede añadir
  // después.
  // `handleInterruptions: false`: las interrupciones las maneja
  // `_onInterruption` y no just_audio, que para un sonido corto no hace nada y
  // deja que el volumen lo decida el sistema. Activar la sesión de audio
  // (pedir el foco al reproducir) lo sigue haciendo just_audio, que es otra
  // opción distinta y queda encendida.
  final AudioPlayer _player = AudioPlayer(
    handleInterruptions: false,
    audioPipeline: EqualizerController.instance.buildPipeline(),
  );
  final List<File> _queue = [];
  ConcatenatingAudioSource? _source;
  int _currentIndex = 0;
  int _queueId = 0;
  int _consecutiveErrors = 0;

  // Los vigilantes se arrancan una sola vez: engancharlos dos veces dejaría
  // dos temporizadores y dos oyentes compitiendo sobre el mismo reproductor.
  bool _watchdogStarted = false;
  bool _volumeWatchStarted = false;
  bool _pauseWhenHeadphonesDisconnected = true;
  StreamSubscription<void>? _becomingNoisySubscription;
  Timer? _sleepTimer;
  PlayerHandler? _handler;

  AudioPlayer get player => _player;
  int get currentIndex => _currentIndex;
  List<File> get playlistFiles => List.unmodifiable(_queue);

  File? get currentFile =>
      _currentIndex >= 0 && _currentIndex < _queue.length
      ? _queue[_currentIndex]
      : null;

  /// Cola actual (para la pantalla "Cola").
  final ValueNotifier<List<File>> queueNotifier = ValueNotifier<List<File>>(
    <File>[],
  );
  /// Ruta del archivo que suena (distingue pistas con el mismo título).
  final ValueNotifier<String?> currentPathNotifier = ValueNotifier<String?>(
    null,
  );
  final ValueNotifier<String?> titleNotifier = ValueNotifier<String?>(null);
  final ValueNotifier<String?> artistNotifier = ValueNotifier<String?>(null);
  final ValueNotifier<String?> albumNotifier = ValueNotifier<String?>(null);
  final ValueNotifier<Uint8List?> artworkBytesNotifier =
      ValueNotifier<Uint8List?>(null);
  final ValueNotifier<String?> playbackErrorNotifier = ValueNotifier<String?>(
    null,
  );
  final ValueNotifier<bool> shuffleNotifier = ValueNotifier<bool>(false);

  /// Orden de la cola antes de mezclar, para poder volver a él.
  List<File>? _orderBeforeShuffle;

  /// Deja guardado el aleatorio y el orden original, para que al volver a
  /// entrar quede como estaba.
  Future<void> _persistShuffle() async {
    final settings = AppSettings.instance;
    await settings.setShuffleOn(shuffleNotifier.value);
    await settings.setQueueBeforeShuffle([
      for (final file in _orderBeforeShuffle ?? const <File>[]) file.path,
    ]);
  }
  final ValueNotifier<LoopMode> loopNotifier = ValueNotifier<LoopMode>(
    LoopMode.off,
  );
  final ValueNotifier<double> speedNotifier = ValueNotifier<double>(1.0);

  /// Hora a la que el temporizador de apagado pausará la música (`null` = off).
  final ValueNotifier<DateTime?> sleepEndsAtNotifier =
      ValueNotifier<DateTime?>(null);

  bool get pauseWhenHeadphonesDisconnected => _pauseWhenHeadphonesDisconnected;

  Future<void> setPauseWhenHeadphonesDisconnected(bool enabled) async {
    _pauseWhenHeadphonesDisconnected = enabled;
  }

  /// Activa la notificación de reproducción y los controles del sistema
  /// (panel de medios, pantalla de bloqueo). Llamar una vez al iniciar.
  Future<void> initNotification() async {
    final handler = await media.AudioService.init<PlayerHandler>(
      builder: () => PlayerHandler(
        player: _player,
        onNext: playNext,
        onPrevious: playPrevious,
        // El ■ cierra la app, pero la cola queda como estaba para retomarla.
        onStop: stopAndKeep,
        onPlay: resume,
        currentPath: () => currentFile?.path,
      ),
      config: media.AudioServiceConfig(
        // Canal nuevo: no hereda ajustes viejos (silenciado, etc.).
        androidNotificationChannelId: 'resonar.reproduccion',
        androidNotificationChannelName: 'Reproducción de música',
        androidNotificationChannelDescription:
            'Controles de la canción que está sonando',
        androidNotificationIcon: 'drawable/ic_notification',
        // La notificación queda aunque pauses; se cierra con la ✕.
        androidNotificationOngoing: false,
        androidStopForegroundOnPause: false,
        notificationColor: AppTheme.primaryOrange,
        artDownscaleWidth: 256,
        artDownscaleHeight: 256,
      ),
    );
    _handler = handler;
    final file = currentFile;
    if (file != null) handler.setItem(_itemFor(file));
  }

  StreamSubscription<AudioInterruptionEvent>? _interruptionSubscription;

  /// Cuánto se agacha el volumen mientras otra app hace un sonido corto.
  double _duckFactor = 1.0;

  /// Último volumen que se le pasó al reproductor.
  double _lastVolume = 1.0;

  /// Ganancia de la canción que suena, para nivelar el volumen entre
  /// canciones (1.0 = sin tocar). Se multiplica con el agachado.
  double _trackGain = 1.0;
  Timer? _gainRamp;
  String? _levelingPath;

  /// `true` si la pausa actual la pidió una interrupción y no la persona.
  bool _pausedByInterruption = false;

  Timer? _duckTimer;
  Timer? _duckRamp;
  Timer? _duckDelay;

  /// Cuándo empezó la interrupción en curso, para medir cuánto duró.
  DateTime? _interruptionStarted;

  /// Lo que se espera antes de bajar el volumen.
  ///
  /// Un sonido de sistema corto (el tic de enviar un mensaje) pide el audio y
  /// lo devuelve en un instante. Bajar y subir por eso se oye peor que no
  /// hacer nada, porque el tropezón llega cuando el sonido ya terminó. Con
  /// esta espera, cualquier cosa más corta que esto pasa sin que la música se
  /// mueva; una notificación de verdad dura bastante más.
  static const Duration _duckAfter = Duration(milliseconds: 400);

  /// El volumen al que queda la música mientras suena una notificación.
  ///
  /// Fijo y no configurable a propósito: es un detalle que tiene una sola
  /// respuesta razonable, y nadie quiere entrar a Ajustes a elegir un
  /// porcentaje. Lo justo para que la notificación se destaque sin que la
  /// canción desaparezca.
  static final double _duckedFactor = duckFactorFor(15);

  /// Pasado este tiempo, la interrupción ya no es una notificación: es un
  /// video, un audio largo u otra app de música.
  ///
  /// Con la bajada suave (que es para una notificación) el video y la canción
  /// se oían a la par, porque la canción seguía al 85 %. En el registro de un
  /// teléfono real, un video con sonido fue una interrupción de 70 segundos y
  /// la música casi no se movió. Si dura tanto, la música baja bastante más y
  /// el video se impone, pero se sigue oyendo de fondo.
  static const Duration _deepenAfter = Duration(seconds: 5);
  static final double _deepDuckedFactor = duckFactorFor(75);

  /// Cuánto se espera para devolver el volumen cuando termina una
  /// interrupción. Las apps de video piden el audio y lo sueltan en cada video
  /// (un registro mostró pausas de 0,2 s entre uno y otro): sin esta espera la
  /// música subía y bajaba a cada video.
  static const Duration _restoreAfter = Duration(milliseconds: 1200);

  /// Para que varias canciones puestas "a continuación" queden en orden
  /// (ver [playNextSlot]).
  int _playNextAnchor = -1;
  int _playNextAhead = 0;

  /// La música se pausó porque otra app empezó a grabar con el micrófono (por
  /// ejemplo, un audio de mensajería). Mientras sea `true`, al terminar la
  /// grabación la música sigue sola.
  bool _pausedByRecording = false;
  DateTime? _recordingStarted;
  Timer? _recordingDelay;

  /// Lo que se espera antes de pausar por una grabación: filtra los
  /// destellos del sistema que no son una persona grabando.
  static const Duration _recordingGrace = Duration(milliseconds: 300);

  /// Y lo que se espera para seguir cuando termina, para que no pise el
  /// sonidito de "enviado" de la otra app.
  static const Duration _recordingResumeDelay = Duration(milliseconds: 800);

  /// `true` mientras la música está agachada por una interrupción.
  bool _ducking = false;
  Timer? _deepenTimer;
  Timer? _restoreDelay;

  /// Pregunta cada tanto si apareció una llamada mientras hay una
  /// interrupción en curso.
  Timer? _callWatch;

  /// Cuándo pausó la persona por última vez, y cuándo arrancó solo el
  /// reproductor al conectarse una salida.
  DateTime _lastManualPause = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime _lastAutoPlay = DateTime.fromMillisecondsSinceEpoch(0);

  /// Lo máximo que la música puede quedar baja esperando el fin de una
  /// interrupción.
  ///
  /// Red de seguridad, no el mecanismo normal: el volumen vuelve cuando
  /// Android avisa que terminó. Pero si ese aviso no llegara nunca, la música
  /// quedaría baja para siempre, así que pasado este tiempo se vuelve igual.
  ///
  /// Antes eran seis segundos, pensando solo en notificaciones, y fue un error:
  /// un video con sonido es una sola interrupción de medio minuto o más, y a
  /// los seis segundos la canción volvía a todo volumen por encima del video
  /// (el registro mostraba el aviso de fin 45 segundos después). Android sí
  /// avisa el fin; este tope solo existe para el caso raro en que no.
  static const Duration _maxDuckDuration = Duration(minutes: 10);

  /// Baja o sube el volumen de a poco en vez de un salto.
  ///
  /// Lo que molesta de una notificación no es cuánto baja sino **el escalón**:
  /// un corte seco se oye como un pozo en la ruta, y la misma bajada hecha en
  /// un cuarto de segundo casi no se nota. Vuelve más lento de lo que baja,
  /// que es como suena natural.
  void _rampDuckTo(double target) {
    _duckRamp?.cancel();
    const step = Duration(milliseconds: 25);
    final over = target < _duckFactor
        ? const Duration(milliseconds: 250) // bajar
        : const Duration(milliseconds: 450); // volver
    final steps = (over.inMilliseconds / step.inMilliseconds).round();
    final from = _duckFactor;
    var done = 0;
    _duckRamp = Timer.periodic(step, (timer) {
      done++;
      final progress = (done / steps).clamp(0.0, 1.0);
      _duckFactor = from + (target - from) * progress;
      unawaited(_applyVolume(force: true));
      if (progress >= 1.0) {
        timer.cancel();
        _duckRamp = null;
      }
    });
  }

  /// Pone el volumen del reproductor.
  ///
  /// Lo único que lo mueve es el agachado por notificaciones. Antes también
  /// entraba el fundido entre canciones, que se recalculaba cada 120 ms a
  /// partir de la posición; se quitó porque si ese cálculo quedaba clavado en
  /// un valor bajo la música seguía corriendo sin que se oyera nada.
  Future<void> _applyVolume({bool force = false}) async {
    final target = (_duckFactor * _trackGain).clamp(0.0, 1.0);
    // Volver exactamente a 1.0 importa: con el umbral solo, quedaría en 0,99.
    final snapBack = target == 1.0 && _lastVolume != 1.0;
    // Durante una rampa los pasos son chicos a propósito y el umbral los
    // comería, así que ahí se aplica siempre.
    if (!force && !snapBack && (target - _lastVolume).abs() <= 0.02) return;
    final before = _lastVolume;
    _lastVolume = target;
    try {
      await _player.setVolume(target);
      if ((target - before).abs() > 0.05) {
        AudioLog.add(
          'volumen ${(before * 100).round()}% → ${(target * 100).round()}%',
        );
      }
    } catch (error) {
      debugPrint('No se pudo ajustar el volumen: $error');
    }
  }

  /// Empieza a sonar al conectar unos auriculares o un parlante.
  ///
  /// Si no hay nada en la cola intenta retomar la última sesión, porque el
  /// caso típico es salir de casa: te ponés los auriculares y querés que suene
  /// lo último que escuchabas, sin tener que abrir la app y elegir.
  Future<void> onOutputConnected(String name) async {
    if (!AppSettings.instance.playOnHeadphoneConnect) return;
    if (_player.playing) return;
    final now = DateTime.now();
    // Si acabás de pausar a mano, mandás vos. La lista de salidas se relee en
    // cada botón y al volver a la app, así que un parpadeo del bluetooth
    // podría leerse como "se conectó algo" justo después de que pausaste: sin
    // esto, la música te arrancaría sola y parecería que la app hace lo que
    // quiere.
    if (now.difference(_lastManualPause) < const Duration(seconds: 60)) return;
    // Y no dos veces seguidas por el mismo parpadeo.
    if (now.difference(_lastAutoPlay) < const Duration(seconds: 30)) return;
    _lastAutoPlay = now;
    if (_queue.isEmpty) {
      await restoreLastSession();
      if (_queue.isEmpty) return; // no hay nada que retomar
    }
    // Queda escrito para el *Diagnóstico de audio*: si la música arranca sola,
    // ahí se ve por qué.
    AudioLog.add('arranca sola: se conectó "$name"');
    await _startPlayback();
  }

  /// Devuelve la música a su volumen y deja todo listo para la próxima
  /// interrupción.
  void _restoreVolume() {
    _restoreDelay?.cancel();
    _restoreDelay = null;
    _deepenTimer?.cancel();
    _deepenTimer = null;
    _duckTimer?.cancel();
    _duckTimer = null;
    if (_duckFactor < 1.0) {
      AudioLog.add(
        'vuelve el volumen (estaba al ${(_duckFactor * 100).round()} %)',
      );
    }
    _ducking = false;
    _rampDuckTo(1.0);
  }

  /// Qué hacer cuando otra app pide el audio.
  ///
  /// La teoría dice que Android avisa distinto según el caso: `duck` para un
  /// sonido corto (una notificación) y `pause` para una interrupción de verdad
  /// (una llamada). En la práctica no: hay teléfonos que mandan `pause`
  /// también para las notificaciones, y se comprobó con el registro de
  /// *Diagnóstico de audio* (una notificación llegó como `pause` y duró 3,3
  /// segundos). Confiar en el tipo de evento dejaba la música muda en cada
  /// notificación, y además volvía inútil el ajuste de cuánto bajar, porque
  /// ese camino nunca se usaba.
  ///
  /// Así que el tipo de evento ya no decide si se pausa. Siempre se empieza
  /// bajando el volumen, y se pausa solo si [_isCallActive] confirma que hay
  /// una llamada, cosa que se sigue preguntando mientras la interrupción dure
  /// (podés atender dos segundos más tarde). Una notificación entonces es un
  /// bajón de volumen; una llamada, una pausa.
  ///
  /// `unknown` es la excepción: en Android es la pérdida definitiva del foco
  /// (otra app se queda con el audio) y ahí se pausa sin vueltas.
  void _onInterruption(AudioInterruptionEvent event) {
    if (!event.begin) {
      final lasted = _interruptionStarted == null
          ? null
          : DateTime.now().difference(_interruptionStarted!);
      _interruptionStarted = null;
      AudioLog.add(
        'interrupción TERMINA · tipo ${event.type.name}'
        '${lasted == null ? '' : ' · duró ${lasted.inMilliseconds} ms'}',
      );
      final wasIgnored = endedBeforeDucking(
        delayPending: _duckDelay?.isActive ?? false,
        duckFactor: _duckFactor,
        ramping: _duckRamp?.isActive ?? false,
      );
      _duckDelay?.cancel();
      _duckDelay = null;
      _callWatch?.cancel();
      _callWatch = null;
      if (wasIgnored) {
        // Terminó antes de que hubiéramos tocado el volumen: no se tocó nada
        // y no hay nada que devolver.
        AudioLog.add('sonido corto: no se bajó el volumen');
        return;
      }
      if (_ducking && !_pausedByInterruption) {
        // No se sube enseguida: si arranca otro video pegado a este, la
        // música seguiría agachada sin ir y venir.
        _restoreDelay?.cancel();
        _restoreDelay = Timer(_restoreAfter, _restoreVolume);
      } else {
        _restoreVolume();
      }
      if (_pausedByInterruption) {
        _pausedByInterruption = false;
        if (shouldResumeAfterInterruption(lasted)) {
          AudioLog.add('sigue la música: terminó la interrupción');
          unawaited(_startPlayback());
        } else {
          AudioLog.add(
            'no se retoma sola: la interrupción duró '
            '${lasted!.inMinutes} min',
          );
        }
      }
      return;
    }

    _interruptionStarted = DateTime.now();
    AudioLog.add('interrupción EMPIEZA · tipo ${event.type.name}');

    if (event.type == AudioInterruptionType.unknown) {
      if (_player.playing) {
        _pausedByInterruption = false; // pérdida definitiva: no se reanuda
        AudioLog.add('pausa: otra app se quedó con el audio');
        unawaited(_player.pause());
      }
      return;
    }

    // Todavía no se toca el volumen. Los sonidos muy cortos —el tic de enviar
    // un mensaje, por ejemplo— empiezan y terminan en menos de lo que tarda
    // una bajada, así que bajar y subir enseguida se oye como un tropezón por
    // algo que ya pasó. Si la interrupción no sigue viva cuando venza esta
    // espera, no se bajó nada y no hubo nada que notar.
    // Pegada a la anterior (varios videos seguidos): la música sigue agachada,
    // no hay que esperar de nuevo ni haber vuelto a subir.
    _restoreDelay?.cancel();
    _restoreDelay = null;
    if (!_ducking) {
      _duckDelay?.cancel();
      _duckDelay = Timer(_duckAfter, () {
        _duckDelay = null;
        _ducking = true;
        _rampDuckTo(_duckedFactor);
        _deepenTimer?.cancel();
        _deepenTimer = Timer(_deepenAfter, () {
          AudioLog.add('interrupción larga: la música baja más');
          _rampDuckTo(_deepDuckedFactor);
        });
        _duckTimer?.cancel();
        _duckTimer = Timer(_maxDuckDuration, () {
          AudioLog.add('no llegó el fin de la interrupción: vuelve el volumen');
          _restoreVolume();
        });
      });
    }

    // La llamada no espera: se pregunta desde el primer momento.
    _watchForCall();
  }

  /// Pregunta si hay una llamada, ahora y durante los próximos segundos.
  ///
  /// Se pregunta varias veces porque el modo del teléfono no cambia en el
  /// mismo instante en que se pierde el foco: entre que el evento llega y que
  /// Android se pone en modo llamada pasan unas décimas, y si atendés más
  /// tarde, más todavía.
  void _watchForCall() {
    _callWatch?.cancel();
    var checks = 0;
    Future<void> check() async {
      if (!await _isCallActive()) return;
      _callWatch?.cancel();
      _callWatch = null;
      _duckDelay?.cancel();
      _duckDelay = null;
      if (!_player.playing) return;
      _pausedByInterruption = true;
      AudioLog.add('pausa: hay una llamada');
      await _player.pause();
    }

    unawaited(check());
    _callWatch = Timer.periodic(const Duration(milliseconds: 500), (timer) {
      if (++checks > 20) {
        // Diez segundos sin llamada: era un sonido corto raro y largo. Queda
        // con el volumen bajo hasta que la interrupción termine.
        timer.cancel();
        _callWatch = null;
        return;
      }
      unawaited(check());
    });
  }

  /// Si el teléfono está en modo llamada (sonando, hablando o en una
  /// videollamada).
  Future<bool> _isCallActive() async {
    if (!Platform.isAndroid) return false;
    try {
      return await _audioChannel.invokeMethod<bool>('isCallActive') ?? false;
    } catch (error) {
      debugPrint('No se pudo consultar el modo de audio: $error');
      return false;
    }
  }


  Duration _lastWatchPosition = Duration.zero;
  int _stuckTicks = 0;

  /// Vigila el final de cada canción. Si el reproductor se queda clavado en el
  /// último segundo (pasa con archivos cuya duración está mal escrita, típico
  /// de descargas) pasa solo a la siguiente en vez de quedarse mudo.
  void startEndWatchdog() {
    if (_watchdogStarted) return;
    _watchdogStarted = true;
    _player.processingStateStream.listen((state) {
      if (state == ProcessingState.completed) unawaited(_onQueueFinished());
    });
    Timer.periodic(const Duration(seconds: 2), (_) {
      final position = _player.position;
      final previous = _lastWatchPosition;
      _lastWatchPosition = position;
      if (!looksStuckAtEnd(
        playing: _player.playing,
        state: _player.processingState,
        duration: _player.duration,
        position: position,
        lastPosition: previous,
      )) {
        _stuckTicks = 0;
        return;
      }
      _stuckTicks++;
      if (_stuckTicks < 2) return; // ~4 s sin avanzar al final
      _stuckTicks = 0;
      AudioLog.add('se salta: la pista parece trabada al final');
      debugPrint('El reproductor se trabó al final: paso a la siguiente.');
      unawaited(_recoverFromStall());
    });
  }

  Future<void> _recoverFromStall() async {
    if (_player.hasNext) {
      try {
        await _player.seekToNext();
        await _startPlayback();
        return;
      } catch (error) {
        debugPrint('No se pudo saltar tras trabarse: $error');
      }
    }
    await _onQueueFinished();
  }

  /// Se terminó la cola. Con aleatorio puesto la baraja de nuevo y sigue;
  /// si no, vuelve al principio y queda en pausa (y no clavado en el final).
  Future<void> _onQueueFinished() async {
    try {
      if (shuffleNotifier.value && _queue.length > 1) {
        // Vuelta completa: recién acá se baraja de nuevo, y sin arrancar con
        // la que acaba de terminar.
        await _loadPlaylist(
          shuffledAfterEnd(
            _queue,
            _queue[_currentIndex.clamp(0, _queue.length - 1)],
            math.Random(),
          ),
          0,
        );
        return;
      }
      await _player.pause();
      await _player.seek(Duration.zero, index: 0);
    } catch (error) {
      debugPrint('No se pudo cerrar la cola: $error');
    }
  }

  Future<void> _configureAudioSession() async {
    try {
      final session = await AudioSession.instance;
      // Lo que importa acá es `androidWillPauseWhenDucked`, y va en **true**
      // por un motivo que no es obvio. Según la documentación de Android, en
      // false el sistema baja el volumen por su cuenta y *no le avisa a la
      // app*: el descuento lo elige el teléfono y puede dejar la música
      // inaudible, sin que haya nada que podamos hacer. En true se desactiva
      // ese automatismo y Android nos avisa, así que el volumen durante una
      // notificación lo decidimos nosotros (ver `_duckedFactor`).
      //
      // El precio es que hay que manejar las interrupciones a mano, incluidas
      // las de verdad (una llamada): eso lo hace `_onInterruption`.
      await session.configure(
        const AudioSessionConfiguration(
          avAudioSessionCategory: AVAudioSessionCategory.playback,
          avAudioSessionMode: AVAudioSessionMode.defaultMode,
          avAudioSessionRouteSharingPolicy:
              AVAudioSessionRouteSharingPolicy.defaultPolicy,
          avAudioSessionSetActiveOptions: AVAudioSessionSetActiveOptions.none,
          androidAudioAttributes: AndroidAudioAttributes(
            contentType: AndroidAudioContentType.music,
            flags: AndroidAudioFlags.none,
            usage: AndroidAudioUsage.media,
          ),
          androidAudioFocusGainType: AndroidAudioFocusGainType.gain,
          androidWillPauseWhenDucked: true,
        ),
      );
      await _interruptionSubscription?.cancel();
      _interruptionSubscription = session.interruptionEventStream.listen(
        _onInterruption,
      );
      await _becomingNoisySubscription?.cancel();
      _becomingNoisySubscription = session.becomingNoisyEventStream.listen((_) {
        AudioLog.add('se desconectó la salida de audio');
        if (_pauseWhenHeadphonesDisconnected && _player.playing) {
          AudioLog.add('pausa por desconexión');
          unawaited(_player.pause());
        }
      });
    } catch (error) {
      debugPrint('No se pudo configurar la sesión de audio: $error');
      playbackErrorNotifier.value =
          'No se pudo configurar la sesión de audio: $error';
    }
  }

  // ---------------------------------------------------------------- pista

  media.MediaItem _itemFor(File file) {
    final info = TrackIndex.instance.infoFor(file.path);
    return media.MediaItem(
      id: file.path,
      title: info?.title ?? titleFromPath(file.path),
      artist: info?.artistLabel ?? unknownArtistLabel,
      album: info?.album,
      artUri: ArtworkCache.uriFor(file.path),
    );
  }

  AudioSource _sourceFor(File file) =>
      AudioSource.uri(file.uri, tag: _itemFor(file));

  void _onIndexChanged(int? index) {
    if (index == null || index < 0 || index >= _queue.length) return;
    _currentIndex = index;
    AudioLog.add(
      'suena el ${index + 1} de ${_queue.length}: '
      '${_queue[index].uri.pathSegments.last}',
    );
    _publishCurrent();
    unawaited(_levelCurrentTrack());
    if (shouldReshuffleOnLast(
      shuffle: shuffleNotifier.value,
      loopAll: loopNotifier.value == LoopMode.all,
      length: _queue.length,
      index: index,
    )) {
      unawaited(_reshuffleForNextLap());
    }
    final settings = AppSettings.instance;
    if (index != settings.lastIndex) {
      unawaited(settings.saveSession(index: index, positionMs: 0));
    }
  }

  bool _reshuffling = false;

  /// Empezó la última canción con aleatorio y repetir cola: se vuelve a
  /// mezclar para que la vuelta siguiente no sea igual. La que suena pasa a
  /// ser la primera y el resto se mezcla (sin cortar el audio, ver
  /// [_reorderInPlace]).
  Future<void> _reshuffleForNextLap() async {
    if (_reshuffling) return;
    _reshuffling = true;
    try {
      final next = reshuffledFrom(_queue, _currentIndex, math.Random());
      if (await _reorderInPlace(next, 0)) {
        AudioLog.add('aleatorio: nueva vuelta, mezcla de nuevo');
      }
    } finally {
      _reshuffling = false;
    }
  }

  // ---------------------------------------------- nivelar el volumen

  /// Vuelve a calcular la ganancia (por ejemplo, al prender o apagar el ajuste).
  void relevel() => unawaited(_levelCurrentTrack());

  /// Nivela el volumen de la canción que suena: si es mucho más fuerte que lo
  /// normal, la baja. La sonoridad se mide la primera vez (unos instantes) y
  /// queda guardada; también se mide la siguiente para que ya esté lista.
  Future<void> _levelCurrentTrack() async {
    final file = currentFile;
    if (file == null) return;
    _levelingPath = file.path;
    if (!AppSettings.instance.levelVolume) {
      _glideGain(1.0);
      return;
    }
    final store = LoudnessStore.instance;
    final db = await store.loudnessOf(file);
    if (_levelingPath != file.path) return; // ya cambió de canción
    final gain = db == null ? 1.0 : gainForLoudness(db);
    if ((gain - _trackGain).abs() > 0.03) {
      AudioLog.add(
        db == null
            ? 'nivelar: no se pudo medir, sin cambios'
            : 'nivelar: ${db.toStringAsFixed(1)} dB → volumen '
                  '${(gain * 100).round()}%',
      );
    }
    _glideGain(gain);
    final next = _currentIndex + 1;
    if (next < _queue.length) unawaited(store.loudnessOf(_queue[next]));
  }

  /// Lleva la ganancia a [target] de a poco, para que el cambio no se note.
  void _glideGain(double target) {
    _gainRamp?.cancel();
    final from = _trackGain;
    if ((target - from).abs() < 0.01) {
      _trackGain = target;
      return;
    }
    const steps = 10;
    var step = 0;
    _gainRamp = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      step++;
      if (step >= steps) {
        timer.cancel();
        _trackGain = target;
      } else {
        _trackGain = from + (target - from) * step / steps;
      }
      unawaited(_applyVolume(force: true));
    });
  }

  // ------------------------------------------------------------ sesión

  void _persistPosition() {
    if (_queue.isEmpty) return;
    unawaited(
      AppSettings.instance.saveSession(
        positionMs: _player.position.inMilliseconds,
      ),
    );
  }

  void _persistQueue({bool resetPosition = false}) {
    unawaited(
      AppSettings.instance.saveSession(
        queue: [for (final file in _queue) file.path],
        index: _currentIndex,
        positionMs: resetPosition ? 0 : null,
      ),
    );
  }

  /// Retoma la última cola, canción y posición, en pausa (no empieza a sonar).
  /// Dos pedidos a la vez (abrir la app y tocar play en los auriculares)
  /// comparten la misma carga.
  Future<void> restoreLastSession() =>
      _restoring ??= _restoreLastSession().whenComplete(() => _restoring = null);

  Future<void>? _restoring;

  Future<void> _restoreLastSession() async {
    if (_queue.isNotEmpty) return;
    try {
      final settings = AppSettings.instance;
      // El aleatorio y el bucle se restauran primero y pase lo que pase: son
      // preferencias y no dependen de que haya una cola para retomar. Antes
      // estaban después del `return` de abajo, así que una cola vacía los
      // dejaba apagados.
      shuffleNotifier.value = settings.shuffleOn;
      _orderBeforeShuffle = settings.shuffleOn
          ? [for (final path in settings.queueBeforeShuffle) File(path)]
          : null;
      final loop = loopModeFromName(settings.loopMode);
      loopNotifier.value = loop;
      await _player.setLoopMode(loop);

      final paths = settings.lastQueue;
      if (paths.isEmpty) return;
      final files = [
        for (final path in paths)
          if (File(path).existsSync()) File(path),
      ];
      if (files.isEmpty) return;

      final savedIndex = settings.lastIndex;
      final savedPath = savedIndex >= 0 && savedIndex < paths.length
          ? paths[savedIndex]
          : null;
      var index = savedPath == null
          ? 0
          : files.indexWhere((file) => file.path == savedPath);
      final sameTrack = index >= 0;
      if (!sameTrack) index = 0;
      await _loadPlaylist(
        files,
        index,
        position: sameTrack
            ? Duration(milliseconds: settings.lastPositionMs)
            : Duration.zero,
        autoplay: false,
      );
      await _player.setLoopMode(loop);
    } catch (error) {
      debugPrint('No se pudo retomar la última sesión: $error');
    }
  }

  void _publishCurrent() {
    final file = currentFile;
    if (file == null) return;
    final info =
        TrackIndex.instance.infoFor(file.path) ?? TrackInfo.fromFile(file);
    currentPathNotifier.value = file.path;
    titleNotifier.value = info.title;
    artistNotifier.value = info.artistLabel;
    albumNotifier.value = info.album;
    artworkBytesNotifier.value = null;
    _handler?.setItem(_itemFor(file));
    unawaited(_loadArtwork(file));
  }

  Future<void> _loadArtwork(File file) async {
    final bytes = await ArtworkCache.bytesFor(file.path);
    // Si mientras tanto cambió la pista, esta carátula ya no corresponde.
    if (currentFile?.path != file.path) return;
    artworkBytesNotifier.value = bytes;
    // La carátula recién extraída también va a la notificación.
    if (bytes != null) _handler?.setItem(_itemFor(file));
  }

  // ----------------------------------------------------------------- cola

  /// Reproduce [files] desde `files[initialIndex]`, como **su propia cola**.
  ///
  /// Cada origen distinto (tu lista, la biblioteca entera, un álbum, una
  /// selección...) es una cola aparte: lo que había sonando queda guardado con
  /// su canción y su segundo, y no se reemplaza. Si [files] es la misma lista
  /// de una cola que ya existe se vuelve a esa cola, y si es la misma de la
  /// que está sonando se sigue en ella (tocar otra canción de la misma lista
  /// no crea nada). [label] es el nombre con que se guarda la cola nueva.
  Future<void> setPlaylistAndPlay(
    List<File> files,
    int initialIndex, {
    String? label,
    String? sourceKey,
  }) async {
    RangeError.checkValidIndex(initialIndex, files, 'initialIndex');
    // Si se está retomando la sesión anterior, primero que termine: si no, la
    // app cree que no había nada cargado y pisa esa cola.
    await _restoring;
    await _enterSource(files, label: label, sourceKey: sourceKey);
    await _loadPlaylist(files, initialIndex);
  }

  /// Decide en qué cola cae [files]: la misma, otra que ya existe, o una nueva.
  ///
  /// Normalmente la lista se reconoce por sus canciones. [sourceKey] la
  /// reconoce por otra cosa: una selección a mano usa "de dónde se eligió",
  /// así una selección nueva de la misma lista reemplaza a la anterior.
  Future<void> _enterSource(
    List<File> files, {
    String? label,
    String? sourceKey,
  }) async {
    final store = QueueStore.instance;
    store.removeStale();
    final active = store.byId(store.activeId.value);
    if (active == null || files.isEmpty) return;
    final source =
        sourceKey ?? fingerprintOf([for (final file in files) file.path]);

    if (_queue.isEmpty) {
      // No había nada cargado: esta lista pasa a ser el origen de la cola.
      store.update(
        active.copyWith(
          source: source,
          name: recycledQueueName(
            currentName: active.name,
            edited: active.edited,
            label: label,
            otherNames: [
              for (final queue in store.queues.value)
                if (queue.id != active.id) queue.name,
            ],
          ),
          updatedMs: DateTime.now().millisecondsSinceEpoch,
          edited: false,
        ),
      );
      return;
    }
    if (active.source == source) {
      // La misma lista: la misma cola. Su contenido se repone entero, así que
      // vuelve a contar como sin tocar.
      if (active.edited) store.update(active.copyWith(edited: false));
      return;
    }

    _parkActive();
    SavedQueue? existing;
    for (final queue in store.queues.value) {
      // Una cola que la persona tocó a mano no se pisa con la lista original.
      if (queue.source == source && queue.id != active.id) {
        existing = queue;
        break;
      }
    }
    if (existing != null) {
      store.setActive(existing.id);
      AudioLog.add('cola: vuelve a "${existing.name}"');
      await _resetShuffleAndLoop(loop: loopModeFromName(existing.loop));
      return;
    }
    if (store.isFull) {
      // Llegado el tope se saca la que hace más que no se usa.
      final out = queueToEvict(store.queues.value, active.id);
      if (out != null) store.remove(out);
    }
    final created = store.add(name: label, source: source);
    store.setActive(created.id);
    AudioLog.add('cola: nueva "${created.name}"');
    await _resetShuffleAndLoop(loop: LoopMode.off);
  }

  /// Deja la mezcla apagada y el bucle en [loop]: son de cada cola, y una cola
  /// que se arma o se retoma de cero no hereda los de la anterior.
  Future<void> _resetShuffleAndLoop({required LoopMode loop}) async {
    shuffleNotifier.value = false;
    _orderBeforeShuffle = null;
    loopNotifier.value = loop;
    await _persistShuffle();
    await AppSettings.instance.setLoopMode(loop.name);
    await _player.setLoopMode(loop);
  }

  /// Reemplaza la cola cargada por [files] y empieza a reproducir
  /// `files[initialIndex]`. No toca las demás colas: eso lo decide quien la
  /// llama (ver [setPlaylistAndPlay]).
  ///
  /// Con [autoplay] en `false` solo la deja cargada (pausada) en [position].
  Future<void> _loadPlaylist(
    List<File> files,
    int initialIndex, {
    Duration? position,
    bool autoplay = true,
  }) async {
    RangeError.checkValidIndex(initialIndex, files, 'initialIndex');
    _playNextAnchor = -1;
    final queueId = ++_queueId;
    _consecutiveErrors = 0;
    playbackErrorNotifier.value = null;

    try {
      // Carátulas de las pistas cercanas a la inicial (rápido). El resto de la
      // cola se prepara después, en segundo plano.
      final from = math.max(0, initialIndex - _artworkWindowBefore);
      final to = math.min(files.length, initialIndex + _artworkWindowAfter);
      await ArtworkCache.ensure([
        for (var i = from; i < to; i++) files[i].path,
      ]);
      if (queueId != _queueId) return; // otra reproducción tomó el control

      _queue
        ..clear()
        ..addAll(files);
      queueNotifier.value = List<File>.unmodifiable(_queue);
      _currentIndex = initialIndex;
      final source = ConcatenatingAudioSource(
        children: [for (final file in files) _sourceFor(file)],
      );
      _source = source;
      await _player.setAudioSource(
        source,
        initialIndex: initialIndex,
        initialPosition: position,
      );
      if (queueId != _queueId) return;

      _publishCurrent();
      _persistQueue(resetPosition: autoplay);
      // Las bandas recién existen cuando hay audio cargado.
      unawaited(EqualizerController.instance.load());
      // No usar `await _player.play()`: ese Future solo termina al pausar o
      // acabar la reproducción.
      if (autoplay) unawaited(_startPlayback());
      unawaited(
        ArtworkCache.warm([
          for (final file in files) file.path,
        ], shouldContinue: () => queueId == _queueId),
      );
    } catch (error) {
      if (queueId != _queueId) return;
      debugPrint('No se pudo reproducir: $error');
      playbackErrorNotifier.value = 'No se pudo reproducir: $error';
    }
  }

  /// Reproduce [files] en orden aleatorio. La cola se baraja una sola vez y
  /// después queda fija: lo que ves en la cola es lo que va a sonar.
  Future<void> playShuffled(
    List<File> files, {
    String? label,
    String? sourceKey,
  }) async {
    if (files.isEmpty) return;
    await _enterSource(files, label: label, sourceKey: sourceKey);
    await _player.setShuffleModeEnabled(false);
    shuffleNotifier.value = true;
    _orderBeforeShuffle = List<File>.of(files);
    await _loadPlaylist(List<File>.of(files)..shuffle(math.Random()), 0);
    await _persistShuffle();
  }

  /// Pone [file] justo después de la pista actual.
  Future<void> playNextInQueue(File file) => _insert(file, atEnd: false);

  /// Añade [file] al final de la cola. Si no hay nada sonando, la reproduce.
  Future<void> addToQueue(File file) => _insert(file, atEnd: true);

  Future<void> _insert(File file, {required bool atEnd}) async {
    final source = _source;
    if (source == null || _queue.isEmpty) {
      await _loadPlaylist([file], 0);
      return;
    }
    final queueId = _queueId;
    await ArtworkCache.ensure([file.path]);
    if (queueId != _queueId) return;

    int index;
    if (atEnd) {
      index = _queue.length;
    } else {
      final slot = playNextSlot(
        current: _currentIndex,
        anchor: _playNextAnchor,
        ahead: _playNextAhead,
        length: _queue.length,
      );
      index = slot.index;
      _playNextAnchor = _currentIndex;
      _playNextAhead = slot.ahead;
    }
    _queue.insert(index, file);
    _markQueueEdited();
    queueNotifier.value = List<File>.unmodifiable(_queue);
    _persistQueue();
    AudioLog.add(
      'cola: agrega en el ${index + 1} (suena el ${_currentIndex + 1})',
    );
    try {
      final inserted = source.insert(index, _sourceFor(file));
      await Future.wait<void>([inserted, _rewriteUpcoming()]);
    } catch (error) {
      if (queueId == _queueId) {
        _queue.removeAt(index);
        queueNotifier.value = List<File>.unmodifiable(_queue);
      }
      playbackErrorNotifier.value = 'No se pudo añadir a la cola: $error';
    }
  }

  /// Quita de la cola todas las pistas de [paths] (por ejemplo, porque se
  /// borraron del dispositivo).
  Future<void> removePathsFromQueue(Set<String> paths) async {
    for (var i = _queue.length - 1; i >= 0; i--) {
      if (paths.contains(_queue[i].path)) await removeFromQueue(i);
    }
  }

  /// Quita una pista de la cola. Si era la última, se detiene la reproducción.
  Future<void> removeFromQueue(int index) async {
    final source = _source;
    if (source == null || index < 0 || index >= _queue.length) return;
    if (_queue.length == 1) {
      await clearQueue();
      // La persona la vació: eso sí hay que anotarlo en la cola guardada.
      _markQueueEdited();
      _parkActive();
      return;
    }
    // La lista visible se actualiza antes del primer `await` para que
    // `Dismissible` no se quede con un elemento fantasma.
    _queue.removeAt(index);
    _playNextAnchor = -1;
    _markQueueEdited();
    queueNotifier.value = List<File>.unmodifiable(_queue);
    _persistQueue();
    try {
      await source.removeAt(index);
    } catch (error) {
      debugPrint('No se pudo quitar de la cola: $error');
    }
  }

  /// El botón ■ de la notificación: calla y deja anotado todo (la cola con su
  /// canción, segundo, aleatorio y bucle) para que, al volver a abrir la app o
  /// al conectar los auriculares, se pueda seguir donde quedó. La app se cierra
  /// justo después, así que todo se escribe en disco antes de volver.
  ///
  /// No vacía el reproductor ni las pantallas: el proceso termina enseguida y
  /// hacerlo solo demoraba la desaparición de la notificación.
  Future<void> stopAndKeep() async {
    // Primero el silencio; guardar viene después.
    unawaited(_player.pause());
    if (_queue.isNotEmpty) {
      _parkActive();
      await AppSettings.instance.saveSession(
        queue: [for (final file in _queue) file.path],
        index: _currentIndex,
        positionMs: _player.position.inMilliseconds,
      );
    }
    await QueueStore.instance.flush();
    await AppSettings.instance.flush();
  }

  /// Vacía la cola.
  ///
  /// [forgetSession] borra además la sesión guardada en disco; con `false`
  /// queda anotado en qué canción y segundo iba, para retomarla.
  Future<void> clearQueue({bool forgetSession = true}) async {
    if (!forgetSession && _queue.isNotEmpty) {
      // Antes de vaciar: dejar anotado en qué canción y en qué segundo quedó.
      await AppSettings.instance.saveSession(
        queue: [for (final file in _queue) file.path],
        index: _currentIndex,
        positionMs: _player.position.inMilliseconds,
      );
    }
    _queueId++;
    _queue.clear();
    _source = null;
    queueNotifier.value = const <File>[];
    currentPathNotifier.value = null;
    titleNotifier.value = null;
    artistNotifier.value = null;
    albumNotifier.value = null;
    artworkBytesNotifier.value = null;
    _handler?.clearItem();
    if (forgetSession) {
      await AppSettings.instance.saveSession(
        queue: <String>[],
        index: 0,
        positionMs: 0,
      );
    }
    await _player.stop();
  }

  Future<void> reorderQueue(int oldIndex, int newIndex) async {
    final source = _source;
    if (source == null ||
        oldIndex < 0 ||
        oldIndex >= _queue.length ||
        newIndex < 0 ||
        newIndex >= _queue.length ||
        oldIndex == newIndex) {
      return;
    }
    final file = _queue.removeAt(oldIndex);
    _queue.insert(newIndex, file);
    // Ya, sin esperar el aviso del reproductor: lo de abajo lo necesita.
    _currentIndex = indexAfterMove(_currentIndex, oldIndex, newIndex);
    _playNextAnchor = -1;
    _markQueueEdited();
    queueNotifier.value = List<File>.unmodifiable(_queue);
    _persistQueue();
    AudioLog.add(
      'cola: mueve del ${oldIndex + 1} al ${newIndex + 1} '
      '(suena el ${_currentIndex + 1})',
    );
    try {
      final moved = source.move(oldIndex, newIndex);
      // Los dos se piden seguidos, sin esperar, para que llegue en orden.
      await Future.wait<void>([moved, _rewriteUpcoming()]);
    } catch (error) {
      debugPrint('No se pudo mover en la cola: $error');
    }
  }

  /// Vuelve a mandarle al reproductor todo lo que viene después de la canción
  /// que suena, tal como se ve en la cola. Hubo un caso en que una canción
  /// agregada y movida no sonó: el reproductor siguió con el orden anterior.
  /// La canción actual no se toca, así que el audio no se corta.
  Future<void> _rewriteUpcoming() {
    final source = _source;
    final from = _currentIndex + 1;
    if (source == null || from <= 0 || from > _queue.length) {
      return Future<void>.value();
    }
    // Sin `await` entre uno y otro: nadie puede editar la cola en el medio.
    return Future.wait<void>([
      if (from < source.length) source.removeRange(from, source.length),
      if (from < _queue.length)
        source.addAll([for (final file in _queue.skip(from)) _sourceFor(file)]),
    ]);
  }

  Future<void> seekToQueueIndex(int index) async {
    final length = _player.sequence?.length ?? 0;
    if (index < 0 || index >= length) {
      throw RangeError.range(index, 0, length - 1, 'index');
    }
    await _player.seek(Duration.zero, index: index);
    unawaited(_startPlayback());
  }

  // -------------------------------------------------------- varias colas

  /// Foto de la cola que está cargada ahora, sobre [base] (nombre e id).
  SavedQueue _snapshotActive(SavedQueue base) => base.copyWith(
    paths: [for (final file in _queue) file.path],
    index: _currentIndex,
    positionMs: _player.position.inMilliseconds,
    shuffle: shuffleNotifier.value,
    orderBeforeShuffle: [
      for (final file in _orderBeforeShuffle ?? const <File>[]) file.path,
    ],
    loop: loopNotifier.value.name,
    updatedMs: DateTime.now().millisecondsSinceEpoch,
  );

  /// Anota que la persona tocó a mano la cola que suena (ver
  /// [SavedQueue.edited]).
  void _markQueueEdited() {
    final store = QueueStore.instance;
    final active = store.byId(store.activeId.value);
    if (active != null && !active.edited) {
      store.update(active.copyWith(edited: true));
    }
  }

  /// Vuelca la cola viva a su lugar en [QueueStore], antes de cambiar a otra.
  void _parkActive() {
    final store = QueueStore.instance;
    final current = store.byId(store.activeId.value);
    if (current == null) return;
    store.update(_snapshotActive(current));
  }

  /// Pasa a la cola [id]: la actual queda guardada tal cual (canción, segundo,
  /// mezcla y bucle) y la otra se retoma donde estaba. Si estaba sonando, la
  /// otra también suena; si estaba en pausa, queda cargada en pausa.
  Future<void> switchToQueue(String id) async {
    await _restoring;
    final store = QueueStore.instance;
    if (id == store.activeId.value) return;
    final target = store.byId(id);
    if (target == null) return;
    final wasPlaying = _player.playing;
    // Sin nada cargado no hay qué guardar: anotarlo pisaría la cola con una
    // vacía y se perderían sus canciones.
    if (_queue.isNotEmpty) _parkActive();
    store.setActive(id);
    AudioLog.add('cola: pasa a "${target.name}"');
    await _loadSaved(target, autoplay: wasPlaying);
  }

  Future<void> _loadSaved(SavedQueue saved, {required bool autoplay}) async {
    // El aleatorio y el bucle son de cada cola: se ponen los de esta antes de
    // cargarla, y se dejan guardados como los de la sesión actual.
    final loop = loopModeFromName(saved.loop);
    shuffleNotifier.value = saved.shuffle;
    _orderBeforeShuffle = saved.shuffle && saved.orderBeforeShuffle.isNotEmpty
        ? [for (final path in saved.orderBeforeShuffle) File(path)]
        : null;
    loopNotifier.value = loop;
    await _persistShuffle();
    await AppSettings.instance.setLoopMode(loop.name);

    final files = [
      for (final path in saved.paths)
        if (File(path).existsSync()) File(path),
    ];
    if (files.isEmpty) {
      await clearQueue();
      await _player.setLoopMode(loop);
      return;
    }
    final savedPath = saved.index >= 0 && saved.index < saved.paths.length
        ? saved.paths[saved.index]
        : null;
    var index = savedPath == null
        ? 0
        : files.indexWhere((file) => file.path == savedPath);
    final sameTrack = index >= 0;
    if (!sameTrack) index = 0;
    final position = sameTrack
        ? Duration(milliseconds: saved.positionMs)
        : Duration.zero;
    await _loadPlaylist(
      files,
      index,
      position: position,
      autoplay: autoplay,
    );
    await _player.setLoopMode(loop);
    // `_loadPlaylist` deja la posición en 0 al arrancar y la sesión
    // guardada todavía tiene la de la otra cola: se corrige acá.
    await AppSettings.instance.saveSession(
      queue: [for (final file in files) file.path],
      index: index,
      positionMs: position.inMilliseconds,
    );
  }

  /// Arranca una cola vacía sin tocar las que ya hay (el botón "Nueva").
  ///
  /// Las demás colas se crean solas al reproducir una lista distinta (ver
  /// [setPlaylistAndPlay]). Devuelve `null` si no hizo falta crear nada (la
  /// actual ya estaba vacía) o si ya se llegó al máximo.
  Future<SavedQueue?> startNewQueue() async {
    final store = QueueStore.instance;
    if (_queue.isEmpty || store.isFull) return null;
    _parkActive();
    final queue = store.add();
    store.setActive(queue.id);
    AudioLog.add('cola: nueva vacía "${queue.name}"');
    await _resetShuffleAndLoop(loop: LoopMode.off);
    await clearQueue();
    return queue;
  }

  /// Borra la cola [id]. Si era la que suena, pasa a la vecina; si era la
  /// única, no se borra: queda vacía.
  Future<void> deleteQueue(String id) async {
    final store = QueueStore.instance;
    if (store.byId(id) == null) return;
    if (id != store.activeId.value) {
      store.remove(id);
      return;
    }
    final all = store.queues.value;
    if (all.length == 1) {
      await clearQueue();
      _parkActive();
      return;
    }
    final at = all.indexWhere((queue) => queue.id == id);
    final neighbour = all[at == 0 ? 1 : at - 1];
    await switchToQueue(neighbour.id);
    store.remove(id);
  }

  // ------------------------------------------------------------- control

  /// Si el volumen del teléfono está en cero, lo sube una rayita: si no,
  /// parece que la app no anda y los botones de volumen terminan cambiando
  /// el de las llamadas en vez del de la música.
  Future<void> _raiseVolumeIfMuted() async {
    if (!Platform.isAndroid || !AppSettings.instance.raiseVolumeOnPlay) return;
    try {
      await _audioChannel.invokeMethod<bool>('raiseVolumeIfMuted');
    } catch (error) {
      debugPrint('No se pudo revisar el volumen: $error');
    }
  }

  /// Escucha el aviso de Android de que el volumen quedó en cero y pausa.
  void startVolumeWatch() {
    if (_volumeWatchStarted || !Platform.isAndroid) return;
    _volumeWatchStarted = true;
    _audioChannel.setMethodCallHandler((call) async {
      if (call.method == 'recording') {
        _onRecordingChanged(call.arguments == true);
        return null;
      }
      if (call.method != 'musicVolumeZero') return null;
      AudioLog.add('el volumen del sistema quedó en cero');
      if (AppSettings.instance.pauseOnZeroVolume && _player.playing) {
        AudioLog.add('pausa por volumen en cero');
        await _player.pause();
      }
      return null;
    });
  }

  /// Otra app empezó o dejó de grabar con el micrófono.
  ///
  /// Al mandar un audio, la música tiene que pausarse: si no, se mete en la
  /// grabación y, con el altavoz, se oye por encima. Antes esto era solo un
  /// bajón de volumen, porque Android lo avisa como cualquier otra
  /// interrupción. Las llamadas las maneja el otro camino (siguen igual).
  void _onRecordingChanged(bool recording) {
    _recordingDelay?.cancel();
    if (recording) {
      _recordingStarted = DateTime.now();
      AudioLog.add('micrófono: otra app empezó a grabar');
      _recordingDelay = Timer(_recordingGrace, () async {
        if (!_player.playing || _pausedByInterruption) return;
        // Una llamada ya se encarga sola: no hay que retomarla de acá.
        if (await _isCallActive()) return;
        if (!_player.playing) return;
        _pausedByRecording = true;
        AudioLog.add('pausa: otra app está grabando');
        await _player.pause();
      });
      return;
    }
    final lasted = _recordingStarted == null
        ? null
        : DateTime.now().difference(_recordingStarted!);
    _recordingStarted = null;
    AudioLog.add(
      'micrófono: terminó la grabación'
      '${lasted == null ? '' : ' · duró ${lasted.inSeconds} s'}',
    );
    if (!_pausedByRecording) return;
    _pausedByRecording = false;
    if (!shouldResumeAfterRecording(lasted)) {
      AudioLog.add('no se retoma sola: la grabación duró ${lasted!.inMinutes} min');
      return;
    }
    _recordingDelay = Timer(_recordingResumeDelay, () {
      AudioLog.add('sigue la música: terminó la grabación');
      unawaited(_startPlayback());
    });
  }

  Future<void> _startPlayback() async {
    // Darle a play devuelve el volumen a donde corresponde, sin depender de
    // que haya llegado ningún aviso: si algo quedó a medias, esto lo salva.
    _duckTimer?.cancel();
    _duckRamp?.cancel();
    _duckDelay?.cancel();
    _duckDelay = null;
    _deepenTimer?.cancel();
    _deepenTimer = null;
    _restoreDelay?.cancel();
    _restoreDelay = null;
    _ducking = false;
    _duckFactor = 1.0;
    unawaited(_applyVolume(force: true));
    unawaited(_raiseVolumeIfMuted());
    try {
      await _player.play();
    } catch (error) {
      playbackErrorNotifier.value =
          'No se pudo iniciar la reproducción: $error';
    }
  }

  /// Un archivo ilegible (borrado, dañado, formato no soportado) no debe cortar
  /// la cola: se avisa y se salta a la siguiente (máx. 3 fallos seguidos, para
  /// no entrar en bucle con `LoopMode.all`).
  void _onPlayerError(Object error) {
    debugPrint('Error de reproducción: $error');
    playbackErrorNotifier.value = null;
    playbackErrorNotifier.value = 'No se pudo reproducir la pista: $error';
    if (_queue.length < 2 ||
        _consecutiveErrors >= _maxConsecutiveErrors ||
        !_player.hasNext) {
      return;
    }
    _consecutiveErrors++;
    unawaited(
      _player
          .seekToNext()
          .then((_) => _startPlayback())
          .catchError((Object e) => debugPrint('No se pudo saltar: $e')),
    );
  }

  Future<void> playPause() async {
    // Si la persona toca play o pausa durante una llamada, manda ella: al
    // colgar no se reanuda nada por las nuestras.
    _pausedByInterruption = false;
    _pausedByRecording = false;
    if (_player.playing) {
      _lastManualPause = DateTime.now();
      await _player.pause();
      return;
    }
    await resume();
  }

  Future<void> playNext() async {
    final length = _player.sequence?.length ?? 0;
    if (length > 1) {
      await _player.seekToNext();
    } else if (length == 1) {
      await _player.seek(Duration.zero);
    }
  }

  /// Pasados los primeros segundos, "anterior" reinicia la canción; dentro
  /// de ese rato, recién ahí salta a la pista de antes.
  static const Duration _restartWindow = Duration(seconds: 5);

  Future<void> playPrevious() async {
    final length = _player.sequence?.length ?? 0;
    if (length == 0) return;
    if (length == 1 || _player.position > _restartWindow) {
      await _player.seek(Duration.zero);
      return;
    }
    await _player.seekToPrevious();
  }

  /// Mezcla (o desmezcla) la cola una sola vez. No se usa el modo aleatorio
  /// del reproductor, que elegía una pista al azar en cada salto y por eso
  /// había canciones que no sonaban nunca.
  Future<void> toggleShuffle() async {
    final enabled = !shuffleNotifier.value;
    shuffleNotifier.value = enabled;
    await _player.setShuffleModeEnabled(false);
    if (_queue.length < 2) {
      if (!enabled) _orderBeforeShuffle = null;
      await _persistShuffle();
      return;
    }
    final current = _currentIndex >= 0 && _currentIndex < _queue.length
        ? _queue[_currentIndex]
        : null;
    final List<File> next;
    if (enabled) {
      _orderBeforeShuffle = List<File>.of(_queue);
      next = List<File>.of(_queue)..shuffle(math.Random());
      if (current != null) {
        // La que está sonando queda primera para no cortarla.
        next.removeWhere((file) => file.path == current.path);
        next.insert(0, current);
      }
    } else {
      final previous = _orderBeforeShuffle;
      _orderBeforeShuffle = null;
      if (previous == null) {
        next = List<File>.of(_queue);
      } else {
        final paths = {for (final file in _queue) file.path};
        final known = {for (final file in previous) file.path};
        next = [
          for (final file in previous)
            if (paths.contains(file.path)) file,
          // Lo que se agregó mientras estaba el aleatorio va al final.
          for (final file in _queue)
            if (!known.contains(file.path)) file,
        ];
      }
    }
    final found = current == null
        ? 0
        : next.indexWhere((file) => file.path == current.path);
    final index = found < 0 ? 0 : found;
    if (!await _reorderInPlace(next, index)) {
      // Sin nada cargado no hay nada que conservar: se arma de cero.
      await _loadPlaylist(
        next,
        index,
        position: _player.position,
        autoplay: _player.playing,
      );
    }
    await _persistShuffle();
  }

  /// Reordena la cola **sin cortar lo que está sonando**.
  ///
  /// Rearmar la fuente con `setAudioSource` obliga al reproductor a recargar
  /// la pista actual, y eso es el segundo de silencio que se oía al tocar el
  /// aleatorio. En vez de eso se saca todo lo que está antes y después de la
  /// pista actual y se vuelve a insertar en el orden nuevo: la que suena nunca
  /// se toca, así que no se entera. Son cuatro operaciones, no importa si la
  /// cola tiene diez canciones o dos mil.
  ///
  /// Devuelve `false` si no había nada cargado y hay que armar la cola de
  /// cero.
  Future<bool> _reorderInPlace(List<File> next, int index) async {
    _playNextAnchor = -1;
    final source = _source;
    final playing = _player.currentIndex;
    if (source == null || playing == null || _queue.isEmpty) return false;
    final queueId = _queueId;
    try {
      // 1) Dejar en la fuente solo la pista que suena.
      if (playing + 1 < source.length) {
        await source.removeRange(playing + 1, source.length);
      }
      if (playing > 0) await source.removeRange(0, playing);
      if (queueId != _queueId) return true;
      // 2) Rodearla con el orden nuevo.
      if (index > 0) {
        await source.insertAll(0, [
          for (final file in next.take(index)) _sourceFor(file),
        ]);
      }
      if (index + 1 < next.length) {
        await source.addAll([
          for (final file in next.skip(index + 1)) _sourceFor(file),
        ]);
      }
      if (queueId != _queueId) return true;
      _queue
        ..clear()
        ..addAll(next);
      _currentIndex = index;
      queueNotifier.value = List<File>.unmodifiable(_queue);
      _publishCurrent();
      _persistQueue();
      return true;
    } catch (error) {
      debugPrint('No se pudo reordenar la cola en el lugar: $error');
      return false;
    }
  }

  Future<void> toggleLoop() async {
    final nextMode = switch (loopNotifier.value) {
      LoopMode.off => LoopMode.all,
      LoopMode.all => LoopMode.one,
      LoopMode.one => LoopMode.off,
    };
    await _player.setLoopMode(nextMode);
    loopNotifier.value = nextMode;
    await AppSettings.instance.setLoopMode(nextMode.name);
  }

  Future<void> setSpeed(double speed) async {
    await _player.setSpeed(speed);
    speedNotifier.value = speed;
  }

  /// Pausa la música dentro de [duration]; `null` cancela el temporizador.
  void setSleepTimer(Duration? duration) {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    if (duration == null) {
      sleepEndsAtNotifier.value = null;
      return;
    }
    sleepEndsAtNotifier.value = DateTime.now().add(duration);
    _sleepTimer = Timer(duration, () {
      _sleepTimer = null;
      sleepEndsAtNotifier.value = null;
      unawaited(_player.pause());
    });
  }

  Future<void> pause() {
    _pausedByInterruption = false;
    _pausedByRecording = false;
    _lastManualPause = DateTime.now();
    return _player.pause();
  }

  /// Darle play desde cualquier lado: la notificación, el botón del auricular,
  /// el widget o la pantalla.
  ///
  /// Si la cola está vacía se retoma la última sesión antes de reproducir.
  /// Importa cuando el sistema resucitó la app (un botón del auricular con la
  /// app cerrada): `main` también retoma la sesión, pero lo hace sin esperar,
  /// así que el play puede llegar antes y encontrarse con la nada.
  Future<void> resume() async {
    _pausedByInterruption = false;
    _pausedByRecording = false;
    if (_queue.isEmpty) await restoreLastSession();
    await _startPlayback();
  }

  Future<void> stop() => _player.stop();
  Future<void> seek(Duration position) => _player.seek(position);
}
