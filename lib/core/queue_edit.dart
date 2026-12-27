/// Dónde queda la canción que suena (estaba en [current]) después de mover la
/// de [from] a [to] dentro de la cola.
int indexAfterMove(int current, int from, int to) {
  if (current == from) return to;
  if (from < current && to >= current) return current - 1;
  if (from > current && to <= current) return current + 1;
  return current;
}
