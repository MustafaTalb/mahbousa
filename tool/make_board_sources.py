#!/usr/bin/env python3
"""Material pictures for the story villains' boards (Cloudflare Workers AI, FLUX.2 [klein] 4B, Apache 2.0).

    python3 tool/make_board_sources.py [id ...] [--parts frame field light dark checker_light checker_dark] [--force]

Writes tool/boards/<id>_{frame,field,light,dark}_src.jpg (assembled by tool/make_board.py on the exact game
geometry: the model cannot draw 24 clean triangles) and tool/boards/<id>_checker_{light,dark}_src.jpg
(cut by tool/make_checkers.py). Prompts in tool/board_sources.json. Existing files are skipped.
Same quota rules as make_boss_art.py (exit 3 = daily neurons used up).
"""
import argparse
import io
import json
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from make_boss_art import QuotaError, run  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / 'tool' / 'board_sources.json'
OUT = ROOT / 'tool' / 'boards'
PARTS = ['frame', 'field', 'light', 'dark', 'checker_light', 'checker_dark']
SIZES = {'frame': (1536, 384), 'field': (1024, 1024), 'light': (768, 768), 'dark': (768, 768),
         'checker_light': (768, 768), 'checker_dark': (768, 768)}


def main():
    cfg = json.loads(DATA.read_text())
    ap = argparse.ArgumentParser()
    ap.add_argument('ids', nargs='*', default=list(cfg['boards']))
    ap.add_argument('--parts', nargs='*', default=PARTS)
    ap.add_argument('--force', action='store_true')
    a = ap.parse_args()
    failed = []
    try:
        for bid in a.ids:
            for part in a.parts:
                name = f'{bid}_checker_{part[8:]}_src.jpg' if part.startswith('checker') else f'{bid}_{part}_src.jpg'
                out = OUT / name
                if out.exists() and not a.force:
                    continue
                lead = cfg['checker'] if part.startswith('checker') else cfg['band'] if part == 'frame' else cfg['texture']
                w, h = SIZES[part]
                try:
                    jpg = run(f"{lead} {cfg['boards'][bid][part]}.", w, h)
                except RuntimeError as e:
                    failed.append(name)
                    print(f'  skipped {name}: {e}', file=sys.stderr)
                    continue
                Image.open(io.BytesIO(jpg)).convert('RGB').save(out, 'JPEG', quality=90)
                print(f'wrote {out.relative_to(ROOT)}')
    except QuotaError as e:
        print(f'daily neuron quota used up (resets 00:00 UTC): {e}', file=sys.stderr)
        sys.exit(3)
    if failed:
        print('failed: ' + ' '.join(failed), file=sys.stderr)
        sys.exit(1)


if __name__ == '__main__':
    main()
