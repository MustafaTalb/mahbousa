#!/usr/bin/env python3
"""Board background image from a Gemini concept picture (Damascene mosaic tawla).

    python3 tool/make_board.py        # writes assets/boards/shami_wide.webp and shami_tall.webp

The source (tool/boards/shami_src.jpg, made by the owner with Gemini) is a photo-like board
whose layout does not match the game and whose triangles do not alternate properly. Its
pieces (frame bands, centre divider, one clean light and one clean dark triangle, the tray
divider) are cut out, their lighting is evened out, and they are laid out on exactly the
geometry of lib/ui/features/game/widgets/board/board_geometry.dart, so checkers and taps
line up. Two aspect ratios: wide (phones, board ~1.62) and tall (tablets, ~1.33); the game
picks the closer one and stretches the small remainder.
Crop coordinates are in source pixels (1376 x 768).
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "tool" / "boards" / "shami_src.jpg"
OUT = ROOT / "assets" / "boards"


def R(v):
    return int(round(v))


def flat(im, sigma=60, strength=0.85):
    """Even out large-scale lighting but keep the texture, so pieces from dark and bright parts match."""
    a = np.asarray(im).astype(np.float32)
    lum = a.mean(2)
    blur = np.asarray(Image.fromarray(lum.astype(np.uint8)).filter(ImageFilter.GaussianBlur(sigma)))
    gain = np.clip((np.median(lum) / (blur.astype(np.float32) + 1)) ** strength, 0.5, 3.0)
    return Image.fromarray(np.clip(a * gain[..., None], 0, 255).astype(np.uint8))


def maple_fill(c):
    """The source's light triangle is maple only above its mosaic band: fill the part below too."""
    a = np.asarray(c).astype(np.float32)
    h, w = a.shape[:2]
    # interior under the band, measured on the 68 x 262 source column: band ends at y 142,
    # inner outline 26..44 there, inner tip at (34, 200)
    sx, sy, ty, cx, hw0 = w / 68, 143, 200, 34, 8.2
    mask = np.zeros((h, w), bool)
    for y in range(sy, ty):
        hw = hw0 * (ty - y) / (ty - sy) * sx
        mask[y, max(0, int(cx * sx - hw)):int(cx * sx + hw) + 1] = True
    maple = a[int(h * 0.14):int(h * 0.38), :]
    ys, xs = np.nonzero(mask)
    a[ys, xs] = maple[(ys - sy) % maple.shape[0], np.clip(xs, int(w * 0.3), int(w * 0.7))]
    m = a.mean(2) > 120  # warm and lift the maple a little so light and dark read clearly
    a[m] = np.clip(a[m] * np.array([1.12, 1.06, 0.95]), 0, 255)
    return Image.fromarray(a.astype(np.uint8))


def field_image(src):
    """One field (6 columns): a clean light and a clean dark column of the top row, alternating.
    The bottom row is the same columns flipped, starting with the other colour, so every point is
    the opposite of its neighbour and of the point facing it."""
    fields = flat(src.crop((221, 80, 631, 692)), sigma=45, strength=1.0)  # left field, 410 x 612
    field = fields.copy()
    cw, top = 410 / 6, 262  # triangles end (with their tips) at ~250
    col = lambda i: fields.crop((R(i * cw), 0, R((i + 1) * cw), top))  # noqa: E731
    light, dark = maple_fill(col(3)), col(2)
    for i in range(6):
        x0, x1 = R(i * cw), R((i + 1) * cw)
        upper = (dark if i % 2 == 0 else light).resize((x1 - x0, top), Image.LANCZOS)
        lower = (light if i % 2 == 0 else dark).resize((x1 - x0, top), Image.LANCZOS)
        field.paste(upper, (x0, 0))
        field.paste(lower.transpose(Image.FLIP_TOP_BOTTOM), (x0, 612 - top))
    return field, fields


def build(W, H, out):
    src = Image.open(SRC).convert("RGB")
    # same formulas as BoardGeometry
    margin, tray_w, bar_w = H * 0.045, W * 0.085, W * 0.045
    col_w = (W - margin * 3 - bar_w - tray_w) / 12
    lx0, lx1 = margin, margin + 6 * col_w
    bx0, bx1 = lx1, lx1 + bar_w
    rx0, rx1 = bx1, bx1 + 6 * col_w
    tx0, tx1 = W - margin - tray_w, W - margin
    canvas = Image.new("RGB", (W, H))

    def put(piece, dst):
        size = (max(1, R(dst[2]) - R(dst[0])), max(1, R(dst[3]) - R(dst[1])))
        canvas.paste(piece.resize(size, Image.LANCZOS), (R(dst[0]), R(dst[1])))

    # frame: side bands, then top/bottom (left and right half apart: the source is a folding board)
    band = src.crop((138, 12, 190, 752))
    put(band, (0, 0, margin, H))
    put(band.transpose(Image.FLIP_LEFT_RIGHT), (tx1, 0, W, H))
    mid = (bx0 + bx1) / 2
    put(src.crop((138, 12, 682, 64)), (0, 0, mid, margin))
    put(src.crop((698, 12, 1312, 64)), (mid, 0, W, margin))
    put(src.crop((138, 700, 682, 752)), (0, H - margin, mid, H))
    put(src.crop((698, 700, 1312, 752)), (mid, H - margin, W, H))
    # both fields use the same (clear) pattern; it continues correctly across the bar
    field, fields = field_image(src)
    put(field, (lx0, margin, lx1, H - margin))
    put(field, (rx0, margin, rx1, H - margin))
    put(src.crop((636, 12, 738, 752)), (bx0, 0, bx1, H))            # centre divider (bar)
    put(src.crop((1144, 60, 1178, 700)), (rx1, margin, tx0, H - margin))  # wall between field and tray
    # tray: recessed wood (the middle strip's grain turned upright) with the source's mosaic divider
    th, tw = R(H - margin) - R(margin), R(tx1) - R(tx0)
    wood = fields.crop((10, 272, 400, 340)).rotate(90, expand=True).resize((tw, th), Image.LANCZOS)
    wa = np.asarray(wood).astype(np.float32) * 0.62
    yy = np.arange(th, dtype=np.float32)[:, None]
    xx = np.arange(tw, dtype=np.float32)[None, :]
    edge = np.minimum(np.minimum(xx, tw - 1 - xx), np.minimum(yy, th - 1 - yy))
    wa *= (0.55 + 0.45 * np.clip(edge / (tw * 0.18), 0, 1))[..., None]  # inner shadow
    wood = Image.fromarray(np.clip(wa, 0, 255).astype(np.uint8))
    divider = flat(src.crop((1178, 364, 1288, 404)), sigma=20, strength=0.8)
    bh = R(tw * 40 / 110)
    wood.paste(divider.resize((tw, bh), Image.LANCZOS), (0, th // 2 - bh // 2))
    canvas.paste(wood, (R(tx0), R(margin)))
    # one soft candle light over the whole board (top left), like the source
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    light = 1.12 - 0.32 * np.clip(np.hypot((xx - W * 0.1) / W, (yy - H * 0.05) / H), 0, 1.2)
    a = np.asarray(canvas).astype(np.float32) * light[..., None]
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(out, quality=88)
    print("wrote", out.relative_to(ROOT), W, "x", H)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    build(1620, 1000, OUT / "shami_wide.webp")
    build(1330, 1000, OUT / "shami_tall.webp")
