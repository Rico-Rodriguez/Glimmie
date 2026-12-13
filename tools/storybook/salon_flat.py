#!/usr/bin/env python3
"""Bundle the staged Salon SVG layers in source order; never retrace a sprite."""
import argparse
import json
import re
import shutil
from pathlib import Path
from xml.etree import ElementTree as ET

from PIL import Image

from bakery_flat import load_svg, union_bbox
from dressup_flat import ellipse_subs, parse_path, transform_subs
from petvet_flat import as_part

ROOT = Path(__file__).resolve().parents[2]
SCHEMA = "glimmie.storybook-salon.v1"
PLATE = "storybook-salon-berry.png"
PLATES = {"berry": {"file": PLATE, "design": [1536, 1152]}}
DYES = ("#D4829C #F6DEE6 #E2857E #F2A45A #F4CF65 #8CB88E #8EC7BA "
        "#74B3E0 #DCEEFB #8E9ED6 #E3E8F8 #2E4057 #F4EBD9 #C9A47A").split()
TIPS = dict(comb=[42,28], shampoo=[21,22], shower=[40,58], towel=[50,54], dryer=[8,36],
            straightener=[50,22], curler=[36,36], scissors=[50,20], dye=[42,18],
            glitter=[50,22], grow=[50,18], clips=[50,50])
CLIPS = "bow flower star heart butterfly pearl daisy ribbon daenggi royalDaenggi pastelBow heartJewel leaf twig".split()
FINDS = "firstCut rainbowStylist bubbleWash updoArtist sparkleCrown salonStar".split()
COVERAGE = dict(client=["client-hero"],
                room="wallpaper wainscot floor pendant vanity-mirror counter-ledge bottles-left bottles-right".split(),
                chair=["chair-back", "chair-front", "chair-base"],
                tools=["tool-" + name for name in TIPS],
                clips=["clip-" + name for name in CLIPS + ["scrunchie"]],
                capeHair=["cape", "hair-texture"], finds=["find-" + name for name in FINDS])
GEOMETRY = dict(stage=[600,834,1.02,298,487], head=[300,287,142,137], body=[752,720,70],
                hairline=[128,232,70,3], capeTop=[436,34,100,0.6,2.4], tile=[96,96,408,440], held=[1.3,1.15])
# Room rects are relative to the vanity center and shelf Y, except the
# mirror, pendant (fixed top) and nominal tile sizes. Width follows viewport.
RECTS = {
        "chair-front": [115,408,370,306], "chair-back": [115,426,370,288],
        "chair-base": [212,698,176,66], "cape": [98,426,404,294],
        "tool-comb": [9,8,79,86], "tool-shampoo": [17,13,57,82], "tool-shower": [10,14,83,86],
        "tool-towel": [10,28,80,57], "tool-dryer": [3,16,89,82], "tool-star-dryer": [0,16,89,82],
        "tool-curler": [9,9,90,90], "tool-straightener": [29,2,42,98],
        "tool-glitter": [26,6,48,88], "tool-grow": [19,7,62,89], "tool-dye": [24,8,64,90],
        "tool-scissor-half": [-5,-49,39,91],
        "clip-bow": [-28,-18,56,36], "clip-flower": [-22,-22,44,44], "clip-daisy": [-22,-22,44,44],
        "clip-star": [-20,-19,40,39], "clip-heart": [-20,-19,40,39],
        "clip-butterfly": [-26,-23,52,46], "clip-pearl": [-21,-8,42,18],
        "clip-ribbon": [-32,-21,64,59], "clip-daenggi": [-18,-14,36,42],
        "clip-royalDaenggi": [-23,-19,46,62], "clip-pastelBow": [-26,-18,52,43],
        "clip-heartJewel": [-26,-17,52,39], "clip-leaf": [-17,-10,34,20],
        "clip-twig": [-21,-14,42,22], "clip-scrunchie": [-24,-17,48,34],
    "tool-scissors": [0,0,100,100], "tool-clips": [0,0,100,100],
    "wainscot": [0,0,112,166], "floor": [0,0,176,105.6], "pendant": [-38,65,76,44],
    "vanity-mirror": [-194,82,388,506.3], "counter-ledge": [0,0,1024,30],
    "bottles-left": [-242,-65,106,65], "bottles-right": [148,-69,110,69],
    **{"find-" + name: [-50,-50,100,100] for name in FINDS},
}
# Art-only registrations. Preserve tip, finger lift, 100-box and drag scale.
# Half trace has a left ring and a remnant at right; mirror it, then trim
# the remnant at the source edge. Its hinge (18,118) maps to local (0,0).
PLACEMENT = {
    "tool-scissor-half": [-5,-45.5,33,91], "cape": [132,426,336,294],
    "tool-curler": [25,9,22,90], "tool-comb": [3,1,79,79],
    "tool-glitter": [17,11,66,63], "tool-dye": [24,8,45,90],
    "tool-shampoo": [12,14,53,83], "tool-shower": [19,15,80,70],
    "tool-star-dryer": [2,11,82,82], "tool-dryer": [3,12,88,85],
}
TINT = {
    "cape": ("#74B3E0", "#5E94BE"), "clip-scrunchie": ("#D4829C", "#914E64"),
    "clip-ribbon": ("#D4829C", "#AD6A7F"), "clip-daenggi": ("#D4829C", "#AD6A7F"),
    "clip-pastelBow": ("#E6D7BC", "#CCB4B1"), "clip-heartJewel": ("#C76B88", "#914E64"),
    "clip-star": ("#FFE771",), "clip-bow": ("#B96D67",), "clip-heart": ("#B96D67",),
    "clip-flower": ("#E1B788",), "clip-butterfly": ("#81C8FA",),
}
EXTRAS = {"tool-star-dryer", "tool-scissor-half"}


def check_repo():
    salon = ROOT / "App/Sources/Games/Salon"
    art = (salon / "SalonArt.swift").read_text(encoding="utf-8")
    tips = {name: [int(x), int(y)] for name, x, y in re.findall(
        r"case \.(\w+): return CGPoint\(x: (\d+), y: (\d+)\)", art)}
    if tips != TIPS or list(tips) != list(TIPS):
        raise ValueError("SalonTool.tip changed; update registrations")
    hair = (salon / "SalonHair.swift").read_text(encoding="utf-8")
    world = (salon / "SalonWorld.swift").read_text(encoding="utf-8")
    for source, pins in [(hair, {"rx":142, "ry":137, "floorY":752, "capeBottom":720, "bodyDepth":70}),
                         (world, {"k":1.02, "headY":298, "defaultCenterX":487})]:
        for key, value in pins.items():
            if not re.search(r"static let " + key + r": CGFloat = " + re.escape(str(value)) + r"\s", source):
                raise ValueError("Salon geometry changed: " + key)
    if "static let center = HairV(300, 287)" not in hair:
        raise ValueError("head center changed")
    clip = hair.split("struct HairClip:", 1)[1].split("var kind:", 1)[0]
    if re.findall(r"\b(?:%s)\b" % "|".join(CLIPS), clip) != CLIPS:
        raise ValueError("HairClip.Kind changed")


def authored(path):
    """Only the cape and badges are code shapes. Keep opacity and rounded ends."""
    root = ET.parse(path).getroot()
    shapes = []
    for e in root.iter():
        tag = e.tag.rsplit("}", 1)[-1]
        attr = lambda key: float(e.get(key))
        if tag in ("svg", "g"):
            continue
        if tag == "path":
            d = e.get("d")
            if "A" in d:
                # The rainbow bands are paired half-circles on y=28.
                radii = re.findall(r"A(\d+),\d+ 0 0 [01]", d)
                if len(radii) != 2:
                    raise ValueError(d)
                r, s = map(int, radii)
                k, l = r * .55228475, s * .55228475
                d = (f"M{-r} 28 C{-r} {28-k} {-k} {28-r} 0 {28-r} C{k} {28-r} {r} {28-k} {r} 28 "
                     f"L{s} 28 C{s} {28-l} {l} {28-s} 0 {28-s} C{-l} {28-s} {-s} {28-l} {-s} 28 Z")
            subs = parse_path(d)
        elif tag in ("ellipse", "circle"):
            subs = ellipse_subs(attr("cx"), attr("cy"), attr("rx" if tag == "ellipse" else "r"),
                                attr("ry" if tag == "ellipse" else "r"))
        elif tag == "rect":
            x, y, w, h, r = map(attr, ("x","y","width","height","rx"))
            if 2*r != h:
                raise ValueError("unexpected collar radius")
            a, b, k = x + r, x + w - r, r * .55228475
            subs = parse_path(f"M{a} {y} L{b} {y} C{b+k} {y} {b+r} {y+r-k} {b+r} {y+r} "
                              f"C{b+r} {y+r+k} {b+k} {y+h} {b} {y+h} L{a} {y+h} "
                              f"C{a-k} {y+h} {x} {y+r+k} {x} {y+r} C{x} {y+r-k} {a-k} {y} {a} {y} Z")
        else:
            raise ValueError("unexpected shape " + tag)
        shapes.append(dict(subs=subs, fill=e.get("fill"), stroke=e.get("stroke"),
                           strokeWidth=float(e.get("stroke-width", "0")), opacity=float(e.get("opacity", "1"))))
    return (*map(float, root.get("viewBox").split()[2:]), shapes)


def fit_for(name):
    stretch = ("cape", "clip-pearl", "tool-scissor-half", "counter-ledge",
               "wainscot", "floor", "bottles-left", "bottles-right", "vanity-mirror")
    return "fill" if name.startswith("chair-") or name in stretch else "contain"


def convert(folder, entry):
    name = entry["id"]
    path = folder / entry["svg"]
    loader = authored if name.startswith("find-") or name == "cape" else load_svg
    w, h, shapes = loader(path)
    if name == "tool-scissor-half":
        for shape in shapes:
            shape["subs"] = transform_subs(shape["subs"], 1, 0, 0, mirror_cx=w / 2)
    parts = [as_part(shape) for shape in shapes]
    for part in parts:
        fill = part.get("fill")
        if fill in TINT.get(name, ()):
            part["tintRole"] = ("primary", "shade")[TINT[name].index(fill)]
        if name == "tool-dye" and fill == "#D4829C":
            part["tintRole"] = "bristles"
        if name == "tool-scissor-half":
            part["clip"] = "M7 0 C7 0 94 0 94 0 C94 0 94 235 94 235 C94 235 22 235 22 235 C22 235 18 129 18 129 C18 129 7 119 7 119 Z"
    crop = union_bbox([p["d"] for p in parts])
    if name.startswith("find-"):
        crop = [-50,-50,100,100]
    if name == "tool-scissor-half":
        crop = [7,14,75,208]
    item = dict(category=path.parent.name, coverage=name not in EXTRAS, art=[w,h], artRect=crop,
                repo=RECTS[name], fit=fit_for(name), anchor=[.5,1], parts=parts)
    if name in PLACEMENT:
        item["placement"] = PLACEMENT[name]
    return item


def validate(m, folder):
    check_repo()
    for key, expected in dict(schema=SCHEMA, id="salon", geometry=GEOMETRY, coverage=COVERAGE,
                              tips=TIPS, plates=PLATES, dyes=DYES).items():
        if m.get(key) != expected:
            raise ValueError("invalid " + key)
    with Image.open(folder / PLATE) as image:
        image.load()
        if image.size != (1536,1152):
            raise ValueError("berry plate size")
    if m["items"].keys() != RECTS.keys():
        raise ValueError("incomplete item set")
    count = 0
    for name, item in m["items"].items():
        if (not item["parts"] or item["repo"] != RECTS[name] or item["anchor"] != [.5,1]
                or item["coverage"] != (name not in EXTRAS) or item.get("placement") != PLACEMENT.get(name)
                or item["fit"] != fit_for(name)
                or len(item["artRect"]) != 4 or min(item["artRect"][2:]) <= 0):
            raise ValueError("invalid geometry " + name)
        roles = {p["tintRole"] for p in item["parts"] if "tintRole" in p}
        expected = set(("primary","shade")[:len(TINT.get(name, ()))])
        if roles != ({"bristles"} if name == "tool-dye" else expected):
            raise ValueError("incorrect tint " + name)
        for p in item["parts"]:
            count += 1
            if (name == "tool-scissor-half") != ("clip" in p):
                raise ValueError("clip " + name)
            if not (p.get("fill") or p.get("stroke")) or not 0 < p.get("opacity", 1) <= 1:
                raise ValueError("paint " + name)
            for key in ("d", "clip") if "clip" in p else ("d",):
                if re.search(r"[^MCZ0-9.,\s-]", p[key]) or not parse_path(p[key]):
                    raise ValueError("invalid path " + name)
            for color in (p.get("fill"), p.get("stroke")):
                if color and (not re.fullmatch("#[A-F0-9]{6}",color) or max(bytes.fromhex(color[1:])) < 40):
                    raise ValueError("invalid color " + name)
    print(f"Salon validated: {len(m['items'])} items / {count} parts / 1 plate, 47 coverage roles")


def main():
    ap = argparse.ArgumentParser()
    subs = ap.add_subparsers(dest="action", required=True)
    b = subs.add_parser("build")
    for arg in ("salon", "out-manifest", "out-plate-dir"):
        b.add_argument("--" + arg, type=Path, required=True)
    for command in ("validate", "sheet"):
        sub = subs.add_parser(command)
        sub.add_argument("manifest", type=Path)
        if command == "sheet":
            sub.add_argument("--out-dir", type=Path, required=True)
            sub.add_argument("--runtime-dir", type=Path, help="XCTest attachment export or named Salon PNGs")
    args = ap.parse_args()
    if args.action == "build":
        stage = json.loads((args.salon / "manifest.json").read_text(encoding="utf-8"))
        if (stage["tool_tip_anchors_100box"] != TIPS or stage["dye_palette_sunlit"] != DYES
                or len(stage["assets"]) != 86):
            raise ValueError("staged tips, dyes or inventory changed")
        items = {a["id"]: convert(args.salon, a) for a in stage["assets"] if a["id"] in RECTS}
        manifest = dict(id="salon", schema=SCHEMA, items=items, plates=PLATES, coverage=COVERAGE,
                        dyes=DYES, geometry=GEOMETRY, tips=TIPS)
        args.out_plate_dir.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(args.salon / "backdrop/plate-salon-berry.png", args.out_plate_dir / PLATE)
        validate(manifest, args.out_plate_dir)
        args.out_manifest.parent.mkdir(parents=True, exist_ok=True)
        args.out_manifest.write_bytes((json.dumps(manifest, separators=(",",":"), sort_keys=True) + "\n").encode())
    else:
        manifest = json.loads(args.manifest.read_text(encoding="utf-8"))
        validate(manifest, args.manifest.parent)
        if args.action == "sheet":
            from salon_flat_sheets import sheet
            sheet(manifest, args.out_dir, args.manifest.parent, args.runtime_dir)


if __name__ == "__main__":
    main()
