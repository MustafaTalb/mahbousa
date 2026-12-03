"""Shared demon art (original): dark, lit from below, no cartoon outlines.

Used by make_icon.py (the launcher icon).

Coordinates are "scene" units: the face is centred on x=500, eyes at y=300.
"""
import math
import pathlib
import subprocess
import tempfile

MOODS = ["neutral", "happy", "laugh", "shocked", "angry", "sad"]

KINDS = {
    # hood: hooded cloak; horns: shape; face_w: width scale; eye: glow colour; core: pupil core
    "imp": dict(hood=False, horns="short", face_w=0.9, face_h=0.92, eye="#ffb300", core="#fff8d0", skin="#2a1408", ears=True),
    "marid": dict(hood=False, horns="ram", face_w=1.12, face_h=1.0, eye="#ff7a00", core="#fff0c0", skin="#2c0d08", ears=True),
    "shaitan": dict(hood=True, horns="swept", face_w=1.0, face_h=1.0, eye="#ff5a00", core="#fff4c2", skin="#2a0c0a", ears=False),
}


class S:
    def __init__(self):
        self.defs, self.body, self.n = [], [], 0

    def id(self):
        self.n += 1
        return f"s{self.n}"

    def a(self, s):
        self.body.append(s)

    def grad(self, kind, stops, **attrs):
        i = self.id()
        at = " ".join(f'{k.replace("_", "-")}="{v}"' for k, v in attrs.items())
        st = "".join(f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a}"/>' for o, c, a in stops)
        self.defs.append(f'<{kind}Gradient id="{i}" {at}>{st}</{kind}Gradient>')
        return f"url(#{i})"

    def blur(self, sd):
        i = self.id()
        self.defs.append(f'<filter id="{i}" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="{sd}"/></filter>')
        return f'filter="url(#{i})"'

    def clip(self, d):
        i = self.id()
        self.defs.append(f'<clipPath id="{i}"><path d="{d}"/></clipPath>')
        return f'clip-path="url(#{i})"'

    def noise(self, freq, octaves, alpha_scale, color="0 0 0"):
        i = self.id()
        r, g, b = color.split()
        self.defs.append(
            f'<filter id="{i}" x="0" y="0" width="100%" height="100%">'
            f'<feTurbulence type="fractalNoise" baseFrequency="{freq}" numOctaves="{octaves}" seed="4" stitchTiles="stitch"/>'
            f'<feColorMatrix type="matrix" values="0 0 0 0 {r}  0 0 0 0 {g}  0 0 0 0 {b}  {alpha_scale} 0 0 0 0"/></filter>')
        return f'filter="url(#{i})"'

    def render(self, view, width, height):
        return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{view}" width="{width}" height="{height}">'
                f'<defs>{"".join(self.defs)}</defs>{"".join(self.body)}</svg>')


CLOAK = ("M500,118 C628,118 706,214 728,342 C748,458 808,560 900,760 L100,760 "
         "C192,560 252,458 272,342 C294,214 372,118 500,118 Z")
HOOD_HOLE = ("M500,166 C584,166 622,236 624,316 C626,404 580,468 500,484 "
             "C420,468 374,404 376,316 C378,236 416,166 500,166 Z")
ROBE = "M150,760 C190,600 270,500 380,462 C420,450 580,450 620,462 C730,500 810,600 850,760 Z"


def face_path(fw, fh):
    """Long face with a pointed chin, scaled around (500, 330)."""
    pts = [(500, 196), (556, 196, 586, 240, 590, 296), (593, 340, 582, 380, 560, 414),
           (543, 440, 522, 458, 500, 464), (478, 458, 457, 440, 440, 414),
           (418, 380, 407, 340, 410, 296), (414, 240, 444, 196, 500, 196)]

    def sx(x):
        return 500 + (x - 500) * fw

    def sy(y):
        return 330 + (y - 330) * fh

    d = f"M{sx(pts[0][0]):.1f},{sy(pts[0][1]):.1f} "
    for p in pts[1:]:
        d += "C" + " ".join(f"{sx(p[k]):.1f},{sy(p[k + 1]):.1f}" for k in (0, 2, 4)) + " "
    return d + "Z"


def skull_path(fw, fh):
    """Bald cranium above the face (no hood)."""
    top = 330 - 190 * fh
    return (f"M{500 - 96 * fw:.1f},{330 - 30 * fh:.1f} C{500 - 100 * fw:.1f},{top + 40:.1f} {500 - 60 * fw:.1f},{top:.1f} 500,{top:.1f} "
            f"C{500 + 60 * fw:.1f},{top:.1f} {500 + 100 * fw:.1f},{top + 40:.1f} {500 + 96 * fw:.1f},{330 - 30 * fh:.1f} Z")


def horns(s, kind):
    shape = KINDS[kind]["horns"]
    for side in (-1, 1):
        if shape == "swept":
            bx = 500 + side * 78
            p = (f"M{bx - side * 18},206 C{bx + side * 10},150 {bx + side * 70},92 {bx + side * 150},60 "
                 f"C{bx + side * 175},50 {bx + side * 190},28 {bx + side * 196},10 "
                 f"C{bx + side * 200},44 {bx + side * 178},80 {bx + side * 150},100 "
                 f"C{bx + side * 96},136 {bx + side * 52},184 {bx + side * 34},236 Z")
            ridge = lambda t: (bx + side * (8 + 150 * t ** 1.15), 200 - 150 * t ** 0.85)  # noqa: E731
            rim = f"M{bx + side * 34},236 C{bx + side * 52},184 {bx + side * 96},136 {bx + side * 150},100"
        elif shape == "ram":  # heavy bull horns: out to the side, then up
            bx = 500 + side * 86
            p = (f"M{bx - side * 16},214 C{bx + side * 30},204 {bx + side * 80},200 {bx + side * 106},152 "
                 f"C{bx + side * 116},132 {bx + side * 118},106 {bx + side * 112},84 "
                 f"C{bx + side * 128},118 {bx + side * 126},170 {bx + side * 106},200 "
                 f"C{bx + side * 80},236 {bx + side * 42},242 {bx + side * 14},244 Z")
            ridge = lambda t: (bx + side * (12 + 100 * t), 226 - 14 * t - 100 * t ** 3)  # noqa: E731
            rim = f"M{bx + side * 14},244 C{bx + side * 42},242 {bx + side * 80},236 {bx + side * 106},200"
        else:  # short
            bx = 500 + side * 58
            p = (f"M{bx - side * 14},190 C{bx},150 {bx + side * 26},120 {bx + side * 54},104 "
                 f"C{bx + side * 46},130 {bx + side * 40},160 {bx + side * 30},204 Z")
            ridge = lambda t: (bx + side * (4 + 44 * t), 188 - 76 * t)  # noqa: E731
            rim = f"M{bx + side * 30},204 C{bx + side * 40},160 {bx + side * 46},130 {bx + side * 54},104"
        g = s.grad("linear", [(0, "#0a0505", 1), (0.6, "#24120e", 1), (1, "#5a3a2c", 1)],
                   x1="0" if side > 0 else "1", y1="1", x2="1" if side > 0 else "0", y2="0")
        s.a(f'<path d="{p}" fill="{g}"/>')
        rid = ""
        for k in range(9):
            x, y = ridge((k + 1) / 10)
            rid += f'<path d="M{x - side * 8:.0f},{y + 7:.0f} q{side * 7},-9 {side * 14},-12" stroke="#000" stroke-opacity="0.55" stroke-width="2.2" fill="none"/>'
        s.a(rid)
        s.a(f'<path d="{rim}" stroke="#c4552a" stroke-opacity="0.35" stroke-width="3" fill="none" {s.blur(1.2)}/>')


def ears(s, kind):
    fw = KINDS[kind]["face_w"]
    for side in (-1, 1):
        x = 500 + side * 88 * fw
        s.a(f'<path d="M{x:.0f},290 C{x + side * 30:.0f},270 {x + side * 56:.0f},236 {x + side * 70:.0f},214 '
            f'C{x + side * 54:.0f},262 {x + side * 34:.0f},310 {x:.0f},330 Z" fill="#180606"/>')
        s.a(f'<path d="M{x + side * 6:.0f},314 C{x + side * 28:.0f},296 {x + side * 46:.0f},268 {x + side * 60:.0f},232" '
            f'stroke="#a8401f" stroke-opacity="0.35" stroke-width="2.5" fill="none" {s.blur(1.5)}/>')


def body(s, kind):
    if KINDS[kind]["hood"]:
        s.a(f'<path d="{CLOAK}" fill="{s.grad("linear", [(0, "#120607", 1), (0.5, "#0a0405", 1), (1, "#020101", 1)], x1="0", y1="0", x2="0", y2="1")}"/>')
        folds = ""
        for x0, x1 in ((330, 250), (380, 330), (440, 420), (560, 580), (620, 670), (670, 750)):
            folds += f'<path d="M{x0},470 C{(x0 + x1) / 2},600 {x1},680 {x1 + (x1 - x0) * 0.3:.0f},760" stroke="#000" stroke-width="16" fill="none" opacity="0.55"/>'
            folds += f'<path d="M{x0 + 10},480 C{(x0 + x1) / 2 + 10},600 {x1 + 10},680 {x1 + 10 + (x1 - x0) * 0.3:.0f},760" stroke="#2a0f0c" stroke-width="5" fill="none" opacity="0.6"/>'
        s.a(f'<g {s.blur(5)}>{folds}</g>')
        s.a(f'<path d="{HOOD_HOLE}" fill="none" stroke="#3a1a12" stroke-width="10" opacity="0.7" {s.blur(4)}/>')
        s.a(f'<path d="{HOOD_HOLE}" fill="#000"/>')
    else:
        # neck in shadow, ragged dark robe on the shoulders
        s.a(f'<path d="M455,400 C456,440 450,460 430,476 L570,476 C550,460 544,440 545,400 Z" fill="#120404"/>')
        s.a(f'<path d="{ROBE}" fill="{s.grad("linear", [(0, "#160708", 1), (1, "#030101", 1)], x1="0", y1="0", x2="0", y2="1")}"/>')
        s.a(f'<path d="M380,462 C430,500 570,500 620,462" stroke="#3a1610" stroke-width="6" fill="none" opacity="0.7" {s.blur(2)}/>')


def mouth(s, mood):
    """Grin family: corners at y=cy, quadratic top/bottom lips; teeth follow the curves."""
    spec = {
        "neutral": (112, 366, 8, 26),
        "happy": (130, 362, 16, 72),
        "laugh": (158, 360, 26, 116),
        "angry": (140, 372, -14, 62),
    }
    if mood == "shocked":
        s.a('<ellipse cx="500" cy="396" rx="20" ry="30" fill="#050000"/>')
        teeth = "".join(f'<path d="M{x - 3},{368 + abs(x - 500) * 0.25:.0f} L{x},{380 + abs(x - 500) * 0.2:.0f} L{x + 3},{368 + abs(x - 500) * 0.25:.0f} Z"/>'
                        for x in (488, 496, 504, 512))
        s.a(f'<g fill="#cfc2a0">{teeth}</g>')
        s.a(f'<ellipse cx="500" cy="418" rx="18" ry="5" fill="#e07a44" opacity="0.35" {s.blur(2)}/>')
        return
    if mood == "sad":
        s.a('<path d="M444,388 Q500,364 556,388" stroke="#050000" stroke-width="7" fill="none" stroke-linecap="round"/>')
        s.a(f'<path d="M448,394 Q500,372 552,394" stroke="#e07a44" stroke-width="2" fill="none" opacity="0.35" {s.blur(1.5)}/>')
        return
    w, cy, top, bot = spec[mood]
    lx, rx = 500 - w / 2, 500 + w / 2
    s.a(f'<path d="M{lx},{cy} Q500,{cy + top} {rx},{cy} Q500,{cy + bot} {lx},{cy} Z" fill="#050000"/>')

    def bez(t, ctrl_y):
        x = (1 - t) ** 2 * lx + 2 * (1 - t) * t * 500 + t ** 2 * rx
        y = (1 - t) ** 2 * cy + 2 * (1 - t) * t * ctrl_y + t ** 2 * cy
        return x, y

    gap = (bot - top) / 2
    ln = max(5.0, min(16.0, gap * 0.42))
    n_top, n_bot = (13, 11) if w > 120 else (9, 7)
    teeth = ""
    for k in range(n_top):
        t = 0.06 + 0.88 * k / (n_top - 1)
        x, y = bez(t, cy + top)
        l = ln * (0.65 + 0.35 * (1 - abs(2 * t - 1)))
        teeth += f'<path d="M{x - 3.4:.1f},{y:.1f} L{x:.1f},{y + l:.1f} L{x + 3.4:.1f},{y:.1f} Z"/>'
    if gap > 10:
        for k in range(n_bot):
            t = 0.12 + 0.76 * k / (n_bot - 1)
            x, y = bez(t, cy + bot)
            l = ln * (0.6 + 0.4 * (1 - abs(2 * t - 1)))
            teeth += f'<path d="M{x - 3.2:.1f},{y:.1f} L{x:.1f},{y - l:.1f} L{x + 3.2:.1f},{y:.1f} Z"/>'
    s.a(f'<g fill="{s.grad("linear", [(0, "#8c7f62", 1), (1, "#efe2bc", 1)], x1="0", y1="0", x2="0", y2="1")}" stroke="#1a1208" stroke-width="0.8">{teeth}</g>')
    s.a(f'<path d="M{lx},{cy} Q500,{cy + top} {rx},{cy}" stroke="#5a1a10" stroke-width="3" fill="none" opacity="0.8"/>')
    s.a(f'<path d="M{lx + 10},{cy + gap * 0.75} Q500,{cy + bot + 6} {rx - 10},{cy + gap * 0.75}" stroke="#e07a44" stroke-width="3" fill="none" opacity="0.4" {s.blur(2)}/>')
    for side in (-1, 1):
        s.a(f'<path d="M{500 + side * (w / 2 - 2)},{cy} q{side * 10},-8 {side * 12},-20" stroke="#000" stroke-width="2.5" fill="none" opacity="0.8"/>')


def eyes_and_brows(s, kind, mood):
    k = KINDS[kind]
    fw = k["face_w"]
    brow = {"neutral": (0, 0), "happy": (-3, 0), "laugh": (-4, 2), "shocked": (-14, -6), "angry": (8, 10), "sad": (-6, -14)}[mood]
    glow = {"neutral": 0.28, "happy": 0.3, "laugh": 0.3, "shocked": 0.34, "angry": 0.45, "sad": 0.12}[mood]
    pr = {"neutral": (5.5, 3), "happy": (5.5, 2.6), "laugh": (6, 1.8), "shocked": (7, 6), "angry": (6.5, 3.4), "sad": (4.5, 2.4)}[mood]
    core = k["core"] if mood != "sad" else "#d89a6a"
    dy, tilt = brow
    for side in (-1, 1):
        cx, cy = 500 + side * 44 * fw, 300
        socket_ry = 18 if mood == "shocked" else 15
        s.a(f'<ellipse cx="{cx:.1f}" cy="{cy}" rx="27" ry="{socket_ry}" transform="rotate({-side * 14} {cx:.1f} {cy})" fill="#000" {s.blur(3)}/>')
        s.a(f'<circle cx="{cx + side * 2:.1f}" cy="{cy + 1}" r="30" fill="{k["eye"]}" opacity="{glow}" {s.blur(14)}/>')
        s.a(f'<ellipse cx="{cx + side * 2:.1f}" cy="{cy + 1}" rx="{pr[0] * 2}" ry="{pr[1] * 2}" transform="rotate({-side * 14} {cx:.1f} {cy})" fill="{k["eye"]}" opacity="{0.9 if mood != "sad" else 0.5}" {s.blur(3)}/>')
        s.a(f'<ellipse cx="{cx + side * 2:.1f}" cy="{cy + 1}" rx="{pr[0]}" ry="{pr[1]}" transform="rotate({-side * 14} {cx:.1f} {cy})" fill="{core}"/>')
        # brow: heavy wedge, inner end lowered by `tilt` (angry) or raised (sad)
        ix, ox = 500 + side * 8 * fw, 500 + side * 88 * fw
        s.a(f'<path d="M{ix:.1f},{292 + dy + tilt} C{500 + side * 30 * fw:.1f},{270 + dy + tilt * 0.5} {500 + side * 62 * fw:.1f},{268 + dy} {ox:.1f},{284 + dy - tilt * 0.3} '
            f'C{500 + side * 62 * fw:.1f},{284 + dy} {500 + side * 34 * fw:.1f},{290 + dy + tilt * 0.6} {500 + side * 10 * fw:.1f},{304 + dy + tilt} Z" fill="#000" opacity="0.85"/>')


def head(s, kind, mood="laugh"):
    """Body (cloak or robe), horns, face, features. Scene coordinates."""
    k = KINDS[kind]
    fw, fh = k["face_w"], k["face_h"]
    if k["hood"]:
        horns(s, kind)
        body(s, kind)
    else:
        body(s, kind)
        horns(s, kind)
        if k["ears"]:
            ears(s, kind)
        sk = skull_path(fw, fh)
        s.a(f'<path d="{sk}" fill="{s.grad("linear", [(0, "#000", 1), (1, k["skin"], 1)], x1="0", y1="0", x2="0", y2="1")}"/>')
    fp = face_path(fw, fh)
    clip = s.clip(fp)
    s.a(f'<path d="{fp}" fill="{k["skin"]}"/>')
    g = f'<g {clip}>'
    g += f'<ellipse cx="500" cy="500" rx="{190 * fw:.0f}" ry="210" fill="{s.grad("radial", [(0, "#d0582a", 0.85), (0.45, "#8a2a16", 0.55), (1, k["skin"], 0)])}"/>'
    g += f'<rect x="370" y="170" width="260" height="320" {s.noise("0.05", 3, "1.4")} opacity="0.55"/>'
    for side in (-1, 1):
        g += f'<ellipse cx="{500 + side * 62 * fw:.0f}" cy="372" rx="26" ry="44" fill="#000" opacity="0.6" {s.blur(10)}/>'
        g += f'<ellipse cx="{500 + side * 80 * fw:.0f}" cy="270" rx="22" ry="40" fill="#000" opacity="0.5" {s.blur(10)}/>'
        g += f'<ellipse cx="{500 + side * 58 * fw:.0f}" cy="334" rx="26" ry="9" fill="#e07a44" opacity="0.28" {s.blur(7)}/>'
        g += (f'<path d="M{500 + side * 14},336 C{500 + side * 30},352 {500 + side * 50},360 {500 + side * 66},372" '
              f'stroke="#000" stroke-width="3" fill="none" opacity="0.7" {s.blur(1)}/>')
    g += f'<rect x="370" y="170" width="260" height="170" fill="{s.grad("linear", [(0, "#000", 1), (0.55, "#000", 0.75), (1, "#000", 0)], x1="0", y1="0", x2="0", y2="1")}"/>'
    g += "</g>"
    s.a(g)
    eyes_and_brows(s, kind, mood)
    s.a(f'<path d="M500,300 C497,316 494,330 492,340" stroke="#c4552a" stroke-width="3" opacity="0.45" fill="none" {s.blur(1.5)}/>')
    s.a(f'<ellipse cx="500" cy="346" rx="20" ry="7" fill="#000" opacity="0.55" {s.blur(3)}/>')
    for side in (-1, 1):
        s.a(f'<path d="M{500 + side * 4},340 L{500 + side * 13},346 L{500 + side * 6},347 Z" fill="#000"/>')
    mouth(s, mood)


def render(svg_text, out, width):
    """SVG text -> png/webp at [width] px (node + sharp)."""
    with tempfile.TemporaryDirectory() as tmp:
        src = pathlib.Path(tmp) / "in.svg"
        src.write_text(svg_text)
        fmt = "webp({quality:86})" if str(out).endswith(".webp") else "png()"
        js = (f"const sharp=require('sharp');(async()=>{{await sharp(process.argv[1],{{density:216}})"
              f".resize({width}).{fmt}.toFile(process.argv[2]);}})();")
        subprocess.run(["node", "-e", js, str(src), str(out)], check=True)


def die(s, cx, cy, size, rot, front=5, top=3):
    h = size / 2
    r = math.radians(rot)

    def p(x, y):
        return (cx + x * math.cos(r) - y * math.sin(r), cy + x * math.sin(r) + y * math.cos(r))

    fr = [p(-h, -h * 0.2), p(h, -h * 0.2), p(h, h * 1.05), p(-h, h * 1.05)]
    tp = [p(-h * 0.72, -h * 0.85), p(h * 1.12, -h * 0.85), p(h, -h * 0.2), p(-h, -h * 0.2)]
    sd = [p(h, -h * 0.2), p(h * 1.12, -h * 0.85), p(h * 1.12, h * 0.42), p(h, h * 1.05)]

    def poly(pts, fill):
        return f'<polygon points="{" ".join(f"{x:.1f},{y:.1f}" for x, y in pts)}" fill="{fill}" stroke="#120806" stroke-width="1.5" stroke-linejoin="round"/>'

    s.a(poly(tp, "#a89880") + poly(fr, "#e8d8b8") + poly(sd, "#5a4a3a"))

    def pips(q, n):
        (ax, ay), (bx, by), _, (dx, dy) = q
        lay = {3: [(0.22, 0.22), (0.5, 0.5), (0.78, 0.78)], 2: [(0.25, 0.25), (0.75, 0.75)],
               5: [(0.24, 0.24), (0.76, 0.24), (0.5, 0.5), (0.24, 0.76), (0.76, 0.76)],
               6: [(0.26, 0.2), (0.26, 0.5), (0.26, 0.8), (0.74, 0.2), (0.74, 0.5), (0.74, 0.8)]}[n]
        return "".join(f'<circle cx="{ax + (bx - ax) * u + (dx - ax) * v:.1f}" cy="{ay + (by - ay) * u + (dy - ay) * v:.1f}" '
                       f'r="{size * 0.065:.1f}" fill="#6e0a0a"/>' for u, v in lay)

    s.a(pips(fr, front) + pips(tp, top))
