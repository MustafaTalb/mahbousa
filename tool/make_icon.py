#!/usr/bin/env python3
"""App launcher icon: the closed tawla in chains with a padlock, lit by a candle.

Source: the owner's Gemini picture tool/icon/icon_src.jpg (1024x1024). Writes Android
launcher icons (legacy + adaptive + Android 13 monochrome) into
android_overlay/app/src/main/res/, which CI copies over the generated android/.

    python3 tool/make_icon.py [--preview out.png]     # Pillow + numpy only
"""

import pathlib
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC = ROOT / "tool" / "icon" / "icon_src.jpg"
RES = ROOT / "android_overlay" / "app" / "src" / "main" / "res"
DENSITIES = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}

# Adaptive canvas = 108 units; launchers show at most the middle 72 (mask), the safe
# circle is r=33. The board (with chains) spans ~210..815 in the source, centred near
# (512, 510); scaled by SCALE and centred at (512, BOARD_Y) its corners stay inside the
# mask and the candle flame below it is still visible.
W = 1024
SCALE = 0.70
BOARD_Y = 476
SRC_CENTER = (512, 510)


def full_art() -> Image.Image:
    """The art on the whole 108-unit canvas (1024 px), edges faded into the dark."""
    src = Image.open(SRC).convert("RGB")
    a = np.asarray(src).astype(np.float32)
    edge = np.concatenate([a[:8].reshape(-1, 3), a[:, :8].reshape(-1, 3), a[:, -8:].reshape(-1, 3)])
    pad = tuple(int(v) for v in np.median(edge, axis=0))

    # Fade the picture's borders (the flame is cut by the bottom edge) into the pad colour.
    n = src.width
    ramp = lambda d: np.clip(d / 70.0, 0, 1)  # noqa: E731
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    m = ramp(xx) * ramp(n - 1 - xx) * ramp(yy) * np.clip((n - 1 - yy) / 36.0, 0, 1)
    mask = Image.fromarray((m * 255).astype(np.uint8))

    s = round(n * SCALE)
    canvas = Image.new("RGB", (W, W), pad)
    x0 = round(512 - SRC_CENTER[0] * SCALE)
    y0 = round(BOARD_Y - SRC_CENTER[1] * SCALE)
    canvas.paste(src.resize((s, s), Image.LANCZOS), (x0, y0), mask.resize((s, s), Image.LANCZOS))
    return canvas


def monochrome(px: int) -> Image.Image:
    """Android 13 themed icon: white on transparent (the system tints it).
    A square frame, chains crossing it, and the padlock."""
    k = 4  # supersample
    n = px * k
    u = n / 108  # one adaptive unit
    img = Image.new("L", (n, n), 0)
    d = ImageDraw.Draw(img)
    c = 54 * u
    h = 21 * u  # half size of the board: corners stay inside the safe circle
    lw = round(3.2 * u)
    d.rounded_rectangle([c - h, c - h, c + h, c + h], radius=2.5 * u, outline=255, width=lw)
    d.rounded_rectangle([c - h + 5 * u, c - h + 5 * u, c + h - 5 * u, c + h - 5 * u],
                        radius=1.5 * u, outline=255, width=round(1.4 * u))
    # chains: links as short rounded bars along the lines
    for (x1, y1), (x2, y2) in [((c - h - 2 * u, c - h - 2 * u), (c + h + 2 * u, c + h + 2 * u)),
                               ((c + h + 2 * u, c - h - 2 * u), (c - h - 2 * u, c + h + 2 * u)),
                               ((c - h - 3 * u, c), (c + h + 3 * u, c)),
                               ((c, c - h - 3 * u), (c, c + h + 3 * u))]:
        length = ((x2 - x1) ** 2 + (y2 - y1) ** 2) ** 0.5
        ux, uy = (x2 - x1) / length, (y2 - y1) / length
        link, gap, r = 4.4 * u, 1.3 * u, 1.25 * u
        t = 0.0
        while t + link <= length + 0.1:
            ax, ay = x1 + ux * t, y1 + uy * t
            bx, by = ax + ux * link, ay + uy * link
            d.line([ax, ay, bx, by], fill=255, width=round(2 * r))
            for x, y in ((ax, ay), (bx, by)):
                d.ellipse([x - r, y - r, x + r, y + r], fill=255)
            t += link + gap
    # padlock over the crossing
    bw, bh = 15 * u, 12 * u
    d.ellipse([c - 7 * u - u, c - 9 * u, c + 7 * u + u, c + 5 * u], fill=0)
    d.rectangle([c - bw / 2 - u, c - 2 * u - u, c + bw / 2 + u, c - 2 * u + bh + u], fill=0)
    d.arc([c - 5 * u, c - 9 * u, c + 5 * u, c + 3 * u], 180, 360, fill=255, width=round(2.4 * u))
    d.line([c - 5 * u + 1.2 * u, c - 3 * u, c - 5 * u + 1.2 * u, c - 2 * u], fill=255, width=round(2.4 * u))
    d.line([c + 5 * u - 1.2 * u, c - 3 * u, c + 5 * u - 1.2 * u, c - 2 * u], fill=255, width=round(2.4 * u))
    d.rounded_rectangle([c - bw / 2, c - 2 * u, c + bw / 2, c - 2 * u + bh], radius=2 * u, fill=255)
    d.ellipse([c - 1.6 * u, c + 1.5 * u, c + 1.6 * u, c + 4.7 * u], fill=0)
    d.polygon([(c - 0.9 * u, c + 4 * u), (c + 0.9 * u, c + 4 * u), (c + 1.3 * u, c + 7.5 * u),
               (c - 1.3 * u, c + 7.5 * u)], fill=0)
    alpha = img.resize((px, px), Image.LANCZOS)
    out = Image.new("RGBA", (px, px), (255, 255, 255, 0))
    out.putalpha(alpha)
    return out


def legacy(art: Image.Image, px: int) -> Image.Image:
    """Pre-Android-8 icon: the visible middle 72/108 as a rounded square."""
    v = round(W * 72 / 108)
    o = (W - v) // 2
    crop = art.crop((o, o, o + v, o + v)).resize((px * 4, px * 4), Image.LANCZOS)
    mask = Image.new("L", crop.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, crop.width - 1, crop.height - 1],
                                           radius=crop.width * 0.2, fill=255)
    crop = crop.convert("RGBA")
    crop.putalpha(mask)
    return crop.resize((px, px), Image.LANCZOS)


def preview(art: Image.Image, out: pathlib.Path) -> None:
    """How launchers show it: circle, squircle and rounded-square masks, big and small."""
    v = round(W * 72 / 108)
    o = (W - v) // 2
    vis = art.crop((o, o, o + v, o + v))
    tiles = []
    for shape in ("circle", "squircle", "rounded"):
        m = Image.new("L", (v, v), 0)
        dr = ImageDraw.Draw(m)
        if shape == "circle":
            dr.ellipse([0, 0, v - 1, v - 1], fill=255)
        elif shape == "squircle":
            dr.rounded_rectangle([0, 0, v - 1, v - 1], radius=v * 0.36, fill=255)
        else:
            dr.rounded_rectangle([0, 0, v - 1, v - 1], radius=v * 0.18, fill=255)
        t = Image.new("RGB", (v, v), (40, 44, 52))
        t.paste(vis, (0, 0), m)
        tiles.append(t)
    big = 300
    small = [48, 72, 96]
    sheet = Image.new("RGB", (big * 3 + 40 * 4 + 120, big + 60 + 140), (40, 44, 52))
    for i, t in enumerate(tiles):
        sheet.paste(t.resize((big, big), Image.LANCZOS), (40 + i * (big + 40), 30))
    x = 40
    for s in small:
        sheet.paste(tiles[0].resize((s, s), Image.LANCZOS), (x, big + 60))
        x += s + 30
    mono = monochrome(216)
    tint = Image.new("RGB", (216, 216), (200, 220, 255))
    bg = Image.new("RGB", (216, 216), (30, 40, 60))
    bg.paste(tint, (0, 0), mono)
    cm = Image.new("L", (216, 216), 0)
    ImageDraw.Draw(cm).ellipse([36, 36, 180, 180], fill=255)
    sheet.paste(bg.crop((36, 36, 180, 180)), (x + 20, big + 50), cm.crop((36, 36, 180, 180)))
    sheet.save(out)


def main() -> None:
    art = full_art()
    if "--preview" in sys.argv:
        preview(art, pathlib.Path(sys.argv[sys.argv.index("--preview") + 1]))
        return
    n = 0
    clear = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    for name, k in DENSITIES.items():
        d = RES / f"mipmap-{name}"
        d.mkdir(parents=True, exist_ok=True)
        px = round(108 * k)
        art.resize((px, px), Image.LANCZOS).save(d / "ic_launcher_background.png", optimize=True)
        clear.resize((px, px)).save(d / "ic_launcher_foreground.png", optimize=True)
        monochrome(px).save(d / "ic_launcher_monochrome.png", optimize=True)
        legacy(art, round(48 * k)).save(d / "ic_launcher.png", optimize=True)
        n += 4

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
    print(f"wrote {n} PNGs + adaptive icon xml to {RES}")


if __name__ == "__main__":
    main()
