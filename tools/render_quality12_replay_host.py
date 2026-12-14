"""Pictorial Home replay control, at source sizes inside phone/iPad point boxes.

Replays shipped Pet Vet puppy paths as a tile-art excerpt, solid core colors and
measured badge geometry; the rest of the picker and SF glyph raster are omitted.
Run from the repository root on WSL: python3 -B tools/render_quality12_replay_host.py
"""
import argparse
import math
from pathlib import Path
import subprocess
import tempfile

from render_station_host_samples import ROOT, group, manifest, rect, sprite, text

OUT = ROOT / "docs/art/proof/native-aaa-quality12/home-replay-host.jpg"
SOURCE = ROOT / "App/Sources/Drawer/DrawerView.swift"
INK = "#2E4057"
CREAM = "#FDF8EE"
OAT = "#F4EBD9"
BLUSH = "#E6D7BC"
LEDGE = "#D8C5A3"
MINT = "#8EC7BA"
VIEWPORTS = ((1024, 768, False), (667, 375, True))


def dimensions(compact):
    size = 48 if compact else 60
    badge = min(23, max(17, math.floor(size * .37)))
    assert size >= 44 and badge + 2 <= size * .42
    return size, badge


def tile(art, size, badge=None):
    scale = size / 300
    bg = rect(0, 4, size, size, LEDGE, 56 * scale)
    bg += rect(0, 0, size, size, CREAM, 56 * scale, f'stroke="{BLUSH}" stroke-width="3"')
    bg += rect(12 * scale, 12 * scale, 276 * scale, 276 * scale, MINT, 42 * scale)
    puppy = art["items"]["patient:puppy"]
    bg += sprite(puppy, puppy["artRect"], size / 2, size / 2, 254 * scale, 254 * scale)
    if badge is not None:
        x = y = size - 2 - badge / 2
        bg += f'<circle cx="{x}" cy="{y}" r="{badge/2-.8}" fill="{CREAM}" stroke="{INK}" stroke-width="1.6"/>'
        # A clockwise vector proxy; native uses SF Symbols arrow.clockwise.
        glyph = (f'<path d="M-.31-.13 A.31.31 0 1 1-.29 .19 M.08-.31 H.34 V-.55" '
                 f'fill="none" stroke="{INK}" stroke-width=".12" stroke-linecap="round" stroke-linejoin="round"/>')
        bg += group(glyph, f"translate({x} {y}) scale({badge * .70})")
    return bg


def viewport(x, y, w, h, compact, art):
    size, badge = dimensions(compact)
    # Isolate the one revised tile in the full reference viewport. The header
    # height follows the existing 64pt sound control + 12/6pt vertical insets.
    body = rect(0, 0, w, h, OAT, 0, f'stroke="{BLUSH}" stroke-width="2"')
    body += rect(0, 0, w, 82, CREAM) + rect(0, 80, w, 2, BLUSH)
    target_y = 12 + (64-size)/2
    body += group(tile(art, size, badge), f"translate({(w-size)/2} {target_y})")
    body += text(28, 115, f"Replay target {size} × {size} pt • badge Ø{badge} pt", 20, INK)
    body += text(28, 150, "Rest of picker intentionally omitted.", 18, INK)
    return group(body, f"translate({x} {y})")


def replay():
    assert all(term in SOURCE.read_text(encoding="utf-8") for term in (
        'compact ? 48 : 60', 'tile * 0.37', 'min(23, max(17,',
        'DrawerReplayBadge(diameter:', 'ChromeIcon(name: "arrow.clockwise"',
        'lineWidth: 1.6', '.padding(2)', '.allowsHitTesting(false)'))
    art = manifest("petvet")
    w, h = 1776, 914
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}">'
           + rect(0, 0, w, h, CREAM)
           + text(28, 38, "Home picker • replay is a different action", 31, INK)
           + text(28, 68, "HOST SOURCE DETAIL • original Pet Vet paths • not an iOS screenshot", 19, INK))
    for (vw, vh, compact), (x, y), caption in zip(
            VIEWPORTS, ((26, 113), (1080, 113)),
            ("iPad landscape • 1024 × 768 pt", "iPhone SE landscape • 667 × 375 pt")):
        svg += text(x, y-10, caption, 20, INK) + viewport(x, y, vw, vh, compact, art)
    svg += text(1108, 550, "Phone tile enlarged 3× for inspection", 23, INK)
    size, badge = dimensions(True)
    svg += group(tile(art, size), "translate(1110 582) scale(3)")
    svg += group(tile(art, size, badge), "translate(1380 582) scale(3)")
    svg += text(1110, 765, "Before: same picture", 19, INK)
    svg += text(1380, 765, "After: replay corner mark", 19, INK)
    svg += text(1108, 820, "Cropped real puppy artwork; illustrative arrow.", 19, INK)
    svg += text(1108, 850, "Badge position, size, and palette from Swift.", 19, INK)
    return svg + "</svg>"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    svg = replay()
    print("2 viewport boxes; 60/48 pt targets; 22/17 pt badges; native puppy path excerpt")
    if args.check:
        return
    OUT.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        src = Path(tmp) / "replay.svg"
        src.write_text(svg, encoding="utf-8")
        subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y",
                        "-c:v", "librsvg", "-i", str(src), "-frames:v", "1",
                        "-q:v", "3", "-update", "1", str(OUT)], check=True)


if __name__ == "__main__":
    main()
