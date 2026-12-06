#!/usr/bin/env python3
"""App launcher icon: a skeletal hand rising from smoke, gripping a tawla checker.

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
# circle is r=33. The hand and checker span ~(320..720, 104..850) in the source; the point
# SRC_CENTER goes to (512, CENTER_Y) scaled by SCALE, so the checker's top stays inside a
# circle mask and the smoke covers the bottom.
W = 1024
SCALE = 0.74
CENTER_Y = 530
SRC_CENTER = (520, 470)
CHECKER = ((556, 236), 130)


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
    m = ramp(xx) * ramp(n - 1 - xx) * ramp(yy) * np.clip((n - 1 - yy) / 120.0, 0, 1)
    mask = Image.fromarray((m * 255).astype(np.uint8))

    s = round(n * SCALE)
    canvas = Image.new("RGB", (W, W), pad)
    x0 = round(512 - SRC_CENTER[0] * SCALE)
    y0 = round(CENTER_Y - SRC_CENTER[1] * SCALE)
    canvas.paste(src.resize((s, s), Image.LANCZOS), (x0, y0), mask.resize((s, s), Image.LANCZOS))
    return canvas


def monochrome(px: int) -> Image.Image:
    """Android 13 themed icon: white on transparent (the system tints it).
    The silhouette of the hand and checker, cut from the art (everything that is not dark
    or red), cleaned and laid out like the colour icon."""
    src = Image.open(SRC).convert("RGB")
    a = np.asarray(src).astype(np.float32)
    lum = a.mean(axis=2)
    m = ((a[..., 1] > 60) & (lum > 65)).astype(np.uint8) * 255
    sil = Image.fromarray(m).filter(ImageFilter.MedianFilter(9))
    sil = sil.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.MinFilter(7))  # close gaps
    sil = sil.filter(ImageFilter.GaussianBlur(3)).point(lambda v: 255 if v > 120 else 0)
    # the checker as a clean disc with a carved ring (CHECKER = centre and radius in the source)
    d = ImageDraw.Draw(sil)
    (cx, cy), r = CHECKER
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=255)
    d.ellipse([cx - r * 0.78, cy - r * 0.78, cx + r * 0.78, cy + r * 0.78], fill=0)
    d.ellipse([cx - r * 0.66, cy - r * 0.66, cx + r * 0.66, cy + r * 0.66], fill=255)
    canvas = Image.new("L", (W, W), 0)
    s = round(src.width * SCALE)
    canvas.paste(sil.resize((s, s), Image.LANCZOS),
                 (round(512 - SRC_CENTER[0] * SCALE), round(CENTER_Y - SRC_CENTER[1] * SCALE)))
    # keep it inside the safe circle (r = 33 of 108)
    keep = Image.new("L", (W, W), 0)
    r = W * 33 / 108
    ImageDraw.Draw(keep).ellipse([512 - r, 512 - r, 512 + r, 512 + r], fill=255)
    canvas = Image.fromarray(np.minimum(np.asarray(canvas), np.asarray(keep)))
    out = Image.new("RGBA", (px, px), (255, 255, 255, 0))
    out.putalpha(canvas.resize((px, px), Image.LANCZOS))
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
