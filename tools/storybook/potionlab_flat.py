"""Build and prove the PotionLab kit from the staged SVGs, never raw cutouts."""
import argparse
import io
import json
import math
from pathlib import Path
import re
import shutil
import xml.etree.ElementTree as ET

from PIL import Image
from dressup_flat import parse_path, subs_bbox, emit_path
from petvet_flat import as_part, check_color
from spa_flat import load, require, transform

SCHEMA = "glimmie.storybook-potionlab.v1"
PLATES = dict(day="room-arches", night="room-arches-night")
COVERAGE = dict(
    creatures="unicorn dragon kitty frog".split(),
    ingredients="fairyRose mermaidWave starGlitter rainbowMane frostFlake bubbleBerry dragonChili sleepyLavender".split(),
    bottles="round tall heart star drop square diamond".split(),
    cauldron=["cauldron"],
    tools="paddle burner flameDial drainValve basin tastingStand tripod cushion waterBucket".split(),
    finds="love mermaid frost moonlight dream dragon galaxy golden rainbow wild rainbowUnicorn floatingUnicorn".split(),
    code=("eye_open eye_closed eye_happy eye_sparkle eye_wince mouth_smile mouth_grin mouth_o mouth_wavy "
          "cheeks bubble sparkle heart flame moon drop snowflake rainbowArc cloud cork").split())
GEO = dict(stage=[1024, 834], cauldron=[540, 432, 138, 88, 250, 8], creature=[185, 567, .34],
           cushion=[185, 572], table=[620], burner=[540, 604], dial=[398, 610, 28],
           valve=[668, 570], basin=[694, 590, 48, 32], fill=[704, 300], reset=[332, 570],
           slots=[824, 404, 924, 404, 794, 536, 874, 536, 954, 536], stand=[446, 578, .72],
           dock=[94, 740], bottle=[-62, 58, -78], tile=[300, 300, 150, 170], find=[0, 4, .74, 0, 40, .15])
# Original coordinates, not the transparent PNG bounds. L/R, eye Y, mouth X/Y,
# eye scale and mouth scale relative to the code shapes' 120-point viewBox.
FACES = dict(unicorn=[139, 325, 331, 232, 391, 1.42, 1.06],
             dragon=[111, 332, 232, 222, 295, 1.32, 1.10],
             kitty=[187, 343, 286, 265, 351, 1.58, 1.12],
             frog=[193, 403, 145, 298, 224, 1.75, 1.68])
# Eye group, mouth layer, subpath index (None = whole layer). No painted
# patches: the original base is intact under the traced feature paths.
FEATURES = dict(unicorn=(22, 12, None), dragon=(10, 13, None),
                kitty=(14, 8, 0), frog=(8, 7, 2))
TOOLS = dict(paddle=[-21, -275, 42, 294], burner=[498, 527, 84, 102],
             flameDial=[370, 582, 56, 56], drainValve=[647, 525, 42, 76],
             basin=GEO["basin"], tastingStand=[754, 351, 242, 269],
             tripod=[458, 417, 164, 207], cushion=[81, 542, 208, 79],
             waterBucket=[-20, -22, 40, 44])


def geometry(cat, name):
    if cat == "tools":
        rect = TOOLS[name]
    else:
        rect = dict(creatures=[-300, -660, 600, 660], ingredients=[-36, -36, 72, 72],
                    cauldron=[402, 244, 276, 326], bottles=[-51, -62, 102, 120],
                    code=[-60, -60, 120, 120], finds=[-50, -50, 100, 100])[cat]
    bottom = cat in ("creatures", "cauldron", "tools", "bottles")
    fit = "containBottom" if bottom else "contain"
    return rect, fit, [.5, 1 if bottom else .5]


def moon_path():
    # SVG large arcs about the vertical chord through (84,14)..(84,106).
    # SVG scales the smaller radius (38) up to half the chord (46).
    sub = [("M", 84, 14)]
    a = math.asin(46/48)
    for cx, r, start, sweep in [(84-math.sqrt(48**2-46**2), 48, -a, 2*a-2*math.pi),
                                 (84, 46, math.pi/2, math.pi)]:
        n = math.ceil(abs(sweep)/(math.pi/2))
        step = sweep/n
        k = 4/3 * math.tan(step/4)

        def point(t, b=0):
            return cx+r*(math.cos(t)-b*math.sin(t)), 60+r*(math.sin(t)+b*math.cos(t))

        for i in range(n):
            t = start+i*step
            sub.append(("C", *point(t, k), *point(t+step, -k), *point(t+step)))
    return emit_path([sub+[("Z",)]])


def load_code(path):
    svg = ET.parse(path).getroot()
    require(svg.get("viewBox") == "0 0 120 120", path)
    svg.attrib.update(width="120", height="120")
    for group in svg.findall(".//{*}g"):
        for child in group:
            for key in ("stroke", "stroke-width"):
                if key in group.attrib:
                    child.attrib.setdefault(key, group.get(key))
    for node in svg.findall(".//{*}path"):
        d = node.get("d")
        if path.stem == "moon":
            require(d == "M84 14 A48 48 0 1 0 84 106 A38 38 0 1 1 84 14Z", d)
            d = moon_path()
        node.set("d", d.replace("M60 14 V106", "M60 14 L60 106"))
    size, layers = load(io.BytesIO(ET.tostring(svg)))
    for p in layers:
        for key in ("fill", "stroke"):
            if p[key] == "#FFFFFF":
                p[key] = "#FDF8EE"
    return size, layers


def make_item(folder, cat, name):
    source = folder / cat / (name+".svg")
    size, layers = (load_code if cat == "code" else load)(source)
    rect, fit, anchor = geometry(cat, name)
    if cat == "code" and name == "cork":
        # Seat the stopper across the traced 26–36pt lips. Widen the
        # authored 44px plug to 75px without lengthening its insertion.
        for p in layers:
            p["subs"] = transform(p["subs"], lambda x, y: (60+(x-60)*75/44, y))
    if cat == "creatures":
        eyes, mouth, index = FEATURES[name]
        catch = dict(unicorn=2, dragon=4, kitty=6, frog=3)[name]
        require(len(layers[catch]['subs']) == 2, name)
        require(layers[eyes]["fill"] in ("#334761", "#2E4057"), name)
        if index is not None:
            del layers[mouth]["subs"][index]
        layers = [p for i, p in enumerate(layers) if i not in (eyes, catch) and (index is not None or i != mouth)]
    elif cat == "bottles":
        # The trace includes fixed liquid, a fixed surface, and a stopper.
        # Keep the *entire* outer glass silhouette, trimmed at the mouth.
        # Replay its edge after the live layer so even a rotated full bottle
        # keeps a clean boundary. The stopper is a separate code sprite.
        glass = layers[0]
        require(len(glass["subs"]) == 1, name)
        lip = 32 if name in ("square", "round", "tall") else 28
        glass["subs"] = transform(glass["subs"], lambda x, y: (x, max(lip, y)))
        # Five slots are only 80pt apart on the lower tier. Normalize broad
        # shoulders inside 102pt, pinning both lip and floor at every size.
        x, y, w, h = subs_bbox(glass["subs"])
        sx = min(1, .85*h/w)
        glass["subs"] = transform(glass["subs"], lambda u, v: (x+(u-x)*sx, v))
        edge = next(p["fill"] for p in layers if p["fill"].startswith("#6"))
        layers = [glass, dict(glass, fill=None, stroke=edge, strokeWidth=6)]
    elif name == "tastingStand":
        # Two pins, one authored shelf pitch. Stretch only the plain post
        # between boards; preserve the thickness of both wooden ledges.
        def seat(x, y):
            if y <= 112:
                y = 446+(y-95)*1.10
            elif y >= 160:
                y = 578+(y-171)*.81
            else:
                y = 464.7+(y-112)*(569.09-464.7)/48
            return 875+(x-123.5)*1.10, y
        for p in layers:
            p["subs"] = transform(p["subs"], seat)
    elif name == "cushion":
        for p in layers:
            p["subs"] = transform(p["subs"], lambda x, y: (x, y*.61))
    elif name == "tripod":
        # Front leg is hidden behind the burner at this perspective; extend
        # outer feet to the same worktop contact as that central leg.
        for p in layers:
            p["subs"] = transform(p["subs"], lambda x, y: (x, y+min(29, max(0, y-100)*.33)
                                  if abs(x-98) > 22 else y))
    elif name == "paddle":
        # Lengthen only the shaft; blade centre at y=0, grip end at -275.
        for p in layers:
            p["subs"] = transform(p["subs"], lambda x, y: ((x-66)*.41, -275+(y-12)*.45 if y < 59 else (y-258)*1.275))
    parts = []
    for i, layer in enumerate(layers):
        p = as_part(layer)
        p["bbox"] = [round(x, 2) for x in subs_bbox(parse_path(p["d"]))]
        if cat == "bottles" and i == 0:
            p["tintRole"] = "liquid"
        if name == "burner":
            p["piece"] = "flame" if i in (2, 4, 5) else "base"
        if name == "cauldron":
            p["piece"] = "back" if i < 2 else "front"
            if i == 1:
                # Inverse of the neck/rim and lower glass, not a circle.
                mask = as_part(dict(layer, subs=[layer["subs"][1]]))
                p["clip"] = mask["d"]
        parts.append(p)
    box = subs_bbox([sub for p in parts for sub in parse_path(p["d"])])
    if name == "tastingStand":
        box = rect
    if cat == "code":
        box = [0, 0, 120, 120]
    return dict(category=cat, coverage=name, art=size, artRect=box, repo=rect,
                anchor=anchor, fit=fit, parts=parts)


def check_sources():
    root = Path(__file__).resolve().parents[2] / "App/Sources"
    src = (root / "Games/PotionLab/PotionModel.swift").read_text(encoding="utf8")
    for key, vals in dict(cauldronCenter=GEO["cauldron"][:2], creatureFeet=GEO["creature"][:2],
                          cushionCenter=GEO["cushion"], burnerCenter=GEO["burner"], dialCenter=GEO["dial"][:2],
                          valveCenter=GEO["valve"], basinRect=GEO["basin"], bottleFillCenter=GEO["fill"],
                          waterResetCenter=GEO["reset"]).items():
        line = re.search(rf"static let {key} = (.*)", src)[1]
        require(list(map(int, re.findall(r"\d+", line))) == vals, key+" drift")
    slots = src.split("let standSlots:", 1)[1].split("= [", 1)[1].split("]", 1)[0]
    require(list(map(int, re.findall(r"\d+", slots))) == GEO["slots"], "stand slots drift")
    pins = dict(zip("cauldronRadius neckHalfWidth rimY glassThickness".split(), GEO["cauldron"][2:]))
    pins.update(creatureScale=.34, tableY=620, dialRadius=28, standShelfTopY=446,
                standShelfBottomY=578, standBottleScale=.72, pitch=94, mouthY=-62, bottomY=58)
    for k, v in pins.items():
        require(f"let {k}: CGFloat = {v}\n" in src, k+" drift")
    chrome = (root / "Shared/GameChrome.swift").read_text(encoding="utf8")
    for k, v in zip(["width", "height", "dockY"], [1024, 834, 740]):
        require(f"let {k}: CGFloat = {v}" in chrome, k+" drift")
    for kind, group in dict(LabCreature="creatures", PIngredient="ingredients",
                            PBottleShape="bottles", PotionKind="finds").items():
        cases = re.search(rf"enum {kind}:[^{{]*{{((?:\s+case [\w, ]+)+)", src)[1]
        require(re.findall(r"\w+", cases.replace("case ", "")) == COVERAGE[group][:10], kind+" drift")


def validate(data, plates):
    for k, v in dict(schema=SCHEMA, coverage=COVERAGE, plates=PLATES, geometry=GEO, faces=FACES).items():
        require(data[k] == v, "wrong "+k)
    for plate in PLATES.values():
        with Image.open(plates / (plate+".png")) as im:
            require(im.size == (2048, 1668), plate)
            im.load()
    items = data["items"]
    require(set(items) == {c+"/"+n for c, names in COVERAGE.items() for n in names}, "wrong inventory")
    for key, item in items.items():
        cat, name = key.split("/")
        require(item["coverage"] == name and item["category"] == cat, key)
        require((item["repo"], item["fit"], item["anchor"]) == geometry(cat, name), key)
        require(len(item["art"]) == 2 and min(item["art"]) > 0 and len(item["artRect"]) == 4
                and min(item["artRect"][2:]) > 0 and item["parts"], key)
        parts = item["parts"]
        require([p["tintRole"] for p in parts if "tintRole" in p] == (["liquid"] if cat == "bottles" else []), key)
        if cat == "bottles":
            require(len(parts) == 2 and parts[0].get("tintRole") == "liquid" and parts[0].get("fill")
                    and parts[1].get("stroke") and parts[0]["d"] == parts[1]["d"], key+" glass")
        if name in ("burner", "cauldron"):
            layers = {"base", "flame"} if name == "burner" else {"back", "front"}
            require({p.get("piece") for p in parts} == layers, key+" layers")
        require(sum("clip" in p for p in parts) == (name == "cauldron"), key)
        for p in parts:
            require(p.get("fill") or p.get("stroke"), key)
            for k in ("fill", "stroke"):
                if k in p:
                    check_color(p[k])
            require(0 < p.get("opacity", 1) <= 1 and p.get("strokeWidth", 1) > 0, key)
            for d in [p["d"]] + ([p["clip"]] if "clip" in p else []):
                require(re.fullmatch(r"M[MCZ0-9., \-]+", d) and parse_path(d), key)
            bounds = subs_bbox(parse_path(p["d"]))
            require(len(p["bbox"]) == 4 and all(abs(a-b) < .1 for a, b in zip(bounds, p["bbox"])), key)
    print(f"PotionLab: {len(items)} items, {sum(len(i['parts']) for i in items.values())} parts, 2 plates")


def main():
    parser = argparse.ArgumentParser()
    commands = parser.add_subparsers(dest="cmd", required=True)
    build = commands.add_parser("build")
    for k in ("potionlab", "out-manifest", "out-plate-dir"):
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
        source = json.loads((args.potionlab / "manifest.json").read_text(encoding="utf8"))
        require(source["code_shapes"] == COVERAGE["code"], "staged code names")
        items = {c+"/"+n: make_item(args.potionlab, c, n) for c, names in COVERAGE.items() for n in names}
        expected = {k+".svg" for k in items if not k.startswith("code/")}
        require({r["svg"] for r in source["assets"]} == expected, "staged inventory")
        data = dict(schema=SCHEMA, plates=PLATES, geometry=GEO, coverage=COVERAGE, faces=FACES, items=items)
        args.out_plate_dir.mkdir(parents=True, exist_ok=True)
        for name in PLATES.values():
            shutil.copyfile(args.potionlab / "backdrop" / (name+".png"), args.out_plate_dir / (name+".png"))
        validate(data, args.out_plate_dir)
        args.out_manifest.parent.mkdir(parents=True, exist_ok=True)
        args.out_manifest.write_bytes((json.dumps(data, separators=(",", ":"))+"\n").encode())
    else:
        data = json.loads(args.manifest.read_text(encoding="utf8"))
        plates = args.plate_dir or args.manifest.parent
        validate(data, plates)
        if args.cmd == "sheet":
            from potionlab_flat_sheets import render
            render(data, plates, args.out_dir)


if __name__ == "__main__":
    main()
