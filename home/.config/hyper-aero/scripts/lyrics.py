"""Prints, as JSON, every media player that is playing a local file, with the lyrics stored in that file. Offline.
--web: also YouTube videos in a browser, with lyrics if they are known already; otherwise "ask" names what to look up.
--web --look NAME: looks that up online (web.py)."""
import json, os, re, subprocess, sys, urllib.parse
from concurrent.futures import ThreadPoolExecutor
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
WEB = "--web" in sys.argv
def run(*a, t=5):
    try: return subprocess.run(a, capture_output=True, stdin=subprocess.DEVNULL, timeout=t).stdout.decode("utf-8", "replace")
    except (OSError, subprocess.TimeoutExpired): return ""
def bus(*a):
    try: return json.loads(run("busctl", "--user", "--json=short", "--timeout=2", *a))
    except ValueError: return None
def lyrics(path):
    try: d = json.loads(run("ffprobe", "-v", "error", "-show_entries", "format_tags:stream_tags", "-of", "json", "file:" + path, t=15))
    except ValueError: return ""
    tags = [d.get("format", {}).get("tags", {})] + [s.get("tags", {}) for s in d.get("streams", [])]
    found = [v for t in tags for k, v in t.items() if re.fullmatch(r"(un)?(sync(ed|hroni[sz]ed)?)?[ _]?lyrics?([-_:].*)?", k, re.I) and v.strip()]
    found.sort(key=lambda v: (len(re.findall(r"\[\d+:\d\d", v)) > 2, len(v)), reverse=True)  # timed first, then longest
    return found[0][:200000] if found else ""
def online(m):
    import web
    here, vid = web.video(str(m["xesam:url"]))
    title, artist, length = str(m.get("xesam:title") or ""), ", ".join(m.get("xesam:artist") or []), (m.get("mpris:length") or 0) / 1e6
    if not here or not title: return None
    path = web.slot(vid, title, artist, length); have = web.saved(path)
    if have: return {"web": True, "lyrics": have["lyrics"] if abs(have["length"] - length) <= 4 else ""}  # another length: an advert
    if length < 30: return {"web": True, "lyrics": ""}
    name = os.path.basename(path)[:-5]
    if name == LOOK: web.learn(path, vid, title, artist, length)
    return {"web": True, "lyrics": "", "ask": name}
LOOK = sys.argv[sys.argv.index("--look") + 1] if "--look" in sys.argv else ""
def player(name):
    get = lambda i, p: (bus("get-property", name, "/org/mpris/MediaPlayer2", "org.mpris.MediaPlayer2" + i, p) or {}).get("data")
    m = {k: v.get("data") for k, v in (get(".Player", "Metadata") or {}).items()}
    u = urllib.parse.urlsplit(str(m.get("xesam:url") or ""))
    path = urllib.parse.unquote(u.path) if u.scheme == "file" else str(m.get("xesam:url") or "") if not u.scheme else ""
    video = online(m) if WEB and u.scheme in ("http", "https") else None
    if not video and (not path.startswith("/") or not os.path.isfile(path)): return None
    pid = bus("call", "org.freedesktop.DBus", "/org/freedesktop/DBus", "org.freedesktop.DBus", "GetConnectionUnixProcessID", "s", name)
    return {"pid": pid["data"][0] if pid else 0, "status": get(".Player", "PlaybackStatus"), "title": m.get("xesam:title") or "", **(video or {"lyrics": lyrics(path)})}
names = [n["name"] for n in bus("list") or [] if n["name"].startswith("org.mpris.MediaPlayer2.") and "playerctld" not in n["name"]]
with ThreadPoolExecutor(4) as p: print(json.dumps([x for x in p.map(player, names) if x]))
