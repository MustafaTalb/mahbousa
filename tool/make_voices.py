"""Generate character voice clips with the free Piper Arabic voice (ar_JO-kareem, MIT).

Usage: python3 tool/make_voices.py <model.onnx> <out_dir>
Reads assets/data/lines.json; writes <out_dir>/<id>.ogg
Each character gets its own pitch and tempo using ffmpeg.
"""
import json
import subprocess
import sys
import wave
from pathlib import Path

from piper import PiperVoice

model, out_dir = sys.argv[1], Path(sys.argv[2])
out_dir.mkdir(parents=True, exist_ok=True)
data = json.loads(Path("assets/data/lines.json").read_text(encoding="utf-8"))
voice = PiperVoice.load(model)
rate = voice.config.sample_rate

for line in data["lines"]:
    ch = data["characters"][line["character"]]
    tmp = Path("/tmp") / f"{line['id']}.wav"
    with wave.open(str(tmp), "wb") as wf:
        if hasattr(voice, "synthesize_wav"):
            voice.synthesize_wav(line["say"], wf)
        else:
            voice.synthesize(line["say"], wf)
    factor = 2 ** (ch["pitch"] / 12.0)
    tempo = ch["tempo"] / factor
    tempo = min(2.0, max(0.5, tempo))
    filters = (
        f"asetrate={int(rate * factor)},aresample={rate},atempo={tempo:.4f},"
        "silenceremove=start_periods=1:start_threshold=-45dB,"
        "loudnorm=I=-16:TP=-1.5:LRA=11"
    )
    out = out_dir / f"{line['id']}.ogg"
    subprocess.run(
        ["ffmpeg", "-y", "-loglevel", "error", "-i", str(tmp), "-af", filters,
         "-ar", "22050", "-ac", "1", "-c:a", "libvorbis", "-q:a", "4", str(out)],
        check=True,
    )
    print("ok", out.name)
print("done", len(data["lines"]))
