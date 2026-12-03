#!/usr/bin/env python3
"""TEMPORARY pictures (no AI) until the Cloudflare runs can make the real ones.

    python3 tool/make_placeholders.py

- assets/avatars/{ankabut,robot,yasmin}_<mood>.webp: simple drawn silhouettes (640x480), eyes/mouth vary per mood.
- assets/story/<key>.webp: graded crops of pictures already in the repo (1600x900); abyss_3 = two red eyes.
Every file written is listed in tool/placeholders.txt. The real generators skip existing files, so run
them with --force for these (or delete the listed files first), then delete tool/placeholders.txt.
Never writes over a file that is not a placeholder.
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
LIST = ROOT / 'tool' / 'placeholders.txt'
MOODS = ['neutral', 'happy', 'laugh', 'shocked', 'angry', 'sad']


def vignette(im, strength=0.75):
    w, h = im.size
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    d = np.hypot((xx - w / 2) / (w / 2), (yy - h / 2) / (h / 2))
    m = np.clip(1 - strength * np.clip(d - 0.35, 0, 1) ** 1.5, 0, 1)
    return Image.fromarray((np.asarray(im).astype(np.float32) * m[..., None]).astype(np.uint8))


def gradient(w, h, top, bottom):
    t = np.linspace(0, 1, h)[:, None, None]
    a = np.array(top)[None, None] * (1 - t) + np.array(bottom)[None, None] * t
    return Image.fromarray(np.repeat(a, w, axis=1).astype(np.uint8))


def glow(im, xy, r, colour, alpha=0.8):
    layer = Image.new('RGB', im.size)
    ImageDraw.Draw(layer).ellipse((xy[0] - r, xy[1] - r, xy[0] + r, xy[1] + r), fill=colour)
    layer = layer.filter(ImageFilter.GaussianBlur(r * 0.8))
    return Image.fromarray(np.clip(np.asarray(im).astype(np.float32) + np.asarray(layer).astype(np.float32) * alpha, 0, 255).astype(np.uint8))


def face(d, cx, cy, s, mood, colour, mouth=True):
    """Eyes (and mouth) per mood, drawn as simple shapes."""
    for sx in (-1, 1):
        x = cx + sx * s
        if mood == 'shocked':
            d.ellipse((x - s * 0.45, cy - s * 0.45, x + s * 0.45, cy + s * 0.45), outline=colour, width=max(2, int(s * 0.15)))
        elif mood in ('happy', 'laugh'):
            d.arc((x - s * 0.45, cy - s * 0.3, x + s * 0.45, cy + s * 0.5), 200, 340, fill=colour, width=max(2, int(s * 0.18)))
        elif mood == 'angry':
            d.polygon([(x - s * 0.45, cy - s * 0.25 * -sx - s * 0.05), (x + s * 0.45, cy + s * 0.25 * -sx - s * 0.05), (x, cy + s * 0.3)], fill=colour)
        elif mood == 'sad':
            d.polygon([(x - s * 0.45, cy + s * 0.2 * -sx), (x + s * 0.45, cy - s * 0.2 * -sx), (x, cy + s * 0.35)], fill=colour)
        else:
            d.ellipse((x - s * 0.3, cy - s * 0.3, x + s * 0.3, cy + s * 0.3), fill=colour)
    if not mouth:
        return
    my, mw = cy + s * 1.4, s * 1.1
    if mood == 'happy':
        d.arc((cx - mw, my - s * 0.6, cx + mw, my + s * 0.4), 20, 160, fill=colour, width=max(2, int(s * 0.18)))
    elif mood == 'laugh':
        d.chord((cx - mw, my - s * 0.5, cx + mw, my + s * 0.7), 0, 180, fill=colour)
    elif mood == 'shocked':
        d.ellipse((cx - s * 0.35, my - s * 0.2, cx + s * 0.35, my + s * 0.5), outline=colour, width=max(2, int(s * 0.15)))
    elif mood == 'angry':
        pts = [(cx - mw + i * mw / 3, my + (s * 0.2 if i % 2 else -s * 0.1)) for i in range(7)]
        d.line(pts, fill=colour, width=max(2, int(s * 0.15)))
    elif mood == 'sad':
        d.arc((cx - mw, my, cx + mw, my + s), 200, 340, fill=colour, width=max(2, int(s * 0.18)))
    else:
        d.line((cx - mw * 0.7, my + s * 0.1, cx + mw * 0.7, my + s * 0.1), fill=colour, width=max(2, int(s * 0.15)))


def ankabut(mood):
    im = gradient(640, 480, (14, 18, 34), (4, 4, 8))
    im = glow(im, (470, 360), 70, (255, 170, 60), 0.9)   # lantern
    d = ImageDraw.Draw(im)
    d.polygon([(180, 480), (230, 220), (300, 120), (360, 115), (420, 190), (470, 480)], fill=(10, 9, 12))  # cloak
    d.ellipse((265, 100, 395, 250), fill=(12, 10, 14))                                            # hood
    d.ellipse((290, 140, 370, 230), fill=(2, 2, 3))                                               # face shadow
    d.line([(440, 300), (470, 340)], fill=(70, 60, 50), width=4)
    d.rectangle((455, 340, 485, 385), outline=(200, 140, 60), width=3)                             # lantern frame
    face(d, 330, 175, 16, mood, (230, 200, 70), mouth=mood in ('laugh', 'shocked', 'angry'))
    return vignette(im.filter(ImageFilter.GaussianBlur(0.6)))


def robot(mood):
    im = gradient(640, 480, (60, 36, 22), (22, 12, 8))
    for x, y in ((90, 90), (560, 70), (520, 200)):
        im = glow(im, (x, y), 40, (255, 190, 110), 0.5)                                            # café lights
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((210, 300, 430, 480), 40, fill=(26, 120, 118), outline=(190, 150, 70), width=6)  # body
    d.rectangle((300, 270, 340, 305), fill=(170, 130, 60))                                         # neck
    d.ellipse((220, 70, 420, 280), fill=(170, 130, 60))                                            # brass head
    d.ellipse((240, 90, 400, 260), fill=(16, 22, 24))                                              # screen
    for x, y in ((250, 330), (390, 330), (250, 450), (390, 450)):
        d.ellipse((x - 5, y - 5, x + 5, y + 5), fill=(210, 170, 90))                               # rivets
    face(d, 320, 160, 26, mood, (255, 176, 60))
    im = glow(im, (320, 175), 60, (120, 70, 10), 0.35)
    return vignette(im, 0.5)


def yasmin(mood):
    im = gradient(640, 480, (70, 40, 30), (26, 14, 10))
    im = glow(im, (520, 110), 70, (255, 200, 130), 0.6)                                            # warm lamp
    d = ImageDraw.Draw(im)
    d.polygon([(170, 480), (215, 330), (320, 300), (425, 330), (470, 480)], fill=(120, 30, 50))     # dress
    d.ellipse((215, 70, 425, 330), fill=(20, 12, 10))                                              # long dark hair
    d.rectangle((215, 200, 425, 400), fill=(20, 12, 10))
    d.rectangle((295, 250, 345, 310), fill=(206, 160, 125))                                        # neck
    d.ellipse((250, 100, 390, 270), fill=(220, 172, 136))                                          # face
    d.chord((240, 80, 400, 200), 180, 360, fill=(20, 12, 10))                                      # fringe
    face(d, 320, 180, 16, mood, (60, 30, 25))
    return vignette(im, 0.55)


SCENES = {  # key: (source, colour grade multiplier r,g,b, brightness)
    'prologue_1': ('assets/menu/room_scene.webp', (1.1, 0.9, 0.7), 0.7),
    'prologue_2': ('assets/menu/room_scene.webp', (0.6, 0.75, 1.1), 0.55),
    'prologue_3': ('assets/menu/room_scene.webp', (1.0, 0.85, 0.7), 0.75),
    'prologue_4': ('tool/boss_art/khayal_base.jpg', (0.5, 0.6, 0.9), 0.4),
    'kitchen_1': ('tool/boss_art/khayal_base.jpg', (0.8, 0.9, 1.1), 0.7),
    'kitchen_2': ('tool/boss_art/ghoula_base.jpg', (1.2, 0.8, 0.5), 0.6),
    'cellar_1': ('tool/boss_art/ghoula_base.jpg', (0.9, 1.0, 0.7), 0.6),
    'cellar_2': ('tool/boss_art/shumu_base.jpg', (1.0, 0.8, 0.6), 0.45),
    'roof_1': ('tool/boss_art/shumu_base.jpg', (1.1, 0.85, 0.6), 0.6),
    'roof_2': ('tool/boss_art/mared_base.jpg', (0.7, 0.8, 1.15), 0.55),
    'clockroom_1': ('tool/boss_art/mared_base.jpg', (0.8, 0.85, 1.1), 0.65),
    'clockroom_2': ('tool/boss_art/abulwaqt_base.jpg', (0.9, 0.9, 1.0), 0.55),
    'majlis_1': ('tool/boss_art/abulwaqt_base.jpg', (1.0, 0.85, 0.7), 0.6),
    'majlis_2': ('tool/boss_art/muqamir_base.jpg', (1.1, 0.9, 0.65), 0.6),
    'locked_1': ('tool/boss_art/muqamir_base.jpg', (0.8, 1.0, 0.75), 0.6),
    'locked_2': ('assets/menu/room_scene.webp', (0.9, 0.55, 0.5), 0.4),
    'abyss_1': ('assets/menu/room_scene.webp', (1.2, 0.45, 0.4), 0.45),
    'abyss_2': ('assets/menu/room_scene.webp', (0.7, 0.5, 0.5), 0.25),
    'epilogue_1': ('assets/menu/room_scene.webp', (1.3, 0.6, 0.35), 0.6),
    'epilogue_2': ('assets/menu/room_scene.webp', (1.15, 1.0, 0.8), 1.15),
    'epilogue_3': ('assets/menu/room_scene.webp', (1.1, 1.0, 0.85), 1.05),
}


def scene(key):
    if key == 'abyss_3':
        im = Image.new('RGB', (1600, 900))
        for x in (740, 860):
            im = glow(im, (x, 430), 14, (255, 30, 20), 1.0)
            ImageDraw.Draw(im).ellipse((x - 7, 423, x + 7, 437), fill=(255, 80, 60))
        return im
    src, grade, bright = SCENES[key]
    im = Image.open(ROOT / src).convert('RGB')
    w, h = im.size
    ch = w * 9 / 16
    if ch <= h:
        im = im.crop((0, int((h - ch) * 0.4), w, int((h - ch) * 0.4 + ch)))
    else:
        cw = h * 16 / 9
        im = im.crop((int((w - cw) / 2), 0, int((w + cw) / 2), h))
    im = im.resize((1600, 900), Image.LANCZOS).filter(ImageFilter.GaussianBlur(3))
    a = np.asarray(im).astype(np.float32) * np.array(grade)[None, None] * bright
    im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    return vignette(ImageEnhance.Contrast(im).enhance(1.1), 0.8)


def main():
    listed = set(LIST.read_text().split()) if LIST.exists() else set()
    out = []

    def write(path, im, **kw):
        rel = str(path.relative_to(ROOT))
        if path.exists() and rel not in listed:
            print('keep (real picture)', rel)
            return
        path.parent.mkdir(parents=True, exist_ok=True)
        im.save(path, 'WEBP', **kw)
        out.append(rel)

    for cid, draw in (('ankabut', ankabut), ('robot', robot), ('yasmin', yasmin)):
        for m in MOODS:
            write(ROOT / 'assets' / 'avatars' / f'{cid}_{m}.webp', draw(m), quality=85)
    for key in json.loads((ROOT / 'tool' / 'story_scenes.json').read_text())['panels']:
        write(ROOT / 'assets' / 'story' / f'{key}.webp', scene(key), quality=82)
    LIST.write_text('\n'.join(sorted(set(out) | listed)) + '\n')
    print(f'wrote {len(out)} placeholders, listed in {LIST.relative_to(ROOT)}')


if __name__ == '__main__':
    main()
