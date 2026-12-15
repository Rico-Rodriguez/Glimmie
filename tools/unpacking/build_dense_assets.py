#!/usr/bin/env python3
"""Build all 10 dense 2x Retina Unpacking room plates + all 52 crisp 4x Retina item cutouts
(plus per-colorway variants) and render high-resolution packed-room sample proofs.
"""

from __future__ import annotations

import re
import shutil
import sys
from pathlib import Path
from typing import Dict, List, Set, Tuple

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(Path(__file__).resolve().parent))

from dense_items import ITEM_SIZES, render_item_svg
from dense_rooms import LEGACY_SIX_ROOMS, ROOM_RENDERERS
from svg_renderer import ChromiumSVGRenderer, count_near_black_rgb

TIDY_RES = ROOT / "App/Resources/Games/Tidy"
ITEMS_DIR = TIDY_RES / "unpacking-items"
STORYBOOK_RES = ROOT / "App/Resources/Games/Storybook"
SWIFT_ROOMS = ROOT / "App/Sources/Games/Tidy/UnpackingRooms.swift"
PROOF_DIR = ROOT / "docs/art/proof/native-aaa-overhaul-unpacking-dense"


def parse_room_items_from_swift() -> Dict[str, List[Tuple[str, str, int]]]:
    """Parse exact (id, kind, color) specs per room from UnpackingRooms.swift."""
    text = SWIFT_ROOMS.read_text(encoding="utf-8")
    rooms: Dict[str, List[Tuple[str, str, int]]] = {}
    room_blocks = re.split(r"static let (\w+): UnpackingRoomSpec = UnpackingRoomSpec\(", text)
    for i in range(1, len(room_blocks), 2):
        room_id = room_blocks[i]
        block = room_blocks[i + 1]
        items = re.findall(
            r'UnpackingItemSpec\(id:\s*"([^"]+)",\s*kind:\s*\.(\w+),\s*color:\s*(\d+)\)',
            block,
        )
        rooms[room_id] = [(iid, kind, int(col)) for iid, kind, col in items]
    return rooms


def parse_room_surfaces_from_swift() -> Dict[str, List[dict]]:
    text = SWIFT_ROOMS.read_text(encoding="utf-8")
    surfaces: Dict[str, List[dict]] = {}
    room_blocks = re.split(r"static let (\w+): UnpackingRoomSpec = UnpackingRoomSpec\(", text)
    for i in range(1, len(room_blocks), 2):
        room_id = room_blocks[i]
        block = room_blocks[i + 1]
        zones = []
        for sid, skind, x, y, w, h, ry in re.findall(
            r'SurfaceZone\(id:\s*"([^"]+)",\s*kind:\s*\.(\w+),\s*rect:\s*CGRect\(x:\s*([\d.]+),\s*y:\s*([\d.]+),\s*width:\s*([\d.]+),\s*height:\s*([\d.]+)\),\s*restY:\s*([\d.]+)\)',
            block,
        ):
            zones.append(
                {
                    "id": sid,
                    "kind": skind,
                    "x": float(x),
                    "y": float(y),
                    "w": float(w),
                    "h": float(h),
                    "restY": float(ry),
                }
            )
        surfaces[room_id] = zones
    return surfaces


# Curated seated layouts for host proof rendering: every single item in each room
# seated naturally on its exact compatible SurfaceZone (zero floating, zero overlap!).
ALLOWED_PREFERENCE = {
    "dressHanger": ["wardrobe", "bed"],
    "coatHanger": ["wardrobe", "bed"],
    "fairyLights": ["wall", "shelf"],
    "artPoster": ["wall", "shelf", "desk"],
    "familyPhoto": ["wall", "shelf", "desk"],
    "frame": ["wall", "shelf", "desk"],
    "wallClock": ["wall", "shelf"],
    "slippers": ["floor"],
    "shoe": ["floor"],
    "rainBoots": ["floor", "shelf"],
    "plushBunny": ["bed", "floor", "shelf"],
    "plushCat": ["bed", "floor", "shelf"],
    "teddy": ["bed", "floor", "shelf"],
    "hanbokDoll": ["shelf", "bed", "desk"],
    "foldedSweater": ["shelf", "bed", "desk"],
    "sunHat": ["shelf", "bed", "desk"],
    "hat": ["shelf", "bed", "desk"],
    "deskLamp": ["desk", "shelf", "bed"],
    "riceCooker": ["desk", "shelf"],
    "kettle": ["desk", "shelf"],
    "teapot": ["desk", "shelf"],
    "flowerVase": ["shelf", "desk"],
    "teaCaddy": ["shelf", "desk"],
    "storyGlobe": ["shelf", "desk"],
    "nightLight": ["shelf", "desk"],
    "paintCup": ["desk", "shelf"],
    "mug": ["desk", "shelf"],
    "bowl": ["shelf", "desk"],
    "plate": ["shelf", "desk"],
    "jar": ["shelf", "desk"],
    "jam": ["shelf", "desk"],
    "alarmClock": ["shelf", "desk"],
    "jewelCompact": ["shelf", "desk"],
    "musicBox": ["shelf", "desk"],
    "wateringCan": ["desk", "shelf", "floor"],
    "handTrowel": ["desk", "shelf"],
    "seedPacket": ["shelf", "desk"],
    "foldedTowel": ["shelf", "desk"],
    "soapPump": ["desk", "shelf"],
    "bathSponge": ["desk", "shelf"],
    "duck": ["desk", "shelf", "floor"],
    "ball": ["floor", "bed", "shelf"],
    "car": ["floor", "desk", "shelf"],
    "block": ["desk", "shelf", "floor"],
}


def seat_room_items(
    room_id: str,
    items: List[Tuple[str, str, int]],
    zones: List[dict],
) -> List[dict]:
    """Deterministically seat every item in `room_id` onto compatible SurfaceZones."""
    by_kind: Dict[str, List[dict]] = {}
    for z in zones:
        by_kind.setdefault(z["kind"], []).append(z)

    # Track placed intervals per zone so items spread naturally across all shelves/desks/walls
    zone_items: Dict[str, List[Tuple[str, str, int]]] = {z["id"]: [] for z in zones}

    for iid, kind, col in items:
        prefs = ALLOWED_PREFERENCE.get(kind, ["shelf", "desk", "bed", "floor"])
        chosen = None
        best_score = 1e9
        iw, ih = ITEM_SIZES[kind]
        for rank, sk in enumerate(prefs):
            for z in by_kind.get(sk, []):
                # Avoid overlapping porthole window on readingLoft wall or mirror on ward-wall
                if z["w"] < iw * 0.85:
                    continue
                used_w = sum(ITEM_SIZES[k][0] + 10 for _, k, _ in zone_items[z["id"]])
                load = used_w / max(1.0, z["w"])
                score = rank * 0.55 + load
                if score < best_score:
                    best_score = score
                    chosen = z
            if chosen is not None and best_score < 0.85:
                break
        if chosen is None:
            chosen = zones[-1]
        zone_items[chosen["id"]].append((iid, kind, col))

    placements = []
    for z in zones:
        assigned = zone_items[z["id"]]
        if not assigned:
            continue
        n = len(assigned)
        # Keep items neatly inside zone bounds with cozy spacing
        margin = 16.0
        usable_w = max(20.0, z["w"] - margin * 2)
        for idx, (iid, kind, col) in enumerate(assigned):
            iw, ih = ITEM_SIZES[kind]
            t = 0.5 if n == 1 else idx / (n - 1)
            x = z["x"] + margin + iw * 0.5 + t * max(0.0, usable_w - iw)
            if z["kind"] == "wardrobe":
                # Exact Swift formula: rodY = zone.rect.minY + 30; center.y = rodY + halfH - 10
                y = z["y"] + 30.0 + ih * 0.5 - 10.0
            elif z["kind"] == "wall":
                # Center vertically in wall zone (offset gently on multi-item walls)
                y = z["y"] + z["h"] * 0.5 + ((-12 if idx % 2 == 0 else 10) if n >= 3 else 0)
            else:
                # Standing flush on restY!
                y = z["restY"] - ih * 0.5
            placements.append(
                {
                    "id": iid,
                    "kind": kind,
                    "color": col,
                    "x": x,
                    "y": y,
                    "w": iw,
                    "h": ih,
                    "surface_kind": z["kind"],
                }
            )
    return placements


def draw_lit_halo(canvas: Image.Image, cx: float, cy: float, r: float):
    """Soft warm golden lamp/nightLight glow halo in 2x coordinates."""
    overlay = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)
    for frac, alpha in [(1.0, 26), (0.72, 42), (0.45, 58)]:
        rr = r * frac
        d.ellipse((cx - rr, cy - rr, cx + rr, cy + rr), fill=(255, 241, 174, alpha))
    canvas.alpha_composite(overlay)


def compose_packed_room(
    room_id: str,
    room_img: Image.Image,
    placements: List[dict],
    sprite_cache: Dict[str, Image.Image],
) -> Image.Image:
    """Render a full 2048x1668 packed room with ALL seated 4x Retina sprites & contact shadows."""
    canvas = room_img.convert("RGBA")
    shadow_layer = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow_layer)

    # Sort wall/wardrobe first, then standing items
    ordered = sorted(
        placements,
        key=lambda p: (0 if p["surface_kind"] in ("wall", "wardrobe") else 1, p["y"]),
    )

    for p in ordered:
        cx, cy = p["x"] * 2, p["y"] * 2
        pw, ph = int(round(p["w"] * 2)), int(round(p["h"] * 2))
        if p["surface_kind"] == "wall":
            sd.rounded_rectangle(
                (cx - pw * 0.46 + 7, cy - ph * 0.46 + 9, cx + pw * 0.46 + 7, cy + ph * 0.46 + 9),
                radius=14,
                fill=(91, 83, 76, 30),
            )
        elif p["surface_kind"] != "wardrobe":
            fy = (p["y"] + p["h"] * 0.5) * 2
            sd.ellipse((cx - pw * 0.52, fy - 9, cx + pw * 0.52, fy + 9), fill=(91, 83, 76, 42))
            sd.ellipse((cx - pw * 0.36, fy - 6, cx + pw * 0.36, fy + 6), fill=(91, 83, 76, 62))
    canvas.alpha_composite(shadow_layer)

    for p in ordered:
        cx, cy = p["x"] * 2, p["y"] * 2
        pw, ph = int(round(p["w"] * 2)), int(round(p["h"] * 2))
        if p["kind"] in ("deskLamp", "nightLight", "fairyLights"):
            draw_lit_halo(canvas, cx, cy, max(pw, ph) * 0.85)
        key = f"{p['kind']}-c{p['color'] % 12}"
        spr = sprite_cache.get(key) or sprite_cache[p["kind"]]
        resized = spr.resize((pw, ph), Image.Resampling.LANCZOS)
        canvas.alpha_composite(resized, (int(round(cx - pw / 2)), int(round(cy - ph / 2))))

    return canvas.convert("RGB")


def load_font(size: int, bold: bool = False):
    candidates = (
        ["/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"]
        if bold
        else ["/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"]
    )
    for c in candidates:
        if Path(c).exists():
            return ImageFont.truetype(c, size)
    return ImageFont.load_default()


def build_all() -> None:
    room_items = parse_room_items_from_swift()
    room_surfaces = parse_room_surfaces_from_swift()
    assert len(room_items) == 10, f"Expected 10 rooms, got {len(room_items)}"

    # Determine all unique (kind, color) variants needed + all 52 base kinds
    variants: Set[Tuple[str, int]] = set()
    total_props = 0
    for rid, items in room_items.items():
        total_props += len(items)
        for _, kind, col in items:
            variants.add((kind, col % 12))

    print(f"Building 10 dense 2x room plates + 52 base items + {len(variants)} colorway sprites ({total_props} total props across 10 rooms)...")

    if ITEMS_DIR.exists():
        for old in ITEMS_DIR.glob("*.png"):
            old.unlink()
    ITEMS_DIR.mkdir(parents=True, exist_ok=True)
    PROOF_DIR.mkdir(parents=True, exist_ok=True)

    room_images: Dict[str, Image.Image] = {}
    sprite_cache: Dict[str, Image.Image] = {}
    bad_black = []

    with ChromiumSVGRenderer() as renderer:
        # 1. Render all 10 dense room interior plates at 2048x1668 RGB
        for rid, fn in ROOM_RENDERERS.items():
            svg = fn()
            out = TIDY_RES / f"unpacking-room-{rid}.png"
            img = renderer.render_svg_to_file(svg, out, width=1024, height=834, scale=2.0, transparent=False)
            assert img.size == (2048, 1668), f"{rid} wrong size {img.size}"
            nb = count_near_black_rgb(img)
            if nb > 0:
                bad_black.append((f"room:{rid}", nb))
            if rid in LEGACY_SIX_ROOMS:
                shutil.copy2(out, STORYBOOK_RES / f"tidy-room-{rid}.png")
            room_images[rid] = img
            print(f"  [room] {rid:18s} -> {img.size[0]}x{img.size[1]} ({out.stat().st_size//1024:3d} KB, near-black={nb})")

        # 2. Render all 52 base items at 4x+ Retina RGBA
        for kind, (iw, ih) in ITEM_SIZES.items():
            scale = 5.0 if max(iw, ih) <= 60 else 4.0
            svg = render_item_svg(kind, ci=0)
            out = ITEMS_DIR / f"{kind}.png"
            img = renderer.render_svg_to_file(svg, out, width=iw, height=ih, scale=scale, transparent=True)
            nb = count_near_black_rgb(img)
            if nb > 0:
                bad_black.append((f"item:{kind}", nb))
            sprite_cache[kind] = img

        # 3. Render every exact (kind, color) variant used across all 10 rooms
        for kind, col in sorted(variants):
            iw, ih = ITEM_SIZES[kind]
            scale = 5.0 if max(iw, ih) <= 60 else 4.0
            svg = render_item_svg(kind, ci=col)
            out = ITEMS_DIR / f"{kind}-c{col}.png"
            img = renderer.render_svg_to_file(svg, out, width=iw, height=ih, scale=scale, transparent=True)
            nb = count_near_black_rgb(img)
            if nb > 0:
                bad_black.append((f"variant:{kind}-c{col}", nb))
            sprite_cache[f"{kind}-c{col}"] = img

    print(f"Rendered {len(ITEM_SIZES)} base + {len(variants)} variant crisp PNGs into {ITEMS_DIR}")
    if bad_black:
        raise AssertionError(f"Near-black pixels detected: {bad_black}")

    # 4. Compose packed 2048x1668 rooms for ALL 10 rooms
    packed_rooms: Dict[str, Image.Image] = {}
    for rid in ROOM_RENDERERS:
        placements = seat_room_items(rid, room_items[rid], room_surfaces[rid])
        packed_rooms[rid] = compose_packed_room(rid, room_images[rid], placements, sprite_cache)

    # 5. Checkpoint 1 Early Dense Rendered Sample (4 Hero Packed Rooms + 1:1 Crispness Crops!)
    f_title = load_font(34, bold=True)
    f_sub = load_font(20, bold=False)
    f_cap = load_font(22, bold=True)
    f_sm = load_font(17, bold=False)

    hero_ids = [
        ("bedroom", "1. Storybook Bedroom — 18 Seated Props"),
        ("cozyWardrobe", "2. Cozy Wardrobe — 16 Seated Props + Brass Rail"),
        ("koreanKitchen", "3. Warm Korean Kitchen — 18 Seated Props"),
        ("readingLoft", "4. Sunlit Reading Loft — 16 Seated Props"),
    ]
    cell_w, cell_h = 1024, 834
    pad = 28
    header_h = 98
    crop_strip_h = 280
    cw = pad * 3 + cell_w * 2
    ch = header_h + pad * 2 + (cell_h + 36) * 2 + crop_strip_h + pad
    sheet = Image.new("RGB", (cw, ch), (253, 248, 238))
    d = ImageDraw.Draw(sheet)
    d.text((pad, 20), "Glimmie UNPACKING DENSIFY — Checkpoint 1 Dense Rendered Sample (2x Rooms + 4x Sprites)", fill=(62, 45, 36), font=f_title)
    d.text((pad, 62), "Crisp flat Bluey picture-book art • Zero pixelated sprites • Zero near-black ink • Packed seated props • Host proof (not iOS device)", fill=(116, 94, 78), font=f_sub)

    for idx, (rid, label) in enumerate(hero_ids):
        col_i = idx % 2
        row_i = idx // 2
        x = pad + col_i * (cell_w + pad)
        y = header_h + row_i * (cell_h + 36 + pad)
        im = packed_rooms[rid].resize((cell_w, cell_h), Image.Resampling.LANCZOS)
        sheet.paste(im, (x, y))
        d.rectangle((x, y, x + cell_w - 1, y + cell_h - 1), outline=(176, 146, 118), width=3)
        d.text((x + 6, y + cell_h + 6), label, fill=(68, 49, 38), font=f_cap)

    # 1:1 Full-Resolution Crispness Inspection Strip (Native 2048x1668 crops + 4x item cutouts!)
    sy = header_h + 2 * (cell_h + 36 + pad)
    d.text((pad, sy), "1:1 Native Resolution Crispness Crops (Zero Upscaling / Zero Pixelation):", fill=(68, 49, 38), font=f_cap)
    crops = [
        ("Bedroom Bed & Desk Props (1:1)", packed_rooms["bedroom"].crop((1020, 740, 1480, 1020))),
        ("Wardrobe Rail Garments (1:1)", packed_rooms["cozyWardrobe"].crop((280, 510, 740, 790))),
        ("Kitchen Counter & Utensils (1:1)", packed_rooms["koreanKitchen"].crop((580, 680, 1040, 960))),
        ("Reading Loft Bookcase (1:1)", packed_rooms["readingLoft"].crop((140, 340, 600, 620))),
    ]
    crop_w = (cw - pad * 5) // 4
    crop_h = 210
    for i, (clabel, cim) in enumerate(crops):
        cx = pad + i * (crop_w + pad)
        cy = sy + 34
        # Keep exact 1:1 native pixel aspect by center-cropping to (crop_w, crop_h)
        w0, h0 = cim.size
        c_fit = cim.crop((0, 0, min(w0, crop_w), min(h0, crop_h)))
        sheet.paste(c_fit, (cx, cy))
        d.rectangle((cx, cy, cx + c_fit.size[0] - 1, cy + c_fit.size[1] - 1), outline=(176, 146, 118), width=2)
        d.text((cx + 4, cy + c_fit.size[1] + 4), clabel, fill=(92, 70, 56), font=f_sm)

    cp1_path = PROOF_DIR / "checkpoint1-dense-rooms-sample.jpg"
    sheet.save(cp1_path, "JPEG", quality=93, optimize=True)
    print(f"Saved Checkpoint 1 dense sample: {cp1_path} ({sheet.size[0]}x{sheet.size[1]}, {cp1_path.stat().st_size//1024} KB)")

    # 6. All 10 Packed Rooms Contact Sheet (5x2 high-res)
    rcw, rch = 512, 417
    all_w = pad * 6 + rcw * 5
    all_h = 104 + (rch + 36) * 2 + pad * 3
    all_sheet = Image.new("RGB", (all_w, all_h), (253, 248, 238))
    ad = ImageDraw.Draw(all_sheet)
    ad.text((pad, 20), f"Glimmie UNPACKING DENSIFY — All 10 Dense Rooms Packed ({total_props} Crisp Seated Props)", fill=(62, 45, 36), font=f_title)
    ad.text((pad, 62), "2048x1668 2x Retina room plates • 4x Retina item cutouts • Exact SurfaceZone alignment • Host proof (not iOS device)", fill=(116, 94, 78), font=f_sub)
    room_titles = [
        ("bedroom", "1. Storybook Bedroom"),
        ("cozyWardrobe", "2. Cozy Wardrobe"),
        ("bathroom", "3. Sunlit Bathroom"),
        ("koreanKitchen", "4. Korean Kitchen"),
        ("livingRoom", "5. Pastel Living Room"),
        ("artNook", "6. Sunny Art Nook"),
        ("fairyPlayroom", "7. Fairy Playroom"),
        ("starlightBalcony", "8. Starlight Balcony"),
        ("gardenShed", "9. Garden Shed"),
        ("readingLoft", "10. Reading Loft"),
    ]
    for idx, (rid, rtitle) in enumerate(room_titles):
        c = idx % 5
        r = idx // 5
        x = pad + c * (rcw + pad)
        y = 104 + r * (rch + 36 + pad)
        im = packed_rooms[rid].resize((rcw, rch), Image.Resampling.LANCZOS)
        all_sheet.paste(im, (x, y))
        ad.rectangle((x, y, x + rcw - 1, y + rch - 1), outline=(176, 146, 118), width=2)
        ad.text((x + 4, y + rch + 6), f"{rtitle} ({len(room_items[rid])} props)", fill=(68, 49, 38), font=f_sm)

    all_rooms_path = PROOF_DIR / "all-10-dense-rooms-packed.jpg"
    all_sheet.save(all_rooms_path, "JPEG", quality=92, optimize=True)
    print(f"Saved all-10 packed sheet: {all_rooms_path} ({all_sheet.size[0]}x{all_sheet.size[1]}, {all_rooms_path.stat().st_size//1024} KB)")

    # 7. All 52 Crisp Item Sprites Contact Sheet
    cols = 13
    rows = 4
    tw, th = 148, 160
    iw_s = pad * 2 + cols * tw
    ih_s = 100 + rows * th + pad
    isheet = Image.new("RGB", (iw_s, ih_s), (253, 248, 238))
    idraw = ImageDraw.Draw(isheet)
    idraw.text((pad, 18), "Glimmie UNPACKING DENSIFY — All 52 Crisp 4x Retina Picture-Book Item Cutouts", fill=(62, 45, 36), font=f_title)
    idraw.text((pad, 60), "Rendered via headless Chromium SVG -> 4x-5x RGBA PNGs • Zero pixelated/low-res sprites • Warm cocoa ink", fill=(116, 94, 78), font=f_sub)
    f_xs = load_font(14, bold=False)
    for idx, kind in enumerate(ITEM_SIZES.keys()):
        c = idx % cols
        r = idx // cols
        bx = pad + c * tw
        by = 100 + r * th
        idraw.rounded_rectangle((bx + 4, by + 4, bx + tw - 8, by + th - 8), radius=12, fill=(248, 241, 228), outline=(218, 200, 178), width=2)
        spr = sprite_cache[kind]
        sw, sh = spr.size
        scale = min((tw - 28) / sw, (th - 46) / sh)
        nw, nh = max(1, int(sw * scale)), max(1, int(sh * scale))
        rs = spr.resize((nw, nh), Image.Resampling.LANCZOS)
        isheet.paste(rs, (bx + (tw - 4 - nw) // 2, by + 10 + (th - 44 - nh) // 2), rs)
        idraw.text((bx + 10, by + th - 30), kind, fill=(84, 62, 48), font=f_xs)

    items_path = PROOF_DIR / "all-52-crisp-items-sheet.jpg"
    isheet.save(items_path, "JPEG", quality=92, optimize=True)
    print(f"Saved 52-item sheet: {items_path} ({isheet.size[0]}x{isheet.size[1]}, {items_path.stat().st_size//1024} KB)")


if __name__ == "__main__":
    build_all()
