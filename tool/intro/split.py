#!/usr/bin/env python3
"""Awad-style diagonal split: the speaking character's clip on one side, the other caller reacting on the other
(a ping-pong loop of a quiet moment), the divider slides in, subtitles drawn over the whole frame.

  python3 tool/intro/split.py out.mp4 voice.wav dur side \
      "active.mp4 start dx" "passive.mp4 start loop_len dx" ["t0 t1 subtitle" ...] [--lang en]

side = which side the active speaker is on (L or R); dx shifts a clip inside its panel (px, 1280 frame).
"""
import subprocess
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

W, H, FPS, Z = 1280, 720, 24, 1.0
args = sys.argv[1:]
lang = "ar"
if "--lang" in args:
    k = args.index("--lang"); lang = args[k + 1]; del args[k:k + 2]
out, voice, dur, side = args[0], args[1], float(args[2]), args[3]
act = args[4].split(); pas = args[5].split()
subs = [s.split(" ", 2) for s in args[6:]]
N = int(round(dur * FPS))
CW, CH = int(W * Z), int(H * Z)


def frames(path, start, count):
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-ss", str(start), "-i", path, "-frames:v", str(count),
                          "-vf", f"scale={CW}:{CH}:flags=lanczos,fps={FPS}", "-f", "rawvideo", "-pix_fmt", "rgb24",
                          "-"], capture_output=True, check=True).stdout
    a = np.frombuffer(raw, np.uint8).reshape(-1, CH, CW, 3)
    return a


A = frames(act[0], float(act[1]), N)
loop = frames(pas[0], float(pas[1]), int(float(pas[2]) * FPS))
P = np.concatenate([loop, loop[::-1]])
font = ImageFont.truetype("/home/user/mahbousa/assets/fonts/" + ("ArefRuqaa-Bold.ttf" if lang == "ar"
                          else "IMFellEnglish-Regular.ttf"), 46 if lang == "ar" else 44)
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
SLOPE = 0.28


def place(img, centre_x):
    """The clip frame (centred on its own middle) put with its middle at centre_x."""
    canvas = np.zeros((H, W, 3), np.float32)
    x0 = int(centre_x - CW / 2); y0 = int((H - CH) / 2)
    sx0, dx0 = max(0, -x0), max(0, x0)
    w = min(CW - sx0, W - dx0)
    canvas[:, dx0:dx0 + w] = img[-y0:-y0 + H, sx0:sx0 + w]
    return canvas


enc = subprocess.Popen(["ffmpeg", "-loglevel", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}",
                        "-r", str(FPS), "-i", "-", "-i", voice, "-filter_complex", "[1:a]volume=1.6,apad[a]",
                        "-map", "0:v", "-map", "[a]", "-t", f"{dur}", "-c:v", "libx264", "-crf", "18", "-pix_fmt",
                        "yuv420p", "-c:a", "aac", "-b:a", "160k", out], stdin=subprocess.PIPE)
for i in range(N):
    t = i / FPS
    s = min(1.0, t / 0.35); s = 1 - (1 - s) ** 3        # slide-in ease-out
    a_img = A[min(i, len(A) - 1)].astype(np.float32)
    p_img = P[i % len(P)].astype(np.float32) * 0.72       # the listener a little darker
    left_c, right_c = W * 0.27, W * 0.73
    if side == "L":
        L, R, ldx, rdx = a_img, p_img, float(act[2]), float(pas[3])
    else:
        L, R, ldx, rdx = p_img, a_img, float(pas[3]), float(act[2])
    # the new panel slides in from its own side
    off = (1 - s) * W * 0.6
    if side == "L":
        left = place(L, left_c + ldx - off); right = place(R, right_c + rdx)
        bx = W / 2 - off
    else:
        left = place(L, left_c + ldx); right = place(R, right_c + rdx + off)
        bx = W / 2 + off
    edge = bx + SLOPE * (H / 2 - yy)
    m = np.clip((edge - xx) / 1.5 + 0.5, 0, 1)[..., None]   # 1 = left panel
    img = left * m + right * (1 - m)
    d = np.abs(xx - edge)
    img += (np.clip(1 - d / 4, 0, 1) * 1.0 + np.exp(-(d / 14) ** 2) * 0.35)[..., None] * np.array([235, 205, 150])
    im = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))
    dr = ImageDraw.Draw(im)
    for t0, t1, text in subs:
        if float(t0) <= t <= float(t1):
            dr.text((W / 2, H - 62), text, font=font, anchor="mm", fill=(240, 228, 200), stroke_width=4,
                    stroke_fill=(0, 0, 0), **({"direction": "rtl", "language": "ar"} if lang == "ar" else {}))
    enc.stdin.write(im.tobytes())
enc.stdin.close(); enc.wait()
print(out)
