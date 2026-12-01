#!/usr/bin/env python3
"""Main-menu scene (original art): a red demon laughing behind a backgammon board,
a die in each clawed hand. Reuses the demon head from make_avatars.py.

    python3 tool/make_menu_scene.py <out.webp>     # needs node + sharp

The head is rendered as its own transparent image and placed into the scene.
"""
import base64
import math
import pathlib
import random
import subprocess
import sys
import tempfile

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import make_avatars as av  # noqa: E402

W, H = 1000, 760
HEAD = dict(av.CHARS["marid"], skin="#b3201c", eyes="#ffb300", bg="#000000")


def head_svg():
    """The marid-style demon head (bright red, laughing), transparent background."""
    c = HEAD
    demon = 2
    svg = av.Svg()
    av.horns(svg, c, demon)
    av.ears(svg, c, demon)
    av.face(svg, c, demon)
    av.hair_top(svg, c)
    av.beard(svg, c, "laugh", demon)
    av.nose(svg, c, demon)
    av.mouth(svg, c, "laugh", demon)
    for side in (-1, 1):
        av.eye(svg, c, 200 + side * 40, 202, "laugh", side, demon)
    av.brows(svg, c, "laugh", demon)
    return svg.render().replace('viewBox="20 12 360 360"', 'viewBox="-40 -40 480 480"')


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

    def render(self):
        return (f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" '
                f'viewBox="0 0 {W} {H}" width="{W}" height="{H}"><defs>{"".join(self.defs)}</defs>{"".join(self.body)}</svg>')


def background(s):
    s.a(f'<rect width="{W}" height="{H}" fill="{s.grad("radial", [(0, "#3a0d0a", 1), (0.55, "#140405", 1), (1, "#030101", 1)], cx="0.5", cy="0.62", r="0.75")}"/>')
    rnd = random.Random(7)
    # dead trees, far and near
    for layer, (col, op, n) in enumerate([("#1e0a08", 0.9, 7), ("#0b0303", 1, 5)]):
        for k in range(n):
            x = rnd.uniform(0, W)
            base = H
            top = rnd.uniform(60, 260) + layer * 60
            wdt = rnd.uniform(10, 22) + layer * 8
            d = f"M{x - wdt},{base} C{x - wdt * 0.6},{(base + top) / 2} {x - 4},{top + 60} {x},{top} C{x + 4},{top + 60} {x + wdt * 0.6},{(base + top) / 2} {x + wdt},{base} Z"
            branches = ""
            for b in range(4):
                by = top + 40 + b * rnd.uniform(40, 70)
                side = 1 if b % 2 else -1
                bl = rnd.uniform(40, 110)
                branches += f'<path d="M{x},{by} q{side * bl * 0.5},{-bl * 0.4} {side * bl},{-bl * 0.7}" stroke="{col}" stroke-width="{5 - b}" fill="none" stroke-linecap="round"/>'
            s.a(f'<g opacity="{op}"><path d="{d}" fill="{col}"/>{branches}</g>')
    # fog bands
    for k, y in enumerate((470, 560, 650)):
        s.a(f'<ellipse cx="{500 + (k - 1) * 160}" cy="{y}" rx="560" ry="60" fill="#5a1a14" opacity="{0.18 - k * 0.03}" {s.blur(30)}/>')


def cloak_and_torso(s):
    # dark cloak with a high collar framing the head
    cloak = "M120,760 C140,560 230,430 330,395 C380,300 420,250 500,250 C580,250 620,300 670,395 C770,430 860,560 880,760 Z"
    s.a(f'<path d="{cloak}" fill="{s.grad("linear", [(0, "#1c0b0c", 1), (1, "#050203", 1)], x1="0", y1="0", x2="0", y2="1")}"/>')
    s.a(f'<path d="M330,395 C350,330 400,280 430,262 M670,395 C650,330 600,280 570,262" stroke="#7f0d0d" stroke-width="5" fill="none" opacity="0.8"/>')
    # bare red chest
    chest = "M330,420 C380,395 430,388 500,388 C570,388 620,395 670,420 C690,520 680,640 650,760 L350,760 C320,640 310,520 330,420 Z"
    s.a(f'<path d="{chest}" fill="{s.grad("radial", [(0, "#d23a2c", 1), (0.6, "#a21a16", 1), (1, "#5e0a0a", 1)], cx="0.5", cy="0.25", r="0.8")}"/>')
    s.a('<path d="M500,430 L500,560 M420,470 C450,500 480,505 500,500 C520,505 550,500 580,470 '
        'M430,560 C460,575 540,575 570,560" stroke="#4a0606" stroke-width="5" fill="none" opacity="0.55" stroke-linecap="round"/>')
    # neck
    s.a(f'<path d="M448,320 C452,360 440,385 400,410 C450,425 550,425 600,410 C560,385 548,360 552,320 Z" fill="{s.grad("linear", [(0, "#6e0c0c", 1), (0.5, "#a81c18", 1), (1, "#b3201c", 1)], x1="0", y1="0", x2="0", y2="1")}"/>')
    s.a('<path d="M470,340 C475,370 465,395 440,410 M530,340 C525,370 535,395 560,410" stroke="#4a0606" stroke-width="4" fill="none" opacity="0.5"/>')
    s.a(f'<ellipse cx="500" cy="405" rx="90" ry="22" fill="#000" opacity="0.35" {s.blur(10)}/>')


def arm(s, side):
    sx = 500 + side * 175
    shoulder = (sx, 440)
    elbow = (500 + side * 340, 560)
    hand = (500 + side * 285, 650)
    d = f"M{shoulder[0]},{shoulder[1]} Q{elbow[0]},{elbow[1] - 90} {elbow[0]},{elbow[1]} T{hand[0]},{hand[1]}"
    g = s.grad("linear", [(0, "#c42a20", 1), (1, "#6e0c0c", 1)], x1="0", y1="0", x2="0", y2="1")
    s.a(f'<path d="{d}" stroke="#000" stroke-opacity="0.45" stroke-width="96" fill="none" stroke-linecap="round" transform="translate({side * 6},10)" {s.blur(8)}/>')
    s.a(f'<path d="{d}" stroke="{g}" stroke-width="86" fill="none" stroke-linecap="round"/>')
    s.a(f'<path d="{d}" stroke="#ff7b5c" stroke-opacity="0.22" stroke-width="22" fill="none" stroke-linecap="round" transform="translate({-side * 18},-14)" {s.blur(4)}/>')
    # deltoid highlight so the arm reads as attached to the shoulder
    s.a(f'<ellipse cx="{sx + side * 30}" cy="455" rx="70" ry="52" fill="{g}"/>')
    s.a(f'<ellipse cx="{sx + side * 18}" cy="440" rx="40" ry="22" fill="#ff7b5c" opacity="0.18" {s.blur(6)}/>')
    return hand


def die(s, cx, cy, size, rot, faces=(5, 3, 2)):
    """Cube seen from above-front: top face, front face, side face."""
    h = size / 2
    r = math.radians(rot)

    def p(x, y):
        return (cx + x * math.cos(r) - y * math.sin(r), cy + x * math.sin(r) + y * math.cos(r))

    front = [p(-h, -h * 0.2), p(h, -h * 0.2), p(h, h * 1.1), p(-h, h * 1.1)]
    top = [p(-h * 0.7, -h * 0.9), p(h * 1.15, -h * 0.9), p(h, -h * 0.2), p(-h, -h * 0.2)]
    side = [p(h, -h * 0.2), p(h * 1.15, -h * 0.9), p(h * 1.15, h * 0.45), p(h, h * 1.1)]

    def poly(pts, fill):
        return f'<polygon points="{" ".join(f"{x:.1f},{y:.1f}" for x, y in pts)}" fill="{fill}" stroke="#2a0606" stroke-width="2" stroke-linejoin="round"/>'

    s.a(f'<ellipse cx="{cx + 6}" cy="{cy + h * 1.2}" rx="{h * 1.2}" ry="{h * 0.35}" fill="#000" opacity="0.5" {s.blur(5)}/>')
    s.a(poly(top, "#fffaf0") + poly(front, "#efe6d4") + poly(side, "#b9ad96"))

    def pips(quad, n):
        (ax, ay), (bx, by), (_, _), (dx, dy) = quad
        layout = {1: [(0.5, 0.5)], 2: [(0.25, 0.25), (0.75, 0.75)], 3: [(0.22, 0.22), (0.5, 0.5), (0.78, 0.78)],
                  5: [(0.24, 0.24), (0.76, 0.24), (0.5, 0.5), (0.24, 0.76), (0.76, 0.76)]}[n]
        out = ""
        for u, v in layout:
            x = ax + (bx - ax) * u + (dx - ax) * v
            y = ay + (by - ay) * u + (dy - ay) * v
            out += f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{size * 0.07:.1f}" fill="#c4161c"/>'
        return out

    s.a(pips(front, faces[0]) + pips(top, faces[1]))


def hand(s, side, at):
    x, y = at
    skin = s.grad("radial", [(0, "#d33a2c", 1), (1, "#7a0e0e", 1)], cx="0.4", cy="0.3", r="0.8")
    # die held up between the claws
    die(s, x + side * 6, y - 92, 74, -14 * side)
    s.a(f'<ellipse cx="{x}" cy="{y + 6}" rx="62" ry="46" fill="{skin}" stroke="#3a0505" stroke-width="3"/>')
    for k in range(4):
        fx = x - 45 + k * 30
        fy = y - 30 + abs(k - 1.5) * 6
        tip = (fx + side * 4, fy - 46)
        s.a(f'<path d="M{fx - 11},{fy + 10} C{fx - 12},{fy - 20} {tip[0] - 8},{tip[1] + 10} {tip[0]},{tip[1]} '
            f'C{tip[0] + 8},{tip[1] + 10} {fx + 12},{fy - 20} {fx + 11},{fy + 10} Z" fill="{skin}" stroke="#3a0505" stroke-width="3"/>')
        s.a(f'<path d="M{tip[0] - 5},{tip[1] + 6} L{tip[0] + side * 3},{tip[1] - 16} L{tip[0] + 6},{tip[1] + 6} Z" fill="#1a0f0f"/>')
    # thumb
    tx = x - side * 66
    s.a(f'<path d="M{tx},{y + 10} C{tx - side * 22},{y - 10} {tx - side * 14},{y - 44} {tx + side * 4},{y - 50} '
        f'C{tx + side * 16},{y - 34} {tx + side * 18},{y - 6} {tx + side * 20},{y + 12} Z" fill="{skin}" stroke="#3a0505" stroke-width="3"/>')


def board(s):
    # Trapezoid in perspective: top edge narrower.
    tl, tr, br, bl = (318, 600), (682, 600), (790, 760), (210, 760)

    def m(u, v):  # bilinear map of the unit square onto the board
        x = (1 - v) * (tl[0] + (tr[0] - tl[0]) * u) + v * (bl[0] + (br[0] - bl[0]) * u)
        y = (1 - v) * (tl[1] + (tr[1] - tl[1]) * u) + v * (bl[1] + (br[1] - bl[1]) * u)
        return x, y

    def quad(u0, v0, u1, v1, fill, extra=""):
        pts = [m(u0, v0), m(u1, v0), m(u1, v1), m(u0, v1)]
        return f'<polygon points="{" ".join(f"{x:.1f},{y:.1f}" for x, y in pts)}" fill="{fill}" {extra}/>'

    s.a(f'<ellipse cx="500" cy="700" rx="380" ry="120" fill="#ff3d00" opacity="0.18" {s.blur(40)}/>')
    s.a(quad(-0.03, -0.06, 1.03, 1.1, s.grad("linear", [(0, "#4a2414", 1), (1, "#1c0b05", 1)], x1="0", y1="0", x2="0", y2="1")))
    s.a(quad(0.0, 0.0, 1.0, 1.05, s.grad("linear", [(0, "#d8bf8f", 1), (1, "#9c7e4f", 1)], x1="0", y1="0", x2="0", y2="1"), 'stroke="#c9a227" stroke-width="3"'))
    s.a(quad(0.48, 0.0, 0.52, 1.05, "#3a1a0c"))
    # points (triangles) top and bottom rows
    tris = ""
    for half in (0, 1):
        for k in range(6):
            u0 = half * 0.52 + k * 0.08
            u1 = u0 + 0.08
            col = "#8e1512" if (k + half) % 2 == 0 else "#2a1208"
            for top in (True, False):
                v_base, v_tip = (0.0, 0.42) if top else (1.05, 0.63)
                a, b, c = m(u0, v_base), m(u1, v_base), m((u0 + u1) / 2, v_tip)
                tris += f'<polygon points="{a[0]:.1f},{a[1]:.1f} {b[0]:.1f},{b[1]:.1f} {c[0]:.1f},{c[1]:.1f}" fill="{col}"/>'
    s.a(tris)
    # a few checkers (ellipses squashed by perspective)
    for u, v, col in [(0.04, 0.07, "#f3ead8"), (0.04, 0.16, "#f3ead8"), (0.6, 0.07, "#f3ead8"),
                      (0.92, 0.95, "#5a0a0a"), (0.92, 0.82, "#5a0a0a"), (0.36, 0.95, "#5a0a0a"),
                      (0.68, 0.95, "#f3ead8"), (0.68, 0.92, "#5a0a0a")]:
        x, y = m(u + 0.04, v)
        sc = 0.75 + 0.35 * v
        rim = "#9c917a" if col == "#f3ead8" else "#260303"
        s.a(f'<ellipse cx="{x:.1f}" cy="{y + 4:.1f}" rx="{20 * sc:.1f}" ry="{9 * sc:.1f}" fill="#000" opacity="0.4"/>'
            f'<ellipse cx="{x:.1f}" cy="{y:.1f}" rx="{20 * sc:.1f}" ry="{9 * sc:.1f}" fill="{col}" stroke="{rim}" stroke-width="2"/>')
    # under-light from the board onto the demon
    s.a(f'<rect width="{W}" height="{H}" fill="{s.grad("radial", [(0, "#ff5a1f", 0.0), (1, "#000", 0)], cx="0.5", cy="0.85", r="0.5")}"/>')


def embers(s):
    rnd = random.Random(3)
    dots = ""
    for _ in range(60):
        x, y = rnd.uniform(0, W), rnd.uniform(150, H)
        r = rnd.uniform(1, 3)
        dots += f'<circle cx="{x:.0f}" cy="{y:.0f}" r="{r:.1f}" fill="{rnd.choice(["#ff9800", "#ff5722", "#ffeb3b"])}" opacity="{rnd.uniform(0.35, 0.9):.2f}"/>'
    s.a(f'<g {s.blur(0.8)}>{dots}</g>')
    # vignette
    s.a(f'<rect width="{W}" height="{H}" fill="{s.grad("radial", [(0.55, "#000", 0), (1, "#000", 0.85)], cx="0.5", cy="0.5", r="0.72")}"/>')


def scene(head_png_b64):
    s = S()
    background(s)
    cloak_and_torso(s)
    # head: 400x400 art, face centred at (200, 210) -> place at (500, 225)
    # head art is 480 units wide (viewBox -40..440); face centre (200, 210) -> scene (500, 228)
    sc = 0.86
    s.a(f'<image x="{500 - 240 * sc}" y="{228 - 250 * sc}" width="{480 * sc}" height="{480 * sc}" '
        f'href="data:image/png;base64,{head_png_b64}" xlink:href="data:image/png;base64,{head_png_b64}"/>')
    hands = [arm(s, side) for side in (-1, 1)]
    board(s)
    for side, at in zip((-1, 1), hands):
        hand(s, side, at)
    embers(s)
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
    with tempfile.TemporaryDirectory() as tmp:
        head_png = pathlib.Path(tmp) / "head.png"
        render(head_svg(), head_png, 800)
        b64 = base64.b64encode(head_png.read_bytes()).decode()
    render(scene(b64), out, 1500)
    print("wrote", out)


if __name__ == "__main__":
    main()
