"""Build the Fairies vector bundle from the reviewed staging inventory (no retracing)."""
import argparse
import cmath
import json
import math
import re
import shutil
import xml.etree.ElementTree as ET
from pathlib import Path

from PIL import Image
from dressup_flat import ellipse_subs, emit_path, hex_rgb, lum, parse_path, subs_bbox

SCHEMA = "glimmie.storybook-fairies.v1"
PLATES = {"berry": "fairies-berry.png"}
# FGeo / CompactSpot / FairyWingPainter in the Swift target, NOT bitmap metadata.
GEOMETRY = {
    "stage": [1024, 834],
    "compactCenter": [512, 406],
    "compactSize": [824, 556],
    "carouselCenter": [398, 444],
    "chandelierCenter": [512, 244],
    "returnDropY": [656],
    "returnBadge": [512, 644],
    "wingCenter": [0, 10],
    "wingHalfSpan": [46, 34],
    "salonWingCenter": [512, 400],
    "salonWingHalfSpan": [248, 184],
    "salonMirrorCenter": [512, 390],
    "wandCenter": [512, 396],
    "wandFairy": [274, 422, 1.65],
    "wandTip": [40, -11],
    "wandTail": [20, 20],
    "teaFairy": [332, 342, 1.72],
    "teaWish": [196, 214],
    "teaTable": [512, 504],
    "teaCup": [472, 472],
    "teaPlate": [648, 486],
    "rosePetal": [742, 242],
    "moonberry": [866, 242],
    "sunflowerHoney": [742, 356],
    "jadeMint": [866, 356],
    "finds": [-50, -50, 100, 100],
    "tileFairy": [150, 166, 1.72],
    "cloudBed": [288, 306, 0, -14, 88],
    "rainbowSwing": [736, 302, 0, 8, 88],
    "danceStage": [512, 404, 0, -32, 88],
    "teacupBath": [300, 492, 0, -18, 88],
    "treatTable": [724, 492, 0, -26, 88],
    "bow": [18, -32, 0.28, 0.72],
    "crown": [0, -44, 0, 0.75],
    "flower": [-19, -30, 0, 0.75],
    "starClip": [17, -27, 0, 0.7],
    "daenggiRibbon": [20, -26, 0, 0.75],
}
KINDS = "heart star berry cloud ribbon moon melody peach dewdrop honey blossom silk"
IDS = {
    "fairy": KINDS, "wing": KINDS,
    "hair": "twinPuffs twinTails curls bob braidCrown",
    "acc": "bow crown flower starClip daenggiRibbon",
    "station": "cloudBed rainbowSwing teacupBath danceStage treatTable",
    "stationIcon": "stage salon teaTable",
    "teapot": "rosePetal moonberry sunflowerHoney jadeMint",
    "treat": "macaron bungeoppang berryTart hwajeon",
    "wish": "snack bubbles swing dance sleep carousel wingSalon pixieTea thoughtBubble",
    "topper": "heartGem starBurst crescentMoon blossomCrown butterflyCrystal",
    "shaft": "pearlPink goldTwist skyCrystal mintVine lilacStar",
    "ribbon": "roseSilk rainbowStream starlightGold celadonJade lavenderMist",
    "stamp": "dewdrop star heart blossom crescent",
    "tool": "brush glitterBottle wipeSponge wandBuilder",
    "sugarStar": "sunbeam pixieMint rainbowPrism cloudPearl",
    "find": "firstFairy wandMagic musicChime compactParty rainbowCollection silkFairy",
    "eyes": "open closed happy sleepy", "mouth": "smile open o", "tea": "serveBell",
}
COVERAGE = {k: [k + ("_" if k in ("eyes", "mouth") else "-") + v
                for v in values.split()] for k, values in IDS.items()}

# Destinations relative to each spot. Single shared edge, no overlapping band.
STATIONS = {
    "station-cloudBed": ([-70, -55, 140, 100], 0),
    "station-rainbowSwing": ([-78, -53, 156, 113], 38),
    "station-teacupBath": ([-78, -35, 156, 80], -10),
    "station-treatTable": ([-70, -43, 140, 96], -6),
    "station-danceStage": ([-74, 4, 148, 44], None),
}


def check(ok, message):
    if not ok:
        raise ValueError(message)


def check_staging(anchors):
    names = {"salonWandCenter": "wandCenter", "teaFairyCenter": "teaFairy",
             "teaWishBubbleCenter": "teaWish", "teaTableCenter": "teaTable",
             "teaCupCenter": "teaCup", "teaPlateCenter": "teaPlate"}
    geo = anchors["geo"]
    for key in "compactCenter compactSize carouselCenter chandelierCenter salonMirrorCenter salonWingCenter salonWingHalfSpan".split() + list(names):
        check(geo[key] == GEOMETRY[names.get(key, key)][:2], f"FGeo mismatch: {key}")
    for key in IDS["teapot"].split():
        check(geo["teapotShelf"][key] == GEOMETRY[key], f"Teapot mismatch: {key}")
    spots = anchors["compact_spots"]
    for key in IDS["station"].split():
        check(spots[key] + anchors["fairy_offsets"][key] + [spots["hitRadius"]] == GEOMETRY[key],
              f"CompactSpot mismatch: {key}")


def rounded(values):
    return [round(x, 5) for x in values]


def tag(node):
    return node.tag.split("}")[-1]


def dashed_circle(cx, cy, radius, pattern):
    # find-silkFairy: preserve the dashed border without requiring SVG dash support.
    dash, gap = map(float, pattern.split())
    start, paths = 0, []
    while start < math.tau:
        end = min(math.tau, start + dash / radius)
        p, q = cmath.rect(radius, start), cmath.rect(radius, end)
        k = (4j / 3) * math.tan((end - start) / 4)
        def point(z):
            return cx + z.real, cy + z.imag
        paths.append([("M", *point(p)), ("C", *point(p + k*p), *point(q - k*q), *point(q))])
        start += (dash + gap) / radius
    return paths


def shape(node):
    def nums(keys):
        return [float(node.attrib[k]) for k in keys.split()]
    kind = tag(node)
    if kind == "path":
        d = node.attrib["d"]
        # The chime and rainbow badges use upper half-ellipses, left to right.
        if "A" in d:
            arc = re.search(r"A(\d+) (\d+) 0 0 1 (\d+) (\d+)", d)
            check(arc, f"unexpected arc: {d}")
            rx, ry, x, y = map(int, arc.groups())
            before = parse_path(d[:arc.start()])
            check(before[-1][-1][-2:] == (x-2*rx, y), f"not a half-ellipse: {d}")
            d = d[:arc.start()] + emit_path([ellipse_subs(x-rx, y, rx, ry)[0][1:3]]) + d[arc.end():]
        return parse_path(d)
    if kind == "line":
        return [[("M", *nums("x1 y1")), ("L", *nums("x2 y2"))]]
    if kind == "ellipse":
        return ellipse_subs(*nums("cx cy rx ry"))
    if kind == "circle":
        x, y, r = nums("cx cy r")
        if node.get("stroke-dasharray"):
            return dashed_circle(x, y, r, node.get("stroke-dasharray"))
        return ellipse_subs(x, y, r, r)
    if kind == "rect":
        # Only rounded rect in the source is a vertical capsule.
        x, y, w, h, r = nums("x y width height rx")
        check(w == 2*r <= h, "unexpected non-capsule rect")
        a = ellipse_subs(x+r, y+r, r, r)[0]
        b = ellipse_subs(x+r, y+h-r, r, r)[0]
        return [a[:3] + [("L", x+w, y+h-r)] + b[3:]]
    raise ValueError(f"unsupported SVG shape: {kind}")


def transform(group):
    # Authored find badges embed traced sprites in translate/rotate/scale groups.
    match = re.fullmatch(r"translate\(([^)]+)\) rotate\(([^)]+)\) scale\(([^)]+)\) translate\(([^)]+)\)", group)
    check(match, f"unexpected SVG transform: {group}")
    dest, angle, scale, source = match.groups()
    factor = cmath.rect(float(scale), math.radians(float(angle)))
    return factor, complex(*map(float, dest.split())) + factor * complex(*map(float, source.split()))


def project(subs, factor=1, offset=0):
    """Apply transforms before serializing. Lines become collinear cubic paths."""
    paths = []
    for sub in subs:
        result = []
        for cmd, *coords in sub:
            points = []
            for x, y in zip(coords[::2], coords[1::2]):
                z = offset + factor * complex(x, y)
                points.extend((z.real, z.imag))
            if cmd == "L":
                result.append(("C", *result[-1][-2:], *points, *points))
            else:
                result.append((cmd, *points))
        paths.append(result)
    return paths


def read_svg(path):
    root = ET.parse(path).getroot()
    if root.get("viewBox"):
        x, y, w, h = map(float, root.get("viewBox").split())
        check(x == y == 0, f"nonzero viewBox origin: {path}")
    else:
        w, h = float(root.get("width")), float(root.get("height"))
    clips = {f"url(#{el.get('id')})": emit_path(project(shape(el[0])))
             for el in root.iter() if tag(el) == "clipPath"}
    parts = []

    def walk(parent, factor=1, offset=0, inherited=None, clip=None):
        for node in parent:
            if tag(node) == "defs":
                continue
            f, t = factor, offset
            if node.get("transform"):
                a, b = transform(node.get("transform"))
                f, t = a * factor, offset + b * factor
            fill = node.get("fill", inherited)
            current = clips[node.get("clip-path")] if node.get("clip-path") else clip
            if tag(node) == "g":
                walk(node, f, t, fill, current)
                continue
            paths = project(shape(node), f, t)
            part = {"d": emit_path(paths), "opacity": float(node.get("opacity", 1))}
            if current:
                part["clip"] = current
            if fill and fill != "none":
                part["fill"] = fill.upper()
            sw = 0
            if node.get("stroke", "none") != "none":
                sw = float(node.get("stroke-width", 1)) * abs(f)
                part.update(stroke=node.get("stroke").upper(), strokeWidth=round(sw, 5))
            x, y, width, height = subs_bbox(paths)
            part["bbox"] = rounded((x - sw/2, y - sw/2, width + sw, height + sw))
            parts.append(part)
    walk(root)
    return [w, h], parts


def tint(stem, color):
    if stem.startswith("hair-") and stem != "hair-braidCrown":
        return {"#A48664": "main", "#C9A47A": "main", "#8A6443": "shade"}.get(color)
    if stem == "tool-glitterBottle":
        return {"#C76B88": "main", "#914E64": "shade"}.get(color)
    dominant = {"tool-brush": "#334761",
                "stamp-heart": "#C76B88", "stamp-blossom": "#C76B88",
                "stamp-star": "#F2A45A", "stamp-crescent": "#9FDED0", "stamp-dewdrop": "#9FDED0"}
    if stem in dominant and dominant[stem] == color:
        return "main"


def bounds(parts):
    rects = [part["bbox"] for part in parts]
    left, top = min(r[0] for r in rects), min(r[1] for r in rects)
    return rounded((left, top, max(x+w for x, _, w, _ in rects) - left,
                    max(y+h for _, y, _, h in rects) - top))


def station_split(repo, cut):
    x, y, w, h = repo
    return {"back": [x, y, w, cut-y], "front": [x, cut, w, y+h-cut]}


def fairy_face(stem, item, png):
    """Find subpaths, not parts: matching eyes often share a trace with other features."""
    w, h = item["art"]
    eyes, mouths = [], []
    for part in item["parts"]:
        for sub in parse_path(part["d"]):
            x, y, width, height = rect = subs_bbox([sub])
            cx, cy = (x + width/2)/w, (y + height/2)/h
            if (.04 < abs(.5-cx) < .30 and .29 < cy < .48 and .043 < width/w < .12
                    and .043 < height/h < .10 and lum(part["fill"]) < .31):
                eyes.append(rect)
            if abs(cx-.5) < .04 and .05 < width/w < .11 and .01 < height/h < .03:
                mouths.append(rect)
    eyes.sort()
    check(len(eyes) == 2 and eyes[0][0] < w/2 < eyes[1][0] and
          abs(eyes[0][1] - eyes[1][1]) < .02*h and
          abs(sum(x+width/2 for x, _, width, _ in eyes) - w) < .04*w,
          f"{stem}: expected one symmetric eye pair, found {eyes}")
    ey = sum(y+height/2 for _, y, _, height in eyes) / 2
    mouths = [r for r in mouths if .035 < (r[1]+r[3]/2-ey)/h < .1]
    check(len(mouths) == 1, f"{stem}: expected one mouth, found {mouths}")

    sx, sy, sw, sh = item["artRect"]
    dx, dy, dw, dh = item["repo"]

    def dest(rect):
        x, y, width, height = rect
        return rounded((dx+(x-sx)*dw/sw, dy+(y-sy)*dh/sh, width*dw/sw, height*dh/sh))

    # PNG antialiasing and original colours differ from palette-snapped SVG fills.
    # Sample the brow/forehead and hair crown, snapping only to this sprite's palette.
    palette = {p["fill"]: tuple(v*255 for v in hex_rgb(p["fill"])) for p in item["parts"]}
    with Image.open(png) as image:
        check(image.size == (w, h), f"{stem}: PNG size differs from SVG")
        rgb = image.convert("RGB")
        def sample(x, y, width, height):
            crop = rgb.crop((round(x-width/2), round(y-height/2), round(x+width/2), round(y+height/2)))
            pixel = max(crop.getcolors(crop.width * crop.height))[1]
            return min(palette, key=lambda k: math.dist(palette[k], pixel))
        cover = sample(w/2, ey-.018*h, .10*w, .03*h)
        hair = sample(w/2, (.145 if stem == "fairy-silk" else .213)*h, .24*w, .052*h)
    check(hair != cover, f"{stem}: hair sample hit skin")
    item["face"] = {"eyes": list(map(dest, eyes)), "mouth": dest(mouths[0]), "cover": cover}
    item["hairTint"] = hair


def make_item(stem, svg, png):
    category = re.split("[-_]", stem, 1)[0]
    art, parts = read_svg(svg)
    for part in parts:
        role = tint(stem, part.get("fill"))
        if role:
            part["tintRole"] = role
    rect = bounds(parts)
    item = {"category": category, "coverage": stem in COVERAGE.get(category, []),
            "art": art, "artRect": rect, "parts": parts, "anchor": [0.5, 0.5],
            "fit": "contain", "repo": [-20, -20, 40, 40]}
    if category == "fairy":
        width = rect[2]*95 / rect[3]
        item.update(repo=rounded((-width/2, -56, width, 95)), anchor=[0.5, 1], fit="fill")
        fairy_face(stem, item, png)
    elif category == "wing":
        item.update(repo=[-248, -184, 496, 368], fit="fill")
    elif category == "station":
        repo, cut = STATIONS[stem]
        item.update(repo=repo, fit="fill")
        if cut is not None:
            item["split"] = station_split(repo, cut)
    elif category == "find":
        item.update(artRect=[0, 0, *art], repo=GEOMETRY["finds"])
    if category in ("fairy", "wing"):
        from fairies_wing_masks import wing_mask
        item["wingMask"] = wing_mask(stem, item, png)
    return item


def build(root, manifest_path, plate_dir):
    inventory = json.loads((root / "manifest.json").read_text(encoding="utf-8"))
    check_staging(inventory["repo_anchors"])
    assets = {a["id"]: a for a in inventory["assets"]}
    check(len(assets) == len(inventory["assets"]) == 130, "incomplete or duplicate staging inventory")
    items = {}
    for stem, asset in assets.items():
        if asset["svg"]:
            svg = root / asset["svg"]
            check(svg.stem == stem, f"{stem}: mismatched staged SVG {svg}")
            items[stem] = make_item(stem, svg, root / asset["png"])
    doc = {"schema": SCHEMA, "geometry": GEOMETRY, "coverage": COVERAGE,
           "plates": PLATES, "items": items}
    plate_dir.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(root / assets["plate-fairies-berry"]["png"], plate_dir / PLATES["berry"])
    validate(doc, plate_dir)
    manifest_path.parent.mkdir(parents=True, exist_ok=True)
    manifest_path.write_bytes((json.dumps(doc, sort_keys=True, separators=(",", ":"), allow_nan=False) + "\n").encode())
    return doc


def valid_color(value):
    return (re.fullmatch(r"#[0-9A-Fa-f]{6}", value)
            and max(int(value[i:i+2], 16) for i in (1, 3, 5)) >= 40)


def valid_rect(rect):
    return len(rect) == 4 and all(map(math.isfinite, rect)) and min(rect[2:]) > 0


def check_path(d, stem):
    check(d and re.fullmatch(r"M[MCZ0-9., \-]+", d) and "C" in d,
          f"{stem}: missing path or unsupported command")
    paths = parse_path(d)
    check(paths and all(len(p) > 1 for p in paths), f"{stem}: empty path")


def validate(doc, plate_dir):
    check(doc["schema"] == SCHEMA, "invalid schema")
    check(doc["geometry"] == GEOMETRY, "pinned geometry mismatch")
    check(doc["plates"] == PLATES, "invalid berry plate name")
    with Image.open(plate_dir / PLATES["berry"]) as plate:
        check(plate.format == "PNG" and plate.size == (1536, 1152), "invalid berry plate")
        plate.load()
    check(doc["coverage"] == COVERAGE, "unexpected coverage")
    required = {key for ids in COVERAGE.values() for key in ids}
    live = required | {"scene-chandelier", "tea-cupPlate", "fx_glow"}
    missing = live.difference(doc["items"])
    check(not missing, f"missing items: {sorted(missing)}")
    check(len(doc["items"]) == 128, "expected 128 vector items")
    for stem, item in doc["items"].items():
        category = re.split("[-_]", stem, 1)[0]
        check(item["category"] == category and item["coverage"] == (stem in required),
              f"{stem}: bad category or coverage")
        repo = item["repo"]
        check(valid_rect(repo) and valid_rect(item["artRect"]) and len(item["art"]) == 2 and
              min(item["art"]) > 0 and all(map(math.isfinite, item["art"])) and
              item["fit"] in ("fill", "contain") and
              item["anchor"] == ([0.5, 1] if category == "fairy" else [0.5, 0.5]),
              f"{stem}: invalid placement")
        check(item["parts"], f"{stem}: no paths")
        for part in item["parts"]:
            check_path(part["d"], stem)
            if "clip" in part:
                check_path(part["clip"], stem)
            colors = [part[key] for key in ("fill", "stroke") if key in part]
            check(colors and all(map(valid_color, colors)) and valid_rect(part["bbox"]) and
                  ("stroke" not in part or part["strokeWidth"] > 0) and
                  0 <= part["opacity"] <= 1 and part.get("tintRole") == tint(stem, part.get("fill")),
                  f"{stem}: invalid paint")
        if category == "station":
            placement, cut = STATIONS[stem]
            split = None if cut is None else station_split(placement, cut)
            check(repo == placement and item.get("split") == split, f"{stem}: split mismatch")
        if category in ("fairy", "wing"):
            check_path(item["wingMask"], stem)
        if category == "wing":
            check(repo == [-248, -184, 496, 368] and item["fit"] == "fill", f"{stem}: salon wing")
        if category == "find":
            check(repo == GEOMETRY["finds"], f"{stem}: badge placement")
        if category == "fairy":
            face = item["face"]
            eyes, mouth = face["eyes"], face["mouth"]
            x, y, w, h = repo
            check(abs(2*x+w) < .001 and y == -56 and h == 95 and
                  abs(w-95*item["artRect"][2]/item["artRect"][3]) < .001,
                  f"{stem}: fairy placement")
            check(len(eyes) == 2 and eyes[0][0] < eyes[1][0] and
                  mouth[1] > max(r[1] for r in eyes) and valid_color(face["cover"]) and
                  valid_color(item["hairTint"]), f"{stem}: invalid eyes, mouth or hair")
            for r in eyes + [mouth]:
                check(valid_rect(r) and x <= r[0] <= x+w-r[2] and y <= r[1] <= y+h-r[3],
                      f"{stem}: face outside destination")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    make = commands.add_parser("build")
    make.add_argument("--fairies", type=Path, required=True)
    make.add_argument("--out-manifest", type=Path, required=True)
    make.add_argument("--out-plate-dir", type=Path, required=True)
    for name in ("validate", "sheet"):
        sub = commands.add_parser(name)
        sub.add_argument("manifest", type=Path)
        sub.add_argument("--plate-dir", type=Path)
        if name == "sheet":
            sub.add_argument("--out-dir", type=Path, required=True)
    args = parser.parse_args()
    if args.command == "build":
        doc = build(args.fairies, args.out_manifest, args.out_plate_dir)
    else:
        plate_dir = args.plate_dir or args.manifest.parent
        doc = json.loads(args.manifest.read_text(encoding="utf-8"))
        validate(doc, plate_dir)
        if args.command == "sheet":
            from fairies_flat_sheets import sheet
            args.out_dir.mkdir(parents=True, exist_ok=True)
            for path in sheet(doc, plate_dir, args.out_dir):
                print(path)
    items = doc["items"]
    print(f"{args.command}: {len(items)} items, {sum(i['coverage'] for i in items.values())} covered, "
          f"{sum(len(i['parts']) for i in items.values())} parts, "
          f"{sum('face' in i for i in items.values())} faces, "
          f"{sum('wingMask' in i for i in items.values())} masks, {len(doc['plates'])} plate; 0 errors")


if __name__ == "__main__":
    main()
