"""Compile the approved Pizza traces. Geometry is pinned to PizzaSim, not the mockups."""
import argparse
import json
import math
from pathlib import Path
import re
import shutil
import xml.etree.ElementTree as ET

from PIL import Image
from dressup_flat import ellipse_subs, parse_path, subs_bbox
from petvet_flat import as_part, check_color
from spa_flat import load, rounded, transform, require

SCHEMA = "glimmie.storybook-pizza.v1"
PLATES = {"pizzeria-wall": "pizza-pizzeria-wall"}
COVERAGE = dict(
    toppings="pepperoni mushroom olive pepper pineapple basil tomato ham goguma cornCheese".split(),
    crusts="round heart star kitty".split(),
    tools="rollingPin sauceBrush cheeseShaker topping cutter".split(),
    props=["oven", "counter"], customers="bunny kitty bear puppy panda fox piggy frog".split(),
    finds="firstPizza doughTosser woodFiredChef cheesePull threeStarPizzaiolo masterChef".split(),
    extras="peel sauceBowl starCutter cornCheeseBowl flourSack".split(),
    code="doughBall cheesePile saucePool sparkle heartFX flame steam cheeseBubble flourPuff".split())
GEO = dict(design=[1024, 834], center=[430, 408], disc=[218, 18, 240, 96, 246],
           customer=[882, 214], mouth=[882, 242], card=[882, 424], actionButton=[882, 598],
           dock=[740], window=[190, 104, 304, 400, 440, .46], oven=[512, 600, .92, .5, 3.5],
           arch=[110, 914, 512, 430, 402], fire=[315, 300, 315, 338], tile=[300, 138, 162, 110])
POSES = dict(rollingPin=[0, 0, -.35, 1], sauceBrush=[0, 0, -.42, .78],
             cheeseShaker=[18, -54, -.36, .78], topping=[0, 0, 0, 1.18], cutter=[0, 0, -.35, .88])
FILLS = dict(rawDough="#F4EBD9", bakedDough="#F2A45A", rawRim="#FCE8D2", bakedRim="#D6833A",
             tomato="#E2857E", tomatoShade="#C2655E", garlicWhite="#FDF8EE", garlicWhiteShade="#F4EBD9",
             goguma="#F4CF65", gogumaShade="#D9AE3B", cheese="#F4CF65", cream="#FDF2CC", parsley="#8CB88E")
SIZES = dict(zip(COVERAGE["toppings"], [[46, 46], [48, 44], [24, 24], [46, 27], [30, 28],
                                        [44, 46], [42, 42], [34, 30], [42, 42], [41, 38]]))
SIZES.update(rollingPin=[232, 46], sauceBrush=[76, 236], cheeseShaker=[124, 80], cutter=[72, 230],
             starCutter=[72, 230], peel=[78, 52], sauceBowl=[60, 44], cornCheeseBowl=[124, 80],
             flourSack=[64, 64], doughBall=[212, 212], cheesePile=[124, 80], saucePool=[120, 120])
CATEGORIES = {key: cat for cat, ids in COVERAGE.items() for key in ids if cat != "customers" and key != "topping"}


def registration(key):
    cat = CATEGORIES[key]
    if cat == "props":
        return [0, 0, 1024, 834], "fill", [.5, .5]
    w, h = SIZES.get(key, [480, 480] if cat == "crusts" else [100, 100])
    # Long tools are registered at the pool/wheel, NOT half way along the shaft.
    tip = {"cutter": 36, "starCutter": 36, "sauceBrush": 34}.get(key, h/2)
    fit = "fill" if key in ("cheeseShaker", "cornCheeseBowl", "rollingPin") else "contain"
    return [-w/2, -tip, w, h], fit, [.5, tip/h]


def authored(root):
    layers = []
    for group in root[0]:
        if group.tag.endswith("clipPath") or group.get("id") == "part-face-cue":
            continue  # live dough path is the rim clip; no faces on food
        for el in group:
            tag = el.tag.split("}")[-1]
            if tag == "g":
                require(el.get("transform") == "rotate(-12)", "unknown transform")
                for child in el:
                    a = math.radians(-12)
                    c, s = math.cos(a), math.sin(a)
                    add_shape(layers, child, group, lambda x, y: (x*c-y*s, x*s+y*c))
            else:
                add_shape(layers, el, group)
    return layers


def add_shape(layers, el, group, fn=None):
    tag = el.tag.split("}")[-1]
    if tag == "path":
        # The four arcs are upper half ellipses with horizontal diameters.
        def arc(m):
            rx, ry, x, y = map(int, m.groups())
            require(rx == x, "unexpected arc")
            return " ".join("C" + " ".join(map(str, seg[1:]))
                            for seg in ellipse_subs(0, y, rx, ry)[0][1:3])
        subs = parse_path(re.sub(r"A(\d+) (\d+) 0 0 1 (\d+) (\d+)", arc, el.get("d")))
    elif tag == "rect":
        subs = rounded(el)
    else:
        require(tag in ("circle", "ellipse"), tag)
        subs = ellipse_subs(float(el.get("cx")), float(el.get("cy")),
                            float(el.get("rx") or el.get("r")), float(el.get("ry") or el.get("r")))
    layers.append(dict(group=group.get("id"), subs=transform(subs, fn) if fn else subs,
                       fill=el.get("fill"), stroke=el.get("stroke"), strokeWidth=float(el.get("stroke-width", 0)),
                       opacity=float(el.get("opacity", 1))))


def make_item(folder, key):
    cat = CATEGORIES[key]
    sub = {"crusts": "code", "extras": "tools"}.get(cat, cat)
    stem = "crust_"+key if cat == "crusts" else ("heart" if key == "heartFX" else key)
    path = folder / sub / (stem + ".svg")
    root = ET.parse(path).getroot()
    repo, fit, anchor = registration(key)
    if root.get("viewBox"):
        rect = list(map(int, root.get("viewBox").split()))
        layers = authored(root)
        size = rect[2:]
    else:
        size, layers = load(path)
        with Image.open(path.with_suffix(".png")) as source:
            require(list(source.size) == size, key)
            l, t, r, b = source.convert("RGBA").getchannel("A").getbbox()
            rect = [l, t, r-l, b-t]
        if cat == "props":
            rect = [0, 0, *size]
        if key in ("sauceBrush", "cutter", "starCutter"):
            # Register the traced head at the sim tip. Length comes from the
            # shaft only; stretching the whole trace would ovalise the wheel.
            ladle = key == "sauceBrush"
            cx, cy, rx, ry, end = (81, 81, 69, 69, 245) if ladle else (68, 67, 55, 54, 241)
            w, h = repo[2:]
            radius = -repo[1]

            def remap(x, y):
                dy = (y-cy)*radius/ry if y <= cy+ry else radius+(y-cy-ry)*(h-2*radius)/(end-cy-ry)
                return (x-cx)*w/(2*rx), dy
            for layer in layers:
                layer["subs"] = transform(layer["subs"], remap)
            rect = repo
    parts = []
    for layer in layers:
        p = as_part(layer)
        if cat == "crusts" and layer["group"] in ("part-dough", "part-rim"):
            p["tintRole"] = layer["group"][5:]
            if p["tintRole"] == "rim":
                p["clip"] = "disc"
        elif key in ("sauceBrush", "sauceBowl") and p.get("fill") == "#C2655E":
            p["tintRole"] = "sauce"
        elif key == "cheesePile" and p.get("fill") == "#F4CF65":
            p["tintRole"] = "cheese"
        parts.append(p)
    return dict(category=cat, coverage=cat != "extras", art=size, artRect=rect, repo=repo,
                fit=fit, anchor=anchor, parts=parts)


def profile(item):
    sub = parse_path(item["parts"][0]["d"])[0]
    samples = [seg[-2:] for seg in sub if seg[0] != "Z"]
    require(len(samples) == 96, "crust sample count")
    for i, (x, y) in enumerate(samples):
        a = i * math.tau / 96
        require(abs(x*math.sin(a)-y*math.cos(a)) < .08, "crust order")
    return [round(math.hypot(x, y)/218, 7) for x, y in samples]


def check_sources():
    base = Path(__file__).resolve().parents[2] / "App/Sources/Games/Pizza"
    sim = (base / "PizzaSim.swift").read_text(encoding="utf8")
    finds = (base / "PizzaFinds.swift").read_text(encoding="utf8")
    for name, ids in dict(CrustShape=COVERAGE["crusts"], ToppingKind=COVERAGE["toppings"],
                          SauceKind=["tomato", "garlicWhite", "goguma"], CheeseKind=["mozzarella", "cornCheese"],
                          PizzaStep=["dough", "prep", "bake", "slice"], PrepTab=["sauces", "cheeses", "toppings"]).items():
        require(re.search(rf"enum {name}:[^{{]*{{\s+case {', '.join(ids)}\s", sim), name)
    for src, enum, key in [(sim, "PizzaTool", "tools"), (finds, "PizzaFind", "finds")]:
        require(re.findall(r"\bcase (\w+)", src.split("enum "+enum+":")[1].split("\n\n")[0]) == COVERAGE[key], enum)
    for name, nums in dict(center=GEO["center"], customer=GEO["customer"], mouth=GEO["mouth"],
                           card=GEO["card"], actionButton=GEO["actionButton"], ovenCenter=GEO["oven"][:2]).items():
        require(f"let {name} = CGPoint(x: {nums[0]}, y: {nums[1]})" in sim, name)
    for key, value in zip("maxR rim half grid dockY designWidth designHeight ovenScale ovenSquash bakeTime n".split(),
                          GEO["disc"][:4]+GEO["dock"]+GEO["design"]+GEO["oven"][2:]+[96]):
        require(re.search(rf"static let {key}(: CGFloat|: Double)? = {value}\s", sim), key)
    require(("static let customers = " + json.dumps(COVERAGE["customers"])) in sim, "customer order")
    paint = (base / "PizzaPaint.swift").read_text(encoding="utf8")
    game = (base / "PizzaGame.swift").read_text(encoding="utf8")
    for marker in ["br: CGFloat = 246", "sillY: CGFloat = 304", "winW: CGFloat = 190",
                   "winTop: CGFloat = 104", "g.scaleBy(x: 0.46, y: 0.46)", "CGPoint(x: 315, y: 338)",
                   "CGPoint(x: 512, y: 430), radius: 402", "CGPoint(x: 315, y: 300)",
                   "lg.rotate(by: .radians(-0.42))", "lg.scaleBy(x: 0.78, y: 0.78)",
                   "cg.rotate(by: .radians(-0.35))", "cg.scaleBy(x: 0.88, y: 0.88)",
                   "tip.x + 18, y: tip.y - 54", "working ? -0.36", "g.scaleBy(x: 1.18, y: 1.18)"]:
        require(marker in paint, "PizzaPaint registration: " + marker)
    for marker in ["size.height) / 300", "g.translateBy(x: 138, y: 162)", "let R: CGFloat = 110"]:
        require(marker in game, "PizzaTileIcon: " + marker)


def validate(m, plates):
    require(m["schema"] == SCHEMA and m["id"] == "pizza" and m["plates"] == PLATES, "identity")
    require(m["geometry"] == GEO and m["poses"] == POSES and m["fills"] == FILLS, "state")
    require(m["coverage"] == COVERAGE and set(m["items"]) == set(CATEGORIES), "coverage")
    require(m["profiles"] == {k: profile(m["items"][k]) for k in COVERAGE["crusts"]}, "profiles")
    with Image.open(plates / "pizza-pizzeria-wall.png") as im:
        require(im.size == (2048, 1668), "plate")
        im.verify()
    for key, item in m["items"].items():
        require(item["category"] == CATEGORIES[key] and item["coverage"] == (CATEGORIES[key] != "extras"), key)
        require((item["repo"], item["fit"], item["anchor"]) == registration(key), key)
        require(len(item["art"]) == 2 and min(item["art"]) > 0 and len(item["artRect"]) == 4
                and min(item["artRect"][2:]) > 0 and item["parts"], key)
        roles = {p["tintRole"] for p in item["parts"] if "tintRole" in p}
        expected = {"dough", "rim"} if key in COVERAGE["crusts"] else {"sauce"} if key in (
            "sauceBrush", "sauceBowl") else {"cheese"} if key == "cheesePile" else set()
        require(roles == expected, key+" roles")
        for p in item["parts"]:
            require(p.get("stroke") or p.get("fill"), key)
            for color in ("stroke", "fill"):
                if color in p:
                    check_color(p[color])
            require(p.get("clip") == ("disc" if p.get("tintRole") == "rim" else None), key)
            require(0 < p.get("opacity", 1) <= 1 and p.get("strokeWidth", 1) > 0, key)
            require(re.fullmatch(r"M[MCZ0-9., \-]+", p["d"]), key)
            bounds = subs_bbox(parse_path(p["d"]))
            require(len(p["bbox"]) == 4 and all(abs(x-y) < .1 for x, y in zip(bounds, p["bbox"])), key)
    print(f"Pizza: {len(m['items'])} items, {sum(len(i['parts']) for i in m['items'].values())} parts, 1 plate")


def main():
    parser = argparse.ArgumentParser()
    commands = parser.add_subparsers(dest="cmd", required=True)
    build = commands.add_parser("build")
    for k in ("pizza", "out-manifest", "out-plate-dir"):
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
        stage = args.pizza
        source = json.loads((stage / "manifest.json").read_text(encoding="utf8"))
        require(source["coverage"]["queue_items"] == 36 and not source["coverage"]["remaining"], "coverage")
        require([a["id"] for a in source["crusts"]] == ["crust_"+k for k in COVERAGE["crusts"]], "crusts")
        require(source["finds"] == COVERAGE["finds"] and list(source["singles"]) == COVERAGE["props"], "props/finds")
        require(source["singles"]["oven"]["mouth_bbox"] == [166, 236, 858, 758], "oven opening")
        require(source["backdrop"]["composition"] == "backdrop/pizzeria-wall.png", "wrong wall")
        require({a["id"]: a["design_size_pt"] for a in source["assets"]} == SIZES, "staged sizes")
        require(source["customers"]["order"] == COVERAGE["customers"], "customers")
        require(list(source["tool_poses"]) == COVERAGE["tools"], "tools")
        for k, v in source["tool_poses"].items():
            require(k == "topping" or v["design"] == SIZES[k], k)
        geo = source["repo_geometry"]
        for key, pin in dict(design="design", customer="customer", mouth="mouth", card="card",
                             action_button="actionButton").items():
            require(geo[key] == GEO[pin], key)
        win, oven = geo["customer_window"], geo["oven"]
        require([win["w"], win["top"], win["sill"], *win["frame"], win["scale"]] == GEO["window"], "window")
        require(oven["arch_x"] + oven["arch_center"] + [oven["arch_r"]] == GEO["arch"], "arch")
        require(oven["fire"] + oven["logs"] == GEO["fire"], "fire")
        require([oven[k] for k in ("oven_scale", "oven_squash", "bake_time_s")] == GEO["oven"][2:], "oven")
        require([geo["dock_y"]] == GEO["dock"], "dock")
        require([geo[k] for k in ("maxR", "rim", "board_r")] == [218, 18, 246], "disc")
        require(geo["pizza_center"] == GEO["center"] and geo["oven"]["oven_center"] == GEO["oven"][:2], "center")
        items = {key: make_item(stage, key) for key in CATEGORIES}
        m = dict(schema=SCHEMA, id="pizza", plates=PLATES, geometry=GEO, coverage=COVERAGE, poses=POSES,
                 fills=FILLS, items=items, profiles={k: profile(items[k]) for k in COVERAGE["crusts"]})
        args.out_plate_dir.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(stage / "backdrop/pizzeria-wall.png", args.out_plate_dir / "pizza-pizzeria-wall.png")
        validate(m, args.out_plate_dir)
        args.out_manifest.parent.mkdir(parents=True, exist_ok=True)
        args.out_manifest.write_bytes((json.dumps(m, separators=(",", ":"))+"\n").encode())
    else:
        m = json.loads(args.manifest.read_text(encoding="utf8"))
        plates = args.plate_dir or args.manifest.parent
        validate(m, plates)
        if args.cmd == "sheet":
            from pizza_flat_sheets import render
            render(m, plates, args.out_dir)


if __name__ == "__main__":
    main()
