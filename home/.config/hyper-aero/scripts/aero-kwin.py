#!/usr/bin/env python3
"""Tells the effects what the windows do. KWin itself sends every change, so nothing has to ask again and again.
Prints one JSON line per change: {"active": {"x","y","w","h","addr"} or null, "full": bool, "count": windows on this desktop}"""
import json, os, signal, sys, tempfile
import dbus, dbus.service
from dbus.mainloop.glib import DBusGMainLoop
from gi.repository import GLib
try: from gi.repository import GLibUnix; on_signal = GLibUnix.signal_add
except (ImportError, AttributeError): on_signal = GLib.unix_signal_add
DBusGMainLoop(set_as_default=True); bus = dbus.SessionBus(); NAME = f"org.aero.Bridge{os.getpid()}"; PLUGIN = f"aero-bridge-{os.getpid()}"
JS = """
let watched = null, last = "", queued = false; const timer = new QTimer(); timer.interval = 40; timer.singleShot = true;
function real(w) { return w.normalWindow && !w.minimized && !w.skipTaskbar && w.resourceClass !== "plasmashell" } // the island is no program window
function send() {
    const d = workspace.currentDesktop, a = workspace.activeWindow;
    const list = workspace.windowList().filter(w => real(w) && (w.onAllDesktops || w.desktops.indexOf(d) >= 0));
    const ok = a && real(a), g = ok ? a.frameGeometry : null;
    const s = JSON.stringify({ active: ok && !a.fullScreen ? { x: Math.round(g.x), y: Math.round(g.y), w: Math.round(g.width), h: Math.round(g.height), addr: String(a.internalId) } : null, full: !!(ok && a.fullScreen), count: list.length });
    if (s !== last) { last = s; callDBus("%s", "/", "org.aero.Bridge", "State", s); }
}
timer.timeout.connect(send);
function soon() { if (!timer.active) timer.start() }
function watch(w) {
    if (watched) { try { watched.frameGeometryChanged.disconnect(soon); watched.fullScreenChanged.disconnect(soon); } catch (e) {} }
    watched = w; if (w) { w.frameGeometryChanged.connect(soon); w.fullScreenChanged.connect(soon); } soon();
}
function mini(w) { if (w.normalWindow) w.minimizedChanged.connect(soon) }
workspace.windowList().forEach(mini); workspace.windowAdded.connect(w => { mini(w); soon() });
workspace.windowRemoved.connect(w => { if (w === watched) watched = null; soon() });
workspace.windowActivated.connect(watch); workspace.currentDesktopChanged.connect(soon); watch(workspace.activeWindow); send();
""".replace("%s", NAME)
class Bridge(dbus.service.Object):
    @dbus.service.method("org.aero.Bridge", in_signature="s")
    def State(self, s):
        try: print(s, flush=True)
        except OSError: loop.quit()
loop = GLib.MainLoop(); keep = dbus.service.BusName(NAME, bus); Bridge(bus, "/")
f = tempfile.NamedTemporaryFile("w", suffix=".js", delete=False); f.write(JS); f.close()
def scripting(): return dbus.Interface(bus.get_object("org.kde.KWin", "/Scripting"), "org.kde.kwin.Scripting")
def load(*_):
    try:
        n = scripting().loadScript(f.name, PLUGIN, signature="ss"); dbus.Interface(bus.get_object("org.kde.KWin", f"/Scripting/Script{n}"), "org.kde.kwin.Script").run()
    except dbus.DBusException as e: print(e, file=sys.stderr)
def stop(*_): loop.quit()
for s in (signal.SIGTERM, signal.SIGINT, signal.SIGHUP): on_signal(GLib.PRIORITY_HIGH, s, stop)
bus.watch_name_owner("org.kde.KWin", lambda o: load() if o else None)  # also after KWin restarts
GLib.io_add_watch(sys.stdout.fileno(), GLib.PRIORITY_DEFAULT, GLib.IO_HUP | GLib.IO_ERR, stop)  # the reader is gone
loop.run()
try: scripting().unloadScript(PLUGIN)
except dbus.DBusException: pass
os.unlink(f.name)
