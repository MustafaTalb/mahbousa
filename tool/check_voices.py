#!/usr/bin/env python3
"""Check voice clips against their lines: Gemini transcribes every clip on its own (one request per clip, so a
transcript can never land on the wrong clip) and the words are compared with the line.

  python3 tool/check_voices.py [--lang en|ar] [character | line id ...]

Prints each clip (ok / BAD), then the bad ids and a ready --redo command. Results are cached in
tool/voices_raw/check-<lang>.json by file content, so a re-run only asks about changed clips.
"""
import base64
import difflib
import hashlib
import json
import os
import re
import subprocess
import sys
import time
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
KEY = os.environ.get("GEMINI_API_KEY", "injected-by-proxy")
MODELS = ["gemini-3.5-transcribe", "gemini-2.5-flash", "gemini-3.7-flash", "gemini-3.6-flash",
          "gemini-3.5-flash-lite", "gemini-3.1-flash-lite", "gemini-2.5-flash-lite"]


def transcribe(path, lang):
    wav = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", str(path), "-ar", "16000", "-ac", "1", "-f", "wav",
                          "-"], capture_output=True, check=True).stdout
    body = {"contents": [{"parts": [
        {"text": f"Transcribe this {lang} audio exactly, every word as spoken. Output only the words."},
        {"inline_data": {"mime_type": "audio/wav", "data": base64.b64encode(wav).decode()}}]}]}
    last = None
    for attempt in range(5):
        for model in MODELS:
            req = urllib.request.Request(
                f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent",
                data=json.dumps(body).encode(), headers={"Content-Type": "application/json", "x-goog-api-key": KEY})
            try:
                d = json.load(urllib.request.urlopen(req, timeout=120))
                parts = d["candidates"][0].get("content", {}).get("parts", [])
                return parts[0]["text"].strip() if parts else ""
            except Exception as e:  # noqa: BLE001
                last = f"{model}: {e!r}"
        time.sleep(20 * (attempt + 1))
    raise RuntimeError(last)


def words(t, lang):
    if lang == "en":
        t = re.sub(r"[^a-z0-9\s]", " ", t.lower().replace("'", "").replace("-", ""))
        return [w for w in t.split() if not re.fullmatch(r"(ha|he|mu|hm)+h?", w)]
    t = re.sub(r"[ً-ْٰـ]", "", t)
    t = re.sub(r"[أإآ]", "ا", t).replace("ى", "ي").replace("ة", "ه")
    t = re.sub(r"[^ء-ي\s]", " ", t)
    return [w for w in t.split() if not re.fullmatch(r"(ها|هه|ه)+", w)]


def main():
    args = sys.argv[1:]
    lang = "en"
    if "--lang" in args:
        k = args.index("--lang")
        lang = args[k + 1]
        del args[k:k + 2]
    data = json.loads((ROOT / "assets/data/lines.json").read_text())
    lines = data if isinstance(data, list) else data["lines"]
    folder = ROOT / ("assets/voices_en" if lang == "en" else "assets/voices")
    cache_path = ROOT / f"tool/voices_raw/check-{lang}.json"
    cache = json.loads(cache_path.read_text()) if cache_path.exists() else {}
    todo = []
    for ln in lines:
        lid = ln["id"]
        text = ln.get("text_en") if lang == "en" else ln.get("say") or ln.get("text")
        if lid.startswith("laugh_") or not text:
            continue
        if args and ln["character"] not in args and lid not in args:
            continue
        f = folder / f"{lid}.ogg"
        if not f.exists():
            print("MISSING", lid)
            continue
        todo.append((lid, text, f, hashlib.sha1(f.read_bytes()).hexdigest()[:16]))
    name = "English" if lang == "en" else "Levantine Arabic"

    def heard(item):
        lid, _, f, h = item
        if cache.get(lid, {}).get("hash") != h:
            cache[lid] = {"hash": h, "heard": transcribe(f, name)}
        return cache[lid]["heard"]

    bad = []
    try:
        with ThreadPoolExecutor(4) as pool:
            for (lid, text, f, _), got in zip(todo, pool.map(heard, todo)):
                want, hw = words(text, lang), words(got, lang)
                sm = difflib.SequenceMatcher(None, want, hw, autojunk=False)
                hit = sum(b.size for b in sm.get_matching_blocks())
                rec, extra = hit / max(1, len(want)), len(hw) - hit
                flag = rec < 0.75 or extra >= 3
                if flag:
                    bad.append(lid)
                print(f"{'BAD ' if flag else 'ok  '}{lid}: {rec:.2f} +{extra}  heard: {got}  | {text}", flush=True)
    finally:
        cache_path.write_text(json.dumps(cache, ensure_ascii=False, indent=0))
    print(f"\n{len(bad)} bad of {len(todo)}")
    if bad:
        print("redo: python3 tool/make_voices_gemini.py" + (" --lang en" if lang == "en" else "") + " --redo "
              + " ".join(bad))


if __name__ == "__main__":
    main()
