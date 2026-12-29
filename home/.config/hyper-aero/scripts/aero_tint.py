#!/usr/bin/env python3

import os
import re
import sys
import colorsys


PARAMS = {
    "red": {"hue": 350, "spread": 0.85, "sat": 1.0},
    "green": {"hue": 162, "spread": 0.8, "sat": 0.72},
    "black": {"mono": True, "glow": 188},
}

CUSTOM_RE = re.compile(r"^c-(\d{1,3})-(\d{1,3})$")


def params(accent):
    if accent in PARAMS:
        return PARAMS[accent]
    m = CUSTOM_RE.match(accent or "")
    if not m:
        return None
    hue = max(0, min(359, int(m.group(1))))
    sat = max(0, min(140, int(m.group(2)))) / 100.0
    if sat < 0.12:
        return {"mono": True, "glow": hue}
    return {"hue": hue, "spread": 0.85, "sat": sat}


def valid(accent):
    return accent == "blue" or params(accent) is not None


HEX_RE = re.compile(r"(?<![0-9A-Za-z_&])#([0-9a-fA-F]{8}|[0-9a-fA-F]{6}|[0-9a-fA-F]{4}|[0-9a-fA-F]{3})(?![0-9A-Za-z_-])")
RGB_RE = re.compile(r"(rgba?\(\s*)(\d{1,3})(\s*,\s*)(\d{1,3})(\s*,\s*)(\d{1,3})")
HYPR_RE = re.compile(r"\b(rgba?)\(([0-9a-fA-F]{6})([0-9a-fA-F]{2})?\)")
ANSI_RE = re.compile(r"([34]8;2;)(\d{1,3});(\d{1,3});(\d{1,3})")


def tint(r, g, b, accent):
    p = params(accent)
    if not p:
        return r, g, b
    h, l, s = colorsys.rgb_to_hls(r / 255.0, g / 255.0, b / 255.0)
    deg = h * 360.0
    if s < 0.035 or not (180.0 <= deg <= 246.0):
        return r, g, b
    if p.get("mono"):
        if s > 0.88 and l > 0.55:
            deg, s = p["glow"], s * 0.85
        else:
            s = s * 0.07
    else:
        deg = (p["hue"] + (deg - 215.0) * p["spread"]) % 360.0
        s = s * p["sat"]
        if l > 0.88 or l < 0.12:
            s *= 0.6
    s = min(1.0, max(0.0, s))
    target = luminance(r / 255.0, g / 255.0, b / 255.0)
    lo, hi = 0.0, 1.0
    for _ in range(22):
        mid = (lo + hi) / 2
        if luminance(*colorsys.hls_to_rgb(deg / 360.0, mid, s)) < target:
            lo = mid
        else:
            hi = mid
    nr, ng, nb = colorsys.hls_to_rgb(deg / 360.0, (lo + hi) / 2, s)
    return int(round(nr * 255)), int(round(ng * 255)), int(round(nb * 255))


def luminance(r, g, b):
    def ch(c):
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return 0.2126 * ch(r) + 0.7152 * ch(g) + 0.0722 * ch(b)


def tint_hex6(hx, accent):
    r, g, b = int(hx[0:2], 16), int(hx[2:4], 16), int(hx[4:6], 16)
    r, g, b = tint(r, g, b, accent)
    out = f"{r:02x}{g:02x}{b:02x}"
    return out.upper() if hx.isupper() else out


def _hex(m, accent):
    v = m.group(1)
    if len(v) in (3, 4):
        full = "".join(c * 2 for c in v[:3])
        new = tint_hex6(full, accent)
        if new.lower() == full.lower():
            return m.group(0)
        return "#" + new + ("".join(c * 2 for c in v[3:]) if len(v) == 4 else "")
    return "#" + tint_hex6(v[:6], accent) + v[6:]


def _rgb(m, accent):
    r, g, b = (min(255, int(m.group(i))) for i in (2, 4, 6))
    r, g, b = tint(r, g, b, accent)
    return f"{m.group(1)}{r}{m.group(3)}{g}{m.group(5)}{b}"


def _hypr(m, accent):
    return f"{m.group(1)}({tint_hex6(m.group(2), accent)}{m.group(3) or ''})"


def _ansi(m, accent):
    r, g, b = tint(int(m.group(2)), int(m.group(3)), int(m.group(4)), accent)
    return f"{m.group(1)}{r};{g};{b}"


def recolor(text, accent):
    if not params(accent):
        return text
    text = HYPR_RE.sub(lambda m: _hypr(m, accent), text)
    text = RGB_RE.sub(lambda m: _rgb(m, accent), text)
    text = HEX_RE.sub(lambda m: _hex(m, accent), text)
    text = ANSI_RE.sub(lambda m: _ansi(m, accent), text)
    return text


