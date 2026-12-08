#!/usr/bin/env python3
"""Fit voice pieces onto a generated clip's mouth timing. The generator's gibberish audio drives the lips, so its
speech envelope says when the mouth moves; each piece (in order) is time-stretched and placed where its envelope
covers that one best, and where it talks over a closed mouth least.

  python3 tool/intro/align.py clip.mp4 clip_start dur "src.wav a b [lo hi]" ...

lo/hi (seconds on the shot timeline) bound where a piece may start. Prints place.py specs.
"""
import subprocess
import sys

import numpy as np

HOP = 0.01


def env(path, a=None, b=None, tempo=1.0):
    cmd = ["ffmpeg", "-loglevel", "error"] + (["-ss", str(a), "-to", str(b)] if a is not None else []) + ["-i", path]
    if tempo != 1.0:
        cmd += ["-af", f"atempo={tempo}"]
    cmd += ["-ar", "16000", "-ac", "1", "-f", "f32le", "-"]
    x = np.frombuffer(subprocess.run(cmd, capture_output=True, check=True).stdout, np.float32)
    h = int(16000 * HOP)
    n = len(x) // h
    db = 20 * np.log10(np.sqrt(np.mean(x[:n * h].reshape(n, h) ** 2, axis=1)) + 1e-6)
    v = np.clip((db - (db.max() - 35)) / 25, 0, 1)  # 0 = silence, 1 = loud speech
    return np.convolve(v, np.ones(5) / 5, "same")


clip, start, dur = sys.argv[1], float(sys.argv[2]), float(sys.argv[3])
E = env(clip, start, start + dur)
pieces = []
for s in sys.argv[4:]:
    p = s.split()
    pieces.append((p[0], float(p[1]), float(p[2]), float(p[3]) if len(p) > 3 else 0.0,
                   float(p[4]) if len(p) > 4 else dur))
NEG = -1e9
N = len(E)
GAP = 3  # 30 ms between pieces
prev = np.zeros(N + 1)  # best score with the previous piece ending at or before index e
choice = []
for src, a, b, lo, hi in pieces:
    cur = np.full(N + 1, NEG)
    arg = {}
    for tempo in np.arange(0.85, 1.36, 0.05):
        tempo = round(float(tempo), 2)
        P = env(src, a, b, tempo)
        L = len(P)
        for o in range(int(lo / HOP), min(int(hi / HOP), N - L) + 1):
            before = prev[max(0, o - GAP)] if o - GAP >= 0 else (prev[0] if o == 0 else prev[0])
            if before <= NEG / 2:
                continue
            seg = E[o:o + L]
            sc = np.minimum(seg, P).sum() - 0.8 * (P * (1 - seg)).sum() - 2.0 * abs(tempo - 1.0) * P.sum()
            e = o + L
            if before + sc > cur[e]:
                cur[e] = before + sc
                arg[e] = (o, tempo, L)
    choice.append(arg)
    prev = np.maximum.accumulate(cur)
    prev_arg = cur
    choice[-1] = (arg, cur)
# backtrack
e = int(np.argmax(prev))
out = []
for k in range(len(pieces) - 1, -1, -1):
    arg, cur = choice[k]
    # the latest end <= e that holds this piece's best
    best_e = max((x for x in arg if x <= e), key=lambda x: (cur[x], x))
    o, tempo, L = arg[best_e]
    out.append((k, o, tempo, L))
    e = o - GAP
for k, o, tempo, L in reversed(out):
    src, a, b, _, _ = pieces[k]
    print(f'"{src} {a} {b} {o * HOP:.2f} {tempo}"  # ends {(o + L) * HOP:.2f}')
