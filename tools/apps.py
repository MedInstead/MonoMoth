"""Looks of apps that keep them among private files. apps.py save|install <extras folder>. Only the look is ever read."""
import configparser, json, os, re, shutil, sys
mode, extras = sys.argv[1:3]; conf = os.path.expanduser("~/.config")
LOOK = re.compile(r'user_pref\("(browser\.tabs\.allow_transparent_browser|mod\.sameerasw[\w.]*|zen\.view\.[\w.-]+|zen\.widget\.linux\.transparency|toolkit\.legacyUserProfileCustomizations\.stylesheets)", (true|false|\d+|"[^"\\]*")\);')
def zen():
    c = configparser.ConfigParser(); c.read(conf + "/zen/profiles.ini")
    for s in c.sections():
        if s.startswith("Install") and c[s].get("Default"): return os.path.join(conf, "zen", c[s]["Default"])
def vencord(): return conf + "/Vencord/settings"
KEYS, PLUGINS = ("useQuickCss", "transparent", "frameless", "themeLinks", "enabledThemes"), ("ClientTheme", "USRBG", "FixDiscordCss")
z, e = zen(), extras + "/zen"
if mode == "save":
    if z and os.path.isdir(z + "/chrome"):
        shutil.rmtree(e, ignore_errors=True); os.makedirs(e)
        shutil.copytree(z + "/chrome", e + "/chrome")
        if os.path.isfile(z + "/zen-themes.json"): shutil.copy(z + "/zen-themes.json", e)
        open(e + "/look.js", "w").write("\n".join(m[0] for m in LOOK.finditer(open(z + "/prefs.js", encoding="utf-8").read())) + "\n")
    if os.path.isfile(vencord() + "/settings.json"):
        d = json.load(open(vencord() + "/settings.json")); v = extras + "/vencord"; os.makedirs(v, exist_ok=True)
        json.dump({**{k: d[k] for k in KEYS if k in d}, "plugins": {k: d["plugins"][k] for k in PLUGINS if k in d.get("plugins", {})}}, open(v + "/look.json", "w"), indent=2)
        if os.path.isfile(vencord() + "/quickCss.css"): shutil.copy(vencord() + "/quickCss.css", v)
else:
    if not os.path.isdir(e): pass
    elif not z: print("  Zen: open it once, close it, then run ./install.sh apps")
    elif os.path.lexists(z + "/lock"): print("  Zen is open: close it, then run ./install.sh apps")
    else:
        shutil.copytree(e + "/chrome", z + "/chrome", dirs_exist_ok=True)
        if os.path.isfile(e + "/zen-themes.json"): shutil.copy(e + "/zen-themes.json", z)
        old = open(z + "/user.js").read() if os.path.isfile(z + "/user.js") else ""
        add = [l for l in open(e + "/look.js").read().splitlines() if l not in old]
        open(z + "/user.js", "a").write("\n".join(add) + "\n"); print("  Zen: done")
    v = extras + "/vencord"
    if os.path.isdir(vencord()):
        p = vencord() + "/settings.json"; d = json.load(open(p)) if os.path.isfile(p) else {}
        n = json.load(open(v + "/look.json")); pl = n.pop("plugins"); d.update(n); d.setdefault("plugins", {}).update(pl)
        json.dump(d, open(p, "w"), indent=4); shutil.copy(v + "/quickCss.css", vencord()); print("  Discord: done")
    else: print("  Discord: install Vencord (vencord.dev), then run ./install.sh apps")
