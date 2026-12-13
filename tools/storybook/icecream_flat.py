"""Compile the staged Ice Cream kit; all rectangles are local x,y,width,height."""
import argparse
import json
import math
from pathlib import Path
import re
import shutil
import xml.etree.ElementTree as ET

from PIL import Image
from bakery_flat import _flatten, load_svg
from dressup_flat import parse_path, subs_bbox
from petvet_flat import as_part, check_color
from spa_flat import require, rounded, transform

SCHEMA = "glimmie.storybook-icecream.v1"
PLATES = {"parlor-sky": "icecream-parlor-sky"}
STATIONS = "scoop soft smoothie bingsu".split()
BASES = "waffle choco cup glass bowl".split()
FLAVORS = "vanilla chocolate strawberry mint blueberry mango".split()
SOFT = "vanilla chocolate twist strawberry".split()
TOPPINGS = ("sprinkles chocoSauce berrySauce whip cherry wafer straw "
            "redBean mangoCubes strawberries injeolmi condensedMilk").split()
FRUIT = "strawberry banana blueberry mango kiwi ice".split()
CUSTOMERS = "bunny kitty bear puppy panda fox piggy frog".split()
FINDS = "scoopMaster swirlStar smoothiePop bingsuSnow rainbowSundae happyParlor".split()
ENUMS = dict(ICStation=STATIONS, ICBase=BASES, ICFlavor=FLAVORS, ICSoft=SOFT,
             ICTopping=TOPPINGS, ICFruit=FRUIT, IceCreamFind=FINDS,
             ICBingsuHero=["redBean", "mango", "strawberry", "injeolmi"])
COVERAGE = dict(stations=["station_"+n for n in STATIONS], bases=["base_"+n for n in BASES],
                flavors=[k+n for n in FLAVORS for k in ("scoop_", "swirl_")] + ["swirl_twist"],
                toppings=["top_"+n for n in TOPPINGS], fruit=["fruit_"+n for n in FRUIT],
                shapes=["shape_scoop", "shape_softSwirl", "shape_snowMound", "tool_dipper"],
                customers=["cust_"+n for n in CUSTOMERS],
                code="cheeks eyes_happy eyes_open heart_badge mouth_open mouth_smile snowflake sparkle sprinkle_bit".split(),
                finds=["find_"+n for n in FINDS])
TINTS = dict(flavor=["#FFF0C9", "#8C5536", "#FFA2BE", "#AEEBD2", "#A9B8F6", "#FFC55C"],
             soft=["#FFF6DE", "#9A6040", "#FFF6DE", "#FFB3C9"],
             softSecond=["#FFF6DE", "#9A6040", "#9A6040", "#FFB3C9"],
             fruit=["#EE4A6C", "#FFE9A8", "#6A5CC8", "#FFAA2E", "#9ACB48", "#EAF6FF"],
             sauce=["#5A2F1F", "#E0305E", "#FFF6DF"])
SCENE = dict(counterY=[662], standX=[600], nozzle=[600, 304], dockY=[740],
             window=[748, 150, 262, 372], serveBell=[774, 520], customer=[879, 372],
             customerScale=[.62], handOff=[868, 492],
             tubs=[112, 432, 240, 432, 368, 432, 112, 548, 240, 548, 368, 548],
             tubRX=[56], tubRY=[21], well=[476, 598],
             softButtons=[162, 232, 262, 232, 362, 232, 462, 232], softButtonR=[48],
             snowNozzle=[600, 310], snowButton=[454, 196], snowButtonR=[42],
             snowChamber=[536, 112, 128, 162], snowIceTray=[48, 556, 280, 112],
             jarHome=[154, 566], jarH=[270], jarBottomHW=[56], jarTopHW=[80],
             blendButton=[154, 616], bins=[298, 326, 392, 326, 486, 326, 298, 446, 392, 446, 486, 446],
             milkHome=[444, 584])
GEO = dict(SCENE, stage=[1024, 834], tile=[240, 240], floor=[-8, -8, -46, -132, -26],
           rim=[46, 46, 52, 50, 64], depth=[146, 146, 70, 168, 76], radius=[19, 17, 10, 16, 18, 16])
SIZES = dict(stations=[(432, 284), (604, 280), (340, 330), (420, 340)],
             bases=[(2*r, h) for r, h in zip(GEO["rim"], GEO["depth"])],
             fruit=[(2*r, 2*r) for r in GEO["radius"]],
             toppings=[(72, 34), (80, 54), (80, 54), (64, 54), (38, 40), (38, 80), (52, 88),
                       (46, 32), (46, 32), (46, 32), (46, 32), (82, 52)],
             shapes=[(88, 88), (92, 112), (128, 96), (152, 152)],
             flavors=[(88, 88), (92, 112)]*6+[(92, 112)],
             customers=[(400, 440)]*8, code=[(80, 80)]*9, finds=[(100, 100)]*6)
ROLES = dict(shape_scoop="flavor", shape_softSwirl="flavor", shape_snowMound="snow")


def geometry(category, name):
    w, h = SIZES[category][COVERAGE[category].index(name)]
    bottom = category in ("stations", "flavors") or name in ROLES
    y = 1 if bottom else 0 if category == "bases" else .5
    return [-w/2, -h*y, w, h], {0: "containTop", .5: "contain", 1: "containBottom"}[y], [.5, y]


def check_sources():
    root = Path(__file__).resolve().parents[2] / "App/Sources/Games/IceCream"

    def source(suffix):
        return (root / f"IceCream{suffix}.swift").read_text(encoding="utf8")

    sim = source("Sim")
    for key, values in SCENE.items():
        field = re.search(rf"static let {key}(?:: [^=]+)? = (\[.*?\]|[^\n]+)", sim, re.S)
        require(field and list(map(float, re.findall(r"-?\d+(?:\.\d+)?", field[1]))) == values,
                f"ICGeo.{key} drift")
    scene = source("Scene")
    require("max(1024," in scene and "417 * s" in scene, "ICMap drift")
    require("min(size.width, size.height) / 240" in source("Game"), "tile size drift")
    model = source("Model")
    for enum, ids in dict(ENUMS, ICKind=["scoops", "soft", "smoothie", "bingsu"]).items():
        code = source("Finds") if enum == "IceCreamFind" else model
        match = re.search(rf"enum {enum}:[^{{]+{{((?:\s+case [\w, ]+)+)", code)
        require(match and re.findall(r"\b(?!case\b)\w+", match[1]) == ids, f"{enum} order drift")
    for key, ids in (("floor", BASES), ("rim", BASES), ("depth", BASES), ("radius", FRUIT)):
        body = model.split(f"var {key}: CGFloat", 1)[1].split("}", 1)[0]
        cases = re.findall(r"case ([\w., ]+): return (-?\d+)\s", body)
        values = {name: int(n) for group, n in cases for name in re.findall(r"\.(\w+)", group)}
        require(values == dict(zip(ids, GEO[key])), f"{key} drift")
    for field, palette in (("color: ICColor", "flavor"), ("juice: ICColor", "fruit"),
                           ("sauceColor: ICColor?", "sauce"), ("colors: (ICColor, ICColor)", "soft")):
        block = model.split("enum ICFlavor:", 1)[1].split("var "+field, 1)[1].split("}", 1)[0]
        colors = ["#"+h.upper() for h in re.findall(r"ICColor\(0x([0-9a-fA-F]{6})\)", block)]
        expected = TINTS[palette]
        if palette == "soft":
            expected = [v for pair in zip(expected, TINTS["softSecond"]) for v in pair]
        require(colors == expected, f"{field} drift")


def read_svg(path):
    w, h, layers = load_svg(path)
    # Bakery's generic reader treats rounded rectangles as sharp corners.
    # Keep the two authored capsules (sprinkle and straw) round after rotation.
    root = ET.parse(path).getroot()
    elements = [el for el in root.iter() if el.tag.split("}")[-1] not in ("g", "svg")]
    require(len(elements) == len(layers), f"{path}: unsupported SVG layer")
    for el, layer in zip(elements, layers):
        layer["opacity"] = float(el.get("opacity", 1))
        if el.get("transform"):
            angle, cx, cy = map(float, re.fullmatch(r"rotate\(([-\d.]+) ([\d.]+) ([\d.]+)\)",
                                                    el.get("transform")).groups())
            require(el.tag.endswith("rect"), f"{path}: unexpected transform")
            c, s = math.cos(math.radians(angle)), math.sin(math.radians(angle))
            layer["subs"] = transform(rounded(el), lambda x, y: (cx+c*(x-cx)-s*(y-cy), cy+s*(x-cx)+c*(y-cy)))
    return [w, h], layers


def ink_bounds(parts):
    # Use the painted extents rather than transparent margins or control
    # handles for rim/stand contact; leave half the stroke at either edge.
    xs, ys = [], []
    for part in parts:
        pad = part.get("strokeWidth", 0)/2
        for poly in _flatten(parse_path(part["d"]), 1, 1, 0, 0):
            x, y = zip(*poly)
            xs.extend((min(x)-pad, max(x)+pad))
            ys.extend((min(y)-pad, max(y)+pad))
    return [round(v, 3) for v in (min(xs), min(ys), max(xs)-min(xs), max(ys)-min(ys))]


def make_item(folder, category, name, row):
    path = folder / category / (name+".svg")
    size, layers = read_svg(path)
    with Image.open(path.with_suffix(".png")) as png:
        scale = 2 if category in ("code", "finds") else 1
        require(list(png.size) == [n*scale for n in size], f"{name}: png/svg mismatch")
        png.verify()
    repo, fit, anchor = geometry(category, name)
    if row:
        require(row["svg"] == category+"/"+name+".svg" and row["paths"] == len(layers), name)
        if "anchor" in row:
            require(size == row["size"] and [row["anchor"][k] for k in "xy"] == anchor, name)
            require(not row["design_size_pt"] or repo[2:] == row["design_size_pt"], f"{name}: geometry drift")
            fills = [part["fill"] for part in row["parts"] for _ in range(part["paths"])]
            require(fills == [layer["fill"].upper() for layer in layers], f"{name}: paint order drift")
    parts = [as_part(layer) for layer in layers]
    for part in parts:
        part["bbox"] = [round(v, 2) for v in subs_bbox(parse_path(part["d"]))]
        if name in ROLES:
            part["tintRole"] = ROLES[name]
    return dict(category=category, coverage=name, art=size, artRect=ink_bounds(parts), repo=repo,
                fit=fit, anchor=anchor, parts=parts)


def validate(data, plates):
    for key, expected in dict(schema=SCHEMA, geometry=GEO, tints=TINTS, plates=PLATES, coverage=COVERAGE).items():
        require(data[key] == expected, f"wrong IceCream {key}")
    with Image.open(plates / "icecream-parlor-sky.png") as im:
        require(im.format == "PNG" and im.size == (1536, 1152), "wrong IceCream plate")
        im.load()
    require(set(data["items"]) == set(sum(COVERAGE.values(), [])), "wrong IceCream item ids")
    for category, names in COVERAGE.items():
        for name in names:
            item = data["items"][name]
            require(item["category"] == category and item["coverage"] == name, name)
            require((item["repo"], item["fit"], item["anchor"]) == geometry(category, name), name)
            require(len(item["art"]) == 2 and all(0 < n <= 2048 for n in item["art"]) and item["parts"], name)
            for p in item["parts"]:
                require(p.get("tintRole") == ROLES.get(name), f"{name}: tint")
                require(p.get("fill") or p.get("stroke"), name)
                for key in ("fill", "stroke"):
                    if key in p:
                        check_color(p[key])
                require(0 < p.get("opacity", 1) <= 1 and p.get("strokeWidth", 1) > 0 and "clip" not in p, name)
                require(re.fullmatch(r"M[MCZ0-9., \-]+", p["d"]), f"{name}: path")
                subs = parse_path(p["d"])
                require(subs and all(len(s) >= 2 and s[0][0] == "M" for s in subs), f"{name}: path")
                require([round(n, 2) for n in subs_bbox(subs)] == p["bbox"], f"{name}: bbox")
            require(ink_bounds(item["parts"]) == item["artRect"] and min(item["artRect"][2:]) > 0, name)
    count = sum(len(v["parts"]) for v in data["items"].values())
    print(f"IceCream: {len(data['items'])} vectors, {count} parts, 1 plate")


def build(folder, manifest, plates):
    source = json.loads((folder / "manifest.json").read_text(encoding="utf8"))
    for key, ids in ENUMS.items():
        require(source["repo_exact"][key] == ids, key)
    require(source["code_shapes"] == COVERAGE["code"], "code shapes")
    for key in ("customers", "finds"):
        require([Path(file).stem for file in source[key]] == COVERAGE[key], key)
    require([row["fill"] for row in source["flavors_tint"]] == TINTS["flavor"], "flavors")
    require([row["fill"].split("/") for row in source["soft_tint"]] ==
            [[a] if a == b else [a, b] for a, b in zip(TINTS["soft"], TINTS["softSecond"])], "soft")
    rows = source["assets"] + source["tint_assets"]
    index = {row["id"]: row for row in rows}
    require(len(rows) == 44 and set(index) == {n for k in ("stations", "bases", "shapes", "toppings", "fruit", "flavors")
                                              for n in COVERAGE[k]}, "unexpected staging inventory")
    items = {n: make_item(folder, k, n, index.get(n)) for k, names in COVERAGE.items() for n in names}
    data = dict(schema=SCHEMA, plates=PLATES, coverage=COVERAGE, geometry=GEO, tints=TINTS, items=items)
    plates.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(folder / "backdrop/parlor-sky.png", plates / "icecream-parlor-sky.png")
    validate(data, plates)
    manifest.parent.mkdir(parents=True, exist_ok=True)
    manifest.write_bytes((json.dumps(data, separators=(",", ":"))+"\n").encode())


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="cmd", required=True)
    builder = commands.add_parser("build")
    for key in ("icecream", "out-manifest", "out-plate-dir"):
        builder.add_argument("--"+key, type=Path, required=True)
    for cmd in ("validate", "sheet"):
        sub = commands.add_parser(cmd)
        sub.add_argument("manifest", type=Path)
        sub.add_argument("--plate-dir", type=Path)
        if cmd == "sheet":
            sub.add_argument("--out-dir", type=Path, required=True)
    args = parser.parse_args()
    check_sources()
    if args.cmd == "build":
        build(args.icecream, args.out_manifest, args.out_plate_dir)
    else:
        data = json.loads(args.manifest.read_text(encoding="utf8"))
        plates = args.plate_dir or args.manifest.parent
        validate(data, plates)
        if args.cmd == "sheet":
            from icecream_flat_sheets import render
            render(data, plates, args.out_dir)


if __name__ == "__main__":
    main()
