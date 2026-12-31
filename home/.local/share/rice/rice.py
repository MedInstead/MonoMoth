#!/usr/bin/env python3
"""Switches the whole desktop between themes.
  rice                  which theme is on, and which there are
  rice use <theme>      switch (the theme you leave is saved first)
  rice next             switch to the next theme
  rice undo             put back how everything was before the last switch
  rice save             save the desktop as it is now into the theme that is on
  rice new <id> <name>  start a new theme as a copy of the one that is on
  rice check [theme]    is a theme complete?
  rice game [toggle]    game mode: no blur, still widgets (by itself for fullscreen games)
A switch that fails, or is cut off halfway, is put back by itself."""
import fcntl, json, os, pwd, re, shutil, subprocess, sys, time
HOME = os.path.expanduser("~")
BASE = os.path.join(HOME, ".local/share/rice"); THEMES = BASE + "/themes"; SAFETY = BASE + "/safety"
TEST = bool(os.environ.get("RICE_TEST"))
if TEST and os.path.realpath(HOME) == os.path.realpath(pwd.getpwuid(os.getuid()).pw_dir): sys.exit("RICE_TEST needs a throwaway home folder")
class Stop(Exception): pass
def print(*a, _print=print, **k):  # the button that started us disappears together with Plasma; losing its pipe must never stop a switch
    try: _print(*a, **k, flush=True) if "flush" not in k else _print(*a, **k)
    except OSError: pass

def sh(*a, timeout=15, **k):
    try: return subprocess.run(a, capture_output=True, text=True, timeout=timeout, **k)
    except (OSError, subprocess.TimeoutExpired) as e: return subprocess.CompletedProcess(a, 99, "", str(e))
def read(p, default=None):
    try: return open(p, encoding="utf-8", errors="surrogateescape").read()
    except OSError: return default
def write(p, text):
    os.makedirs(os.path.dirname(p), exist_ok=True); real = os.path.realpath(p); tmp = real + ".rice-tmp"
    mode = os.stat(real).st_mode & 0o777 if os.path.exists(real) else None
    with open(tmp, "w", encoding="utf-8", errors="surrogateescape") as f: f.write(text); f.flush(); os.fsync(f.fileno())
    if mode is not None: os.chmod(tmp, mode)
    os.replace(tmp, real)

# ---- what belongs to a theme
def rules():
    files, keys, json_ = [], {}, []
    for l in read(BASE + "/look.list", "").splitlines():
        p = l.split()
        if not p or p[0].startswith("#"): continue
        if p[0] == "file": files.append(p[1])
        elif p[0] == "json": json_.append((p[1], p[2]))
        else: keys.setdefault(p[1], []).append((re.compile(p[2]), re.compile(p[3] if len(p) > 3 else ".")))
    return files, keys, json_
def split(text):
    """[(group, [lines])]; the group is written as in the file: A][B"""
    out = [("", [])]
    for l in (text or "").splitlines():
        if l.startswith("[") and l.rstrip().endswith("]"): out.append((l.strip()[1:-1], []))
        else: out[-1][1].append(l)
    return out
def keyof(l): return re.split(r"\[\$|=", l, maxsplit=1)[0].strip() if "=" in l and not l.startswith("#") else None
def ours(rule, g, k): return k is not None and any(a.search(g) and b.search(k) for a, b in rule)
def join(parts):
    out = []
    for g, ls in parts:
        ls = [l for l in ls]
        while ls and not ls[-1].strip(): ls.pop()
        if g == "":
            if ls: out.append("\n".join(ls))
        elif ls: out.append("[%s]\n%s" % (g, "\n".join(ls)))
    return "\n\n".join(out) + "\n" if out else ""
def pick(text, rule, inverse=False):
    return join([(g, [l for l in ls if ours(rule, g, keyof(l)) != inverse]) for g, ls in split(text)])
def merge(live, part, rule):
    parts = [(g, [l for l in ls if not ours(rule, g, keyof(l))]) for g, ls in split(live)]
    for g, ls in split(part):
        ls = [l for l in ls if ours(rule, g, keyof(l))]
        if not ls: continue
        for i, (h, old) in enumerate(parts):
            if h == g:
                while old and not old[-1].strip(): old.pop()
                parts[i] = (h, old + ls); break
        else: parts.append((g, ls))
    return join(parts)

# one text setting of a JSON file; the file keeps its comments, order and everything else
def member(key): return re.compile(r'"%s"\s*:\s*("(?:[^"\\\n]|\\.)*")' % re.escape(key))
def json_get(text, key): m = member(key).search(text or ""); return json.loads(m[1]) if m else None
def json_set(text, key, value):
    if json_get(text, key) == value: return text
    pair = f"{json.dumps(key)}: {json.dumps(value, ensure_ascii=False)}"
    if value is None:
        out = re.sub(r"[ \t]*" + member(key).pattern + r"[ \t]*,[ \t]*\n?", "", text, count=1)
        return out if out != text else re.sub(r",?\s*" + member(key).pattern, "", text, count=1)
    if member(key).search(text): return member(key).sub(lambda m: pair, text, count=1)
    if "{" not in text: return "{\n    " + pair + "\n}\n"
    i = text.index("{") + 1; rest = re.sub(r"//[^\n]*|/\*.*?\*/", "", text[i:], flags=re.S).strip()
    return text[:i] + "\n    " + pair + ("" if rest.startswith("}") else ",") + text[i:]

# ---- copies
def copy(src, dst):
    if os.path.isdir(dst) and not os.path.islink(dst): shutil.rmtree(dst)
    elif os.path.lexists(dst): os.unlink(dst)
    if not os.path.lexists(src): return
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    if os.path.isdir(src): shutil.copytree(src, dst, symlinks=True)
    else: shutil.copy2(src, dst + ".rice-tmp", follow_symlinks=True); os.replace(dst + ".rice-tmp", dst)
def collect(where):
    """desktop -> folder. Written beside the old copy first, so a full disk cannot leave half a theme."""
    files, keys, json_ = rules(); new = where + ".new"
    shutil.rmtree(new, ignore_errors=True); os.makedirs(new + "/files"); os.makedirs(new + "/keys")
    for f in files: copy(os.path.join(HOME, f), os.path.join(new, "files", f))
    for f, r in keys.items(): write(os.path.join(new, "keys", f), pick(read(os.path.join(HOME, f), ""), r))
    write(new + "/keys/json", json.dumps({f: {k: json_get(read(os.path.join(HOME, f)), k) for g, k in json_ if g == f} for f, _ in json_}, indent=1) + "\n")
    for part in ("files", "keys"):
        shutil.rmtree(f"{where}/{part}", ignore_errors=True); os.makedirs(where, exist_ok=True); os.rename(f"{new}/{part}", f"{where}/{part}")
    shutil.rmtree(new, ignore_errors=True)
def lay(where, pointer=False):
    """folder -> desktop"""
    files, keys, json_ = rules()
    for f in files: copy(os.path.join(where, "files", f), os.path.join(HOME, f))
    for f, r in keys.items():
        if f.endswith("kcminputrc") and not pointer: continue  # the pointer is set through KDE, which then tells every app
        write(os.path.join(HOME, f), merge(read(os.path.join(HOME, f), ""), read(os.path.join(where, "keys", f), ""), r))

    saved = json.loads(read(where + "/keys/json", "{}"))
    for f, k in json_:
        text = read(os.path.join(HOME, f)); value = saved.get(f, {}).get(k)
        if text is None and value is None: continue
        new = json_set(text or "", k, value)
        if new != text: write(os.path.join(HOME, f), new)

# ---- the running desktop
LAYOUT = ".config/plasma-org.kde.plasma.desktop-appletsrc"
def layout(where):
    """(panels, {widget id: plugin}, {widget id with a shortcut}) of a saved layout"""
    text = read(os.path.join(where, "files", LAYOUT), ""); panels, plugins, keys = 0, {}, set()
    for g, ls in split(text):
        d = dict(l.split("=", 1) for l in ls if "=" in l)
        if re.fullmatch(r"Containments\]\[\d+", g) and d.get("plugin", "").startswith("org.kde.panel"): panels += 1
        m = re.fullmatch(r"Containments\]\[\d+\]\[Applets\]\[(\d+)", g)
        if m and d.get("plugin"): plugins[m[1]] = d["plugin"]
        m = re.fullmatch(r"Containments\]\[\d+\]\[Applets\]\[(\d+)\]\[Shortcuts", g)
        if m and d.get("global"): keys.add(m[1])
    return panels, plugins, keys
def script(js): return sh("qdbus6", "org.kde.plasmashell", "/PlasmaShell", "org.kde.PlasmaShell.evaluateScript", js, timeout=6)
def shell_up(): return "org.kde.plasmashell" in sh("qdbus6").stdout.split()
started = None
def shell_stop():
    if TEST:
        sh("kquitapp6", "plasmashell")
        if started and started.poll() is None: started.terminate(); started.wait(10)
    else: sh("systemctl", "--user", "stop", "plasma-plasmashell", timeout=40)
    for _ in range(60):
        if not shell_up(): time.sleep(.3); return
        time.sleep(.25)
    raise Stop("Plasma did not close.")
def shell_start():
    global started
    if TEST: started = subprocess.Popen(["plasmashell", "--no-respawn"], stdout=subprocess.DEVNULL, stderr=open(os.path.join(HOME, "shell.log"), "a"), start_new_session=True)
    else: sh("systemctl", "--user", "reset-failed", "plasma-plasmashell"); sh("systemctl", "--user", "start", "--no-block", "plasma-plasmashell")
def shell_ok(panels):
    end = time.time() + 60
    while time.time() < end:
        r = script("print(panels().length)")
        if r.returncode == 0 and r.stdout.strip().isdigit() and int(r.stdout) >= panels:
            time.sleep(1.5); return shell_up()  # still there a moment later?
        time.sleep(.4)
    return False
def signal(path, member, *args): sh("gdbus", "emit", "--session", "--object-path", path, "--signal", member, *args)
def tell_colors(where):
    """KWin keeps the window frames' colors in memory until it is told that kdeglobals changed"""
    groups = {}
    for d in (where, *([f"{THEMES}/{current()}"] if current() else [])):
        for g, ls in split(read(d + "/keys/.config/kdeglobals", "")):
            if g == "WM" or g == "General" or g.startswith("Color"): groups.setdefault(g.replace("][", "\x1d"), set()).update(keyof(l) for l in ls if keyof(l))
    b = lambda s: "[" + ", ".join("byte 0x%02x" % c for c in s.encode()) + "]"
    text = "@a{saay} {" + ", ".join(f"{json.dumps(g)}: [{', '.join(b(k) for k in sorted(ks))}]" for g, ks in groups.items() if ks) + "}"
    signal("/kdeglobals", "org.kde.kconfig.notify.ConfigChanged", text)
def refresh(where):
    cur = dict(l.split("=", 1) for _, ls in split(read(where + "/keys/.config/kcminputrc", "")) for l in ls if "=" in l)
    if cur.get("cursorTheme"):
        k = ["kwriteconfig6", "--notify", "--file", "kcminputrc", "--group", "Mouse", "--key", "cursorSize"]
        sh(*k, *([cur["cursorSize"]] if cur.get("cursorSize") else ["--delete"])); sh("plasma-apply-cursortheme", cur["cursorTheme"])
    tell_colors(where)
    for kind in (0, 1, 2, 3): signal("/KGlobalSettings", "org.kde.KGlobalSettings.notifyChange", str(kind), "0")  # colors, fonts, style, settings
    for group in range(6): signal("/KIconLoader", "org.kde.KIconLoader.iconChanged", str(group))
    look = {g + "/" + (keyof(l) or ""): l.split("=", 1)[-1] for g, ls in split(read(where + "/keys/.config/kdeglobals", "")) for l in ls}
    rgb = [int(x) for x in re.findall(r"\d+", look.get("Colors:Window/BackgroundNormal", ""))[:3]]
    if len(rgb) == 3: sh("gsettings", "set", "org.gnome.desktop.interface", "color-scheme", "prefer-dark" if sum(rgb) < 384 else "prefer-light")  # GTK apps and browsers
    signal("/KDEPlatformTheme", "org.kde.KDEPlatformTheme.refreshFonts")
    sh("qdbus6", "org.kde.KWin", "/KWin", "reconfigure")
    fx = ("qdbus6", "org.kde.KWin", "/Effects"); plain = lambda n: re.sub(r"[^a-z0-9]", "", n.lower())
    own = {plain(g[7:]) for d in (where, *([f"{THEMES}/{current()}"] if current() else [])) for g, _ in split(read(d + "/keys/.config/kwinrc", "")) if g.startswith("Effect-")}
    for e in sh(*fx, "org.kde.kwin.Effects.loadedEffects").stdout.split():  # added effects do not notice new settings by themselves
        if plain(e) in own: sh(*fx, "org.kde.kwin.Effects.reconfigureEffect", e)
    sh("qdbus6", "org.freedesktop.ScreenSaver", "/ScreenSaver", "org.kde.screensaver.configure")
def forget_shortcuts(old, new):
    """a widget that is gone would otherwise keep its key combination"""
    for i in layout(old)[2] - {i for i in layout(new)[2]}:
        sh("gdbus", "call", "--session", "-d", "org.kde.kglobalaccel", "-o", "/kglobalaccel", "-m", "org.kde.KGlobalAccel.unregister", "plasmashell", f"activate widget {i}")
def hook(theme, what):
    p = f"{THEMES}/{theme}/{what}"
    if os.access(p, os.X_OK):
        r = sh(p, timeout=40)
        if r.returncode: print(f"  ({theme}: {what} said: {(r.stderr or r.stdout).strip()[-200:]})")

# ---- themes
def ids(): return sorted(d for d in os.listdir(THEMES) if os.path.isfile(f"{THEMES}/{d}/theme.json")) if os.path.isdir(THEMES) else []
def info(t): return json.loads(read(f"{THEMES}/{t}/theme.json", "{}"))
def current(): return read(BASE + "/current", "").strip()
def find(name):
    for t in ids():
        if name.lower() in (t.lower(), info(t).get("name", "").lower()): return t
    raise Stop(f"There is no theme called {name}. There are: " + ", ".join(ids()))
def data_dirs(): return [os.path.join(HOME, ".local/share")] + (os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share").split(":")
def problems(t):
    d = f"{THEMES}/{t}"; bad = []
    panels, plugins, _ = layout(d)
    if not read(f"{d}/files/{LAYOUT}"): return ["the panel layout is missing"]
    if not panels: bad.append("the layout has no panel")
    have = lambda *rel: any(os.path.exists(os.path.join(x, *rel)) for x in data_dirs())
    builtin = "/usr/lib/qt6/plugins/plasma/applets/"
    for p in sorted(set(plugins.values())):
        if not have("plasma/plasmoids", p) and not os.path.exists(builtin + p + ".so"): bad.append(f"the widget {p} is not installed")
    keys = {g + "/" + keyof(l): l.split("=", 1)[1] for f in ("kdeglobals", "kcminputrc") for g, ls in split(read(f"{d}/keys/.config/{f}", "")) for l in ls if keyof(l)}
    if not any(k.startswith("Colors:Window/") for k in keys): bad.append("the colors are missing")
    i = keys.get("Icons/Theme")
    if i and not have("icons", i): bad.append(f"the icons {i} are not installed")
    c = keys.get("Mouse/cursorTheme")
    if c and not have("icons", c) and not os.path.exists(f"{HOME}/.icons/{c}"): bad.append(f"the pointer {c} is not installed")
    for m in set(re.findall(r"file://(/[^\"\\,\n]+\.(?:mp4|webm|mkv|jpg|jpeg|png|webp|gif))", read(f"{d}/files/{LAYOUT}", ""))):
        if not os.path.exists(m) and "LastVideo" not in m: bad.append(f"the wallpaper {m} is gone")
    return bad

def put_back(copy_dir, theme):
    shell_stop()  # also when it is only half started
    lay(copy_dir); refresh(copy_dir); write(BASE + "/current", theme + "\n"); shell_start(); ok = shell_ok(layout(copy_dir)[0]); hook(theme, "on"); return ok
def recover():
    j = json.loads(read(BASE + "/switching", "null") or "null")
    if not j: return False
    print("The last switch was cut off. Putting everything back first..."); put_back(j["safety"], j["from"]); os.unlink(BASE + "/switching"); return True
def swap(old, new, source):
    """the one way anything changes: safety copy, switch, look if it came up, otherwise back"""
    stamp = f"{SAFETY}/{time.strftime('%Y%m%d-%H%M%S')}"
    if not TEST: sh("systemctl", "--user", "stop", "rice-game.service", timeout=40)  # it would put back the old theme's effects later
    hook(old, "off"); shell_stop(); note("closed")
    try: collect(stamp); write(stamp + "/theme", old + "\n")
    except Exception: shell_start(); hook(old, "on"); raise
    write(BASE + "/switching", json.dumps({"from": old, "to": new, "safety": stamp}))
    try:
        if source != "keep": collect(f"{THEMES}/{old}")
        target = f"{THEMES}/{new}" if source in (None, "keep") else source
        note("saved"); lay(target); note("files"); forget_shortcuts(stamp, target); refresh(target); note("told apps"); write(BASE + "/current", new + "\n"); shell_start()
        if os.environ.get("RICE_FAIL"): raise Stop("test failure")
        if not shell_ok(layout(target)[0]): raise Stop("Plasma did not come up with it.")
        note("up")
    except BaseException as e:
        print(f"Something went wrong ({e}). Putting everything back...")
        ok = put_back(stamp, old); os.unlink(BASE + "/switching")
        raise Stop("Your previous theme is back." if ok else f"Plasma is not answering yet. Everything from before is in {stamp}")
    os.unlink(BASE + "/switching"); hook(new, "on")
    for d in sorted(os.listdir(SAFETY))[:-5]: shutil.rmtree(f"{SAFETY}/{d}")

T0 = time.time()
def note(what):
    if os.environ.get("RICE_TIMES"): print(f"  {time.time() - T0:5.1f}s {what}", flush=True)

def main(a):
    os.makedirs(THEMES, exist_ok=True); os.makedirs(SAFETY, exist_ok=True)
    lock = open(BASE + "/lock", "w")
    try: fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError: raise Stop("A switch is already running.")
    what = a[0] if a else "list"
    if what in ("use", "undo", "save", "new", "next"): recover()
    if what == "next": l = ids(); a = ["use", l[(l.index(current()) + 1) % len(l)]]; what = "use"
    if what == "list":
        for t in ids(): print(("* " if t == current() else "  ") + f"{t:16}{info(t).get('name', t)}")
    elif what == "recover": recover()
    elif what == "check":
        for t in [find(a[1])] if len(a) > 1 else ids(): print(f"{t}: " + ("; ".join(problems(t)) or "complete"))
    elif what == "save": collect(f"{THEMES}/{current()}"); print(f"Saved into {info(current()).get('name')}.")
    elif what == "new":
        if len(a) < 3 or not re.fullmatch(r"[a-z0-9-]+", a[1]): raise Stop("Use: rice new <id: a-z 0-9 -> <name>")
        if a[1] in ids(): raise Stop("That theme already exists.")
        collect(f"{THEMES}/{a[1]}"); write(f"{THEMES}/{a[1]}/theme.json", json.dumps({"name": " ".join(a[2:])}, indent=2) + "\n")
        if not current(): write(BASE + "/current", a[1] + "\n")
        print("Made. Switch to it with: rice use " + a[1])
    elif what == "use":
        t = find(" ".join(a[1:])); bad = problems(t)
        if t == current(): print("That theme is already on."); return
        if bad: raise Stop("Nothing was changed, because this theme is not complete: " + "; ".join(bad))
        swap(current(), t, None); print(f"{info(t).get('name')} is on.")
    elif what == "lay":  # for the installer, with Plasma stopped
        t = find(a[1]) if len(a) > 1 else current() or "monomoth"; stamp = f"{SAFETY}/{time.strftime('%Y%m%d-%H%M%S')}"
        collect(stamp); write(stamp + "/theme", (current() or t) + "\n"); lay(f"{THEMES}/{t}", True); write(BASE + "/current", t + "\n"); print(f"{info(t).get('name')} is in place.")
    elif what == "undo":
        l = sorted(os.listdir(SAFETY))
        if not l: raise Stop("There is nothing to undo.")
        last = f"{SAFETY}/{l[-1]}"; t = read(last + "/theme").strip(); swap(current(), t, last); print(f"Back to how it was before the last switch ({info(t).get('name')}).")
    elif what == "strip": # for save.sh: takes the theme's settings out of a copy of the home folder
        files, keys, json_ = rules()
        for f in files: copy("/nonexistent", os.path.join(a[1], f))
        for f, r in keys.items():
            p = os.path.join(a[1], f)
            if os.path.isfile(p): write(p, pick(read(p), r, True))
        for f, k in json_:
            p = os.path.join(a[1], f)
            if os.path.isfile(p): write(p, json_set(read(p), k, None))
    else: print(__doc__)

if __name__ == "__main__":
    args = sys.argv[1:]
    if args[:1] == ["game"]: os.execv(sys.executable, [sys.executable, "-I", BASE + "/game.py", *args[1:]])
    # started from a panel button we would be closed together with Plasma, so continue on our own
    if args and args[0] in ("use", "next", "undo") and not TEST and not os.environ.get("RICE_OWN"):
        r = subprocess.run(["systemd-run", "--user", "--collect", "--quiet", "--wait", "--pipe", "--unit=rice-switch", "--setenv=RICE_OWN=1", sys.executable, os.path.abspath(__file__), *args]); sys.exit(r.returncode)
    try: main(args)
    except Stop as e:
        print(e); 
        if args and args[0] in ("use", "next", "undo") and not TEST: sh("notify-send", "-a", "Themes", "-i", "preferences-desktop-theme", "Theme not switched", str(e))
        sys.exit(1)
