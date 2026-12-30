#!/usr/bin/env python3
"""The mouse pointers of this user, for the button in the island.
  pointers.py list        one line each: id|name|picture
  pointers.py size <id>   the size that makes it about as tall as the others
Every pointer theme in ~/.local/share/icons or ~/.icons joins in by itself."""
import configparser, os, struct, sys, zlib
HOME = os.path.expanduser("~"); CACHE = os.path.join(os.environ.get("XDG_CACHE_HOME") or HOME + "/.cache", "hud-pointers")
SIZES = {"Gothic-Sigil": 28, "Bone-White": 48, "Aero-Glass": 32, "Bibata-Modern-Ice": 40}  # chosen by eye; others are measured
TALL = 42
def arrow(d):
    for n in ("left_ptr", "default", "arrow"):
        if os.path.isfile(f"{d}/cursors/{n}"): return f"{d}/cursors/{n}"
def pictures(path):
    """{size: (width, height, pixels)}, the first frame of each size"""
    b = open(path, "rb").read(); out = {}
    if b[:4] != b"Xcur": return out
    for i in range(min(struct.unpack_from("<I", b, 12)[0], 4096)):
        kind, size, at = struct.unpack_from("<3I", b, 16 + 12 * i)
        if kind != 0xFFFD0002 or size in out: continue
        w, h = struct.unpack_from("<2I", b, at + 16)
        if 0 < w <= 512 and 0 < h <= 512 and at + 36 + w * h * 4 <= len(b): out[size] = (w, h, b[at + 36:at + 36 + w * h * 4])
    return out
def height(p): w, h, px = p; rows = [y for y in range(h) if max(px[y * w * 4 + 3:(y + 1) * w * 4:4]) > 40]; return rows[-1] - rows[0] + 1 if rows else 0
def png(p, path):
    w, h, px = p; rows = bytearray()
    for y in range(h):
        rows.append(0)
        for x in range(w):
            b, g, r, a = px[(y * w + x) * 4:(y * w + x) * 4 + 4]
            rows += bytes((min(255, c * 255 // a) if a else 0) for c in (r, g, b)) + bytes((a,))
    part = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    os.makedirs(CACHE, exist_ok=True); tmp = path + ".new"
    with open(tmp, "wb") as f: f.write(b"\x89PNG\r\n\x1a\n" + part(b"IHDR", struct.pack(">2I5B", w, h, 8, 6, 0, 0, 0)) + part(b"IDAT", zlib.compress(bytes(rows))) + part(b"IEND", b""))
    os.replace(tmp, path)
def themes():
    out = {}
    for base in (HOME + "/.local/share/icons", HOME + "/.icons"):
        for n in sorted(os.listdir(base)) if os.path.isdir(base) else []:
            if n not in out and "|" not in n and arrow(f"{base}/{n}"): out[n] = f"{base}/{n}"
    return out
def name(n, d):
    c = configparser.ConfigParser(interpolation=None, strict=False)
    try: c.read(d + "/index.theme", encoding="utf-8"); n = c.get("Icon Theme", "Name", fallback=n)
    except (configparser.Error, UnicodeDecodeError): pass
    return n.replace("|", " ").replace("-", " ").replace("_", " ").strip()
def main(a):
    all_ = themes()
    if a[:1] == ["list"]:
        for n, d in sorted(all_.items(), key=lambda x: (x[0] not in ("Gothic-Sigil", "Bone-White"), x[0] == "Bone-White", x[0].lower())):
            try:
                f = arrow(d); pic = f"{CACHE}/{n}-{int(os.path.getmtime(f))}.png"
                if not os.path.exists(pic): p = pictures(f); png(p[min(p, key=lambda s: abs(s - 96))], pic)
            except (OSError, ValueError, struct.error): continue # a broken theme is left out
            print(f"{n}|{name(n, d)}|{pic}")
    elif len(a) == 2 and a[0] == "size" and a[1] in all_:
        p = pictures(arrow(all_[a[1]])); print(SIZES.get(a[1]) or (min(p, key=lambda s: abs(height(p[s]) - TALL)) if p else 24))
    else: sys.exit(2)
main(sys.argv[1:])
