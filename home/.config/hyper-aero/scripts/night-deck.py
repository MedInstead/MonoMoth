#!/usr/bin/env python3

import os
import sys
import json
import math
import time
import fcntl
import shutil
import datetime
import subprocess
from aero_i18n import t as _t

sys.path.insert(0, os.path.join(os.path.expanduser("~"), ".config", "hyper-aero", "scripts"))
try:
    import aero_tint
except ImportError:
    aero_tint = None

HOME = os.path.expanduser("~")
AERO = os.path.join(HOME, ".config", "hyper-aero")
THEME = os.path.join(AERO, "theme")
MODE = os.path.join(THEME, "mode")
STATE = os.path.join(THEME, "state.json")
CONFIG = os.path.join(THEME, "config.json")
WALL = os.path.join(AERO, "wallpapers")
RUN = os.environ.get("XDG_RUNTIME_DIR") or os.path.join(os.path.expanduser("~"), ".cache", "hyper-aero")
os.makedirs(RUN, exist_ok=True)
LOG = os.path.join(RUN, "night-deck.log")

DEFAULTS = {"lat": 0.0, "lon": round(-time.timezone / 3600.0 * 15.0, 2), "warm_kelvin": 4200, "warm_enabled": True,
            "night_offset_min": 0, "day_offset_min": 0}

ICON_DAY = "\U000f0599"
ICON_NIGHT = "\U000f0594"


def log(msg):
    try:
        with open(LOG, "a", encoding="utf-8") as f:
            f.write(f"{time.strftime('%H:%M:%S')} {msg}\n")
    except OSError:
        pass


def sh(args, timeout=20, **kw):
    try:
        return subprocess.run(args, capture_output=True, text=True, timeout=timeout, **kw)
    except (OSError, subprocess.TimeoutExpired) as e:
        log(f"{args[0]}: {e}")
        return None


def has(cmd):
    return shutil.which(cmd) is not None


def load_json(path, default):
    try:
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
        return data if isinstance(data, dict) else default
    except (OSError, ValueError):
        return default


def save_json(path, data):
    tmp = path + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=2)
    os.replace(tmp, path)


def config():
    cfg = dict(DEFAULTS)
    cfg.update(aero_place.zone_place())
    cfg.update(load_json(CONFIG, {}))
    return cfg


def current_mode():
    try:
        with open(MODE, encoding="utf-8") as f:
            return "night" if f.read().strip() == "night" else "day"
    except OSError:
        return "day"


def sun_times(day, lat, lon):
    n = day.timetuple().tm_yday
    g = 2 * math.pi / 365 * (n - 1)
    eqtime = 229.18 * (0.000075 + 0.001868 * math.cos(g) - 0.032077 * math.sin(g)
                       - 0.014615 * math.cos(2 * g) - 0.040849 * math.sin(2 * g))
    decl = (0.006918 - 0.399912 * math.cos(g) + 0.070257 * math.sin(g) - 0.006758 * math.cos(2 * g)
            + 0.000907 * math.sin(2 * g) - 0.002697 * math.cos(3 * g) + 0.00148 * math.sin(3 * g))
    phi = math.radians(lat)
    x = math.cos(math.radians(90.833)) / (math.cos(phi) * math.cos(decl)) - math.tan(phi) * math.tan(decl)
    x = max(-1.0, min(1.0, x))
    ha = math.degrees(math.acos(x))
    midnight = datetime.datetime(day.year, day.month, day.day, tzinfo=datetime.timezone.utc).timestamp()
    sunrise = midnight + (720 - 4 * (lon + ha) - eqtime) * 60
    sunset = midnight + (720 - 4 * (lon - ha) - eqtime) * 60
    return sunrise, sunset


def day_bounds(now, cfg):
    local = datetime.datetime.fromtimestamp(now).date()
    out = {}
    for delta in (-1, 0, 1):
        d = local + datetime.timedelta(days=delta)
        sr, ss = sun_times(d, cfg["lat"], cfg["lon"])
        out[delta] = (sr + cfg["day_offset_min"] * 60, ss + cfg["night_offset_min"] * 60)
    return out


def schedule(now=None, cfg=None):
    now = now or time.time()
    cfg = cfg or config()
    b = day_bounds(now, cfg)
    sr, ss = b[0]
    if now < sr:
        return "night", sr
    if now < ss:
        return "day", ss
    return "night", b[1][0]


def warm_factor(now, cfg):
    b = day_bounds(now, cfg)
    sr, ss = b[0]
    if now < sr - 1800:
        return 1.0
    if now < sr + 1800:
        return max(0.0, min(1.0, (sr + 1800 - now) / 3600))
    if now < ss:
        return 0.0
    return max(0.0, min(1.0, (now - ss) / 3600))


def next_warm_end(now, cfg):
    b = day_bounds(now, cfg)
    for delta in (0, 1):
        end = b[delta][0] + 1800
        if end > now:
            return end
    return now + 86400


ACCENT_FILE = os.path.join(os.path.expanduser("~"), ".config", "hyper-aero", "theme", "accent")
ACCENTS = ["blue", "red", "green", "black"]
ACCENT_NAMES = {"blue": _t("AZUL"), "red": _t("ROJO"), "green": _t("VERDE"), "black": _t("NEGRO")}


def current_accent():
    try:
        with open(ACCENT_FILE, encoding="utf-8") as f:
            v = f.read().strip()
    except OSError:
        return "blue"
    custom = bool(aero_tint and hasattr(aero_tint, "valid") and aero_tint.valid(v))
    return v if (v in ACCENTS or custom) and (v == "blue" or aero_tint) else "blue"


def ensure_layout():
    os.makedirs(THEME, exist_ok=True)


def point_current(mode):
    with open(MODE, "w", encoding="utf-8") as f:
        f.write(mode + "\n")


def profile_still():
    try:
        with open(os.path.join(AERO, "profile.json"), encoding="utf-8") as f:
            return json.load(f).get("wallpaper") == "still"
    except (OSError, ValueError, AttributeError):
        return False


def wall_path(mode):
    night = os.path.join(WALL, "aero-motion-night.mp4")
    day = os.path.join(WALL, "aero-motion.mp4")
    path = night if mode == "night" and os.path.isfile(night) else day
    acc = current_accent()
    if acc != "blue":
        own = os.path.join(WALL, f"aero-{acc}-{mode}.mp4")
        if os.path.isfile(own):
            path = own
    try:
        with open(os.path.join(THEME, "wallpaper"), encoding="utf-8") as f:
            wid = f.read().strip()
    except OSError:
        wid = ""
    if wid and wid != "auto" and "/" not in wid:
        own = os.path.join(WALL, "custom", wid, f"{mode}.mp4")
        if os.path.isfile(own):
            path = own
    if profile_still() or not os.path.isfile(path):
        still = os.path.splitext(path)[0] + ".jpg"
        if os.path.isfile(still):
            path = still
    return path


import aero_place
import kde_look


def step_colors(mode): kde_look.apply_colors(current_accent(), mode)
def step_glass(mode): kde_look.apply_glass(current_accent(), mode)
def step_frames(mode): kde_look.apply_frames(current_accent(), mode)
def step_icons(mode): kde_look.apply_icons(current_accent(), mode)
def step_terminal(mode): kde_look.apply_terminal(current_accent(), mode)
def step_picture(mode): kde_look.wallpaper(wall_path(mode))


def step_programs(mode): kde_look.apply_programs(current_accent(), mode)
def step_screens(mode): kde_look.apply_screens(current_accent(), mode, wall_path(mode))
STEPS = [step_picture, step_colors, step_glass, step_frames, step_icons, step_terminal, step_programs, step_screens]


def notify(title, body, low=False):
    if has("notify-send"):
        args = ["notify-send", "-a", "NIGHT DECK", title, body]
        if low:
            args[1:1] = ["-u", "low"]
        sh(args)


def look_name(accent):
    """the name the look was saved under, or the color"""
    try:
        with open(os.path.join(THEME, "wallpaper"), encoding="utf-8") as f:
            wid = f.read().strip()
        with open(os.path.join(AERO, "studio", "themes.json"), encoding="utf-8") as f:
            for t in json.load(f):
                if t.get("accent") == accent and t.get("wallpaper") == wid:
                    return str(t["name"]).upper()
    except (OSError, ValueError, AttributeError, KeyError, TypeError):
        pass
    return ACCENT_NAMES.get(accent, "CUSTOM")


def link_wallpaper(name):
    if os.environ.get("AERO_KEEP_WALL"):
        return
    wid = "auto"
    if name not in ("blue", "red", "green", "black"):
        try:
            with open(os.path.join(AERO, "studio", "themes.json"), encoding="utf-8") as f:
                items = json.load(f)
            for t in items:
                if isinstance(t, dict) and t.get("accent") == name and t.get("wallpaper"):
                    wid = str(t["wallpaper"])
                    break
        except (OSError, ValueError):
            pass
    try:
        os.makedirs(THEME, exist_ok=True)
        with open(os.path.join(THEME, "wallpaper.tmp"), "w", encoding="utf-8") as f:
            f.write(wid + "\n")
        os.replace(os.path.join(THEME, "wallpaper.tmp"), os.path.join(THEME, "wallpaper"))
    except OSError as e:
        log(f"link_wallpaper: {e}")

def set_accent(name, mode=None):
    if name == "next":
        cur = current_accent()
        name = ACCENTS[(ACCENTS.index(cur) + 1) % len(ACCENTS)] if cur in ACCENTS else "blue"
    if name not in ACCENTS and not (aero_tint and hasattr(aero_tint, "valid") and aero_tint.valid(name)):
        print("temas: " + ", ".join(ACCENTS) + ", next")
        return 1
    if name != "blue" and not aero_tint:
        notify(_t("◢ TEMAS"), _t("Falta aero_tint.py en ~/.config/hyper-aero/scripts"), low=True)
        return 1
    tmp = ACCENT_FILE + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        f.write(name + "\n")
    os.replace(tmp, ACCENT_FILE)
    link_wallpaper(name)
    if mode in ("day", "night") and mode != current_mode():
        st = load_json(STATE, {})
        _, nxt = schedule(time.time())
        if mode == schedule(time.time())[0]:
            st.pop("manual_until", None)
            st.pop("manual_mode", None)
        else:
            st["manual_mode"] = mode
            st["manual_until"] = nxt
        save_json(STATE, st)
    target = mode if mode in ("day", "night") else current_mode()
    apply(target, announce=False)
    notify(_t("◢ TEMA {}").format(look_name(name)), _t("Colores y fondo actualizados · modo noche") if target == "night" else _t("Colores y fondo actualizados · modo día"))
    return 0


def smooth_apply(mode, steps):
    sh(["qdbus6", "org.kde.KWin", "/org/kde/KWin/BlendChanges", "org.kde.KWin.BlendChanges.start", "500"])  # KWin fades from the old look to the new one
    point_current(mode)
    for step in steps or STEPS:
        try:
            step(mode)
        except Exception as e:
            log(f"{step.__name__}: {e}")


def apply(mode, announce=True, steps=None):
    ensure_layout()
    with open(os.path.join(THEME, ".apply.lock"), "w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        smooth_apply(mode, steps)
    if announce:
        if mode == "night":
            notify("◢ NIGHT DECK", _t("Modo noche · cabina en penumbra"))
        else:
            notify("◢ DAY DECK", _t("Modo día · luces de la estación encendidas"))
    log(f"applied {mode}")


def desired(st, now, cfg):
    if st.get("manual_until", 0) > now and st.get("manual_mode") in ("day", "night"):
        return st["manual_mode"]
    return schedule(now, cfg)[0]


def set_manual(mode):
    now = time.time()
    st = load_json(STATE, {})
    _, nxt = schedule(now)
    if mode == schedule(now)[0]:
        st.pop("manual_until", None)
        st.pop("manual_mode", None)
    else:
        st["manual_mode"] = mode
        st["manual_until"] = nxt
    save_json(STATE, st)
    apply(mode)


def warm_target(now, cfg, st):
    if st.get("warm_until", 0) > now and st.get("warm_manual") in ("on", "off"):
        return cfg["warm_kelvin"] if st["warm_manual"] == "on" else None
    if not cfg.get("warm_enabled", True):
        return None
    f = warm_factor(now, cfg)
    if f <= 0.0:
        return None
    return int(round(6500 - f * (6500 - cfg["warm_kelvin"])))


def set_warm(kelvin):
    pass  # KDE's own night light does this (kde.sh night)


def warm_toggle(force=None):
    now = time.time()
    cfg = config()
    st = load_json(STATE, {})
    active = warm_target(now, cfg, st) is not None
    turn_on = (not active) if force is None else force
    st["warm_manual"] = "on" if turn_on else "off"
    st["warm_until"] = next_warm_end(now, cfg)
    save_json(STATE, st)
    set_warm(cfg["warm_kelvin"] if turn_on else None)
    notify(_t("Luz cálida"), _t("Encendida · {} K").format(cfg["warm_kelvin"]) if turn_on else _t("Apagada hasta mañana"), low=True)


def status(as_waybar=False):
    now = time.time()
    cfg = config()
    st = load_json(STATE, {})
    mode = current_mode()
    sched, nxt = schedule(now, cfg)
    manual = st.get("manual_until", 0) > now
    kelvin = warm_target(now, cfg, st)
    b = day_bounds(now, cfg)[0]
    fmt = lambda t: datetime.datetime.fromtimestamp(t).strftime("%H:%M")
    lines = [
        f"{'NIGHT' if mode == 'night' else 'DAY'} DECK  ·  " + (_t("manual hasta {}").format(fmt(nxt)) if manual else _t("automático")),
        _t("Amanecer {}  ·  Atardecer {}").format(fmt(b[0]), fmt(b[1])),
        _t("Luz cálida: {}").format(str(kelvin) + " K" if kelvin else _t("apagada")),
        _t("Tema: {}").format(look_name(current_accent())),
        _t("Clic: cambiar  ·  Clic derecho: luz cálida  ·  Clic medio: automático"),
    ]
    if as_waybar:
        text = ICON_NIGHT if mode == "night" else ICON_DAY
        if kelvin:
            text += " <span size='7000'>●</span>"
        cls = [mode, "accent-" + current_accent()] + (["manual"] if manual else []) + (["warm"] if kelvin else [])
        print(json.dumps({"text": text, "class": cls, "alt": mode, "tooltip": "\n".join(lines)}, ensure_ascii=False))
    else:
        print("\n".join(lines))
    return 0


def daemon():
    ensure_layout()
    lock = open(os.path.join(THEME, ".daemon.lock"), "w")
    try:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError:
        return 0
    time.sleep(1)
    first = True
    last_kelvin = "unset"
    while True:
        now = time.time()
        cfg = config()
        st = load_json(STATE, {})
        if st.get("manual_until") and st["manual_until"] <= now:
            st.pop("manual_until", None)
            st.pop("manual_mode", None)
            save_json(STATE, st)
        if st.get("warm_until") and st["warm_until"] <= now:
            st.pop("warm_until", None)
            st.pop("warm_manual", None)
            save_json(STATE, st)
        want = desired(st, now, cfg)
        if want != current_mode():
            apply(want, announce=not first)
        kelvin = warm_target(now, cfg, st)
        if kelvin != last_kelvin and (kelvin is None or last_kelvin in (None, "unset")
                                      or abs(kelvin - last_kelvin) >= 25):
            set_warm(kelvin)
            last_kelvin = kelvin
        first = False
        time.sleep(15 if first else 30)


def main(argv):
    cmd = argv[0] if argv else "status"
    if cmd == "daemon":
        return daemon()
    if cmd == "toggle":
        set_manual("day" if current_mode() == "night" else "night")
        return 0
    if cmd in ("day", "night"):
        set_manual(cmd)
        return 0
    if cmd == "auto":
        st = load_json(STATE, {})
        for k in ("manual_until", "manual_mode", "warm_until", "warm_manual"):
            st.pop(k, None)
        save_json(STATE, st)
        apply(schedule()[0])
        set_warm(warm_target(time.time(), config(), st))
        notify("◢ NIGHT DECK", _t("Modo automático: sigo el amanecer y el atardecer."), low=True)
        return 0
    if cmd == "reapply":
        apply(current_mode(), announce=False)
        return 0
    if cmd == "warm":
        sub = argv[1] if len(argv) > 1 else "toggle"
        warm_toggle(None if sub == "toggle" else sub == "on")
        return 0
    if cmd == "status":
        return status("--waybar" in argv)
    if cmd == "accent":
        if len(argv) < 2 or argv[1] == "status":
            print(current_accent())
            return 0
        return set_accent(argv[1], argv[2] if len(argv) > 2 else None)
    if cmd == "wallpaper":
        step_picture(current_mode())
        return 0
    if cmd == "wallpath":
        print(wall_path(current_mode()))
        return 0
    if cmd == "location" and len(argv) >= 3:
        try:
            lat, lon = float(argv[1]), float(argv[2])
        except ValueError:
            print("uso: night-deck.py location LAT LON")
            return 1
        cfg = load_json(CONFIG, {})
        cfg.update({"lat": round(lat, 3), "lon": round(lon, 3)})
        os.makedirs(THEME, exist_ok=True)
        save_json(CONFIG, cfg)
        print(_t("Ubicación: {}, {}").format(cfg["lat"], cfg["lon"]))
        return 0
    print("uso: night-deck.py [toggle|day|night|auto|reapply|warm toggle|warm on|warm off|status [--waybar]|accent blue|red|green|black|next [day|night]|wallpaper|daemon]")
    return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
