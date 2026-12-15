#!/usr/bin/env python3
"""Build complete AAA Felt Board wool-felt assets via Chrome SVG2 + C-fast PIL fuzzy-wool engine.

Outputs to App/Resources/Games/FeltBoard/:
  - 6 dense layered 2x Retina (2048x1536 RGB) Bluey-storybook wool-felt diorama boards
  - 48 crisp 4x Retina (512x512 RGBA) fuzzy-edged stacked wool-felt appliqué cutouts
  - 1 cozy 8-pocket woven oatmeal wool tray backing (512x1536 RGB) -> tray-felt.png
  - 1 seamless directional brushed wool-nap sheen overlay tile (256x256 RGBA) -> wool-nap-tile.png
"""
from __future__ import annotations

import io
import sys
import time
from pathlib import Path

from PIL import Image
from playwright.sync_api import sync_playwright

THIS_DIR = Path(__file__).resolve().parent
ROOT = THIS_DIR.parents[1]
if str(THIS_DIR) not in sys.path:
    sys.path.insert(0, str(THIS_DIR))

from felt_boards_svg import (
    board_aquarium_svg,
    board_bakery_svg,
    board_fairy_svg,
    board_mermaid_svg,
    board_princess_svg,
    board_unicorn_svg,
    tray_felt_svg,
)
from felt_craft_engine import (
    apply_fuzzy_felt_cutout,
    apply_wool_texture_rgb,
    make_merino_wool_tile,
    make_wool_nap_tile,
)
from felt_cutouts_svg import PIECES_SVG, wrap_piece_svg

OUT = ROOT / "App/Resources/Games/FeltBoard"
OUT.mkdir(parents=True, exist_ok=True)


def main() -> None:
    t0 = time.time()
    wool_tile = make_merino_wool_tile(size=512, seed=108)
    nap_tile = make_wool_nap_tile(size=256, seed=77)
    nap_tile.save(OUT / "wool-nap-tile.png", "PNG", optimize=True)
    print(f"Wrote wool-nap-tile.png ({nap_tile.size})")

    boards = {
        "princess": board_princess_svg(),
        "unicorn": board_unicorn_svg(),
        "mermaid": board_mermaid_svg(),
        "fairy": board_fairy_svg(),
        "bakery": board_bakery_svg(),
        "aquarium": board_aquarium_svg(),
    }

    with sync_playwright() as pw:
        browser = pw.chromium.launch(executable_path="/usr/bin/google-chrome", args=["--no-sandbox"])

        # 1. Render 6 dense layered wool-felt boards (2048x1536 RGB)
        bpage = browser.new_page(viewport={"width": 2048, "height": 1536}, device_scale_factor=1)
        for sid, html in boards.items():
            bpage.set_content(html, wait_until="load")
            png = bpage.screenshot(type="png")
            im = Image.open(io.BytesIO(png)).convert("RGB")
            im = apply_wool_texture_rgb(im, wool_tile, strength=0.35)
            im.save(OUT / f"board-{sid}.png", "PNG", optimize=True)
            print(f"Wrote board-{sid}.png ({im.size})")

        # 2. Render 8-pocket cozy oatmeal wool tray (512x1536 RGB)
        tpage = browser.new_page(viewport={"width": 512, "height": 1536}, device_scale_factor=1)
        tpage.set_content(tray_felt_svg(), wait_until="load")
        timg = apply_wool_texture_rgb(Image.open(io.BytesIO(tpage.screenshot(type="png"))).convert("RGB"), wool_tile, strength=0.36)
        timg.save(OUT / "tray-felt.png", "PNG", optimize=True)
        print(f"Wrote tray-felt.png ({timg.size})")

        # 3. Render 48 fuzzy-edged wool-felt appliqué cutouts (512x512 RGBA)
        ppage = browser.new_page(viewport={"width": 512, "height": 512}, device_scale_factor=1)
        for idx, (key, inner) in enumerate(sorted(PIECES_SVG.items())):
            ppage.set_content(wrap_piece_svg(inner), wait_until="load")
            png = ppage.screenshot(type="png", omit_background=True)
            pim = Image.open(io.BytesIO(png)).convert("RGBA")
            pim = apply_fuzzy_felt_cutout(pim, wool_tile, seed=1001 + idx * 37)
            pim.save(OUT / f"piece-{key}.png", "PNG", optimize=True)
            print(f"Wrote piece-{key}.png ({pim.size})")

        browser.close()

    print(f"Completed all FeltBoard assets in {time.time() - t0:.2f}s")


if __name__ == "__main__":
    main()
