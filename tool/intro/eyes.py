#!/usr/bin/env python3
"""Shot 9: paint the generated red eyes out and put shaitan's own eyes (cut from
assets/story/intro_shaitan.webp, see eyes_hi.png) in their place, following the generated eyes' opening,
brightness and narrowing; add drifting embers and a faint red light spill.

  python3 tool/intro/eyes.py frames_in frames_out
"""
import os
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

src, dst = sys.argv[1:3]
os.makedirs(dst, exist_ok=True)
spr0 = Image.open(Path(__file__).with_name("eyes_hi.png")).convert("RGB")
SPR_MID = (176.5, 69.0)            # midpoint between the two eyes inside the sprite
C = [(353, 245), (444, 245)]       # generated eyes in the clip
MID = (398.5, 242.0)               # where our eyes' midpoint goes
SCALE = 124 / 155                  # eye spacing 124 px in the frame (155 px in the sprite)
names = sorted(os.listdir(src))
frames = [np.array(Image.open(f"{src}/{n}").convert("RGB")).astype(np.float32) for n in names]
H, W = frames[0].shape[:2]
yy, xx = np.mgrid[0:H, 0:W]
near = np.zeros((H, W), bool)
for cx, cy in C:
    near |= ((xx - cx) ** 2 + ((yy - cy) * 1.3) ** 2) < 60 ** 2
area, hgt = [], []
for im in frames:
    r, g, b = im[..., 0], im[..., 1], im[..., 2]
    red = (r > 120) & (r > g * 2.2) & (r > b * 2.2) & near
    area.append(red.sum())
    ys = np.nonzero(red)[0]
    hgt.append(np.percentile(ys, 95) - np.percentile(ys, 5) if len(ys) > 20 else 0)
area = nd.uniform_filter1d(np.array(area, float), 5)
hgt = nd.uniform_filter1d(np.array(hgt, float), 5)
inten = np.clip(area / 1500, 0, 1)
full = np.median(hgt[area > 1400])
squash = np.where(area > 200, np.clip(hgt / full, 0.3, 1), 1)
spill = np.exp(-(((xx - MID[0]) / 170) ** 2 + ((yy - MID[1]) / 110) ** 2))[..., None] * np.array([28, 4, 2], np.float32)
rng = np.random.default_rng(5)
EMB = 34
ex, ey = rng.uniform(-110, 110, EMB), rng.uniform(-20, 90, EMB)
evx, evy = rng.uniform(-6, 6, EMB), rng.uniform(-28, -12, EMB)
eph, esz = rng.uniform(0, 6.3, EMB), rng.uniform(0.8, 2.0, EMB)


def blur(a, s):
    return np.stack([nd.gaussian_filter(a[..., c], s) for c in range(3)], -1)


for i, (im, n) in enumerate(zip(frames, names)):
    r, g, b = im[..., 0], im[..., 1], im[..., 2]
    glow = nd.binary_dilation((r > 30) & (r > g * 1.35) & near, iterations=5)
    keep = (~glow).astype(np.float32)
    fill = blur(im * keep[..., None], 10) / np.maximum(nd.gaussian_filter(keep, 10), 1e-3)[..., None]
    soft = np.clip(nd.gaussian_filter(glow.astype(np.float32), 2.5) * 1.3, 0, 1)[..., None]
    out = im * (1 - soft) + fill * soft
    t = i / 24
    k = 1.2 * inten[i] * (1 + 0.07 * np.sin(t * 4.1) + 0.04 * np.sin(t * 9.7))
    if k > 0.01:
        out += spill * k
        nw, nh = int(spr0.width * SCALE), max(2, int(spr0.height * SCALE * squash[i]))
        spr = np.array(spr0.resize((nw, nh), Image.LANCZOS)).astype(np.float32)
        x0, y0 = int(MID[0] - SPR_MID[0] * SCALE), int(MID[1] - SPR_MID[1] * SCALE * squash[i])
        out[y0:y0 + nh, x0:x0 + nw] += spr * k
        # embers rising around the eyes, wrapping every few seconds
        layer = np.zeros((H, W), np.float32)
        for j in range(EMB):
            life = (t * 0.35 + eph[j] / 6.3) % 1
            px = MID[0] + ex[j] + evx[j] * life * 3 + 4 * np.sin(t * 2 + eph[j])
            py = MID[1] + ey[j] + evy[j] * life * 3
            a = np.sin(np.pi * life) * (0.6 + 0.4 * np.sin(t * 13 + eph[j] * 3))
            ix, iy = int(px), int(py)
            if 2 <= ix < W - 2 and 2 <= iy < H - 2:
                layer[iy, ix] += a * esz[j] * 2.2
        layer = nd.gaussian_filter(layer, 1.1)
        out += layer[..., None] * np.array([255, 120, 30], np.float32) * k
    Image.fromarray(out.clip(0, 255).astype(np.uint8)).save(f"{dst}/{n}")
