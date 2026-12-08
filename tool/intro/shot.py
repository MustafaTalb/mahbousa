# shot.py clip start dur track.wav music out.mp4 "t0 t1 text" ...  -> preview with subtitles
import sys, subprocess
from PIL import Image, ImageDraw, ImageFont
clip, start, dur, track, music, out = sys.argv[1:7]
subs = [s.split(" ", 2) for s in sys.argv[7:]]
fa = ImageFont.truetype('/home/user/mahbousa/assets/fonts/ArefRuqaa-Bold.ttf', 34)
fe = ImageFont.truetype('/home/user/mahbousa/assets/fonts/IMFellEnglish-Regular.ttf', 32)
inputs, chain, last = ["-ss", start, "-t", dur, "-i", clip], "", "[0:v]"
for k, (a, b, t) in enumerate(subs):
    im = Image.new('RGBA', (864, 480), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    ar = any('\u0600' <= ch <= '\u06ff' for ch in t)
    d.text((432, 432), t, font=fa if ar else fe, anchor='mm', fill=(240, 228, 200), stroke_width=3,
           stroke_fill=(0, 0, 0), **({'direction': 'rtl', 'language': 'ar'} if ar else {}))
    p = f"{out}.sub{k}.png"; im.save(p); inputs += ["-i", p]
    chain += f"{last}[{k + 1}:v]overlay=enable='between(t,{a},{b})'[v{k}];"; last = f"[v{k}]"
n = len(subs)
inputs += ["-i", track, "-i", music]
chain += f"[{n + 1}:a]volume=1.6[vo];[{n + 2}:a]volume=0.25,afade=t=in:d=0.5[m];[vo][m]amix=inputs=2:duration=first:normalize=0[a]"
subprocess.run(["ffmpeg", "-loglevel", "error", "-y", *inputs, "-filter_complex", chain, "-map", last, "-map", "[a]",
                "-t", dur, "-c:v", "libx264", "-crf", "20", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "128k", out],
               check=True)
