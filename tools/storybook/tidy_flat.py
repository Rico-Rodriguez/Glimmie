#!/usr/bin/env python3
"""Build / validate / sheet-render the Sunlit Storybook Tidy flat manifest.

Production flow (Dec 11, 2026): the Tidy + Unpacking assets were generated as
8 local Ideogram sprite pages, sliced and vtracer-traced into per-item SVGs
(65 union item kinds + 7 filler variants), and the 12 Tidy scenes (+7 front
layers) and 6 Unpacking rooms were composed from the backdrop kit with
code-shape furniture at exact repo geometry. This tool converts that
production folder into ONE bundled manifest,
`App/Resources/Games/Storybook/storybook-tidy.json`
(schema `glimmie.storybook-tidy.v1`), plus the scene/room/front raster PNGs
next to it (`tidy-scene-<id>.png`, `tidy-scene-<id>-front.png`,
`tidy-room-<id>.png`).

Items ship as traced SVG parts in art coordinates with a bottom-center rest
anchor and `fit: "fill"`: the runtime scale-to-fills each item into its exact
repo rect (TidyKind.size / UnpackingItemKind.size), so slot, stack, ghost,
drag and rest positions are byte-identical to the old vector art. That is
also the sanctioned fix for the book aspect note (front-cover art vs the
34x140 spine slot): fill reads as a spine, contain-fit undersized it to a
34x39 thumbnail. Per-kind `tintRole` parts (main/shade/light) recolor with
the item's palette color index, preserving strict-slot color identity
(books/crayons/socks/blocks); natural kinds (food, cutlery, plush) keep
their traced colors exactly like the old art ignored the color index.

Scenes/rooms ship as raster plates (never traced, per pipeline rules) with
their composition shapes recorded in the manifest as SwiftUI-Shape-ready
specs (design rect [x, y, w, h] + fill + radius/points + paint order), and
rooms carry their surface rects/restY so tests can pin them to
UnpackingRooms. The Swift runtime is
`App/Sources/Games/Tidy/TidyFlat.swift`; when the manifest or a plate PNG is
missing/invalid every surface falls back to the old vector art, so ids,
gameplay and save keys never change.

Usage:
  tidy_flat.py build --tidy DIR --out-manifest FILE --out-plate-dir DIR
  tidy_flat.py validate MANIFEST [--plate-dir DIR]
  tidy_flat.py sheet MANIFEST --out-dir DIR [--plate-dir DIR]
"""
import argparse
import json
import math
import os
import shutil
import sys
import xml.etree.ElementTree as ET

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from dressup_flat import parse_path, emit_path, subs_bbox, hex_rgb  # noqa: E402

SCHEMA = "glimmie.storybook-tidy.v1"
SCENE_DESIGN = [760, 500]
ROOM_DESIGN = [1024, 834]
FRONT_SCENES = {"fridge", "drawer", "bathroom", "pencilCase", "socks",
                "backpack", "crate"}

# Per-kind tint family: fill hex -> role. Only the body-color fills tint;
# accents, natural materials and picture contents keep traced colors.
TINT_FILLS = {
    "plate": {"#E2857E": "main"},
    "bowl": {"#81C8FA": "main"},
    "mug": {"#D97169": "main", "#B96D67": "shade"},
    "glass": {"#DCF2EC": "light"},
    "milk": {"#81C8FA": "main", "#74B3E0": "shade"},
    "juice": {"#F0A07E": "main", "#D78F71": "shade"},
    "jam": {"#B96D67": "main", "#914E64": "shade"},
    "yogurt": {"#E2857E": "main"},
    "lunchbox": {"#81C8FA": "main", "#74B3E0": "shade"},
    "bottle": {"#8EC7BA": "main", "#74A398": "shade"},
    "can": {"#E2857E": "main", "#B96D67": "shade"},
    "cereal": {"#F4CF65": "main", "#F3C242": "shade"},
    "jar": {"#F4CF65": "main"},
    "plant": {"#D97169": "main", "#C2655E": "shade"},
    "toothbrush": {"#81C8FA": "main"},
    "toothpaste": {"#9FDED0": "main"},
    "soap": {"#E2857E": "main", "#B96D67": "shade"},
    "shampoo": {"#8EC7BA": "main", "#8CB88E": "shade"},
    "towel": {"#81C8FA": "main", "#74B3E0": "shade"},
    "kettle": {"#81C8FA": "main", "#74B3E0": "shade"},
    "teapot": {"#E2857E": "main", "#B96D67": "shade"},
    "crayon": {"#D97169": "main", "#C2655E": "shade"},
    "pencil": {"#F4CF65": "main"},
    "eraser": {"#9FDED0": "main", "#8EC7BA": "shade"},
    "book": {"#9CCE9F": "main", "#74A398": "shade"},
    "diaryBook": {"#D97169": "main", "#C2655E": "shade"},
    "familyPhoto": {"#D97169": "main", "#C2655E": "shade"},
    "ball": {"#D97169": "main", "#B96D67": "shade"},
    "block": {"#F4CF65": "main", "#F2A45A": "shade", "#FFB764": "light"},
    "car": {"#D97169": "main", "#B96D67": "shade"},
    "star": {"#F4CF65": "main", "#D9AE3B": "shade"},
    "piggyBank": {"#D97169": "main", "#B96D67": "shade", "#9F524D": "shade"},
    "shirt": {"#81C8FA": "main", "#74B3E0": "shade"},
    "shoe": {"#D78F71": "main"},
    "hat": {"#F4CF65": "main", "#C2655E": "shade"},
    "sock": {"#9CCE9F": "main", "#8CB88E": "shade"},
    "slippers": {"#FCE8D2": "light"},
    "jewelCompact": {"#D4829C": "main", "#AD6A7F": "shade"},
    "alarmClock": {"#D97169": "main"},
    "deskLamp": {"#9CCE9F": "main", "#8CB88E": "shade"},
    "fairyLights": {"#F4CF65": "main"},
    "flowerVase": {"#81C8FA": "main"},
    "filler-book-open": {"#9CCE9F": "main"},
    "filler-mug-apricot": {"#F0A07E": "main", "#D78F71": "shade"},
    "filler-ball-striped": {"#F4CF65": "main"},
    "filler-plant-sprout": {"#E2857E": "main", "#B96D67": "shade"},
    "filler-duck-golden": {"#F4CF65": "main", "#F3C242": "shade"},
    "filler-frame-round": {"#C9A47A": "main", "#A48664": "shade"},
    "filler-lamp-star": {"#F4CF65": "main", "#F3C242": "shade"},
}


def load_item_svg(path):
    """Traced item SVG -> (w, h, [(fill, d), ...]) in paint order."""
    tree = ET.parse(path)
    root = tree.getroot()
    w = float(root.get("width"))
    h = float(root.get("height"))
    parts = []

    def walk(el, fill):
        tag = el.tag.rsplit("}", 1)[-1]
        fill = el.get("fill", fill)
        if tag == "path":
            parts.append((fill, el.get("d")))
        for child in el:
            walk(child, fill)

    walk(root, None)
    return w, h, parts


def normalize_shape(shape):
    """Composition shape -> SwiftUI-Shape-ready spec.

    Production rects are corner pairs [x1, y1, x2, y2]; the bundled spec
    uses [x, y, w, h] like every other rect in the game.
    """
    out = {"kind": shape["kind"]}
    if "rect" in shape:
        x1, y1, x2, y2 = shape["rect"]
        out["rect"] = [x1, y1, x2 - x1, y2 - y1]
    if "points" in shape:
        out["points"] = shape["points"]
    for key in ("fill", "radius", "width", "alpha", "note"):
        if key in shape:
            out[key] = shape[key]
    return out


def build(tidy_dir, out_manifest, out_plate_dir):
    with open(os.path.join(tidy_dir, "manifest.json")) as f:
        prod = json.load(f)
    os.makedirs(out_plate_dir, exist_ok=True)
    os.makedirs(os.path.dirname(os.path.abspath(out_manifest)), exist_ok=True)

    items = {}
    for entry in prod["items"]:
        item_id = entry["id"]
        w, h, raw_parts = load_item_svg(os.path.join(tidy_dir, entry["svg"]))
        if [int(w), int(h)] != entry["size_px"]:
            raise ValueError(f"{item_id}: svg {w}x{h} != manifest {entry['size_px']}")
        tints = TINT_FILLS.get(item_id, {})
        parts = []
        for fill, d in raw_parts:
            subs = parse_path(d)  # raises on anything the runtime can't parse
            part = {"d": emit_path(subs), "fill": fill.upper(),
                    "bbox": [round(v, 1) for v in subs_bbox(subs)]}
            role = tints.get(fill.upper())
            if role:
                part["tintRole"] = role
            parts.append(part)
        items[item_id] = {
            "category": entry["category"],
            "coverage": bool(entry["coverage"]),
            "art": entry["size_px"],
            "repo": entry.get("repo_size_pt"),
            "anchor": [entry["anchor"]["x"], entry["anchor"]["y"]],
            "fit": "fill",
            "parts": parts,
        }

    scenes = {}
    for entry in prod["scenes"]:
        name = f"tidy-scene-{entry['id']}.png"
        shutil.copyfile(os.path.join(tidy_dir, entry["plate"]),
                        os.path.join(out_plate_dir, name))
        front_name = None
        front_shapes = []
        if entry.get("front_layer"):
            front_name = f"tidy-scene-{entry['id']}-front.png"
            shutil.copyfile(os.path.join(tidy_dir, entry["front_layer"]["file"]),
                            os.path.join(out_plate_dir, front_name))
            front_shapes = [normalize_shape(s)
                            for s in entry["front_layer"]["shapes"]]
        scenes[entry["id"]] = {
            "file": name,
            "front": front_name,
            "design": entry["design"],
            "topDown": bool(entry["top_down"]),
            "shapes": [normalize_shape(s) for s in entry["shapes"]],
            "frontShapes": front_shapes,
        }

    rooms = {}
    for entry in prod["rooms"]:
        name = f"tidy-room-{entry['id']}.png"
        shutil.copyfile(os.path.join(tidy_dir, entry["plate"]),
                        os.path.join(out_plate_dir, name))
        rooms[entry["id"]] = {
            "file": name,
            "design": entry["design"],
            "floorY": entry["floorY"],
            "surfaces": entry["surfaces"],
            "shapes": [normalize_shape(s) for s in entry["shapes"]],
        }

    manifest = {
        "schema": SCHEMA,
        "id": "tidy",
        "sceneDesign": SCENE_DESIGN,
        "roomDesign": ROOM_DESIGN,
        "items": items,
        "scenes": scenes,
        "rooms": rooms,
    }
    errors = validate(manifest, plate_dir=out_plate_dir)
    if errors:
        raise ValueError("built manifest invalid: " + "; ".join(errors))
    with open(out_manifest, "w") as f:
        json.dump(manifest, f, separators=(",", ":"), sort_keys=True)
        f.write("\n")
    coverage = sum(1 for i in items.values() if i["coverage"])
    fronts = sum(1 for s in scenes.values() if s["front"])
    print(f"items {len(items)} ({coverage} coverage + "
          f"{len(items) - coverage} fillers), scenes {len(scenes)} "
          f"(+{fronts} fronts), rooms {len(rooms)} -> {out_manifest}")
    return manifest


def validate(manifest, plate_dir=None):
    errors = []
    if manifest.get("schema") != SCHEMA:
        errors.append(f"schema {manifest.get('schema')}")
    items = manifest.get("items", {})
    scenes = manifest.get("scenes", {})
    rooms = manifest.get("rooms", {})
    coverage = [i for i, v in items.items() if v.get("coverage")]
    fillers = [i for i, v in items.items() if not v.get("coverage")]
    if len(coverage) != 65:
        errors.append(f"coverage items {len(coverage)} != 65")
    if len(fillers) != 7:
        errors.append(f"filler items {len(fillers)} != 7")
    if len(scenes) != 12:
        errors.append(f"scenes {len(scenes)} != 12")
    if len(rooms) != 6:
        errors.append(f"rooms {len(rooms)} != 6")
    fronts = {i for i, s in scenes.items() if s.get("front")}
    if fronts != FRONT_SCENES:
        errors.append(f"front scenes {sorted(fronts)} != {sorted(FRONT_SCENES)}")
    for item_id, item in items.items():
        if not item.get("parts"):
            errors.append(f"{item_id}: no parts")
        if item.get("anchor") != [0.5, 1.0]:
            errors.append(f"{item_id}: anchor {item.get('anchor')}")
        if item.get("fit") != "fill":
            errors.append(f"{item_id}: fit {item.get('fit')}")
        if item.get("coverage") and not item.get("repo"):
            errors.append(f"{item_id}: no repo size")
        for p in item.get("parts", []):
            fill = p.get("fill")
            if fill:
                r, g, b = hex_rgb(fill)
                if max(r, g, b) * 255 < 40:
                    errors.append(f"{item_id}: near-black fill {fill}")
            try:
                parse_path(p["d"])
            except Exception as e:  # noqa: BLE001
                errors.append(f"{item_id}: unparseable path {e}")
    for scene_id, scene in scenes.items():
        if scene.get("design") != SCENE_DESIGN:
            errors.append(f"{scene_id}: design {scene.get('design')}")
        if not scene.get("shapes"):
            errors.append(f"{scene_id}: no composition shapes")
        if scene.get("front") and not scene.get("frontShapes"):
            errors.append(f"{scene_id}: front without shapes")
    for room_id, room in rooms.items():
        if room.get("design") != ROOM_DESIGN:
            errors.append(f"{room_id}: design {room.get('design')}")
        if room.get("floorY") != 748:
            errors.append(f"{room_id}: floorY {room.get('floorY')}")
        if not room.get("surfaces"):
            errors.append(f"{room_id}: no surfaces")
        for s in room.get("surfaces", []):
            x, y, w, h = s["rect"]
            if x < 0 or y < 0 or x + w > ROOM_DESIGN[0] or y + h > ROOM_DESIGN[1]:
                errors.append(f"{room_id}/{s['id']}: surface rect out of design")
            if not (0 < s["restY"] <= ROOM_DESIGN[1]):
                errors.append(f"{room_id}/{s['id']}: restY {s['restY']}")
    if plate_dir:
        names = [s["file"] for s in scenes.values()] + \
                [s["front"] for s in scenes.values() if s["front"]] + \
                [r["file"] for r in rooms.values()]
        for name in names:
            path = os.path.join(plate_dir, name)
            if not os.path.isfile(path) or os.path.getsize(path) == 0:
                errors.append(f"missing plate {name}")
    return errors


# ---------------------------------------------------------------- sheets

PALETTE = [(0xF2, 0x66, 0x5F), (0xFF, 0x9F, 0x4A), (0xFF, 0xD3, 0x4E),
           (0x72, 0xC9, 0x6F), (0x4C, 0xC3, 0xC0), (0x5E, 0x9B, 0xF2),
           (0xA7, 0x7D, 0xEB), (0xFF, 0x8D, 0xC2), (0xB5, 0x7D, 0x52),
           (0xF7, 0xF3, 0xEC), (0x9F, 0xE3, 0xCF), (0xC9, 0xD2, 0xDE)]


def _mix(rgb, other, t):
    return tuple(round(a + (b - a) * t) for a, b in zip(rgb, other))


def tint_rgb(role, color_index):
    base = PALETTE[color_index % len(PALETTE)]
    if role == "main":
        return _mix(base, (255, 255, 255), 0.16)
    if role == "shade":
        return tuple(round(c * 0.82) for c in base)
    if role == "light":
        return _mix(base, (255, 255, 255), 0.55)
    return None


def _flatten(subs, sx, sy, tx, ty):
    polys = []
    for sub in subs:
        pts, pos = [], (0, 0)
        for seg in sub:
            if seg[0] in ("M", "L"):
                pos = (seg[1], seg[2])
                pts.append((pos[0] * sx + tx, pos[1] * sy + ty))
            elif seg[0] == "C":
                x1, y1, x2, y2, x, y = seg[1:]
                for i in range(1, 13):
                    t = i / 12
                    mt = 1 - t
                    px = mt**3 * pos[0] + 3 * mt**2 * t * x1 + \
                        3 * mt * t**2 * x2 + t**3 * x
                    py = mt**3 * pos[1] + 3 * mt**2 * t * y1 + \
                        3 * mt * t**2 * y2 + t**3 * y
                    pts.append((px * sx + tx, py * sy + ty))
                pos = (x, y)
        if len(pts) >= 3:
            polys.append(pts)
    return polys


def draw_item(draw, item, rect, color_index=None):
    """Scale-to-fill one manifest item into rect (x, y, w, h), like runtime."""
    x, y, w, h = rect
    sx, sy = w / item["art"][0], h / item["art"][1]
    for part in item["parts"]:
        rgb = None
        if color_index is not None and part.get("tintRole"):
            rgb = tint_rgb(part["tintRole"], color_index)
        if rgb is None:
            r, g, b = hex_rgb(part["fill"])
            rgb = (round(r * 255), round(g * 255), round(b * 255))
        for poly in _flatten(parse_path(part["d"]), sx, sy, x, y):
            draw.polygon(poly, fill=rgb + (255,))


def sheet(manifest, out_dir, plate_dir):
    from PIL import Image, ImageDraw
    os.makedirs(out_dir, exist_ok=True)
    cream = (253, 248, 238, 255)
    ink = (46, 64, 87, 255)

    # Items at exact repo size (fill), untinted + strict tint row.
    items = manifest["items"]
    coverage = sorted(i for i, v in items.items() if v["coverage"])
    fillers = sorted(i for i, v in items.items() if not v["coverage"])
    cols, cell_w, cell_h = 8, 190, 210
    rows = math.ceil((len(coverage) + len(fillers)) / cols) + 1
    img = Image.new("RGBA", (cols * cell_w, rows * cell_h + 30), cream)
    d = ImageDraw.Draw(img)
    d.text((10, 8), "Tidy flat items at exact repo size (scale-to-fill, "
           "bottom-center anchor); last row: strict kinds tinted by color index",
           fill=ink)
    for n, item_id in enumerate(coverage + fillers):
        item = items[item_id]
        cx, cy = (n % cols) * cell_w, 30 + (n // cols) * cell_h
        repo = item["repo"] or [90, 90]
        scale = min(1.0, (cell_w - 30) / repo[0], (cell_h - 55) / repo[1])
        w, h = repo[0] * scale, repo[1] * scale
        # rest line + repo rect outline
        d.rectangle([cx + (cell_w - w) / 2, cy + cell_h - 40 - h,
                     cx + (cell_w + w) / 2, cy + cell_h - 40],
                    outline=(201, 164, 122, 160))
        draw_item(d, item, (cx + (cell_w - w) / 2, cy + cell_h - 40 - h, w, h))
        d.text((cx + 8, cy + cell_h - 32), f"{item_id} {repo[0]}x{repo[1]}",
               fill=ink)
    strict = ["book", "crayon", "sock", "block"]
    cy = 30 + (rows - 1) * cell_h
    for n, item_id in enumerate(strict):
        for ci in range(8):
            item = items[item_id]
            repo = item["repo"]
            scale = min(44 / repo[0], 150 / repo[1])
            w, h = repo[0] * scale, repo[1] * scale
            x = 20 + n * 360 + ci * 44
            draw_item(d, item, (x, cy + 170 - h, w, h), color_index=ci)
        d.text((20 + n * 360, cy + 178), f"{item_id} colors 0-7", fill=ink)
    img.convert("RGB").save(os.path.join(out_dir, "tidy-flat-items.png"))

    # Scenes with front layers composited over sample slot items.
    scene_ids = sorted(manifest["scenes"])
    img = Image.new("RGBA", (4 * 400, 3 * 300 + 30), cream)
    d = ImageDraw.Draw(img)
    d.text((10, 8), "Tidy flat scenes (plate + front layer over items)",
           fill=ink)
    for n, scene_id in enumerate(scene_ids):
        scene = manifest["scenes"][scene_id]
        plate = Image.open(os.path.join(plate_dir, scene["file"])) \
            .convert("RGBA").resize((380, 250))
        x, y = (n % 4) * 400 + 10, 30 + (n // 4) * 300
        img.alpha_composite(plate, (x, y))
        overlay = Image.new("RGBA", (380, 250), (0, 0, 0, 0))
        od = ImageDraw.Draw(overlay)
        k = 380 / 760
        for item_id, ix, bottom, ci in [("book", 170, 160, 0),
                                        ("teddy", 380, 320, 7),
                                        ("mug", 560, 480, 7)]:
            repo = items[item_id]["repo"]
            draw_item(od, items[item_id],
                      ((ix - repo[0] / 2) * k, (bottom - repo[1]) * k,
                       repo[0] * k, repo[1] * k), color_index=ci)
        img.alpha_composite(overlay, (x, y))
        if scene["front"]:
            front = Image.open(os.path.join(plate_dir, scene["front"])) \
                .convert("RGBA").resize((380, 250))
            img.alpha_composite(front, (x, y))
        d.text((x + 4, y + 258),
               scene_id + (" +front" if scene["front"] else ""), fill=ink)
    img.convert("RGB").save(os.path.join(out_dir, "tidy-flat-scenes.png"))

    # Rooms with surface rects/restY overlay.
    room_ids = sorted(manifest["rooms"])
    img = Image.new("RGBA", (3 * 530, 2 * 470 + 30), cream)
    d = ImageDraw.Draw(img)
    d.text((10, 8), "Unpacking flat rooms (plate + surface rects / restY)",
           fill=ink)
    for n, room_id in enumerate(room_ids):
        room = manifest["rooms"][room_id]
        plate = Image.open(os.path.join(plate_dir, room["file"])) \
            .convert("RGBA").resize((512, 417))
        x, y = (n % 3) * 530 + 9, 30 + (n // 3) * 470
        img.alpha_composite(plate, (x, y))
        k = 512 / 1024
        for s in room["surfaces"]:
            sx, sy, sw, sh = s["rect"]
            d.rectangle([x + sx * k, y + sy * k, x + (sx + sw) * k,
                         y + (sy + sh) * k], outline=(226, 133, 126, 200))
            d.line([x + sx * k, y + s["restY"] * k,
                    x + (sx + sw) * k, y + s["restY"] * k],
                   fill=(116, 179, 224, 255), width=2)
        d.text((x + 4, y + 425), f"{room_id} floorY={room['floorY']}",
               fill=ink)
    img.convert("RGB").save(os.path.join(out_dir, "tidy-flat-rooms.png"))
    print(f"sheets -> {out_dir}")


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    sub = ap.add_subparsers(dest="cmd", required=True)
    b = sub.add_parser("build")
    b.add_argument("--tidy", required=True)
    b.add_argument("--out-manifest", required=True)
    b.add_argument("--out-plate-dir", required=True)
    v = sub.add_parser("validate")
    v.add_argument("manifest")
    v.add_argument("--plate-dir")
    s = sub.add_parser("sheet")
    s.add_argument("manifest")
    s.add_argument("--out-dir", required=True)
    s.add_argument("--plate-dir", required=True)
    args = ap.parse_args()

    if args.cmd == "build":
        build(args.tidy, args.out_manifest, args.out_plate_dir)
    elif args.cmd == "validate":
        with open(args.manifest) as f:
            manifest = json.load(f)
        errors = validate(manifest, plate_dir=args.plate_dir)
        if errors:
            print("\n".join(errors))
            return 1
        print("valid")
    elif args.cmd == "sheet":
        with open(args.manifest) as f:
            manifest = json.load(f)
        errors = validate(manifest, plate_dir=args.plate_dir)
        if errors:
            print("\n".join(errors))
            return 1
        sheet(manifest, args.out_dir, args.plate_dir)
    return 0


if __name__ == "__main__":
    sys.exit(main())
