#!/usr/bin/env python3
"""Story cutscene pictures (Cloudflare Workers AI, FLUX.2 [klein] 4B, Apache 2.0 weights).

    python3 tool/make_story_scenes.py [key ...] [--force]

Prompts in tool/story_scenes.json (`style` + `panels[key]`), output assets/story/<key>.webp, 1600x900
(generated at 1536x864, 16:9), WebP quality 85. Existing files are skipped (except temporary ones listed in tool/placeholders.txt); exit 3 = daily neurons used up
(rerun after 00:00 UTC). The final boss stays secret: only abyss_3 hints at him.
"""
import argparse
import io
import json
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from make_boss_art import QuotaError, is_real, mark_real, run  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / 'tool' / 'story_scenes.json'
OUT = ROOT / 'assets' / 'story'


def main():
    cfg = json.loads(DATA.read_text())
    ap = argparse.ArgumentParser()
    ap.add_argument('keys', nargs='*', default=list(cfg['panels']))
    ap.add_argument('--force', action='store_true')
    a = ap.parse_args()
    OUT.mkdir(parents=True, exist_ok=True)
    failed = []
    try:
        for key in a.keys:
            out = OUT / f'{key}.webp'
            if is_real(out) and not a.force:
                continue
            try:
                jpg = run(f"{cfg['style']} {cfg['panels'][key]}", 1536, 864)
            except RuntimeError as e:
                failed.append(key)
                print(f'  skipped {key}: {e}', file=sys.stderr)
                continue
            Image.open(io.BytesIO(jpg)).convert('RGB').resize((1600, 900), Image.LANCZOS).save(
                out, 'WEBP', quality=85, method=6)
            mark_real(out)
            print(f'wrote {out.relative_to(ROOT)} ({out.stat().st_size // 1024} KB)')
    except QuotaError as e:
        print(f'daily neuron quota used up (resets 00:00 UTC): {e}', file=sys.stderr)
        sys.exit(3)
    if failed:
        print('failed: ' + ' '.join(failed), file=sys.stderr)
        sys.exit(1)


if __name__ == '__main__':
    main()
