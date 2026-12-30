"""Builds the Linux cursor theme from the Gothic Sigil Cursor pictures (CYoJkoY, CC BY 4.0). build.py <output folder>
Changes made: converted to Xcursor, white "?" and "not allowed" bar, the move pointer turned 45 degrees, and copy, zoom, alias
and one-way arrows added from the same shapes."""
import os, struct, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
here = os.path.dirname(os.path.abspath(__file__)); out = os.path.join(sys.argv[1], "cursors"); os.makedirs(out, exist_ok=True)
SIZES = (24, 28, 32, 40, 48, 64, 72, 96)
K = 1.12 / 122                      # the arrow is 122 pixels tall in the pictures: a bit taller than the nominal size
def pic(n): return Image.open(f"{here}/{n}.png").convert("RGBA")
def mask_white(im, box=None):
    """Turns the black shapes inside box white, with a black edge around them."""
    a = np.array(im).astype(int); lum = a[..., :3].mean(2); region = np.zeros(lum.shape, bool)
    x0, y0, x1, y1 = box; region[y0:y1, x0:x1] = True
    ink = Image.fromarray(np.where(region & (lum < 128), a[..., 3], 0).astype("uint8"))
    core = ink.filter(ImageFilter.MinFilter(5)); r = np.where(region & (lum >= 128) & (a[..., 3] > 0), 0, 1)
    return ink, core, r
def ring(im=None):
    """The ring of the 'not allowed' pointer, without its bar."""
    im = pic("008"); a = np.array(im); h, w = a.shape[:2]; yy, xx = np.mgrid[:h, :w]
    s = np.array(im)[..., :3].mean(2) * (a[..., 3] > 128); ys, xs = np.where(s > 200); cx, cy = (xs.min() + xs.max()) / 2, (ys.min() + ys.max()) / 2
    rad = (xs.max() - xs.min()) / 2; a[np.hypot(xx - cx, yy - cy) < rad * 0.78] = 0
    return Image.fromarray(a), cx, cy, rad
def bar(im, p, q, w):
    big = Image.new("RGBA", (im.width * 4, im.height * 4)); d = ImageDraw.Draw(big)
    (x0, y0), (x1, y1) = p, q; L = float(np.hypot(x1 - x0, y1 - y0)); ux, uy = (x1 - x0) / L, (y1 - y0) / L
    for grow, c in ((5, (0, 0, 0, 255)), (0, (255, 255, 255, 255))):  # a long lozenge, like the other shapes
        g, e = w / 2 + grow, grow * 1.6
        pts = [(x0 - ux * e, y0 - uy * e), (x0 + ux * w - uy * g, y0 + uy * w + ux * g), (x1 - ux * w - uy * g, y1 - uy * w + ux * g),
               (x1 + ux * e, y1 + uy * e), (x1 - ux * w + uy * g, y1 - uy * w - ux * g), (x0 + ux * w + uy * g, y0 + uy * w - ux * g)]
        d.polygon([(x * 4, y * 4) for x, y in pts], fill=c)
    return Image.alpha_composite(im, big.resize(im.size, Image.LANCZOS))
def forbidden():
    im, cx, cy, r = ring(); k = r * 0.60; return bar(im, (cx - k, cy - k), (cx + k, cy + k), 11)
def loupe(plus):
    im, cx, cy, r = ring(); k = r * 0.5; im = bar(im, (cx - k, cy), (cx + k, cy), 11)
    return bar(im, (cx, cy - k), (cx, cy + k), 11) if plus else im
def badge(sym):
    """The arrow with a small sign beside it."""
    base = pic("001"); s = sym.crop(sym.getbbox()); f = 66 / max(s.size); s = s.resize((round(s.width * f), round(s.height * f)), Image.LANCZOS)
    base.alpha_composite(s, (128 - 33 + 5, 110 - 33 + 5 - 10)); return base
def question(n):
    im = pic(n); a = np.array(im); lum = a[..., :3].astype(int).mean(2); a_ = a.copy()
    region = np.zeros(lum.shape, bool); region[55:, 76:] = True; region &= ~np.array(pic("001").filter(ImageFilter.MaxFilter(3)))[..., 3].astype(bool)
    g = Image.fromarray(np.where(region, a[..., 3], 0).astype("uint8"))
    edge = g.filter(ImageFilter.MaxFilter(9)); L = Image.new("RGBA", im.size)
    L.paste((0, 0, 0, 255), mask=edge); L.paste((255, 255, 255, 255), mask=g.filter(ImageFilter.MinFilter(3))); L.alpha_composite(pic("001")); return L
def middle(im): x0, y0, x1, y1 = im.getbbox(); return (x0 + x1) / 2, (y0 + y1) / 2
def tip(im): # the arrow's point
    a = np.array(im)[..., 3] > 128; ys, xs = np.where(a); k = np.argmin(xs + ys); return xs[k], ys[k]
def top(im): x0, y0, x1, y1 = im.getbbox(); a = np.array(im)[y0 + 3, :, 3]; return np.where(a > 100)[0].mean(), y0 + 2
def shrink(im, s):
    w, h = max(1, round(im.width * s)), max(1, round(im.height * s)); p = np.array(im).astype(float); p[..., :3] *= p[..., 3:] / 255
    ch = [np.array(Image.fromarray(p[..., i].astype("float32")).resize((w, h), Image.LANCZOS if i == 3 else Image.BICUBIC)) for i in range(4)]
    al = np.clip(ch[3], 0, 255); col = np.clip(np.stack(ch[:3], -1), 0, al[..., None]); return np.dstack([col, al]).round().astype("uint8")
def write(name, frames, hot, delay=0, zoom=1.0):
    imgs = []
    for n in SIZES:
        s = K * n * zoom; small = [shrink(im, s) for im in frames]
        ys, xs = np.where(np.max([a[..., 3] for a in small], 0) > 0); x0, y0, x1, y1 = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
        for a in small:
            hx, hy = min(max(round(hot[0] * s) - x0, 0), x1 - x0 - 1), min(max(round(hot[1] * s) - y0, 0), y1 - y0 - 1)
            imgs.append((n, a[y0:y1, x0:x1], int(hx), int(hy)))
    toc, body, pos = b"", b"", 16 + 12 * len(imgs)
    for n, a, hx, hy in imgs:
        h, w = a.shape[:2]; c = struct.pack("<9I", 36, 0xFFFD0002, n, 1, w, h, hx, hy, delay) + a[..., [2, 1, 0, 3]].tobytes()
        toc += struct.pack("<3I", 0xFFFD0002, n, pos + len(body)); body += c
    open(f"{out}/{name}", "wb").write(b"Xcur" + struct.pack("<3I", 16, 0x10000, len(imgs)) + toc + body)
A = pic("001"); T = tip(A)
M = pic("013").rotate(45, Image.BICUBIC, center=middle(pic("013")))
write("default", [A], T)
write("help", [question(f"002_{i:02}") for i in range(1, 6)], T, 120)
write("progress", [pic(f"003_{i:02}") for i in range(1, 12)], T, 90)
W = [pic(f"004_{i:02}") for i in range(1, 12)]; write("wait", W, middle(W[0]), 90)
for name, n in (("crosshair", "005"), ("text", "006"), ("ns-resize", "009"), ("ew-resize", "010"), ("nesw-resize", "011"), ("nwse-resize", "012")): write(name, [pic(n)], middle(pic(n)))
V = pic("006").rotate(90, center=(125, 125)); write("vertical-text", [V], middle(V))
Q = pic("007"); a = np.array(Q); ys, xs = np.where((a[..., 3] > 128) & (a[..., :3].mean(2) > 200)); k = np.argmax(ys - xs); write("pencil", [Q], (xs[k], ys[k]))
F = forbidden(); write("not-allowed", [F], middle(F)); write("move", [M], middle(M))
for name, deg in (("up-arrow", 0), ("left-arrow", 90), ("down-arrow", 180), ("right-arrow", 270)):
    U = pic("014"); hx, hy = top(U); th = np.deg2rad(-deg); dx, dy = hx - 125, hy - 125
    write(name, [U.rotate(deg, Image.BICUBIC, center=(125, 125))], (125 + dx * np.cos(th) - dy * np.sin(th), 125 + dx * np.sin(th) + dy * np.cos(th)))
H = pic("015"); write("pointer", [H], top(H)); write("context-menu", [pic("017")], T)
write("copy", [badge(loupe(True))], T); write("alias", [badge(pic("014").rotate(-45, Image.BICUBIC))], T); write("no-drop", [badge(F)], T)
for name, p in (("zoom-in", True), ("zoom-out", False)): Z = loupe(p); write(name, [Z], middle(Z))
LINKS = {"default": "left_ptr arrow top_left_arrow right_ptr draft_large draft_small center_ptr", "help": "question_arrow whats_this left_ptr_help dnd-ask 5c6cd98b3f3ebcb1f9c7f1c204630408 d9ce0ab605698f320427677b458ad60b",
 "progress": "left_ptr_watch half-busy 00000000000000020006000e7e9ffc3f 08e8e1c95fe2fc01f976f1e063a24ccd 3ecb610c1bf2410f44200f48c40d3599", "wait": "watch", "crosshair": "cross tcross cross_reverse diamond_cross target plus cell color-picker",
 "text": "xterm ibeam", "ns-resize": "n-resize s-resize size_ver sb_v_double_arrow v_double_arrow double_arrow top_side bottom_side row-resize split_v 00008160000006810000408080010102 2870a09082c103050810ffdffffe0204",
 "ew-resize": "e-resize w-resize size_hor sb_h_double_arrow h_double_arrow left_side right_side col-resize split_h 028006030e0e7ebffc7f7070c0600140 14fef782d02440884392942c11205230",
 "nesw-resize": "ne-resize sw-resize size_bdiag top_right_corner bottom_left_corner fd_double_arrow fcf1c3c7cd4491d801f1e1c78f100000", "nwse-resize": "nw-resize se-resize size_fdiag top_left_corner bottom_right_corner bd_double_arrow c7088f0f3e6c8088236ef8e1e3e70000",
 "pencil": "draft", "not-allowed": "crossed_circle forbidden circle pirate 03b6e0fcb3499374a867c041f52298f0", "move": "fleur all-scroll all-resize size_all grabbing closedhand dnd-move dnd-none 4498f0e0c1937ffe01fd06f973665830 9081237383d90e509aa00f00170e968f fcf21c00b30f7e3f83fe0dfd12e71cff",
 "up-arrow": "up_arrow sb_up_arrow", "left-arrow": "sb_left_arrow", "down-arrow": "sb_down_arrow", "right-arrow": "sb_right_arrow",
 "pointer": "pointing_hand hand hand1 hand2 openhand grab 9d800788f1b08800ae810202380a0822 e29285e634086352946a0e7090d73106", "copy": "dnd-copy 1081e37283d90000800003c07f3ef6bf 6407b0e94181790501fd1e167b474872 b66166c04f8c3109214a4fbd64a50fc8",
 "alias": "link dnd-link 3085a0e285430894940527032f8b26df 640fb0e74195791501fd1ed57b41487f a2a266d0498c3104214a47bd64ab0fc8", "no-drop": "dnd-no-drop", "zoom-in": "zoom_in", "zoom-out": "zoom_out"}
for t, names in LINKS.items():
    for n in names.split():
        p = f"{out}/{n}"
        if os.path.lexists(p): os.unlink(p)
        os.symlink(t, p)
open(sys.argv[1] + "/index.theme", "w").write("[Icon Theme]\nName=Gothic Sigil\nComment=White gothic sigils. Pictures by CYoJkoY (CC BY 4.0), adapted for Linux\nExample=default\n")
open(sys.argv[1] + "/cursor.theme", "w").write("[Icon Theme]\nName=Gothic Sigil\nInherits=Gothic-Sigil\n")
