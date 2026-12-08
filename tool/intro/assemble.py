#!/usr/bin/env python3
"""Join the shots into the film and mix it: voices (from the shot files), assets/music/bg.ogg ducked under them,
thunder on the opening lightning, a drone under the eyes, smash + shaitan's laugh on the logo.

  python3 tool/intro/assemble.py out.mp4 sfx_dir s1.mp4 ... s9.mp4 logo.mp4

sfx_dir holds thunder.wav, drone.wav and laugh_shaitan.ogg. The 8th shot is the one before the eyes (music fades
out there), the 9th is the eyes.
"""
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
out, sfx, shots = sys.argv[1], Path(sys.argv[2]), sys.argv[3:]


def dur(p):
    return float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", p],
                                capture_output=True, text=True, check=True).stdout)


starts, t = [], 0.0
for s in shots:
    starts.append(t)
    t += dur(s)
n = len(shots)
cat = out + ".cat.mkv"
inp = sum((["-i", s] for s in shots), [])
fc = "".join(f"[{i}:v]scale=1280:720:flags=lanczos,setsar=1,fps=24[v{i}];"
             f"[{i}:a]aresample=48000,aformat=channel_layouts=mono[a{i}];" for i in range(n))
fc += "".join(f"[v{i}][a{i}]" for i in range(n)) + f"concat=n={n}:v=1:a=1[v][a]"
subprocess.run(["ffmpeg", "-loglevel", "error", "-y", *inp, "-filter_complex", fc, "-map", "[v]", "-map", "[a]",
                "-c:v", "libx264", "-crf", "18", "-pix_fmt", "yuv420p", "-c:a", "pcm_s16le", cat], check=True)
s8, s9, logo = starts[n - 3], starts[n - 2], starts[n - 1]
music_end = s8 + 2.7
ms = lambda x: int(x * 1000)  # noqa: E731
fc = (f"[0:a]aresample=48000,asplit=2[vo][sc];"
      f"[1:a]aresample=48000,aformat=channel_layouts=mono,atrim=0:{music_end + 1.6:.2f},volume=0.32,"
      f"afade=t=in:d=1.5,afade=t=out:st={music_end:.2f}:d=1.6[m0];"
      f"[m0][sc]sidechaincompress=threshold=0.03:ratio=4:attack=20:release=300[mus];"
      f"[2:a]aresample=48000,volume=0.8,adelay=650[th];"
      f"[3:a]aresample=48000,volume=0.6,afade=t=out:st=6.8:d=0.2,adelay={ms(s9 + 0.4)}[dr];"
      f"[4:a]aresample=48000,aformat=channel_layouts=mono,volume=0.9,adelay={ms(logo)}[sm];"
      f"[5:a]aresample=48000,aformat=channel_layouts=mono,volume=1.1,adelay={ms(logo + 0.38)}[lg];"
      f"[vo][mus][th][dr][sm][lg]amix=inputs=6:duration=first:normalize=0,alimiter=limit=0.95[a]")
subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", cat, "-stream_loop", "2",
                "-i", str(ROOT / "assets/music/bg.ogg"), "-i", str(sfx / "thunder.wav"), "-i", str(sfx / "drone.wav"),
                "-i", str(ROOT / "assets/sounds/smash.wav"), "-i", str(sfx / "laugh_shaitan.ogg"),
                "-filter_complex", fc, "-map", "0:v", "-map", "[a]", "-c:v", "copy", "-c:a", "aac", "-b:a", "160k",
                "-ac", "2", out], check=True)
Path(cat).unlink()
print(out, f"{t:.1f}s", "starts", " ".join(f"{x:.2f}" for x in starts))
