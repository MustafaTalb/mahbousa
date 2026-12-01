#!/usr/bin/env python3
"""Main-menu scene (original art): a hooded demon in the dark, grinning over a
backgammon board lit by two candles, a die pinched in each clawed hand.

    python3 tool/make_menu_scene.py [out.webp]     # needs node + sharp (npm i sharp)

Mood: mostly black and dark brown-red; the only bright reds are the eyes and the
candle light coming from below. No cartoon outlines.
"""
import math
import pathlib
import random
import subprocess
import sys
import tempfile

W, H = 1000, 760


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
        """Monochrome noise filter (skin texture / film grain)."""
        i = self.id()
        r, g, b = color.split()
        self.defs.append(
            f'<filter id="{i}" x="0" y="0" width="100%" height="100%">'
            f'<feTurbulence type="fractalNoise" baseFrequency="{freq}" numOctaves="{octaves}" seed="4" stitchTiles="stitch"/>'
            f'<feColorMatrix type="matrix" values="0 0 0 0 {r}  0 0 0 0 {g}  0 0 0 0 {b}  {alpha_scale} 0 0 0 0"/></filter>')
        return f'filter="url(#{i})"'

    def render(self):
        return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}">'
                f'<defs>{"".join(self.defs)}</defs>{"".join(self.body)}</svg>')


LIGHT = (500, 640)  # where the candle light comes from (the board)


def background(s):
    s.a(f'<rect width="{W}" height="{H}" fill="{s.grad("radial", [(0, "#1f0806", 1), (0.6, "#080203", 1), (1, "#000", 1)], cx="0.5", cy="0.8", r="0.8")}"/>')
    rnd = random.Random(11)
    for k in range(9):  # far dead trees, barely visible
        x = rnd.uniform(0, W)
        top = rnd.uniform(40, 260)
        w = rnd.uniform(6, 14)
        br = "".join(
            f'<path d="M{x:.0f},{top + 40 + b * 55:.0f} q{(1 if b % 2 else -1) * 40},-30 {(1 if b % 2 else -1) * 85},-60" '
            f'stroke="#140606" stroke-width="{4 - b * 0.7:.1f}" fill="none" stroke-linecap="round"/>' for b in range(4))
        s.a(f'<g opacity="0.8"><path d="M{x - w:.0f},{H} C{x - w * 0.5:.0f},{(H + top) / 2:.0f} {x - 2:.0f},{top + 50:.0f} {x:.0f},{top:.0f} '
            f'C{x + 2:.0f},{top + 50:.0f} {x + w * 0.5:.0f},{(H + top) / 2:.0f} {x + w:.0f},{H} Z" fill="#140606"/>{br}</g>')
    for k, (y, op) in enumerate(((520, 0.16), (610, 0.12), (700, 0.1))):
        s.a(f'<ellipse cx="{500 + (k - 1) * 200}" cy="{y}" rx="600" ry="70" fill="#4a1a12" opacity="{op}" {s.blur(34)}/>')


CLOAK = ("M500,118 C628,118 706,214 728,342 C748,458 808,560 900,760 L100,760 "
         "C192,560 252,458 272,342 C294,214 372,118 500,118 Z")
HOOD_HOLE = ("M500,166 C584,166 622,236 624,316 C626,404 580,468 500,484 "
             "C420,468 374,404 376,316 C378,236 416,166 500,166 Z")
FACE = ("M500,196 C556,196 586,240 590,296 C593,340 582,380 560,414 "
        "C543,440 522,458 500,464 C478,458 457,440 440,414 C418,380 407,340 410,296 "
        "C414,240 444,196 500,196 Z")


def horns(s):
    for side in (-1, 1):
        bx = 500 + side * 78
        p = (f"M{bx - side * 18},206 C{bx + side * 10},150 {bx + side * 70},92 {bx + side * 150},60 "
             f"C{bx + side * 175},50 {bx + side * 190},28 {bx + side * 196},10 "
             f"C{bx + side * 200},44 {bx + side * 178},80 {bx + side * 150},100 "
             f"C{bx + side * 96},136 {bx + side * 52},184 {bx + side * 34},236 Z")
        g = s.grad("linear", [(0, "#0a0505", 1), (0.6, "#24120e", 1), (1, "#5a3a2c", 1)],
                   x1="0" if side > 0 else "1", y1="1", x2="1" if side > 0 else "0", y2="0")
        s.a(f'<path d="{p}" fill="{g}"/>')
        ridges = ""
        for k in range(9):
            t = (k + 1) / 10
            x = bx + side * (8 + 150 * t ** 1.15)
            y = 200 - 150 * t ** 0.85
            ridges += f'<path d="M{x - side * 9:.0f},{y + 8:.0f} q{side * 8},-10 {side * 16},-14" stroke="#000" stroke-opacity="0.55" stroke-width="2.4" fill="none"/>'
        s.a(ridges)
        # faint warm rim light on the underside
        s.a(f'<path d="M{bx + side * 34},236 C{bx + side * 52},184 {bx + side * 96},136 {bx + side * 150},100" '
            f'stroke="#c4552a" stroke-opacity="0.35" stroke-width="3" fill="none" {s.blur(1.2)}/>')


def cloak(s):
    s.a(f'<path d="{CLOAK}" fill="{s.grad("linear", [(0, "#120607", 1), (0.5, "#0a0405", 1), (1, "#020101", 1)], x1="0", y1="0", x2="0", y2="1")}"/>')
    # folds
    folds = ""
    for x0, x1 in ((330, 250), (380, 330), (440, 420), (560, 580), (620, 670), (670, 750)):
        folds += f'<path d="M{x0},470 C{(x0 + x1) / 2},600 {x1},680 {x1 + (x1 - x0) * 0.3:.0f},760" stroke="#000" stroke-width="16" fill="none" opacity="0.55"/>'
        folds += f'<path d="M{x0 + 10},480 C{(x0 + x1) / 2 + 10},600 {x1 + 10},680 {x1 + 10 + (x1 - x0) * 0.3:.0f},760" stroke="#2a0f0c" stroke-width="5" fill="none" opacity="0.6"/>'
    s.a(f'<g {s.blur(5)}>{folds}</g>')
    # hood edge catching a little light
    s.a(f'<path d="{HOOD_HOLE}" fill="none" stroke="#3a1a12" stroke-width="10" opacity="0.7" {s.blur(4)}/>')
    s.a(f'<path d="{HOOD_HOLE}" fill="#000"/>')


def face(s):
    clip = s.clip(FACE)
    s.a(f'<path d="{FACE}" fill="#2a0c0a"/>')
    g = f'<g {clip}>'
    # under-light from the candles
    g += f'<ellipse cx="500" cy="500" rx="190" ry="210" fill="{s.grad("radial", [(0, "#d0582a", 0.85), (0.45, "#8a2a16", 0.55), (1, "#2a0c0a", 0)])}"/>'
    # skin texture
    g += f'<rect x="380" y="180" width="240" height="300" {s.noise("0.05", 3, "1.4")} opacity="0.55"/>'
    # sunken cheeks and temples
    for side in (-1, 1):
        g += f'<ellipse cx="{500 + side * 62}" cy="372" rx="26" ry="44" fill="#000" opacity="0.6" {s.blur(10)}/>'
        g += f'<ellipse cx="{500 + side * 80}" cy="270" rx="22" ry="40" fill="#000" opacity="0.5" {s.blur(10)}/>'
        # cheekbone catching the light
        g += f'<ellipse cx="{500 + side * 58}" cy="334" rx="26" ry="9" fill="#e07a44" opacity="0.28" {s.blur(7)}/>'
        # nasolabial creases
        g += (f'<path d="M{500 + side * 14},336 C{500 + side * 30},352 {500 + side * 50},360 {500 + side * 66},372" '
              f'stroke="#000" stroke-width="3" fill="none" opacity="0.7" {s.blur(1)}/>')
    # forehead lost in the dark of the hood
    g += f'<rect x="380" y="180" width="240" height="160" fill="{s.grad("linear", [(0, "#000", 1), (0.55, "#000", 0.75), (1, "#000", 0)], x1="0", y1="0", x2="0", y2="1")}"/>'
    g += "</g>"
    s.a(g)

    # brow ridge: heavy, angled down to the centre
    for side in (-1, 1):
        s.a(f'<path d="M{500 + side * 8},292 C{500 + side * 30},270 {500 + side * 62},268 {500 + side * 88},284 '
            f'C{500 + side * 62},284 {500 + side * 34},290 {500 + side * 10},304 Z" fill="#000" opacity="0.85"/>')
    # eye sockets + burning pupils
    for side in (-1, 1):
        cx, cy = 500 + side * 44, 300
        s.a(f'<ellipse cx="{cx}" cy="{cy}" rx="27" ry="15" transform="rotate({-side * 14} {cx} {cy})" fill="#000" {s.blur(3)}/>')
        s.a(f'<circle cx="{cx + side * 2}" cy="{cy + 1}" r="30" fill="#ff2a00" opacity="0.28" {s.blur(14)}/>')
        s.a(f'<ellipse cx="{cx + side * 2}" cy="{cy + 1}" rx="11" ry="6" transform="rotate({-side * 14} {cx} {cy})" fill="#ff5a00" opacity="0.9" {s.blur(3)}/>')
        s.a(f'<ellipse cx="{cx + side * 2}" cy="{cy + 1}" rx="5.5" ry="3" transform="rotate({-side * 14} {cx} {cy})" fill="#fff4c2"/>')
    # nose: bridge highlight + slit nostrils
    s.a(f'<path d="M500,300 C497,316 494,330 492,340" stroke="#c4552a" stroke-width="3" opacity="0.45" fill="none" {s.blur(1.5)}/>')
    s.a(f'<ellipse cx="500" cy="346" rx="20" ry="7" fill="#000" opacity="0.55" {s.blur(3)}/>')
    for side in (-1, 1):
        s.a(f'<path d="M{500 + side * 4},340 L{500 + side * 13},346 L{500 + side * 6},347 Z" fill="#000"/>')
    # the grin: too wide, thin lips, needle teeth
    mouth = "M424,362 Q500,388 576,362 Q566,404 500,420 Q434,404 424,362 Z"
    s.a(f'<path d="{mouth}" fill="#050000"/>')
    teeth = ""
    for k in range(15):
        t = k / 14
        x = 432 + t * 136
        top = 362 + 13 * (1 - (2 * t - 1) ** 2) + 1
        ln = 10 + 6 * (1 - abs(2 * t - 1))
        teeth += f'<path d="M{x - 3.6:.1f},{top:.1f} L{x:.1f},{top + ln:.1f} L{x + 3.6:.1f},{top:.1f} Z"/>'
    for k in range(13):
        t = k / 12
        x = 440 + t * 120
        # bottom lip curve of the quadratic through (424,362) (500,420)... approximated
        bot = 364 + (420 - 364) * (1 - (2 * t - 1) ** 2) * 0.92
        ln = 9 + 6 * (1 - abs(2 * t - 1))
        teeth += f'<path d="M{x - 3.4:.1f},{bot:.1f} L{x:.1f},{bot - ln:.1f} L{x + 3.4:.1f},{bot:.1f} Z"/>'
    s.a(f'<g fill="{s.grad("linear", [(0, "#8c7f62", 1), (1, "#efe2bc", 1)], x1="0", y1="0", x2="0", y2="1")}" stroke="#1a1208" stroke-width="0.8">{teeth}</g>')
    s.a(f'<path d="M424,362 Q500,388 576,362" stroke="#5a1a10" stroke-width="3" fill="none" opacity="0.8"/>')
    s.a(f'<path d="M434,404 Q500,428 566,404" stroke="#e07a44" stroke-width="3" fill="none" opacity="0.4" {s.blur(2)}/>')
    # mouth-corner creases (the grin pulls the face)
    for side in (-1, 1):
        s.a(f'<path d="M{500 + side * 76},362 q{side * 10},-8 {side * 12},-20" stroke="#000" stroke-width="2.5" fill="none" opacity="0.8"/>')


def finger(s, x0, y0, x1, y1, w, skin):
    """Long bony finger from (x0,y0) to the tip (x1,y1) with a black claw."""
    dx, dy = x1 - x0, y1 - y0
    ln = math.hypot(dx, dy)
    nx, ny = -dy / ln, dx / ln
    kx, ky = x0 + dx * 0.55 + nx * w * 0.25, y0 + dy * 0.55 + ny * w * 0.25  # knuckle bulge
    p = (f"M{x0 + nx * w:.1f},{y0 + ny * w:.1f} Q{kx + nx * w * 0.9:.1f},{ky + ny * w * 0.9:.1f} {x1 + nx * w * 0.45:.1f},{y1 + ny * w * 0.45:.1f} "
         f"L{x1 - nx * w * 0.45:.1f},{y1 - ny * w * 0.45:.1f} Q{kx - nx * w * 0.9:.1f},{ky - ny * w * 0.9:.1f} {x0 - nx * w:.1f},{y0 - ny * w:.1f} Z")
    s.a(f'<path d="{p}" fill="{skin}"/>')
    s.a(f'<circle cx="{kx:.1f}" cy="{ky:.1f}" r="{w * 0.55:.1f}" fill="#000" opacity="0.35" {s.blur(1.5)}/>')
    ux, uy = dx / ln, dy / ln
    cx, cy = x1 + ux * w * 2.6, y1 + uy * w * 2.6
    s.a(f'<path d="M{x1 + nx * w * 0.5:.1f},{y1 + ny * w * 0.5:.1f} Q{cx + nx * w:.1f},{cy + ny * w:.1f} {cx:.1f},{cy:.1f} '
        f'Q{x1:.1f},{y1:.1f} {x1 - nx * w * 0.5:.1f},{y1 - ny * w * 0.5:.1f} Z" fill="#050303"/>')
    s.a(f'<path d="M{x1 + nx * w * 0.2:.1f},{y1 + ny * w * 0.2:.1f} Q{cx + nx * w * 0.5:.1f},{cy + ny * w * 0.5:.1f} {cx:.1f},{cy:.1f}" '
        f'stroke="#9a6a50" stroke-width="1" fill="none" opacity="0.6"/>')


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


def arm_and_hand(s, side):
    # sleeve coming out of the cloak, ragged edge
    sx = 500 + side * 210
    sleeve = (f"M{sx - side * 70},470 C{sx + side * 20},500 {sx + side * 60},560 {sx + side * 40},640 "
              f"L{sx + side * 22},628 L{sx + side * 8},648 L{sx - side * 8},630 L{sx - side * 26},652 L{sx - side * 40},634 "
              f"C{sx - side * 50},580 {sx - side * 70},520 {sx - side * 70},470 Z")
    s.a(f'<path d="{sleeve}" fill="#0c0405"/>')
    skin = s.grad("radial", [(0, "#b24a24", 1), (0.5, "#5a1a10", 1), (1, "#1c0807", 1)],
                  cx="0.5", cy="1", r="1.1", gradientUnits="objectBoundingBox")
    # wrist and back of the hand, resting on the board edge
    wx, wy = sx, 640
    hx, hy = sx - side * 20, 676
    s.a(f'<path d="M{wx - 20},{wy} C{wx - 24},{wy + 20} {hx - 34},{hy - 6} {hx - 30},{hy + 14} '
        f'C{hx},{hy + 26} {hx + 30},{hy + 18} {hx + 34},{hy} C{wx + 24},{wy + 16} {wx + 20},{wy} {wx + 20},{wy} Z" fill="{skin}"/>')
    # three fingers curled over the board edge
    for k, off in enumerate((-22, -4, 14)):
        bx = hx + off * -side
        finger(s, bx, hy + 10, bx - side * 6, hy + 52 + (k == 1) * 6, 5.5, skin)
    # thumb and index pinch a die above the hand
    dx_, dy_ = hx + side * 28, hy - 92
    die(s, dx_, dy_, 54, -10 * side, front=6 if side > 0 else 5, top=3 if side > 0 else 2)
    finger(s, hx + side * 22, hy - 6, dx_ - side * 30, dy_ + 20, 6, skin)   # index, along the near side of the die
    finger(s, hx + side * 40, hy + 2, dx_ + side * 34, dy_ + 26, 6.5, skin)  # thumb, the far side
    # candle light on the knuckles
    s.a(f'<ellipse cx="{hx}" cy="{hy + 14}" rx="34" ry="14" fill="#ff7a3a" opacity="0.18" {s.blur(8)}/>')


def candle(s, x, y):
    s.a(f'<ellipse cx="{x}" cy="{y - 40}" rx="140" ry="120" fill="#ff6a1a" opacity="0.16" {s.blur(40)}/>')
    s.a(f'<rect x="{x - 9}" y="{y - 36}" width="18" height="40" rx="3" fill="{s.grad("linear", [(0, "#cdbf9c", 1), (1, "#6a5c44", 1)], x1="0", y1="0", x2="1", y2="0")}"/>')
    s.a(f'<path d="M{x - 9},{y - 34} q4,8 2,16 q4,-6 7,-14" fill="#e8dcc0" opacity="0.8"/>')  # wax drip
    s.a(f'<path d="M{x},{y - 70} C{x + 7},{y - 56} {x + 6},{y - 44} {x},{y - 40} C{x - 6},{y - 44} {x - 7},{y - 56} {x},{y - 70} Z" fill="#ffd27a"/>')
    s.a(f'<path d="M{x},{y - 60} C{x + 3},{y - 52} {x + 3},{y - 46} {x},{y - 43} C{x - 3},{y - 46} {x - 3},{y - 52} {x},{y - 60} Z" fill="#fffbe6"/>')
    s.a(f'<circle cx="{x}" cy="{y - 54}" r="22" fill="#ffb347" opacity="0.45" {s.blur(10)}/>')


def board(s):
    tl, tr, br, bl = (318, 604), (682, 604), (800, 760), (200, 760)

    def m(u, v):
        x = (1 - v) * (tl[0] + (tr[0] - tl[0]) * u) + v * (bl[0] + (br[0] - bl[0]) * u)
        y = (1 - v) * (tl[1] + (tr[1] - tl[1]) * u) + v * (bl[1] + (br[1] - bl[1]) * u)
        return x, y

    def quad(u0, v0, u1, v1, fill):
        pts = [m(u0, v0), m(u1, v0), m(u1, v1), m(u0, v1)]
        return f'<polygon points="{" ".join(f"{x:.1f},{y:.1f}" for x, y in pts)}" fill="{fill}"/>'

    s.a(quad(-0.04, -0.07, 1.04, 1.1, s.grad("linear", [(0, "#2e160b", 1), (1, "#0e0603", 1)], x1="0", y1="0", x2="0", y2="1")))
    s.a(quad(0, 0, 1, 1.05, s.grad("linear", [(0, "#6e5a3e", 1), (1, "#2e2416", 1)], x1="0", y1="0", x2="0", y2="1")))
    s.a(quad(0.48, 0, 0.52, 1.05, "#1a0c05"))
    tris = ""
    for half in (0, 1):
        for k in range(6):
            u0 = half * 0.52 + k * 0.08
            u1 = u0 + 0.08
            col = "#4a0c0a" if (k + half) % 2 == 0 else "#140a06"
            for top in (True, False):
                vb, vt = (0.0, 0.42) if top else (1.05, 0.63)
                a, b, c = m(u0, vb), m(u1, vb), m((u0 + u1) / 2, vt)
                tris += f'<polygon points="{a[0]:.1f},{a[1]:.1f} {b[0]:.1f},{b[1]:.1f} {c[0]:.1f},{c[1]:.1f}" fill="{col}"/>'
    s.a(tris)
    for u, v, light in [(0.04, 0.08, True), (0.04, 0.17, True), (0.6, 0.08, True), (0.9, 0.95, False),
                        (0.9, 0.83, False), (0.36, 0.95, False), (0.68, 0.95, True), (0.68, 0.9, False)]:
        x, y = m(u + 0.04, v)
        sc = 0.75 + 0.35 * v
        fill, rim = ("#cbbd9c", "#5a503e") if light else ("#2a0606", "#000")
        s.a(f'<ellipse cx="{x:.1f}" cy="{y + 4:.1f}" rx="{20 * sc:.1f}" ry="{9 * sc:.1f}" fill="#000" opacity="0.5"/>'
            f'<ellipse cx="{x:.1f}" cy="{y:.1f}" rx="{20 * sc:.1f}" ry="{9 * sc:.1f}" fill="{fill}" stroke="{rim}" stroke-width="2"/>')
    # warm light pooled on the board
    s.a(f'<ellipse cx="500" cy="690" rx="320" ry="90" fill="#ff7a2a" opacity="0.14" {s.blur(30)}/>')


def finish(s):
    rnd = random.Random(5)
    dots = "".join(f'<circle cx="{rnd.uniform(0, W):.0f}" cy="{rnd.uniform(200, H):.0f}" r="{rnd.uniform(0.8, 2.2):.1f}" '
                   f'fill="{rnd.choice(["#ff7a2a", "#ff4a1a", "#ffb347"])}" opacity="{rnd.uniform(0.25, 0.75):.2f}"/>' for _ in range(40))
    s.a(f'<g {s.blur(0.7)}>{dots}</g>')
    # smoke wisps in front of the cloak
    for k in range(5):
        y = 470 + k * 50
        s.a(f'<path d="M{80 + k * 40},{y} C{300},{y - 40} {700},{y + 40} {920 - k * 30},{y - 10}" stroke="#3a2a28" stroke-width="{26 - k * 3}" '
            f'fill="none" opacity="0.10" {s.blur(14)}/>')
    s.a(f'<rect width="{W}" height="{H}" {s.noise("0.9", 2, "0.9", "1 1 1")} opacity="0.06"/>')  # film grain
    s.a(f'<rect width="{W}" height="{H}" fill="{s.grad("radial", [(0.5, "#000", 0), (1, "#000", 0.9)], cx="0.5", cy="0.55", r="0.75")}"/>')


def scene():
    s = S()
    background(s)
    horns(s)
    cloak(s)
    face(s)
    board(s)
    candle(s, 408, 602)
    candle(s, 592, 602)
    for side in (-1, 1):
        arm_and_hand(s, side)
    finish(s)
    return s.render()


def render(svg_text, out, width):
    with tempfile.TemporaryDirectory() as tmp:
        src = pathlib.Path(tmp) / "in.svg"
        src.write_text(svg_text)
        fmt = "webp({quality:88})" if str(out).endswith(".webp") else "png()"
        js = (f"const sharp=require('sharp');(async()=>{{await sharp(process.argv[1],{{density:216}})"
              f".resize({width}).{fmt}.toFile(process.argv[2]);}})();")
        subprocess.run(["node", "-e", js, str(src), str(out)], check=True)


def main():
    out = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "assets/menu/demon_scene.webp")
    out.parent.mkdir(parents=True, exist_ok=True)
    render(scene(), out, 1500)
    print("wrote", out)


if __name__ == "__main__":
    main()
