#!/usr/bin/env bash
# Instala la app en el emulador con música de prueba y saca capturas de todas
# las pantallas (ver shots.py). Deja todo en screens-out/.
set -u
PKG=com.b3njamingc.play_music_app
OUT=screens-out
mkdir -p "$OUT"

bash tools/ci/demo_music.sh

# Barra de estado limpia: hora fija, batería llena, wifi con señal, sin avisos.
adb shell settings put global sysui_demo_allowed 1
for cmd in \
  "-e command enter" \
  "-e command clock -e hhmm 1200" \
  "-e command battery -e level 100 -e plugged false" \
  "-e command network -e wifi show -e level 4 -e mobile hide" \
  "-e command notifications -e visible false"; do
  adb shell am broadcast -a com.android.systemui.demo $cmd >/dev/null
done
adb shell cmd uimode night yes
# Un aviso de "no responde" del emulador (lento) tapa la app y bloquea los toques.
adb shell settings put global hide_error_dialogs 1

adb install -r app.apk
adb shell pm grant $PKG android.permission.READ_MEDIA_AUDIO || true
adb shell pm grant $PKG android.permission.POST_NOTIFICATIONS || true

adb push demo-music/Music/. /sdcard/Music/ >/dev/null
adb shell mkdir -p /sdcard/Download/Snaptube
adb push demo-music/Download/. /sdcard/Download/ >/dev/null
for f in $(adb shell "find /sdcard/Music /sdcard/Download -name '*.mp3'" | tr -d '\r' | tr ' ' '#'); do
  p=$(printf '%s' "$f" | tr '#' ' ')
  adb shell "am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE -d 'file://$p'" >/dev/null
done

# Que el sistema termine de indexar antes de abrir la app.
sleep 25
adb logcat -c
adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null
sleep 8
python3 tools/ci/shots.py
adb logcat -d > "$OUT/logcat.txt"
exit 0
