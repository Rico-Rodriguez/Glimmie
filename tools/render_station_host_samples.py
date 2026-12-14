"""Replay shipped station vector/plate assets as labelled host evidence, not SwiftUI.
Run from repository root with Python 3.10+, FFmpeg's librsvg decoder, and no network.
"""
import argparse
import base64
import html
import json
import math
from pathlib import Path
import re
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "App/Resources/Games/Storybook"
OUT = ROOT / "docs/art/proof/native-aaa-stations"
SRC = ROOT / "App/Sources"


def rect(x, y, w, h, fill, radius=0, extra=""):
    return (f'<rect x="{x}" y="{y}" width="{w}" height="{h}" '
            f'rx="{radius}" fill="{fill}" {extra}/>')


def text(x, y, message, size=22, color="#624446"):
    return (f'<text x="{x}" y="{y}" font-size="{size}" '
            f'font-family="DejaVu Sans, sans-serif" fill="{color}">{html.escape(message)}</text>')


def group(body, transform="", extra=""):
    return f'<g transform="{transform}" {extra}>{body}</g>'


def plate(filename, box):
    x, y, w, h = box
    asset = base64.b64encode((ART / filename).read_bytes()).decode("ascii")
    return (f'<image x="{x}" y="{y}" width="{w}" height="{h}" preserveAspectRatio="none" '
            f'xlink:href="data:image/png;base64,{asset}"/>')


def manifest(name):
    return json.loads((ART / f"storybook-{name}.json").read_text(encoding="utf-8"))


def path_stack(parts):
    return "".join(
        f'<path d="{html.escape(p["d"])}" fill="{p.get("fill") or "none"}" fill-rule="evenodd" '
        f'stroke="{p.get("stroke") or "none"}" stroke-width="{p.get("strokeWidth") or 0}" '
        f'opacity="{p.get("opacity", 1)}"/>'
        for p in parts
    )


def sprite(item, crop, x, y, w, h, bottom=False, variants=False):
    bx, by, bw, bh = crop
    scale = min(w / bw, h / bh)
    loc = f"translate({x - bw * scale / 2} {y - bh * scale * (1 if bottom else .5)})"
    parts = item["parts"]
    body = path_stack(parts)
    if variants and (mouth := item.get("mouth")) and mouth[2] > 0:
        smile = variants["code/mouth_smile"]
        body += sprite(smile, smile["ink"], *mouth, mouth[2])
    return group(body, f"{loc} scale({scale}) translate({-bx} {-by})")


def render(stage, heading, detail, filename, height=834):
    w = 1024
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" '
           f'width="{w}" height="{height + 122}" viewBox="0 0 {w} {height + 122}">'
           + rect(0, 0, w, height + 122, "#FFF3DD")
           + text(22, 37, heading, 30)
           + text(22, 68, "HOST SOURCE RENDER • not an iOS screenshot", 19)
           + group(stage, "translate(0 85)")
           + text(22, height + 111, detail, 17) + "</svg>")
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / "fixture.svg"
        path.write_text(svg, encoding="utf-8")
        subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y",
                        "-c:v", "librsvg", "-i", str(path), "-frames:v", "1", "-update", "1",
                        str(OUT / filename)], check=True)


def garden():
    m = manifest("garden")
    plots = m["geometry"]["plotX"]
    soil = m["geometry"]["bed"][2]
    fixture = [("sunflower", 0), ("lavender", 2), ("strawberry", 3), ("pumpkin", 5)]
    board = plate(m["plates"]["backyard"], (0, 0, 1024, 834))
    left, right, _, soil_bottom = m["geometry"]["bed"]
    board += rect(left, soil, right - left, soil_bottom - soil, "#AB7C50", 4)
    board += rect(left - 6, soil - 16, right-left + 12, 20, "#A8825A", 6)
    for name, slot in fixture:
        it = m["items"]["plant_" + name]
        board += sprite(it, it["artRect"], plots[slot], soil, *it["repo"], bottom=True)
    board += rect(853, 688, 115, 115, "#FDF8EE", 22, 'stroke="#624446" stroke-width="3" stroke-dasharray="6 5"')
    item = m["items"]["plant_sunflower"]
    board += sprite(item, item["artRect"], 910, 753, 60, 80)
    render(board, "Garden · anchored plots and solid carrying cue",
           "Source plates/traces. Soil plane and outlined stock cue reconstructed; no live game chrome.",
           "garden-host.png")


def aquarium():
    m = manifest("aquarium")
    plates = m["plates"]
    body = plate(plates["room-console"], (0, 0, 1024, 834))
    body += plate(plates["reef-tank"], m["geometry"]["tank"])
    # Fixed sample positions inside the authored tank; not a simulation trace.
    placements = [("goldfish", 247, 298), ("angelfish", 511, 382), ("puffer", 716, 306),
                  ("clownfish", 391, 494), ("tetra", 798, 467), ("betta", 183, 501)]
    for name, x, y in placements:
        it = m["items"]["fish/" + name]
        body += sprite(it, it["ink"], x, y, *it["size"], variants=m["items"])
    bridge = m["items"]["decor/koiBridge"]
    body += sprite(bridge, bridge["ink"], 530, 620, *bridge["size"], bottom=True)
    body += rect(828, 70, 100, 80, "#FDF8EE", 18)
    body += sprite(bridge, bridge["ink"], 878, 140, 58, 54, bottom=True)
    render(body, "Aquarium · pictured bridge wish",
           "Source reef, fish and bridge art. Matching wish inset is a fixture; no live UI/animation.",
           "aquarium-host.png")


def tidy():
    m = manifest("tidy")
    room = m["rooms"]["bedroom"]
    board = plate(room["file"], (0, 0, *room["design"]))
    surfaces = {s["id"]: s for s in room["surfaces"]}
    for name, surface in [("book", "bed-shelf"), ("alarmClock", "bed-windowsill"),
                          ("block", "bed-desk"), ("ball", "bed-floor")]:
        it = m["items"][name]
        aw, ah = it["art"]
        sr = surfaces[surface]
        board += sprite(it, (0, 0, aw, ah), sr["rect"][0] + sr["rect"][2] / 2, sr["restY"],
                        *it["repo"], bottom=True)
    board += '<path d="M 460 440 Q 605 337 721 306" fill="none" stroke="#654849" stroke-width="4" stroke-dasharray="6 8"/>'
    render(board, "Tidy · rejected-drop direction reference",
           "Production plate and surfaces. Dotted path is a proof annotation, not executed gameplay.",
           "tidy-host.png")


def best(n, w, h):
    for compact in (False, True):
        if compact and n > 13:
            break
        gap, rgap, pad, limit = (10, 10, 12, 44) if compact else (24, 16, 32, 140)
        fits = []
        for col in range(1, n + 1):
            rows = math.ceil(n / col)
            tile = math.floor(min((h-24-rgap*(rows-1))/rows-5, (w-2*pad-gap*(col-1))/col, 260))
            if tile >= limit:
                fits.append((col, tile))
        if fits:
            col, tile = max(fits, key=lambda item: item[1])
            return col, tile, gap, rgap, False
    col = 1
    while col < n and (w-64-24*col)/(col+1) >= 160:
        col += 1
    return col, max(44, min((w-64-24*(col-1))/col, 260)), 24, 16, True


def home():
    registry = (SRC / "Drawer/GameRegistry.swift").read_text(encoding="utf-8")
    names = re.findall(r"(?m)^\s*(\w+)Game\.entry,?\s*$", registry)
    assert "Aquarium" in names and "Tidy" in names
    names = [n if n in {"PetVet", "Bakery", "IceCream", "Pizza", "Potion", "Garden", "Aquarium", "Tidy"}
             else "Other chapter" for n in names]
    n = len(names)
    stage = rect(0, 0, 1024, 500, "#F4E3CA")
    stage += text(30, 35, f"Fitting example · {n} registered chapters", 20)
    col, tile, gap, rgap, scroll = best(n, 600, 325)
    rows = math.ceil(n / col)
    sizes = [n//rows + int(i < n % rows) for i in range(rows)]
    stage += rect(28, 51, 600, 325, "#FFF7E7", 12)
    k = 0
    for i, nc in enumerate(sizes):
        left = 28 + (600 - nc*tile - (nc-1)*gap)/2
        yy = 51 + 12 + i*(tile+5+rgap)
        for j in range(nc):
            xx = left + j*(tile+gap)
            stage += rect(xx, yy, tile, tile, "#D9BFA4", 6)
            stage += text(xx+4, yy+16, names[k], 10)
            k += 1
    assert not scroll, "choose a sufficiently tall comparison geometry"
    col2, tile2, _, row_gap2, scroll2 = best(n, 320, 140)
    assert scroll2, "chosen reduced viewport should use actual scroll branch"
    stage += text(650, 35, "Deliberately short viewport", 20)
    stage += rect(650, 51, 320, 140, "#E1E8C8", 12, 'stroke="#46635E" stroke-width="3"')
    stage += text(666, 105, "Aquarium", 24)
    stage += text(666, 137, "Return target scrolled into view", 16)
    stage += text(651, 226, f"Body 320 × 140 pt; {col2} column; {tile2:g} pt tile", 17)
    stage += text(651, 254, f"Row spacing: {row_gap2} pt", 17)
    stage += text(650, 295, "Centered scroll offset is clamped", 16)
    stage += text(650, 320, "at either end of the real grid.", 16)
    render(stage, "Home picker / Drawer · return focus geometry",
           "Source layout diagram. Text is explanatory, not native icons, chrome or focus evidence.",
           "drawer-host.png", height=500)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    cases = {"garden": garden, "aquarium": aquarium, "tidy": tidy, "drawer": home}
    parser.add_argument("rooms", nargs="*", choices=tuple(cases), default=None)
    args = parser.parse_args()
    OUT.mkdir(parents=True, exist_ok=True)
    for case in args.rooms or cases:
        cases[case]()


if __name__ == "__main__":
    main()
