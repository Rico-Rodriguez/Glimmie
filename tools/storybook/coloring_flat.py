"""Compile only the staged Coloring stickers, tools, stamp masks and studio plate."""
import argparse
import json
import math
import re
import shutil
from pathlib import Path

from PIL import Image

from bakery_flat import load_svg
from dressup_flat import ellipse_subs, parse_path, subs_bbox
from petvet_flat import as_part

SCHEMA = "glimmie.storybook-coloring.v1"
PLATE = "plate-coloring-buttercup"
STICKERS = ("unicorn rainbow star heart crown sparkle butterfly flower sun moon cloud bow "
            "kitty bunny puppy paw diamond magicWand cupcake strawberry lollipop iceCream "
            "balloon musicNote hanbokRibbon fairyGem").split()
TOOLS = "fill marker crayon pencil paint glitter rainbow stamps eraser stickers".split()
SHAPES = ["heart", "star", "sparkle"]
COVERAGE = dict(stickers=["sticker-"+s for s in STICKERS], tools=["tool-"+s for s in TOOLS],
                states=["tool-stamps-"+s for s in SHAPES],
                code=["stamp-"+s for s in SHAPES]+["twinkle"])
COUNTS = dict(zip(sum(COVERAGE.values(), []), [
    27, 11, 2, 2, 14, 5, 13, 14, 2, 3, 2, 2, 10, 8, 11, 5, 6, 12, 24, 8, 7, 4, 5, 2, 7, 8,
    12, 8, 12, 8, 9, 8, 14, 5, 4, 7, 5, 6, 6, 1, 1, 1, 1
], strict=True))
BOX = [-50, -50, 100, 100]
GEO = dict(box=BOX, tray=[58, 4], tool=[62, 5], selector=[54, 6], paper=[1600, 1200],
           placed=[150, .35, 4, 8], dieCut=[11, 8], stamp=[1.6, 1.7, 1.6], plate=[1536, 1152])
# Zero-based SVG paths, NOT fill groups: paint's second timber shade is the
# puddle, not the handle. Preserve hardware, wood, wrapper stripes and eraser.
ROLES = {
    "fill": ([3, 4, 5, 6], [9, 10]), "marker": ([0, 1, 2, 7], [3, 4]),
    "crayon": ([0, 4, 5, 6], [1, 2, 3, 9, 10]), "pencil": ([0, 1, 2], [7]),
    "paint": ([2, 3], [6]), "glitter": ([1, 2, 3], [6]), "stamps": ([1], [2]),
    "stamps-heart": ([0], [1]), "stamps-star": ([3], [4]), "stamps-sparkle": ([2, 3], [4])
}
# Both the round base AND the separate print share one compound path.
# Keep the print full-strength; a separate top plane supplies depth.
ANIMALS = {"unicorn", "kitty", "puppy", "bunny", "butterfly"}


def require(test, message):
    if not test:
        raise ValueError(message)


def check_sources():
    root = Path(__file__).resolve().parents[2] / "App/Sources/Games/Coloring"

    def read(file):
        return (root / (file + ".swift")).read_text(encoding="utf8")

    for file, kind, ids in [("ColoringStickers", "ColoringVectorSticker", STICKERS),
                            ("Studio", "ColoringTool", TOOLS), ("Paper", "PaintBrush", TOOLS[1:-1]),
                            ("Paper", "ColoringStampShape", SHAPES+["cycle"])]:
        cases = re.search(rf"enum {kind}:[^{{]+{{((?:\s+case [\w, ]+)+)", read(file))
        require(cases and re.findall(r"\b(?!case\b)\w+", cases[1]) == ids, kind+" order drift")
    for file, snippets in {
        "Gallery": ["static let baseSize: Double = 150"],
        "Paper": ["static let width = 1600, height = 1200"],
        "StudioView": ["GridItem(.fixed(58)", ".padding(4)\n                                    .frame(width: 58, height: 58)",
                       "min(4, max(0.35, s.scale * k))", "s.angle += .pi / 8", "size: 62,",
                       "stampShape: stampShape)\n                        .padding(5)",
                       "size: 54,", "StampShapeIcon(shape: shape, color: studio.color)\n                                    .padding(6)"],
        "ColoringStickers": ["dieCutSpread: CGFloat = 11", "side / 100"],
        "ColoringToolIcons": ["side / 100"],
        "Brushes": ["brushSize * 1.6", "brushSize * 0.85", "brushSize * 0.8"]
    }.items():
        swift = " ".join(read(file).split())
        for s in snippets:
            require(" ".join(s.split()) in swift, f"{file}: geometry drift: {s}")


def face_details(png, name):
    """Recover the small features dropped by the speckle filter from the
    registered PNG. Sample local dark islands, then enclosed light pixels.
    Never guess a face when a source changes or lacks a real catchlight.
    """
    im = Image.open(png).convert("RGBA")
    w, h = im.size
    for side in range(2):
        lo = .26 if name == "kitty" else .18
        left, right = (lo, .5) if not side else (.5, 1-lo)
        pixels = [(x, y) for x in range(int(w*left), int(w*right)) for y in range(h)
                  for r, g, b, a in [im.getpixel((x, y))] if r < 90 and g < 100 and a > 120]
        require(pixels, name+" missing eye")
        xs, ys = zip(*pixels)
        x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
        rx, ry = (x1-x0+1)/2, (y1-y0+1)/2
        cx, cy = x0+rx, y0+ry
        require(3 <= rx <= 13 and 3 <= ry <= 13, name+" eye registration")
        dots = [(x+.5, y+.5) for x in range(x0, x1+1) for y in range(y0, y1+1)
                if math.hypot((x+.5-cx)/rx, (y+.5-cy)/ry) < .8 and im.getpixel((x, y))[0] > 140]
        require(1 <= len(dots) < rx*ry, name+" catchlight")
        dx, dy = (sum(axis)/len(dots) for axis in zip(*dots))
        radius = math.sqrt(len(dots)/math.pi)
        if name == "butterfly":  # no navy eye paths survived in this trace
            yield dict(subs=ellipse_subs(cx, cy, rx, ry), fill="#2E4057", stroke=None)
        yield dict(subs=ellipse_subs(dx, dy, radius, radius), fill="#FDF8EE", stroke=None)


def role(id_, i):
    if id_ in COVERAGE["code"]:
        return "paint"
    paint, shade = ROLES.get(id_.removeprefix("tool-"), ([], []))
    return "paint" if i in paint else "shade" if i in shade else None


def compile_item(root, row, key, category):
    w, h, shapes = load_svg(root/row["svg"])
    require(row["size"] == [w, h] and row["design_size_pt"] == [100, 100] and
            row["anchor"]["x"] == row["anchor"]["y"] == .5, key+" registration drift")
    groups = row["parts"]
    require([p["fill"] for p in groups] == row["paint_order"] and
            [p["fill"] for p in shapes] == [p["fill"] for p in groups for _ in range(p["paths"])],
            key+" paint order drift")
    if row["id"] in ANIMALS:
        # White fur was keyed out of the middle of the unicorn's face.
        # Back the trace with its own outer cutline, without changing it.
        if row["id"] == "unicorn":
            shapes.insert(0, dict(subs=[shapes[0]["subs"][0]], fill="#FDF8EE", stroke=None))
        for shape in shapes:
            # Kitty's trace assigned one small upper eye facet the sage token.
            if shape["fill"] == "#334761" or (row["id"] == "kitty" and shape["fill"] == "#729674"):
                shape["fill"] = "#2E4057"
        shapes.extend(face_details(root/row["png"], row["id"]))
    parts = []
    for i, shape in enumerate(shapes):
        require(not shape.get("stroke"), key+" unexpected SVG stroke")
        part = as_part(shape)
        part["bbox"] = [round(n, 1) for n in subs_bbox(parse_path(part["d"]))]
        if tint := role(key, i):
            part["tintRole"] = tint
        parts.append(part)
    rect = subs_bbox([sub for p in parts for sub in parse_path(p["d"])])
    return dict(category=category, coverage=key, art=[w, h], artRect=[round(n, 1) for n in rect],
                repo=BOX, anchor=[.5, .5], fit="contain", parts=parts)


def validate(m, plates):
    require(m["schema"] == SCHEMA and m["geometry"] == GEO, "wrong schema or geometry")
    require(m["coverage"] == COVERAGE and set(m["items"]) == set(sum(COVERAGE.values(), [])), "coverage")
    require(m["plates"] == [PLATE], "plate id")
    with Image.open(plates/(PLATE+".png")) as plate:
        require(list(plate.size) == GEO["plate"], "wrong studio plate dimensions")
        plate.load()
    count = 0
    for key, item in m["items"].items():
        require(item["coverage"] == key and key in COVERAGE[item["category"]] and
                item["anchor"] == [.5, .5] and item["fit"] == "contain" and item["repo"] == BOX and
                len(item["art"]) == 2 and all(0 < n <= 1024 for n in item["art"]) and
                len(item["parts"]) == COUNTS[key], key)
        subs = []
        for i, p in enumerate(item["parts"]):
            count += 1
            require(set(p) <= {"d", "fill", "bbox", "tintRole"} and p.get("tintRole") == role(key, i), key+" tint")
            require(re.fullmatch("#[0-9A-F]{6}", p["fill"]) and max(bytes.fromhex(p["fill"][1:])) >= 50
                    and p["fill"] not in {"#FF8FB8", "#C9B6FF", "#A8E07A", "#5B3A68"}, key+" ink")
            require(re.fullmatch(r"M[MCZ0-9.,-]+Z", p["d"]) and "C" in p["d"], key+" path")
            path = parse_path(p["d"])
            bbox = [round(n, 1) for n in subs_bbox(path)]
            require(bbox == p["bbox"] and min(bbox[2:]) > 0, key+" bbox")
            subs.extend(path)
        x, y, w, h = item["artRect"]
        require([round(n, 1) for n in subs_bbox(subs)] == [x, y, w, h] and min(x, y) >= -10 and
                x+w <= item["art"][0]+10 and y+h <= item["art"][1]+10, key+" fit")
    print(f"Coloring: {len(m['items'])} items, {count} parts, 1 plate; valid")


def build(args):
    root = args.coloring
    source = json.loads((root/"manifest.json").read_text(encoding="utf8"))
    rows = {r.get("atlas_id") or r["id"]: r for r in source["assets"] if r["id"] != "filler-palette"}
    require(len(rows) == 43 and len(source["assets"]) == 44, "staging inventory drift")
    items = {k: compile_item(root, rows[k], k, cat) for cat, keys in COVERAGE.items() for k in keys}
    m = dict(schema=SCHEMA, plates=[PLATE], geometry=GEO, coverage=COVERAGE, items=items)
    args.out_plate_dir.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(root/source["backdrop"]["file"], args.out_plate_dir/(PLATE+".png"))
    validate(m, args.out_plate_dir)
    args.out_manifest.parent.mkdir(parents=True, exist_ok=True)
    args.out_manifest.write_bytes((json.dumps(m, separators=(",", ":"))+"\n").encode())


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    commands = parser.add_subparsers(dest="cmd", required=True)
    builder = commands.add_parser("build")
    for arg in ("coloring", "out-manifest", "out-plate-dir"):
        builder.add_argument("--"+arg, type=Path, required=True)
    for command in ("validate", "sheet"):
        p = commands.add_parser(command)
        p.add_argument("manifest", type=Path)
        p.add_argument("--plate-dir", type=Path)
        if command == "sheet":
            p.add_argument("--out-dir", type=Path, required=True)
    args = parser.parse_args()
    check_sources()
    if args.cmd == "build":
        build(args)
    else:
        manifest = json.loads(args.manifest.read_text(encoding="utf8"))
        folder = args.plate_dir or args.manifest.parent
        validate(manifest, folder)
        if args.cmd == "sheet":
            from coloring_flat_sheets import render
            render(manifest, folder, args.out_dir)
