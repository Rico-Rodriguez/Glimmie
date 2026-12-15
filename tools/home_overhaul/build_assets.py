#!/usr/bin/env python3
"""Build crisp high-res Bluey picture-book Home & Picker assets via Chrome SVG2 + Pillow.

Outputs to App/Resources/Games/Home/:
  - 4 layered neighborhood backdrops (2048x1536 RGB)
  - 17 bespoke bottom-seated cottages (512x640 RGBA, zero white halo, zero near-black)
  - 3 seated puppy mascot poses (512x512 RGBA: awake, blink, wave)
  - 4 razor-sharp neighborhood tab emblems (256x256 RGBA)
"""
from __future__ import annotations

import argparse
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

from backdrops_svg import bg_meadow_svg  # noqa: E402
from cottages_svg import LANE1_COTTAGES_SVG  # noqa: E402
from mascot_svg import mascot_svg  # noqa: E402
from paper_craft import (  # noqa: E402
    apply_paper_grain_rgb,
    apply_paper_grain_rgba,
    count_near_black,
    make_paper_grain_tile,
    trim_and_seat_rgba,
)
from tabs_svg import TABS_SVG  # noqa: E402

OUT = ROOT / "App/Resources/Games/Home"


def _all_backdrops() -> dict[str, callable]:
    import backdrops_svg

    out = {"meadow": backdrops_svg.bg_meadow_svg}
    for name, fn_name in (("terrace", "bg_terrace_svg"), ("market", "bg_market_svg"), ("creek", "bg_creek_svg")):
        if hasattr(backdrops_svg, fn_name):
            out[name] = getattr(backdrops_svg, fn_name)
    return out


def _all_cottages() -> dict[str, callable]:
    import cottages_svg

    if hasattr(cottages_svg, "ALL_COTTAGES_SVG"):
        return dict(cottages_svg.ALL_COTTAGES_SVG)
    return dict(cottages_svg.LANE1_COTTAGES_SVG)


def build(early_sample: bool = False) -> None:
    t0 = time.time()
    OUT.mkdir(parents=True, exist_ok=True)
    grain_tile = make_paper_grain_tile(size=512, seed=409)

    backdrops = {"meadow": bg_meadow_svg} if early_sample else _all_backdrops()
    cottages = dict(LANE1_COTTAGES_SVG) if early_sample else _all_cottages()
    mascot_poses = ("awake", "blink", "wave")

    with sync_playwright() as pw:
        browser = pw.chromium.launch(
            executable_path="/usr/bin/google-chrome",
            args=["--no-sandbox", "--disable-gpu", "--disable-dev-shm-usage"],
        )

        # 1. Backdrops (2048x1536 RGB)
        bpage = browser.new_page(viewport={"width": 2048, "height": 1536}, device_scale_factor=1)
        for lane, make_html in backdrops.items():
            bpage.set_content(make_html(), wait_until="load")
            png = bpage.screenshot(type="png")
            im = Image.open(io.BytesIO(png)).convert("RGB")
            im = apply_paper_grain_rgb(im, grain_tile, strength=0.14)
            assert count_near_black(im) == 0, f"Near-black found in bg-{lane}.png"
            dst = OUT / f"bg-{lane}.png"
            im.save(dst, "PNG", optimize=True)
            print(f"Wrote {dst.name}: {im.size}, {dst.stat().st_size // 1024} KB")

        # 2. Cottages (512x640 RGBA, bottom doorstep anchored at y=620)
        cpage = browser.new_page(viewport={"width": 512, "height": 640}, device_scale_factor=1)
        for room_id, make_html in cottages.items():
            cpage.set_content(make_html(), wait_until="load")
            png = cpage.screenshot(type="png", omit_background=True)
            im = Image.open(io.BytesIO(png)).convert("RGBA")
            im = trim_and_seat_rgba(im, target_w=512, target_h=640, max_w=478, max_h=602, bottom_y=634)
            im = apply_paper_grain_rgba(im, grain_tile, strength=0.12)
            assert count_near_black(im) == 0, f"Near-black found in cottage-{room_id}.png"
            dst = OUT / f"cottage-{room_id}.png"
            im.save(dst, "PNG", optimize=True)
            print(f"Wrote {dst.name}: {im.size}, {dst.stat().st_size // 1024} KB")

        # 3. Mascot poses (512x512 RGBA, shared union transform so head & paws never shift across poses)
        mpage = browser.new_page(viewport={"width": 512, "height": 512}, device_scale_factor=1)
        raw_mascot: dict[str, Image.Image] = {}
        union_bbox: tuple[int, int, int, int] | None = None
        for pose in mascot_poses:
            mpage.set_content(mascot_svg(pose), wait_until="load")
            png = mpage.screenshot(type="png", omit_background=True)
            im = Image.open(io.BytesIO(png)).convert("RGBA")
            raw_mascot[pose] = im
            mask = im.getchannel("A").point(lambda a: 255 if a >= 16 else 0)
            bb = mask.getbbox()
            if bb:
                if union_bbox is None:
                    union_bbox = bb
                else:
                    union_bbox = (
                        min(union_bbox[0], bb[0]),
                        min(union_bbox[1], bb[1]),
                        max(union_bbox[2], bb[2]),
                        max(union_bbox[3], bb[3]),
                    )
        assert union_bbox is not None
        ux0, uy0, ux1, uy1 = union_bbox
        ucw, uch = ux1 - ux0, uy1 - uy0
        m_scale = min(452 / max(1, ucw), 462 / max(1, uch))
        mnw = max(1, int(round(ucw * m_scale)))
        mnh = max(1, int(round(uch * m_scale)))
        mpx = (512 - mnw) // 2
        mpy = max(0, 502 - mnh)
        for pose, raw in raw_mascot.items():
            cropped = raw.crop(union_bbox).resize((mnw, mnh), Image.Resampling.LANCZOS)
            im = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
            im.paste(cropped, (mpx, mpy), cropped)
            im = apply_paper_grain_rgba(im, grain_tile, strength=0.10)
            assert count_near_black(im) == 0, f"Near-black found in mascot-{pose}.png"
            dst = OUT / f"mascot-{pose}.png"
            im.save(dst, "PNG", optimize=True)
            print(f"Wrote {dst.name}: {im.size}, {dst.stat().st_size // 1024} KB")

        # 4. Tab Emblems (512x512 -> 256x256 RGBA)
        for lane, make_html in TABS_SVG.items():
            mpage.set_content(make_html(), wait_until="load")
            png = mpage.screenshot(type="png", omit_background=True)
            im = Image.open(io.BytesIO(png)).convert("RGBA")
            im = im.resize((256, 256), Image.Resampling.LANCZOS)
            assert count_near_black(im) == 0, f"Near-black found in tab-{lane}.png"
            dst = OUT / f"tab-{lane}.png"
            im.save(dst, "PNG", optimize=True)
            print(f"Wrote {dst.name}: {im.size}, {dst.stat().st_size // 1024} KB")

        browser.close()

    print(f"Done in {time.time() - t0:.2f}s (early_sample={early_sample})")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--early-sample", action="store_true")
    args = ap.parse_args()
    build(early_sample=args.early_sample)
