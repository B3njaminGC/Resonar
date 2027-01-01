/// Novedades de cada versión, para la pantalla "Qué hay de nuevo".
///
/// Al publicar una compilación nueva se agrega su entrada arriba de todo.
/// Si un build no trae nada para contar (un arreglo interno, un retoque del
/// CI) simplemente no se lista.
class ChangelogEntry {
  const ChangelogEntry({
    required this.build,
    required this.title,
    this.news = const [],
    this.fixes = const [],
  });

  final int build;

  /// Resumen corto de la versión.
  final String title;

  /// Cosas nuevas.
  final List<String> news;

  /// Arreglos.
  final List<String> fixes;
}

class Changelog {
  Changelog._();

  /// De la más nueva a la más vieja.
  static const List<ChangelogEntry> entries = [
    ChangelogEntry(
      build: 113,
      title: 'Vinilo al abrir y al actualizar',
      news: [
        'Nueva animación de inicio: un disco sube girando y baja la púa.',
        'La descarga de versiones nuevas ahora es un disco: la púa avanza '
            'a medida que baja.',
      ],
    ),
    ChangelogEntry(
      build: 111,
      title: 'Canciones agregadas o movidas en la cola',
      fixes: [
        'Una canción agregada a la cola y movida podía no sonar. Ahora, '
            'después de agregar o mover, se le vuelve a pasar al reproductor '
            'todo lo que viene, sin cortar lo que suena.',
      ],
    ),
    ChangelogEntry(
      build: 110,
      title: 'El ■ más firme y colas que no se pierden',
      fixes: [
        'Al apretar ■ la app se cierra aunque la hayan abierto los '
            'auriculares o la notificación, o aunque falle el guardado: antes '
            'la notificación podía quedar puesta.',
        'El ■ responde más rápido: calla al instante, guarda y cierra.',
        'Si tocabas play o elegías una lista mientras la app todavía estaba '
            'retomando lo anterior, la cola guardada podía pisarse o quedar '
            'vacía. Ahora espera a que termine.',
      ],
    ),
    ChangelogEntry(
      build: 108,
      title: 'Animación de inicio',
      news: [
        'Al abrir la app hay una animación: el logo sube, laten anillos del '
            'color de tu tema, se mueven barras de ecualizador y aparece el '
            'nombre. Se saltea tocando la pantalla y se apaga en '
            'Personalización → Animación de inicio.',
        'La pantalla de arranque del sistema ahora es un fondo oscuro liso '
            'con las notas del logo, sin el cuadro gris con el logo '
            'deformado.',
      ],
    ),
    ChangelogEntry(
      build: 107,
      title: 'Seis temas nuevos y miniaturas',
      news: [
        'Seis temas más: Océano, Bosque, Atardecer, Cyberpunk, Sakura y '
            'Medianoche. En total son once, además del Clásico.',
        'En Personalización, cada tema se muestra como una miniatura de la '
            'app con sus colores, su letra, la forma de sus botones y su '
            'fondo, para elegirlo de un vistazo.',
      ],
    ),
    ChangelogEntry(
      build: 106,
      title: 'Más liviana en teléfonos modestos',
      fixes: [
        'Las carátulas de las listas se cargan al tamaño en que se ven, no a '
            'su tamaño original: gasta mucha menos memoria con bibliotecas '
            'grandes.',
        'Al volver a pasar por una lista ya no se vuelven a leer las '
            'carátulas de cada canción.',
        'El fondo animado se dibuja a 30 cuadros por segundo (se ve igual de '
            'suave y gasta menos batería).',
        'En teléfonos que Android marca como de poca memoria, el fondo '
            'animado arranca apagado; se puede prender en Personalización.',
      ],
    ),
    ChangelogEntry(
      build: 105,
      title: 'Personalización en su propia sección',
      news: [
        'Nueva pantalla "Personalización" (en Ajustes y en el menú de la '
            'izquierda) con todo junto: temas, modo claro u oscuro, color de '
            'acento y efectos (colores de la carátula y fondo animado).',
      ],
    ),
    ChangelogEntry(
      build: 104,
      title: 'Temas completos',
      news: [
        'Ajustes → Apariencia → Tema: además del Clásico (claro, oscuro o '
            'AMOLED con el acento que elijas), hay cinco temas que cambian '
            'todo el aspecto: Vintage, Terminal, Neón, Papel y Vinilo 70s. '
            'Cada uno trae sus colores, su tipografía, la redondez de los '
            'botones y su propio fondo animado en la Biblioteca.',
        'Un tema completo no usa el modo ni el acento del Clásico: para '
            'elegirlos hay que volver a "Clásico".',
      ],
    ),
    ChangelogEntry(
      build: 102,
      title: 'Fondo animado en la Biblioteca',
      news: [
        'La Biblioteca tiene un fondo con manchas suaves del color de acento '
            'que se mueven despacio. Cambia solo cuando elegís otro color. Se '
            'apaga en Ajustes → Apariencia → Fondo animado, y no se mueve si '
            'el teléfono tiene las animaciones desactivadas.',
      ],
    ),
    ChangelogEntry(
      build: 101,
      title: 'El aleatorio se vuelve a mezclar en cada vuelta',
      fixes: [
        'Con aleatorio y repetir cola, la lista daba la vuelta siempre en el '
            'mismo orden. Ahora, cuando empieza la última canción, esa pasa a '
            'ser la primera y el resto se mezcla de nuevo, sin cortar el '
            'audio.',
        'Sin repetir cola, al terminar la lista la nueva mezcla ya no '
            'arranca con la canción que acaba de sonar.',
      ],
    ),
    ChangelogEntry(
      build: 100,
      title: 'El ■ cierra de verdad y la cola queda',
      fixes: [
        'Al apretar ■ en la notificación, la notificación ahora desaparece '
            '(antes quedaba sin controles) y la app se cierra por completo.',
        'La cola que sonaba queda guardada con su canción, segundo, '
            'aleatorio y bucle: al volver a abrir la app (o conectar los '
            'auriculares) se puede seguir donde quedó.',
        'Al reproducir algo en una cola vacía, ya no toma el nombre de la '
            'lista anterior: toma el de lo que suena.',
      ],
    ),
    ChangelogEntry(
      build: 95,
      title: 'La cola te cuenta cuánto falta',
      news: [
        'En la cola, "Guardar como lista" solo aparece si esas canciones '
            'juntas todavía no son una lista. Si ya lo son, dice cuál '
            '("Lista: Gym"). Mezclar no cambia qué lista es; si agregás o '
            'sacás canciones, vuelve a aparecer.',
        'Debajo, una línea cuenta cuánto falta: "Faltan 8 canciones · termina '
            'en 31 min". Con repetir cola: "Faltan 8 canciones para dar la '
            'vuelta · vuelve a empezar en 31 min". Con repetir una canción: '
            '"Repitiendo esta canción".',
      ],
    ),
    ChangelogEntry(
      build: 94,
      title: 'Canciones repetidas',
      news: [
        'Ajustes → Biblioteca → Canciones repetidas: busca copias de la misma '
            'canción (mismo archivo con otro nombre, o mismo título y artista '
            'con la misma duración) y te deja elegir con cuál quedarte. Las '
            'demás se borran del teléfono, y tus listas y favoritas pasan a '
            'la que elegís, sin perder la canción ni repetirla.',
        'Una canción ya no puede estar dos veces en la misma lista: si había '
            'repetidas guardadas, se limpian solas al abrir la app.',
      ],
    ),
    ChangelogEntry(
      build: 93,
      title: 'La barra lateral ya no pega saltos',
      fixes: [
        'Al arrastrar la barra rápida de Canciones, la lista saltaba de un '
            'lado al otro (por ejemplo entre la 170 y la 193) aunque el dedo '
            'estuviera quieto. Era la barra del título escondiéndose y '
            'mostrándose en pleno arrastre; ahora se queda quieta mientras '
            'arrastrás.',
      ],
    ),
    ChangelogEntry(
      build: 92,
      title: 'Listo para viajar: batería, volumen parejo y copia de seguridad',
      news: [
        'Que no se corte la música: la app le pide a Android (una sola vez, '
            'y también en Ajustes) que no la duerma con la pantalla apagada. '
            'En un viaje largo evita que la música se detenga sola.',
        'Nivelar volumen entre canciones: las que suenan mucho más fuerte que '
            'el resto se bajan para que no haya saltos. Cada canción se mide '
            'la primera vez que suena; se puede apagar en Ajustes → Sonido.',
        'Copia de seguridad en Ajustes: guarda en un archivo tus listas, '
            'favoritas, géneros y ajustes, y los restaura cuando quieras.',
      ],
    ),
    ChangelogEntry(
      build: 91,
      title: 'Barra lateral: más fácil de agarrar y sin deslizarse sola',
      fixes: [
        'Al arrastrar la barra de Canciones, la lista seguía bajando sola. '
            'Era un error de cuenta: se medía el dedo contra el tirador, que '
            'se mueve en cada salto. Ahora el tirador queda siempre bajo el '
            'dedo.',
        'El tirador es más grueso y tiene una zona de agarre más ancha y '
            'más alta, y se queda visible un poco más.',
      ],
    ),
    ChangelogEntry(
      build: 90,
      title: 'Eliminar canciones del dispositivo y barra para recorrer la lista',
      news: [
        'Mantené apretada una canción y elegí "Eliminar del dispositivo" '
            '(también está en el menú de la selección múltiple). Pregunta '
            'antes, la borra de verdad y la saca de tus listas, favoritas y '
            'cola. En Android 11 o más, el sistema pide confirmar también.',
        'En Canciones aparece una barra al costado cuando recorrés la lista: '
            'muestra por dónde vas y, si la arrastrás, salta rápido y te '
            'dice la letra (o el número) en la que estás.',
      ],
    ),
    ChangelogEntry(
      build: 89,
      title: 'Pantalla de lista con portada grande',
      news: [
        'Adentro de una lista ahora hay un encabezado con la portada en '
            'grande (un mosaico de carátulas), el nombre, cuántas canciones '
            'tiene, cuánto dura en total y los géneros que más se repiten, '
            'con los botones Reproducir y Aleatorio.',
      ],
    ),
    ChangelogEntry(
      build: 88,
      title: 'La música ya no arranca sola por cualquier dispositivo',
      fixes: [
        'Con "Seguir al conectar auriculares" activado, la música podía '
            'arrancar sola cuando algo se conectaba en segundo plano. Ahora '
            'solo cuenta si es un auricular o parlante de verdad (no el canal '
            'de llamadas del bluetooth, HDMI y similares) y si sigue '
            'conectado tres segundos después. Cuando arranca sola, el '
            'Diagnóstico de audio dice qué dispositivo la hizo arrancar.',
      ],
    ),
    ChangelogEntry(
      build: 86,
      title: 'Una cola por lista, cola principal y menú al mantener apretado',
      news: [
        'Mantené apretada una canción y se abre su menú (en vez de los tres '
            'puntos, que ya no están). Ahí hay una opción "Seleccionar" para '
            'empezar la selección múltiple, que ahora también anda en la '
            'búsqueda.',
        'La primera cola es la principal (la marca una estrellita) y nunca se '
            'borra sola. Mantené apretada otra cola y elegí "Hacer '
            'principal" para pasarla al principio.',
      ],
      fixes: [
        'Cada lista tiene una sola cola: si le agregás canciones y la '
            'volvés a reproducir (también al azar), sigue siendo esa misma '
            'cola y no se abre otra. Lo mismo con géneros, Favoritas, la '
            'biblioteca y la búsqueda.',
        'Las colas secundarias que pasan un día sin usarse se borran solas. '
            'No se borran la principal, la que está sonando ni las fijadas.',
      ],
    ),
    ChangelogEntry(
      build: 85,
      title: 'La música se pausa mientras grabás un audio',
      fixes: [
        'Al mandar un audio (WhatsApp, Telegram…) la música seguía sonando y '
            'se metía en la grabación, o se oía por el altavoz. Ahora se '
            'pausa mientras otra app graba con el micrófono y sigue sola '
            'cuando terminás. Si vos tocás play o pausa en el medio, mandás '
            'vos.',
      ],
    ),
    ChangelogEntry(
      build: 84,
      title: 'Una sola cola por cada selección de una lista',
      fixes: [
        'Si elegías canciones sueltas de una lista y las reproducías, y '
            'después elegías otras de la misma lista, se abría una cola nueva '
            'cada vez. Ahora la selección nueva reemplaza a la anterior de '
            'esa lista, y la cola se llama "Selección de <lista>".',
      ],
    ),
    ChangelogEntry(
      build: 82,
      title: 'Arreglo: pantalla gris al volver al menú',
      fixes: [
        'Con una canción sonando, al volver de Ajustes o de "Qué hay de '
            'nuevo" (o al ir al menú principal) la pantalla entera quedaba '
            'gris. Era el degradado nuevo del minirreproductor cuando la '
            'carátula no tenía un color claro para usar. Además, una falla '
            'en un widget ya no puede tapar toda la pantalla.',
      ],
    ),
    ChangelogEntry(
      build: 81,
      title: 'El minirreproductor se tiñe con la carátula',
      news: [
        'La barrita de abajo donde ves lo que suena toma el color de la '
            'carátula, con el mismo degradado que "Sonando", y el botón de '
            'pausa también. Si apagaste los colores dinámicos en Ajustes, '
            'queda como antes.',
      ],
    ),
    ChangelogEntry(
      build: 79,
      title: 'Barra de arriba con tu color y que se esconde',
      news: [
        'La barra de arriba (menú y título) ahora usa el color de acento que '
            'elegiste, también en modo oscuro, y se esconde al bajar por una '
            'lista: vuelve apenas subís un poquito.',
        'Las pestañas de arriba (Canciones, Favoritas, Listas…) ahora son '
            'cápsulas: la elegida queda resaltada, sin la rayita de abajo, y '
            'con letra en minúsculas, más fácil de leer.',
      ],
    ),
    ChangelogEntry(
      build: 78,
      title: 'Instalar actualizaciones ya no depende de un solo plugin',
      fixes: [
        'Al tocar Instalar, un teléfono mostró "No se pudo abrir el '
            'instalador: MissingPluginException". Ahora la app abre el '
            'instalador de Android por su cuenta, y solo si eso falla prueba '
            'con el plugin de antes.',
      ],
    ),
    ChangelogEntry(
      build: 77,
      title: 'Los videos ya no compiten con la música',
      news: [
        'Si un video u otra app tiene el audio más de 5 segundos, la música '
            'baja bastante más y queda de fondo. Una notificación sigue '
            'bajándola apenas.',
        'Podés fijar una cola: mantenela apretada y tocá "Fijar cola". Las '
            'fijadas, y las que armaste o editaste a mano, son las últimas '
            'que se borran cuando hay muchas.',
        'Después de una llamada de más de 2 minutos, la música ya no arranca '
            'sola de golpe: queda en pausa.',
      ],
      fixes: [
        '"Reproducir siguiente" en varias canciones las dejaba al revés. '
            'Ahora quedan en el orden en que las elegiste.',
        'Entre un video y el siguiente, la música ya no sube y baja de '
            'volumen: espera un momento antes de volver.',
      ],
    ),
    ChangelogEntry(
      build: 76,
      title: 'La canción ya no vuelve a todo volumen en medio de un video',
      fixes: [
        'Con un video con sonido, la música bajaba bien pero a los 6 segundos '
            'volvía a su volumen y se oía por encima del video. Ahora se '
            'queda baja hasta que el video suelta el audio.',
      ],
    ),
    ChangelogEntry(
      build: 75,
      title: 'Cada lista que reproducís es su propia cola',
      news: [
        'Las colas ahora se arman solas: tu lista, la biblioteca entera, un '
            'álbum, una selección... cada origen distinto es una cola aparte, '
            'y la anterior queda guardada en su canción y su segundo en vez '
            'de reemplazarse. Se cambia de una a otra desde la pantalla Cola.',
        'Si reproducís una lista que ya tenía cola, volvés a esa misma cola. '
            'Tocar otra canción de la lista que ya suena no crea nada nuevo.',
        'Cuando hay 12 colas, se saca la que hace más que no usás.',
      ],
    ),
    ChangelogEntry(
      build: 74,
      title: 'La música ya no queda baja después de un video',
      fixes: [
        'Si una app de video pedía el audio varias veces seguidas, la música '
            'podía quedar más baja para siempre aunque siguiera sonando. Ahora '
            'el volumen siempre vuelve cuando termina la interrupción.',
      ],
    ),
    ChangelogEntry(
      build: 72,
      title: 'Varias colas de reproducción',
      news: [
        'Podés tener varias colas, cada una independiente: con su canción, su '
            'segundo, su aleatorio y su bucle. En la pantalla Cola, tocá una '
            'para pasar a ella y sigue donde la dejaste. Mantené apretada una '
            'para cambiarle el nombre o borrarla.',
        'Al seleccionar canciones, "Reproducir en cola nueva" (en los tres '
            'puntos) las suena aparte sin perder la cola que tenías. "Nueva" '
            'arriba de la Cola crea una vacía.',
      ],
    ),
    ChangelogEntry(
      build: 71,
      title: 'Los botones del widget de atajos ya no se estiran',
      fixes: [
        'Con el widget de atajos a lo ancho de toda la pantalla, los cuatro '
            'botones se veían como óvalos. Ahora mantienen su forma redonda y '
            'se reparten el espacio.',
      ],
    ),
    ChangelogEntry(
      build: 70,
      title: 'El tic de enviar un mensaje ya no mueve la música',
      fixes: [
        'Los sonidos muy cortos (el tic de enviar un mensaje en WhatsApp) '
            'hacían bajar y subir el volumen por algo que ya había terminado. '
            'Ahora la música no se mueve si el sonido dura menos de un '
            'pestañeo.',
        'Con una notificación de verdad baja un poco menos que antes, y ya no '
            'hay nada que configurar: se fue esa opción de Ajustes.',
      ],
    ),
    ChangelogEntry(
      build: 69,
      title: 'La notificación ya no pausa la música',
      fixes: [
        'Tu teléfono avisa de una notificación con el mismo evento que de una '
            'llamada, así que la app pausaba la música unos segundos cada vez. '
            'Ahora baja el volumen y solo pausa si hay una llamada de verdad.',
        'Por lo mismo, el ajuste de cuánto bajar con una notificación '
            'empieza a funcionar: antes ese camino no se usaba nunca.',
      ],
    ),
    ChangelogEntry(
      build: 68,
      title: 'Fuera el fundido entre canciones',
      news: [
        'En Ajustes → Configuración avanzada hay un "Diagnóstico de audio": '
            'muestra qué le avisa Android a la app cuando la música se baja o '
            'se pausa sola. Sirve para saber si algo lo hizo la app o el '
            'sistema.',
      ],
      fixes: [
        'Se quitó el fundido entre canciones. Era la causa de que el audio se '
            'trabara: calculaba el volumen a partir de la posición de la '
            'canción, y si ese cálculo quedaba clavado (al bloquear el '
            'teléfono, por ejemplo) la música seguía corriendo sin que se '
            'oyera nada.',
      ],
    ),
    ChangelogEntry(
      build: 67,
      title: 'Reordenar sin mantener apretado',
      fixes: [
        'Para mover una canción en la cola o en una lista ya no hay que '
            'mantener apretado: se arrastra desde las rayitas y arranca al '
            'toque. La zona del dedo sobre las rayitas también es más grande.',
      ],
    ),
    ChangelogEntry(
      build: 66,
      title: 'Play desde el auricular con la app cerrada',
      fixes: [
        'Si el sistema despierta la app por un botón del auricular, el play '
            'ahora retoma lo último que escuchabas. Antes podía llegar antes '
            'de que la cola estuviera cargada y no sonaba nada.',
      ],
    ),
    ChangelogEntry(
      build: 65,
      title: 'La notificación ya no hace un pozo en la música',
      news: [
        'La música arranca sola al conectar auriculares o un parlante, y '
            'sigue lo último que estabas escuchando aunque hayas cerrado la '
            'app. Se puede apagar en Ajustes → Sonido.',
      ],
      fixes: [
        'Cuando entra una notificación, el volumen ahora baja y vuelve de a '
            'poco en vez de pegar un salto. Y baja menos: 20 % en lugar de '
            '40 %. Si preferís que no baje nada, está la opción "No bajar".',
      ],
    ),
    ChangelogEntry(
      build: 64,
      title: 'Cambiar a aleatorio ya no corta la música',
      fixes: [
        'Activar o desactivar el aleatorio callaba la música un segundo: se '
            'rearmaba la cola entera y la canción se recargaba. Ahora se '
            'reordena alrededor de la que suena, sin tocarla.',
        'El reproductor ya no salta de pista si el archivo está cargando '
            'cerca del final: antes podía confundir una carga lenta con un '
            'cuelgue y pasar a la siguiente sola.',
      ],
    ),
    ChangelogEntry(
      build: 63,
      title: 'Avisos más chicos y más cortos',
      fixes: [
        'Los carteles de confirmación ("se agregó a la lista") ocupaban media '
            'pantalla y tardaban en irse. Ahora son una pastilla chica que '
            'dura un segundo y medio, y los textos son más cortos.',
      ],
    ),
    ChangelogEntry(
      build: 62,
      title: 'Vos elegís cuánto baja la música con una notificación',
      news: [
        'En Ajustes → Sonido: "Bajar el volumen con notificaciones", de 0 a '
            '100 %. Por defecto baja un 40 %, así la notificación se escucha '
            'encima y la música no desaparece.',
      ],
      fixes: [
        'Antes el descuento lo elegía Android por su cuenta y en algunos '
            'teléfonos dejaba la música inaudible. Ahora lo decide la app.',
      ],
    ),
    ChangelogEntry(
      build: 61,
      title: 'Vuelve donde lo dejaste, y los auriculares se reconocen solos',
      fixes: [
        'El ■ de la notificación borraba la sesión antes de cerrar la app: al '
            'volver a entrar no estaba la última canción, ni el aleatorio, ni '
            'el bucle. Ahora se guarda en qué canción y en qué segundo quedó.',
        'El aleatorio y el bucle vuelven como los dejaste aunque no haya cola '
            'para retomar.',
        'La inversión de botones no se activaba al conectar los auriculares '
            'con la app ya abierta: Android no siempre avisa. Ahora la salida '
            'se vuelve a leer en cada botonazo y al volver a la app.',
        'Una notificación dejaba la música inaudible: Android ya baja el '
            'volumen solo y la app lo bajaba otra vez encima.',
      ],
    ),
    ChangelogEntry(
      build: 60,
      title: 'Se terminaron los tirones al abrir el teclado',
      fixes: [
        'Abrir el teclado o recibir una notificación le saca el foco a la '
            'app un instante, y eso disparaba una revisión completa de las '
            'carpetas como si hubieras vuelto de otra app. Ahora solo se '
            'revisa cuando la app estuvo de verdad en segundo plano.',
        'Revisar qué archivos cambiaron bloqueaba la app: se consultaba el '
            'disco de a una canción por vez y sin soltar el hilo principal.',
      ],
    ),
    ChangelogEntry(
      build: 59,
      title: 'La música ya no se corta con las notificaciones',
      fixes: [
        'Cuando entraba una notificación, la música se cortaba por completo '
            'unos segundos. Ahora baja el volumen un momento y sigue.',
        'Escribir en el buscador trababa el audio un instante en bibliotecas '
            'grandes: la búsqueda ahora espera a que sueltes el teclado.',
      ],
    ),
    ChangelogEntry(
      build: 57,
      title: 'El repositorio pasó a llamarse Resonar',
      fixes: [
        'El aviso de versión nueva apuntaba al nombre viejo del repositorio.',
      ],
    ),
    ChangelogEntry(
      build: 54,
      title: 'El botón + ya no tapa nada',
      fixes: [
        'En Listas había dos botones flotantes que quedaban encima del menú '
            'de las listas. Ahora es uno solo y adentro están crear e '
            'importar.',
      ],
    ),
    ChangelogEntry(
      build: 53,
      title: 'El aleatorio y el bucle se quedan puestos',
      news: [
        'Al volver a entrar, el aleatorio y el bucle siguen como los '
            'dejaste. Antes arrancaban siempre apagados.',
      ],
    ),
    ChangelogEntry(
      build: 51,
      title: 'Invertir botones solo en ciertos auriculares',
      news: [
        'La inversión de siguiente y anterior se elige por dispositivo: '
            'se aplica a los auriculares que la necesitan y el parlante '
            'bluetooth sigue funcionando normal.',
      ],
    ),
    ChangelogEntry(
      build: 50,
      title: 'La biblioteca se actualiza sola',
      news: [
        'Las canciones nuevas aparecen sin tener que recargar nada: la app '
            'revisa al abrirla, al volver de otra app y cada tanto mientras '
            'la usás.',
      ],
    ),
    ChangelogEntry(
      build: 48,
      title: 'Ajustes más ordenados',
      news: [
        'Las carpetas de música y las ignoradas tienen su propia pantalla, '
            'con pestañas y el nombre de cada carpeta a la vista.',
        'En Sonido quedan a mano las opciones de siempre; el resto está en '
            '"Configuración avanzada".',
      ],
    ),
    ChangelogEntry(
      build: 47,
      title: 'Novedades y avisos más seguidos',
      news: [
        'Esta pantalla: tocá la versión en Ajustes para ver qué cambió.',
        'Al instalar una versión nueva, las novedades aparecen solas.',
      ],
      fixes: [
        'El aviso de actualización se fija casi en cada arranque; antes '
            'esperaba seis horas y te enterabas tarde.',
      ],
    ),
    ChangelogEntry(
      build: 44,
      title: 'Volumen y versión',
      news: [
        'La música se pausa si bajás el volumen del todo.',
        'Al darle a reproducir con el volumen en cero, sube una rayita.',
        'Apartado "Acerca de" en Ajustes con la versión instalada.',
      ],
    ),
    ChangelogEntry(
      build: 43,
      title: 'Ecualizador propio',
      news: [
        'Ecualizador adentro de la app, con bandas, curvas listas '
            '(Graves, Voces, Agudos…) y refuerzo de volumen.',
      ],
      fixes: [
        'Antes abría el del sistema y hay teléfonos que no traen ninguno.',
      ],
    ),
    ChangelogEntry(
      build: 42,
      title: 'Botón de anterior',
      news: [
        'Pasados 5 segundos, "anterior" reinicia la canción; dentro de los '
            'primeros 5, salta a la pista de antes.',
      ],
    ),
    ChangelogEntry(
      build: 41,
      title: 'Auriculares y notificación',
      news: [
        'Ajuste para invertir siguiente y anterior de los auriculares.',
        'El ■ de la notificación ahora también cierra la app.',
      ],
    ),
    ChangelogEntry(
      build: 39,
      title: 'Aleatorio que no se vuelve loco',
      fixes: [
        'El aleatorio mezcla la cola una sola vez y respeta ese orden. '
            'Antes elegía al azar en cada salto y había canciones que no '
            'sonaban nunca.',
        'La cola que ves es la que va a sonar, y la podés reordenar.',
      ],
    ),
    ChangelogEntry(
      build: 38,
      title: 'Selección más clara',
      fixes: [
        'Al elegir canciones, la tilde va a la derecha y la carátula queda '
            'a la vista.',
      ],
    ),
    ChangelogEntry(
      build: 37,
      title: 'Listas con opciones',
      news: [
        'Mantené apretada una canción de una lista para elegir varias.',
        'Menú por canción: reproducir a continuación, a la cola, a otra '
            'lista, favorita, género, mover al principio o al final, quitar.',
      ],
    ),
    ChangelogEntry(
      build: 35,
      title: 'Widgets presentables',
      fixes: [
        'La carátula del widget salía como un cuadrado de color sólido.',
        'Botones al costado del texto: entra bien en dos celdas.',
      ],
    ),
    ChangelogEntry(
      build: 34,
      title: 'Widgets a tu color',
      fixes: [
        'Los widgets ignoraban el color de acento y quedaban naranjas.',
        'Vista previa de verdad en el selector de widgets de Android.',
      ],
    ),
    ChangelogEntry(
      build: 33,
      title: 'Descargas que avisan',
      fixes: [
        'La descarga de actualizaciones se quedaba colgada sin decir nada. '
            'Ahora muestra los MB, el motivo si falla, y deja reintentar.',
      ],
    ),
    ChangelogEntry(
      build: 32,
      title: 'Widgets a gusto',
      news: [
        'Fondo del widget oscuro, claro, de acento o con la carátula, con '
            'la opacidad que quieras.',
      ],
      fixes: [
        'Si una canción se trababa en el último segundo, ahora pasa sola.',
      ],
    ),
    ChangelogEntry(
      build: 30,
      title: 'Widgets de pantalla de inicio',
      news: [
        'Widget con carátula y controles, y otro con atajos: seguir, todo '
            'al azar, favoritas y buscar.',
      ],
    ),
    ChangelogEntry(
      build: 29,
      title: 'Arreglo del cierre al abrir',
      fixes: [
        'La app se cerraba al abrirla por una librería de carátulas que '
            'pedía permisos de fotos y videos que no hacían falta.',
      ],
    ),
    ChangelogEntry(
      build: 25,
      title: 'Temas, Sonando y resumen',
      news: [
        'Temas claro, oscuro y AMOLED, con ocho colores de acento.',
        '"Sonando" toma el color de la carátula; se desliza para cambiar de '
            'canción y la letra se abre a pantalla completa.',
        'Listas automáticas: Más escuchadas, Agregadas recientemente y '
            'Redescubrí, más "Tu resumen" de escucha.',
        'Fundido entre canciones.',
      ],
    ),
    ChangelogEntry(
      build: 19,
      title: 'Listas y actualizaciones',
      news: [
        'Cambiarle el nombre a una lista.',
        'Las actualizaciones se descargan e instalan desde la app.',
      ],
    ),
  ];

  static int get latestBuild => entries.isEmpty ? 0 : entries.first.build;
}
