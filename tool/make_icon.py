#!/usr/bin/env python3
"""App launcher icon (original art): a black checker pinning an ivory one, plus a die.

Writes Android launcher icons (legacy + adaptive + Android 13 monochrome) into
android_overlay/app/src/main/res/, which CI copies over the generated android/.

    python3 tool/make_icon.py            # needs node + sharp (npm i sharp)
"""

import pathlib
import subprocess
import tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
RES = ROOT / "android_overlay" / "app" / "src" / "main" / "res"

# Everything is drawn on the adaptive-icon canvas: 108x108, visible safe circle r=33.
# Art is drawn a bit small; this centres and enlarges it inside the safe circle.
ZOOM = "translate(54 54) scale(1.1) translate(-54 -58)"
DENSITIES = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}


def background() -> str:
    grain = "".join(
        f'<path d="M-5 {y} C 25 {y - 4 + (i % 3) * 3}, 60 {y + 5 - (i % 2) * 6}, 113 {y - 2}" '
        f'stroke="#1a0a04" stroke-opacity="{0.10 + (i % 4) * 0.04:.2f}" stroke-width="{0.6 + (i % 3) * 0.5}" fill="none"/>'
        for i, y in enumerate(range(4, 108, 7))
    )
    return f"""
<defs>
  <radialGradient id="bg" cx="50%" cy="42%" r="70%">
    <stop offset="0" stop-color="#7a3f20"/>
    <stop offset="0.55" stop-color="#4a2412"/>
    <stop offset="1" stop-color="#22100a"/>
  </radialGradient>
</defs>
<rect width="108" height="108" fill="url(#bg)"/>
{grain}
"""


def checker(cx: float, cy: float, r: float, kind: str) -> str:
    if kind == "ivory":
        face0, face1, edge, ring = "#fffaf0", "#d9c9a8", "#9c8460", "#b9a27c"
    else:
        face0, face1, edge, ring = "#4a3328", "#120a06", "#000000", "#e8b64c"
    gid = f"c_{kind}"
    return f"""
<defs>
  <radialGradient id="{gid}" cx="38%" cy="32%" r="75%">
    <stop offset="0" stop-color="{face0}"/>
    <stop offset="1" stop-color="{face1}"/>
  </radialGradient>
</defs>
<ellipse cx="{cx + 1.2}" cy="{cy + 3}" rx="{r}" ry="{r * 0.96}" fill="#000" fill-opacity="0.45"/>
<circle cx="{cx}" cy="{cy + 1.8}" r="{r}" fill="{edge}"/>
<circle cx="{cx}" cy="{cy}" r="{r}" fill="url(#{gid})" stroke="{ring}" stroke-width="1.6"/>
<circle cx="{cx}" cy="{cy}" r="{r * 0.68}" fill="none" stroke="{ring}" stroke-width="1.1" stroke-opacity="0.9"/>
<circle cx="{cx}" cy="{cy}" r="{r * 0.30}" fill="none" stroke="{ring}" stroke-width="0.9" stroke-opacity="0.7"/>
<ellipse cx="{cx - r * 0.35}" cy="{cy - r * 0.45}" rx="{r * 0.38}" ry="{r * 0.18}" fill="#fff" fill-opacity="{0.55 if kind == 'ivory' else 0.18}" transform="rotate(-25 {cx - r * 0.35} {cy - r * 0.45})"/>
"""


def die(cx: float, cy: float, s: float, angle: float) -> str:
    h = s / 2
    p = s * 0.26
    pips = [(-p, -p), (p, -p), (0, 0), (-p, p), (p, p)]  # five
    dots = "".join(f'<circle cx="{x}" cy="{y}" r="{s * 0.085}" fill="#fff8ec"/>' for x, y in pips)
    return f"""
<defs>
  <linearGradient id="die" x1="0" y1="0" x2="1" y2="1">
    <stop offset="0" stop-color="#e5393b"/>
    <stop offset="1" stop-color="#8e1416"/>
  </linearGradient>
</defs>
<g transform="translate({cx} {cy}) rotate({angle})">
  <rect x="{-h + 1}" y="{-h + 2}" width="{s}" height="{s}" rx="{s * 0.2}" fill="#000" fill-opacity="0.45"/>
  <rect x="{-h}" y="{-h}" width="{s}" height="{s}" rx="{s * 0.2}" fill="url(#die)" stroke="#5c0b0c" stroke-width="0.8"/>
  <rect x="{-h + 1.2}" y="{-h + 1.2}" width="{s - 2.4}" height="{s * 0.35}" rx="{s * 0.15}" fill="#fff" fill-opacity="0.16"/>
  {dots}
</g>
"""


def foreground() -> str:
    # Pin: the black checker sits on the ivory one on the same point.
    return (
        f'<g transform="{ZOOM}">'
        + checker(50, 69, 14.5, "ivory")
        + checker(50, 54, 15.5, "black")
        + die(69.5, 40, 14, 16)
        + "</g>"
    )


def monochrome() -> str:
    # Android 13 themed icon: one-colour silhouette (the system tints it).
    return f'<g transform="{ZOOM}">' + """
<circle cx="50" cy="69" r="14.5" fill="#fff"/>
<circle cx="50" cy="54" r="17.3" fill="#000"/>
<circle cx="50" cy="54" r="15.5" fill="#fff"/>
<circle cx="50" cy="54" r="10.5" fill="none" stroke="#000" stroke-width="1.3"/>
<g transform="translate(69.5 40) rotate(16)">
  <rect x="-8.6" y="-8.6" width="17.2" height="17.2" rx="3.4" fill="#000"/>
  <rect x="-7" y="-7" width="14" height="14" rx="2.8" fill="#fff"/>
  <circle cx="-3.6" cy="-3.6" r="1.2" fill="#000"/><circle cx="3.6" cy="-3.6" r="1.2" fill="#000"/>
  <circle cx="0" cy="0" r="1.2" fill="#000"/>
  <circle cx="-3.6" cy="3.6" r="1.2" fill="#000"/><circle cx="3.6" cy="3.6" r="1.2" fill="#000"/>
</g>
""" + "</g>"


def svg(body: str, view: str = "0 0 108 108") -> str:
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{view}" width="432" height="432">{body}</svg>'


def legacy() -> str:
    # Pre-Android-8 icon: rounded square of the full art, zoomed to the safe area.
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="18 18 72 72" width="432" height="432">'
        '<defs><clipPath id="rr"><rect x="20" y="20" width="68" height="68" rx="15"/></clipPath></defs>'
        f'<g clip-path="url(#rr)">{background()}{foreground()}</g>'
        '<rect x="20.5" y="20.5" width="67" height="67" rx="14.5" fill="none" stroke="#e8b64c" stroke-opacity="0.6"/>'
        "</svg>"
    )


def main() -> None:
    jobs = []  # (svg text, out path, px)
    for name, k in DENSITIES.items():
        d = RES / f"mipmap-{name}"
        jobs.append((svg(background()), d / "ic_launcher_background.png", round(108 * k)))
        jobs.append((svg(foreground()), d / "ic_launcher_foreground.png", round(108 * k)))
        jobs.append((svg(monochrome()), d / "ic_launcher_monochrome.png", round(108 * k)))
        jobs.append((legacy(), d / "ic_launcher.png", round(48 * k)))
    with tempfile.TemporaryDirectory() as tmp:
        args = []
        for i, (text, out, px) in enumerate(jobs):
            src = pathlib.Path(tmp) / f"{i}.svg"
            src.write_text(text)
            out.parent.mkdir(parents=True, exist_ok=True)
            args += [str(src), str(out), str(px)]
        js = (
            "const sharp=require('sharp');const a=process.argv.slice(1);(async()=>{"
            "for(let i=0;i<a.length;i+=3){const px=+a[i+2];"
            "await sharp(a[i],{density:288}).resize(px,px).png({compressionLevel:9}).toFile(a[i+1]);}})();"
        )
        subprocess.run(["node", "-e", js, *args], check=True)

    anydpi = RES / "mipmap-anydpi-v26"
    anydpi.mkdir(parents=True, exist_ok=True)
    (anydpi / "ic_launcher.xml").write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@mipmap/ic_launcher_background"/>\n'
        '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n'
        '    <monochrome android:drawable="@mipmap/ic_launcher_monochrome"/>\n'
        "</adaptive-icon>\n"
    )
    print(f"wrote {len(jobs)} PNGs + adaptive icon xml to {RES}")


if __name__ == "__main__":
    main()
