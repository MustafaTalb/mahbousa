"""Replace synthesized dice/checker sounds with real recordings from Kenney's
Casino Audio pack (CC0). Usage: python3 tool/use_real_sounds.py <unzipped_dir> <assets/sounds>"""
import re
import subprocess
import sys
from pathlib import Path

src, dst = Path(sys.argv[1]), Path(sys.argv[2])
files = sorted(src.rglob("*.ogg"))


def find(*keys):
    out = []
    for f in files:
        name = re.sub(r"[^a-z]", "", f.stem.lower())
        if any(k in name for k in keys):
            out.append(f)
    return out


def ff(args):
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", *args], check=True)


throws = find("dicethrow")
if len(throws) >= 2:
    # two dice: mix two different throws with a small offset
    ff(["-i", str(throws[0]), "-i", str(throws[1]), "-filter_complex",
        "[1]adelay=70|70[b];[0][b]amix=inputs=2:normalize=0,loudnorm=I=-14:TP=-1",
        "-ar", "44100", "-ac", "1", str(dst / "dice.wav")])
    print("dice <-", throws[0].name, "+", throws[1].name)
elif throws:
    ff(["-i", str(throws[0]), "-ar", "44100", "-ac", "1", str(dst / "dice.wav")])
    print("dice <-", throws[0].name)

lay = find("chiplay", "chipscollide", "chipcollide")
if lay:
    ff(["-i", str(lay[0]), "-af", "loudnorm=I=-14:TP=-1", "-ar", "44100", "-ac", "1",
        str(dst / "move.wav")])
    print("move <-", lay[0].name)

stack = find("chipsstack", "chipstack")
if stack:
    ff(["-i", str(stack[0]), "-af", "loudnorm=I=-15:TP=-1", "-ar", "44100", "-ac", "1",
        str(dst / "bearoff.wav")])
    print("bearoff <-", stack[0].name)

if not (throws or lay or stack):
    print("no matching files; keeping synthesized sounds")
