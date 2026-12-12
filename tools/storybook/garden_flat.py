#!/usr/bin/env python3
"""Build, validate and proof the Garden art from the staged SVGs."""
import argparse
import json
import math
from pathlib import Path
import re
import shutil
import xml.etree.ElementTree as ET

from PIL import Image
from bakery_flat import load_svg, union_bbox
from dressup_flat import ellipse_subs, emit_path, parse_path, subs_bbox

ROOT = Path(__file__).resolve().parents[2]
STAGING = ROOT / "tools/storybook/staging/garden"
BUNDLE = ROOT / "App/Resources/Games/Storybook"
SCHEMA = "glimmie.storybook-garden.v1"
NAMES = {
    "plant": "sunflower tulip daisy lavender carrot tomato strawberry pumpkin".split(),
    "hybrid": "starlightRose cottonSunflower moonberryTulip rainbowLavender crystalPumpkin sparkleBerryVine".split(),
    "decor": "pinwheel lantern mushroom flamingo birdbath birdhouse bunny flag crystal rainbow unicorn lotus".split(),
    "visitor": "bunny frog snail hedgehog bluebird owl hummingbird".split(),
    "growth": "sprout seedling bud".split(),
    "critter": "butterfly ladybug bee worm".split(),
    "tool": "shovel can seedPacket decorTray".split(),
    "farmstand": "bouquet jamJar basket wrapPaper ribbon".split(),
    "code": "fx_heart fx_leaf fx_moon fx_raindrop fx_sparkle fx_sun wish_flower".split(),
}
SIZES = {
    "plant": [(96, 232), (88, 138), (88, 116), (88, 132), (88, 90), (108, 186), (88, 72), (128, 88)],
    "hybrid": [(96, 152), (112, 236), (96, 148), (96, 146), (136, 96), (112, 174)],
    "decor": [(70, 150), (50, 150), (76, 70), (70, 140), (104, 96), (64, 170),
              (60, 76), (70, 140), (84, 76), (150, 86), (110, 140), (88, 112)],
    "visitor": [(116, 78), (116, 40), (96, 34), (116, 60), (116, 42), (116, 64), (96, 50)],
    "growth": [(24, 16), (40, 40), (52, 72)],
    "critter": [(44, 32), (20, 22), (26, 24), (48, 44)],
    "tool": [(70, 196), (206, 128), (64, 84), (56, 46)],
    "farmstand": [(194, 204), (136, 136), (202, 190), (36, 32), (32, 32)],
    "code": [(100, 100)] * 7,
}
GEO = dict(stage=[1024, 834], bed=[52, 820, 524, 606], plotX=[116, 244, 372, 500, 628, 756],
           yard=[408, 496, 64, 956, 614], sunPos=[192, 154], treehouse=[874, 396],
           benchRect=[842, 572, 164, 18], fireflyJar=[862, 570], vase=[916, 570],
           flowerCrownSpot=[974, 566], basket=[132, 756], picnic=[854, 696], picnicSize=[158, 74],
           returnBadge=[932, 740], dock=[371, 465, 559, 653, 740, 636],
           counterRect=[78, 486, 868, 146], customerSeat=[236, 468], orderBubbleCenter=[242, 246],
           craftCenter=[548, 438], craftDropZone=[408, 230, 280, 266], spritzHome=[734, 392],
           press=[292, 92], serveBell=[854, 428], bellRadius=[52],
           bouquetSlotOffsets=[-44, -74, 0, -92, 44, -74], basketSlotOffsets=[-60, -16, 0, -26, 60, -16],
           tile=[300, 300, 150, 194, 108, 256, .82, -.06, 224, 176, -.22, .78, 244, 66, 18, 56, 74, 12],
           growth=[.15, .25, .50, .95], giant=[1.52, 1.24, 1.32], spout=[-112, -6])
for key, start, step in [("wrap", 344, 48), ("ribbon", 612, 48), ("lid", 436, 56)]:
    GEO[key + "SwatchCenters"] = [v for i in range(5) for v in (start + step * i, 562)]
FINDS = "pinkSunflower blueTulip glowDaisy pinkLavender purpleCarrot goldTomato whiteStrawberry giantPumpkin".split()
TINTS = "D4829C 74B3E0 8EC7BA D4829C 8E9ED6 F4CF65 FDF8EE F2A45A".split()
SETS = {"wrapPaper": "kraft blushGingham mintStripes starryLavender buttercupDots".split(),
        "ribbon": "berryPink butterYellow skyBlue lilac mint".split(),
        "jamLid": "strawberryGingham apricotGingham blueberryGingham lavenderGingham mintGingham".split(),
        "seedPackets": NAMES["plant"], "orderKinds": ["bouquet", "jamJar", "farmBasket"]}
# v1 is one approved set of ordered traces. Reject a truncated stack even
# when the missing paint was internal and the union bounds did not change.
PART_COUNTS = {
    "plant": [12, 8, 9, 50, 43, 14, 43, 16], "hybrid": [20, 11, 6, 35, 7, 20],
    "decor": [17, 7, 6, 4, 6, 9, 3, 8, 10, 6, 9, 11],
    "visitor": [9, 7, 8, 9, 9, 12, 29], "growth": [4, 5, 6], "critter": [7, 8, 8, 3],
    "tool": [6, 5, 6, 18], "farmstand": [23, 6, 27, 7, 5], "code": [1]*7,
}
JAR_ROLES = ["glass", "stripe", "jam", "stripe", "label", "lid"]
# Reviewed fill families. Keep leaves, centers, seeds and highlights intact.
BLOOMS = {
    "sunflower": ("FFE771", "FFB764"), "tulip": ("D4829C", "C76B88 914E64"),
    "daisy": ("F4EBD9", "E6D7BC"), "lavender": ("9FB0EF", "8E9ED6 7789CA"),
    "carrot": ("F2A45A", "EF9240 C68649"), "tomato": ("D97169 F2A45A", "C2655E EF9240"),
    "strawberry": ("C76B88 F2A45A", "B96D67"), "pumpkin": ("F2A45A", "D6833A"),
}
ROLES = {"tool_seedPacket": {"D78F71": "packet"},
         "farmstand_bouquet": {"FCE8D2": "wrap", "CEBEAC": "accent", "D4829C": "ribbon", "AD6A7F": "knot"},
         "farmstand_ribbon": {"D4829C": "ribbon", "AD6A7F": "knot"},
         "farmstand_wrapPaper": {"F9DCD9": "wrap", "D4829C": "accent", "CEBEAC": "fold"}}
for name, (main, shade) in BLOOMS.items():
    ROLES["plant_" + name] = {c: role for colors, role in [(main, "bloom"), (shade, "shade")]
                               for c in colors.split()}


def require(test, message):
    if not test:
        raise ValueError(message)


def check_repo():
    folder = ROOT / "App/Sources/Games/Garden"
    src = "\n".join(p.read_text(encoding="utf-8") for p in sorted(folder.glob("Garden*.swift")))
    for enum, names in [("PlantKind", NAMES["plant"]), ("HybridKind", NAMES["hybrid"]),
                        ("DecorKind", NAMES["decor"]), ("GVisitorKind", NAMES["visitor"]),
                        ("GardenFind", FINDS + NAMES["visitor"]), ("WrapPaperStyle", SETS["wrapPaper"]),
                        ("JamLidColor", SETS["jamLid"]), ("BouquetRibbonColor", SETS["ribbon"]),
                        ("FarmstandOrderKind", SETS["orderKinds"])]:
        block = src.split("enum " + enum + ":", 1)[1].split("{", 1)[1].strip().split("\n\n")[0]
        cases = re.findall(r"^    case (.*)", "    " + block, re.M)
        require([k.strip() for line in cases for k in line.split(",")] == names, enum + " order changed")
    for cat, enum, prop in [("plant", "PlantKind", "height"), ("hybrid", "HybridKind", "height"),
                            ("visitor", "GVisitorKind", "stickerHeight")]:
        block = src.split("enum " + enum + ":", 1)[1].split("var " + prop + ":", 1)[1].split("}")[0]
        sizes = re.findall(r"case \.(\w+): return (\d+)", block)
        require(sizes == [(n, str(h)) for n, (_, h) in zip(NAMES[cat], SIZES[cat])], enum + " height")
        reach = src.split("enum " + enum + ":", 1)[1].split("var reach:", 1)[1].split("}")[0]
        default = int(re.search(r"default: return (\d+)", reach).group(1))
        radii = {k: int(r) for cases, r in re.findall(r"case (.+?): return (\d+)", reach)
                 for k in re.findall(r"\.(\w+)", cases)}
        require([2*radii.get(k, default) for k in NAMES[cat]] == [w for w, _ in SIZES[cat]], enum + " reach")
    treasures = (folder.parents[1] / "Shared/Treasures.swift").read_text(encoding="utf-8")
    for name, (w, h) in zip(NAMES["decor"], SIZES["decor"]):
        size = f"CGSize(width: {w}, height: {h})"
        require(f"case .{name}: return {size}" in src or
                (f"{name}Size = {size}" in treasures and f"case .{name}: return TreasureArt.{name}Size" in src),
                name + " changed size")
    geo = src.split("enum GGeo {")[1].split("static func colX")[0]
    for key, values in GEO.items():
        if key in ("stage", "dock", "bed", "yard", "tile", "growth", "giant", "press", "bellRadius", "spout"):
            continue
        block = geo.split("static let " + key, 1)[1].split("static let")[0].split("=", 1)[1]
        nums = list(map(int, re.findall(r"-?\d+", block)))
        if key.endswith("SwatchCenters"):
            require(nums == [0, 5, values[0], values[2] - values[0], values[1]], key)
        else:
            require(nums == values, key)
    pins = dict(bedLeft=52, bedRight=820, soilY=524, bedBottom=606, fenceTopY=408, yardY=496,
                yardMinX=64, yardMaxX=956, lawnY=614, trayY=636, counterTopY=486, serveBellRadius=52,
                plungerTopY=292, plungerTravelY=92)
    for k, value in pins.items():
        require(f"static let {k}: CGFloat = {value}\n" in geo, k)
    chrome = (folder.parents[1] / "Shared/GameChrome.swift").read_text(encoding="utf-8")
    for k, v in zip(("width", "height", "dockY"), [1024, 834, 740]):
        require(f"static let {k}: CGFloat = {v}\n" in chrome, k)
    for x in GEO["dock"][:4]:
        require(f"CGPoint(x: {x}, y: GGeo.dockY)" in src, "dock home")
    for token in ["if g < 0.15", "g.growth >= 0.95", "CGPoint(x: -112, y: -6)",
                  "CGPoint(x: 150, y: 194)", "scaleBy(x: 0.82, y: 0.82)", "rotate(by: .radians(-0.22))",
                  "scaleBy(x: 0.78, y: 0.78)", "CGPoint(x: 244, y: 66), radius: 18",
                  "CGPoint(x: 56, y: 74), radius: 12",
                  "translateBy(x: 108, y: 256)", "translateBy(x: 224, y: 176)", "bend: -0.06",
                  "1.52 + 0.03", "p.giant ? 1.24", "giant ? 1.32"]:
        require(token in src, "geometry changed: " + token)


def moon_arc(p, q, radius, sweep):
    """The two circular SVG A commands in fx_moon, approximated at <=90 degrees."""
    dx, dy = q[0] - p[0], q[1] - p[1]
    k = math.sqrt(radius**2 / (dx*dx + dy*dy) - .25) * (1 if sweep else -1)
    cx, cy = p[0] + dx / 2 + dy*k, p[1] + dy / 2 - dx*k
    start = math.atan2(p[1]-cy, p[0]-cx)
    angle = (math.atan2(q[1]-cy, q[0]-cx) - start) % math.tau
    if not sweep:
        angle -= math.tau
    count = math.ceil(abs(angle) / (math.pi / 2))
    step = angle / count

    def point(a, t=0):
        return (cx + radius * (math.cos(a) - t*math.sin(a)), cy + radius * (math.sin(a) + t*math.cos(a)))
    for i in range(count):
        a = start + i * step
        t = 4 / 3 * math.tan(step / 4)
        yield ("C", *point(a, t), *point(a+step, -t), *point(a+step))


def shapes(path):
    root = ET.parse(path).getroot()
    nodes = root.findall(".//{*}path")
    if path.stem in ("fx_sun", "wish_flower", "fx_moon"):
        d = nodes[0].get("d")
        if path.stem == "fx_moon":
            require(d == "M66 6 A44 44 0 1 0 94 70 A36 36 0 0 1 66 6 Z", "moon arcs changed")
            subs = [[("M", 66, 6), *moon_arc((66, 6), (94, 70), 44, False),
                     *moon_arc((94, 70), (66, 6), 36, True), ("Z",)]]
        else:
            subs = []
            for x, y, r in re.findall(r"M(\d+) (\d+) a(\d+) \d+ 0 1 0 0.001 0", d):
                subs.extend(ellipse_subs(int(x), int(y)+int(r), int(r), int(r)))
            require(len(subs) == (1 if path.stem == "fx_sun" else 5), "circle count")
        return 100, 100, [dict(subs=subs, fill=root.find(".//*[@fill]").get("fill"), opacity=1)]
    w, h, paths = load_svg(path)
    require(len(paths) == len(nodes), str(path))
    for node, part in zip(nodes, paths):
        part["opacity"] = float(node.get("opacity", 1))
    return w, h, paths


def tint_role(key, index, fill):
    if key == "farmstand_jamJar":
        return JAR_ROLES[index]
    return ROLES.get(key, {}).get(fill[1:])


def item(path, cat, size, asset):
    w, h, data = shapes(path)
    if asset:
        require([w, h] == asset["size"] and len(data) == asset["paths"], path.name + " dimensions/paths")
        require(asset["design_size"] in (None, list(size)), path.name + " design size")
        expected = [x["fill"] for x in asset["parts"] for _ in range(x["paths"])]
        require(expected == [s["fill"] for s in data], path.name + " palette/paint order")
    parts = []
    for i, s in enumerate(data):
        for sub in s["subs"]:
            for j, seg in enumerate(sub):
                if seg[0] == "L":
                    sub[j] = ("C", *sub[j-1][-2:], *seg[1:], *seg[1:])
        d = emit_path(s.pop("subs"))
        role = tint_role(path.stem, i, s["fill"])
        if role:
            s["tintRole"] = role
        parts.append(dict(d=d, bbox=[round(v, 1) for v in subs_bbox(parse_path(d))], **s))
    bottom = cat in ("plant", "hybrid", "visitor", "decor", "growth")
    return dict(category=cat, coverage=True, art=[w, h], artRect=union_bbox([p["d"] for p in parts]),
                repo=size, fit="containBottom" if bottom else "contain", anchor=[.5, 1 if bottom else .5], parts=parts)


def ids():
    for cat, names in NAMES.items():
        for name, size in zip(names, SIZES[cat]):
            yield name if cat == "code" else cat + "_" + name, cat, size


def build(folder):
    check_repo()
    src = json.loads((folder / "manifest.json").read_text(encoding="utf-8"))
    assets = {a["id"]: a for a in src["assets"]}
    require(len(assets) == len(src["assets"]) == 51, "expected 51 slices")
    require(src["game"] == "garden" and src["backdrop"]["plate"] == "backdrop/plate-garden-backyard.png"
            and src["backdrop"]["size"] == [2048, 1536], "staged backdrop changed")
    require(set(assets) == {k for k, cat, _ in ids() if cat != "code"} | {"scene_soilBed", "scene_fence"},
            "unexpected staged slice IDs")
    require([f["id"] for f in src["finds"]] == ["find_" + n for n in FINDS + NAMES["visitor"]],
            "staged finds order")
    items = {}
    for key, cat, size in ids():
        asset = None if cat == "code" else assets[key]
        path = folder / (asset["svg"] if asset else f"code/{key}.svg")
        require(path.stem == key, key)
        if asset:
            with Image.open(folder / asset["png"]) as im:
                require(list(im.size) == asset["size"] and im.format == "PNG", key + " PNG size")
        items[key] = item(path, cat, size, asset)
    finds = {f["id"][5:]: dict(base=f["base"], tint=f["tint"]) for f in src["finds"]}
    return dict(schema=SCHEMA, id="garden", coverage=NAMES, geometry=GEO, items=items,
                finds=finds, tintSets=src["farmstand_tint_sets"], plates={"backyard": "garden-backyard.png"})


def validate(m, plate):
    check_repo()
    require(m["schema"] == SCHEMA and m["id"] == "garden", "schema")
    require(m["coverage"] == NAMES and m["geometry"] == GEO and m["tintSets"] == SETS, "coverage or geometry")
    require(m["plates"] == {"backyard": "garden-backyard.png"}, "backyard")
    with Image.open(plate) as im:
        require(im.size == (2048, 1536) and im.format == "PNG", "plate size")
        im.load()
    require(set(m["items"]) == {k for k, _, _ in ids()}, "item set")
    bases = ["plant_"+k for k in NAMES["plant"]] + ["visitor_"+k for k in NAMES["visitor"]]
    names = FINDS + NAMES["visitor"]
    require(m["finds"] == {k: dict(base=b, tint="#"+TINTS[i] if i < 8 else None)
                            for i, (k, b) in enumerate(zip(names, bases))}, "finds")
    for key, cat, size in ids():
        a = m["items"][key]
        bottom = cat in ("plant", "hybrid", "visitor", "decor", "growth")
        name = key if cat == "code" else key.split("_", 1)[1]
        count = PART_COUNTS[cat][NAMES[cat].index(name)]
        require(a["category"] == cat and a["coverage"] is True and tuple(a["repo"]) == size
                and len(a["parts"]) == count, key + " stack")
        require(a["anchor"] == [.5, 1 if bottom else .5] and a["fit"] == ("containBottom" if bottom else "contain"), key)
        x, y, w, h = a["artRect"]
        aw, ah = a["art"]
        # wish_flower's bottom pair starts at y=74 with diameter 28.
        # Retain the two source units of overhang; the artRect is the fit box.
        overhang = 2 if key == "wish_flower" else 0
        require(0 <= x < x+w <= aw <= 2048 and 0 <= y < y+h <= ah+overhang <= 2048 and
                a["artRect"] == union_bbox([p["d"] for p in a["parts"]]), key + " art bounds")
        roles = set(ROLES.get(key, {}).values())
        if key == "farmstand_jamJar":
            roles = {"glass", "jam", "stripe", "lid", "label"}
        require({p["tintRole"] for p in a["parts"] if "tintRole" in p} == roles, key + " tints")
        for i, part in enumerate(a["parts"]):
            require(re.fullmatch(r"M[MCZ0-9.,-]+Z", part["d"]) and 0 < part["opacity"] <= 1, key)
            require(part.get("tintRole") == tint_role(key, i, part["fill"]), key + " tint placement")
            require(part.get("clip") is None and part.get("stroke") is None
                    and part.get("strokeWidth") is None, key + " unexpected clip/stroke")
            require(part["bbox"] == [round(v, 1) for v in subs_bbox(parse_path(part["d"]))], key)
            for color in (part["fill"], part.get("stroke")):
                if color:
                    require(re.fullmatch("#[0-9A-F]{6}", color) and max(bytes.fromhex(color[1:])) >= 48 and
                            color not in ("#FF8FB8", "#C9B6FF"), key + " ink")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    subs = parser.add_subparsers(dest="command", required=True)
    b = subs.add_parser("build")
    b.add_argument("--garden", type=Path, default=STAGING)
    b.add_argument("--out-manifest", type=Path, default=BUNDLE/"storybook-garden.json")
    b.add_argument("--out-plate-dir", type=Path, default=BUNDLE)
    for cmd in ("validate", "sheet"):
        p = subs.add_parser(cmd)
        p.add_argument("file", type=Path, nargs="?")
        p.add_argument("--manifest", type=Path)
        p.add_argument("--plate-dir", type=Path)
    p.add_argument("--out-dir", type=Path, default=ROOT/"build/garden-proof")
    args = parser.parse_args()
    if args.command == "build":
        m = build(args.garden)
        plate = args.garden / "backdrop/plate-garden-backyard.png"
        validate(m, plate)
        args.out_plate_dir.mkdir(parents=True, exist_ok=True)
        args.out_manifest.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(plate, args.out_plate_dir/m["plates"]["backyard"])
        args.out_manifest.write_text(json.dumps(m, separators=(",", ":"))+"\n", encoding="utf-8", newline="\n")
    else:
        if args.file and args.manifest:
            parser.error("specify the manifest only once")
        manifest = args.file or args.manifest or BUNDLE/"storybook-garden.json"
        m = json.loads(manifest.read_text(encoding="utf-8"))
        plate = (args.plate_dir or manifest.parent) / "garden-backyard.png"
        validate(m, plate)
        if args.command == "sheet":
            from garden_sheet import render
            render(m, plate, args.out_dir)
    print(f"{SCHEMA}: {len(m['items'])} stacks, {sum(len(a['parts']) for a in m['items'].values())} parts, 15 finds, 1 plate")


if __name__ == "__main__":
    main()
