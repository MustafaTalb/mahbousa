#!/usr/bin/env python3
"""In-game demon avatars in the dark style of the menu scene.

    python3 tool/make_demons.py [out_dir]      # default assets/avatars; needs node + sharp

Writes {imp,marid,shaitan}_{neutral,happy,laugh,shocked,angry,sad}.webp at 320 px,
the names the game already loads (characters/avatar.dart).
"""
import pathlib
import random
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from demon_art import KINDS, MOODS, S, head, render  # noqa: E402

# square crop in scene units: x, y, size
CROP = {"imp": (300, 110, 400), "marid": (280, 100, 440), "shaitan": (320, 140, 360)}
GLOW = {"imp": "#ff8a00", "marid": "#ff4a00", "shaitan": "#c41a00"}


def portrait(kind, mood):
    x, y, size = CROP[kind]
    s = S()
    s.a(f'<rect x="{x}" y="{y}" width="{size}" height="{size}" '
        f'fill="{s.grad("radial", [(0, "#24090a", 1), (0.7, "#070202", 1), (1, "#000", 1)], cx="0.5", cy="0.85", r="0.8")}"/>')
    s.a(f'<ellipse cx="500" cy="{y + size}" rx="{size * 0.5:.0f}" ry="{size * 0.3:.0f}" fill="{GLOW[kind]}" opacity="0.22" {s.blur(30)}/>')
    rnd = random.Random(sum(map(ord, kind)))
    s.a("".join(f'<circle cx="{rnd.uniform(x, x + size):.0f}" cy="{rnd.uniform(y + size * 0.4, y + size):.0f}" '
                f'r="{rnd.uniform(0.8, 2):.1f}" fill="#ff7a2a" opacity="{rnd.uniform(0.3, 0.7):.2f}"/>' for _ in range(14)))
    # warm back-light so the silhouette reads at small sizes
    s.a(f'<ellipse cx="500" cy="300" rx="190" ry="220" fill="{GLOW[kind]}" opacity="0.16" {s.blur(40)}/>')
    head(s, kind, mood)
    # lift the lit lower face a little for small avatars
    s.a(f'<ellipse cx="500" cy="400" rx="120" ry="90" fill="#ff8a4a" opacity="0.10" {s.blur(30)}/>')
    s.a(f'<rect x="{x}" y="{y}" width="{size}" height="{size}" '
        f'fill="{s.grad("radial", [(0.55, "#000", 0), (1, "#000", 0.7)], cx="0.5", cy="0.5", r="0.72")}"/>')
    return s.render(f"{x} {y} {size} {size}", 400, 400)


def main():
    out = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "assets/avatars")
    out.mkdir(parents=True, exist_ok=True)
    for kind in KINDS:
        for mood in MOODS:
            render(portrait(kind, mood), out / f"{kind}_{mood}.webp", 320)
    print("wrote", len(KINDS) * len(MOODS), "avatars to", out)


if __name__ == "__main__":
    main()
