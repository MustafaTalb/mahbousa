"""Generate character portraits (SVG -> PNG -> WebP) for every mood.

Usage: python3 tool/make_avatars.py <out_dir>
Needs rsvg-convert and node+sharp (for WebP).
"""
import colorsys
import os
import math
import random
import subprocess
import sys
from pathlib import Path

OUT = Path(sys.argv[1]) if __name__ == "__main__" else None
MOODS = ["neutral", "happy", "laugh", "shocked", "angry", "sad"]


# ---------------------------------------------------------------- colors
def hx(c):
    return "#%02x%02x%02x" % tuple(max(0, min(255, int(round(v)))) for v in c)


def rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def shade(h, amt):
    r, g, b = [v / 255 for v in rgb(h)]
    hh, l, s = colorsys.rgb_to_hls(r, g, b)
    l = max(0, min(1, l + amt))
    r, g, b = colorsys.hls_to_rgb(hh, l, s)
    return hx((r * 255, g * 255, b * 255))


def mix(a, b, t):
    ca, cb = rgb(a), rgb(b)
    return hx(tuple(ca[i] + (cb[i] - ca[i]) * t for i in range(3)))


# ---------------------------------------------------------------- characters
CHARS = {
    "hajji": dict(skin="#c99068", bg="#2e5e4e", head="shmagh", clothes="#f2efe8", hair="#e8e8e8",
                  eyes="#4e342e", mustache=True, beard="long", old=True),
    "fahad": dict(skin="#b57a52", bg="#3e3260", head="ghutra", clothes="#ffffff", hair="#1a1a1a",
                  eyes="#3e2723", mustache=True, beard="short", sunglasses=True),
    "nimer": dict(skin="#d7a57e", bg="#7a2e22", head="keffiyeh", clothes="#263238", hair="#24160e",
                  eyes="#6d4c2f", beard="stubble", cap="#1e1e22"),
    "umabed": dict(skin="#d9a983", bg="#6b4f26", head="hijab", clothes="#4a3360", hair="#000000",
                   eyes="#3e2723", glasses=True, old=True, female=True),
    "imp": dict(skin="#c0512f", bg="#3a1a08", head="none", clothes="#2b1a12", hair="#1a0a05",
                eyes="#ffd600", demon=1),
    "marid": dict(skin="#9e1b1b", bg="#2a0505", head="none", clothes="#1a0d0d", hair="#0d0505",
                  eyes="#ff6d00", beard="goatee", demon=2),
    "shaitan": dict(skin="#4a1014", bg="#0a0204", head="hood", clothes="#0d0a0c", hair="#050203",
                    eyes="#ff1744", beard="goatee_long", demon=3),
}


# ---------------------------------------------------------------- svg helpers
class Svg:
    def __init__(self):
        self.defs = []
        self.body = []
        self.n = 0

    def id(self, p="g"):
        self.n += 1
        return f"{p}{self.n}"

    def d(self, s):
        self.defs.append(s)

    def a(self, s):
        self.body.append(s)

    def lin(self, stops, x1=0, y1=0, x2=0, y2=1, units="objectBoundingBox"):
        i = self.id("l")
        st = "".join(f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a}"/>' for o, c, a in stops)
        self.d(f'<linearGradient id="{i}" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" gradientUnits="{units}">{st}</linearGradient>')
        return f"url(#{i})"

    def rad(self, stops, cx=0.5, cy=0.5, r=0.5, fx=None, fy=None, units="objectBoundingBox"):
        i = self.id("r")
        st = "".join(f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a}"/>' for o, c, a in stops)
        f = f' fx="{fx}" fy="{fy}"' if fx is not None else ""
        self.d(f'<radialGradient id="{i}" cx="{cx}" cy="{cy}" r="{r}"{f} gradientUnits="{units}">{st}</radialGradient>')
        return f"url(#{i})"

    def blur(self, sd):
        i = self.id("b")
        self.d(f'<filter id="{i}" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="{sd}"/></filter>')
        return f'filter="url(#{i})"'

    def clip(self, inner):
        i = self.id("c")
        self.d(f'<clipPath id="{i}">{inner}</clipPath>')
        return f'clip-path="url(#{i})"'

    def render(self):
        return ('<svg xmlns="http://www.w3.org/2000/svg" width="400" height="400" viewBox="20 12 360 360">'
                f'<defs>{"".join(self.defs)}</defs>{"".join(self.body)}</svg>')


FACE = ("M200,92 C255,92 282,125 284,170 C287,215 280,250 262,282 C245,312 222,336 200,338 "
        "C178,336 155,312 138,282 C120,250 113,215 116,170 C118,125 145,92 200,92 Z")
FACE_DEMON = ("M200,96 C256,96 284,128 286,172 C289,215 282,252 262,288 C246,318 222,346 200,352 "
              "C178,346 154,318 138,288 C118,252 111,215 114,172 C116,128 144,96 200,96 Z")


def strokes_texture(svg, rnd, clip_path, color_a, color_b, count, region, angle_fn, length=(6, 14), width=(1.0, 2.2), alpha=0.8):
    x0, y0, x1, y1 = region
    parts = []
    for _ in range(count):
        x = rnd.uniform(x0, x1)
        y = rnd.uniform(y0, y1)
        ang = angle_fn(x, y) + rnd.uniform(-0.25, 0.25)
        ln = rnd.uniform(*length)
        dx, dy = math.cos(ang) * ln, math.sin(ang) * ln
        cx, cy = x + dx * 0.5 + rnd.uniform(-2, 2), y + dy * 0.5 + rnd.uniform(-2, 2)
        col = mix(color_a, color_b, rnd.random())
        parts.append(f'<path d="M{x:.1f},{y:.1f} Q{cx:.1f},{cy:.1f} {x + dx:.1f},{y + dy:.1f}" '
                     f'stroke="{col}" stroke-width="{rnd.uniform(*width):.2f}" stroke-linecap="round" fill="none" opacity="{alpha}"/>')
    svg.a(f'<g {clip_path}>{"".join(parts)}</g>')


# ---------------------------------------------------------------- parts
def background(svg, c, demon):
    bg = c["bg"]
    svg.a(f'<rect width="400" height="400" fill="{svg.rad([(0, shade(bg, 0.12), 1), (1, shade(bg, -0.12), 1)], 0.5, 0.35, 0.75)}"/>')
    if demon:
        rnd = random.Random(demon * 77)
        n = 5 + demon * 3
        flames = []
        for i in range(n):
            x = 400 * (i + 0.5) / n + rnd.uniform(-15, 15)
            h = rnd.uniform(90, 150) + demon * 40
            w = rnd.uniform(40, 70)
            flames.append(f'<path d="M{x - w / 2:.0f},400 C{x - w / 2:.0f},{400 - h * 0.5:.0f} {x + w * 0.4:.0f},{400 - h * 0.6:.0f} {x:.0f},{400 - h:.0f} '
                          f'C{x + w * 0.1:.0f},{400 - h * 0.55:.0f} {x + w / 2:.0f},{400 - h * 0.45:.0f} {x + w / 2:.0f},400 Z"/>')
        fill = svg.lin([(0, "#ffeb3b", 0.0), (0.35, "#ff9800", 0.55 + demon * 0.1), (0.75, "#d50000", 0.7), (1, "#3e0000", 0.8)], 0, 1, 0, 0)
        svg.a(f'<g fill="{fill}" {svg.blur(6)}>{"".join(flames)}</g>')
        svg.a(f'<rect width="400" height="400" fill="{svg.rad([(0, "#ff3d00", 0.25 + 0.08 * demon), (1, "#000000", 0)], 0.5, 0.45, 0.55)}"/>')
    # vignette
    svg.a(f'<rect width="400" height="400" fill="{svg.rad([(0.55, "#000000", 0), (1, "#000000", 0.55)], 0.5, 0.45, 0.72)}"/>')


def body(svg, c, demon):
    cl = c["clothes"]
    path = "M10,400 C22,345 90,326 150,318 L250,318 C310,326 378,345 390,400 Z"
    svg.a(f'<path d="{path}" fill="{svg.lin([(0, shade(cl, 0.06), 1), (1, shade(cl, -0.18), 1)], 0, 0, 1, 1)}"/>')
    svg.a(f'<path d="M120,345 C140,370 150,390 152,400 M280,345 C262,368 252,388 250,400" stroke="{shade(cl, -0.25)}" stroke-width="5" fill="none" opacity="0.5" {svg.blur(3)}/>')
    if c["head"] in ("shmagh", "ghutra"):
        svg.a(f'<path d="M200,320 L200,400" stroke="{shade(cl, -0.2)}" stroke-width="3" opacity="0.6"/>')
        svg.a(f'<path d="M170,318 C180,345 220,345 230,318" stroke="{shade(cl, -0.22)}" stroke-width="3" fill="none" opacity="0.6"/>')
    if demon == 2:
        svg.a('<path d="M150,330 C175,360 225,360 250,330" stroke="#c9a227" stroke-width="7" fill="none"/>'
              '<circle cx="200" cy="356" r="10" fill="#ffd54f" stroke="#8d6e00" stroke-width="2"/>')
    # neck
    sk = c["skin"]
    svg.a(f'<path d="M158,290 L242,290 L250,330 C230,345 170,345 150,330 Z" fill="{shade(sk, -0.06)}"/>')
    svg.a(f'<ellipse cx="200" cy="318" rx="58" ry="20" fill="#000" opacity="0.28" {svg.blur(8)}/>')


def ears(svg, c, demon):
    sk = c["skin"]
    if demon:
        big = {1: 1.35, 2: 1.1, 3: 1.0}[demon]
        for s in (-1, 1):
            x0 = 200 + s * 82
            tipx = 200 + s * (82 + 70 * big)
            tipy = 150 - 40 * big
            svg.a(f'<path d="M{x0},{180} C{x0 + s * 30},{170} {tipx - s * 10},{tipy + 30} {tipx},{tipy} '
                  f'C{x0 + s * 30},{205} {x0 + s * 25},{235} {x0},{245} Z" fill="{svg.lin([(0, shade(sk, 0.05), 1), (1, shade(sk, -0.2), 1)], 0, 0, 1, 1)}"/>')
            svg.a(f'<path d="M{x0 + s * 8},{195} C{x0 + s * 30},{185} {tipx - s * 18},{tipy + 35} {tipx - s * 8},{tipy + 12}" stroke="{shade(sk, -0.3)}" stroke-width="4" fill="none" opacity="0.6"/>')
    else:
        for s in (-1, 1):
            cx = 200 + s * 84
            svg.a(f'<ellipse cx="{cx}" cy="208" rx="17" ry="29" fill="{shade(sk, -0.04)}"/>')
            svg.a(f'<path d="M{cx + s * -2},{190} C{cx + s * 8},{200} {cx + s * 8},{218} {cx},{228}" stroke="{shade(sk, -0.25)}" stroke-width="3" fill="none"/>')


def horns(svg, c, demon):
    if not demon:
        return
    for s in (-1, 1):
        if demon == 1:
            p = (f"M{200 + s * 50},120 C{200 + s * 55},95 {200 + s * 70},70 {200 + s * 92},58 "
                 f"C{200 + s * 82},80 {200 + s * 78},100 {200 + s * 76},126 Z")
            g = svg.lin([(0, "#3e2723", 1), (1, "#d7ccc8", 1)], 0, 1, 0, 0)
        elif demon == 2:
            p = (f"M{200 + s * 46},118 C{200 + s * 50},70 {200 + s * 90},40 {200 + s * 130},22 "
                 f"C{200 + s * 110},50 {200 + s * 88},85 {200 + s * 84},128 Z")
            g = svg.lin([(0, "#1b0f0f", 1), (0.7, "#6d4c41", 1), (1, "#efebe9", 1)], 0, 1, 1, 0)
        else:
            p = (f"M{200 + s * 40},116 C{200 + s * 40},50 {200 + s * 130},5 {200 + s * 175},60 "
                 f"C{200 + s * 195},95 {200 + s * 170},140 {200 + s * 140},130 "
                 f"C{200 + s * 160},110 {200 + s * 150},70 {200 + s * 120},70 "
                 f"C{200 + s * 95},72 {200 + s * 86},100 {200 + s * 86},128 Z")
            g = svg.lin([(0, "#000000", 1), (0.6, "#2b0a0a", 1), (1, "#b71c1c", 1)], 0, 1, 1, 0)
        svg.a(f'<path d="{p}" fill="#000" opacity="0.4" transform="translate({s * 4},6)" {svg.blur(4)}/>')
        svg.a(f'<path d="{p}" fill="{g}" stroke="#000" stroke-width="2" stroke-opacity="0.5"/>')
        # ridges
        rnd = random.Random(demon * 13 + s)
        ridges = []
        for k in range(4 + demon * 2):
            t = (k + 1) / (5 + demon * 2)
            if demon == 1:
                x, y = 200 + s * (52 + 30 * t), 118 - 50 * t
            elif demon == 2:
                x, y = 200 + s * (50 + 60 * t), 118 - 80 * t
            else:
                ang = math.pi * (1.1 - 1.2 * t)
                x, y = 200 + s * (95 + 55 * math.cos(ang) * (1 - 0.2 * t)), 95 - 55 * math.sin(ang)
            ridges.append(f'<path d="M{x - 8:.0f},{y + 3:.0f} Q{x:.0f},{y - 4:.0f} {x + 8:.0f},{y + 3:.0f}" stroke="#000" stroke-opacity="0.45" stroke-width="2" fill="none"/>')
        svg.a("".join(ridges))
        svg.a(f'<path d="{p}" fill="none" stroke="#ffffff" stroke-opacity="0.18" stroke-width="3" transform="translate({-s * 2},-2)"/>')


def hood_back(svg, c):
    svg.a(f'<path d="M200,30 C300,30 350,110 350,210 C350,290 370,350 395,400 L5,400 C30,350 50,290 50,210 C50,110 100,30 200,30 Z" '
          f'fill="{svg.lin([(0, "#1a1416", 1), (1, "#050304", 1)])}"/>')


def head_cloth_back(svg, c):
    kind = c["head"]
    if kind not in ("shmagh", "ghutra", "hijab"):
        return
    path = ("M200,38 C278,38 322,92 324,165 L332,300 C338,342 356,372 380,400 L20,400 "
            "C44,372 62,342 68,300 L76,165 C78,92 122,38 200,38 Z")
    base = c["clothes"] if kind == "hijab" else "#fbfbf8"
    svg.a(f'<path d="{path}" fill="{base}"/>')


def cloth_front(svg, c):
    kind = c["head"]
    if kind not in ("shmagh", "ghutra", "hijab"):
        return
    outer = ("M200,38 C278,38 322,92 324,165 L332,300 C338,342 356,372 380,400 L20,400 "
             "C44,372 62,342 68,300 L76,165 C78,92 122,38 200,38 Z")
    if kind == "hijab":
        hole = "M200,108 C252,108 278,150 280,210 C282,280 248,338 200,346 C152,338 118,280 120,210 C122,150 148,108 200,108 Z"
        base = shade(c["clothes"], 0.1)
    else:
        hole = "M200,104 C258,104 288,150 290,215 C292,290 255,350 200,356 C145,350 108,290 110,215 C112,150 142,104 200,104 Z"
        base = "#fbfbf8"
    d = outer + " " + hole
    clip = svg.clip(f'<path d="{d}" clip-rule="evenodd"/>')
    svg.a(f'<path d="{d}" fill-rule="evenodd" fill="{base}"/>')
    if kind == "shmagh":
        pid = svg.id("p")
        svg.d(f'<pattern id="{pid}" width="16" height="16" patternUnits="userSpaceOnUse" patternTransform="rotate(45)">'
              '<rect width="16" height="16" fill="#fbfbf8"/><rect x="0" y="0" width="8" height="8" fill="#c62828"/>'
              '<rect x="10" y="10" width="3" height="3" fill="#c62828"/></pattern>')
        svg.a(f'<path d="{d}" fill-rule="evenodd" fill="url(#{pid})" opacity="0.92"/>')
    elif kind == "hijab":
        pid = svg.id("p")
        svg.d(f'<pattern id="{pid}" width="26" height="26" patternUnits="userSpaceOnUse">'
              f'<circle cx="6" cy="6" r="2.4" fill="{shade(base, 0.15)}"/><circle cx="19" cy="19" r="2.4" fill="{shade(base, 0.15)}"/></pattern>')
        svg.a(f'<path d="{d}" fill-rule="evenodd" fill="url(#{pid})"/>')
    # folds and shading
    folds = ('<path d="M90,170 C95,240 98,300 70,370 M310,170 C305,240 302,300 330,370 '
             'M130,330 C120,360 100,385 80,400 M270,330 C280,360 300,385 320,400 M150,70 C130,90 112,120 104,160 M250,70 C270,90 288,120 296,160" '
             'stroke="#000" stroke-width="10" fill="none" opacity="0.18"/>')
    svg.a(f'<g {clip} {svg.blur(5)}>{folds}</g>')
    svg.a(f'<g {clip}><rect width="400" height="400" fill="{svg.lin([(0, "#ffffff", 0.22), (0.5, "#ffffff", 0), (1, "#000000", 0.35)], 0, 0, 1, 0.3)}"/></g>')
    # inner shadow on face edge
    svg.a(f'<path d="{hole}" fill="none" stroke="#000" stroke-width="10" opacity="0.28" {svg.blur(5)}/>')
    if kind in ("shmagh", "ghutra"):
        for k, (y, w) in enumerate([(102, 15), (124, 13)]):
            p = f"M92,{y + 30} C118,{y - 40} 282,{y - 40} 308,{y + 30}"
            svg.a(f'<path d="{p}" stroke="#0d0d0d" stroke-width="{w}" fill="none" stroke-linecap="round"/>')
            svg.a(f'<path d="{p}" stroke="#5a5a5a" stroke-width="3" fill="none" stroke-linecap="round" transform="translate(0,-4)" opacity="0.8"/>')


def face(svg, c, demon):
    sk = c["skin"]
    fp = FACE_DEMON if demon else FACE
    svg.a(f'<path d="{fp}" fill="{svg.rad([(0, shade(sk, 0.1), 1), (0.65, sk, 1), (1, shade(sk, -0.16), 1)], 0.42, 0.38, 0.7)}"/>')
    clip = svg.clip(f'<path d="{fp}"/>')
    # side shading, cheeks, forehead light, eye sockets
    parts = [
        f'<rect x="215" y="80" width="90" height="280" fill="{svg.lin([(0, "#000", 0), (1, "#000", 0.32)], 0, 0, 1, 0)}"/>',
        f'<ellipse cx="200" cy="335" rx="80" ry="28" fill="#000" opacity="0.18" {svg.blur(10)}/>',
        f'<ellipse cx="200" cy="140" rx="60" ry="30" fill="#fff" opacity="0.12" {svg.blur(12)}/>',
        f'<ellipse cx="160" cy="196" rx="26" ry="15" fill="{shade(sk, -0.2)}" opacity="0.2" {svg.blur(8)}/>',
        f'<ellipse cx="240" cy="196" rx="26" ry="15" fill="{shade(sk, -0.2)}" opacity="0.24" {svg.blur(8)}/>',
    ]
    if not demon:
        parts.append(f'<ellipse cx="150" cy="250" rx="26" ry="16" fill="#e57373" opacity="0.16" {svg.blur(10)}/>')
        parts.append(f'<ellipse cx="250" cy="250" rx="26" ry="16" fill="#e57373" opacity="0.12" {svg.blur(10)}/>')
    if demon == 3:
        rnd = random.Random(5)
        cr = []
        for (x, y) in [(140, 250), (262, 245), (200, 125)]:
            pts = [(x, y)]
            for _ in range(4):
                x += rnd.uniform(-12, 12)
                y += rnd.uniform(8, 16)
                pts.append((x, y))
            cr.append("M" + " L".join(f"{a:.0f},{b:.0f}" for a, b in pts))
        dd = " ".join(cr)
        parts.append(f'<path d="{dd}" stroke="#ff1744" stroke-width="5" fill="none" opacity="0.6" {svg.blur(3)}/>')
        parts.append(f'<path d="{dd}" stroke="#ffab91" stroke-width="1.4" fill="none"/>')
    svg.a(f'<g {clip}>{"".join(parts)}</g>')
    # rim light
    rim = "#ff5252" if demon else "#ffffff"
    svg.a(f'<g {clip}><path d="{fp}" fill="none" stroke="{rim}" stroke-width="8" opacity="{0.5 if demon else 0.22}" transform="translate(5,0)" {svg.blur(3)}/></g>')


def hair_top(svg, c):
    if c["head"] != "keffiyeh":
        return
    hair = c["hair"]
    p = ("M114,182 C104,100 158,64 206,66 C258,68 298,104 286,182 C276,140 252,118 200,118 "
         "C150,118 126,140 114,182 Z")
    svg.a(f'<path d="{p}" fill="{svg.lin([(0, shade(hair, 0.1), 1), (1, hair, 1)])}"/>')
    rnd = random.Random(3)
    strokes_texture(svg, rnd, svg.clip(f'<path d="{p}"/>'), shade(hair, 0.18), shade(hair, -0.05), 160,
                    (110, 64, 290, 180), lambda x, y: math.atan2(y - 260, x - 200) + math.pi / 2 * (1 if x > 200 else -1) * 0.3 - math.pi / 2,
                    length=(10, 22), width=(1.2, 2.4), alpha=0.7)


def cap(svg, c):
    """Baseball cap seen from the front (covers the top of the hair)."""
    col = c.get("cap")
    if not col:
        return
    crown = "M110,166 C104,92 150,52 200,52 C250,52 296,92 290,166 C262,150 138,150 110,166 Z"
    svg.a(f'<path d="{crown}" fill="{svg.lin([(0, shade(col, 0.22), 1), (0.6, col, 1), (1, shade(col, -0.25), 1)], 0, 0, 1, 1)}"/>')
    svg.a(f'<path d="M200,56 C176,90 162,120 156,154 M200,56 C224,90 238,120 244,154 M200,56 L200,150" '
          f'stroke="{shade(col, -0.45)}" stroke-width="2.5" fill="none" opacity="0.7"/>')
    svg.a(f'<circle cx="200" cy="56" r="6" fill="{shade(col, 0.1)}" stroke="{shade(col, -0.4)}" stroke-width="1.5"/>')
    # front patch: a little die face
    svg.a('<rect x="183" y="96" width="34" height="30" rx="7" fill="#eee6d6" stroke="#8a1c14" stroke-width="2.5"/>'
          '<circle cx="192" cy="104" r="3.2" fill="#b71c1c"/><circle cx="200" cy="111" r="3.2" fill="#b71c1c"/>'
          '<circle cx="208" cy="118" r="3.2" fill="#b71c1c"/>')
    # brim, seen edge-on from the front, and its shadow on the forehead
    svg.a(f'<ellipse cx="200" cy="184" rx="78" ry="12" fill="#000" opacity="0.35" {svg.blur(6)}/>')
    brim = "M96,164 C140,146 260,146 304,164 C298,182 102,182 96,164 Z"
    svg.a(f'<path d="{brim}" fill="{svg.lin([(0, shade(col, 0.15), 1), (1, shade(col, -0.35), 1)], 0, 0, 0, 1)}"/>')
    svg.a(f'<path d="M100,165 C140,150 260,150 300,165" stroke="{shade(col, 0.35)}" stroke-width="2" fill="none" opacity="0.6"/>')


def eye(svg, c, cx, cy, mood, side, demon):
    sk = c["skin"]
    eyec = c["eyes"]
    if demon and mood == "laugh":
        mood = "happy"
    # socket shadow
    if mood == "laugh":
        p = f"M{cx - 22},{cy + 2} Q{cx},{cy - 14} {cx + 22},{cy + 2}"
        svg.a(f'<path d="{p}" stroke="#2b1b12" stroke-width="4.5" fill="none" stroke-linecap="round"/>')
        if not demon:
            svg.a(f'<path d="M{cx + side * 26},{cy - 2} l{side * 9},-5 M{cx + side * 27},{cy + 4} l{side * 10},2" stroke="{shade(sk, -0.3)}" stroke-width="2" opacity="0.6"/>')
        return
    up, low = {"neutral": (14, 11), "happy": (12, 5), "shocked": (21, 17), "angry": (9, 10), "sad": (11, 10)}[mood]
    if demon:
        up, low = up * 0.85, low * 0.9
    inner = -side  # direction to nose
    if mood == "angry":
        top = f"M{cx - 23},{cy} C{cx - 12 + inner * 6},{cy - up + (4 if side > 0 else -2)} {cx + 12},{cy - up - 2} {cx + 23},{cy}"
        # slant: lower the inner side
        ix = cx + inner * 23
        top = f"M{cx - 23},{cy + (3 if inner < 0 else -2)} C{cx - 10},{cy - up + (5 if inner < 0 else -3)} {cx + 10},{cy - up + (5 if inner > 0 else -3)} {cx + 23},{cy + (3 if inner > 0 else -2)}"
    elif mood == "sad":
        top = f"M{cx - 23},{cy + (4 if inner > 0 else 0)} C{cx - 10},{cy - up + (5 if inner > 0 else -2)} {cx + 10},{cy - up + (5 if inner < 0 else -2)} {cx + 23},{cy + (4 if inner < 0 else 0)}"
    else:
        top = f"M{cx - 23},{cy} C{cx - 12},{cy - up} {cx + 12},{cy - up} {cx + 23},{cy}"
    shape = top + f" C{cx + 12},{cy + low} {cx - 12},{cy + low} {cx - 23},{cy} Z"
    clip = svg.clip(f'<path d="{shape}"/>')
    if demon:
        svg.a(f'<ellipse cx="{cx}" cy="{cy}" rx="34" ry="24" fill="{eyec}" opacity="0.55" {svg.blur(9)}/>')
        svg.a(f'<path d="{shape}" fill="{svg.rad([(0, "#fff8e1", 1), (0.45, eyec, 1), (1, shade(eyec, -0.3), 1)], 0.5, 0.5, 0.6)}"/>')
        pw = 3.2 if mood != "shocked" else 2.2
        svg.a(f'<g {clip}><ellipse cx="{cx}" cy="{cy}" rx="{pw}" ry="13" fill="#000"/></g>')
        svg.a(f'<path d="{top}" stroke="#000" stroke-width="3.5" fill="none" stroke-linecap="round"/>')
        return
    svg.a(f'<path d="{shape}" fill="{svg.rad([(0, "#ffffff", 1), (0.7, "#f1ece6", 1), (1, "#c9bdb2", 1)], 0.5, 0.6, 0.6)}"/>')
    ir = 8.0 if mood == "shocked" else 10.5
    gy = {"sad": 3, "happy": 0, "angry": 1}.get(mood, 1)
    gx = side * -1.5
    iris = svg.rad([(0, shade(eyec, 0.25), 1), (0.65, eyec, 1), (1, shade(eyec, -0.25), 1)], 0.5, 0.5, 0.5)
    svg.a(f'<g {clip}>'
          f'<circle cx="{cx + gx}" cy="{cy + gy}" r="{ir}" fill="{iris}"/>'
          f'<circle cx="{cx + gx}" cy="{cy + gy}" r="{ir}" fill="none" stroke="#1a0f0a" stroke-width="1.3" opacity="0.7"/>'
          f'<circle cx="{cx + gx}" cy="{cy + gy}" r="{ir * 0.42:.1f}" fill="#0b0705"/>'
          f'<circle cx="{cx + gx - 3.5}" cy="{cy + gy - 3.5}" r="2.6" fill="#fff" opacity="0.95"/>'
          f'<circle cx="{cx + gx + 3.6}" cy="{cy + gy + 3}" r="1.2" fill="#fff" opacity="0.7"/>'
          f'<path d="{top} L{cx + 23},{cy - 30} L{cx - 23},{cy - 30} Z" fill="#000" opacity="0.15" {svg.blur(2)}/>'
          f'</g>')
    # lids
    svg.a(f'<path d="{top}" stroke="#2b1b12" stroke-width="3.4" fill="none" stroke-linecap="round"/>')
    low_p = f"M{cx - 20},{cy + 1} C{cx - 10},{cy + low} {cx + 10},{cy + low} {cx + 20},{cy + 1}"
    svg.a(f'<path d="{low_p}" stroke="{shade(sk, -0.3)}" stroke-width="1.4" fill="none" opacity="0.7"/>')
    crease = f"M{cx - 20},{cy - up + 2} C{cx - 8},{cy - up - 8} {cx + 8},{cy - up - 8} {cx + 20},{cy - up + 2}"
    svg.a(f'<path d="{crease}" stroke="{shade(sk, -0.28)}" stroke-width="1.6" fill="none" opacity="0.6"/>')
    if c.get("female"):
        lashes = "".join(f'<path d="M{cx + side * (8 + k * 5)},{cy - up + 3 + k * 2} l{side * 4},-5" stroke="#1a0f0a" stroke-width="1.5"/>' for k in range(3))
        svg.a(lashes)
    if c.get("old"):
        svg.a(f'<path d="M{cx - 16},{cy + low + 6} C{cx - 5},{cy + low + 11} {cx + 5},{cy + low + 11} {cx + 16},{cy + low + 6}" stroke="{shade(sk, -0.3)}" stroke-width="1.5" fill="none" opacity="0.5"/>')
        svg.a(f'<path d="M{cx + side * 27},{cy - 4} l{side * 9},-4 M{cx + side * 28},{cy + 2} l{side * 10},1 M{cx + side * 27},{cy + 7} l{side * 8},5" stroke="{shade(sk, -0.3)}" stroke-width="1.4" opacity="0.5"/>')


def brows(svg, c, mood, demon):
    hair = c["hair"]
    col = "#9e9e9e" if hair in ("#e8e8e8",) else (shade(hair, 0.05) if not demon else "#120404")
    rnd = random.Random(hash(c["skin"]) % 1000)
    for side in (-1, 1):
        cx = 200 + side * 40
        ix, ox = cx - side * 20, cx + side * 24
        iy, py, oy = {
            "neutral": (172, 166, 174), "happy": (168, 162, 170), "laugh": (170, 164, 172),
            "shocked": (152, 146, 158), "angry": (184, 170, 162), "sad": (160, 164, 180),
        }[mood]
        if demon:
            iy, py, oy = iy + 6, py, oy - 8
        mx = (ix + ox) / 2
        p = f"M{ix},{iy} Q{mx},{py - 6} {ox},{oy}"
        w = 9 if demon else (7 if not c.get("female") else 4.5)
        svg.a(f'<path d="{p}" stroke="{col}" stroke-width="{w}" fill="none" stroke-linecap="round" opacity="0.92"/>')
        parts = []
        for k in range(14):
            t = k / 13
            x = ix + (ox - ix) * t
            y = (1 - t) ** 2 * iy + 2 * (1 - t) * t * (py - 6) + t ** 2 * oy
            ang = math.atan2(oy - iy, (ox - ix)) - side * 0.5
            parts.append(f'<path d="M{x:.1f},{y + 3:.1f} l{math.cos(ang) * 7 * side:.1f},{math.sin(ang) * 7 - 3:.1f}" stroke="{shade(col, 0.12)}" stroke-width="1.3" opacity="0.7"/>')
        svg.a("".join(parts))


def nose(svg, c, demon):
    sk = c["skin"]
    svg.a(f'<path d="M210,195 C214,225 220,245 222,258" stroke="{shade(sk, -0.3)}" stroke-width="7" fill="none" opacity="0.35" {svg.blur(4)}/>')
    svg.a(f'<path d="M198,195 C196,225 194,240 196,252" stroke="#fff" stroke-width="5" fill="none" opacity="0.22" {svg.blur(3)}/>')
    svg.a(f'<ellipse cx="200" cy="268" rx="22" ry="8" fill="#000" opacity="0.22" {svg.blur(4)}/>')
    if demon:
        svg.a(f'<path d="M184,262 C190,272 196,268 200,262 C204,268 210,272 216,262" stroke="{shade(sk, -0.4)}" stroke-width="3" fill="none"/>')
    else:
        svg.a(f'<path d="M180,258 C178,268 188,272 193,266 M220,258 C222,268 212,272 207,266" stroke="{shade(sk, -0.35)}" stroke-width="2.6" fill="none" stroke-linecap="round"/>')
        svg.a(f'<circle cx="200" cy="254" r="7" fill="#fff" opacity="0.18" {svg.blur(3)}/>')
    if c.get("old"):
        svg.a(f'<path d="M178,268 C166,285 164,300 170,312 M222,268 C234,285 236,300 230,312" stroke="{shade(sk, -0.3)}" stroke-width="2.2" fill="none" opacity="0.5" {svg.blur(0.8)}/>')


def mouth(svg, c, mood, demon):
    sk = c["skin"]
    lip_u = mix(shade(sk, -0.18), "#8d3b35", 0.45)
    lip_l = mix(shade(sk, -0.08), "#b5574f", 0.4)
    if c.get("female"):
        lip_u, lip_l = mix(lip_u, "#a33a4a", 0.35), mix(lip_l, "#c25062", 0.35)
    if demon:
        dark = "#1a0000"
        if mood in ("laugh", "happy", "neutral"):
            wide = {"laugh": 60, "happy": 52, "neutral": 44}[mood]
            open_h = {"laugh": 55, "happy": 26, "neutral": 10}[mood]
            lift = 12 if mood != "neutral" else 0
            l, r = 200 - wide, 200 + wide
            top = f"M{l},{292 - lift} Q200,{300 - lift // 2} {r},{292 - lift - (6 if mood == 'neutral' else 0)}"
            shape = f"{top} Q200,{300 + open_h} {l},{292 - lift} Z"
            svg.a(f'<path d="{shape}" fill="{dark}"/>')
            clip = svg.clip(f'<path d="{shape}"/>')
            teeth = []
            n = 9
            for k in range(n):
                x0 = l + (r - l) * k / n
                x1 = l + (r - l) * (k + 1) / n
                xm = (x0 + x1) / 2
                long = 14 if k in (1, n - 2) else 7
                teeth.append(f'<path d="M{x0:.0f},280 L{x1:.0f},280 L{xm:.0f},{298 - lift // 2 + long} Z" fill="#fffde7" stroke="#bcaaa4" stroke-width="0.8"/>')
                if open_h > 20:
                    teeth.append(f'<path d="M{x0:.0f},{300 + open_h} L{x1:.0f},{300 + open_h} L{xm:.0f},{290 + open_h - (10 if k in (2, n - 3) else 2)} Z" fill="#fff8e1" stroke="#bcaaa4" stroke-width="0.8"/>')
            if mood == "laugh":
                teeth.append(f'<ellipse cx="200" cy="{300 + open_h - 12}" rx="24" ry="12" fill="#b71c1c"/>')
            svg.a(f'<g {clip}>{"".join(teeth)}</g>')
            svg.a(f'<path d="{top}" stroke="{shade(sk, -0.45)}" stroke-width="3" fill="none"/>')
        elif mood == "angry":
            shape = "M156,288 L244,288 L236,318 L164,318 Z"
            svg.a(f'<path d="{shape}" fill="{dark}"/>')
            clip = svg.clip(f'<path d="{shape}"/>')
            t = "".join(f'<path d="M{156 + k * 11},288 l11,0 l-5.5,{14 if k % 3 == 1 else 8} Z" fill="#fffde7"/>' for k in range(8))
            t += "".join(f'<path d="M{164 + k * 9},318 l9,0 l-4.5,-{12 if k % 3 == 1 else 6} Z" fill="#fff8e1"/>' for k in range(8))
            svg.a(f'<g {clip}>{t}</g>')
        elif mood == "shocked":
            svg.a(f'<ellipse cx="200" cy="306" rx="24" ry="28" fill="{dark}"/>'
                  '<path d="M186,282 l5,14 l5,-14 Z M204,282 l5,14 l5,-14 Z" fill="#fffde7"/>')
        else:  # sad
            svg.a(f'<path d="M160,314 Q200,286 240,314" stroke="{dark}" stroke-width="7" fill="none" stroke-linecap="round"/>'
                  '<path d="M170,309 l5,12 l5,-11 Z M220,309 l5,12 l5,-11 Z" fill="#fffde7"/>')
        return

    if mood == "neutral":
        svg.a(f'<path d="M170,293 C182,286 192,289 200,291 C208,289 218,286 230,293 C218,297 182,297 170,293 Z" fill="{lip_u}"/>')
        svg.a(f'<path d="M172,294 C185,310 215,310 228,294 C215,299 185,299 172,294 Z" fill="{lip_l}"/>')
        svg.a(f'<path d="M168,293 C185,298 215,298 232,293" stroke="{shade(lip_u, -0.25)}" stroke-width="2.2" fill="none"/>')
        svg.a('<ellipse cx="205" cy="302" rx="10" ry="3" fill="#fff" opacity="0.25"/>')
    elif mood == "happy":
        shape = "M164,288 Q200,322 236,288 Q200,298 164,288 Z"
        svg.a(f'<path d="{shape}" fill="#4a1414"/>')
        clip = svg.clip(f'<path d="{shape}"/>')
        svg.a(f'<g {clip}><rect x="160" y="286" width="80" height="12" fill="#fbf7f0"/><path d="M180,286 v12 M190,286 v13 M200,286 v13 M210,286 v13 M220,286 v12" stroke="#d7ccc8" stroke-width="1"/></g>')
        svg.a(f'<path d="M160,287 Q200,297 240,287" stroke="{lip_u}" stroke-width="4" fill="none" stroke-linecap="round"/>')
        svg.a(f'<path d="M168,296 Q200,328 232,296" stroke="{lip_l}" stroke-width="5" fill="none" stroke-linecap="round"/>')
        svg.a(f'<path d="M158,282 C152,288 152,296 158,300 M242,282 C248,288 248,296 242,300" stroke="{shade(sk, -0.3)}" stroke-width="2" fill="none" opacity="0.6"/>')
    elif mood == "laugh":
        shape = "M158,284 Q200,350 242,284 Q200,296 158,284 Z"
        svg.a(f'<path d="{shape}" fill="#3a0d0d"/>')
        clip = svg.clip(f'<path d="{shape}"/>')
        svg.a(f'<g {clip}><rect x="150" y="282" width="100" height="14" fill="#fbf7f0"/>'
              '<ellipse cx="200" cy="332" rx="26" ry="14" fill="#c2464a"/></g>')
        svg.a(f'<path d="M155,284 Q200,296 245,284" stroke="{lip_u}" stroke-width="4" fill="none" stroke-linecap="round"/>')
        svg.a(f'<path d="M162,296 Q200,356 238,296" stroke="{lip_l}" stroke-width="5" fill="none" stroke-linecap="round"/>')
    elif mood == "shocked":
        svg.a(f'<ellipse cx="200" cy="308" rx="17" ry="23" fill="#3a0d0d"/>'
              f'<ellipse cx="200" cy="308" rx="19" ry="25" fill="none" stroke="{lip_l}" stroke-width="5"/>'
              '<rect x="186" y="285" width="28" height="6" fill="#fbf7f0" opacity="0.9"/>')
    elif mood == "angry":
        shape = "M166,292 L234,292 L230,312 L170,312 Z"
        svg.a(f'<path d="{shape}" fill="#3a0d0d"/>')
        clip = svg.clip(f'<path d="{shape}"/>')
        svg.a(f'<g {clip}><rect x="160" y="292" width="80" height="20" fill="#fbf7f0"/>'
              '<path d="M160,302 h80 M178,292 v20 M190,292 v20 M200,292 v20 M210,292 v20 M222,292 v20" stroke="#bdb2a8" stroke-width="1.2"/></g>')
        svg.a(f'<path d="M164,290 L236,290" stroke="{lip_u}" stroke-width="4" stroke-linecap="round"/>'
              f'<path d="M168,314 L232,314" stroke="{lip_l}" stroke-width="4.5" stroke-linecap="round"/>')
    else:  # sad
        svg.a(f'<path d="M172,306 Q200,288 228,306" stroke="{lip_u}" stroke-width="5" fill="none" stroke-linecap="round"/>'
              f'<path d="M176,309 Q200,298 224,309" stroke="{lip_l}" stroke-width="3" fill="none" stroke-linecap="round" opacity="0.8"/>')


def mustache(svg, c):
    if not c.get("mustache"):
        return
    hair = c["hair"]
    p = ("M200,280 C186,274 164,276 150,294 C166,293 184,290 200,293 C216,290 234,293 250,294 "
         "C236,276 214,274 200,280 Z")
    svg.a(f'<path d="{p}" fill="{hair}" opacity="0.95"/>')
    rnd = random.Random(11)
    strokes_texture(svg, rnd, svg.clip(f'<path d="{p}"/>'), shade(hair, 0.15), shade(hair, -0.15), 70,
                    (148, 272, 252, 296), lambda x, y: math.pi / 2 + (0.9 if x < 200 else -0.9),
                    length=(6, 12), width=(1, 1.8))


def beard(svg, c, mood, demon):
    kind = c.get("beard")
    if not kind:
        return
    hair = c["hair"]
    rnd = random.Random(21)
    if kind in ("goatee", "goatee_long"):
        long = 70 if kind == "goatee_long" else 40
        p = f"M178,318 C182,330 190,{338 + long * 0.6:.0f} 200,{340 + long} C210,{338 + long * 0.6:.0f} 218,330 222,318 C210,326 190,326 178,318 Z"
        svg.a(f'<path d="{p}" fill="{hair}"/>')
        strokes_texture(svg, rnd, svg.clip(f'<path d="{p}"/>'), "#3a0d0d", "#000000", 50,
                        (175, 315, 225, 345 + long), lambda x, y: math.pi / 2 + (200 - x) * 0.01, (8, 16), (1, 2))
        return
    mouth_hole = {"laugh": "M150,280 Q200,360 250,280 Q200,292 150,280 Z", "shocked": "M176,280 C176,340 224,340 224,280 Z"}.get(
        mood, "M160,282 C175,276 225,276 240,282 C236,312 164,312 160,282 Z")
    if kind == "long":
        outer = ("M116,212 C116,280 128,330 160,360 C178,378 192,392 200,398 C208,392 222,378 240,360 "
                 "C272,330 284,280 284,212 C276,250 262,268 240,272 C228,262 172,262 160,272 C138,268 124,250 116,212 Z")
        alpha, count = 0.96, 420
    elif kind == "short":
        outer = ("M118,212 C118,275 135,322 165,342 C180,352 192,356 200,357 C208,356 220,352 235,342 "
                 "C265,322 282,275 282,212 C274,245 262,262 240,266 C228,258 172,258 160,266 C138,262 126,245 118,212 Z")
        alpha, count = 0.92, 300
    else:  # stubble
        outer = ("M120,215 C122,275 138,318 166,336 C182,346 192,349 200,349 C208,349 218,346 234,336 "
                 "C262,318 278,275 280,215 C272,248 260,262 240,266 C228,258 172,258 160,266 C140,262 128,248 120,215 Z")
        alpha, count = 0.42, 0
    d = outer + " " + mouth_hole
    svg.a(f'<path d="{d}" fill-rule="evenodd" fill="{hair}" opacity="{alpha}"/>')
    clip = svg.clip(f'<path d="{d}" clip-rule="evenodd"/>')
    if count:
        strokes_texture(svg, rnd, clip, shade(hair, 0.18), shade(hair, -0.2), count,
                        (112, 255, 288, 400), lambda x, y: math.pi / 2 + (200 - x) * 0.006, (8, 18), (1, 2.2))
        svg.a(f'<g {clip}><rect width="400" height="400" fill="{svg.lin([(0, "#000", 0), (1, "#000", 0.25)], 0, 0, 1, 0)}"/></g>')
    else:
        dots = "".join(f'<circle cx="{rnd.uniform(120, 280):.1f}" cy="{rnd.uniform(255, 350):.1f}" r="{rnd.uniform(0.6, 1.3):.1f}" fill="{shade(hair, -0.1)}"/>' for _ in range(380))
        svg.a(f'<g {clip} opacity="0.7">{dots}</g>')


def glasses(svg, c):
    if c.get("glasses"):
        g = "#7b5a2a"
        for cx in (160, 240):
            svg.a(f'<circle cx="{cx}" cy="202" r="29" fill="#cfe8ff" opacity="0.10"/>'
                  f'<circle cx="{cx}" cy="202" r="29" fill="none" stroke="{g}" stroke-width="3.5"/>'
                  f'<path d="M{cx - 18},{188} l14,-8" stroke="#fff" stroke-width="3" opacity="0.5" stroke-linecap="round"/>')
        svg.a(f'<path d="M189,200 Q200,192 211,200" stroke="{g}" stroke-width="3" fill="none"/>'
              f'<path d="M131,198 L112,192 M269,198 L288,192" stroke="{g}" stroke-width="3"/>')
    if c.get("sunglasses"):
        lens = svg.lin([(0, "#3a3a3a", 1), (0.6, "#0d0d0d", 1), (1, "#1f1f1f", 1)])
        for cx in (158, 242):
            p = f"M{cx - 32},188 C{cx - 32},184 {cx + 32},184 {cx + 32},190 C{cx + 32},212 {cx + 18},226 {cx},226 C{cx - 18},226 {cx - 32},212 {cx - 32},188 Z"
            svg.a(f'<path d="{p}" fill="{lens}" stroke="#c9a227" stroke-width="2.5"/>'
                  f'<path d="M{cx - 22},194 L{cx - 6},194 L{cx - 18},212 Z" fill="#fff" opacity="0.18"/>')
        svg.a('<path d="M190,192 Q200,186 210,192" stroke="#c9a227" stroke-width="3" fill="none"/>'
              '<path d="M126,190 L112,186 M274,190 L288,186" stroke="#c9a227" stroke-width="3"/>')


def keffiyeh_scarf(svg, c):
    if c["head"] != "keffiyeh":
        return
    p = "M108,326 C150,352 250,352 292,326 L336,400 L64,400 Z"
    pid = svg.id("p")
    svg.d(f'<pattern id="{pid}" width="14" height="14" patternUnits="userSpaceOnUse" patternTransform="rotate(45)">'
          '<rect width="14" height="14" fill="#f5f5f0"/><path d="M0,7 h14 M7,0 v14" stroke="#1b1b1b" stroke-width="2.4"/></pattern>')
    svg.a(f'<path d="{p}" fill="url(#{pid})"/>')
    clip = svg.clip(f'<path d="{p}"/>')
    svg.a(f'<g {clip}><path d="M90,360 C150,385 250,385 310,360 M120,340 C160,365 240,365 280,340" stroke="#000" stroke-width="9" fill="none" opacity="0.22" {svg.blur(4)}/>'
          f'<rect width="400" height="400" fill="{svg.lin([(0, "#fff", 0.15), (1, "#000", 0.3)], 0, 0, 1, 0)}"/></g>')


def hood_front(svg, c):
    outer = "M200,30 C300,30 350,110 350,210 C350,290 370,350 395,400 L5,400 C30,350 50,290 50,210 C50,110 100,30 200,30 Z"
    hole = "M200,82 C266,82 296,140 296,215 C296,300 254,372 200,380 C146,372 104,300 104,215 C104,140 134,82 200,82 Z"
    d = outer + " " + hole
    clip = svg.clip(f'<path d="{d}" clip-rule="evenodd"/>')
    svg.a(f'<path d="{d}" fill-rule="evenodd" fill="{svg.lin([(0, "#241a1d", 1), (1, "#070506", 1)], 0, 0, 1, 1)}"/>')
    svg.a(f'<g {clip}><path d="M80,200 C85,280 80,340 60,400 M320,200 C315,280 320,340 340,400" stroke="#000" stroke-width="14" fill="none" opacity="0.5" {svg.blur(6)}/></g>')
    svg.a(f'<path d="{hole}" fill="none" stroke="#000" stroke-width="18" opacity="0.6" {svg.blur(8)}/>')
    svg.a(f'<path d="{hole}" fill="none" stroke="#ff1744" stroke-width="2" opacity="0.35"/>')


def extras(svg, mood, demon):
    if mood == "shocked":
        svg.a('<path d="M300,120 C290,140 292,152 300,154 C308,152 310,140 300,120 Z" fill="#81d4fa" opacity="0.9"/>'
              '<path d="M297,138 q2,-6 4,-8" stroke="#fff" stroke-width="2" opacity="0.8"/>')
    elif mood == "angry":
        col = "#ff1744" if not demon else "#ffea00"
        svg.a(f'<g transform="translate(300,95)" stroke="{col}" stroke-width="7" stroke-linecap="round">'
              '<path d="M-14,-4 Q-6,-6 -4,-14 M14,-4 Q6,-6 4,-14 M-14,4 Q-6,6 -4,14 M14,4 Q6,6 4,14" fill="none"/></g>')
    elif mood == "sad" and not demon:
        svg.a('<path d="M246,222 C240,236 242,246 248,248 C254,246 256,236 246,222 Z" fill="#64b5f6" opacity="0.9"/>')
    elif mood == "laugh" and not demon:
        svg.a('<path d="M126,212 C120,224 122,232 127,233 C132,232 133,224 126,212 Z M274,212 C268,224 270,232 275,233 C280,232 281,224 274,212 Z" fill="#64b5f6" opacity="0.85"/>')


def portrait(cid, mood):
    c = CHARS[cid]
    demon = c.get("demon", 0)
    svg = Svg()
    background(svg, c, demon)
    if c["head"] == "hood":
        hood_back(svg, c)
    head_cloth_back(svg, c)
    body(svg, c, demon)
    if demon:
        horns(svg, c, demon) if demon != 3 else None
        ears(svg, c, demon)
    elif c["head"] in ("keffiyeh", "none"):
        ears(svg, c, demon)
    face(svg, c, demon)
    hair_top(svg, c)
    cap(svg, c)
    beard(svg, c, mood, demon)
    nose(svg, c, demon)
    mustache(svg, c)
    mouth(svg, c, mood, demon)
    for side in (-1, 1):
        eye(svg, c, 200 + side * 40, 202, mood, side, demon)
    brows(svg, c, mood, demon)
    glasses(svg, c)
    cloth_front(svg, c)
    keffiyeh_scarf(svg, c)
    if c["head"] == "hood":
        hood_front(svg, c)
        horns(svg, c, demon)
    extras(svg, mood, demon)
    return svg.render()


def main():
    """make_avatars.py <out_dir> [ids...]: all characters, or only the named ones."""
    import shutil
    ids = sys.argv[2:] or list(CHARS)
    tmp = Path("/tmp/avatars")
    tmp.mkdir(exist_ok=True)
    svgs = []
    for cid in ids:
        for mood in MOODS:
            svg_path = tmp / f"{cid}_{mood}.svg"
            svg_path.write_text(portrait(cid, mood))
            svgs.append(svg_path)
    if shutil.which("rsvg-convert"):
        pngs = []
        for svg_path in svgs:
            png_path = svg_path.with_suffix(".png")
            subprocess.run(["rsvg-convert", "-w", "320", "-h", "320", "-o", str(png_path), str(svg_path)], check=True)
            pngs.append(png_path)
        srcs, opts = pngs, ""
    else:  # sharp has librsvg built in
        srcs, opts = svgs, ",{density:144}"
    js = ("const sharp=require('sharp');const [,, out, ...files]=process.argv;"
          "(async()=>{for(const f of files){const n=require('path').basename(f).replace(/\\.(png|svg)$/,'');"
          f"await sharp(f{opts}).resize(320,320).webp({{quality:86}}).toFile(out+'/'+n+'.webp');}}}})();")
    env = dict(os.environ)
    env.setdefault("NODE_PATH", "/opt/npm-tools/node_modules")
    subprocess.run(["node", "-e", js, "x", str(OUT), *map(str, srcs)], check=True, env=env)
    print("done", len(srcs))


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    main()
