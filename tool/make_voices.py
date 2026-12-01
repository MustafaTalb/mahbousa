"""Generate character voice clips.

Usage: python3 tool/make_voices.py <out_dir> [piper_model.onnx] [laughs_dir]

1) Natural neural voices (Microsoft, via the open-source edge-tts package).
2) Falls back to the free Piper Arabic voice (ar_JO-kareem, MIT) if a line fails.
3) Demon characters get deeper pitch, echo and layering with ffmpeg.
4) Evil laughs (CC0, OpenGameArt) are processed per demon if present.
"""
import asyncio
import json
import subprocess
import sys
import wave
from pathlib import Path

out_dir = Path(sys.argv[1])
piper_model = sys.argv[2] if len(sys.argv) > 2 else None
laughs_dir = Path(sys.argv[3]) if len(sys.argv) > 3 else None
out_dir.mkdir(parents=True, exist_ok=True)
data = json.loads(Path("assets/data/lines.json").read_text(encoding="utf-8"))
SR = 44100


def pitch(semitones):
    f = 2 ** (semitones / 12.0)
    return f"asetrate={int(SR * f)},aresample={SR},atempo={min(2.0, max(0.5, 1 / f)):.4f}"


def run_ffmpeg(args):
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", *args], check=True)


def apply_fx(src, dst, fx, extra_pitch=0.0, tempo=1.0, max_len=None):
    tail = "loudnorm=I=-15:TP=-1.5:LRA=11"
    pre = f"aresample={SR}"
    if extra_pitch:
        pre += "," + pitch(extra_pitch)
    if tempo != 1.0:
        pre += f",atempo={tempo:.4f}"
    trim = f",atrim=0:{max_len},afade=t=out:st={max_len - 0.4}:d=0.4" if max_len else ""
    if fx == "imp":
        af = f"{pre},{pitch(2)},aecho=0.6:0.4:35:0.25{trim},{tail}"
        args = ["-i", str(src), "-af", af]
    elif fx == "marid":
        af = f"{pre},{pitch(-3)},bass=g=4,aecho=0.8:0.75:70|140:0.35|0.2{trim},{tail}"
        args = ["-i", str(src), "-af", af]
    elif fx == "shaitan":
        fc = (f"[0]{pre},asplit=2[a][b];"
              f"[a]{pitch(-4)}[a1];"
              f"[b]{pitch(-12)},volume=0.55[b1];"
              f"[a1][b1]amix=inputs=2:normalize=0,bass=g=5,"
              f"aecho=0.8:0.85:90|180|300:0.4|0.3|0.2{trim},{tail}[out]")
        args = ["-i", str(src), "-filter_complex", fc, "-map", "[out]"]
    else:
        af = f"{pre},silenceremove=start_periods=1:start_threshold=-45dB{trim},{tail}"
        args = ["-i", str(src), "-af", af]
    run_ffmpeg([*args, "-ar", "32000", "-ac", "1", "-c:a", "libvorbis", "-q:a", "4", str(dst)])


async def edge_line(text, cfg, path):
    import edge_tts
    comm = edge_tts.Communicate(text, cfg["voice"], rate=cfg["rate"], pitch=cfg["pitch"])
    await comm.save(str(path))


piper_voice = None


def piper_line(text, path):
    global piper_voice
    if piper_voice is None:
        from piper import PiperVoice
        piper_voice = PiperVoice.load(piper_model)
    with wave.open(str(path), "wb") as wf:
        if hasattr(piper_voice, "synthesize_wav"):
            piper_voice.synthesize_wav(text, wf)
        else:
            piper_voice.synthesize(text, wf)


async def main():
    edge_ok = 0
    piper_ok = 0
    for line in data["lines"]:
        ch = data["characters"][line["character"]]
        out = out_dir / f"{line['id']}.ogg"
        tmp = Path("/tmp") / f"{line['id']}.mp3"
        try:
            await edge_line(line["text"], ch["edge"], tmp)
            apply_fx(tmp, out, ch.get("fx", "none"))
            edge_ok += 1
            continue
        except Exception as e:  # noqa: BLE001
            print("edge failed", line["id"], e)
        if piper_model:
            try:
                wav = Path("/tmp") / f"{line['id']}.wav"
                piper_line(line.get("say") or line["text"], wav)
                apply_fx(wav, out, ch.get("fx", "none"), extra_pitch=ch["pitch"] if ch.get("fx", "none") == "none" else 0, tempo=ch["tempo"])
                piper_ok += 1
            except Exception as e:  # noqa: BLE001
                print("piper failed", line["id"], e)
    print(f"voices: edge={edge_ok} piper={piper_ok} total={len(data['lines'])}")

    if laughs_dir and laughs_dir.exists():
        prefs = {
            "imp": ["laugh-evil-1.ogg", "evil_laugh_02.ogg"],
            "marid": ["evil_laugh3-filtered.ogg", "evil_laugh_02.ogg", "laugh-evil-1.ogg"],
            "shaitan": ["qubodupevillaughter.flac", "evil_laugh3-filtered.ogg", "laugh-evil-1.ogg"],
        }
        for demon, names in prefs.items():
            for n in names:
                src = laughs_dir / n
                if src.exists() and src.stat().st_size > 1000:
                    try:
                        extra = {"imp": 3.0, "marid": -1.0, "shaitan": -2.0}[demon]
                        apply_fx(src, out_dir / f"laugh_{demon}.ogg", demon, extra_pitch=extra, max_len=3.2)
                        print("laugh", demon, "<-", n)
                        break
                    except Exception as e:  # noqa: BLE001
                        print("laugh failed", demon, n, e)


asyncio.run(main())
