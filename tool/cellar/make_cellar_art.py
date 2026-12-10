"""Cut the cellar art from the owner's Gemini pictures (tool/cellar/*_src.jpg).

    python3 tool/cellar/make_cellar_art.py

- candles_src.jpg: 3 unlit candles on flat green -> assets/boards/cellar_candle_{0,1,2}.webp (alpha),
  cropped tight; prints the wick top of each (x, y as fractions of the crop) for the flame.
- flames_src.jpg: 4 candle flames on black -> assets/boards/cellar_flame_{0..3}.webp (RGB on black,
  drawn additively), each cropped with the flame base centred at the bottom.
- fire_src.jpg: 3 burning triangles on black -> assets/boards/cellar_fire_{0,1,2}.webp (RGB on black,
  additive), cropped to the triangle with the base at the bottom.
"""
import numpy as np
from PIL import Image
from scipy import ndimage

SRC = "tool/cellar"
OUT = "assets/boards"


def blobs(mask, n, min_area=500):
    lab, k = ndimage.label(ndimage.binary_dilation(mask, iterations=6))
    sizes = ndimage.sum(mask, lab, range(1, k + 1))
    keep = [i + 1 for i in np.argsort(sizes)[::-1][:n] if sizes[i] >= min_area]
    boxes = [ndimage.find_objects((lab == i).astype(int))[0] for i in keep]
    return sorted(boxes, key=lambda b: b[1].start)


def candles():
    im = np.asarray(Image.open(f"{SRC}/candles_src.jpg").convert("RGB")).astype(np.float32)
    r, g, b = im[..., 0], im[..., 1], im[..., 2]
    # how green: green above the other two channels
    green = g - np.maximum(r, b)
    a = np.clip(1 - (green - 25) / 70, 0, 1)
    # despill: green channel no higher than the max of red and blue on the edges
    im[..., 1] = np.where(green > 0, np.maximum(r, b) * 0.98 + g * 0.02, g)
    a = ndimage.gaussian_filter(a, 0.6)
    for i, (ys, xs) in enumerate(blobs(a > 0.5, 3)):
        pad = 4
        y0, y1 = max(0, ys.start - pad), min(a.shape[0], ys.stop + pad)
        x0, x1 = max(0, xs.start - pad), min(a.shape[1], xs.stop + pad)
        rgba = np.dstack([im[y0:y1, x0:x1], a[y0:y1, x0:x1, None] * 255]).clip(0, 255).astype(np.uint8)
        out = Image.fromarray(rgba, "RGBA")
        out.save(f"{OUT}/cellar_candle_{i}.webp", quality=90, method=6)
        # wick: darkest opaque pixels in the top part
        crop = im[y0:y1, x0:x1].sum(axis=2)
        alpha = a[y0:y1, x0:x1]
        dark = (crop < 200) & (alpha > 0.8)
        yy, xx = np.nonzero(dark)
        top = yy.min()
        wx = xx[yy < top + 6].mean()
        print(f"candle {i}: {out.size}, wick top x={wx / out.size[0]:.3f} y={top / out.size[1]:.3f}")


def on_black(name, n, out_name, pad=10):
    im = np.asarray(Image.open(f"{SRC}/{name}").convert("RGB")).astype(np.float32)
    lum = im.max(axis=2)
    # crush the near-black background to pure black (it is added on the board)
    im = im * np.clip((lum - 12) / 30, 0, 1)[..., None]
    for i, (ys, xs) in enumerate(blobs(lum > 40, n)):
        y0, y1 = max(0, ys.start - pad), min(im.shape[0], ys.stop + pad)
        x0, x1 = max(0, xs.start - pad), min(im.shape[1], xs.stop + pad)
        crop = im[y0:y1, x0:x1].clip(0, 255).astype(np.uint8)
        out = Image.fromarray(crop, "RGB")
        out.save(f"{OUT}/{out_name}_{i}.webp", quality=88, method=6)
        # base centre: the lit columns of the bottom rows
        l = crop.max(axis=2)
        rows = np.nonzero(l.max(axis=1) > 60)[0]
        bot = rows.max()
        cols = np.nonzero(l[max(0, bot - 15):bot + 1].max(axis=0) > 60)[0]
        print(f"{out_name} {i}: {out.size}, base x={cols.mean() / out.size[0]:.3f} y={bot / out.size[1]:.3f}")


candles()
on_black("flames_src.jpg", 4, "cellar_flame")
on_black("fire_src.jpg", 3, "cellar_fire")
