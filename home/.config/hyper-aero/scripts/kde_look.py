"""KDE side of a look: window colors, panel glass, window frames, icons, terminal and wallpaper.
Everything is made from the same palette the widgets use, for any accent, by day or by night."""
import json, os, re, subprocess, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import aero_tint, kv_glass
HOME = os.path.expanduser("~"); DATA = os.path.join(HOME, ".local/share"); AERO = os.path.join(HOME, ".config/hyper-aero")
VIDEO = "luisbocanegra.smart.video.wallpaper.reborn"

def base():
    text = open(os.path.join(HOME, ".config/quickshell/aero-desk/Pal.js"), encoding="utf-8").read()
    return {n.lower(): dict(re.findall(r'(\w+): "(#[0-9a-f]+)"', re.search(r"var %s = \{(.*?)\}" % n, text, re.S)[1])) for n in ("DAY", "NIGHT")}
EXTRA = {"day": dict(win="#eaf1f8", view="#f8fbfe", alt="#eef4fb", btn="#e9f2fc", head="#dbe8f6", sel="#1e6fd9", selText="#ffffff", edge="#0b308c", term="#f5f8fb"),
         "night": dict(win="#121e38", view="#0c1530", alt="#111c3a", btn="#1b2e5a", head="#16264a", sel="#1e6fd9", selText="#ffffff", edge="#6fd3ff", term="#0a1224")}
def palette(accent, mode):
    p = {**base()[mode], **EXTRA[mode]}
    return {k: aero_tint.recolor(v[:1] + v[1:], accent) if len(v) == 7 else "#" + v[1:3] + aero_tint.recolor("#" + v[3:], accent)[1:] for k, v in p.items()}
def rgb(c): c = c[-6:]; return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))
def csv(c): return ",".join(map(str, rgb(c)))
def svg(c, extra=1.0):
    """#aarrggbb -> fill color and opacity"""
    a = int(c[1:3], 16) / 255 if len(c) == 9 else 1.0
    return "#" + c[-6:], round(min(1, a * extra), 3)
def mix(a, b, t): x, y = rgb(a), rgb(b); return "#%02x%02x%02x" % tuple(round(x[i] + (y[i] - x[i]) * t) for i in range(3))
def name(accent, mode): return f"Aero-{accent}-{mode}"
def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True); tmp = path + ".tmp"
    open(tmp, "w", encoding="utf-8").write(text); os.replace(tmp, path)

# ---- window colors
def colors(accent, mode):
    p = palette(accent, mode); night = mode == "night"
    def group(g, bg, alt, fg=None, inactive=None):
        fg = fg or p["ink"]
        return f"[Colors:{g}]\n" + "\n".join(f"{k}={csv(v)}" for k, v in dict(BackgroundAlternate=alt, BackgroundNormal=bg, DecorationFocus=p["sky"], DecorationHover=p["sky"], ForegroundActive=p["accent"],
            ForegroundInactive=inactive or p["muted"], ForegroundLink=p["accent"] if night else p["blue"], ForegroundNegative=p["bad"], ForegroundNeutral=p["warn"], ForegroundNormal=fg, ForegroundPositive=p["ok"], ForegroundVisited=p["muted"]).items()) + "\n"
    out = [group("Window", p["win"], p["alt"]), group("View", p["view"], p["alt"]), group("Button", p["btn"], p["head"]), group("Header", p["head"], p["win"]), group("Tooltip", p["win"], p["alt"]),
           group("Complementary", p["win"], p["alt"]), group("Selection", p["sel"], p["blue"], p["selText"], mix(p["sel"], p["selText"], .7)), group("Header][Inactive", p["win"], p["alt"], p["muted"])]
    n = name(accent, mode)
    return "\n".join(out) + f"""
[ColorEffects:Disabled]
Color={csv(p['win'])}
ColorAmount=0
ColorEffect=0
ContrastAmount=0.55
ContrastEffect=1
IntensityAmount=0
IntensityEffect=0

[ColorEffects:Inactive]
ChangeSelectionColor=false
Enable=false

[General]
ColorScheme={n}
Name={n}

[KDE]
contrast=3

[WM]
activeBackground={csv(p['head'])}
activeBlend={csv(p['sky'])}
activeForeground={csv(p['ink'])}
inactiveBackground={csv(p['win'])}
inactiveBlend={csv(p['dim'])}
inactiveForeground={csv(p['muted'])}
"""

# ---- glass: nine-part frames, with the gloss line of old glass buttons in the middle
class Svg:
    def __init__(s): s.defs, s.body, s.n, s.y = [], [], 0, 0
    def grad(s, y0, y1, stops):
        s.n += 1; i = f"g{s.n}"
        s.defs.append(f'<linearGradient id="{i}" gradientUnits="userSpaceOnUse" x1="0" y1="{y0}" x2="0" y2="{y1}">' + "".join(f'<stop offset="{o}" stop-color="{svg(c)[0]}" stop-opacity="{svg(c)[1]}"/>' for o, c in stops) + "</linearGradient>"); return f"url(#{i})"
    def frame(s, pre, r, stops, border, bw=1.2, shadow=None, margin=None, mask=False, mid=60, inset=None):
        """stops: four colors, top / above the gloss line / below it / bottom"""
        pre = pre + "-" if pre else ""; W = 2 * r + mid; H = W; x, y = 10, s.y + 10; s.y += H + 60
        a, b, c, d = stops
        if r * 2 >= 34:  # a pill: the gloss line is exactly where the upper and lower parts meet
            top, midg, bot = s.grad(y, y + r, [(0, a), (1, b)]), s.grad(y + r, y + r + mid, [(0, b), (.5, b), (.5, c), (1, c)]), s.grad(y + H - r, y + H, [(0, c), (1, d)])
        else: top, midg, bot = svg(a), s.grad(y + r, y + r + mid, [(0, a), (.47, b), (.53, c), (1, d)]), svg(d)
        def put(i, shape, fill, ring=""):
            f = f'fill="{fill}"' if isinstance(fill, str) else f'fill="{fill[0]}" fill-opacity="{fill[1]}"'
            bc, bo = svg(border) if border else ("#000000", 0)
            s.body.append(f'<g id="{pre}{i}"><path d="{shape}" {f}/>' + (f'<path d="{ring}" fill="{bc}" fill-opacity="{bo}" fill-rule="evenodd"/>' if ring and border else "") + "</g>")
        X, Y = x + W, y + H; q = r - bw
        parts = dict(topleft=(f"M{x} {y + r}A{r} {r} 0 0 1 {x + r} {y}V{y + r}Z", top, f"M{x} {y + r}A{r} {r} 0 0 1 {x + r} {y}V{y + bw}A{q} {q} 0 0 0 {x + bw} {y + r}Z"),
            topright=(f"M{X - r} {y}A{r} {r} 0 0 1 {X} {y + r}H{X - r}Z", top, f"M{X - r} {y}A{r} {r} 0 0 1 {X} {y + r}H{X - bw}A{q} {q} 0 0 0 {X - r} {y + bw}Z"),
            bottomleft=(f"M{x} {Y - r}A{r} {r} 0 0 0 {x + r} {Y}V{Y - r}Z", bot, f"M{x} {Y - r}A{r} {r} 0 0 0 {x + r} {Y}V{Y - bw}A{q} {q} 0 0 1 {x + bw} {Y - r}Z"),
            bottomright=(f"M{X} {Y - r}A{r} {r} 0 0 1 {X - r} {Y}V{Y - r}Z", bot, f"M{X} {Y - r}A{r} {r} 0 0 1 {X - r} {Y}V{Y - bw}A{q} {q} 0 0 0 {X - bw} {Y - r}Z"),
            top=(f"M{x + r} {y}h{mid}v{r}h-{mid}Z", top, f"M{x + r} {y}h{mid}v{bw}h-{mid}Z"), bottom=(f"M{x + r} {Y - r}h{mid}v{r}h-{mid}Z", bot, f"M{x + r} {Y - bw}h{mid}v{bw}h-{mid}Z"),
            left=(f"M{x} {y + r}h{r}v{mid}h-{r}Z", midg, f"M{x} {y + r}h{bw}v{mid}h-{bw}Z"), right=(f"M{X - r} {y + r}h{r}v{mid}h-{r}Z", midg, f"M{X - bw} {y + r}h{bw}v{mid}h-{bw}Z"),
            center=(f"M{x + r} {y + r}h{mid}v{mid}h-{mid}Z", midg, ""))
        for i, (shape, fill, ring) in parts.items(): put(i, shape, fill, ring)
        if mask:
            s.body.append(f'<g transform="translate({W + 40} 0)">' + "".join(f'<path id="mask-{pre}{i}" d="{v[0]}" fill="#000000"/>' for i, v in parts.items()) + "</g>")
        s.hint(pre + "hint-stretch-borders")  # without it Plasma repeats the sides, and the gloss line breaks
        for side in ("top", "bottom", "left", "right"):
            if margin is not None:
                m = margin if isinstance(margin, (int, float)) else margin[0 if side in ("top", "bottom") else 1]
                s.body.append(f'<rect id="{pre}hint-{side}-margin" x="{-60}" y="{s.y}" width="{m}" height="{m}" fill="#ff00ff"/>')
        if shadow: s.shadow(pre, r, shadow, x + 2 * W + 120, y, mid)
    def shadow(s, pre, r, color, x, y, mid):
        c, o = svg(color); e = 12; R = r + e; W = 2 * R + mid
        def lin(x1, y1, x2, y2):
            s.n += 1; s.defs.append(f'<linearGradient id="g{s.n}" gradientUnits="userSpaceOnUse" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}"><stop offset="0" stop-color="{c}" stop-opacity="{o}"/><stop offset=".4" stop-color="{c}" stop-opacity="{o * .4:.3f}"/><stop offset="1" stop-color="{c}" stop-opacity="0"/></linearGradient>'); return f"url(#g{s.n})"
        def rad(cx, cy):
            s.n += 1; k = r / R; s.defs.append(f'<radialGradient id="g{s.n}" gradientUnits="userSpaceOnUse" cx="{cx}" cy="{cy}" r="{R}"><stop offset="{k:.3f}" stop-color="{c}" stop-opacity="{o}"/><stop offset="{k + (1 - k) * .4:.3f}" stop-color="{c}" stop-opacity="{o * .4:.3f}"/><stop offset="1" stop-color="{c}" stop-opacity="0"/></radialGradient>'); return f"url(#g{s.n})"
        X, Y = x + W, y + W
        for i, cx, cy, d in (("topleft", x + R, y + R, f"M{x} {y}h{R}v{e}A{r} {r} 0 0 0 {x + e} {y + R}H{x}Z"), ("topright", X - R, y + R, f"M{X} {y}h-{R}v{e}A{r} {r} 0 0 1 {X - e} {y + R}H{X}Z"),
                             ("bottomleft", x + R, Y - R, f"M{x} {Y}h{R}v-{e}A{r} {r} 0 0 1 {x + e} {Y - R}H{x}Z"), ("bottomright", X - R, Y - R, f"M{X} {Y}h-{R}v-{e}A{r} {r} 0 0 0 {X - e} {Y - R}H{X}Z")):
            s.body.append(f'<path id="shadow-{pre}{i}" d="{d}" fill="{rad(cx, cy)}"/>')
        for i, bx, by, w, h, g in (("top", x + R, y, mid, R, (0, y + e, 0, y)), ("bottom", x + R, Y - R, mid, R, (0, Y - e, 0, Y)), ("left", x, y + R, R, mid, (x + e, 0, x, 0)), ("right", X - R, y + R, R, mid, (X - e, 0, X, 0))):
            clip = dict(top=(bx, by, w, e), bottom=(bx, Y - e, w, e), left=(bx, by, e, h), right=(X - e, by, e, h))[i]
            s.body.append(f'<g id="shadow-{pre}{i}"><rect x="{bx}" y="{by}" width="{w}" height="{h}" fill="#000000" fill-opacity="0"/><rect x="{clip[0]}" y="{clip[1]}" width="{clip[2]}" height="{clip[3]}" fill="{lin(*g)}"/></g>')
        s.body.append(f'<rect id="shadow-{pre}center" x="{x + R}" y="{y + R}" width="{mid}" height="{mid}" fill="#000000" fill-opacity="0"/>')
        for side in ("top", "bottom", "left", "right"): s.body.append(f'<rect id="shadow-{pre}hint-{side}-margin" x="-40" y="{y}" width="{e}" height="{e}" fill="#ff00ff"/>')
    def hint(s, i): s.body.append(f'<rect id="{i}" x="-100" y="0" width="1" height="1" fill="#ff00ff"/>')
    def text(s): return f'<svg xmlns="http://www.w3.org/2000/svg" width="900" height="{s.y + 40}" viewBox="0 0 900 {s.y + 40}"><defs>{"".join(s.defs)}</defs>\n' + "\n".join(s.body) + "\n</svg>\n"

def glass(p, night): # the four colors of a card
    return [p["card0"], p["card1"], p["card2"], p["card3"]]
def gel(p): return [p["fill0"], p["fill1"], p["fill2"], p["fill1"]]
def alpha(c, a): return "#%02x%s" % (round(a * 255), c[-6:])
def plasma(accent, mode):
    """the Plasma style: panels, popups, tooltips, buttons, task buttons"""
    p = palette(accent, mode); night = mode == "night"; out = {}
    def one(f): s = Svg(); f(s); return s.text()
    g = glass(p, night)
    if night: g = [alpha(g[0], .80), alpha(g[1], .72), alpha(g[2], .68), alpha(g[3], .74)]
    else: g = [alpha("#ffffff", .92), alpha("#ffffff", .72), alpha(p["win"], .58), alpha(p["view"], .66)]
    popup = [alpha(c, min(1, int(c[1:3], 16) / 255 + (.10 if night else .06))) for c in g]
    solid = [alpha(c, .985) for c in (g if not night else [mix(p["card0"], p["win"], .3), p["win"], mix(p["card2"], p["win"], .4), p["win"]])]
    edge = p["cardBorder"]
    def back(stops, r, margin):
        def f(s): s.frame("", r, stops, edge, shadow=p["shadow"], margin=margin, mask=True)
        return one(f)
    out["widgets/panel-background"] = back(g, 18, (3, 9)); out["dialogs/background"] = back(popup, 14, 8); out["widgets/tooltip"] = back(popup, 10, 7); out["widgets/background"] = back(g, 14, 9); out["widgets/translucentbackground"] = back(g, 14, 9)
    for v in ("translucent", "solid", "opaque"):
        st = {"translucent": (g, popup)}.get(v, (solid, solid))
        out[v + "/widgets/panel-background"] = back(st[0], 18, (3, 9)); out[v + "/dialogs/background"] = back(st[1], 14, 8); out[v + "/widgets/tooltip"] = back(st[1], 10, 7); out[v + "/widgets/background"] = back(st[0], 14, 9)
    btn = [p["btn0"], p["btn1"], p["btn2"], p["btn3"]]; none = [alpha("#ffffff", 0)] * 4; soft = [alpha(p["sky"], a) for a in (.34, .22, .14, .22)]; on = [alpha(c, .92) for c in gel(p)]
    def button(s):
        s.frame("normal", 11, btn, p["btnBorder"], margin=6); s.frame("pressed", 11, on, p["btnBorder"], margin=6); s.frame("hover", 11, soft, p["sky"], margin=6); s.frame("focus", 11, none, p["sky"], bw=1.6, margin=6)
        s.frame("toolbutton-hover", 9, soft, alpha(p["sky"], .5), margin=6); s.frame("toolbutton-pressed", 9, on, p["btnBorder"], margin=6); s.frame("toolbutton-focus", 9, none, p["sky"], margin=6); s.frame("shadow", 11, none, None, margin=0)
    out["widgets/button"] = one(button)
    def items(s):
        s.frame("normal", 8, none, None, margin=4); s.frame("hover", 8, soft, alpha(p["sky"], .45), margin=4); s.frame("selected", 8, [alpha(c, .55) for c in gel(p)], alpha(p["sky"], .7), margin=4); s.frame("selected+hover", 8, [alpha(c, .72) for c in gel(p)], p["sky"], margin=4)
    out["widgets/viewitem"] = one(items); out["widgets/listitem"] = None
    def tasks(s):
        for pos in ("", "north-", "south-", "east-", "west-"):
            s.frame(pos + "normal", 9, [alpha(p["ink"], a) for a in (.10, .06, .03, .06)], alpha(p["ink"], .16), margin=5); s.frame(pos + "minimized", 9, [alpha(p["ink"], .03)] * 4, alpha(p["ink"], .10), margin=5)
            s.frame(pos + "hover", 9, soft, p["sky"], margin=5); s.frame(pos + "focus", 9, on, p["btnBorder"], margin=5); s.frame(pos + "attention", 9, [alpha(p["warn"], a) for a in (.75, .6, .5, .6)], p["warn"], margin=5); s.frame(pos + "progress", 9, [alpha(p["ok"], .5)] * 4, None, margin=5)
    out["widgets/tasks"] = one(tasks)
    def field(s):
        s.frame("base", 10, [p["field"]] * 4, p["fieldBorder"], margin=6); s.frame("focus", 10, none, p["sky"], bw=1.8, margin=6); s.frame("hover", 10, none, p["sky"], margin=6); s.frame("focusframe", 10, none, p["sky"], bw=1.8, margin=6)
    out["widgets/lineedit"] = one(field)
    def bar(s): s.frame("bar-inactive", 4, [p["track"]] * 4, None, bw=0, margin=0, mid=20); s.frame("bar-active", 4, [alpha(c, 1) for c in gel(p)], None, bw=0, margin=0, mid=20)
    out["widgets/bar_meter_horizontal"] = one(bar)
    return {k: v for k, v in out.items() if v}

# ---- window frames
def frames(accent, mode):
    p = palette(accent, mode); night = mode == "night"
    def deco(s):
        top = [alpha(mix(p["head"], "#ffffff", .55 if not night else .12), .95), alpha(mix(p["head"], "#ffffff", .25 if not night else .05), .88), alpha(p["head"], .82), alpha(p["win"], .92)]
        low = [alpha(p["win"], .80), alpha(p["win"], .74), alpha(p["win"], .68), alpha(p["win"], .78)]
        for pre, st, edge in (("decoration", top, p["sky"]), ("decoration-inactive", low, alpha(p["muted"], .55))): frame(s, pre, st, edge, 14)
        for pre, st in (("decoration-maximized", top), ("decoration-maximized-inactive", low)):
            y = s.y + 10; s.y += 90; s.body.append(f'<rect id="{pre}-center" x="10" y="{y}" width="60" height="32" fill="{s.grad(y, y + 32, [(0, st[0]), (.47, st[1]), (.53, st[2]), (1, st[3])])}"/>')
    def frame(s, pre, st, edge, r):
        # the title bar is the top part; the sides and the bottom are thin edges, with a soft shadow outside
        T, B, P, M = 34, 3, 14, 60; x0, y0 = 10, s.y + 10; s.y += T + M + B + 2 * P + 30
        x, y, X, Y = x0 + P, y0 + P, x0 + P + r + M + r, y0 + P + T + M + B; c, o = svg(edge); sc = svg(p["shadow"])
        fill = s.grad(y, y + T, [(0, st[0]), (.47, st[1]), (.53, st[2]), (1, st[3])]); low = svg(st[3]); bw = 1.6
        def add(i, box, *paths): s.body.append(f'<g id="{pre}-{i}"><rect x="{box[0]}" y="{box[1]}" width="{box[2]}" height="{box[3]}" fill="#000000" fill-opacity="0"/>' + "".join(paths) + "</g>")
        path = lambda d, f, a=1, e="": f'<path d="{d}" fill="{f}" fill-opacity="{a}" {e}/>'
        def lin(x1, y1, x2, y2):
            s.n += 1; s.defs.append(f'<linearGradient id="g{s.n}" gradientUnits="userSpaceOnUse" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}"><stop offset="0" stop-color="{sc[0]}" stop-opacity="{sc[1]}"/><stop offset=".4" stop-color="{sc[0]}" stop-opacity="{sc[1] * .4:.3f}"/><stop offset="1" stop-color="{sc[0]}" stop-opacity="0"/></linearGradient>'); return f"url(#g{s.n})"
        def rad(cx, cy, k):  # Qt draws no clip paths, so every piece of shadow has its exact shape
            s.n += 1; R = k + P; s.defs.append(f'<radialGradient id="g{s.n}" gradientUnits="userSpaceOnUse" cx="{cx}" cy="{cy}" r="{R}"><stop offset="{k / R:.3f}" stop-color="{sc[0]}" stop-opacity="{sc[1]}"/><stop offset="{(k + P * .4) / R:.3f}" stop-color="{sc[0]}" stop-opacity="{sc[1] * .4:.3f}"/><stop offset="1" stop-color="{sc[0]}" stop-opacity="0"/></radialGradient>'); return f"url(#g{s.n})"
        yt, yb, L, Rr, U, D = y + T, y + T + M, lin(x, 0, x0, 0), lin(X, 0, X + P, 0), lin(0, y, 0, y0), lin(0, Y, 0, Y + P)
        shade = dict(top=[(f"M{x + r} {y0}h{M}v{P}h-{M}Z", U)], bottom=[(f"M{x + r} {Y}h{M}v{P}h-{M}Z", D)], left=[(f"M{x0} {yt}h{P}v{M}h-{P}Z", L)], right=[(f"M{X} {yt}h{P}v{M}h-{P}Z", Rr)],
            topleft=[(f"M{x0} {y0}H{x + r}V{y}A{r} {r} 0 0 0 {x} {y + r}H{x0}Z", rad(x + r, y + r, r)), (f"M{x0} {y + r}H{x}V{yt}H{x0}Z", L)],
            topright=[(f"M{X + P} {y0}H{X - r}V{y}A{r} {r} 0 0 1 {X} {y + r}H{X + P}Z", rad(X - r, y + r, r)), (f"M{X + P} {y + r}H{X}V{yt}H{X + P}Z", Rr)],
            bottomleft=[(f"M{x0} {Y + P}H{x + 3}V{Y}A3 3 0 0 1 {x} {Y - 3}H{x0}Z", rad(x + 3, Y - 3, 3)), (f"M{x + 3} {Y}H{x + r}V{Y + P}H{x + 3}Z", D)],
            bottomright=[(f"M{X + P} {Y + P}H{X - 3}V{Y}A3 3 0 0 0 {X} {Y - 3}H{X + P}Z", rad(X - 3, Y - 3, 3)), (f"M{X - 3} {Y}H{X - r}V{Y + P}H{X - 3}Z", D)])
        def region(i, bx, by, w, h, *paths): add(i, (bx, by, w, h), *[path(d, g) for d, g in shade[i]], *paths)
        region("topleft", x0, y0, P + r, P + T, path(f"M{x} {y + r}A{r} {r} 0 0 1 {x + r} {y}V{y + T}H{x}Z", fill), path(f"M{x} {y + r}A{r} {r} 0 0 1 {x + r} {y}V{y + bw}A{r - bw} {r - bw} 0 0 0 {x + bw} {y + r}V{y + T}H{x}Z", c, o))
        region("top", x + r, y0, M, P + T, path(f"M{x + r} {y}h{M}v{T}h-{M}Z", fill), path(f"M{x + r} {y}h{M}v{bw}h-{M}Z", c, o))
        region("topright", X - r, y0, P + r, P + T, path(f"M{X - r} {y}A{r} {r} 0 0 1 {X} {y + r}V{y + T}H{X - r}Z", fill), path(f"M{X - r} {y}A{r} {r} 0 0 1 {X} {y + r}V{y + T}H{X - bw}V{y + r}A{r - bw} {r - bw} 0 0 0 {X - r} {y + bw}Z", c, o))
        region("left", x0, y + T, P + r, M, path(f"M{x} {y + T}h{B}v{M}h-{B}Z", *low), path(f"M{x} {y + T}h{bw}v{M}h-{bw}Z", c, o)); region("right", X - r, y + T, P + r, M, path(f"M{X - B} {y + T}h{B}v{M}h-{B}Z", *low), path(f"M{X - bw} {y + T}h{bw}v{M}h-{bw}Z", c, o))
        b0 = y + T + M
        region("bottomleft", x0, b0, P + r, B + P, path(f"M{x} {b0}H{x + r}V{Y}H{x + 3}A3 3 0 0 1 {x} {Y - 3}Z", *low), path(f"M{x} {b0}H{x + bw}V{Y - bw}H{x + r}V{Y}H{x + 3}A3 3 0 0 1 {x} {Y - 3}Z", c, o))
        region("bottom", x + r, b0, M, B + P, path(f"M{x + r} {b0}h{M}v{B}h-{M}Z", *low), path(f"M{x + r} {Y - bw}h{M}v{bw}h-{M}Z", c, o))
        region("bottomright", X - r, b0, P + r, B + P, path(f"M{X} {b0}H{X - r}V{Y}H{X - 3}A3 3 0 0 0 {X} {Y - 3}Z", *low), path(f"M{X} {b0}H{X - bw}V{Y - bw}H{X - r}V{Y}H{X - 3}A3 3 0 0 0 {X} {Y - 3}Z", c, o))
        add("center", (x + r, y + T, M, M))
    s = Svg(); deco(s); files = {"decoration.svg": s.text()}
    def orb(color, glyph, ink):
        s = Svg()
        for k, st in enumerate(("active", "hover", "pressed", "inactive", "deactivated")):
            y = 10 + 40 * k; c = {"active": color, "hover": mix(color, "#ffffff", .22), "pressed": mix(color, "#000000", .25), "inactive": mix(p["win"], p["muted"], .35), "deactivated": mix(p["win"], p["muted"], .2)}[st]
            f = s.grad(y, y + 22, [(0, mix(c, "#ffffff", .62)), (.48, mix(c, "#ffffff", .12)), (.52, c), (1, mix(c, "#ffffff", .30))]); i = ink if st in ("active", "hover", "pressed") else alpha(p["ink"], .55); ic, io = svg(i)
            s.body.append(f'<g id="{st}-center"><rect x="10" y="{y}" width="22" height="22" fill="#000000" fill-opacity="0"/><circle cx="21" cy="{y + 11}" r="10.4" fill="{mix(c, "#000000", .35)}" fill-opacity=".8"/><circle cx="21" cy="{y + 11}" r="9.4" fill="{f}"/><ellipse cx="21" cy="{y + 6.4}" rx="6.4" ry="3.4" fill="#ffffff" fill-opacity=".42"/>'
                          f'<path transform="translate(10 {y})" d="{glyph}" fill="none" stroke="{ic}" stroke-opacity="{io}" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/></g>')
        s.y = 210; return s.text()
    blue, white = p["sky"] if not night else p["blue"], "#ffffff"
    files["close.svg"] = orb(p["bad"], "M8 8l6 6M14 8l-6 6", white); files["maximize.svg"] = orb(blue, "M7.6 7.6h6.8v6.8h-6.8z", white); files["restore.svg"] = orb(blue, "M7.4 9.4h5.2v5.2h-5.2zM9.6 7.4h5v5", white); files["minimize.svg"] = orb(blue, "M7.5 13.6h7", white)
    files["keepabove.svg"] = orb(blue, "M7.5 12.5l3.5-3.5 3.5 3.5", white); files["keepbelow.svg"] = orb(blue, "M7.5 9.5l3.5 3.5 3.5-3.5", white); files["alldesktops.svg"] = orb(blue, "M11 10.9v.2", white); files["help.svg"] = orb(blue, "M9 9a2 2 0 1 1 2 2v1M11 14.4v.1", white)
    n = name(accent, mode)
    files[n + "rc"] = f"""[General]
ActiveTextColor={csv(p['ink'])},255
InactiveTextColor={csv(p['muted'])},255
UseTextShadow=false
TitleAlignment=Center
TitleVerticalAlignment=Center
Animation=120
LeftButtons=MS
RightButtons=IAX
Shadow=true

[Layout]
BorderLeft=3
BorderRight=3
BorderBottom=3
TitleEdgeTop=6
TitleEdgeBottom=6
TitleEdgeLeft=10
TitleEdgeRight=10
TitleEdgeTopMaximized=5
TitleEdgeBottomMaximized=5
TitleEdgeLeftMaximized=8
TitleEdgeRightMaximized=8
TitleBorderLeft=8
TitleBorderRight=8
TitleHeight=22
ButtonWidth=22
ButtonHeight=22
ButtonSpacing=5
ButtonMarginTop=0
ExplicitButtonSpacer=10
PaddingTop=14
PaddingBottom=14
PaddingLeft=14
PaddingRight=14
"""
    files["metadata.desktop"] = f"[Desktop Entry]\nName={n}\nComment=Glossy glass window frames for the Frutiger Aero theme\nType=Service\nX-KDE-PluginInfo-Name={n}\nX-KDE-PluginInfo-License=GPL-3.0\n"
    files["metadata.json"] = json.dumps({"KPlugin": {"Id": n, "Name": n, "Description": "Glossy glass window frames for the Frutiger Aero theme", "License": "GPL-3.0"}}, indent=2) + "\n"
    return files

# ---- terminal
def konsole(accent, mode):
    conf = open(os.path.join(AERO, "theme", mode, "kitty.conf"), encoding="utf-8").read(); c = dict(re.findall(r"(?m)^(\w+)\s+(#[0-9a-fA-F]{6})", conf)); t = lambda k, d: aero_tint.recolor(c.get(k, d), accent); p = palette(accent, mode)
    out = f"[General]\nDescription=Frutiger Aero\nOpacity={.82 if mode == 'day' else .72}\nBlur=true\n\n[Background]\nColor={csv(t('background', p['term']))}\n\n[BackgroundIntense]\nColor={csv(t('background', p['term']))}\n\n[Foreground]\nColor={csv(t('foreground', p['ink']))}\n\n[ForegroundIntense]\nBold=true\nColor={csv(t('foreground', p['ink']))}\n"
    day = "0b0d12 c4283b 0f7b5a a8650a 1e6fd9 7a3fc0 0e7c9c c6d0db 5a6270 e0384f 14986c c77d12 1446c2 9a5be0 1496b8 ffffff".split()
    def ansi(i): v = c.get(f"color{i}", "#" + day[i]); return csv(aero_tint.recolor(v, accent) if i in (0, 4, 6, 12, 14) else v)
    for i in range(8): out += f"\n[Color{i}]\nColor={ansi(i)}\n\n[Color{i}Intense]\nColor={ansi(i + 8)}\n"
    return out

# ---- put it on the desktop
def sh(*a, timeout=20):
    try: return subprocess.run(a, capture_output=True, text=True, timeout=timeout, stdin=subprocess.DEVNULL)
    except (OSError, subprocess.TimeoutExpired): return None
def build(accent, mode):
    n = name(accent, mode); stamp = os.path.getmtime(os.path.abspath(__file__)); mark = os.path.join(DATA, "aurorae/themes", n, "metadata.json")
    if os.path.exists(mark) and os.path.getmtime(mark) >= stamp: return n
    write(f"{DATA}/color-schemes/{n}.colors", colors(accent, mode))
    for f, t in plasma(accent, mode).items(): write(f"{DATA}/plasma/desktoptheme/{n}/{f}.svg", t)
    write(f"{DATA}/plasma/desktoptheme/{n}/metadata.json", json.dumps({"KPlugin": {"Id": n, "Name": n, "Description": "Glossy glass for the Frutiger Aero theme", "License": "GPL-3.0", "Version": str(int(stamp))}, "X-Plasma-API": "5.0"}, indent=2) + "\n")
    write(f"{DATA}/plasma/desktoptheme/{n}/plasmarc", "[AdaptiveTransparency]\nenabled=false\n\n[ContrastEffect]\nenabled=false\n\n[BlurBehindEffect]\nenabled=true\n")
    for f, t in frames(accent, mode).items(): write(f"{DATA}/aurorae/themes/{n}/{f}", t)
    return n
def wallpaper(path):
    if path.endswith((".jpg", ".png", ".webp")): plug, conf = "org.kde.image", {"Image": "file://" + path}
    else: plug, conf = VIDEO, {"VideoUrls": json.dumps([{"filename": "file://" + path, "enabled": True, "duration": 0, "customDuration": 0, "playbackRate": 0, "alternativePlaybackRate": 0, "loop": True}], separators=(",", ":")), "LastVideo": "file://" + path, "LastVideoPosition": 0}
    js = f"for (const d of desktops()) {{ if (d.screen < 0) continue; if (d.wallpaperPlugin !== '{plug}') d.wallpaperPlugin = '{plug}'; d.currentConfigGroup = ['Wallpaper', '{plug}', 'General']; const c = {json.dumps(conf)}; for (const k in c) d.writeConfig(k, c[k]); d.reloadConfig(); }}"
    return sh("qdbus6", "org.kde.plasmashell", "/PlasmaShell", "org.kde.PlasmaShell.evaluateScript", js)
def apply_colors(accent, mode): sh("plasma-apply-colorscheme", build(accent, mode)); sh("gsettings", "set", "org.gnome.desktop.interface", "color-scheme", "prefer-dark" if mode == "night" else "prefer-light")
def apply_glass(accent, mode): sh("plasma-apply-desktoptheme", build(accent, mode))
def apply_frames(accent, mode):
    k = ("kwriteconfig6", "--file", "kwinrc", "--group", "org.kde.kdecoration2", "--key")
    sh(*k, "library", "org.kde.kwin.aurorae"); sh(*k, "theme", "__aurorae__svg__" + build(accent, mode)); sh(*k, "ButtonsOnLeft", "MS"); sh(*k, "ButtonsOnRight", "IAX"); 
    p = palette(accent, mode); e = ("kwriteconfig6", "--file", "kwinrc", "--group", "Effect-mouseclick", "--key")
    for i, c in enumerate((p["sky"], p["accent"], p["ok"]), 1): sh(*e, f"Color{i}", csv(c))
    sh(*e, "ShowText", "--type", "bool", "false")  # only the rings, without the word "Left" beside them
    sh("qdbus6", "org.kde.KWin", "/KWin", "reconfigure")
def apply_icons(accent, mode): sh("/usr/lib/plasma-changeicons", "Papirus-Dark" if mode == "night" else "Papirus-Light")
def orb_art(p):
    """a gel orb in colored half blocks for the terminal's welcome screen"""
    N, out = 28, []
    def at(x, y):  # x, y from -1 to 1
        d = (x * x + y * y) ** .5
        if d > 1: return None
        if d > .90: return mix(p["fill0"], "#ffffff", .55)
        c = mix(p["fill1"], p["fill2"], max(0, min(1, (y + .75) / .75))) if y < 0 else mix(p["fill2"], p["fill0"], (y / .9) ** 1.3)
        if y < -.06: k = 1 - ((x / .66) ** 2 + ((y + .44) / .36) ** 2); c = mix(c, "#ffffff", max(0, min(.8, k * 1.5)) * (.35 + .65 * (-y)))
        if -.36 < x < .36 and -.30 < y < .36 and x + .36 >= (.36 - y) * 1.09: c = "#ffffff"
        return c
    g = lambda c, back: "\x1b[%d;2;%d;%d;%dm" % (48 if back else 38, *rgb(c))
    for r in range(N // 2):
        l = ""
        for i in range(N):
            x = (i + .5) / N * 2 - 1; t, b = at(x, (2 * r + .5) / N * 2 - 1), at(x, (2 * r + 1.5) / N * 2 - 1)
            l += " " if not t and not b else g(t, 0) + "▀\x1b[0m" if not b else g(b, 0) + "▄\x1b[0m" if not t else g(t, 0) + g(b, 1) + "▀\x1b[0m"
        out.append(l)
    return "\n".join(out) + "\n"
def apply_terminal(accent, mode):
    p = palette(accent, mode); write(f"{DATA}/konsole/FrutigerAero.colorscheme", konsole(accent, mode)); write(f"{HOME}/.config/fastfetch/art/aero-orb.txt", orb_art(p))
    write(f"{HOME}/.config/cava/config", f"[general]\nbar_width = 2\nbar_spacing = 1\n\n[color]\ngradient = 1\ngradient_color_1 = '{p['fill2'][-7:]}'\ngradient_color_2 = '{p['fill1'][-7:]}'\ngradient_color_3 = '{p['fill0'][-7:]}'\n")

# ---- programs
def kvantum(accent, mode):
    """Dolphin's see-through style of the first theme (DolphinClear), its grays turned into this palette"""
    src = f"{HOME}/.config/Kvantum/DolphinClear/DolphinClear"; p = palette(accent, mode); night = mode == "night"
    if not os.path.isfile(src + ".svg"): return False
    dark, light = (mix(p["win"], "#000000", .45), p["ink"]) if night else (p["ink"], "#ffffff")
    def one(m):
        c, a = m[1], m[2] or ""
        r, g, b = rgb("#" + c); l = (r + g + b) / 765
        if c.lower() in ("727274", "15539e"): return p["sel"] + a
        if max(r, g, b) - min(r, g, b) > 24: return (p["accent"] if b >= r else p["bad"])[-7:] + a
        t = l if night else 1 - l; mid = mix(p["win"], p["sky"], .30 if night else .45)  # blue halfway, not gray
        return (mix(dark, mid, t / .4) if t < .4 else mix(mid, light, (t - .4) / .6)) + a
    fix = lambda t: re.sub(r"#([0-9a-fA-F]{6})([0-9a-fA-F]{2})?\b", one, t)
    conf = re.sub(r"(?m)^([\w.]*color)=white$", r"\1=#ffffff", open(src + ".kvconfig", encoding="utf-8").read()); conf = re.sub(r"(?m)^([\w.]*color)=black$", r"\1=#000000", conf); conf = fix(conf)
    conf = re.sub(r"(?m)^(highlight\.text\.color)=.*$", r"\1=#ffffff", conf)
    if not night: conf = re.sub(r"(?m)^reduce_window_opacity=.*$", "reduce_window_opacity=35", conf)
    conf, art = kv_glass.style(conf, fix(re.sub(r"#fff\b", "#ffffff", open(src + ".svg", encoding="utf-8").read())), p, night, mix)
    write(f"{HOME}/.config/Kvantum/AeroClear/AeroClear.kvconfig", conf); write(f"{HOME}/.config/Kvantum/AeroClear/AeroClear.svg", art); return True
def apply_programs(accent, mode):
    if kvantum(accent, mode):
        r = sh("qdbus6"); busy = any(l.strip().startswith("/dolphin/Dolphin_") for n in (r.stdout.split() if r else []) if n.startswith("org.kde.dolphin-") for l in (getattr(sh("qdbus6", n), "stdout", "") or "").splitlines())
        if not busy and not os.environ.get("RICE_TEST"): sh("systemctl", "--user", "try-restart", "plasma-dolphin.service")  # open windows are left alone
    f = f"{HOME}/.config/Code/User/settings.json"  # VS Code: a light or a dark theme under the glass
    try: t = open(f, encoding="utf-8").read()
    except OSError: return
    want = '"workbench.colorTheme": "Default %s Modern"' % ("Dark" if mode == "night" else "Light"); new, n = re.subn(r'"workbench\.colorTheme"\s*:\s*"[^"\n]*"', want, t)
    if not n: new = re.sub(r"\{", "{\n    " + want + ("," if re.search(r'"\s*:', t) else ""), t, count=1)
    if new != t: write(f, new)
def apply_screens(accent, mode, wall):
    """lock, startup and login screen in the same colors"""
    still = os.path.splitext(wall)[0] + ".jpg"
    for d in ("shells/local.aero/contents/lockscreen", "look-and-feel/local.aero.splash/contents/splash"):
        d = f"{DATA}/plasma/{d}"
        if os.path.isdir(d): write(d + "/look.js", f'.pragma library\nvar accent = "{accent}", mode = "{mode}", still = {json.dumps("file://" + still if os.path.isfile(still) else "still.jpg")}\n')
    if os.path.exists("/usr/local/libexec/rice-login") and not os.environ.get("RICE_TEST"): sh("sudo", "-n", "/usr/local/libexec/rice-login", "aero", accent, mode)
if __name__ == "__main__": print(build(sys.argv[1], sys.argv[2]))
