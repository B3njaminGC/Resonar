import 'dart:math' as math;

/// Orden nuevo para la vuelta siguiente del aleatorio: la canción que suena
/// ([currentIndex]) pasa a ser la primera y el resto se mezcla de nuevo.
///
/// Sin esto, con repetir cola, el reproductor da la vuelta en el mismo orden y
/// la lista se escucha igual una y otra vez.
List<T> reshuffledFrom<T>(List<T> queue, int currentIndex, math.Random random) {
  if (currentIndex < 0 || currentIndex >= queue.length) {
    return List<T>.of(queue)..shuffle(random);
  }
  final rest = <T>[
    for (var i = 0; i < queue.length; i++)
      if (i != currentIndex) queue[i],
  ]..shuffle(random);
  return [queue[currentIndex], ...rest];
}

/// Si al empezar la canción [index] hay que volver a mezclar: con aleatorio y
/// repetir cola, cuando arranca la última (así la vuelta ya viene nueva).
bool shouldReshuffleOnLast({
  required bool shuffle,
  required bool loopAll,
  required int length,
  required int index,
}) => shuffle && loopAll && length > 2 && index == length - 1;

/// Mezcla [files] para empezar otra vuelta cuando la cola terminó, sin que
/// arranque con [justPlayed] (la que acaba de sonar) si hay otra para elegir.
List<T> shuffledAfterEnd<T>(List<T> queue, T justPlayed, math.Random random) {
  final next = List<T>.of(queue)..shuffle(random);
  if (next.length > 1 && next.first == justPlayed) {
    final swap = 1 + random.nextInt(next.length - 1);
    final first = next[0];
    next[0] = next[swap];
    next[swap] = first;
  }
  return next;
}
