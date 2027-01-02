#!/usr/bin/env python3
"""Game mode: the animated widgets hold still while you play. (KDE's Power Saver mode holds them still too, by itself.) Behind a game each of their updates makes the blur redraw, which costs a third
of the frames; with them still the blur itself is free, so it stays on and windows keep their look.
  rice game            on or off?
  rice game toggle     the button in the island; also: on, off
rice-game.service is running exactly while game mode is on; the widgets watch it (Gaming.qml) and hold still. Nothing is written into KDE's settings, so a crash cannot leave it on."""
import fcntl, os, subprocess, sys
RUN = os.environ.get("XDG_RUNTIME_DIR", f"/run/user/{os.getuid()}") + "/rice-game"; UNIT = "rice-game.service"
def sh(*a):
    try: return subprocess.run(a, capture_output=True, text=True, timeout=20)
    except (OSError, subprocess.TimeoutExpired) as e: return subprocess.CompletedProcess(a, 99, "", str(e))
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

def theme():
    try: return open(os.path.dirname(os.path.abspath(__file__)) + "/current").read().strip()
    except OSError: return ""
def saving(): return sh("powerprofilesctl", "get").stdout.strip() == "power-saver"
def rest():  # Aero's phone and desktop widgets are programs of their own
    if active("aero-shell.service"): put("aero", "1"); sh("systemctl", "--user", "stop", "aero-shell.service")  # the note first, so that a cut-off stop can still be undone
def wake():
    if get("aero") is None: return
    put("aero", None)
    if theme() == "aero" and active("graphical-session.target"): sh("systemctl", "--user", "start", "--no-block", "aero-shell.service")  # not while logging out
def apply(): rest()  # ExecStart
def restore():  # ExecStop; Power Saver may still want them to rest
    if not saving(): wake()
def saver():  # the island calls this when Power Saver goes on or off
    if saving(): rest() if theme() == "aero" else None
    elif not active(): wake()
def choose(on):
    r = power(on)
    if r.returncode: print(r.stderr.strip()); sys.exit(1)

def main(a):
    os.makedirs(RUN, exist_ok=True); what = a[0] if a else "status"
    if what == "apply": return apply()
    if what == "restore": return restore()
    if what == "status": print("on" if active() else "off"); return
    lock = open(RUN + "/lock", "w"); fcntl.flock(lock, fcntl.LOCK_EX)
    if what == "saver": return saver()
    if what in ("on", "off"): choose(what == "on")
    elif what == "toggle": choose(not active())
    else: print(__doc__); sys.exit(2)
if __name__ == "__main__": main(sys.argv[1:])
