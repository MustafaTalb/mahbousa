"""Pictures of the home-room candles put out (one per resident of the house).

For each of the 7 white candles in assets/menu/room_scene.webp this writes
assets/menu/candle_out_<i>.webp: a small RGBA patch of the same picture with that candle's flame
removed (filled from the wall around it), a dark wick, the wax cooled and its halo dimmed. The smoke
already drawn above every candle stays, so a put-out candle still smokes. The app lays the patch over
the picture at PATCHES[i] (scene pixels) and fades it in when the resident is beaten (menu_scene.dart).

usage: python3 tool/menu/make_candles_out.py
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import binary_dilation, gaussian_filter

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / 'assets/menu/room_scene.webp'
OUT = ROOT / 'assets/menu'

# Flame centres in scene pixels (same list as _candles in lib/ui/features/home/widgets/menu_scene.dart).
CANDLES = [(750, 352), (501, 420), (829, 500), (447, 504), (223, 705), (338, 772), (795, 801)]

# Patch box around each flame: (left, top, right, bottom) offsets from the flame centre.
BOX = (-48, -48, 48, 104)


def snuff(a, x, y):
    h, w, _ = a.shape
    # the flame: bright pixels just around the centre, filled from the wall around them
    x0, x1, y0, y1 = x - 14, x + 14, y - 30, y + 14
    mask = binary_dilation(a[y0:y1, x0:x1].mean(2) > 150, iterations=3)
    big = a[y0 - 30:y1 + 10, x0 - 30:x1 + 30].copy()
    m = np.zeros(big.shape[:2], bool)
    m[30:30 + mask.shape[0], 30:30 + mask.shape[1]] = mask
    keep = (~m).astype(np.float32)
    num = np.stack([gaussian_filter(big[..., c] * keep, 6) for c in range(3)], -1)
    den = gaussian_filter(keep, 6)[..., None] + 1e-6
    big[m] = (num / den)[m] * 0.8
    a[y0 - 30:y1 + 10, x0 - 30:x1 + 30] = big
    yy, xx = np.mgrid[0:h, 0:w]
    # the wax cools (darker, less warm) and the halo on the wall fades
    k = np.exp(-(((xx - x) / 40.0) ** 2 + ((yy - (y + 50)) / 65.0) ** 2))
    a[..., 0] *= 1 - 0.5 * k
    a[..., 1] *= 1 - 0.55 * k
    a[..., 2] *= 1 - 0.45 * k
    halo = np.exp(-1.5 * (((xx - x) / 110.0) ** 2 + ((yy - y) / 110.0) ** 2))
    a *= (1 - 0.25 * halo)[..., None]
    return a


def main():
    base = Image.open(SRC).convert('RGB')
    for i, (x, y) in enumerate(CANDLES):
        a = snuff(np.asarray(base).astype(np.float32), x, y)
        img = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
        ImageDraw.Draw(img).line([(x, y + 8), (x + 1, y - 2)], fill=(25, 18, 14), width=3)
        l, t, r, b = x + BOX[0], y + BOX[1], x + BOX[2], y + BOX[3]
        patch = img.crop((l, t, r, b))
        # feathered oval mask so the patch melts into the picture (and stays off the next candle)
        pw, ph = patch.size
        yy, xx = np.mgrid[0:ph, 0:pw]
        d = ((xx - pw / 2) / (pw / 2)) ** 2 + ((yy - ph * 0.45) / (ph * 0.55)) ** 2
        alpha = np.clip((1 - d) / 0.35, 0, 1)
        patch.putalpha(Image.fromarray((alpha * 255).astype(np.uint8)))
        out = OUT / f'candle_out_{i}.webp'
        patch.save(out, 'WEBP', quality=90, method=6)
        print(f'wrote {out.relative_to(ROOT)} at ({l}, {t}) {pw}x{ph}')


if __name__ == '__main__':
    main()
