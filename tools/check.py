"""Stops a save if something looks like a password, key or e-mail address."""
import os, re, sys
BAD = re.compile(rb"gh[pousr]_\w{20,}|github_pat_\w{20,}|sk-[\w-]{24,}|AKIA[0-9A-Z]{16}|-----BEGIN [A-Z ]*PRIVATE KEY|^\s*(?:PASSWORD|wpa_passphrase|psk)\s*=\s*[^\s$\"']{8,}", re.M)
MAIL = re.compile(rb"[\w.+-]+@(?:gmail|outlook|hotmail|yahoo|proton|icloud)\.\w+")
me, hits = os.path.expanduser("~").encode(), []
for d, dirs, names in os.walk("."):
    if d.endswith("/share"): dirs[:] = [x for x in dirs if x != "icons"]
    if d == ".": dirs[:] = [x for x in dirs if x != ".git" and not x.startswith(".new")]
    for n in names:
        p = os.path.join(d, n)
        if os.path.islink(p) or os.path.getsize(p) > 5_000_000: continue
        b = open(p, "rb").read()
        for m in BAD.findall(b): hits.append((p, "looks like a secret"))
        if d.startswith(("./home/.config", "./extras")) and "/cava/shaders" not in d and not d.endswith("/hyper-aero/fonts") and MAIL.search(b): hits.append((p, "e-mail address"))
        if me in b and b"\0" not in b[:8192]: hits.append((p, "home folder path"))
        if os.path.getsize(p) > 99_000_000: hits.append((p, "too big for GitHub"))
for h in sorted(set(hits)): print("  PROBLEM:", *h)
if hits: sys.exit("Not saved. Leave the file out with a ! line in files.txt, or remove the text.")
