#!/usr/bin/env python3
"""Builds art.fish (terminal art animation). Edit the frames or timings here, then run this file."""
import os
here = os.path.dirname(os.path.abspath(__file__))
def rest(name): return open(f"{here}/../{name}.txt").read().split("\n")[1:]
MIR = str.maketrans("/\\()`'", "\\/)('`")
def sym(rows):  # left half (17 wide) and centre, mirrored
    out = []
    for r in rows:
        l, c = (r.split("~") + [""])[:2]
        l = l.ljust(17); out.append((l + c + l[::-1].translate(MIR)).rstrip())
    return out
moth = [l for l in rest("moth") if l.strip()]
half = sym(["       .        \\~   ", "      / `-._~\\ /", "     |  .-. `-.~(\")", "     | ( o )   `.~|:|", "      \\ `-' . . `~|:|",
            "       `-. . . ./~|:|", "          `-./ .~|:|", "           / (o)~|:|", "          (  .  /~|:|", "           `-.-'~\\:/", "~ v "])
shut = sym(["           .    \\~   ", "          / `.~\\ /", "         | .-.`.~(\")", "         |( o ) `~|:|", "          \\`-' .~|:|",
            "           \\. . /~|:|", "            `./.~|:|", "            /(o)~|:|", "           ( .  /~|:|", "            `-'~\\:/", "~ v "])
twitch = [moth[0].replace("\\   /", "|   |")] + moth[1:]
flap = [(half, 55), (shut, 70), (half, 55), (moth, 75)]
MOTH = [(moth, 450)] + flap * 3 + [(moth, 600), (twitch, 80), (moth, 80), (twitch, 80), (moth, 500)] + flap * 5 + [(moth, 400), (twitch, 80), (moth, 300)] + flap * 2
skull = [l for l in rest("skull") if l.strip()]
T = next(n for n, l in enumerate(skull) if ".--." in l)  # the three rows of the eye sockets
def put(l, r, v):  # l, r: 0 left, 1 middle, 2 right; v: 0 up, 1 middle, 2 down
    f = list(skull); f[T + 1] = f[T + 1].replace("##", "  ")
    for col, h in ((8, l), (17, r)):
        row = list(f[T + v]); at = col + h; row[at:at + 2] = "##"; f[T + v] = "".join(row)
    return f
def jaw(f):
    i = max(n for n, l in enumerate(f) if "|I|" in l)
    return f[:i] + ["        |           |"] + f[i:]
gaze = [put(l, r, v) for v in range(3) for l in range(3) for r in range(3)]
blink = [l.replace(" ## ", " -- ") for l in skull]
SKULL = gaze + [jaw(f) for f in gaze] + [blink, jaw(blink)]  # numbered for gaze.c: 1-27, 28-54, 55, 56
LEFT, RIGHT = 3, 72  # screen columns of the skull and the moth
def moves(frames, row, col):
    n = max(map(len, frames)); w = max(len(l) for f in frames for l in f)
    norm = [[l.ljust(w) for l in f + [""] * (n - len(f))] for f in frames]
    rows = [i for i in range(n) if len({f[i] for f in norm}) > 1]
    return ["".join("\x1b[%d;%dH%s" % (i + row, col, f[i]) for i in rows) for f in norm]
q = lambda s: "'" + s.replace("\\", "\\\\").replace("'", "\\'") + "'"
poses = [moth, half, shut, twitch]
with open(f"{here}/art.fish", "w") as o:
    o.write("# made by build.py\nset -g __ash_beats " + " ".join("%d:%d" % (poses.index(f) + 1, ms) for f, ms in MOTH) + "\n")
    # the resting moth, drawn relative to the cursor so it works anywhere on screen
    o.write("set -g __ash_still " + q("\x1b[2B" + "\x1b[1B".join("\x1b[%dG%s" % (RIGHT, l) for l in moth) + "\x1b[%dA\r" % (len(moth) + 1)) + "\n")
    for name, frames in (("skull", moves(SKULL, 2, LEFT)), ("moth", moves(poses, 3, RIGHT))):
        o.write(f"set -g __ash_{name}" + "".join(" \\\n  " + q(f) for f in frames) + "\n")
