"""Compile the Spa staging kit. All rects are x,y,width,height in local points."""
import argparse
import json
import math
from pathlib import Path
import re
import shutil
import xml.etree.ElementTree as ET

from PIL import Image
from dressup_flat import ellipse_subs, parse_path, subs_bbox
from petvet_flat import as_part, code_path, check_color

SCHEMA = "glimmie.storybook-spa.v1"
PLATES = {"sky": "spa-sky"}
HALF = dict(duck=[42, 36], boat=[48, 44], whale=[52, 32], turtle=[42, 24], goldenDuck=[44, 42])
EXPRESSIONS = "happy zen surprised sneeze giggle cozy".split()
BOMBS = "rose sunshine ocean mint galaxy rainbow yuzu".split()
MASKS = "cucumber strawberry honey blueberry".split()
FOAM = "cloud berry lavender mint".split()
TOOLS = "soap sponge shower cucumbers towel sheepTowel mist wand mask".split()
FINDS = "rainbowBath bubbleCrown sneezeGiggle cucumberZen strawberryMask whaleFountain starPopper cozyWrap".split()
TINTS = dict(bomb=["#E2857E", "#F4CF65", "#74B3E0", "#8EC7BA", "#8E9ED6", "#D4829C", "#F4CF65"],
             mask=["#8CB88E", "#D4829C", "#F4CF65", "#8E9ED6"],
             foam=["#FDF8EE", "#D4829C", "#8E9ED6", "#8EC7BA"])
COVERAGE = dict(hero=["girl-spa-"+k for k in EXPRESSIONS],
                tub="tub-back tub-front claw-foot faucet mirror wall-shelf".split(),
                toys=["toy-"+k for k in HALF], bombs=["bomb-"+k for k in BOMBS]+["bomb-base"],
                tools=["tool-"+k for k in TOOLS], masks=["mask-"+k for k in MASKS],
                code="water-surface bubble-cluster foam-cluster steam-curl sparkle".split(),
                finds=["find-"+k for k in FINDS], extras=["overlay-cucumbers-on-eyes", "spa-swimsuit"])
DOCK = dict(fizz=["bomb_"+k for k in BOMBS]+["soap"], wash=["sponge_"+k for k in FOAM]+["shower"],
            pamper=["mask_"+str(k) for k in range(4)]+["cucumbers", "towel", "sheepTowel", "mist"],
            toys=["toy_"+k for k in HALF]+["wand"])
GEO = dict(stage=[1024, 834], tub=[122, 862, 624, 448, 468, 678], columns=[148, 5],
           handle=[836, 308], spout=[808, 384], plugRing=[842, 448], drain=[802, 618],
           mirror=[528, 108, 220, 224], wish=[446, 168], doll=[.78, 48, 75.4, 200, 372, 408],
           head=[300, 290, 140, 134], features=[238, 326, 362, 326, 300, 362, 300, 388],
           mask=[158, 196, 284, 232], grid=[20, 16], tile=[300, 300, 34, 152, 232, 104],
           density=[.42, .32, .50, .62, .40], **HALF)
RECTS = {"tub-back": [100, 400, 784, 228], "tub-front": [100, 446, 784, 198],
         "claw-foot": [-22, 634, 44, 44], "mirror": GEO["mirror"], "wall-shelf": [799, 167, 192, 76],
         "faucet": [791, 292, 60, 156], "water-surface": [122, 468, 740, 156],
         "overlay-cucumbers-on-eyes": [0, 0, 600, 900]}
HELD = dict(soap=(68, 112), sponge=(113, 105), shower=(74, 136), cucumbers=(110, 84),
            towel=(142, 98), sheepTowel=(154, 92), mist=(86, 120), wand=(68, 147), mask=(100, 88))


def geometry(category, name):
    w, h = {
        "toys": (0, 0), "bombs": (56, 56), "masks": (284, 232), "tools": (0, 0),
        "code": (80, 80), "finds": (100, 100), "tub": (0, 0), "extras": (130, 180),
        "hero": (600, 900)
    }[category]
    if category == "tools":
        w, h = HELD[name[5:]]
    if category == "toys":
        w, h = [2*n for n in HALF[name[4:]]]
    rect = RECTS.get(name, [-w/2, -h/2, w, h])
    if category == "hero":
        rect = [0, 0, w, h]
    if category == "masks":
        rect = GEO["mask"]
    if name in ("tub-back", "tub-front", "water-surface"):
        return rect, "fill", [.5, 1]
    if name == "claw-foot":
        return rect, "containBottom", [.5, 1]
    return rect, "contain", [.5, .5]


def require(test, message):
    if not test:
        raise ValueError(message)


def svg_path(d):
    # All authored arcs are exact half ellipses: a vertical pair on the
    # bomb crescent, or one horizontal rainbow band / honey dipper.
    if d == "M150,32 A118,118 0 0 1 150,268 A72,118 0 0 0 150,32Z":
        outer = ellipse_subs(150, 150, 118, 118)[0]
        inner = ellipse_subs(150, 150, 72, 118)[0]
        sub = [("M", 150, 32)] + outer[2:4]
        for i in (3, 2):
            sub.append(("C", *inner[i][3:5], *inner[i][1:3], *inner[i-1][-2:]))
        return [sub + [("Z",)]]
    if "A" in d:
        return code_path(d.replace(",", " ").replace("Z", " Z"))
    if "T" in d:
        def smooth(match):
            x, y, u, v = map(int, re.findall(r"\d+", match[1]))
            out = match[1]
            for a, b in re.findall(r"T(\d+),(\d+)", match[2]):
                x, y = 2*u-x, 2*v-y
                u, v = int(a), int(b)
                out += f" Q{x},{y} {u},{v}"
            return out
        d = re.sub(r"(Q\d+,\d+ \d+,\d+)((?: T\d+,\d+)+)", smooth, d)
    return parse_path(d)


def rounded(el):
    x, y, w, h = [float(el.get(k, 0)) for k in ("x", "y", "width", "height")]
    r = min(float(el.get("rx", 0)), w/2, h/2)
    a = r * (1-.5522847498)
    u, v = x+w, y+h
    return [[("M", x+r, y), ("L", u-r, y), ("C", u-a, y, u, y+a, u, y+r),
             ("L", u, v-r), ("C", u, v-a, u-a, v, u-r, v),
             ("L", x+r, v), ("C", x+a, v, x, v-a, x, v-r),
             ("L", x, y+r), ("C", x, y+a, x+a, y, x+r, y), ("Z",)]]


def transform(subs, fn):
    return [[(seg[0], *(value for i in range(1, len(seg), 2)
                        for value in fn(seg[i], seg[i+1]))) for seg in sub] for sub in subs]


def load(path):
    root = ET.parse(path).getroot()
    layers = []

    def visit(el, fill=None, group=""):
        tag = el.tag.split("}")[-1]
        fill = el.get("fill", fill)
        group = el.get("id", group) if tag == "g" else group
        if tag in ("svg", "g"):
            require(not el.get("transform"), path)
            for child in el:
                visit(child, fill, group)
            return
        if tag == "path":
            subs = svg_path(el.get("d"))
        elif tag == "rect":
            subs = rounded(el)
        else:
            require(tag in ("ellipse", "circle"), tag)
            subs = ellipse_subs(float(el.get("cx")), float(el.get("cy")),
                                float(el.get("rx") or el.get("r")), float(el.get("ry") or el.get("r")))
        if el.get("transform"):
            a, cx, cy = map(float, re.fullmatch(r"rotate\(([-\d.]+) ([\d.]+) ([\d.]+)\)",
                                                el.get("transform")).groups())
            c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
            subs = transform(subs, lambda x, y: (cx+c*(x-cx)-s*(y-cy), cy+s*(x-cx)+c*(y-cy)))
        layers.append(dict(group=group, subs=subs, fill=fill, stroke=el.get("stroke"),
                           strokeWidth=float(el.get("stroke-width", 0)), opacity=float(el.get("opacity", 1))))
    visit(root)
    return [int(root.get(k)) for k in ("width", "height")], layers


def feature(name, i, layer):
    # One swap, never the staged head/body. Preserve the live nose, cheeks
    # and brow treatments, except for the surprised raised brows.
    opened = name in ("girl-spa-happy", "girl-spa-surprised")
    if name == "overlay-cucumbers-on-eyes" or i < (4 if opened else 2):
        role, y, dest, scale = "eyes", 392, 326, .775
    elif name == "girl-spa-surprised" and i < 6:
        role, y, dest, scale = "brows", 348, 282, .775
    elif i == {"girl-spa-happy": 5, "girl-spa-surprised": 6}.get(name, 3) or (name == "girl-spa-giggle" and i == 4):
        role, y, dest, scale = "mouth", (448 if name.endswith("surprised")
                                          else 452 if name.endswith("sneeze") else 443), 388, .65
    elif name.endswith("sneeze") and i >= 6:
        role, y, dest, scale = "spray", 470, 408, .775
    else:
        return None
    layer["subs"] = transform(layer["subs"], lambda x, v: (300+(x-512)*scale, dest+(v-y)*scale))
    layer["strokeWidth"] *= scale
    return role


def make_item(folder, row, category):
    name = row["id"]
    size, layers = load(folder / row["svg"])
    require(row["size"] == size, name)
    with Image.open(folder / row["png"]) as source:
        require(list(source.size) == size, name)
    rect, fit, anchor = geometry(category, name)
    parts = []
    face = category == "hero" or name == "overlay-cucumbers-on-eyes"
    if category == "hero":
        layers = [p for p in layers if "features-" in p["group"]]
    for i, layer in enumerate(layers):
        role = feature(name, i, layer) if face else None
        if face and not role:
            continue
        p = as_part(layer)
        p["bbox"] = [round(n, 2) for n in subs_bbox(parse_path(p["d"]))]
        if role:
            p["feature"] = role
        if name in ("faucet", "tool-mask", "mirror"):
            p["piece"] = layer["group"].split("-", 2)[-1]
        if category in ("bombs", "masks") and i == 0:
            p["tintRole"] = category[:-1]
        if name == "tool-mask" and i in (0, 4):
            p["tintRole"] = "mask"
        if name == "tool-sponge" and p.get("fill") == "#8CB88E":
            p["tintRole"] = "sponge"
        if name == "tool-sheepTowel" and p.get("fill") == "#F4EBD9":
            p["tintRole"] = "sheep"
        if name == "foam-cluster" and i % 2 == 0:
            p["tintRole"] = "foam"
        if name == "water-surface" and i == 0:
            p["tintRole"] = "water"
        parts.append(p)
    # Keep transparent gutters out of contacts; use the canonical canvas
    # only for projected features and the circular fizzer centre.
    box = subs_bbox([sub for p in parts for sub in parse_path(p["d"])])
    if face:
        box = [0, 0, 600, 900]
    elif category == "bombs" and name != "bomb-base":
        box = [32, 32, 236, 236]
    elif name == "tub-back":
        box = [20, 39, 760, 191]
    return dict(category=category, coverage=name, art=size, artRect=box, repo=rect, fit=fit,
                anchor=anchor, parts=parts)


def validate(data, plates):
    for key, expected in dict(schema=SCHEMA, coverage=COVERAGE, dock=DOCK, geometry=GEO,
                              tints=TINTS, plates=PLATES).items():
        require(data[key] == expected, f"wrong Spa {key}")
    with Image.open(plates / "spa-sky.png") as im:
        require(im.size == (1536, 1152), "wrong Spa plate")
        im.load()
    require(set(data["items"]) == set(sum(COVERAGE.values(), [])), "wrong item ids")
    for category, ids in COVERAGE.items():
        for name in ids:
            item = data["items"][name]
            require(item["category"] == category and item["coverage"] == name, name)
            require((item["repo"], item["fit"], item["anchor"]) == geometry(category, name), name)
            require(item["parts"] and len(item["artRect"]) == 4 and min(item["artRect"][2:]) > 0, name)
            roles = {p.get("tintRole") for p in item["parts"]}
            required = {"tool-sponge": "sponge", "tool-sheepTowel": "sheep", "tool-mask": "mask",
                        "foam-cluster": "foam", "water-surface": "water"}.get(name)
            if category in ("bombs", "masks"):
                required = category[:-1]
            require(roles - {None} == ({required} if required else set()), name)
            if category == "hero":
                require({"eyes", "mouth"} <= {p.get("feature") for p in item["parts"]}, name)
            for p in item["parts"]:
                require(p.get("fill") or p.get("stroke"), name)
                for key in ("fill", "stroke"):
                    if key in p:
                        check_color(p[key])
                require(0 < p.get("opacity", 1) <= 1 and p.get("strokeWidth", 1) > 0, name)
                require(re.fullmatch(r"M[MCZ0-9., \-]+", p["d"]) and parse_path(p["d"]), name)
                bounds = subs_bbox(parse_path(p["d"]))
                require(len(p["bbox"]) == 4 and all(abs(x-y) <= .1 for x, y in zip(bounds, p["bbox"])), name)
    print(f"Spa: {len(data['items'])} vectors, {sum(len(i['parts']) for i in data['items'].values())} parts, 1 plate")


def check_sources():
    # Fail on source drift rather than silently reconciling art and simulation.
    root = Path(__file__).resolve().parents[2] / "App/Sources/Games/Spa"
    sim = (root / "SpaSim.swift").read_text(encoding="utf8")
    for key, value in zip("tubL tubR tubBottom lipY fullY floorY columns colW dollScale bodyL bodyR chinY headRX headRY maskCols maskRows".split(),
                          GEO["tub"]+GEO["columns"]+[.78, 200, 372, 408, 140, 134, 20, 16]):
        require(re.search(rf"static let {key}(: CGFloat)? = {value}\s", sim), f"SGeo.{key} drift")
    for key, values in dict(handle=GEO["handle"], spout=GEO["spout"], plugRing=GEO["plugRing"],
                            drain=GEO["drain"], mirror=GEO["mirror"], wishBubbleCenter=GEO["wish"],
                            headC=[300, 290], eyes=GEO["features"][:4], nose=[300, 362], mouth=[300, 388],
                            maskRect=GEO["mask"]).items():
        line = re.search(rf"static let {key} = (.*)", sim)[1]
        require(list(map(int, re.findall(r"\d+", line))) == values, f"SGeo.{key} drift")
    require("dollOrigin = CGPoint(x: 282 - 300 * 0.78, y: 442 - 470 * 0.78)" in sim, "doll origin drift")
    for k, (w, h) in HALF.items():
        require(f"case .{k}: return CGSize(width: {w}, height: {h})" in sim, f"toy {k} drift")
    for kind, ids in dict(BombKind=BOMBS, ToyKind=list(HALF), MaskKind=MASKS, FoamTint=FOAM,
                          SpaCategory=list(DOCK)).items():
        require(re.search(rf"enum {kind}:[^{{]*{{\s+case {', '.join(ids)}\s", sim), f"{kind} drift")


def main():
    parser = argparse.ArgumentParser()
    commands = parser.add_subparsers(dest="cmd", required=True)
    build = commands.add_parser("build")
    for k in ("spa", "out-manifest", "out-plate-dir"):
        build.add_argument("--"+k, type=Path, required=True)
    for cmd in ("validate", "sheet"):
        p = commands.add_parser(cmd)
        p.add_argument("manifest", type=Path)
        p.add_argument("--plate-dir", type=Path)
        if cmd == "sheet":
            p.add_argument("--out-dir", type=Path, required=True)
    args = parser.parse_args()
    check_sources()
    if args.cmd == "build":
        source = json.loads((args.spa / "manifest.json").read_text(encoding="utf8"))
        require(source["repo_reference"]["toy_half_sizes"] == HALF, "staged toy dimensions drift")
        entries = {r["id"]: r for r in source["assets"]}
        require(len(entries) == len(source["assets"]) == 54, "unexpected staged inventory")
        items = {k: make_item(args.spa, entries[k], cat) for cat, ids in COVERAGE.items() for k in ids}
        data = dict(schema=SCHEMA, geometry=GEO, coverage=COVERAGE, dock=DOCK,
                    plates=PLATES, items=items, tints=TINTS)
        args.out_plate_dir.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(args.spa / entries["plate-spa-sky"]["png"], args.out_plate_dir / "spa-sky.png")
        validate(data, args.out_plate_dir)
        args.out_manifest.parent.mkdir(parents=True, exist_ok=True)
        args.out_manifest.write_bytes((json.dumps(data, separators=(",", ":"))+"\n").encode())
    else:
        data = json.loads(args.manifest.read_text(encoding="utf8"))
        plates = args.plate_dir or args.manifest.parent
        validate(data, plates)
        if args.cmd == "sheet":
            from spa_flat_sheets import render
            render(data, plates, args.out_dir)


if __name__ == "__main__":
    main()
