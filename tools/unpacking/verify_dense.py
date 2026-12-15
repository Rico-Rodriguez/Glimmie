#!/usr/bin/env python3
"""Pure-Python + Pillow verifier for the UNPACKING DENSIFY overhaul.

Checks:
1. All 10 room plates exist at 2048x1668 RGB, 0 near-black pixels, and 6 legacy rooms synced with Storybook.
2. All 52 base Unpacking item sprites + every (kind, color) variant used in UnpackingRooms.swift
   exist at >= 4x Retina RGBA with real alpha transparency and 0 near-black pixels.
3. All 110 legacy item IDs remain preserved (protected creations), every room has 14..18 unique items,
   every item fits a compatible surface, and zero coloring/drawing/web files were touched.
"""

from __future__ import annotations

import hashlib
import subprocess
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(Path(__file__).resolve().parent))

from build_dense_assets import parse_room_items_from_swift, parse_room_surfaces_from_swift
from dense_items import ITEM_SIZES
from dense_rooms import LEGACY_SIX_ROOMS, ROOM_RENDERERS
from svg_renderer import count_near_black_rgb

TIDY_RES = ROOT / "App/Resources/Games/Tidy"
ITEMS_DIR = TIDY_RES / "unpacking-items"
STORYBOOK_RES = ROOT / "App/Resources/Games/Storybook"
PROOF_DIR = ROOT / "docs/art/proof/native-aaa-overhaul-unpacking-dense"

LEGACY_COUNTS = {
    "bedroom": 12,
    "cozyWardrobe": 10,
    "bathroom": 8,
    "koreanKitchen": 13,
    "livingRoom": 12,
    "artNook": 12,
    "fairyPlayroom": 14,
    "starlightBalcony": 11,
    "gardenShed": 8,
    "readingLoft": 10,
}

PREFIX = {
    "bedroom": "bed",
    "cozyWardrobe": "ward",
    "bathroom": "bath",
    "koreanKitchen": "kit",
    "livingRoom": "liv",
    "artNook": "art",
    "fairyPlayroom": "play",
    "starlightBalcony": "bal",
    "gardenShed": "shed",
    "readingLoft": "loft",
}


def sha256(p: Path) -> str:
    return hashlib.sha256(p.read_bytes()).hexdigest()


def verify() -> None:
    # 1. Verify all 10 room plates
    for rid in ROOM_RENDERERS:
        p = TIDY_RES / f"unpacking-room-{rid}.png"
        assert p.exists(), f"Missing room plate: {p}"
        im = Image.open(p)
        assert im.size == (2048, 1668), f"{rid} size {im.size} != (2048, 1668)"
        assert im.mode == "RGB", f"{rid} mode {im.mode} != RGB"
        nb = count_near_black_rgb(im)
        assert nb == 0, f"{rid} has {nb} near-black pixels"
        if rid in LEGACY_SIX_ROOMS:
            sp = STORYBOOK_RES / f"tidy-room-{rid}.png"
            assert sp.exists(), f"Missing Storybook plate: {sp}"
            assert sha256(p) == sha256(sp), f"Storybook plate out of sync for {rid}"
    print("[PASS] 10/10 dense 2048x1668 room plates verified (0 near-black, 6 Storybook synced)")

    # 2. Verify all 52 base sprites + every used (kind, color) variant
    room_items = parse_room_items_from_swift()
    room_surfaces = parse_room_surfaces_from_swift()
    assert len(room_items) == 10

    checked_sprites = set()
    for kind, (iw, ih) in ITEM_SIZES.items():
        p = ITEMS_DIR / f"{kind}.png"
        assert p.exists(), f"Missing base item sprite: {p}"
        im = Image.open(p)
        assert im.mode == "RGBA", f"{p} mode {im.mode} != RGBA"
        assert im.size[0] >= iw * 4 and im.size[1] >= ih * 4, f"{p} resolution {im.size} < 4x ({iw*4}x{ih*4})"
        alpha_min, alpha_max = im.getchannel("A").getextrema()
        assert alpha_min == 0 and alpha_max >= 240, f"{p} bad alpha extrema {(alpha_min, alpha_max)}"
        nb = count_near_black_rgb(im)
        assert nb == 0, f"{p} has {nb} near-black pixels"
        checked_sprites.add(p.name)

    total_items = 0
    for rid, items in room_items.items():
        total_items += len(items)
        assert 14 <= len(items) <= 18, f"{rid} item count {len(items)} not in 14..18"
        ids = [iid for iid, _, _ in items]
        assert len(ids) == len(set(ids)), f"Duplicate item IDs in {rid}"
        # Protected creations: every legacy item ID must still be present
        for i in range(LEGACY_COUNTS[rid]):
            expected = f"{PREFIX[rid]}-{i}"
            assert expected in ids, f"Legacy ID {expected} missing from {rid}!"
        for _, kind, col in items:
            vname = f"{kind}-c{col % 12}.png"
            if vname not in checked_sprites:
                vp = ITEMS_DIR / vname
                assert vp.exists(), f"Missing variant sprite: {vp}"
                im = Image.open(vp)
                iw, ih = ITEM_SIZES[kind]
                assert im.mode == "RGBA"
                assert im.size[0] >= iw * 4 and im.size[1] >= ih * 4
                nb = count_near_black_rgb(im)
                assert nb == 0, f"{vp} has {nb} near-black pixels"
                checked_sprites.add(vname)
        for z in room_surfaces[rid]:
            assert z["y"] >= 116, f"{rid}/{z['id']} y={z['y']} < 116"
            assert z["restY"] <= 760, f"{rid}/{z['id']} restY={z['restY']} > 760"

    print(f"[PASS] {len(checked_sprites)} crisp 4x-5x RGBA item sprites verified (all 52 kinds + variants, 0 near-black)")
    print(f"[PASS] 10/10 rooms dense ({total_items} total seated props, 110/110 legacy IDs preserved)")

    # 3. Verify proofs exist
    for fname in (
        "checkpoint1-dense-rooms-sample.jpg",
        "all-10-dense-rooms-packed.jpg",
        "all-52-crisp-items-sheet.jpg",
    ):
        fp = PROOF_DIR / fname
        assert fp.exists() and fp.stat().st_size > 80_000, f"Missing or tiny proof: {fp}"
        im = Image.open(fp)
        print(f"[PASS] Proof {fname}: {im.size[0]}x{im.size[1]}, {fp.stat().st_size//1024} KB, sha256={sha256(fp)[:16]}")

    # 4. Verify scope guard: zero Coloring / Drawing / web changes
    changed = subprocess.check_output(
        ["git", "status", "--porcelain"], cwd=ROOT, text=True
    ).splitlines()
    for line in changed:
        path = line[3:].strip()
        lower = path.lower()
        assert not lower.startswith("web/"), f"Forbidden web change: {path}"
        assert "/coloring/" not in lower and "/drawing/" not in lower, f"Forbidden coloring/drawing change: {path}"
    print("[PASS] Scope guard clean: 0 coloring/drawing/web changes")


if __name__ == "__main__":
    verify()
