#!/usr/bin/env python3
"""Story villain portraits with Cloudflare Workers AI (FLUX.2 [klein] 4B, Apache 2.0 weights).

    python3 tool/make_boss_art.py [id ...] [--moods neutral happy ...] [--force] [--seed N]

Per character (prompts in tool/boss_art.json; humans and shaitan use a style group from `groups`):
  1. base image from `style` + the character text -> tool/boss_art/<id>_base.jpg (kept: the edits need it)
  2. assets/avatars/<id>_neutral.webp from the base
  3. each other mood: the base sent as input_image_0 with `edit_template` (same character, only the
     expression changes) -> assets/avatars/<id>_<mood>.webp

Existing files are skipped (so a run cut off by the daily quota resumes where it stopped); --force redoes
the named moods ("neutral" with --force regenerates the base, then redo the other moods too).
The API token is injected by the agent proxy (or set CLOUDFLARE_API_TOKEN).
Free tier: 10,000 neurons/day (resets 00:00 UTC); 1024x768 costs ~105 neurons, an edit ~125.
Exit code 3 = daily quota used up.
"""
import argparse
import base64
import io
import json
import os
import random
import sys
import time
import urllib.error
import urllib.request
import uuid
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / 'tool' / 'boss_art.json'
BASES = ROOT / 'tool' / 'boss_art'
OUT = ROOT / 'assets' / 'avatars'
ACCOUNT = '582e57612fc463fc42193ffb080d00a3'
MODEL = '@cf/black-forest-labs/flux-2-klein-4b'
URL = f'https://api.cloudflare.com/client/v4/accounts/{ACCOUNT}/ai/run/{MODEL}'
MOODS = ['neutral', 'happy', 'laugh', 'shocked', 'angry', 'sad']


class QuotaError(Exception):
    pass


PLACEHOLDERS = ROOT / 'tool' / 'placeholders.txt'


def is_real(path):
    """An existing file that is not a temporary picture from tool/make_placeholders.py."""
    if not path.exists():
        return False
    listed = PLACEHOLDERS.read_text().split() if PLACEHOLDERS.exists() else []
    return str(path.relative_to(ROOT)) not in listed


def mark_real(path):
    """Drop a freshly generated file from the placeholder list (the list file goes when empty)."""
    if not PLACEHOLDERS.exists():
        return
    rel = str(path.relative_to(ROOT))
    left = [x for x in PLACEHOLDERS.read_text().split() if x != rel]
    if left:
        PLACEHOLDERS.write_text('\n'.join(left) + '\n')
    else:
        PLACEHOLDERS.unlink()


def multipart(fields, files):
    boundary = uuid.uuid4().hex
    out = io.BytesIO()
    for k, v in fields.items():
        out.write(f'--{boundary}\r\nContent-Disposition: form-data; name="{k}"\r\n\r\n{v}\r\n'.encode())
    for k, (name, data, ctype) in files.items():
        out.write(f'--{boundary}\r\nContent-Disposition: form-data; name="{k}"; filename="{name}"\r\n'
                  f'Content-Type: {ctype}\r\n\r\n'.encode())
        out.write(data)
        out.write(b'\r\n')
    out.write(f'--{boundary}--\r\n'.encode())
    return out.getvalue(), f'multipart/form-data; boundary={boundary}'


def run(prompt, w, h, image=None, seed=None, refs=()):
    """image: one JPEG to edit; refs: several JPEGs (input_image_0..n) as character references."""
    imgs = [image] if image else list(refs)
    files = {f'input_image_{i}': (f'ref{i}.jpg', b, 'image/jpeg') for i, b in enumerate(imgs)}
    token = os.environ.get('CLOUDFLARE_API_TOKEN', 'proxy-injected')
    for attempt in range(4):
        # a new seed on every retry: the safety filter judges the output, another seed usually passes
        s = seed if seed is not None and attempt == 0 else random.randrange(1 << 31)
        body, ctype = multipart({'prompt': prompt, 'width': w, 'height': h, 'seed': s}, files)
        req = urllib.request.Request(URL, data=body, method='POST', headers={
            'Authorization': f'Bearer {token}', 'Content-Type': ctype})
        try:
            with urllib.request.urlopen(req, timeout=180) as r:
                d = json.load(r)
            return base64.b64decode(d['result']['image'])
        except urllib.error.HTTPError as e:
            text = e.read().decode(errors='replace')
            if e.code == 429 or 'neurons' in text.lower() or '4006' in text:
                raise QuotaError(text[:300])
            print(f'  HTTP {e.code}: {text[:300]}', file=sys.stderr)
        except (urllib.error.URLError, TimeoutError, KeyError, ValueError) as e:
            print(f'  error: {e}', file=sys.stderr)
        time.sleep(5 * (attempt + 1))
    raise RuntimeError('request failed 4 times (see above; code 3030 = flagged by the safety filter)')


def save_webp(jpg, path, w, h):
    im = Image.open(io.BytesIO(jpg)).convert('RGB')
    im = im.resize((w, h), Image.LANCZOS)
    im.save(path, 'WEBP', quality=82, method=6)
    mark_real(path)
    print(f'  wrote {path.relative_to(ROOT)} ({path.stat().st_size // 1024} KB)')


def main():
    cfg = json.loads(DATA.read_text())
    ap = argparse.ArgumentParser()
    ap.add_argument('ids', nargs='*', default=list(cfg['characters']))
    ap.add_argument('--moods', nargs='*', default=MOODS)
    ap.add_argument('--force', action='store_true')
    ap.add_argument('--seed', type=int)
    a = ap.parse_args()
    BASES.mkdir(exist_ok=True)
    w, h, ow, oh = cfg['width'], cfg['height'], cfg['out_width'], cfg['out_height']
    failed = []
    try:
        for cid in a.ids:
            entry = cfg['characters'][cid]
            # a plain string = villain (top-level style); {"group": g, "text": ...} takes overrides from groups[g]
            desc = entry if isinstance(entry, str) else entry['text']
            g = {**cfg, **cfg.get('groups', {}).get('' if isinstance(entry, str) else entry['group'], {})}
            base = BASES / f'{cid}_base.jpg'
            print(cid)
            if not base.exists() or (a.force and 'neutral' in a.moods):
                # re-encoded smaller (committed: redoing one mood later needs the same base)
                try:
                    jpg = run(f"{g['style']} {desc}", w, h, seed=a.seed)
                except RuntimeError as e:
                    failed.append(f'{cid}_base')
                    print(f'  skipped {cid}: {e}', file=sys.stderr)
                    continue
                Image.open(io.BytesIO(jpg)).convert('RGB').save(base, 'JPEG', quality=86)
                print(f'  wrote {base.relative_to(ROOT)}')
                save_webp(base.read_bytes(), OUT / f'{cid}_neutral.webp', ow, oh)
            elif not is_real(OUT / f'{cid}_neutral.webp'):
                save_webp(base.read_bytes(), OUT / f'{cid}_neutral.webp', ow, oh)
            for mood in a.moods:
                if mood == 'neutral':
                    continue
                out = OUT / f'{cid}_{mood}.webp'
                if is_real(out) and not a.force:
                    continue
                own = {} if isinstance(entry, str) else entry.get('moods', {})
                prompt = g['edit_template'].format(expression=own.get(mood, g['moods'][mood]))
                if not isinstance(entry, str) and entry.get('keep'):
                    prompt += ' ' + entry['keep']
                try:
                    save_webp(run(prompt, w, h, image=base.read_bytes(), seed=a.seed), out, ow, oh)
                except RuntimeError as e:
                    failed.append(f'{cid}_{mood}')
                    print(f'  skipped {cid}_{mood}: {e}', file=sys.stderr)
    except QuotaError as e:
        print(f'daily neuron quota used up (resets 00:00 UTC): {e}', file=sys.stderr)
        sys.exit(3)
    if failed:
        print(f'failed: {" ".join(failed)} (try again, or soften the prompt)', file=sys.stderr)
        sys.exit(1)


if __name__ == '__main__':
    main()
