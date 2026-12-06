#!/usr/bin/env python3
"""Board background images from the owner's Gemini pictures (Damascene tawla, demon board).

    python3 tool/make_board.py [name ...]   # writes assets/boards/<name>_{wide,tall}.webp (default: all)

Story villains (khayal, ghoula, ...) are assembled from material pictures instead (see villain() below).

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


def tile_v(piece, height):
    """piece repeated downwards, every other copy mirrored (no seams), cut to height."""
    out = Image.new("RGB", (piece.width, height))
    flip = piece.transpose(Image.FLIP_TOP_BOTTOM)
    for k, y in enumerate(range(0, height, piece.height)):
        out.paste(piece if k % 2 == 0 else flip, (0, y))
    return out


def shami(src):
    """Damascene board: pieces of tool/boards/shami_src.jpg (1376 x 768)."""
    side = level(src.crop((138, 130, 190, 630)))  # left band, no corners
    # the right box's bands are the cleanest (the left top band is washed out by the candle);
    # mirrored for the left half, which also makes the frame symmetric; stop before the tray wall
    # the bottom band is the top one flipped: the drawn bottom band has plain brown inserts by the bar
    top_r = level(src.crop((752, 12, 1160, 59)))
    bot_r = top_r.transpose(Image.FLIP_TOP_BOTTOM)
    field, fields = field_image(src)  # one clean, correctly alternating field for both halves
    return dict(
        side=side, top_r=top_r, bot_r=bot_r, field_l=field, field_r=field,
        bar_frames=True,  # each half framed with mitred corners at the hinge (owner's choice)
        # the hinge bar: a clean piece of its mosaic repeated over the whole height, so it runs
        # straight over the frame (the drawn ends and joints were broken)
        bar=src.crop((636, 12, 738, 752)), wall=src.crop((1144, 80, 1178, 690)),
        strip=fields.crop((10, 272, 400, 340)), divider=flat(src.crop((1178, 364, 1288, 404)), 20, 0.8),
        # one soft candle light over the whole board (top left), like the source
        light=lambda xx, yy, W, H: 1.12 - 0.32 * np.clip(np.hypot((xx - W * 0.1) / W, (yy - H * 0.05) / H), 0, 1.2))


def shaitan(src):
    """Demon board: pieces of tool/boards/shaitan_src.jpg (1312 x 816). Its triangles already
    alternate correctly (and, after the owner's Gemini fix, all carry the mosaic band), so both fields are used as they are. The top band is cut off by the
    picture's edge and the sides are smoky, so the frame is made of the clean rune strip of the
    centre divider."""
    # the strip's colour drifts along its length (charred grey at the top, candle-lit below):
    # one even segment, repeated mirrored (no seams), so every side of the frame matches
    seg = level(src.crop((553, 380, 612, 620)), target=46)
    side = Image.new("RGB", (seg.width, seg.height * 4))
    for k in range(4):
        side.paste(seg if k % 2 == 0 else seg.transpose(Image.FLIP_TOP_BOTTOM), (0, k * seg.height))
    top_r = side.rotate(90, expand=True)
    return dict(
        side=side, top_r=top_r, bot_r=top_r.transpose(Image.FLIP_TOP_BOTTOM),
        field_l=flat(src.crop((31, 31, 549, 775)), 45, 0.8), field_r=flat(src.crop((610, 31, 1129, 775)), 45, 0.8),
        bar=src.crop((548, 31, 614, 775)), wall=src.crop((1129, 40, 1162, 770)),
        strip=flat(src.crop((45, 360, 545, 448)), 45, 0.8), divider=flat(src.crop((1160, 390, 1285, 428)), 20, 0.8),
        # a dim glow from below, like embers under the board
        light=lambda xx, yy, W, H: 0.9 + 0.28 * (yy / H) - 0.18 * np.clip(np.hypot((xx - W / 2) / W, (yy - H / 2) / H) - 0.35, 0, 1))


def geometry(W, H):
    """Same formulas as BoardGeometry: margin, tray width, bar width, column width."""
    margin, tray_w, bar_w = H * 0.045, W * 0.085, W * 0.045
    return margin, tray_w, bar_w, (W - margin * 3 - bar_w - tray_w) / 12


def build(W, H, out, p):
    margin, tray_w, bar_w, col_w = geometry(W, H)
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
    if p.get("bar_frames"):
        # each half gets its own frame side along the bar, joined to the top and bottom bands with
        # 45-degree mitres like the outer corners (instead of a bar laid over the frame)
        keep = [(x0, x1, y0, canvas.crop((R(x0), y0, R(x1), y0 + m)))
                for x0, x1 in ((bx0, mid), (mid, bx1)) for y0 in (0, H - m)]
        put(side.transpose(Image.FLIP_LEFT_RIGHT), (bx0, 0, mid, H))
        put(side, (mid, 0, bx1, H))
        for x0, x1, y0, band in keep:
            w = band.width
            gy2, gx2 = np.mgrid[0:m, 0:w].astype(np.float32)
            a = (gx2 / max(1, w - 1)) if x0 == mid else (1 - gx2 / max(1, w - 1))  # 0 at the vertical band
            b = (gy2 / (m - 1)) if y0 == 0 else (1 - gy2 / (m - 1))  # 0 at the outer edge
            canvas.paste(band, (R(x0), y0), Image.fromarray(((a >= b) * 255).astype(np.uint8)))
    else:
        put(p["bar"], (bx0, 0, bx1, H))                  # centre divider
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


# ---- story villains: boards assembled from material pictures (tool/make_board_sources.py) ----

SS = 3  # supersampling for the triangle masks
TRI_W = 0.84  # triangle base / column width (a little gap between points, like the image boards)


def trim(im, tol=40):
    """Cut away a plain (near white or near black) margin around a generated picture."""
    a = np.asarray(im).astype(np.float32)
    lum = a.mean(2)
    keep = (lum > tol) & (lum < 255 - tol)
    rows, cols = np.flatnonzero(keep.mean(1) > 0.6), np.flatnonzero(keep.mean(0) > 0.6)
    return im.crop((int(cols[0]), int(rows[0]), int(cols[-1]) + 1, int(rows[-1]) + 1)) if len(rows) and len(cols) else im


def cover(im, w, h):
    """Crop to the aspect ratio of (w, h), then resize: a texture fills a box without stretching."""
    sw, sh = im.size
    if sw / sh > w / h:
        cw = sh * w / h
        im = im.crop((R((sw - cw) / 2), 0, R((sw + cw) / 2), sh))
    else:
        ch = sw * h / w
        im = im.crop((0, R((sh - ch) / 2), sw, R((sh + ch) / 2)))
    return im.resize((max(1, R(w)), max(1, R(h))), Image.LANCZOS)


def tile(tex, w, h, scale):
    """Repeat a texture (mirrored, so no seams) at `scale` of its size over a w x h box."""
    t = tex.resize((max(1, R(tex.width * scale)), max(1, R(tex.height * scale))), Image.LANCZOS)
    out = Image.new("RGB", (w, h))
    for j in range(0, h, t.height):
        for i in range(0, w, t.width):
            piece = t
            if (i // t.width) % 2:
                piece = piece.transpose(Image.FLIP_LEFT_RIGHT)
            if (j // t.height) % 2:
                piece = piece.transpose(Image.FLIP_TOP_BOTTOM)
            out.paste(piece, (i, j))
    return out


def accent_of(band):
    """The inlay colour of a frame band: its bright end (85th percentile of brightness)."""
    a = np.asarray(band).reshape(-1, 3).astype(np.float32)
    lum = a.mean(1)
    sel = a[lum >= np.percentile(lum, 85)]
    return tuple(int(v) for v in sel.mean(0))


def villain_field(t, fw, fh, start_dark):
    """One field: material texture, a thin inlay line pair across the middle, and six triangles per
    row with exact BoardGeometry proportions (base = column, height = 0.40 H of 0.91 H), alternating,
    each outlined in the frame's inlay colour and shaded a little darker toward its tip."""
    W, H = R(fw * SS), R(fh * SS)
    field = flat(cover(t["field"], fw, fh), sigma=60, strength=0.8).resize((W, H), Image.LANCZOS)
    a = np.asarray(field).astype(np.float32) * 0.72  # the field a step darker than the points
    acc = np.array(t["accent"], np.float32)
    # inlay lines across the middle (like the strip on the image boards)
    for y in (0.5 - 0.075, 0.5 + 0.075):
        y0 = R(H * y)
        a[y0 - SS:y0 + SS] = a[y0 - SS:y0 + SS] * 0.35 + acc * 0.65
    cw, th = W / 6, H * 0.40 / 0.91
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    shadow = np.zeros((H, W), np.float32)
    mats = {k: np.asarray(flat(tile(t[k], W, H, 0.5 * SS * fw / 800), 40, 0.8)).astype(np.float32) for k in ("light", "dark")}
    stroke = max(2.0, fw * 0.004) * SS
    layers = []
    for row in (0, 1):
        for i in range(6):
            cx = (i + 0.5) * cw
            d = (yy if row == 0 else (H - 1 - yy)) / th  # 0 at the base, 1 at the tip
            half = (1 - d) * cw * TRI_W / 2
            inside = (d >= 0) & (d <= 1) & (np.abs(xx - cx) <= half)
            inner = (d <= 1 - stroke * 2.2 / th) & (np.abs(xx - cx) <= half - stroke * 1.1) & (d >= stroke / th)
            dark = ((i + row) % 2 == 0) == start_dark
            layers.append((inside, inner, mats["dark" if dark else "light"], d))
            shadow[inside] = 1
    # a soft shadow of the triangles on the field (light from the top left)
    sh = Image.fromarray((shadow * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(4 * SS))
    sh = np.asarray(sh.transform(sh.size, Image.AFFINE, (1, 0, -2 * SS, 0, 1, -2 * SS))).astype(np.float32) / 255
    a *= (1 - 0.35 * sh)[..., None]
    for inside, inner, mat, d in layers:
        a[inside] = acc
        shade = (1.06 - 0.22 * np.clip(d, 0, 1))[..., None]
        a[inner] = (mat * shade * 0.9)[inner]
    img = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    return img.resize((R(fw), R(fh)), Image.LANCZOS)


def villain(bid, W, H):
    """Board of a story villain from tool/boards/<bid>_{frame,field,light,dark}_src.jpg."""
    boards = ROOT / "tool" / "boards"
    t = {k: Image.open(boards / f"{bid}_{k}_src.jpg").convert("RGB") for k in ("frame", "field", "light", "dark")}
    band = trim(t["frame"])
    # the middle of the band only: its ends are usually drawn as end caps, which would show as seams
    band = band.crop((R(band.width * 0.2), 0, R(band.width * 0.8), band.height))
    band = level(band, target=float(np.median(np.asarray(band).mean(2))) * 0.85)
    t["accent"] = accent_of(band)
    margin, tray_w, bar_w, col_w = geometry(W, H)
    # the frame band scaled to the frame's thickness, repeated (mirrored) along each side
    bh = 120
    strip = band.resize((max(1, R(band.width * bh / band.height)), bh), Image.LANCZOS)
    top_r = Image.new("RGB", (strip.width * 3, bh))
    for k in range(3):
        top_r.paste(strip if k % 2 == 0 else strip.transpose(Image.FLIP_LEFT_RIGHT), (k * strip.width, 0))
    side = top_r.rotate(90, expand=True)
    fw, fh = 6 * col_w, H - 2 * margin
    dark_field = flat(cover(t["field"], 400, 1200), 60, 0.8)
    a = np.asarray(dark_field).astype(np.float32) * 0.8
    return dict(
        side=side, top_r=top_r, bot_r=top_r.transpose(Image.FLIP_TOP_BOTTOM),
        field_l=villain_field(t, fw, fh, True), field_r=villain_field(t, fw, fh, True),
        bar=side, wall=Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).crop((0, 0, 60, 1200)),
        strip=flat(cover(t["field"], 1200, 200), 60, 0.8), divider=strip.crop((0, 0, min(strip.width, 3 * bh), bh)),
        light=lambda xx, yy, W, H: 1.0 - 0.45 * np.clip(np.hypot((xx - W * 0.45) / W, (yy - H * 0.45) / H) - 0.12, 0, 1))


# Whole-board pictures (the owner's Gemini boards drawn on the game's layout): no cutting, only
# patches of drawing errors and a piecewise-linear stretch so the picture's fields, bar and tray
# land exactly on BoardGeometry. Anchors are source pixels: x = outer edge, left field start,
# bar start, bar end, right field end, tray start, tray end, outer edge; y = outer edge, field
# top, field bottom, outer edge. Patches: (box, mirror source x) = the box is replaced by the
# mirrored strip just beside it (to continue a frame ornament over a mistake). bar_tile:
# (x0, x1, y0, y1) = a clean piece of the hinge bar repeated (mirrored) over its whole height,
# so it runs straight over the frame instead of the drawn broken joints.
PICTURES = {
    "khayal": dict(
        x=(0, 31, 552, 612, 1128, 1160, 1278, 1312),
        y=(0, 32, 770, 810),
        # brown inserts in the bottom frame beside the hinge (the top frame has the mosaic there)
        patches=[((500, 781, 553, 802), 447), ((610, 781, 683, 802), 683)],
        bar_frames=True,
    ),
    "shumu": dict(
        x=(0, 35, 553, 612, 1130, 1162, 1280, 1312),
        y=(0, 30, 772, 810),
        patches=[],
    ),
    "ghoula": dict(
        x=(0, 36, 553, 611, 1125, 1155, 1276, 1312),
        y=(0, 38, 772, 810),
        patches=[],
    ),
    "nabbash": dict(
        x=(0, 35, 550, 612, 1126, 1163, 1275, 1312),
        y=(0, 37, 774, 810),
        patches=[],
    ),
    "abulwaqt": dict(
        x=(0, 38, 549, 618, 1134, 1151, 1273, 1312),
        y=(0, 40, 766, 810),
        patches=[],
    ),
    "ankabut": dict(
        x=(0, 38, 580, 644, 1135, 1167, 1286, 1312),
        y=(0, 39, 783, 816),
        patches=[],
    ),
    "mared": dict(
        x=(0, 31, 553, 612, 1133, 1157, 1281, 1312),
        y=(0, 32, 772, 810),
        patches=[],
    ),
}


def patched(src, patches):
    im = src.copy()
    for (x0, y0, x1, y1), sx in patches:
        w = x1 - x0
        part = src.crop((sx, y0, sx + w, y1)).transpose(Image.FLIP_LEFT_RIGHT)
        im.paste(part, (x0, y0))
    return im


def tile_bar(im, box):
    x0, x1, y0, y1 = box
    piece = im.crop((x0, y0, x1, y1))
    flip = piece.transpose(Image.FLIP_TOP_BOTTOM)
    out = im.copy()
    for k, y in enumerate(range(0, im.height, piece.height)):
        out.paste(piece if k % 2 == 0 else flip, (x0, y))
    return out


def stretch(im, src_edges, dst_edges, axis):
    """Resize each segment between anchors to its target size (axis 0 = x, 1 = y)."""
    dst_edges = [R(v) for v in dst_edges]
    size = (dst_edges[-1], im.height) if axis == 0 else (im.width, dst_edges[-1])
    out = Image.new("RGB", size)
    for i in range(len(src_edges) - 1):
        a, b, c, d = src_edges[i], src_edges[i + 1], dst_edges[i], dst_edges[i + 1]
        if axis == 0:
            out.paste(im.crop((a, 0, b, im.height)).resize((d - c, im.height), Image.LANCZOS), (c, 0))
        else:
            out.paste(im.crop((0, a, im.width, b)).resize((im.width, d - c), Image.LANCZOS), (0, c))
    return out


def picture(name, W, H):
    cfg = PICTURES[name]
    src = patched(Image.open(ROOT / "tool" / "boards" / f"{name}_src.jpg").convert("RGB"), cfg["patches"])
    if "bar_tile" in cfg:
        src = tile_bar(src, cfg["bar_tile"])
    margin, tray_w, bar_w, col_w = geometry(W, H)
    xs = (0, margin, margin + 6 * col_w, margin + 6 * col_w + bar_w, margin + 12 * col_w + bar_w,
          W - margin - tray_w, W - margin, W)
    im = stretch(src, cfg["x"], xs, 0)
    im = stretch(im, cfg["y"], (0, margin, H - margin, H), 1)
    return framed_halves(im, W, H) if cfg.get("bar_frames") else im


def framed_halves(im, W, H):
    """Replace the hinge bar of a whole-board picture with each half's own frame side, joined to
    the top and bottom bands with 45-degree mitres (the picture's left frame side, mirrored)."""
    margin, tray_w, bar_w, col_w = geometry(W, H)
    m = R(margin)
    bx0, bx1 = R(margin + 6 * col_w), R(margin + 6 * col_w + bar_w)
    mid = (bx0 + bx1) // 2
    out = im.copy()
    side = im.crop((0, m, m, H - m)).resize((m, H), Image.LANCZOS)  # the left frame side, no corners
    keep = []
    for x0, x1, src_x in ((bx0, mid, bx0 - (mid - bx0)), (mid, bx1, bx1)):
        for y0 in (0, H - m):
            # the band continues from the field side of the bar
            band = im.crop((src_x, y0, src_x + (x1 - x0), y0 + m))
            if x0 == mid:
                band = im.crop((bx1, y0, bx1 + (x1 - x0), y0 + m))
            keep.append((x0, x1, y0, band))
    out.paste(side.transpose(Image.FLIP_LEFT_RIGHT).resize((mid - bx0, H), Image.LANCZOS), (bx0, 0))
    out.paste(side.resize((bx1 - mid, H), Image.LANCZOS), (mid, 0))
    for x0, x1, y0, band in keep:
        w = band.width
        gy, gx = np.mgrid[0:m, 0:w].astype(np.float32)
        a = (gx / max(1, w - 1)) if x0 == mid else (1 - gx / max(1, w - 1))  # 0 at the vertical band
        b = (gy / (m - 1)) if y0 == 0 else (1 - gy / (m - 1))  # 0 at the outer edge
        out.paste(band, (x0, y0), Image.fromarray(((a >= b) * 255).astype(np.uint8)))
    return out


VILLAINS = ("khayal", "ghoula", "shumu", "mared", "abulwaqt", "nabbash", "ankabut")

if __name__ == "__main__":
    import sys
    OUT.mkdir(parents=True, exist_ok=True)
    boards = ROOT / "tool" / "boards"
    names = sys.argv[1:] or ["shami", "shaitan", *VILLAINS]
    for name in names:
        for W, kind in ((1620, "wide"), (1330, "tall")):
            if name in PICTURES:
                picture(name, W, 1000).save(OUT / f"{name}_{kind}.webp", "WEBP", quality=88, method=6)
                print("wrote", OUT / f"{name}_{kind}.webp")
                continue
            if name in VILLAINS:
                if not (boards / f"{name}_field_src.jpg").exists():
                    print("skip", name, "(no source pictures yet: tool/make_board_sources.py)")
                    break
                p = villain(name, W, 1000)
            else:
                p = {"shami": shami, "shaitan": shaitan}[name](Image.open(boards / f"{name}_src.jpg").convert("RGB"))
            build(W, 1000, OUT / f"{name}_{kind}.webp", p)
