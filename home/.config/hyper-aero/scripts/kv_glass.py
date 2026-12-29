"""Aero glass for the Kvantum style that Dolphin uses: gel buttons, glossy bars, glass fields.  Used by kde_look.py"""
import re
F = 5  # corner size
def split(c):
    """#rrggbb, #aarrggbb or (color, alpha) -> color, alpha"""
    if isinstance(c, tuple): return split(c[0])[0], c[1]
    return ("#" + c[3:], int(c[1:3], 16) / 255) if len(c) == 9 else (c, 1.0)
def stop(o, c): c, a = split(c); return f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a:.3f}"/>'
def fill(c): c, a = split(c); return f'fill="{c}" fill-opacity="{a:.3f}"'
def piece(name, glass, edge=None, corner=True):
    """One rounded glass element in the nine pieces Kvantum wants. glass: top, above the gloss line, below it, bottom"""
    g = "g_" + name; top, bottom = glass[0], glass[3]; e = fill(edge) if edge else 'fill="none"'; out = [f'<linearGradient id="{g}" x1="0" y1="0" x2="0" y2="1">{stop(0, top)}{stop(.48, glass[1])}{stop(.52, glass[2])}{stop(1, bottom)}</linearGradient>']
    paint = f'fill="url(#{g})"'; r = F - 1
    box = lambda i, x, y, w, h: f'<rect id="{i}" x="{x}" y="{y}" width="{w}" height="{h}" {paint}/>'
    out.append(box(name, 20, 20, 60, 30))
    if not corner: return "\n".join(out)
    out.append(f'<g id="{name}-top"><rect x="20" y="0" width="60" height="1" {e}/><rect x="20" y="1" width="60" height="{r}" {fill(top)}/></g>')
    out.append(f'<g id="{name}-bottom"><rect x="20" y="60" width="60" height="{r}" {fill(bottom)}/><rect x="20" y="{60 + r}" width="60" height="1" {e}/></g>')
    out.append(f'<g id="{name}-left"><rect x="0" y="20" width="1" height="30" {e}/><rect x="1" y="20" width="{r}" height="30" {paint}/></g>')
    out.append(f'<g id="{name}-right"><rect x="90" y="20" width="{r}" height="30" {paint}/><rect x="{90 + r}" y="20" width="1" height="30" {e}/></g>')
    for side, cx, cy, sx, sy, c in (("topleft", F, F, -1, -1, top), ("topright", 90, F, 1, -1, top), ("bottomleft", F, 60, -1, 1, bottom), ("bottomright", 90, 60, 1, 1, bottom)):
        s = 1 if sx * sy < 0 else 0; arc = lambda q, w: f"{cx + sx * q},{cy} A{q},{q} 0 0 {w} {cx},{cy + sy * q}"
        a, b = (0, 1) if sx * sy > 0 else (1, 0); a, b = b, a
        out.append(f'<g id="{name}-{side}"><path d="M{cx},{cy} L{arc(r, 1 - b)} Z" {fill(c)}/><path d="M{arc(F, 1 - b)} L{cx},{cy + sy * r} A{r},{r} 0 0 {b} {cx + sx * r},{cy} Z" {e}/></g>')
    return "\n".join(out)
def style(conf, svg, p, night, mix):
    w = "#ffffff"; gel = [mix(p["sky"], w, .35), mix(p["sel"], p["sky"], .55), p["sel"], mix(p["sel"], p["sky"], .35)]
    soft = lambda k: [(c, a * k) for c, a in zip(gel, (.55, .38, .30, .42))]
    glass = [(mix(p["win"], p["sky"], .30), .62), (mix(p["win"], p["sky"], .14), .48), (mix(p["win"], "#000000", .15), .48), (mix(p["win"], p["sky"], .10), .55)] if night else [(w, .92), (w, .62), (mix(p["win"], p["sky"], .22), .55), (w, .70)]
    field = [("#000814", .50), ("#000814", .38), ("#000814", .32), (mix(p["win"], p["sky"], .15), .40)] if night else [(mix(w, p["sky"], .10), .90), (w, .90), (w, .90), (w, .95)]
    line, bright = (p["sky"], .34) if night else (mix(p["blue"], "#000000", .15), .42), (p["sky"], .85)
    none = [(w, 0)] * 4; parts = []
    def add(n, states): parts.extend(piece(f"{n}-{s}", *v) for s, v in states.items())
    add("agbar", {"normal": (glass, None, False)})
    parts.append(f'<rect id="agbar-normal-bottom" x="0" y="0" width="60" height="1" {fill(line)}/>')
    add("agfield", {"normal": (field, line), "focused": (field, bright)})
    add("agbtn", {"normal": (none, None), "focused": (soft(1), (p["sky"], .55)), "pressed": (soft(1.6), bright), "toggled": (soft(1.5), bright), "disabled": (none, None)})
    add("agpush", {"normal": (glass, line), "focused": (soft(1.2), bright), "pressed": (gel, bright), "toggled": (gel, bright), "disabled": (none, line)})
    add("agitem", {"focused": (soft(.75), (p["sky"], .45)), "pressed": (soft(1.9), bright), "toggled": (soft(1.75), bright)})
    add("agtab", {"normal": (none, None), "focused": (soft(.8), (p["sky"], .4)), "pressed": (glass, bright), "toggled": (glass, line)})
    add("agmenu", {"focused": (gel, None), "pressed": (gel, None), "toggled": (gel, None)})
    svg = svg.replace("</svg>", "\n".join(parts) + "\n</svg>")
    def put(section, **kv):
        nonlocal conf
        m = re.search(rf"(?ms)^\[{re.escape(section)}\]\n(.*?)(?=^\[|\Z)", conf); body = m[1]
        for k, v in kv.items():
            k = k.replace("__", "."); line_ = f"{k}={v}"; body, n = re.subn(rf"(?m)^{re.escape(k)}=.*$", lambda _: line_, body)
            if not n: body = body.rstrip("\n") + "\n" + line_ + "\n\n"
        conf = conf[:m.start(1)] + body + conf[m.end(1):]
    def look(section, el, **kv): put(section, frame="true", interior="true", frame__element=el, interior__element=el, frame__expandedElement=el, frame__expansion=0, frame__top=F, frame__bottom=F, frame__left=F, frame__right=F, text__shadow="false", **kv)
    a = lambda c, al: split(c)[0] + f"{round(al * 255):02x}"; ink, sky = p["ink"], p["sky"]
    put("GeneralColors", window__color=p["win"], inactive__window__color=p["win"], base__color=a(p["view"], .55), inactive__base__color=a(p["view"], .55), alt__base__color=a(sky, .08), inactive__alt__base__color=a(sky, .08), button__color=p["btn"],
        light__color=mix(p["win"], w, .25), mid__light__color=mix(p["win"], w, .15), mid__color=mix(p["win"], "#000000", .2), dark__color=mix(p["win"], "#000000", .4), highlight__color=p["sel"], inactive__highlight__color=p["sel"],
        text__color=ink, inactive__text__color=a(ink, .92), window__text__color=ink, inactive__window__text__color=a(ink, .78), button__text__color=ink, disabled__text__color=a(ink, .5), tooltip__text__color=ink)
    put("Toolbar", interior__element="agbar", frame__element="agbar", frame__bottom=1); put("MenuBar", interior__element="agbar", frame__element="agbar")
    look("LineEdit", "agfield", text__margin__left=3, text__margin__right=3, text__margin__top=1, text__margin__bottom=2)
    look("ToolbarButton", "agbtn"); look("PanelButtonTool", "agbtn"); look("PanelButtonCommand", "agpush", text__margin__top=1, text__margin__bottom=2); look("ComboBox", "agpush"); look("DropDownButton", "agpush")
    look("ItemView", "agitem", text__margin__top=1, text__margin__bottom=1, text__toggle__color=w if night else ink, text__press__color=w if night else ink)
    look("Tab", "agtab", focusFrame="false", text__normal__color=a(ink, .72), text__normal__inactive__color=a(ink, .6), text__focus__color=ink, text__toggle__color=ink)
    put("TabBarFrame", frame="false", interior="false")
    look("MenuItem", "agmenu", text__focus__color=w, text__margin__top=0, text__margin__bottom=0); put("MenuItem", frame__top=3, frame__bottom=3, frame__left=3, frame__right=3)
    return conf, svg
