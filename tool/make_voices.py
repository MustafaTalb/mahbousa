"""Generate character voice clips.

Usage: python3 tool/make_voices.py <out_dir> [piper_model.onnx] [laughs_dir]

Clips that already exist in <out_dir> are kept: the committed voices come from Gemini TTS
(tool/make_voices_gemini.py); this script only fills in lines without a clip and makes
the demon laugh.

1) Natural neural voices (Microsoft, via the open-source edge-tts package), reading
   the diacritized `say` text so dialect words are pronounced right. Humans get no
   pitch shifting (that is what made them sound robotic), only gentle polish.
2) Falls back to the free Piper Arabic voice (ar_JO-kareem, MIT) if a line fails.
3) Demon characters get deeper pitch, echo and layering with ffmpeg.
4) Evil laughs (CC0, OpenGameArt) are processed per demon if present.

Prints `complete=true` to $GITHUB_OUTPUT when every line came from edge-tts and
every laugh was made, so CI only caches a full, consistent set.
"""
import os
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


def peak_gain(path, target=-1.5):
    """dB to add so the clip peaks at [target] dBFS."""
    r = subprocess.run(["ffmpeg", "-hide_banner", "-i", str(path), "-af", "volumedetect", "-f", "null", "-"],
                       capture_output=True, text=True)
    for ln in r.stderr.splitlines():
        if "max_volume:" in ln:
            return target - float(ln.split("max_volume:")[1].split("dB")[0])
    return 0.0


# Humans: trim silence at both ends, a little warmth, gentle compression and a very
# small room so the dry 24 kHz TTS sounds less "digital". No pitch tricks.
HUMAN = ("silenceremove=start_periods=1:start_threshold=-45dB,areverse,"
         "silenceremove=start_periods=1:start_threshold=-45dB,areverse,"
         "highpass=f=70,equalizer=f=180:t=q:w=1:g=2,equalizer=f=3500:t=q:w=1.2:g=1.5,"
         "acompressor=threshold=-20dB:ratio=2.5:attack=5:release=90:makeup=2,"
         "aecho=0.9:0.5:18|31:0.10|0.06,"
         "apad=pad_dur=0.12")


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
        # Two passes: polish to a wav, then set the peak level (loudnorm pumps on short clips).
        mid = Path(str(dst) + ".wav")
        run_ffmpeg(["-i", str(src), "-af", f"{pre},{HUMAN}{trim}", "-ac", "1", str(mid)])
        g = peak_gain(mid)
        run_ffmpeg(["-i", str(mid), "-af", f"volume={g:.2f}dB", "-ar", "32000", "-ac", "1",
                    "-c:a", "libvorbis", "-q:a", "5", str(dst)])
        mid.unlink()
        return
    run_ffmpeg([*args, "-ar", "32000", "-ac", "1", "-c:a", "libvorbis", "-q:a", "4", str(dst)])


async def edge_line(text, cfg, path):
    import edge_tts
    last = None
    for voice in [cfg["voice"], cfg.get("fallback")]:
        if not voice:
            continue
        for attempt in range(3):
            try:
                comm = edge_tts.Communicate(text, voice, rate=cfg["rate"], pitch=cfg["pitch"])
                await comm.save(str(path))
                if path.stat().st_size > 1000:
                    return voice
            except Exception as e:  # noqa: BLE001
                last = e
            await asyncio.sleep(1 + attempt)
    raise RuntimeError(f"edge-tts failed: {last}")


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
    kept = 0
    for line in data["lines"]:
        ch = data["characters"][line["character"]]
        out = out_dir / f"{line['id']}.ogg"
        if out.exists():  # committed Gemini voice (make_voices_gemini.py): keep it
            kept += 1
            continue
        tmp = Path("/tmp") / f"{line['id']}.mp3"
        try:
            voice = await edge_line(line.get("say") or line["text"], ch["edge"], tmp)
            if voice != ch["edge"]["voice"]:
                print("used fallback voice", voice, "for", line["id"])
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
    print(f"voices: kept={kept} edge={edge_ok} piper={piper_ok} total={len(data['lines'])}")
    laughs = 0
    prefs = {
        "shaitan": ["qubodupevillaughter.flac", "evil_laugh3-filtered.ogg", "laugh-evil-1.ogg"],
    }

    if laughs_dir and laughs_dir.exists():
        for demon, names in prefs.items():
            for n in names:
                src = laughs_dir / n
                if src.exists() and src.stat().st_size > 1000:
                    try:
                        extra = {"shaitan": -2.0}[demon]
                        apply_fx(src, out_dir / f"laugh_{demon}.ogg", demon, extra_pitch=extra, max_len=3.2)
                        print("laugh", demon, "<-", n)
                        laughs += 1
                        break
                    except Exception as e:  # noqa: BLE001
                        print("laugh failed", demon, n, e)

    complete = kept + edge_ok == len(data["lines"]) and laughs == len(prefs)
    print("complete:", complete)
    gh_out = os.environ.get("GITHUB_OUTPUT")
    if gh_out:
        with open(gh_out, "a") as f:
            f.write(f"complete={'true' if complete else 'false'}\n")


asyncio.run(main())
