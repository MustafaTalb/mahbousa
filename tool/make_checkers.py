#!/usr/bin/env python3
"""Checker sprites from the owner's Gemini checker pictures (top-down, plain background).

    python3 tool/make_checkers.py [name ...]   # writes assets/boards/<name>_checker_{light,dark}.webp (default: all)

The story villains' checker pictures come from tool/make_board_sources.py (plain black background).

Finds the disc (pixels that differ from the background colour sampled in the corners), fits
a circle to it, and cuts it out with an anti-aliased round mask (a hair inside the edge, so
no background fringe). 256 px with alpha: the game draws it in place of the painted checker
face (BoardPainter), on top of its own shadow and edge.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageEnhance

ROOT = Path(__file__).resolve().parent.parent
SIZE = 256
# Manual discs (centre x, centre y, radius in source pixels) where a drop shadow fools the finder.
DISCS = {
    "shumu_light": (511, 510, 374),
    "shumu_dark": (511, 511, 374),
    "ankabut_light": (513, 484, 303),
    "ankabut_dark": (516, 488, 299),
}

# Tone lifts (brightness, saturation) where a checker hides on its board's field.
TONE = {
    "nabbash_dark": (1.6, 1.5),
}


def cut(src, dst, thresh=30, disc=None, tone=None):
    im = Image.open(src).convert("RGB")
    if tone:
        im = ImageEnhance.Color(ImageEnhance.Brightness(im).enhance(tone[0])).enhance(tone[1])
    if disc:
        cx, cy, r = disc
        return save_disc(im, cx, cy, r, dst)
    a = np.asarray(im).astype(np.float32)
    h, w = a.shape[:2]
    k = max(8, w // 40)
    bg = np.median(np.concatenate([a[:k, :k].reshape(-1, 3), a[:k, -k:].reshape(-1, 3),
                                   a[-k:, :k].reshape(-1, 3), a[-k:, -k:].reshape(-1, 3)]), axis=0)
    diff = np.abs(a - bg).sum(2) > thresh  # raise it when a soft drop shadow is caught as disc
    rows, cols = np.flatnonzero(diff.mean(1) > 0.2), np.flatnonzero(diff.mean(0) > 0.2)
    cy, cx = (rows[0] + rows[-1]) / 2, (cols[0] + cols[-1]) / 2
    r = ((rows[-1] - rows[0]) + (cols[-1] - cols[0])) / 4
    save_disc(im, cx, cy, r, dst)


def save_disc(im, cx, cy, r, dst):
    box = (int(cx - r), int(cy - r), int(cx + r), int(cy + r))
    disc = im.crop(box).resize((SIZE, SIZE), Image.LANCZOS)
    yy, xx = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32) + 0.5
    d = np.hypot(xx - SIZE / 2, yy - SIZE / 2)
    edge = SIZE / 2 * 0.985
    alpha = np.clip(edge - d + 0.5, 0, 1) * 255
    out = Image.merge("RGBA", (*disc.split(), Image.fromarray(alpha.astype(np.uint8))))
    out.save(dst, quality=90)
    print("wrote", dst.relative_to(ROOT), f"(disc r={r:.0f}px at {cx:.0f},{cy:.0f})")


if __name__ == "__main__":
    import sys
    args = [a for a in sys.argv[1:] if not a.startswith("--thresh=")]
    thresh = next((int(a.split("=")[1]) for a in sys.argv[1:] if a.startswith("--thresh=")), 30)
    names = args or ["shami", "shaitan", "khayal", "ghoula", "shumu", "mared", "abulwaqt", "nabbash", "ankabut"]
    for name in names:
        for c in ("light", "dark"):
            src = ROOT / "tool" / "boards" / f"{name}_checker_{c}_src.jpg"
            if not src.exists():
                print("skip", src.relative_to(ROOT), "(not generated yet: tool/make_board_sources.py)")
                continue
            cut(src, ROOT / "assets" / "boards" / f"{name}_checker_{c}.webp", thresh, DISCS.get(f"{name}_{c}"),
                TONE.get(f"{name}_{c}"))
