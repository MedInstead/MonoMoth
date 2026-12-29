"""Tidies a fresh copy of the config files: no private or ever-changing lines, and @HOME@ instead of the home folder."""
import os, re, sys
root, home = sys.argv[1], os.path.expanduser("~")
def ini(path, sections=(), keys=()):
    p = os.path.join(root, ".config", path)
    if not os.path.isfile(p): return
    out, keep = [], True
    for l in open(p, encoding="utf-8"):
        if l.startswith("["): keep = not any(re.search(s, l) for s in sections)
        if keep and not any(re.match(k, l) for k in keys): out.append(l)
    open(p, "w", encoding="utf-8").write(re.sub(r"\n{3,}", "\n\n", "".join(out)))
ini("plasma-org.kde.plasma.desktop-appletsrc", [r"\[ConfigDialog\]$"], [r"LastVideoPosition=", r"positions=", r"changedPositions=", r"screenMapping=", r"popup(Height|Width)="])
ini("kscreenlockerrc", keys=[r"LastVideoPosition="])
ini("kwinrc", [r"^\[Tiling\]"])
ini("plasmashellrc", [r"^\[Updates\]"])
ini("dolphinrc", keys=[r"ViewPropsTimestamp="])
ini("kdeglobals", [r"^\[(DirSelect|KFileDialog|KShortcutsDialog)"])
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
