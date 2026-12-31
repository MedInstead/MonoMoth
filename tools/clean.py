"""Tidies a fresh copy of the config files: no private or ever-changing lines, and @HOME@ instead of the home folder."""
import json, os, re, sys
root, home = sys.argv[1], os.path.expanduser("~")
THEMES = os.path.join(root, ".local/share/rice/themes")
def ini(path, sections=(), keys=()):
    for base in [root] + [os.path.join(THEMES, t, part) for t in (os.listdir(THEMES) if os.path.isdir(THEMES) else []) for part in ("files", "keys")]: one(os.path.join(base, ".config", path), sections, keys)
def one(p, sections, keys):
    if not os.path.isfile(p): return
    out, keep = [], True
    for l in open(p, encoding="utf-8"):
        if l.startswith("["): keep = not any(re.search(s, l) for s in sections)
        if keep and not any(re.match(k, l) for k in keys): out.append(l)
    open(p, "w", encoding="utf-8").write(re.sub(r"\n{3,}", "\n\n", "".join(out)))
ini("plasma-org.kde.plasma.desktop-appletsrc", [r"\[ConfigDialog\]$"], [r"notes=", r"LastVideoPosition=", r"positions=", r"changedPositions=", r"screenMapping=", r"itemsOnDisabledScreens=", r"popup(Height|Width)="])
ini("kscreenlockerrc", keys=[r"LastVideoPosition="])
ini("kwinrc", [r"^\[Tiling\]"])
ini("plasmashellrc", [r"^\[Updates\]"])
ini("kglobalshortcutsrc", keys=[r"activate widget \d+="])  # Plasma makes these again from the layout
ini("dolphinrc", keys=[r"ViewPropsTimestamp="])
ini("kdeglobals", [r"^\[(DirSelect|KFileDialog|KShortcutsDialog)"])
# Frutiger Aero: looks made from other people's pictures stay on this computer
aero = os.path.join(root, ".config/hyper-aero"); p = os.path.join(aero, "studio/themes.json")
if os.path.isfile(p):
    own = [t for t in json.load(open(p, encoding="utf-8")) if t.get("wallpaper", "auto") == "auto"]; open(p, "w", encoding="utf-8").write(json.dumps(own, indent=2, ensure_ascii=False) + "\n")
for f in ("plasma-org.kde.plasma.desktop-appletsrc", "kscreenlockerrc"):
    p = os.path.join(THEMES, "aero/files/.config", f)
    if os.path.isfile(p): t = open(p, encoding="utf-8").read(); open(p, "w", encoding="utf-8").write(re.sub(r"/wallpapers/custom/[\w-]+/(day|night)\.(mp4|jpg)", lambda m: "/wallpapers/aero-motion%s.%s" % ("-night" if m[1] == "night" else "", m[2]), t))
for l in ("shells/local.aero/contents/lockscreen", "look-and-feel/local.aero.splash/contents/splash"):
    p = os.path.join(root, ".local/share/plasma", l, "look.js")
    if os.path.isfile(p): open(p, "w").write('.pragma library\nvar accent = "blue", mode = "day", still = "still.jpg"\n')
# things no longer listed in files.txt
want = [l.strip() for l in open(sys.argv[2]) if l.strip() and l[0] not in "#!"]
for d, _, names in os.walk(root, topdown=False):
    rel = os.path.relpath(d, root)
    if any(rel == w or rel.startswith(w + "/") for w in want): continue
    for n in names:
        if os.path.normpath(os.path.join(rel, n)) not in want: os.unlink(os.path.join(d, n))
    if d != root and not os.listdir(d): os.rmdir(d)
for d, dirs, names in os.walk(root):
    if d.endswith("/share"): dirs[:] = [x for x in dirs if x != "icons"]  # thousands of pictures
    for n in names:
        p = os.path.join(d, n)
        if os.path.islink(p) or os.path.getsize(p) > 4_000_000: continue
        b = open(p, "rb").read()
        if home.encode() in b and b"\0" not in b[:8192]: open(p, "wb").write(b.replace(home.encode(), b"@HOME@"))
