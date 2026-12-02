#!/usr/bin/env python3
"""Board background images from the owner's Gemini pictures (Damascene tawla, demon board).

    python3 tool/make_board.py        # writes assets/boards/{shami,shaitan}_{wide,tall}.webp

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


BAND_LEVEL = 58  # common median brightness of the frame pieces (the source's left band sits in candlelight)


def level(im, target=BAND_LEVEL):
    """Flatten the lighting of a frame piece and bring it to a common brightness."""
    f = flat(im, sigma=25, strength=0.7)
    a = np.asarray(f).astype(np.float32)
    return Image.fromarray(np.clip(a * target / max(1.0, float(np.median(a.mean(2)))), 0, 255).astype(np.uint8))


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


def shami(src):
    """Damascene board: pieces of tool/boards/shami_src.jpg (1376 x 768)."""
    side = level(src.crop((138, 130, 190, 630)))  # left band, no corners
    # the right box's bands are the cleanest (the left top band is washed out by the candle);
    # mirrored for the left half, which also makes the frame symmetric; stop before the tray wall
    top_r, bot_r = level(src.crop((752, 12, 1160, 59))), level(src.crop((752, 705, 1160, 752)))
    field, fields = field_image(src)  # one clean, correctly alternating field for both halves
    return dict(
        side=side, top_r=top_r, bot_r=bot_r, field_l=field, field_r=field,
        bar=src.crop((636, 12, 738, 752)), wall=src.crop((1144, 80, 1178, 690)),
        strip=fields.crop((10, 272, 400, 340)), divider=flat(src.crop((1178, 364, 1288, 404)), 20, 0.8),
        # one soft candle light over the whole board (top left), like the source
        light=lambda xx, yy, W, H: 1.12 - 0.32 * np.clip(np.hypot((xx - W * 0.1) / W, (yy - H * 0.05) / H), 0, 1.2))


SHAITAN_TIPS = (78, 163, 250, 335, 422, 509, 653, 738, 825, 911, 997, 1083)  # triangle centres (source x)


def shaitan_bands(src):
    """Only the bottom triangles of the demon source have the mosaic band across them: copy each
    band, flipped, to the same distance from the base in the triangle above (bases at y 40 / 775)."""
    out = src.copy()
    for cx in SHAITAN_TIPS:
        # the top triangles are a little wider at that height (~29 px inside vs ~25 below)
        band = src.crop((cx - 12, 601, cx + 12, 636)).transpose(Image.FLIP_TOP_BOTTOM).resize((28, 35), Image.LANCZOS)
        out.paste(band, (cx - 14, 40 + 775 - 636))
    return out


def shaitan(src):
    """Demon board: pieces of tool/boards/shaitan_src.jpg (1312 x 810). Its triangles already
    alternate correctly, so both fields are used as they are. The top band is cut off by the
    picture's edge and the sides are smoky, so the frame is made of the clean rune strip of the
    centre divider."""
    src = shaitan_bands(src)
    # the strip's colour drifts along its length (charred grey at the top, candle-lit below):
    # one even segment, repeated mirrored (no seams), so every side of the frame matches
    seg = level(src.crop((553, 380, 612, 620)), target=46)
    side = Image.new("RGB", (seg.width, seg.height * 4))
    for k in range(4):
        side.paste(seg if k % 2 == 0 else seg.transpose(Image.FLIP_TOP_BOTTOM), (0, k * seg.height))
    top_r = side.rotate(90, expand=True)
    return dict(
        side=side, top_r=top_r, bot_r=top_r.transpose(Image.FLIP_TOP_BOTTOM),
        field_l=flat(src.crop((35, 35, 552, 775)), 45, 0.8), field_r=flat(src.crop((610, 35, 1126, 775)), 45, 0.8),
        bar=src.crop((548, 35, 614, 775)), wall=src.crop((1126, 40, 1160, 770)),
        strip=flat(src.crop((45, 352, 545, 450)), 45, 0.8), divider=flat(src.crop((1165, 385, 1290, 425)), 20, 0.8),
        # a dim glow from below, like embers under the board
        light=lambda xx, yy, W, H: 0.9 + 0.28 * (yy / H) - 0.18 * np.clip(np.hypot((xx - W / 2) / W, (yy - H / 2) / H) - 0.35, 0, 1))


def build(W, H, out, src_path, pieces):
    src = Image.open(src_path).convert("RGB")
    p = pieces(src)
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

    # frame: straight band pieces at one brightness, joined with 45-degree mitres like a real frame
    m = R(margin)
    side, top_r, bot_r = p["side"], p["top_r"], p["bot_r"]
    top_l, bot_l = top_r.transpose(Image.FLIP_LEFT_RIGHT), bot_r.transpose(Image.FLIP_LEFT_RIGHT)
    put(side, (0, 0, margin, H))
    put(side.transpose(Image.FLIP_LEFT_RIGHT), (W - margin, 0, W, H))
    mid = (bx0 + bx1) / 2
    put(top_l, (margin, 0, mid, margin))
    put(top_r, (mid, 0, W - margin, margin))
    put(bot_l, (margin, H - margin, mid, H))
    put(bot_r, (mid, H - margin, W - margin, H))
    yy, xx = np.mgrid[0:m, 0:m]
    for (cx, cy), band, flip_x in (((0, 0), top_l, False), ((W - m, 0), top_r, True),
                                    ((0, H - m), bot_l, False), ((W - m, H - m), bot_r, True)):
        # the corner square: the horizontal band on the side of the diagonal away from the vertical band
        piece = band.crop((0, 0, max(1, band.height), band.height)) if not flip_x else \
            band.crop((band.width - band.height, 0, band.width, band.height))
        piece = piece.resize((m, m), Image.LANCZOS)
        a = xx if not flip_x else (m - 1 - xx)
        b = yy if cy == 0 else (m - 1 - yy)
        canvas.paste(piece, (cx, cy), Image.fromarray(((a >= b) * 255).astype(np.uint8)))
    put(p["field_l"], (lx0, margin, lx1, H - margin))
    put(p["field_r"], (rx0, margin, rx1, H - margin))
    put(p["bar"], (bx0, 0, bx1, H))                      # centre divider
    put(p["wall"], (rx1, margin, tx0, H - margin))       # wall between field and tray
    # tray: recessed wood (the middle strip's grain turned upright) with the source's tray divider
    th, tw = R(H - margin) - R(margin), R(tx1) - R(tx0)
    wood = p["strip"].rotate(90, expand=True).resize((tw, th), Image.LANCZOS)
    wa = np.asarray(wood).astype(np.float32) * 0.62
    ty = np.arange(th, dtype=np.float32)[:, None]
    tx = np.arange(tw, dtype=np.float32)[None, :]
    edge = np.minimum(np.minimum(tx, tw - 1 - tx), np.minimum(ty, th - 1 - ty))
    wa *= (0.55 + 0.45 * np.clip(edge / (tw * 0.18), 0, 1))[..., None]  # inner shadow
    wood = Image.fromarray(np.clip(wa, 0, 255).astype(np.uint8))
    div = p["divider"]
    bh = R(tw * div.height / div.width)
    wood.paste(div.resize((tw, bh), Image.LANCZOS), (0, th // 2 - bh // 2))
    canvas.paste(wood, (R(tx0), R(margin)))
    gy, gx = np.mgrid[0:H, 0:W].astype(np.float32)
    a = np.asarray(canvas).astype(np.float32) * p["light"](gx, gy, W, H)[..., None]
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(out, quality=88)
    print("wrote", out.relative_to(ROOT), W, "x", H)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    boards = ROOT / "tool" / "boards"
    for name, pieces in (("shami", shami), ("shaitan", shaitan)):
        build(1620, 1000, OUT / f"{name}_wide.webp", boards / f"{name}_src.jpg", pieces)
        build(1330, 1000, OUT / f"{name}_tall.webp", boards / f"{name}_src.jpg", pieces)
