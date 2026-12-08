#!/usr/bin/env python3
"""Film lines in the game's own voice: same prompt builder, model order and HUMAN/DEMON filter as
tool/make_voices_gemini.py, one request per character, cut at the silences between lines.

  python3 tool/intro/film_voices.py <out_dir> <character> [--lang en] "event|line" ...

Writes <out_dir>/<character>_<lang>_<n>.wav (24 kHz mono, filtered) for every line, in order.
"""
import subprocess
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
args = sys.argv[1:]
lang = "ar"
if "--lang" in args:
    k = args.index("--lang"); lang = args[k + 1]; del args[k:k + 2]
    sys.argv += ["--lang", lang]  # make_voices_gemini reads LANG from argv
import make_voices_gemini as m  # noqa: E402

out, cid, specs = Path(args[0]), args[1], args[2:]
FILM_MOOD = {
    "gossip": "excited, gossiping on the telephone with a sly grin",
    "chuckle": "a short sly chuckle",
    "fedup": "fed up and shouting into the telephone at a silly friend",
    "invite": "turning to the viewer, pointing at them, creepy sly grin, inviting and eerie",
    "hungry": "greedy and delighted on the telephone, licking her lips",
    "eager": "eager, just climbed out of the soil, low and cruelly amused",
    "hurry": "very impatient, tapping his pocket watch, fast",
}
m.EVENT_MOOD.update(FILM_MOOD)
lines = []
for s in specs:
    ev, text = s.split("|", 1)
    lines.append({"id": f"film_{len(lines)}", "event": ev, "text": text, "text_en": text})
model, pcm = m.tts(m.prompt(cid, lines), m.DATA["characters"][cid]["gemini"]["voice"])
print("model", model, f"{len(pcm) / m.SR:.1f}s", flush=True)
raw = out / f"{cid}_{lang}_raw.wav"
subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "s16le", "-ar", str(m.SR), "-ac", "1", "-i", "-",
                str(raw)], input=pcm.tobytes(), check=True)
# split at the long silences between lines
x = pcm.astype(np.float32) / 32768
hop = m.SR // 50
n = len(x) // hop
db = 20 * np.log10(np.sqrt(np.mean(x[:n * hop].reshape(n, hop) ** 2, axis=1)) + 1e-9)
loud = db > db.max() - 40
segs, start, quiet = [], None, 0
for i, v in enumerate(loud):
    if v:
        if start is None:
            start = i
        quiet = 0
    elif start is not None:
        quiet += 1
        if quiet >= 40:  # 0.8 s of silence ends a line
            segs.append((start, i - quiet + 1)); start = None
if start is not None:
    segs.append((start, n))
print("pieces", len(segs), "lines", len(lines))
if len(segs) != len(lines):
    print("MISMATCH: kept raw only", raw); sys.exit(2)
demon = m.DATA["characters"][cid].get("fx") == "shaitan"
for k, (a, b) in enumerate(segs):
    piece = m.tidy(pcm[max(0, a - 3) * hop:min(n, b + 4) * hop])
    dst = out / f"{cid}_{lang}_{k}.wav"
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "s16le", "-ar", str(m.SR), "-ac", "1", "-i", "-",
                    "-af", m.DEMON if demon else m.HUMAN, "-ar", str(m.SR), str(dst)], input=piece.tobytes(),
                   check=True)
    print(k, f"{(b - a) * 0.02:.2f}s", lines[k]["text"])
