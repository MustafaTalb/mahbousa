#!/usr/bin/env python3
"""App launcher icon (original art): the hooded demon from the title screen, grinning,
lit from below, with a die. Same drawing as the menu (tool/demon_art.py).

Writes Android launcher icons (legacy + adaptive + Android 13 monochrome) into
android_overlay/app/src/main/res/, which CI copies over the generated android/.

    python3 tool/make_icon.py            # needs node + sharp (npm i sharp)
"""

import pathlib
import random
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from demon_art import CLOAK, HOOD_HOLE, S, head, render  # noqa: E402
from make_menu_scene import die  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parent.parent
RES = ROOT / "android_overlay" / "app" / "src" / "main" / "res"
DENSITIES = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}

# The adaptive canvas is 108 units with a safe circle of r=33 at the centre. In scene
# units this view puts the hood opening inside that circle.
CX, CY, SIZE = 500, 330, 560
VIEW = f"{CX - SIZE / 2} {CY - SIZE / 2} {SIZE} {SIZE}"
# Legacy icons show only the middle 72/108 of the canvas.
LSIZE = SIZE * 72 / 108
LVIEW = f"{CX - LSIZE / 2} {CY - LSIZE / 2} {LSIZE} {LSIZE}"


def paint_background(s):
    x0, y0 = CX - SIZE / 2, CY - SIZE / 2
    s.a(f'<rect x="{x0}" y="{y0}" width="{SIZE}" height="{SIZE}" '
        f'fill="{s.grad("radial", [(0, "#3a0c08", 1), (0.55, "#120405", 1), (1, "#000", 1)], cx="0.5", cy="0.72", r="0.75")}"/>')
    rnd = random.Random(9)
    s.a("".join(f'<circle cx="{rnd.uniform(x0, x0 + SIZE):.0f}" cy="{rnd.uniform(y0 + SIZE * 0.45, y0 + SIZE):.0f}" '
                f'r="{rnd.uniform(1.5, 4):.1f}" fill="#ff7a2a" opacity="{rnd.uniform(0.3, 0.7):.2f}"/>' for _ in range(18)))


def paint_foreground(s):
    s.a(f'<ellipse cx="500" cy="330" rx="200" ry="230" fill="#c41a00" opacity="0.18" {s.blur(40)}/>')
    head(s, "shaitan", "laugh")
    # brighter than the menu: the icon must read at 48 px
    s.a(f'<ellipse cx="500" cy="400" rx="120" ry="90" fill="#ff8a4a" opacity="0.22" {s.blur(26)}/>')
    for side in (-1, 1):
        s.a(f'<circle cx="{500 + side * 46}" cy="301" r="22" fill="#ff5a00" opacity="0.45" {s.blur(9)}/>')
    die(s, 566, 458, 64, -14, front=5, top=3)


def background() -> str:
    s = S()
    paint_background(s)
    return s.render(VIEW, 432, 432)


def foreground() -> str:
    s = S()
    paint_foreground(s)
    return s.render(VIEW, 432, 432)


def monochrome() -> str:
    """Android 13 themed icon: one colour (the system tints it). Hood, eyes, grin."""
    s = S()
    s.a(f'<path d="{CLOAK} {HOOD_HOLE}" fill-rule="evenodd" fill="#fff"/>')
    for side in (-1, 1):
        cx = 500 + side * 44
        s.a(f'<ellipse cx="{cx}" cy="301" rx="15" ry="8" transform="rotate({-side * 14} {cx} 301)" fill="#fff"/>')
    s.a('<path d="M421,360 Q500,386 579,360 Q500,476 421,360 Z" fill="#fff"/>')
    teeth = "".join(f'<path d="M{x - 6},{366 + abs(x - 500) * 0.12:.0f} L{x},{392 - abs(x - 500) * 0.18:.0f} L{x + 6},{366 + abs(x - 500) * 0.12:.0f} Z"/>'
                    for x in range(440, 561, 15))
    s.a(f'<g fill="#000">{teeth}</g>')
    return s.render(VIEW, 432, 432)


def legacy() -> str:
    """Pre-Android-8 icon: rounded square of the full art, zoomed to the visible area."""
    s = S()
    x0, y0 = CX - LSIZE / 2, CY - LSIZE / 2
    r = LSIZE * 0.2
    clip = s.clip(f"M{x0 + r},{y0} H{x0 + LSIZE - r} Q{x0 + LSIZE},{y0} {x0 + LSIZE},{y0 + r} "
                  f"V{y0 + LSIZE - r} Q{x0 + LSIZE},{y0 + LSIZE} {x0 + LSIZE - r},{y0 + LSIZE} "
                  f"H{x0 + r} Q{x0},{y0 + LSIZE} {x0},{y0 + LSIZE - r} V{y0 + r} Q{x0},{y0} {x0 + r},{y0} Z")
    inner = S()
    paint_background(inner)
    paint_foreground(inner)
    s.defs += inner.defs
    s.a(f'<g {clip}>{"".join(inner.body)}</g>')
    return s.render(LVIEW, 432, 432)


def main() -> None:
    jobs = []
    for name, k in DENSITIES.items():
        d = RES / f"mipmap-{name}"
        d.mkdir(parents=True, exist_ok=True)
        jobs.append((background(), d / "ic_launcher_background.png", round(108 * k)))
        jobs.append((foreground(), d / "ic_launcher_foreground.png", round(108 * k)))
        jobs.append((monochrome(), d / "ic_launcher_monochrome.png", round(108 * k)))
        jobs.append((legacy(), d / "ic_launcher.png", round(48 * k)))
    for text, out, px in jobs:
        render(text, out.with_suffix(".png"), px)

    anydpi = RES / "mipmap-anydpi-v26"
    anydpi.mkdir(parents=True, exist_ok=True)
    (anydpi / "ic_launcher.xml").write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@mipmap/ic_launcher_background"/>\n'
        '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n'
        '    <monochrome android:drawable="@mipmap/ic_launcher_monochrome"/>\n'
        "</adaptive-icon>\n"
    )
    print(f"wrote {len(jobs)} PNGs + adaptive icon xml to {RES}")


if __name__ == "__main__":
    main()
