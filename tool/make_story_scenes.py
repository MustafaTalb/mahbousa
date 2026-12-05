#!/usr/bin/env python3
"""Story cutscene pictures (Cloudflare Workers AI, FLUX.2 [klein] 4B, Apache 2.0 weights).

    python3 tool/make_story_scenes.py [key ...] [--force]

Prompts in tool/story_scenes.json (`style` + `panels[key]`), output assets/story/<key>.webp, 1600x900
(generated at 1536x864, 16:9), WebP quality 85. Existing files are skipped (except temporary ones listed in tool/placeholders.txt); exit 3 = daily neurons used up
(rerun after 00:00 UTC).
--data tool/menu_art.json makes the menu card pictures (assets/menu/); a panel may be {text, refs}:
refs = character base pictures sent as input_image_0..n so the characters look the same. The final boss stays secret: only abyss_3 hints at him.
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
    ap = argparse.ArgumentParser()
    ap.add_argument('keys', nargs='*')
    ap.add_argument('--data', default=str(DATA), help='prompt file (tool/menu_art.json for the menu cards)')
    ap.add_argument('--force', action='store_true')
    a = ap.parse_args()
    cfg = json.loads(Path(a.data).read_text())
    out_dir = ROOT / cfg.get('out', 'assets/story')
    out_dir.mkdir(parents=True, exist_ok=True)
    failed = []
    try:
        for key in a.keys or list(cfg['panels']):
            out = out_dir / f'{key}.webp'
            if is_real(out) and not a.force:
                continue
            try:
                panel = cfg['panels'][key]
                text, refs = (panel, []) if isinstance(panel, str) else (panel['text'], panel.get('refs', []))
                w, h = cfg['size'] if isinstance(cfg.get('size'), list) else (1536, 864)
                jpg = run(f"{cfg['style']} {text}", w, h, refs=[(ROOT / r).read_bytes() for r in refs])
            except RuntimeError as e:
                failed.append(key)
                print(f'  skipped {key}: {e}', file=sys.stderr)
                continue
            ow, oh = cfg['out_size'] if isinstance(cfg.get('out_size'), list) else (1600, 900)
            Image.open(io.BytesIO(jpg)).convert('RGB').resize((ow, oh), Image.LANCZOS).save(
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
