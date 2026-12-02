#!/usr/bin/env python3
"""Maneja la app en un emulador con adb y saca capturas de pantalla.

Busca los elementos por su texto (uiautomator dump: Flutter publica sus
etiquetas de accesibilidad), así no depende de coordenadas. Cada paso es
independiente: si uno falla se anota y se sigue con el resto.
"""
import os
import re
import subprocess
import sys
import time
import traceback
import unicodedata
import xml.etree.ElementTree as ET

OUT = os.environ.get("OUT", "screens-out")
os.makedirs(OUT, exist_ok=True)
_log = open(os.path.join(OUT, "pasos.txt"), "a", encoding="utf-8")
SHOTS = []


def log(msg):
    print(msg, flush=True)
    _log.write(msg + "\n")
    _log.flush()


def adb(*args, timeout=90):
    return subprocess.run(["adb", *args], capture_output=True, timeout=timeout).stdout


def sh(*args):
    adb("shell", *args)


def norm(s):
    """Minúsculas, sin acentos y con los espacios normalizados."""
    s = unicodedata.normalize("NFD", (s or "").lower())
    s = "".join(c for c in s if unicodedata.category(c) != "Mn")
    return " ".join(s.split())


def dump():
    raw = adb("exec-out", "uiautomator", "dump", "/dev/tty").decode("utf-8", "replace")
    start, end = raw.find("<?xml"), raw.rfind("</hierarchy>")
    if start < 0 or end < 0:
        return []
    try:
        root = ET.fromstring(raw[start : end + len("</hierarchy>")])
    except ET.ParseError:
        return []
    nodes = []
    for n in root.iter("node"):
        b = re.findall(r"\d+", n.get("bounds", ""))
        if len(b) != 4:
            continue
        l, t, r, bt = map(int, b)
        if r <= l or bt <= t:
            continue
        nodes.append(
            {
                "text": n.get("text", ""),
                "desc": n.get("content-desc", ""),
                "l": l, "t": t, "r": r, "b": bt,
                "checked": n.get("checked") == "true",
                "cls": n.get("class", ""),
            }
        )
    return nodes


def matches(node, label, exact):
    want = norm(label)
    first_line = norm((node["desc"] or "").split("\n")[0])
    for cand in (norm(node["text"]), norm(node["desc"]), first_line):
        if not cand:
            continue
        if exact and cand == want:
            return True
        if not exact and want in cand:
            return True
    return False


def find(label, exact=False, nodes=None):
    nodes = dump() if nodes is None else nodes
    found = [n for n in nodes if matches(n, label, exact)]
    found.sort(key=lambda n: (n["t"], n["l"]))
    return found


def find_edit(timeout=8):
    """El primer campo de texto en pantalla (Flutter no le pone etiqueta)."""
    end = time.time() + timeout
    while time.time() < end:
        edits = [n for n in dump() if "EditText" in n["cls"]]
        if edits:
            return sorted(edits, key=lambda n: n["t"])[0]
        time.sleep(0.8)
    return None


def wait_for(label, timeout=15, exact=False):
    end = time.time() + timeout
    while time.time() < end:
        found = find(label, exact)
        if found:
            return found
        time.sleep(0.8)
    return []


def center(n):
    return (n["l"] + n["r"]) // 2, (n["t"] + n["b"]) // 2


def tap_xy(x, y):
    sh("input", "tap", str(x), str(y))


def tap(label, timeout=10, exact=False, pick="first"):
    found = wait_for(label, timeout, exact)
    if not found:
        raise RuntimeError(f"no encontré '{label}'")
    n = {"first": found[0], "last": found[-1]}[pick]
    tap_xy(*center(n))
    time.sleep(1.2)
    return n


def long_press(label, timeout=10, exact=False):
    found = wait_for(label, timeout, exact)
    if not found:
        raise RuntimeError(f"no encontré '{label}'")
    x, y = center(found[0])
    sh("input", "swipe", str(x), str(y), str(x), str(y), "900")
    time.sleep(1.2)


def swipe(x1, y1, x2, y2, ms=450):
    sh("input", "swipe", str(x1), str(y1), str(x2), str(y2), str(ms))
    time.sleep(0.8)


def back():
    sh("input", "keyevent", "4")
    time.sleep(1.0)


def type_text(text):
    sh("input", "text", text.replace(" ", "%s"))
    time.sleep(0.6)


def enter():
    sh("input", "keyevent", "66")
    time.sleep(1.2)


def shot(name):
    time.sleep(1.0)
    data = adb("exec-out", "screencap", "-p")
    path = os.path.join(OUT, f"{name}.png")
    with open(path, "wb") as f:
        f.write(data)
    SHOTS.append(name)
    log(f"  captura: {name} ({len(data) // 1024} KB)")


def ensure_main():
    """Vuelve a la pantalla con la barra de abajo (Biblioteca/Buscar/Sonando/Cola)."""
    for _i in range(4):
        nodes = dump()
        if not nodes:
            return  # "Sonando" con música: Android no la deja leer, pero tiene la barra
        if find("Sonando", exact=True, nodes=nodes):
            return
        back()


def step(title, main=True):
    def wrap(fn):
        log(f"== {title}")
        try:
            if find("scrim"):  # un diálogo o menú quedó abierto del paso anterior
                back()
            if main and title not in ("Bienvenida", "Esperar la biblioteca"):
                ensure_main()
            fn()
        except Exception as error:  # noqa: BLE001
            log(f"  FALLÓ: {error}")
            log(traceback.format_exc().splitlines()[-2])
            try:
                seen = [norm(n["text"] or n["desc"]).replace("\n", " ")[:40] for n in dump()]
                log("  en pantalla: " + " | ".join(s for s in seen if s)[:700])
            except Exception:  # noqa: BLE001
                pass
            try:
                shot("error_" + re.sub(r"\W+", "_", title.lower())[:40])
            except Exception:  # noqa: BLE001
                pass
        return fn

    return wrap


def screen_size():
    out = adb("shell", "wm", "size").decode()
    m = re.search(r"(\d+)x(\d+)", out)
    return (int(m.group(1)), int(m.group(2))) if m else (1080, 2400)


W, H = screen_size()


def scroll_down(times=1):
    for _ in range(times):
        swipe(W // 2, int(H * 0.72), W // 2, int(H * 0.30))


def scroll_up(times=1):
    for _ in range(times):
        swipe(W // 2, int(H * 0.30), W // 2, int(H * 0.72))


def to_top():
    scroll_up(5)


def find_scrolling(label, tries=8, exact=False):
    """Busca un texto bajando de a poco la lista; devuelve el nodo o None."""
    to_top()
    for _ in range(tries):
        found = find(label, exact)
        if found:
            return found[0]
        scroll_down()
    return None


def dismiss_popups():
    """Cierra avisos que pueden tapar la pantalla (batería, novedades, etc.)."""
    for label in ("Wait", "Esperar", "Ahora no", "Más tarde", "Omitir", "Cerrar", "Entendido"):
        found = find(label, exact=True)
        if found:
            tap_xy(*center(found[0]))
            time.sleep(1.0)
            return label
    return None


NAV_INDEX = {"Biblioteca": 0, "Buscar": 1, "Sonando": 2, "Cola": 3}


def frac_tap(fx, fy):
    tap_xy(int(W * fx), int(H * fy))
    time.sleep(1.2)


def nav(label):
    found = wait_for(label, 4)
    if found:
        n = max(found, key=lambda x: x["t"])  # la de abajo del todo
        tap_xy(*center(n))
    else:
        # En "Sonando" con música Android no deja leer la pantalla: se toca la
        # barra de abajo por posición (cuatro botones iguales).
        frac_tap(NAV_INDEX[label] * 0.25 + 0.125, 0.935)
    time.sleep(1.5)


# Botones de "Sonando" (por posición, por lo mismo).
HEART = (0.884, 0.651)
NEXT = (0.68, 0.83)
REPEAT = (0.84, 0.83)
OPTIONS = (0.88, 0.144)


def tab(label):
    tap(label, exact=True)


# ---------------------------------------------------------------- flujo


def run():
    # Primera apertura: bienvenida.
    @step("Bienvenida")
    def _():
        for _i in range(5):
            dismiss_popups()
            if wait_for("Comenzar a escuchar", 15):
                break
        shot("01_bienvenida")
        for _i in range(4):
            tap("Comenzar a escuchar")
            time.sleep(2)
            if not find("Comenzar a escuchar"):
                break

    @step("Esperar la biblioteca")
    def _():
        pressed = False
        for _i in range(40):
            dismiss = dismiss_popups()
            if dismiss:
                log(f"  cerré un aviso: {dismiss}")
            if find("25 canciones") or find("Amplificador"):
                return
            empty = find("Buscar música en el dispositivo", exact=False)
            if empty and not pressed and find("Tu biblioteca está vacía"):
                tap_xy(*center(empty[0]))
                pressed = True
                log("  toqué 'Buscar música en el dispositivo'")
            time.sleep(2)
        raise RuntimeError("la biblioteca no apareció")

    def set_dark(want, take_shot=None):
        nav("Biblioteca")
        tap("Menú", exact=True)
        time.sleep(1.0)
        nodes = [n for n in dump() if "modo oscuro" in norm(n["text"] + " " + n["desc"])]
        if not nodes:
            raise RuntimeError("no encontré el interruptor de modo oscuro")
        if nodes[0]["checked"] != want:
            tap_xy(*center(nodes[0]))
            time.sleep(2.0)
        if take_shot:
            shot(take_shot)
        back()  # cierra el menú
        time.sleep(1.0)

    @step("Modo oscuro")
    def _():
        set_dark(True, "23_menu_lateral")

    @step("Biblioteca: canciones")
    def _():
        shot("02_biblioteca_canciones")

    @step("Barra rápida")
    def _():
        swipe(W // 2, int(H * 0.6), W // 2, int(H * 0.45), 300)
        shot("03_barra_rapida_visible")
        x = W - 40
        sh("input", "motionevent", "DOWN", str(x), str(int(H * 0.22)))
        sh("input", "motionevent", "MOVE", str(x), str(int(H * 0.40)))
        time.sleep(0.5)
        shot("04_barra_rapida_arrastrando")
        sh("input", "motionevent", "UP", str(x), str(int(H * 0.40)))
        to_top()

    @step("Hoja de una canción")
    def _():
        to_top()
        long_press("Amplificador")
        shot("05_menu_cancion")
        back()

    def make_playlist(name, songs, shot_prefix):
        to_top()
        n = find_scrolling(songs[0])
        if not n:
            raise RuntimeError(f"no encontré {songs[0]}")
        x, y = center(n)
        sh("input", "swipe", str(x), str(y), str(x), str(y), "900")
        time.sleep(1.2)
        tap("Seleccionar", exact=True)
        for title in songs[1:]:
            n = find_scrolling(title)
            if not n:
                log(f"  no encontré {title}")
                continue
            tap_xy(*center(n))
            time.sleep(0.6)
        shot(shot_prefix)
        tap("Añadir a lista")
        time.sleep(1.5)
        field = find_edit()
        if not field:
            raise RuntimeError("no encontré el campo para nombrar la lista")
        tap_xy(*center(field))
        time.sleep(0.8)
        type_text(name)
        if find("Crear lista y añadir canción"):
            tap("Crear lista y añadir canción")
        else:
            enter()
        time.sleep(2.0)

    @step("Lista: Viaje en ruta")
    def _():
        make_playlist(
            "Viaje en ruta",
            ["Ruta 40", "Zamba del viajero", "Sala de embarque", "Despegue",
             "Marea Alta", "Último tren"],
            "06_seleccion_multiple",
        )

    @step("Lista: Para concentrarse")
    def _():
        make_playlist(
            "Para concentrarse",
            ["Café con lluvia", "Siesta de domingo", "Frecuencia", "Neón", "Cinta gastada"],
            "07_seleccion_otra_lista",
        )

    @step("Listas")
    def _():
        tab("Listas")
        shot("08_listas")
        tap("Viaje en ruta")
        time.sleep(2)
        shot("09_lista_detalle")

    @step("Reproducir la lista y favoritas")
    def _():
        nav("Biblioteca")
        tab("Listas")
        tap("Viaje en ruta")
        time.sleep(2)
        tap("Reproducir", exact=True)
        time.sleep(3)
        ensure_main()  # la lista es una pantalla aparte
        nav("Sonando")
        time.sleep(2)
        shot("10_sonando")
        for _i in range(4):
            frac_tap(*HEART)
            frac_tap(*NEXT)
            time.sleep(1.5)
        frac_tap(*HEART)
        shot("11_sonando_favorita")

    @step("Cola")
    def _():
        nav("Cola")
        time.sleep(3)
        shot("12_cola")
        nav("Sonando")
        frac_tap(*REPEAT)
        nav("Cola")
        time.sleep(4)
        shot("12b_cola_dar_la_vuelta")

    @step("Opciones de reproducción")
    def _():
        nav("Sonando")
        frac_tap(*OPTIONS)
        shot("13_opciones_reproduccion")
        back()

    @step("Minirreproductor")
    def _():
        nav("Biblioteca")
        time.sleep(1.5)
        tab("Canciones")
        shot("14_minirreproductor")

    @step("Favoritas")
    def _():
        tab("Favoritas")
        shot("15_favoritas")

    for label, name in (("Artistas", "16_artistas"), ("Álbumes", "17_albumes"),
                        ("Géneros", "18_generos"), ("Orígenes", "19_origenes")):
        @step(label)
        def _(label=label, name=name):
            tab(label)
            time.sleep(1.2)
            shot(name)

    @step("Detalle de un álbum")
    def _():
        tab("Álbumes")
        tap("Costa Lejana")
        time.sleep(2)
        shot("20_album_detalle")
        back()

    @step("Tu resumen")
    def _():
        nav("Biblioteca")
        tab("Listas")
        tap("Tu resumen")
        time.sleep(3)
        shot("20b_tu_resumen")
        back()

    @step("Buscar")
    def _():
        nav("Buscar")
        time.sleep(1.0)
        shot("21_buscar_vacio")
        field = find_edit()
        if field:
            tap_xy(*center(field))
        else:
            tap_xy(W // 2, int(H * 0.12))
        time.sleep(0.8)
        type_text("luna")
        time.sleep(1.5)
        shot("22_buscar_resultados")
        sh("input", "keyevent", "111")  # cierra el teclado

    @step("Ajustes", main=False)
    def _():
        nav("Biblioteca")
        tap("Menú", exact=True)
        time.sleep(1.0)
        tap("Ajustes", exact=True)
        time.sleep(2)
        shot("24_ajustes_1")
        for i in range(2, 6):
            scroll_down()
            shot(f"24_ajustes_{i}")
        to_top()

    @step("Ecualizador", main=False)
    def _():
        n = find_scrolling("Ecualizador", exact=True)
        if not n:
            raise RuntimeError("no encontré Ecualizador")
        tap_xy(*center(n))
        time.sleep(2)
        shot("25_ecualizador")
        back()

    @step("Canciones repetidas", main=False)
    def _():
        n = find_scrolling("Canciones repetidas")
        if not n:
            raise RuntimeError("no encontré Canciones repetidas")
        tap_xy(*center(n))
        for _i in range(10):
            if find("Me quedo con esta"):
                break
            time.sleep(2)
        shot("26_canciones_repetidas")
        back()

    @step("Novedades", main=False)
    def _():
        n = find_scrolling("Qué hay de nuevo")
        if n:
            tap_xy(*center(n))
            time.sleep(2)
            shot("27_novedades")
            back()
        back()

    @step("Tema claro")
    def _():
        set_dark(False)
        nav("Biblioteca")
        tab("Canciones")
        shot("28_claro_canciones")
        nav("Sonando")
        shot("29_claro_sonando")
        nav("Cola")
        shot("30_claro_cola")
        set_dark(True)

    log("== listo: " + ", ".join(SHOTS))


if __name__ == "__main__":
    run()
