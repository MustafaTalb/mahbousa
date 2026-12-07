#!/usr/bin/env python3
"""Character voice clips with Gemini TTS (expressive, natural Levantine delivery).

    python3 tool/make_voices_gemini.py [character ...] [--force]   # default: every character
    python3 tool/make_voices_gemini.py --lang en [...]               # English clips from "text_en"

Characters whose clips all exist are skipped, so after a quota error just run it again
(the next day): it continues where it stopped. --force regenerates whole characters;
--redo <line id> ... regenerates only those lines (one request per character).

Needs network access to generativelanguage.googleapis.com with an API key (the agent
sandbox injects it; locally set GEMINI_API_KEY). Writes assets/voices/<line id>.ogg and
is meant to be run by hand: the clips are committed, CI only fills in lines that have
no clip yet (edge-tts, see make_voices.py).

One request per character reads all of that character's lines with pauses between them,
so the voice and acting stay consistent and the free tier's request limits are enough.
The audio is cut at every pause, a Gemini text model transcribes the pieces (one request),
and the pieces are matched to the lines by text; nothing is written unless every line
is recognised.
Voice name and acting direction per character live in lines.json under "gemini".
"""
import base64
import difflib
import json
import os
import re
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.request
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "voices"
# English: assets/voices_en/<line id>.ogg from each line's "text_en" (--lang en).
LANG = "en" if "--lang" in sys.argv and sys.argv[sys.argv.index("--lang") + 1] == "en" else "ar"
if LANG == "en":
    OUT = ROOT / "assets" / "voices_en"
# Gemini audio not yet cut into clips (e.g. transcription failed): kept and committed as
# FLAC so a later run does not spend TTS quota on it again. Deleted once the clips exist.
RAW = ROOT / "tool" / "voices_raw"
DATA = json.loads((ROOT / "assets" / "data" / "lines.json").read_text(encoding="utf-8"))
MODELS = ["gemini-3.1-flash-tts-preview", "gemini-2.5-pro-preview-tts",
          "gemini-3.8-flash-tts", "gemini-2.5-flash-preview-tts"]
SR = 24000  # Gemini TTS returns 16-bit mono PCM at 24 kHz
KEY = os.environ.get("GEMINI_API_KEY", "injected-by-proxy")

EVENT_MOOD = {
    "pinned": "annoyed and surprised: the opponent just pinned one of his checkers",
    "gloat": "teasing and pleased: he just pinned the opponent's checker",
    "khashab_win": "triumphant and loud: he just won instantly (khashab)",
    "khashab_lose": "shocked, cannot believe it: he just lost instantly (khashab)",
    "double": "excited: he just rolled a double",
    "win": "happy and proud: he won the game",
    "lose": "disappointed but a good sport: he lost the game",
    "intro": "greeting the player at the start of the duel, in character, a little menacing or teasing",
    "ability": "confident: the character is using their special ability",
    "eat": "greedy and pleased: he just ate the opponent's pinned checker",
    "jar": "triumphant genie: he traps the opponent's checkers inside his magic lamp",
    "timeout": "impatient and mocking: the player ran out of time",
    "steal": "sly and gleeful: he takes one move of the opponent's double for himself",
    "pinned_deep": "alarmed and dramatic: his checker was pinned right next to his start point, he is close to losing by khashab",
    "pinned_light": "shrugging it off: a minor pin far from danger",
    "gloat_deep": "menacing and thrilled: he pinned a checker right next to the opponent's start point, khashab is close",
    "gloat_light": "lightly teasing: a small pin",
    "forced_release": "frustrated: the dice forced him to release a checker he had pinned close to the khashab point",
    "freed": "relieved and cheeky: his pinned checker was just set free",
    "double_2": "excited: he just rolled double twos (dubara)",
    "double_6": "thrilled: he just rolled double sixes (doshesh)",
    "sheshbesh": "delighted: he just rolled six-five (shesh besh)",
    "web": "silky and cruel: she has just woven new webs across the player's path",
    "collapse": "furious and thunderous: his bony fist has just smashed a point of the board into a pit",
    "chains": "cold, slow and cruel: chains from the abyss have just bound the player's checkers",
}

# Trimming and pause shortening happen in numpy on peak-normalised audio (see tidy()):
# a fixed dBFS silence threshold on raw TTS output cut quiet clips down to nothing.
HUMAN = ("highpass=f=70,equalizer=f=180:t=q:w=1:g=2,equalizer=f=3500:t=q:w=1.2:g=1.5,"
         "acompressor=threshold=-20dB:ratio=2.5:attack=5:release=90:makeup=2,"
         "aecho=0.9:0.5:18|31:0.10|0.06,apad=pad_dur=0.12")
# Light demon colour on top of an already deep, menacing read (heavy shifting sounds robotic).
DEMON = ("asetrate=24000*0.89,aresample=24000,atempo=1.0/0.89,"
         "bass=g=5,aecho=0.8:0.7:60|130:0.25|0.15,apad=pad_dur=0.2")
MAX_PAUSE = 0.35  # longer pauses inside a line are shortened to this (seconds)


def tidy(pcm):
    """Peak-normalise, trim the ends and shorten long pauses inside the line."""
    x = pcm.astype(np.float32)
    x *= 0.7 * 32767 / max(1.0, float(np.abs(x).max()))
    hop = SR // 50
    n = len(x) // hop
    rms = np.sqrt(np.mean((x[: n * hop] / 32768).reshape(n, hop) ** 2, axis=1) + 1e-12)
    loud = 20 * np.log10(rms) > 20 * np.log10(rms.max()) - 42
    idx = np.flatnonzero(loud)
    # the end is cut tighter (-32 dB): a faint hiss/breath after the last word sounded like static
    tail = np.flatnonzero(20 * np.log10(rms) > 20 * np.log10(rms.max()) - 32)
    first, last = max(0, idx[0] - 3), min(n, tail[-1] + 4)  # keep 60-80 ms around speech
    keep, run, limit = [], 0, int(MAX_PAUSE / 0.02)
    for i in range(first, last):
        run = 0 if loud[i] else run + 1
        if run <= limit:
            keep.append(i)
    y = np.concatenate([x[i * hop:(i + 1) * hop] for i in keep])
    f = min(len(y), int(0.06 * SR))
    y[-f:] *= np.linspace(1, 0, f)  # 60 ms fade-out, no click or hiss at the cut
    return y.astype("<i2")


def line_text(l):
    return l["text_en"] if LANG == "en" else l["text"]


def style(cid):
    """The acting direction; for English the Arabic pronunciation notes become an accent note."""
    st = DATA["characters"][cid]["gemini"]["style"]
    if LANG != "en":
        return st
    st = " ".join(x for x in re.split(r"(?<=\.)\s+", st) if "pronunciation" not in x.lower())
    accent = ("Speak English in a deep, menacing voice with a faint ancient accent."
              if DATA["characters"][cid].get("fx") == "shaitan"
              else "Speak clear, natural English." if cid == "robot"
              else "Speak natural English with a light Levantine Arabic accent.")
    return f"{st} {accent}"


def prompt(cid, lines):
    moods, start = [], 0
    for ev in dict.fromkeys(l["event"] for l in lines):
        n = sum(1 for l in lines if l["event"] == ev)
        moods.append(f"- lines {start + 1}-{start + n}: {EVENT_MOOD[ev]}" if n > 1
                     else f"- line {start + 1}: {EVENT_MOOD[ev]}")
        start += n
    body = "\n\n".join(line_text(l) if LANG == "en" else (l.get("say") or l["text"]) for l in lines)
    return (f"{style(cid)}\n"
            f"Read the {len(lines)} lines below in order, word for word exactly as written: do not change, "
            "reorder, skip or add any word. "
            "After every line stay completely silent for two full seconds before the next one. "
            "Act each line with its emotion:\n" + "\n".join(moods) +
            "\n\nLINES:\n\n" + body)


def tts(text, voice):
    body = {"contents": [{"parts": [{"text": text}]}],
            "generationConfig": {"responseModalities": ["AUDIO"],
                                 "speechConfig": {"voiceConfig": {"prebuiltVoiceConfig": {"voiceName": voice}}}}}
    last = None
    for model in MODELS:
        for attempt in range(4):
            req = urllib.request.Request(
                f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent",
                data=json.dumps(body).encode(),
                headers={"Content-Type": "application/json", "x-goog-api-key": KEY})
            try:
                d = json.load(urllib.request.urlopen(req, timeout=300))
                part = d["candidates"][0]["content"]["parts"][0]["inlineData"]
                return model, np.frombuffer(base64.b64decode(part["data"]), dtype="<i2")
            except urllib.error.HTTPError as e:
                msg = e.read().decode(errors="replace")
                last = f"{model} {e.code} {msg[:300]}"
                print("  ", last.replace("\n", " ")[:200], flush=True)
                if e.code == 429 and "PerDay" in msg:
                    break  # daily quota of this model is used up: next model
                if e.code in (429, 500, 503):
                    time.sleep(35 * (attempt + 1))
                    continue
                break
            except Exception as e:  # noqa: BLE001
                last = f"{model} {e!r}"
                print("  ", last, flush=True)
                time.sleep(10)
    raise RuntimeError(f"TTS failed: {last}")


def segments(pcm):
    """Speech pieces between pauses of 0.3 s or more, as (start, end) sample ranges."""
    x = pcm.astype(np.float32) / 32768
    hop = SR // 50  # 20 ms frames
    rms = np.sqrt(np.mean(x[: len(x) // hop * hop].reshape(-1, hop) ** 2, axis=1) + 1e-12)
    loud = 20 * np.log10(rms) > 20 * np.log10(rms.max()) - 40
    idx = np.flatnonzero(loud)
    segs, start, quiet = [], idx[0], 0
    for i in range(idx[0], idx[-1] + 1):
        if loud[i]:
            if quiet >= 15:
                segs.append((start, i - quiet))
                start = i
            quiet = 0
        else:
            quiet += 1
    segs.append((start, idx[-1] + 1))
    pad = 6  # keep 120 ms around speech
    return [(max(0, a - pad) * hop, min(len(pcm), (b + pad) * hop)) for a, b in segs]


def wav_b64(pcm):
    r = subprocess.run(["ffmpeg", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-",
                        "-f", "wav", "-"], input=pcm.tobytes(), capture_output=True, check=True)
    return base64.b64encode(r.stdout).decode()


def transcribe(pcm, segs):
    """In batches of up to 16 clips: one big request was often refused (503) or cut short."""
    n = -(-len(segs) // 16)
    size = -(-len(segs) // n)
    out = []
    for k in range(0, len(segs), size):
        out += _transcribe(pcm, segs[k:k + size])
    return out


def _transcribe(pcm, segs):
    lang, script = ("English", "English") if LANG == "en" else ("Arabic", "Arabic script")
    parts = [{"text": f"You get {len(segs)} short {lang} audio clips, in order. Transcribe each clip exactly, "
                      f"in {script}. If a clip has no words (a laugh, breath or noise), use an empty string. "
                      f"Answer with a JSON object with keys clip_1 to clip_{len(segs)}, one transcript each."}]
    for k, (a, b) in enumerate(segs, 1):
        parts += [{"text": f"Clip {k}:"}, {"inline_data": {"mime_type": "audio/wav", "data": wav_b64(pcm[a:b])}}]
    keys = [f"clip_{k}" for k in range(1, len(segs) + 1)]
    # a schema with one required key per clip: a bare array often came back with clips merged
    schema = {"type": "OBJECT", "properties": {k: {"type": "STRING"} for k in keys}, "required": keys,
              "propertyOrdering": keys}
    body = {"contents": [{"parts": parts}],
            "generationConfig": {"responseMimeType": "application/json", "responseSchema": schema}}
    last = None
    models = ["gemini-flash-latest", "gemini-3.5-flash", "gemini-3-flash-preview", "gemini-3.8-flash",
              "gemini-flash-lite-latest"]
    for attempt in range(3):
        for model in models:
            req = urllib.request.Request(
                f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent",
                data=json.dumps(body).encode(), headers={"Content-Type": "application/json", "x-goog-api-key": KEY})
            try:
                d = json.load(urllib.request.urlopen(req, timeout=300))
                out = json.loads(d["candidates"][0]["content"]["parts"][0]["text"])
                if isinstance(out, dict) and all(k in out for k in keys):
                    return [str(out[k]) for k in keys]
                last = f"{model}: {len(out)} transcripts for {len(segs)} clips"
            except Exception as e:  # noqa: BLE001
                last = f"{model}: {e!r}"
            print("  ", last, flush=True)
        time.sleep(30 * (attempt + 1))  # busy (503) or per-minute limit: wait, then try again
    raise RuntimeError(f"transcription failed: {last}")


def norm(t):
    if LANG == "en":
        return re.sub(r"[^a-z0-9]", "", t.lower())
    t = re.sub(r"[\u064B-\u0652\u0670\u0640]", "", t)
    t = re.sub(r"[أإآ]", "ا", t).replace("ى", "ي").replace("ة", "ه")
    return re.sub(r"[^\u0621-\u064A]", "", t)


def norm_words(t):
    """Like norm() but keeps word breaks (laughs such as هاهاها are not counted)."""
    if LANG == "en":
        t = re.sub(r"[^a-z0-9\s]", " ", t.lower())
        return " ".join(w for w in t.split() if not re.fullmatch(r"(ha|he|mu)+h?", w))
    t = re.sub(r"[\u064B-\u0652\u0670\u0640]", "", t)
    t = re.sub(r"[^\u0621-\u064A\s]", " ", t)
    return " ".join(w for w in t.split() if not re.fullmatch(r"(ها|هه|ه)+", w))


def align(texts, lines):
    """Give each line a run of 1-3 consecutive pieces; pieces may be left out. Max total similarity."""
    m, n = len(texts), len(lines)
    want = [norm(line_text(l)) for l in lines]
    neg = float("-inf")
    best = [[neg] * (n + 1) for _ in range(m + 1)]
    back = [[None] * (n + 1) for _ in range(m + 1)]
    best[0][0] = 0.0
    for i in range(m + 1):
        for j in range(n + 1):
            if best[i][j] == neg:
                continue
            if i < m:  # leave piece i out (fine if it has no words)
                v = best[i][j] - (0.0 if not norm(texts[i]) else 0.4)
                if v > best[i + 1][j]:
                    best[i + 1][j], back[i + 1][j] = v, (i, j, None)
            if j < n:
                for k in range(i + 1, min(m, i + 3) + 1):
                    sim = difflib.SequenceMatcher(None, norm("".join(texts[i:k])), want[j]).ratio()
                    if best[i][j] + sim > best[k][j + 1]:
                        best[k][j + 1], back[k][j + 1] = best[i][j] + sim, (i, j, sim)
    if best[m][n] == neg:
        raise ValueError("no alignment")
    runs, i, j = [None] * n, m, n
    while i or j:
        pi, pj, sim = back[i][j]
        if sim is not None:
            runs[pj] = (pi, i, sim)
        i, j = pi, pj
    return runs


def encode(pcm, dst, demon):
    tmp = Path(tempfile.gettempdir()) / (dst.stem + ".wav")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1",
                    "-i", "-", "-af", DEMON if demon else HUMAN, str(tmp)],
                   input=tidy(pcm).tobytes(), check=True)
    r = subprocess.run(["ffmpeg", "-hide_banner", "-i", str(tmp), "-af", "volumedetect", "-f", "null", "-"],
                       capture_output=True, text=True)
    peak = next((float(ln.split("max_volume:")[1].split("dB")[0]) for ln in r.stderr.splitlines()
                 if "max_volume:" in ln), -1.5)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(tmp), "-af", f"volume={-1.5 - peak:.2f}dB",
                    "-ar", "32000", "-ac", "1", "-c:a", "libvorbis", "-q:a", "5", str(dst)], check=True)
    tmp.unlink()
    return float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0",
                                 str(dst)], capture_output=True, text=True).stdout)


def write_flac(pcm, path):
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-",
                    str(path)], input=pcm.tobytes(), check=True)


def read_flac(path):
    r = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", str(path), "-f", "s16le", "-ar", str(SR), "-ac", "1",
                        "-"], capture_output=True, check=True)
    return np.frombuffer(r.stdout, dtype="<i2")


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    RAW.mkdir(parents=True, exist_ok=True)
    args = sys.argv[1:]
    force = "--force" in args
    jobs = []  # (character, lines, saved-audio file, skip if done)
    if "--redo" in args:
        ids = [a for a in args if not a.startswith("--") and a != LANG]
        by_id = {l["id"]: l for l in DATA["lines"]}
        for cid in dict.fromkeys(by_id[i]["character"] for i in ids):
            jobs.append((cid, [by_id[i] for i in ids if by_id[i]["character"] == cid], RAW / f"{cid}-redo.flac", False))
    else:
        for cid in [a for a in args if not a.startswith("--") and a != LANG] or list(DATA["characters"]):
            jobs.append((cid, [l for l in DATA["lines"] if l["character"] == cid], RAW / f"{cid}.flac", not force))
    if LANG == "en":
        # m/f forms often read the same in English: one clip, copied to the other ids.
        same = {}
        for cid, lines, raw, skip in jobs:
            first = {}
            for l in lines:
                first.setdefault(l["text_en"], l["id"])
                if first[l["text_en"]] != l["id"]:
                    same[l["id"]] = first[l["text_en"]]
        jobs = [(cid, [l for l in lines if l["id"] not in same], raw.with_name(raw.stem + "-en.flac"), skip)
                for cid, lines, raw, skip in jobs]
    failed, listen, redo, asked = [], [], [], False
    for cid, lines, raw, skip in jobs:
        ch = DATA["characters"][cid]
        if skip and all((OUT / f"{l['id']}.ogg").exists() for l in lines):
            print(f"{cid}: done already, skipped (--force to redo all, --redo <line id> for single lines)")
            continue
        print(f"{cid}: {len(lines)} lines, voice {ch['gemini']['voice']}", flush=True)
        if raw.exists():
            model, pcm = "saved audio", read_flac(raw)
        else:
            if asked:
                time.sleep(25)
            asked = True
            try:
                model, pcm = tts(prompt(cid, lines), ch["gemini"]["voice"])
            except RuntimeError as e:
                print(f"  {cid} FAILED: {e}")
                failed.append(cid)
                continue
            write_flac(pcm, raw)
        segs = segments(pcm)
        try:
            texts = transcribe(pcm, segs)
            runs = align(texts, lines)
        except (RuntimeError, ValueError) as e:
            print(f"  NOT written: {e}")
            failed.append(cid)
            continue
        print(f"  model {model}, {len(pcm) / SR:.1f}s audio, {len(segs)} pieces", flush=True)
        weak = [(l["id"], r[2]) for l, r in zip(lines, runs) if r[2] < 0.5]
        for l, (a, b, sim) in zip(lines, runs):
            print(f"    {l['id']}: {sim:.2f}  {' | '.join(texts[a:b])}")
        if weak:
            # the rest is written; these few get their own request (--redo)
            print("  not recognised, redo:", weak)
            redo.extend(i for i, _ in weak)
        for l, (a, b, sim) in zip(lines, runs):
            if sim < 0.5:
                continue
            dur = encode(pcm[segs[a][0]:segs[b - 1][1]], OUT / f"{l['id']}.ogg", ch.get("fx") == "shaitan")
            heard = " ".join(texts[a:b])
            want = line_text(l)
            words = len(re.findall(r"\S+", norm_words(heard))), len(re.findall(r"\S+", norm_words(want)))
            per_char = dur / max(1, len(norm(want)))
            lo, hi = (0.025, 0.3) if LANG == "en" else (0.05, 0.4)
            if words[0] != words[1] or not lo <= per_char <= hi:
                # extra/missing words (ad-lib, misread) or a clip far too short/long: redo it
                redo.append(l["id"])
                listen.append(f"{l['id']} {dur:.2f}s (heard: {heard} / line: {want})")
            elif sim < 0.9:
                listen.append(f"{l['id']} (heard: {heard} / line: {want})")
        raw.unlink()
    if LANG == "en":
        import shutil
        for dup, src in same.items():
            if (OUT / f"{src}.ogg").exists() and not (OUT / f"{dup}.ogg").exists():
                shutil.copyfile(OUT / f"{src}.ogg", OUT / f"{dup}.ogg")
    if listen:
        # Not always a misread (transcripts write dialect words in standard spelling), so listen.
        print("written, but listen to these (transcript differs from the line):", *listen, sep="\n  ")
    if redo:
        print("suggested: python3 tool/make_voices_gemini.py --redo " + " ".join(redo))
    if failed:
        print("failed:", ", ".join(failed))
        sys.exit(1)


if __name__ == "__main__":
    main()
