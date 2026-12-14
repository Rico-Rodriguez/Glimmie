"""Render a source-derived Unpacking viewport composition; not a native screenshot."""
import base64
import html
import json
from pathlib import Path
import re
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "App/Resources/Games/Storybook"
SOURCE = ROOT / "App/Sources/Games/Tidy/UnpackingRooms.swift"
OUT = ROOT / "docs/art/proof/native-aaa-unpacking/unpacking-viewports-host.jpg"


def rect(x, y, w, h, r, fill, extra=""):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{fill}" {extra}/>'


def txt(x, y, s, size=20):
    return f'<text x="{x}" y="{y}" font-size="{size}" fill="#523746" font-family="DejaVu Sans, sans-serif">{html.escape(s)}</text>'


def dot(x, y, r, color, opacity=1):
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{color}" opacity="{opacity}"/>'


def mix(a, b, t):
    a, b = bytes.fromhex(a), bytes.fromhex(b)
    return "#" + "".join(f"{round(x+(y-x)*t):02x}" for x, y in zip(a, b))


def stage():
    manifest = json.loads((ART / "storybook-tidy.json").read_text(encoding="utf-8"))
    room = manifest["rooms"]["bedroom"]
    w, h = room["design"]
    assert (w, h) == (1024, 834)
    png = base64.b64encode((ART / room["file"]).read_bytes()).decode("ascii")
    plate = (f'<image x="0" y="0" width="{w}" height="{h}" preserveAspectRatio="none" '
             f'xlink:href="data:image/png;base64,{png}"/>')
    specs = SOURCE.read_text(encoding="utf-8").split("static let bedroom", 1)[1].split("static let artNook", 1)[0]
    re_box = r'UnpackingBoxSpec\(\s*id: "[^"]+",\s*rect: CGRect\(x: ([0-9.]+), y: ([0-9.]+), width: ([0-9.]+), height: ([0-9.]+)\),\s*items: \[([^\]]+)\]'
    boxes = [(tuple(map(float, match[:4])), match[4].count("UnpackingItemSpec"))
             for match in re.findall(re_box, specs)]
    assert len(boxes) == 3 and all(n == 4 for _, n in boxes), boxes
    body = plate
    light = mix("D9A66F", "FFFFFF", 0.42)
    shade = mix("D9A66F", "4A2E57", 0.26)
    deep = mix("D9A66F", "4A2E57", 0.42)
    line = mix("D9A66F", "4A2E57", 0.55)
    body += ('<defs><linearGradient id="card" x1="0" y1="0" x2="1" y2="1">'
             f'<stop stop-color="{light}"/><stop offset=".5" stop-color="#D9A66F"/>'
             f'<stop offset="1" stop-color="{shade}"/></linearGradient></defs>')
    for (x, y, bw, bh), n in boxes:
        cx, cy = x+bw/2, y+bh/2+10
        bottom = y+bh
        body += (f'<ellipse cx="{cx}" cy="{bottom+2}" rx="{bw*.56}" ry="8" '
                 'fill="#4A2E57" opacity=".26"/>')
        for fx in (x, cx):
            body += rect(fx, y-4, bw/2, 10, 3, light,
                         f'stroke="{line}" stroke-opacity=".8" stroke-width="2"')
        body += rect(x+4, y, bw-8, 14, 0, deep)
        body += rect(x, y, bw, bh, 8, "url(#card)",
                     f'stroke="{line}" stroke-opacity=".8" stroke-width="3"')
        body += rect(cx-14, y, 28, bh, 0, "#EFD2A6", 'opacity=".9"')
        body += (f'<path d="M {cx} {cy-5.6} C {cx+2.8} {cy-15.4} {cx+21} {cy-1.4} {cx} {cy+14} '
                 f'C {cx-21} {cy-1.4} {cx-2.8} {cy-15.4} {cx} {cy-5.6} Z" fill="#D4829C"/>')
        body += rect(cx-bw*.48, y-6, bw*.96, 13, 3, "#F5DFB5", 'stroke="#C99E65" stroke-width="1.8"')
        for i in range(min(n, 6)):
            px = cx + (i - (min(n, 6)-1)/2)*13
            body += dot(px, bottom-14, 4.2, "#FFFFFF", .92) + dot(px, bottom-14, 2.6, "#D4829C")
    return body


def main():
    w, h = 1787, 1000
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" '
           f'width="{w}" height="{h}" viewBox="0 0 {w} {h}">')
    svg += rect(0, 0, w, h, 0, "#FFF4E1")
    svg += txt(25, 49, "Unpacking · landscape viewport proportions", 38)
    svg += txt(25, 87, "HOST SOURCE RENDER  •  Issued bedroom plate and closed-box source geometry  •  Not iOS", 22)
    svg += '<defs><g id="room">' + stage() + "</g></defs>"
    for ox, ww, hh, name in [(25, 1024, 768, "iPad"), (1095, 667, 375, "iPhone SE")]:
        sx, sy = ww / 1024, hh / 834
        svg += txt(ox, 139, f"{name} · {ww} × {hh} pt  •  zero-inset fixture", 23)
        svg += (f'<use xlink:href="#room" transform="translate({ox} 158) '
                f'scale({sx:.12f} {sy:.12f})"/>')
        svg += txt(ox, 186+hh, f"Full canvas mapped: sx={sx:.3f}, sy={sy:.3f}; no crop.", 18)
    svg += txt(1095, 611, "Same room coordinates, different screen proportions.", 19)
    svg += txt(1095, 646, "Picture and gestures must share the same projection.", 18)
    svg += txt(1095, 678, "Nonuniform map widens art on the phone (×1.45 vs height).", 18)
    svg += txt(1095, 732, "The iPad and phone are shown at their true relative point scale.", 17)
    svg += txt(1095, 764, "Chrome, system insets, live motion and contact are not shown.", 17)
    svg += "</svg>"
    OUT.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as folder:
        f = Path(folder) / "projection.svg"
        f.write_text(svg, encoding="utf-8")
        subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-c:v", "librsvg",
                        "-i", str(f), "-frames:v", "1", "-q:v", "3", "-update", "1", str(OUT)], check=True)


if __name__ == "__main__":
    main()
