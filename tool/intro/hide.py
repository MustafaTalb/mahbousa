# hide.py in_dir out_dir : blacken the nabbash face inside the hood (tracked by the glowing eyes), keep the eyes
import sys, os, numpy as np
from PIL import Image
from scipy import ndimage as nd
src, dst = sys.argv[1:3]; os.makedirs(dst, exist_ok=True)
names = sorted(os.listdir(src))
frames = [np.array(Image.open(f"{src}/{n}").convert("RGB")).astype(np.float32) for n in names]
W = np.array([0.299, 0.587, 0.114], np.float32)
track = []
for im in frames:
    lum = im @ W; h, w = lum.shape
    blobs = lum > 150
    lab, n = nd.label(blobs)
    objs = nd.find_objects(lab)
    pts = []
    for i, sl in enumerate(objs):
        size = (lab[sl] == i + 1).sum()
        if not 2 <= size <= 300: continue
        cy, cx = nd.center_of_mass(blobs, lab, i + 1)
        y0, y1, x0, x1 = int(max(0, cy - 14)), int(cy + 14), int(max(0, cx - 14)), int(cx + 14)
        ring = lum[y0:y1, x0:x1]
        pts.append((cx, cy, np.median(ring)))
    cands = []
    for a in range(len(pts)):
        for b in range(a + 1, len(pts)):
            (xa, ya, ra), (xb, yb, rb) = pts[a], pts[b]
            dx, dy = abs(xa - xb), abs(ya - yb)
            if not (6 <= dx <= 90 and dy <= 0.25 * dx + 2): continue
            mx, my = (xa + xb) / 2, (ya + yb) / 2
            if not (0.2 * w < mx < 0.8 * w): continue
            if max(ra, rb) < 45: cands.append((max(ra, rb), mx, my, dx))
    prev = next((t for t in reversed(track) if t), None)
    best = None
    if cands:
        if prev:
            near = [c for c in cands if abs(c[1] - prev[0]) < 30 and abs(c[2] - prev[1]) < 20]
            best = min(near, key=lambda c: abs(c[1] - prev[0]) + abs(c[2] - prev[1])) if near else None
        else:
            best = min(cands)
    track.append(best[1:] if best else None)
# fill short gaps, smooth
idx = [i for i, t in enumerate(track) if t]
arr = np.array([t if t else (np.nan,) * 3 for t in track], float)
for k in range(3):
    col = arr[:, k]; ok = ~np.isnan(col)
    if ok.sum() > 1: col[~ok & (np.arange(len(col)) > idx[0]) & (np.arange(len(col)) < idx[-1])] = np.interp(
        np.nonzero(~ok)[0], np.nonzero(ok)[0], col[ok])[(np.nonzero(~ok)[0] > idx[0]) & (np.nonzero(~ok)[0] < idx[-1])]
    arr[:, k] = col
last = idx[-1]
arr[last + 1:] = arr[last]
sm = arr.copy()
for i in range(len(arr)):
    win = arr[max(0, i - 2):i + 3]
    if not np.isnan(arr[i, 0]): sm[i] = np.nanmedian(win, axis=0)
for i, (im, n) in enumerate(zip(frames, names)):
    out = im
    if not np.isnan(sm[i, 0]):
        cx, cy, d = sm[i]
        h, w = im.shape[:2]
        yy, xx = np.mgrid[0:h, 0:w]
        e = ((xx - cx) / (d * 1.05)) ** 2 + ((yy - (cy + d * 0.55)) / (d * 1.55)) ** 2
        mask = np.clip((1.25 - e) / 0.5, 0, 1)
        lum = im @ W
        keep = nd.binary_dilation(lum > 150, iterations=1) & (e < 0.4 * 0 + ((yy - cy) ** 2 < (d * 0.25) ** 2))
        glow = nd.gaussian_filter(keep.astype(np.float32), 1.5)
        mask = mask * (1 - np.clip(glow * 3, 0, 1))
        out = im * (1 - mask[..., None] * 0.96)
    Image.fromarray(out.clip(0, 255).astype(np.uint8)).save(f"{dst}/{n}")
print("untracked", [i for i in range(len(names)) if np.isnan(sm[i,0])])
