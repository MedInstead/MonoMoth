"""Draws the Aero Glass cursor theme: clear glass shapes with a blue rim, in the spirit of the glossy desktops of 2006. build.py <output folder>"""
import math, os, struct, sys
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter
out = os.path.join(sys.argv[1], "cursors"); os.makedirs(out, exist_ok=True)
SIZES = (24, 32, 40, 48, 64, 72, 96)
Z, S = 256, 4                       # drawing size and oversampling
K = 1.1 / 190                       # the arrow is 190 units tall
def mask(paint):
    m = Image.new("L", (Z * S, Z * S)); d = ImageDraw.Draw(m); paint(d); return m
def pts(*p): return [(x * S, y * S) for x, y in p]
def soft(m, r): return m.filter(ImageFilter.GaussianBlur(r * S)).point(lambda v: 255 if v > 127 else 0) # rounds the corners
def grow(m, r): # an even border of r units
    n = m
    for _ in range(max(1, round(r * S / 4))): n = n.filter(ImageFilter.MaxFilter(9))
    return n.filter(ImageFilter.GaussianBlur(S * .8)).point(lambda v: 255 if v > 110 else 0)
def ramp(stops):
    y = np.linspace(0, 1, Z * S); c = [np.interp(y, [s[0] for s in stops], [s[1][i] for s in stops]) for i in range(3)]
    return Image.fromarray(np.repeat(np.stack(c, -1)[:, None], Z * S, 1).round().astype("uint8"))
def span(stops, box): # the ramp fitted to the shape's own height
    a, b = box[1] / (Z * S), box[3] / (Z * S); return ramp([(a + (b - a) * p, c) for p, c in stops])
GLASS = [(0, (255, 255, 255)), (.46, (232, 246, 255)), (.54, (186, 226, 252)), (1, (240, 251, 255))]
BLUE = [(0, (170, 230, 255)), (.46, (76, 172, 245)), (.54, (26, 120, 224)), (1, (96, 200, 255))]
RED = [(0, (255, 190, 196)), (.46, (240, 92, 104)), (.54, (208, 32, 50)), (1, (255, 128, 132))]
def glass(m, fill=GLASS, rim=(12, 58, 112), edge=5, shadow=True):
    big = grow(m, edge); im = Image.new("RGBA", m.size)
    if shadow:
        s = ImageChops.offset(big, 3 * S, 5 * S).filter(ImageFilter.GaussianBlur(4 * S)).point(lambda v: int(v * .38)); im.paste((4, 20, 48, 255), mask=s); a = im.getchannel("A"); im = Image.merge("RGBA", (*Image.new("RGB", m.size, (4, 20, 48)).split(), s))
    lay = Image.new("RGBA", m.size); lay.paste((*rim, 255), mask=big); lay.paste(span(fill, m.getbbox()).convert("RGBA"), mask=m)
    inner = ImageChops.subtract(m, m.filter(ImageFilter.GaussianBlur(3 * S)).point(lambda v: 255 if v > 200 else 0)); white = Image.new("RGBA", m.size, (255, 255, 255, 0)); white.putalpha(inner.point(lambda v: int(v * .75))); lay.alpha_composite(white) # lit inner edge
    im.alpha_composite(lay); return im.resize((Z, Z), Image.LANCZOS)
def over(*l):
    b = l[0].copy()
    for x in l[1:]: b.alpha_composite(x)
    return b
def turn(m, deg, c=(128, 128)): return m.rotate(deg, Image.BICUBIC, center=(c[0] * S, c[1] * S)).point(lambda v: 255 if v > 127 else 0)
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
ARROW = soft(mask(lambda d: d.polygon(pts((30, 22), (30, 184), (68, 148), (94, 208), (122, 196), (97, 138), (148, 134)), fill=255)), 2.5)
A, T = glass(ARROW), (28, 18)
def ring(cx, cy, r, w): return mask(lambda d: (d.ellipse([(cx - r) * S, (cy - r) * S, (cx + r) * S, (cy + r) * S], fill=255), d.ellipse([(cx - r + w) * S, (cy - r + w) * S, (cx + r - w) * S, (cy + r - w) * S], fill=0)))
N = 18
def spin(i, cx, cy, r, w): # a glass ring with a light running around it
    base = glass(ring(cx, cy, r, w), BLUE, edge=3); a = np.array(base).astype(float); yy, xx = np.mgrid[:Z, :Z]
    t = (np.degrees(np.arctan2(yy - cy, xx - cx)) - i * 360 / N) % 360; g = np.clip((t - 150) / 210, 0, 1) ** 1.6
    on = np.hypot(xx - cx, yy - cy); on = np.clip((r - 1 - on), 0, 1) * np.clip(on - (r - w + 1), 0, 1); a[..., :3] += (np.array([245, 253, 255]) - a[..., :3]) * (g * on)[..., None]
    return Image.fromarray(a.clip(0, 255).round().astype("uint8"))
def double(deg):
    m = mask(lambda d: (d.rectangle([(118 * S), 70 * S, 138 * S, 186 * S], fill=255), d.polygon(pts((128, 30), (164, 80), (92, 80)), fill=255), d.polygon(pts((128, 226), (164, 176), (92, 176)), fill=255))); return glass(soft(turn(m, deg), 2))
def single(deg): return glass(soft(turn(mask(lambda d: (d.rectangle([(116 * S), 80 * S, 140 * S, 216 * S], fill=255), d.polygon(pts((128, 30), (172, 94), (84, 94)), fill=255))), deg), 2))
def plus(cx, cy, r, w, v=True): return mask(lambda d: (d.rounded_rectangle([(cx - r) * S, (cy - w) * S, (cx + r) * S, (cy + w) * S], w * S * .6, fill=255), v and d.rounded_rectangle([(cx - w) * S, (cy - r) * S, (cx + w) * S, (cy + r) * S], w * S * .6, fill=255)))
def both(a, b): return ImageChops.lighter(a, b)
def bead(sign, fill=BLUE, c=(166, 184), r=38): # a gel bead with a white sign, beside the arrow
    b = glass(mask(lambda d: d.ellipse([(c[0] - r) * S, (c[1] - r) * S, (c[0] + r) * S, (c[1] + r) * S], fill=255)), fill, edge=4); w = Image.new("RGBA", (Z * S, Z * S)); w.paste((255, 255, 255, 255), mask=sign); return over(b, w.resize((Z, Z), Image.LANCZOS))
def hand():
    def p(d):
        R = lambda x0, y0, x1, y1, r: d.rounded_rectangle([x0 * S, y0 * S, x1 * S, y1 * S], r * S, fill=255)
        R(92, 20, 122, 150, 15); R(120, 88, 148, 150, 14); R(146, 94, 173, 150, 13); R(171, 104, 196, 160, 12); R(92, 122, 196, 216, 34)
        d.polygon(pts((94, 128), (94, 196), (120, 214), (62, 158)), fill=255); d.line(pts((64, 132), (100, 184)), fill=255, width=27 * S); d.ellipse([50 * S, 118 * S, 78 * S, 146 * S], fill=255)
    g = glass(soft(mask(p), 2)); l = Image.new("RGBA", (Z * S, Z * S)); d = ImageDraw.Draw(l)
    for x, y in ((121, 100), (147, 104), (172, 112)): d.line(pts((x, y), (x, 148)), fill=(12, 58, 112, 235), width=4 * S)
    return over(g, l.resize((Z, Z), Image.LANCZOS))
BAN = both(ring(128, 128, 84, 24), turn(plus(128, 128, 70, 11, False), -45)); C = (128, 128)
def slash(cx, cy): return turn(plus(cx, cy, 22, 6, False), -45, (cx, cy))
write("default", [A], T); write("help", [over(A, bead(mask(lambda d: (d.arc([150 * S, 160 * S, 182 * S, 190 * S], 180, 90, fill=255, width=8 * S), d.line(pts((166, 186), (166, 196)), fill=255, width=8 * S), d.ellipse([161 * S, 201 * S, 171 * S, 211 * S], fill=255)))))], T)
write("progress", [over(A, spin(i, 172, 178, 40, 17)) for i in range(N)], T, 55)
write("wait", [spin(i, 128, 128, 88, 34) for i in range(N)], C, 55)
write("crosshair", [glass(both(plus(128, 128, 88, 5), mask(lambda d: None)), edge=4)], C)
IB = soft(mask(lambda d: (d.rectangle([121 * S, 50 * S, 135 * S, 206 * S], fill=255), d.rounded_rectangle([100 * S, 38 * S, 156 * S, 52 * S], 5 * S, fill=255), d.rounded_rectangle([100 * S, 204 * S, 156 * S, 218 * S], 5 * S, fill=255))), 1)
write("text", [glass(IB, edge=4)], C); write("vertical-text", [glass(turn(IB, 90), edge=4)], C)
for n, deg in (("ns-resize", 0), ("ew-resize", 90), ("nesw-resize", -45), ("nwse-resize", 45)): write(n, [double(deg)], C)
write("move", [glass(soft(both(mask(lambda d: [d.polygon(pts(*[(128 + x * c - y * s, 128 + x * s + y * c) for x, y in ((0, -104), (32, -66), (-32, -66))]), fill=255) for c, s in ((1, 0), (0, 1), (-1, 0), (0, -1))]), plus(128, 128, 78, 10)), 2))], C)
write("pencil", [glass(soft(turn(mask(lambda d: d.polygon(pts((128, 226), (108, 180), (108, 40), (148, 40), (148, 180)), fill=255)), -45), 2))], (128 - 69, 128 + 69))
write("not-allowed", [glass(BAN, RED, (110, 10, 24))], C)
for n, deg, h in (("up-arrow", 0, (128, 30)), ("left-arrow", 90, (30, 128)), ("down-arrow", 180, (128, 226)), ("right-arrow", 270, (226, 128))): write(n, [single(deg)], h)
write("pointer", [hand()], (107, 20)); write("context-menu", [over(A, bead(mask(lambda d: [d.rounded_rectangle([148 * S, y * S, 184 * S, (y + 7) * S], 3 * S, fill=255) for y in (166, 181, 196)])))], T)
write("copy", [over(A, bead(plus(166, 184, 23, 5)))], T); write("no-drop", [over(A, bead(slash(166, 184), RED))], T)
write("alias", [over(A, bead(mask(lambda d: (d.line(pts((150, 200), (178, 172)), fill=255, width=9 * S), d.polygon(pts((186, 164), (186, 190), (160, 164)), fill=255)))))], T)
LENS = both(ring(112, 112, 76, 20), mask(lambda d: d.line(pts((166, 166), (218, 218)), fill=255, width=28 * S)))
for n, v in (("zoom-in", True), ("zoom-out", False)): write(n, [glass(both(LENS, plus(112, 112, 34, 8, v)))], (112, 112))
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
open(sys.argv[1] + "/index.theme", "w").write("[Icon Theme]\nName=Aero Glass\nComment=Clear glass pointers with a blue rim\nExample=default\n")
open(sys.argv[1] + "/cursor.theme", "w").write("[Icon Theme]\nName=Aero Glass\nInherits=Aero-Glass\n")
if len(sys.argv) > 2: A.crop(A.getbbox()).save(sys.argv[2])
