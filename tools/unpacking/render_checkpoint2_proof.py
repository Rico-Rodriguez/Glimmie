#!/usr/bin/env python3
"""Render checkpoint-2 proof sheet:
1) Side-by-side BEFORE (037154e) vs AFTER (current saturation/enrichment) on 3 hero rooms.
2) Interactive Cozy Wardrobe doors CLOSED vs OPEN + open containers with peeking treasures.
Note: Host-rendered from the bundled 2x Retina room plates & 4x Retina sprites (not iOS device capture).
"""

from __future__ import annotations

import io
import subprocess
import sys
from pathlib import Path
from typing import Dict

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(Path(__file__).resolve().parent))

from build_dense_assets import (
    ITEMS_DIR,
    PROOF_DIR,
    TIDY_RES,
    compose_packed_room,
    load_font,
    parse_room_items_from_swift,
    parse_room_surfaces_from_swift,
    seat_room_items,
)

BEFORE_COMMIT = "037154e"


def load_git_plate(commit: str, room_id: str) -> Image.Image:
    rel = f"App/Resources/Games/Tidy/unpacking-room-{room_id}.png"
    raw = subprocess.check_output(["git", "show", f"{commit}:{rel}"], cwd=ROOT)
    return Image.open(io.BytesIO(raw)).convert("RGB")


def load_sprites() -> Dict[str, Image.Image]:
    cache: Dict[str, Image.Image] = {}
    for p in ITEMS_DIR.glob("*.png"):
        cache[p.stem] = Image.open(p).convert("RGBA")
    return cache


def draw_wardrobe_doors_2x(img: Image.Image, open_amount: float) -> Image.Image:
    """Faithful 2x host render of UnpackingRoomArt.drawWardrobeDoors (rect 112,148,482,428)."""
    out = img.convert("RGBA")
    overlay = Image.new("RGBA", out.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)
    rx, ry, rw, rh = 112 * 2, 148 * 2, 482 * 2, 428 * 2
    ink = (110, 78, 57, 255)
    wood_mid = (210, 156, 99, 255)
    wood_panel = (243, 215, 176, 255)
    wood_edge = (179, 125, 71, 255)
    panel_stroke = (158, 106, 60, 255)
    brass = (236, 192, 82, 255)
    spec = (255, 248, 214, 215)

    if open_amount < 0.5:
        lw = rw // 2
        leaves = [
            (True, (rx, ry, rx + lw, ry + rh)),
            (False, (rx + rw - lw, ry, rx + rw, ry + rh)),
        ]
        folded = False
    else:
        lw = 56
        leaves = [
            (True, (rx - lw + 12, ry + 4, rx + 12, ry + rh - 4)),
            (False, (rx + rw - 12, ry + 4, rx + rw - 12 + lw, ry + rh - 4)),
        ]
        folded = True

    shadow_layer = Image.new("RGBA", out.size, (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow_layer)
    for is_left, (x0, y0, x1, y1) in leaves:
        sh = (10 if is_left else -10) if folded else 0
        sd.rounded_rectangle((x0 + sh, y0 + 8, x1 + sh, y1 + 8), radius=12, fill=(91, 67, 51, 36 if folded else 42))
    out.alpha_composite(shadow_layer)

    if not folded:
        d.rectangle((rx + rw // 2 - 10, ry, rx + rw // 2 + 10, ry + rh), fill=wood_edge)

    for is_left, (x0, y0, x1, y1) in leaves:
        d.rounded_rectangle((x0, y0, x1, y1), radius=10, fill=wood_edge if folded else wood_mid, outline=ink, width=5)
        w = x1 - x0
        h = y1 - y0
        if w >= 76:
            ix = min(36, int(w * 0.14))
            tp = (x0 + ix, y0 + 40, x1 - ix, y0 + 40 + int(h * 0.48))
            bp = (x0 + ix, tp[3] + 36, x1 - ix, y1 - 40)
            for p in (tp, bp):
                d.rounded_rectangle(p, radius=10, fill=wood_panel, outline=panel_stroke, width=4)
        hx = (x1 - 10 if folded else x0 + 4) if is_left else (x0 + 2 if folded else x1 - 12)
        for hy in (ry + 108, ry + rh - 136):
            d.rounded_rectangle((hx, hy, hx + 10, hy + 36), radius=4, fill=brass, outline=ink, width=2)
        if folded:
            kx = x0 + 18 if is_left else x1 - 18
        else:
            kx = x1 - min(40, int(w * 0.24)) if is_left else x0 + min(40, int(w * 0.24))
        ky = ry + rh // 2 + 16
        d.ellipse((kx - 16, ky - 16, kx + 16, ky + 16), fill=brass, outline=ink, width=4)
        d.ellipse((kx - 7, ky - 9, kx + 3, ky - 1), fill=spec)

    out.alpha_composite(overlay)
    return out.convert("RGB")


def draw_peeking_suitcase_and_basket_2x(
    img: Image.Image,
    sprite_cache: Dict[str, Image.Image],
    opened: bool,
) -> Image.Image:
    """Render Cozy Wardrobe's vintage suitcase (158,638,140,110) & woven basket (726,638,136,110) at 2x."""
    out = img.convert("RGBA")
    d = ImageDraw.Draw(out)
    ink = (107, 78, 61, 255)
    leather = (198, 139, 89, 255)
    brass = (244, 207, 101, 255)

    # Suitcase at (158, 638, 140, 110)
    sx, sy, sw, sh = 158 * 2, 638 * 2, 140 * 2, 110 * 2
    shell = (244, 207, 101, 255)
    by0 = sy + 36
    d.ellipse((sx - 12, sy + sh - 10, sx + sw + 12, sy + sh + 18), fill=(91, 83, 76, 56))
    if opened:
        lid = (sx + 8, by0 - 92, sx + sw - 8, by0 + 12)
        d.rounded_rectangle(lid, radius=24, fill=(253, 248, 238, 255), outline=shell, width=10)
        d.rounded_rectangle(lid, radius=24, outline=ink, width=5)
        spr = sprite_cache.get("dressHanger-c0") or sprite_cache["dressHanger"]
        pw, ph = int(74 * 1.45), int(112 * 1.45)
        peek = spr.resize((pw, ph), Image.Resampling.LANCZOS)
        crop_h = min(ph, 128)
        out.alpha_composite(peek.crop((0, 0, pw, crop_h)), (sx + sw // 2 - pw // 2, by0 - 92))
        d.ellipse((sx + 26, by0 - 30, sx + sw - 26, by0 + 18), fill=(253, 248, 238, 255), outline=(198, 169, 132, 255), width=3)
    else:
        d.arc((sx + sw // 2 - 48, sy - 6, sx + sw // 2 + 48, by0 + 36), 180, 360, fill=ink, width=14)
        d.arc((sx + sw // 2 - 46, sy - 2, sx + sw // 2 + 46, by0 + 36), 180, 360, fill=leather, width=8)
    d.rounded_rectangle((sx, by0, sx + sw, sy + sh), radius=32, fill=shell, outline=ink, width=5)
    for stx in (sx + 56, sx + sw - 80):
        d.rounded_rectangle((stx, by0 + 4, stx + 24, sy + sh - 4), radius=6, fill=leather, outline=(159, 107, 62, 255), width=3)
        d.rounded_rectangle((stx - 4, by0 + (10 if opened else 24), stx + 28, by0 + (34 if opened else 48)), radius=7, fill=brass, outline=ink, width=4)

    # Woven basket at (726, 638, 136, 110)
    bx, by, bw, bh = 726 * 2, 638 * 2, 136 * 2, 110 * 2
    rim_y = by + 40
    wicker = (219, 178, 129, 255)
    d.ellipse((bx - 12, by + bh - 10, bx + bw + 12, by + bh + 18), fill=(91, 83, 76, 56))
    if opened:
        d.ellipse((bx + 16, rim_y - 16, bx + bw - 16, rim_y + 20), fill=(148, 109, 72, 255))
        spr = sprite_cache.get("plushBunny-c6") or sprite_cache["plushBunny"]
        pw, ph = int(66 * 1.45), int(90 * 1.45)
        peek = spr.resize((pw, ph), Image.Resampling.LANCZOS)
        crop_h = min(ph, 110)
        out.alpha_composite(peek.crop((0, 0, pw, crop_h)), (bx + bw // 2 - pw // 2, rim_y - 78))
        d.ellipse((bx + 24, rim_y - 24, bx + bw - 24, rim_y + 18), fill=(253, 248, 238, 255), outline=(198, 169, 132, 255), width=3)
    else:
        d.rounded_rectangle((bx, rim_y - 34, bx + bw, rim_y + 8), radius=20, fill=wicker, outline=ink, width=5)
        d.ellipse((bx + bw // 2 - 16, rim_y - 48, bx + bw // 2 + 16, rim_y - 26), fill=(190, 145, 94, 255), outline=ink, width=4)
    d.polygon(
        [(bx + 8, rim_y + 12), (bx + bw - 8, rim_y + 12), (bx + bw - 28, by + bh - 10), (bx + 28, by + bh - 10)],
        fill=wicker,
        outline=ink,
    )
    d.rounded_rectangle((bx + 4, rim_y - 4, bx + bw - 4, rim_y + 32), radius=16, fill=(253, 248, 238, 255), outline=ink, width=4)
    d.rounded_rectangle((bx + 16, rim_y + 6, bx + bw - 16, rim_y + 18), radius=6, fill=(212, 168, 116, 220))
    return out.convert("RGB")


def main():
    PROOF_DIR.mkdir(parents=True, exist_ok=True)
    sprite_cache = load_sprites()
    room_items = parse_room_items_from_swift()
    room_zones = parse_room_surfaces_from_swift()

    # 1. Before/After comparison on 3 enriched hero rooms (Korean Kitchen, Bedroom, Garden Shed)
    heroes = [
        ("koreanKitchen", "Warm Korean Kitchen — Diamond Wallpaper, Tile Frieze & Cafe Valance"),
        ("bedroom", "Storybook Bedroom — Richer Petal Pink Walls & Sky Gradient Window"),
        ("gardenShed", "Cozy Garden Shed — Sunlit Sky Window, Picket Fence & Sage Pegboard"),
    ]
    tw, th = 940, 766
    pad = 28
    header = 84
    row_lbl = 36
    ba_w = pad * 3 + tw * 2
    ba_h = header + len(heroes) * (th + row_lbl + pad) + pad
    ba = Image.new("RGB", (ba_w, ba_h), (250, 244, 232))
    d = ImageDraw.Draw(ba)
    f_title = load_font(30, bold=True)
    f_sub = load_font(18)
    f_lbl = load_font(20, bold=True)

    d.text((pad, 16), "UNPACKING CHECKPOINT 2 — BEFORE (037154e) vs AFTER (SATURATION & DETAIL PASS)", fill=(75, 56, 44), font=f_title)
    d.text((pad, 52), "Same 2048x1668 2x Retina geometry & seated props | Deeper Bluey storybook saturation & room storytelling", fill=(120, 95, 76), font=f_sub)

    for r_idx, (rid, desc) in enumerate(heroes):
        y0 = header + r_idx * (th + row_lbl + pad)
        placements = seat_room_items(rid, room_items[rid], room_zones[rid])
        before_plate = load_git_plate(BEFORE_COMMIT, rid)
        after_plate = Image.open(TIDY_RES / f"unpacking-room-{rid}.png").convert("RGB")
        before_packed = compose_packed_room(rid, before_plate, placements, sprite_cache).resize((tw, th), Image.Resampling.LANCZOS)
        after_packed = compose_packed_room(rid, after_plate, placements, sprite_cache).resize((tw, th), Image.Resampling.LANCZOS)

        d.text((pad, y0), f"BEFORE (037154e) — {rid}", fill=(126, 98, 80), font=f_lbl)
        d.text((pad * 2 + tw, y0), f"AFTER — {desc}", fill=(75, 56, 44), font=f_lbl)
        ba.paste(before_packed, (pad, y0 + row_lbl))
        ba.paste(after_packed, (pad * 2 + tw, y0 + row_lbl))
        d.rectangle((pad, y0 + row_lbl, pad + tw, y0 + row_lbl + th), outline=(185, 160, 134), width=3)
        d.rectangle((pad * 2 + tw, y0 + row_lbl, pad * 2 + tw * 2, y0 + row_lbl + th), outline=(110, 78, 57), width=4)

    ba_path = PROOF_DIR / "checkpoint2-before-after-rooms.jpg"
    ba.save(ba_path, "JPEG", quality=92)
    print(f"Wrote {ba_path} ({ba.size[0]}x{ba.size[1]}, {ba_path.stat().st_size // 1024} KB)")

    # 2. Cozy Wardrobe Interactive Doors (Closed vs Open + Peeking Open Containers)
    ward_plate = Image.open(TIDY_RES / "unpacking-room-cozyWardrobe.png").convert("RGB")
    ward_placements = seat_room_items("cozyWardrobe", room_items["cozyWardrobe"], room_zones["cozyWardrobe"])
    interior_ids = {"ward-top-shelf", "ward-rail", "ward-shoe-shelf"}
    # Closed state: only closed doors + closed containers (ready to unpack!)
    ward_closed = draw_wardrobe_doors_2x(ward_plate, 0.0)
    ward_closed = draw_peeking_suitcase_and_basket_2x(ward_closed, sprite_cache, opened=False)
    # Open state: seated wardrobe items inside + doors folded wide open + open suitcase/basket with peeking treasures!
    ward_open_base = compose_packed_room("cozyWardrobe", ward_plate, ward_placements, sprite_cache)
    ward_open = draw_wardrobe_doors_2x(ward_open_base, 1.0)
    ward_open = draw_peeking_suitcase_and_basket_2x(ward_open, sprite_cache, opened=True)

    vw, vh = 1024, 834
    vp_w = pad * 3 + vw * 2
    vp_h = header + vh + row_lbl + pad * 2
    vp = Image.new("RGB", (vp_w, vp_h), (250, 244, 232))
    vd = ImageDraw.Draw(vp)
    vd.text((pad, 16), "COZY WARDROBE — INTERACTIVE SHAKER OAK DOORS & PEEKING CONTAINERS (1024x834 STAGE)", fill=(75, 56, 44), font=f_title)
    vd.text((pad, 52), "Tap doors or drag hanging garment to swing open (wardrobe_open.wav + haptics) | Next item peeks from open containers", fill=(120, 95, 76), font=f_sub)
    vd.text((pad, header), "1. ARRIVAL — DOORS CLOSED & SEALED CONTAINERS", fill=(75, 56, 44), font=f_lbl)
    vd.text((pad * 2 + vw, header), "2. OPEN WARDROBE — HANGING CLOTHES, FOLDED DOORS & PEEKING CONTAINERS", fill=(75, 56, 44), font=f_lbl)
    vp.paste(ward_closed.resize((vw, vh), Image.Resampling.LANCZOS), (pad, header + row_lbl))
    vp.paste(ward_open.resize((vw, vh), Image.Resampling.LANCZOS), (pad * 2 + vw, header + row_lbl))
    vd.rectangle((pad, header + row_lbl, pad + vw, header + row_lbl + vh), outline=(110, 78, 57), width=4)
    vd.rectangle((pad * 2 + vw, header + row_lbl, pad * 2 + vw * 2, header + row_lbl + vh), outline=(110, 78, 57), width=4)

    vp_path = PROOF_DIR / "checkpoint2-wardrobe-and-containers-sample.jpg"
    vp.save(vp_path, "JPEG", quality=92)
    print(f"Wrote {vp_path} ({vp.size[0]}x{vp.size[1]}, {vp_path.stat().st_size // 1024} KB)")


if __name__ == "__main__":
    main()
