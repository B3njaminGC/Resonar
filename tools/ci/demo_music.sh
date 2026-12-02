#!/usr/bin/env bash
# Genera música de prueba INVENTADA (artistas, discos y carátulas ficticios) para
# sacar capturas de la app sin mostrar ninguna biblioteca personal.
# Deja los archivos en demo-music/{Music,Download}.
set -u
ROOT=demo-music
rm -rf "$ROOT"
mkdir -p "$ROOT/Music" "$ROOT/Download/Snaptube" "$ROOT/covers"

# artista | disco | género | color1 | color2 | carpeta | canciones (separadas por ;)
ALBUMS=(
  "Luna Marea|Costa Lejana|Pop|ff5f6d|ffc371|Music|Marea Alta;Sal en la piel;Postal de enero"
  "Los Faroles|Noches de Barrio|Cumbia|11998e|38ef7d|Music|Farol prendido;Baile de esquina;Verano eterno"
  "Nube Eléctrica|Señal|Electrónica|4776e6|8e54e9|Music|Frecuencia;Neón;Modo avión"
  "Dr. Cassette|Lado B|Lo-fi|f7971e|ffd200|Music|Café con lluvia;Siesta de domingo;Cinta gastada"
  "Violeta Quiroga Trío|Camino de Tierra|Folklore|834d9b|d04ed6|Music|Zamba del viajero;Chacarera para vos;Atardecer en la quebrada"
  "Piedra Libre|Ruido Blanco|Rock|cb2d3e|ef473a|Snaptube|Ruta 40;Amplificador;Último tren"
  "Mapa Mudo|Aeropuerto|Indie|2193b0|6dd5ed|Snaptube|Sala de embarque;Equipaje de mano;Despegue"
  "Sol de Invierno|Brasas|Pop|ee0979|ff6a00|Snaptube|Chimenea;Bufanda;Cielo gris"
)

n=0
for line in "${ALBUMS[@]}"; do
  IFS='|' read -r artist album genre c0 c1 folder tracks <<<"$line"
  cover="$ROOT/covers/$n.jpg"
  # Carátula: degradé de dos colores (si el filtro no existe, un color liso).
  ffmpeg -loglevel error -y -f lavfi \
    -i "gradients=s=600x600:c0=0x$c0:c1=0x$c1:x0=0:y0=0:x1=600:y1=600:d=1" \
    -frames:v 1 "$cover" 2>/dev/null \
  || ffmpeg -loglevel error -y -f lavfi -i "color=c=0x$c0:s=600x600:d=1" \
    -frames:v 1 "$cover"
  IFS=';' read -ra titles <<<"$tracks"
  track=0
  for title in "${titles[@]}"; do
    track=$((track + 1))
    n=$((n + 1))
    freq=$((220 + n * 23))
    dur=$((150 + (n * 37) % 110))
    safe_artist=$(printf '%s' "$artist" | iconv -f UTF-8 -t ASCII//TRANSLIT 2>/dev/null | tr -cd 'A-Za-z0-9 .')
    safe_title=$(printf '%s' "$title" | iconv -f UTF-8 -t ASCII//TRANSLIT 2>/dev/null | tr -cd 'A-Za-z0-9 ')
    [ -z "$safe_title" ] && safe_title="tema $n"
    if [ "$folder" = "Music" ]; then
      dest="$ROOT/Music/${safe_artist:-artista}"
    else
      dest="$ROOT/Download/Snaptube"
    fi
    mkdir -p "$dest"
    out="$dest/$safe_artist - $safe_title.mp3"
    ffmpeg -loglevel error -y -f lavfi -i "sine=frequency=$freq:duration=$dur" \
      -i "$cover" -map 0:a -map 1:v -c:a libmp3lame -b:a 48k -ac 1 -c:v mjpeg \
      -id3v2_version 3 -metadata:s:v title="Cover" -metadata:s:v comment="Cover (front)" \
      -metadata title="$title" -metadata artist="$artist" -metadata album="$album" \
      -metadata genre="$genre" -metadata track="$track/${#titles[@]}" "$out" \
      || echo "ffmpeg falló: $out"
    # Una canción repetida (otro nombre, mismo archivo), como una descarga duplicada.
    if [ "$title" = "Marea Alta" ]; then
      cp "$out" "$ROOT/Download/Luna Marea - Marea Alta (1).mp3"
    fi
  done
done
find "$ROOT" -name '*.mp3' | wc -l
