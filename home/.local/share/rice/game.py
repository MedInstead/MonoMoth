#!/usr/bin/env python3
"""Game mode: no blur and no animated widgets while a game is fullscreen; everything returns afterwards.
  rice game            on or off?
  rice game toggle     the button in the island; also: on, off
By itself: the KWin script rice-game sees a fullscreen game and starts rice-game-event@start/stop.
rice-game.service is running exactly while game mode is on; the widgets watch it (Gaming.qml) and hold still. Nothing is written into KDE's settings, so a crash cannot leave it on."""
import fcntl, json, os, subprocess, sys
RUN = os.environ.get("XDG_RUNTIME_DIR", f"/run/user/{os.getuid()}") + "/rice-game"; UNIT = "rice-game.service"
BLUR = ("better_blur_dx", "blur")
def sh(*a):
    try: return subprocess.run(a, capture_output=True, text=True, timeout=20)
    except (OSError, subprocess.TimeoutExpired) as e: return subprocess.CompletedProcess(a, 99, "", str(e))
def fx(method, *a): return sh("qdbus6", "org.kde.KWin", "/Effects", "org.kde.kwin.Effects." + method, *a).stdout.split()
def get(name, default=None):
    try: return open(f"{RUN}/{name}").read()
    except OSError: return default
def put(name, text):
    if text is None:
        try: os.unlink(f"{RUN}/{name}")
        except OSError: pass
    else: open(f"{RUN}/{name}", "w").write(text)
def active(u=UNIT): return sh("systemctl", "--user", "is-active", u).stdout.strip() in ("active", "activating")
def power(on): return sh("systemctl", "--user", "start" if on else "stop", UNIT)

def apply():  # ExecStart
    was = {"effects": [e for e in fx("loadedEffects") if e in BLUR], "aero": active("aero-shell.service")}
    put("was", json.dumps(was))  # first, so that a cut-off start can still be undone
    for e in was["effects"]: fx("unloadEffect", e)
    if was["aero"]: sh("systemctl", "--user", "stop", "aero-shell.service")
def restore():  # ExecStop
    was = json.loads(get("was", "{}"))
    for e in was.get("effects", []): fx("loadEffect", e)
    if was.get("aero") and active("graphical-session.target"): sh("systemctl", "--user", "start", "--no-block", "aero-shell.service")  # not while logging out
    put("was", None)
def event(what):
    """hold: what the button said against the automatic. "off" lasts until that game is gone, "on" until the button is pressed again"""
    hold = get("hold")
    if what == "start":
        put("game", "1")
        if hold != "off": power(True)
    else:
        put("game", None)
        if hold == "off": put("hold", None)
        if hold != "on": power(False)
def choose(on):
    game = get("game") is not None
    put("hold", None if on == game else "on" if on else "off")
    r = power(on)
    if r.returncode: print(r.stderr.strip()); sys.exit(1)

def main(a):
    os.makedirs(RUN, exist_ok=True); what = a[0] if a else "status"
    if what == "apply": return apply()
    if what == "restore": return restore()
    if what == "status": print("on" if active() else "off"); return
    lock = open(RUN + "/lock", "w"); fcntl.flock(lock, fcntl.LOCK_EX)
    if what == "event" and a[1:] in (["start"], ["stop"]): event(a[1])
    elif what in ("on", "off"): choose(what == "on")
    elif what == "toggle": choose(not active())
    else: print(__doc__); sys.exit(2)
if __name__ == "__main__": main(sys.argv[1:])
