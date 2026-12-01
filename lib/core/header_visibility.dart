/// Si la barra del título tiene que mostrarse (`true`), esconderse (`false`)
/// o quedarse como está (`null`) después de un desplazamiento de [delta]
/// (positivo = la lista baja).
///
/// Una lista corta nunca esconde la barra: al esconderla la lista pasaría a
/// entrar entera, perdería el scroll y la barra empezaría a parpadear.
bool? headerVisibilityFor({
  required double pixels,
  required double maxScrollExtent,
  required double delta,
  bool alwaysVisible = false,
  bool scrollbarDragging = false,
}) {
  // Mientras se arrastra la barra rápida la barra de arriba no se mueve: al
  // esconderse o mostrarse cambia el alto de la lista, la pista de la barra
  // se corre y la lista pega saltos de decenas de canciones.
  if (scrollbarDragging) return null;
  if (alwaysVisible || pixels <= 0) return true;
  if (pixels >= maxScrollExtent) return null;
  if (delta > 2 && maxScrollExtent > 240) return false;
  if (delta < -2) return true;
  return null;
}
