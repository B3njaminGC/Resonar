# Historial de cambios

Formato basado en [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/).

Las versiones publicadas se numeran por compilación (`build-N`), que es lo que
aparece en los [releases](https://github.com/B3njaminGC/Resonar/releases)
y en *Ajustes → Qué hay de nuevo* dentro de la app. Entre paréntesis va la
versión de la app.

## [No publicado]

### Cambiado
- **Animación de inicio con vinilo** (build-113): reemplaza a la de notas,
  anillos y barras. Dura 3 s y se sigue salteando al tocar.
- **Descarga de actualizaciones** a pantalla completa: `VinylProgress`
  (`lib/core/widgets/vinyl.dart`) mueve la púa según el avance y muestra un
  tilde antes de abrir el instalador.

### Añadido
- **Animación de inicio.** `IntroGate`/`IntroSplash`
  (`lib/core/widgets/intro_splash.dart`) se dibuja encima de la app al abrirla
  (2,4 s, se saltea tocando; no en el primer uso, ni con las animaciones del
  sistema desactivadas, ni con el interruptor apagado en Personalización).
  Las notas del logo suben, laten tres anillos y un resplandor del acento,
  se mueven barras de ecualizador y aparece el nombre. La línea de tiempo está
  en `IntroTimeline` (funciones puras).
- **Pantalla de arranque nativa propia.** `tools/ci/make_icons.py` genera
  `splash_icon.png` (notas con degradado sobre transparente), el fondo liso
  `#140C08`, `launch_background.xml` y el tema de Android 12+
  (`values-v31` y `values-night-v31`): ya no queda el ícono dentro de un cuadro
  gris.
- **Seis temas más y selector con miniaturas.** Océano, Bosque, Atardecer,
  Cyberpunk, Sakura y Medianoche (`themePresets`, ahora once). En
  Personalización cada tema es una miniatura (`ThemePreview`,
  `lib/screens/theme_preview.dart`) pintada con sus colores, tipografía,
  redondez y estilo de fondo; la del Clásico sigue al acento y al modo en uso
  (`classicPreviewPreset`). Las pruebas dibujan todas las miniaturas en tres
  anchos para detectar desbordes.
- **Pantalla "Personalización".** `PersonalizationScreen`
  (`lib/screens/personalization_screen.dart`) reúne temas, modo, acento y
  efectos, que estaban mezclados en la tarjeta "Apariencia" de Ajustes. Se
  abre desde Ajustes y desde el menú lateral. Con un tema completo se ocultan
  modo y acento (el tema trae los suyos).
- **Temas completos.** `ThemePreset` (`lib/theme/theme_presets.dart`): colores
  de fondo, tarjetas, texto, acento y barra, tipografía (`serif`/`monospace`
  del sistema, sin fuentes nuevas), redondez, borde y tipo de fondo
  (`BackdropStyle`: manchas, cuadrícula o nada). Cinco temas: Vintage,
  Terminal, Neón, Papel y Vinilo 70s, además del Clásico (que sigue con modo y
  acento a elección). `AppThemeController.preset` / `setPreset` arman el
  `ThemeData` (`_presetTheme`) y fijan el brillo del tema; se guarda en
  `theme_preset` (entra en la copia de seguridad). Las pruebas controlan que
  los textos tengan contraste suficiente en cada tema (`contrastRatio`).
- **Fondo animado en la Biblioteca.** `AnimatedBackdrop`
  (`lib/core/widgets/animated_backdrop.dart`) dibuja tres degradados radiales
  del color de acento (y dos tonos vecinos) que recorren órbitas lentas (ciclo
  de 45 s, sin saltos al repetirse: `backdropBlobCenter`). Un solo
  `CustomPaint` en su `RepaintBoundary`, sin desenfoques. No corre con las
  animaciones del sistema desactivadas ni con el interruptor apagado
  (Ajustes → "Fondo animado", `AppSettings.animatedBackdrop`, prendido por
  defecto). El `Scaffold` de `LibraryScreen` pasó a ser transparente.
- **Cola: "Guardar como lista" solo si no es ya una lista.**
  `playlistMatching` compara las canciones de la cola (como conjunto, sin
  importar el orden) con cada lista guardada; si coincide, en su lugar se
  muestra "Lista: nombre". Se actualiza solo al cambiar las listas.
- **Cola: cuánto falta.** `queueProgressText` arma la línea: canciones que
  faltan y tiempo hasta terminar (sin bucle) o hasta dar la vuelta (repetir
  cola); con repetir una canción lo dice. Las duraciones salen de
  `PlaylistDurations`; hasta leerlas solo se muestra la cuenta.
- **Canciones repetidas.** Ajustes → Biblioteca → Canciones repetidas
  (`DuplicatesScreen`). `DuplicateScanner` mira el peso de todos los archivos
  y las duraciones de los sospechosos; `findDuplicateGroups` junta como la
  misma canción las de igual peso (y duración compatible) o igual título y
  artista normalizados con duración a menos de 2 s (se exige conocerla). Las
  versiones "(Slowed)" etc. no se mezclan. Se recomienda quedarse con la más
  pesada. Al borrar copias, `SongDeleter.forget(replacements:)` pasa listas
  (`replacePathsEverywhere`) y favoritas (`carryOver`) a la que queda. Nada se
  borra sin la confirmación de siempre.
- Una lista no puede tener la misma ruta dos veces: se limpian las repetidas al
  iniciar y al guardar el orden (`dedupePaths`).
- **Que Android no corte la música.** Permiso
  `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`, canal nativo `resonar/system`,
  aviso de una sola vez al abrir la app y estado/atajo en Ajustes → Sonido.
- **Nivelar volumen entre canciones.** `MainActivity` decodifica unos 20 s
  del medio de la canción (`MediaCodec`) y mide su RMS en dBFS; la medida se
  guarda por canción (caja `loudness`). La canción que suena se baja hasta
  -14 dBFS si es más fuerte (nunca sube ni baja más de 12 dB); se multiplica
  con el agachado por notificaciones en `_applyVolume`. Se puede apagar en
  Ajustes → Sonido.
- **Copia de seguridad.** Ajustes → Copia de seguridad guarda en un archivo
  JSON (`BackupData`) las listas, favoritas, géneros propios y asignados y
  ajustes (sin cola ni estado de sesión), y los restaura: las listas con el
  mismo nombre se reemplazan, favoritas y géneros se suman.
- **Eliminar canciones del dispositivo.** Opción "Eliminar del dispositivo"
  en el menú de la canción y en el de la selección múltiple, con confirmación
  propia (es irreversible). `MainActivity` borra el archivo directamente y,
  lo que Android no deja borrar a una app (archivos de otras apps desde
  Android 11), lo pide con `MediaStore.createDeleteRequest` (diálogo del
  sistema). Después la canción se saca de la biblioteca, favoritas, listas y
  cola. En Android 10 solo se borra lo que la app puede borrar directamente.
- **Barra para recorrer la lista de canciones.** `FastScrollbar`: aparece al
  recorrer, indica por dónde vas y se arrastra para saltar, con un globito
  con la letra (orden por título o artista) o el número de canción.
- **Pantalla de lista renovada.** Encabezado con portada grande (mosaico de
  cuatro carátulas de álbumes distintos, una sola si hay pocos), nombre,
  cantidad de canciones, duración total (se lee de los archivos en segundo
  plano) y los tres géneros más frecuentes, más los botones Reproducir y
  Aleatorio. El aleatorio dejó de estar en la barra de arriba.
- **Mantener apretada una canción abre su menú** (reproducir, a continuación,
  cola, lista, favorita, género y **Seleccionar**, más lo propio de cada
  pantalla, como mover o quitar dentro de una lista). Se quitaron los tres
  puntos de cada fila. La **búsqueda** ahora tiene selección múltiple.
- **Cola principal.** La primera cola lleva una estrellita, nunca se borra
  sola y se puede cambiar con "Hacer principal" (mantener apretada una cola).
- **El minirreproductor se tiñe con la carátula.** La barrita de abajo toma
  el color de la carátula (el mismo cálculo y degradado que "Sonando") y
  cambia con una transición suave. Respeta el ajuste de colores dinámicos.
- **Barra de arriba con el color de acento y que se esconde.** Las barras
  (menú y título, y las de cada pantalla) toman el color de acento también en
  modo oscuro, y la del título desaparece al bajar por una lista y vuelve al
  subir. En Sonando siempre se ve, y una lista corta no la esconde.
- **Pestañas de la biblioteca renovadas.** Las de arriba (Canciones,
  Favoritas, Listas…) pasan a ser cápsulas: la elegida queda resaltada, sin
  la rayita de abajo ni la línea divisoria, y con letra en minúsculas.
- **Los videos ya no compiten con la música.** La bajada suave del volumen
  (15 %, pensada para una notificación) dejaba la canción al 85 % durante un
  video con sonido: el registro de un teléfono real mostró una interrupción
  de 70 s y la música casi no se movía. Ahora, si la interrupción pasa de 5 s,
  la música baja un 75 % y queda de fondo (`_deepenAfter`). Al terminar, el
  volumen espera 1,2 s antes de volver, porque las apps de video lo sueltan y
  lo piden de nuevo entre un video y otro, y la música subía y bajaba a cada
  uno.
- **Colas fijadas.** Mantener apretada una cola y tocar *Fijar cola*: nunca se
  borra sola. Las que la persona tocó a mano (renombrar, reordenar, agregar o
  quitar canciones) se dejan para el final cuando hay que sacar alguna, y no
  se pisan al reproducir de nuevo la lista de la que salieron.
- **No reanudar tras una interrupción larga.** Si una llamada duró más de
  2 minutos, la música queda en pausa al terminar en vez de arrancar sola
  (`shouldResumeAfterInterruption`).
- **Cada lista que reproducís es su propia cola.** Antes había una sola cola
  y reproducir otra cosa la reemplazaba. Ahora cada origen (tu lista, la
  biblioteca, un álbum, una selección, la búsqueda...) es una cola
  independiente, con sus canciones, la canción y el segundo en que iba, su
  mezcla y su bucle. Se arman solas al reproducir algo distinto y se elige
  entre ellas a mano en la pantalla *Cola*; mantener apretada una la renombra
  o la borra. Reproducir una lista que ya tiene cola vuelve a esa cola; tocar
  otra canción de la lista que ya suena no crea nada. Con 12 colas se saca la
  menos usada. Una lista se reconoce por una huella de sus rutas
  (`fingerprintOf`). Código en `lib/core/queue_store.dart` y
  `AudioService.setPlaylistAndPlay` / `_enterSource`.

### Corregido
- **Una canción agregada y movida en la cola podía no sonar.** Sin reproducir
  el caso: tras `reorderQueue` e `_insert`, `_rewriteUpcoming` vuelve a mandar
  al reproductor todo lo que sigue a la canción actual, y el registro de audio
  anota cada cambio de cola y de pista.
- **El ■ podía dejar la notificación o demorar, y alguna cola guardada se
  vaciaba.** El cierre dependía del canal nativo de `MainActivity`, que no
  existe si la app arrancó sin pantalla, y un error al guardar salteaba el
  cierre. Ahora `PlayerHandler.stop` limita el guardado a 3 s y cierra en un
  `finally`, y `AppExit.close` termina el proceso desde Dart (`exit`).
  `stopAndKeep` pausa primero y ya no vacía el reproductor antes de salir.
  Las colas: `switchToQueue` no anota una cola viva vacía sobre la guardada,
  `setPlaylistAndPlay` y `switchToQueue` esperan a que termine
  `restoreLastSession`, y dos pedidos simultáneos comparten la misma carga.
- **Menos memoria y CPU en teléfonos modestos.** `TrackArtwork` decodifica la
  carátula al tamaño en que se dibuja (`artworkDecodeSize`, con `cacheWidth` y
  `cacheHeight`; antes la imagen entera, ~9 MB por una tapa de 1500 px en un
  renglón de 45). `LocalTrackArtwork` recuerda las últimas 80 lecturas
  (`LruCache`) en vez de lanzar un isolate por renglón cada vez que se pasa
  por la lista. El fondo animado se repinta a 30 cuadros por segundo
  (`SteppedProgress`) en vez de en cada cuadro de la pantalla.
  `DeviceProfile.applyDefaults` apaga de fábrica el fondo animado si
  `ActivityManager.isLowRamDevice` es verdadero (una sola vez; se puede
  prender después).
- **El aleatorio daba la vuelta siempre en el mismo orden.** La cola se
  mezcla una sola vez al activarlo; con repetir cola (`LoopMode.all`) el
  reproductor nunca llegaba a `completed`, así que `_onQueueFinished` (que sí
  vuelve a mezclar) no corría. Ahora `_onIndexChanged` detecta el arranque de
  la última canción (`shouldReshuffleOnLast`) y `_reshuffleForNextLap` deja la
  que suena primera y mezcla el resto (`reshuffledFrom`) con
  `_reorderInPlace`, sin cortar el audio. Sin repetir cola, la mezcla de fin
  de lista evita arrancar con la que acaba de sonar (`shuffledAfterEnd`).
- **El ■ de la notificación dejaba la notificación y la cola con el nombre de
  la lista anterior.** Con `androidStopForegroundOnPause: false` (que la app
  necesita para seguir con controles en pausa) el plugin no ofrece forma de
  quitar la notificación, y `SystemNavigator.pop()` solo cierra la pantalla.
  Ahora `AppExit.close()` llama a `closeApp` del lado nativo
  (`finishAndRemoveTask` y fin del proceso). Antes de cerrar,
  `AudioService.stopAndKeep` vuelca la cola viva a `QueueStore` y a la sesión
  guardada y espera a que se escriban (`QueueStore.flush`), así al volver a
  abrir (o al conectar auriculares) se retoma la cola con su canción, segundo,
  aleatorio y bucle. Una cola vacía que vuelve a usarse toma el nombre de lo
  que suena (`recycledQueueName`) en vez de conservar el de la lista anterior.
- **La barra rápida de Canciones pegaba saltos al arrastrarla.** Con una
  grabación se vio que el número oscilaba (170 ↔ 193) con el dedo casi quieto:
  cada salto de la lista disparaba el esconder/mostrar de la barra del título,
  eso cambiaba el alto de la lista y corría la pista, y el siguiente paso
  saltaba al otro lado. Ahora la barra del título no se mueve mientras se
  arrastra (`FastScrollbar.dragging`, `scrollbarDragging` en
  `headerVisibilityFor`) y la pista se vuelve a medir en cada paso.
- **La barra lateral de Canciones seguía bajando sola al arrastrarla.** El
  gesto da la posición del dedo relativa al tirador, y el tirador se mueve en
  cada salto, así que la cuenta se desfasaba y se realimentaba. Ahora se mide
  el dedo contra la pantalla y se recuerda dónde agarró el tirador.
  Además el tirador es más grueso (8 px, 12 al arrastrar), con zona de agarre
  de 56 px de ancho y mínimo 64 px de alto.
- **La música arrancaba sola sin conectar nada.** El ajuste "Seguir al
  conectar auriculares" contaba como conexión cualquier salida nueva, aunque
  fuera una señal de sistema (por ejemplo el canal bluetooth de llamadas, que
  aparece al grabar un audio) o un parpadeo de bluetooth. Ahora solo cuentan
  auriculares, audífonos para oír y parlantes (`isAutoPlayDevice`), y tienen
  que seguir conectados 3 segundos. La causa exacta del caso reportado no se
  pudo confirmar (no hay registro de ese momento); ahora el *Diagnóstico de
  audio* anota qué dispositivo hizo arrancar la música.
- **Una cola por lista.** La cola se reconocía por las canciones de la lista,
  así que agregarle una y volver a reproducirla abría otra cola. Ahora se
  reconoce por la lista de origen (`listSourceOf`: lista de reproducción,
  género, artista/álbum, Favoritas, biblioteca, búsqueda) y se reemplaza su
  contenido. Ya no hay excepción por cola "editada": para la misma lista hay
  una sola.
- **Colas secundarias viejas.** Pasado un día sin usarse se borran solas
  (se revisa al abrir la app, al reproducir otra lista y cada hora). No se
  borran la principal, la activa ni las fijadas.
- **La música no se pausaba al grabar un audio.** Para Android, grabar un
  audio de mensajería es una interrupción más, y la música solo bajaba el
  volumen. Ahora `MainActivity` avisa cuándo otra app graba con el micrófono
  (`AudioRecordingCallback`, sin permisos; se ignoran las grabaciones
  silenciadas y la detección de "Ok Google") y la música se pausa y sigue sola
  al terminar (hasta 10 minutos de grabación). Las llamadas siguen por su
  camino de siempre.
- **Una cola nueva por cada selección de la misma lista.** Cada selección a
  mano se reconocía por las canciones marcadas, así que elegir otras de la
  misma lista abría otra cola. Ahora se reconoce por el origen (la lista, el
  género, Favoritas, la biblioteca): la selección nueva reemplaza a la
  anterior de ese origen, y la cola se llama "Selección de <origen>". Una
  cola de selección que ya reordenaste o editaste a mano no se pisa.
- **Pantalla entera en gris con una canción sonando.** El degradado nuevo del
  minirreproductor (build 81) usaba `TweenAnimationBuilder` con un color
  final nulo cuando la carátula no daba un color usable o los colores
  dinámicos estaban apagados; eso revienta, y el cuadro de error de Flutter
  se estiraba hasta cubrir toda la pantalla. Ahora anima hacia el color de
  fondo en vez de hacia nada, hay pruebas de ese caso, y en la versión final
  un widget con error ya no deja nada gris.
- **"No se pudo abrir el instalador: MissingPluginException".** Al instalar
  una actualización desde la app, un teléfono contestó que el plugin
  `open_filex` no tenía implementación para `open_file`. La causa no se pudo
  determinar (el plugin sí está dentro del APK y registrado). Ahora la app
  abre el instalador de Android con su propio canal nativo
  (`resonar/update`, con un `FileProvider` propio sobre la caché) y solo si
  eso falla prueba con el plugin.
- **"Reproducir siguiente" invertía el orden.** Al usarlo en varias canciones,
  cada una se metía delante de la anterior. Ahora quedan en el orden en que se
  eligieron (`playNextSlot`).
- **La canción volvía a todo volumen en medio de un video.** Un video con
  sonido es una sola interrupción de audio que dura medio minuto o más, pero
  la red de seguridad que devolvía el volumen si Android no avisaba el fin
  saltaba a los 6 segundos. El registro de un teléfono real lo mostró: el aviso
  de fin llegó 45 s después de empezar. El tope pasa a 10 minutos, y solo
  existe para el caso en que Android no avise nunca.
- **La música podía quedar más baja para siempre después de un video.** Si una
  app pedía el audio dos veces seguidas, la segunda interrupción armaba una
  espera nueva y, al terminar enseguida, se la tomaba por un sonido corto sin
  devolver el volumen que había bajado la primera. Ahora el volumen se
  devuelve siempre que estaba abajo o bajando (`endedBeforeDucking`).
- **Los botones del widget de atajos se estiraban a lo ancho.** Cada botón
  recibía una parte del ancho con la altura fija, así que su fondo redondo se
  volvía un óvalo cuando el widget ocupaba toda la pantalla. Ahora cada botón
  va en una celda que se reparte el ancho y él mantiene 48 dp fijos.
- **Un sonido corto hacía tropezar la música.** El tic de enviar un mensaje
  pide el foco de audio y lo devuelve en un instante, pero la bajada tarda
  250 ms y la vuelta 450, así que el tropezón llegaba cuando el sonido ya
  había terminado. Ahora el volumen no se toca hasta que pasen 400 ms
  (`_duckAfter`): si la interrupción terminó antes, no se bajó nada y no hubo
  nada que notar. La consulta por una llamada sigue saliendo en el primer
  instante, que no puede esperar.
- El registro de *Diagnóstico de audio* anota cuánto duró cada interrupción,
  para poder ajustar ese umbral con datos y no a ojo.

### Quitado
- *Ajustes → Sonido → Bajar el volumen con notificaciones*. El volumen pasa a
  ser fijo (una bajada de 15 %, un poco menos que antes) en `_duckedFactor`. Es un detalle
  con una sola respuesta razonable y nadie entra a Ajustes a elegir un
  porcentaje; pedido explícito del usuario.

### Corregido (lo que desencadenó todo)
- **Una notificación pausaba la música.** El registro de *Diagnóstico de
  audio* lo resolvió en una lectura: este teléfono avisa de una notificación
  con `AudioInterruptionType.pause`, el mismo evento que usa para una llamada,
  y duró 3,3 segundos. O sea que el tipo de evento no distingue una cosa de la
  otra, y como el camino de `duck` nunca se ejecutaba, el ajuste de cuánto
  bajar tampoco hacía nada: eso explica que elegir "No bajar" no cambiara
  nada.
- El tipo de evento ya no decide si se pausa. Toda interrupción transitoria
  empieza bajando el volumen, y se pausa solo si el modo del `AudioManager`
  confirma una llamada (nuevo método nativo `isCallActive`), cosa que se
  consulta al llegar el evento y cada 500 ms durante diez segundos, porque el
  modo no cambia en el mismo instante y se puede atender más tarde.
  `AudioInterruptionType.unknown` sigue pausando sin vueltas: en Android es la
  pérdida definitiva del foco.

### Nota de método
Las tres correcciones anteriores de esto (builds 59, 61 y 62) fueron a ciegas
y ninguna podía funcionar, porque todas asumían que el evento era `duck`. El
diagnóstico de audio del build 68 dio el dato en diez minutos.

### Quitado
- **El fundido entre canciones (fade in/out).** Era la causa de que el audio
  se trabara sonando en silencio. El fundido recalculaba el volumen cada
  120 ms desde `createPositionStream`, y guardaba el último valor en
  `_fadeVolume`. Si ese flujo deja de emitir —pantalla bloqueada, app en
  segundo plano— el valor se queda donde estaba. Cuando quedaba clavado cerca
  del final de una pista (volumen bajando hacia 0) y la pista cambiaba, la
  siguiente arrancaba con el volumen viejo: el reproductor dice que está
  reproduciendo y no se oye nada, que es justo lo reportado al desbloquear el
  teléfono. Cambiar la salida de audio forzaba al flujo a emitir otra vez y el
  volumen se recalculaba, de ahí que "altavoz y volver" lo arreglara.
  Se van el ajuste, el estado y el oyente: ahora el volumen solo lo mueve el
  agachado por notificaciones, que es un camino corto y con rampa propia.

### Añadido
- *Ajustes → Configuración avanzada → Diagnóstico de audio*: registro en
  memoria (`AudioLog`) de los últimos 60 eventos de audio —interrupciones y su
  tipo, cambios de volumen, desconexiones, pausas y saltos— con botones para
  copiar y limpiar. Es para responder con datos una pregunta que desde afuera
  es adivinanza: cuando la música se baja sola, ¿lo hizo la app o el sistema?
  Si entra una notificación y no aparece ninguna línea, Android no avisó nada
  y no hay ajuste de la app que pueda cambiarlo. No se guarda en disco ni sale
  del teléfono.

### Cambiado (reordenar)
- La cola y las listas pasan a `buildDefaultDragHandles: false` con un
  `ReorderableDragStartListener` en el icono de las rayitas. El arrastre por
  defecto de Flutter agarra toda la fila pero exige mantener apretado; el
  listener explícito arranca en cuanto el dedo se mueve. En la cola el icono
  era decorativo y el arrastre real era el de toda la fila. Se agregó relleno
  alrededor del icono para que el blanco no sea solo las rayitas.
- En las listas esto además saca el conflicto entre el arrastre por defecto y
  el mantener apretado para seleccionar.

## [build-66] - 2026-11-16

### Corregido (play desde afuera)
- `PlayerHandler.play()` llamaba a `AudioPlayer.play()` directo y se salteaba
  `AudioService`. Ahora pasa por `resume()`, que retoma la última sesión si la
  cola está vacía. Importa cuando el sistema resucita la app por un botón
  multimedia con la app cerrada: `main` también retoma la sesión, pero sin
  esperar, así que el play podía llegar primero y encontrarse con la nada.

### Nota sobre reproducir al conectar con la app cerrada
Arrancar la música cuando se conectan unos auriculares **con el proceso
muerto** no se puede hacer con un receptor de Bluetooth: la lista de
excepciones de Android para arrancar un servicio en primer plano desde el
fondo no incluye los avisos de Bluetooth, así que el servicio sería
rechazado. La única vía permitida es asociar el dispositivo con el Companion
Device Manager y declarar
`REQUEST_COMPANION_START_FOREGROUND_SERVICES_FROM_BACKGROUND`, lo que implica
pantalla de asociación, permiso nuevo y código nativo. Queda sin hacer.
Mientras tanto funciona el camino que sí permite Android: si el auricular
manda un comando de play al conectarse, el sistema despierta la app por
`MediaButtonReceiver` (ya registrado) y la reproducción retoma.

### Añadido (auriculares)
- *Ajustes → Sonido → Reproducir al conectar auriculares* (por defecto
  encendido, por simetría con el pausar al desconectar). Si la cola está
  vacía, retoma la última sesión antes de sonar. No se dispara al abrir la app
  con los auriculares ya puestos, solo al conectarlos; y no arranca si la
  persona pausó a mano en el último minuto, porque la lista de salidas se
  relee seguido y un parpadeo del bluetooth no tiene que leerse como una
  conexión.

### Cambiado (notificaciones)
- El bajón de volumen ahora es una rampa de 250 ms al bajar y 450 ms al
  volver, en vez de un escalón: lo que se nota de una notificación no es
  cuánto baja sino el corte seco.
- El valor por defecto pasa de 40 % a 20 %, y las opciones ahora son 0, 10,
  20, 40 y 100 %.
- Si no llega el aviso de fin de interrupción, el volumen vuelve igual a los
  seis segundos; y darle a play lo devuelve siempre, sin depender de ningún
  aviso.

### Corregido (reproducción)
- `toggleShuffle` llamaba a `setPlaylistAndPlay`, que rehace la
  `ConcatenatingAudioSource` con `setAudioSource` y obliga a recargar la pista
  actual: ese era el segundo de silencio. Ahora `_reorderInPlace` saca lo que
  está antes y después de la pista que suena y lo reinserta en el orden nuevo
  (cuatro operaciones, no importa el tamaño de la cola); la pista actual no se
  toca.
- El vigilante de fin de pista ya no cuenta como "trabado" una lectura en la
  que el reproductor está cargando: `buffering` cerca del final podía
  disparar un `seekToNext` y saltear una canción sana. La condición vive en
  `looksStuckAtEnd`, con pruebas.
- `startFade`, `startEndWatchdog` y `startVolumeWatch` son idempotentes: dos
  llamadas dejaban dos temporizadores y dos oyentes sobre el mismo
  reproductor.

### Cambiado (avisos)
- Los avisos de confirmación pasan a ser una pastilla flotante chica (13 px,
  esquinas redondeadas) de 1,6 segundos, en vez de la barra ancha de Material
  de 4 segundos. El estilo vive en `snackBarTheme` y la duración en
  `showNotice`/`showNoticeOn` (`lib/theme/notice.dart`), por donde pasan ahora
  los 22 avisos de la app. Los que tienen botón siguen durando 4 segundos,
  porque hay que llegar a tocarlo.
- Textos de confirmación más cortos, y "añadir" pasa a "agregar" para
  emparejar con el resto de la app.

### Añadido
- *Ajustes → Sonido → Bajar el volumen con notificaciones*: cuánto baja la
  música mientras suena una notificación (0, 20, 40, 60 o 100 %). Por defecto,
  40 %.

### Cambiado
- `androidWillPauseWhenDucked` pasa a **true** y la app maneja las
  interrupciones (`handleInterruptions: false` en el reproductor). En false,
  la documentación de Android es explícita: el sistema baja el volumen por su
  cuenta y *no notifica a la app*, así que el descuento lo decidía el teléfono
  y en algunos modelos dejaba la música inaudible. En true ese automatismo se
  desactiva, Android avisa y el volumen lo elegimos nosotros. El precio es
  tener que pausar y reanudar a mano en una interrupción real (una llamada),
  que es lo que hace `_onInterruption`.

## [build-61] - 2026-11-15

### Corregido
- El botón ■ de la notificación llamaba a `clearQueue()`, que además de vaciar
  la cola guardaba una sesión vacía en disco. Como el ■ cierra la app, al
  volver a entrar no había nada que retomar: ni canción, ni aleatorio, ni
  bucle. Ahora el ■ guarda la posición y no borra la sesión.
- El aleatorio y el bucle se restauran antes de buscar la cola guardada, así
  que vuelven como estaban incluso sin cola.
- `AudioOutputs` solo leía las salidas al iniciar y confiaba en
  `devicesStream`, que en Android no siempre avisa cuando se conectan unos
  auriculares bluetooth. Se agregó `refresh()`, que corre en cada botón de
  auricular y al volver a la app.
- El agachado de volumen propio se multiplicaba con el de Android y dejaba la
  música inaudible ante una notificación; ahora lo hace solo el sistema.

## [build-60] - 2026-11-14

### Corregido
- Abrir el teclado o recibir una notificación le quita el foco a la app sin
  mandarla a segundo plano, y eso disparaba una revisión completa de las
  carpetas. Ahora se distingue perder el foco de volver de otra app.
- La revisión de qué archivos cambiaron usaba `FileStat.statSync` una vez por
  canción en el isolate principal; en el almacenamiento de Android (FUSE) eso
  congelaba la app varios segundos. Ahora va asíncrona y en tandas de 64.

## [build-59] - 2026-11-14

### Corregido
- Al entrar una notificación, la música se cortaba del todo hasta que el
  sonido terminaba. La sesión de audio ahora pide explícitamente que Android
  baje el volumen (*ducking*) en vez de avisar para pausar.
- Escribir en el buscador podía trabar el audio un instante: el texto
  buscable de cada canción se arma una vez al cargar la biblioteca y el
  filtrado espera a que el teclado se quede quieto.

## [build-57] - 2026-11-13

### Corregido
- El aviso de versión nueva apuntaba al nombre viejo del repositorio.

## [build-55] - 2026-11-11 (1.3.0)

### Corregido
- En Listas había dos botones flotantes que tapaban el menú de cada lista.
  Ahora es uno solo y adentro están crear e importar.
- La compilación fallaba por el análisis de Android (lint) de una librería de
  terceros; se desactivó porque no afecta al APK.

## [build-53] - 2026-11-11

### Añadido
- El aleatorio y el bucle se mantienen al cerrar y volver a abrir la app.

## [build-52] - 2026-11-09

### Cambiado
- La inversión de los botones de siguiente y anterior se configura por
  dispositivo: se aplica solo a los auriculares que la necesitan.

## [build-50] - 2026-11-09

### Corregido
- Al abrir la app desde cero no se buscaban canciones nuevas hasta pasados dos
  minutos. Ahora se busca al arrancar.

### Cambiado
- La detección de canciones nuevas dejó de ser opcional: siempre está activa.

## [build-49] - 2026-11-09

### Añadido
- La biblioteca se actualiza sola al volver de otra app y cada dos minutos
  mientras Resonar está abierta.

## [build-48] - 2026-11-07

### Cambiado
- Ajustes reorganizado: en Sonido quedan las opciones de siempre y el resto en
  "Configuración avanzada".
- Las carpetas incluidas e ignoradas pasaron a una pantalla propia con pestañas.

## [build-47] - 2026-11-07

### Añadido
- Pantalla "Qué hay de nuevo" con lo que trajo cada versión, que además
  aparece sola después de actualizar.

### Corregido
- El aviso de actualización solo consultaba una vez cada seis horas.

## [build-44] - 2026-11-07

### Añadido
- La música se pausa al bajar el volumen del teléfono a cero.
- Al reproducir con el volumen en cero, se sube un paso.
- Apartado "Acerca de" con la versión instalada.

## [build-43] - 2026-11-07

### Añadido
- Ecualizador propio de la app: bandas, curvas listas y refuerzo de volumen.

### Corregido
- El ecualizador anterior dependía de que el teléfono trajera uno del sistema,
  y hay modelos que no.

## [build-42] - 2026-11-07

### Cambiado
- El botón de anterior reinicia la canción salvo en los primeros 5 segundos.

## [build-41] - 2026-11-07

### Añadido
- Opción para invertir los botones de siguiente y anterior de los auriculares.
- El botón de detener de la notificación también cierra la app.

## [build-39] - 2026-11-07

### Corregido
- El modo aleatorio elegía una pista al azar en cada salto y había canciones
  que no sonaban nunca. Ahora la cola se mezcla una sola vez y ese orden se
  respeta.

## [build-38] - 2026-11-07

### Cambiado
- Al seleccionar canciones, la marca de selección va a la derecha y la carátula
  queda visible.

## [build-37] - 2026-11-07

### Añadido
- Selección múltiple dentro de una lista y menú de opciones por canción.

## [build-35] - 2026-11-07

### Corregido
- La carátula del widget aparecía como un cuadrado de color sólido.
- El widget se rediseñó para entrar en dos celdas de alto.

## [build-34] - 2026-11-06

### Corregido
- Los widgets ignoraban el color de acento elegido.
- Vista previa real en el selector de widgets de Android.
- El ecualizador del sistema llamaba a un canal nativo que no existía.

## [build-33] - 2026-11-06

### Corregido
- La descarga de actualizaciones podía quedarse colgada sin avisar. Ahora
  muestra el progreso, explica el motivo del fallo y permite reintentar.

## [build-32] - 2026-11-05 (1.3.0)

### Añadido
- Fondo de los widgets configurable: oscuro, claro, de acento o con la carátula,
  con opacidad regulable.

### Corregido
- Si una canción se trababa en el último segundo, ahora pasa sola a la
  siguiente.

## [build-30] - 2026-11-05

### Añadido
- Widgets de pantalla de inicio: uno con carátula y controles, otro con atajos.

## [build-29] - 2026-11-05

### Corregido
- La app se cerraba al abrirla por una librería de carátulas que exigía
  permisos de fotos y videos innecesarios. Se quitó la librería y los permisos.

## [build-25] - 2026-11-04 (1.2.0)

### Añadido
- Temas claro, oscuro y AMOLED con ocho colores de acento.
- "Sonando" toma el color de la carátula, con gestos y letra a pantalla
  completa.
- Listas automáticas (Más escuchadas, Agregadas recientemente, Redescubrí) y
  pantalla "Tu resumen".
- Fundido entre canciones.

## [build-19] - 2026-11-03

### Añadido
- Cambiar el nombre de una lista de reproducción.
- Las actualizaciones se descargan e instalan desde la propia app.

## [build-17] - 2026-11-03

### Cambiado
- Repositorio ordenado: README más corto, licencia MIT y guía de desarrollo
  aparte.

## [build-16] - 2026-11-03

### Añadido
- Notificación del reproductor con carátula, progreso, favorita y controles.
- Selección múltiple de canciones en la biblioteca.
- Importar y exportar listas en formato M3U.
- Guardar la cola actual como lista.
- Géneros automáticos por etiqueta y propios con código corto.
- Aviso de versión nueva desde GitHub.

### Corregido
- Títulos ilegibles en archivos descargados con Snaptube.

## [build-9] - 2026-11-03

### Cambiado
- La app pasó a llamarse **Resonar**.

## [build-1] - 2026-10-31 (1.1.0)

### Añadido
- Primera versión publicada: biblioteca local, favoritas, listas, artistas,
  álbumes y orígenes de descarga, con compilación automática del APK.
