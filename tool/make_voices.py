#!/usr/bin/env python3
"""Character voice clips with Gemini TTS (assets/voices/*.ogg, committed).

    python3 tool/make_voices.py [out_dir]          # default assets/voices

Reads assets/data/lines.json: `characters` (Gemini voice, style, fx) and `lines`
(the diacritized `say` text is spoken). Also makes one evil laugh per demon
(laugh_<id>.ogg). Existing files are skipped, so a run stopped by the free-tier
quota just continues next time; delete a file to regenerate it.

The API key is not read by this script: in the agent sandbox the network proxy adds
the `x-goog-api-key` header. Elsewhere, set GEMINI_API_KEY.
"""
import base64
import json
import os
import pathlib
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.request

# Each character is pinned to one model (lines.json `model`) so its voice stays the same.
# Every model has its own small free daily quota; characters on an exhausted model wait
# for the next run. assets/voices/models.json records which model made each clip.
URL = "https://generativelanguage.googleapis.com/v1beta/models/{}:generateContent"
PACE = 1.12  # a little faster than Gemini's default delivery (pitch kept)
LAUGH = {"imp": "a short high-pitched mischievous giggle", "marid": "a short booming evil laugh",
         "shaitan": "a short slow, deep, menacing evil laugh"}


class QuotaExhausted(Exception):
    pass


def tts(prompt, voice, model):
    """Returns (audio bytes, mime type): WAV, or raw 16-bit PCM at 24 kHz."""
    body = {"contents": [{"parts": [{"text": prompt}]}],
            "generationConfig": {"responseModalities": ["AUDIO"],
                                 "speechConfig": {"voiceConfig": {"prebuiltVoiceConfig": {"voiceName": voice}}}}}
    headers = {"Content-Type": "application/json"}
    if os.environ.get("GEMINI_API_KEY"):
        headers["x-goog-api-key"] = os.environ["GEMINI_API_KEY"]
    req = urllib.request.Request(URL.format(model), data=json.dumps(body).encode(), headers=headers)
    for attempt in range(6):
        try:
            with urllib.request.urlopen(req, timeout=120) as r:
                part = json.load(r)["candidates"][0]["content"]["parts"][0]["inlineData"]
            return base64.b64decode(part["data"]), part.get("mimeType", "")
        except urllib.error.HTTPError as e:
            msg = e.read().decode(errors="replace")
            if e.code == 429:
                if "PerDay" in msg or "per day" in msg.lower():
                    raise QuotaExhausted() from e
                time.sleep(15 * (attempt + 1))  # per-minute limit
                continue
            if e.code >= 500:
                time.sleep(5)
                continue
            raise RuntimeError(f"HTTP {e.code}: {msg[:300]}") from e
    raise QuotaExhausted()


def encode(audio, mime, out, fx):
    """Audio -> trimmed, slightly faster, peak-normalized ogg; demons get a little room."""
    with tempfile.TemporaryDirectory() as tmp:
        raw = pathlib.Path(tmp) / "a.audio"
        raw.write_bytes(audio)
        src = ["-i", str(raw)] if "wav" in mime.lower() else ["-f", "s16le", "-ar", "24000", "-ac", "1", "-i", str(raw)]
        chain = ("silenceremove=start_periods=1:start_threshold=-45dB,areverse,"
                 "silenceremove=start_periods=1:start_threshold=-45dB,areverse,"
                 f"atempo={PACE}")
        if fx == "demon":
            chain += ",bass=g=3,aecho=0.8:0.5:60|110:0.25|0.15"
        chain += ",alimiter=limit=0.89,apad=pad_dur=0.1"
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", *src, "-af", chain, "-ar", "24000", "-ac", "1",
                        "-c:a", "libvorbis", "-q:a", "5", str(out)], check=True)


def main():
    out_dir = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "assets/voices")
    out_dir.mkdir(parents=True, exist_ok=True)
    data = json.loads(pathlib.Path("assets/data/lines.json").read_text(encoding="utf-8"))
    cast = data["characters"]
    jobs = []
    for line in data["lines"]:
        c = cast[line["character"]]
        text = line.get("say") or line["text"]
        prompt = (f"Say this as {c['style']}, at a brisk, natural pace. Pronounce it as Levantine colloquial "
                  f"Arabic, not Modern Standard Arabic: {text}")
        jobs.append((out_dir / f"{line['id']}.ogg", prompt, c["voice"], c["fx"], c["model"]))
    for demon, laugh in LAUGH.items():
        c = cast[demon]
        jobs.append((out_dir / f"laugh_{demon}.ogg", f"Perform only {laugh}, no words, as {c['style']}.", c["voice"], c["fx"], c["model"]))
    manifest_path = out_dir / "models.json"
    manifest = json.loads(manifest_path.read_text()) if manifest_path.exists() else {}
    todo = [j for j in jobs if not j[0].exists() or manifest.get(j[0].stem) != j[4]]
    print(f"{len(jobs) - len(todo)} done, {len(todo)} to make", flush=True)
    made = 0
    exhausted = set()
    for out, prompt, voice, fx, model in todo:
        if model in exhausted:
            continue
        try:
            audio, mime = tts(prompt, voice, model)
        except QuotaExhausted:
            print(f"daily quota of {model} reached", flush=True)
            exhausted.add(model)
            continue
        encode(audio, mime, out, fx)
        manifest[out.stem] = model
        manifest_path.write_text(json.dumps(dict(sorted(manifest.items())), indent=1))
        made += 1
        print("ok", model, out.name, flush=True)
    left = sum(1 for j in jobs if not j[0].exists() or manifest.get(j[0].stem) != j[4])
    print(f"made {made}, left {left}")
    sys.exit(0 if left == 0 else 3)


if __name__ == "__main__":
    main()
