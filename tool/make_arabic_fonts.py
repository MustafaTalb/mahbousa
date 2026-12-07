#!/usr/bin/env python3
"""Arabic-only copies of the title fonts, so English letters fall back to IM Fell English.

    python3 tool/make_arabic_fonts.py

Flutter takes line metrics from the first font family; with IM Fell first, Arabic titles were
clipped. These copies keep every glyph and the vertical metrics of the originals, minus the Latin
letters (digits, punctuation and spaces stay). MenuText puts them first and IM Fell as fallback.
Source fonts: SIL OFL 1.1 (the licence files sit next to them).
"""
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont

ROOT = Path(__file__).resolve().parent.parent
FONTS = ROOT / "assets" / "fonts"
JOBS = [("ArefRuqaa-Bold.ttf", "ArefRuqaaArabic-Bold.ttf"), ("Amiri-Bold.ttf", "AmiriArabic-Bold.ttf")]
LATIN = set(range(0x41, 0x5B)) | set(range(0x61, 0x7B)) | set(range(0xC0, 0x250)) | set(range(0x1E00, 0x1F00))

for src, dst in JOBS:
    font = TTFont(FONTS / src)
    keep = [cp for cp in font.getBestCmap() if cp not in LATIN]
    opts = subset.Options()
    opts.layout_features = ["*"]
    opts.name_IDs = ["*"]
    opts.name_languages = ["*"]
    opts.glyph_names = True
    opts.notdef_outline = True
    opts.hinting = True
    s = subset.Subsetter(opts)
    s.populate(unicodes=keep)
    s.subset(font)
    font.save(FONTS / dst)
    print("wrote", dst, len(keep), "code points")
