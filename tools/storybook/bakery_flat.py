#!/usr/bin/env python3
"""Build / validate / sheet-render the Sunlit Storybook Bakery flat manifest.

Production flow (Dec 11, 2026): the Bakery assets were generated as 11 local
Ideogram sprite pages + 12 singles (8 customers, oven/counter/window, awning
from the backdrop kit after 2 rejected generations), sliced and vtracer-traced
into per-item SVGs, plus authored code shapes (sprinkle bits, eyes/mouth/
cheeks) and an apricot backdrop plate. This tool converts that production
folder into ONE bundled manifest,
`App/Resources/Games/Storybook/storybook-bakery.json`
(schema `glimmie.storybook-bakery.v1`), plus the backdrop/awning raster PNGs
next to it (`bakery-backdrop.png`, `bakery-awning.png`).

Repo geometry (confirmed against App/Resources/Games/Bakery/bakery.json, which
the asset worker could not locate): every old sprite lives in its own native
coordinate space (toppings centered on 0,0 in a ~100pt box, customers in
400x440, treats on the 600x600 stage, oven 480x460, counter/awning 1200-wide
tiles, ingredients in a 160 box, bowl 400x300). Each flat item therefore
carries `repo: [x, y, w, h]` = the old sprite's exact union bbox in that
native space and a `fit` mode; the runtime maps the flat art into that rect,
so every existing call site (selection, drag, piping wedge clips, sauce
reveal, oven dial rotation anchor, order-card ticks) keeps its geometry.
Sprites whose old form is a layer rather than a whole object get explicit
rects/fits below (batter surface, bowl rim, dial face, oven glass, counter
tile, scoop speckles). Eyes/mouth key names are the repo's: eyes
open/blink/happy/star, mouth smile/open/chew; the production code shapes
(eyes_closed, mouth_o, cheeks) map onto blink/chew/extra, and eyes_star is
synthesized here as a code shape. Customers have baked faces, so each carries
face anchors (eye pair + mouth rect + cover/ink colors sampled from the
production PNG) and expression swaps cover the baked features first.

Tint: old shapes named their color role "c" (flavor/frosting/candy/liner);
flat parts that form the tintable body carry tintRole main/shade/light and
recolor with the exact RGB the call site passes, preserving flavor, frosting,
liner, sauce and candy identity. Natural toppings/props keep traced colors.
The production flavor-tint list did not match repo flavors (repo: vanilla,
chocolate, strawberry, blueberry, banana, mint chip, orange, grape,
bubblegum, red velvet, pistachio, cookies-and-cream + mango scoop), so the
manifest pins the repo BakeryPalette colors instead; Swift tests verify.

The Swift runtime is `App/Sources/Games/Bakery/BakeryFlat.swift`; when the
manifest or a plate PNG is missing/invalid every surface falls back to the
old vector art (and the staged customer atlas), so ids, gameplay, orders and
save keys (bakery.json save file) never change.

Usage:
  bakery_flat.py build --bakery DIR --repo-bakery-json FILE \
      --out-manifest FILE --out-plate-dir DIR
  bakery_flat.py validate MANIFEST [--plate-dir DIR]
  bakery_flat.py sheet MANIFEST --out-dir DIR [--plate-dir DIR]
"""
import argparse
import json
import math
import os
import shutil
import sys
import xml.etree.ElementTree as ET

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from dressup_flat import (  # noqa: E402
    parse_path, emit_path, subs_bbox, subs_area, ellipse_subs, hex_rgb, lum,
)

SCHEMA = "glimmie.storybook-bakery.v1"

# Repo BakeryPalette (BakeryModel.swift), pinned so tests can verify the
# flavor/frosting/liner/candy/sauce tint identity the runtime recolors with.
FLAVORS = ["#FFF0C8", "#9B6146", "#FFA8C0", "#9DB8F5", "#FFE27A", "#A8E8CF",
           "#FFB26B", "#CDB4FF", "#9FD8F7", "#E8607A", "#C8E09A", "#F3F0EC",
           "#FFC55C"]  # 12 flavors + mango (scoopFlavors)
FROSTINGS = ["#FFFFFF", "#FDF5E4", "#F6C6C1", "#E2857E", "#C9D0EE", "#8E9ED6",
             "#DCEEFB", "#74B3E0", "#8EC7BA", "#F4CF65", "#F3B397", "#8A5A44"]
LINERS = ["#F3B397", "#74B3E0", "#F4CF65", "#8EC7BA", "#8E9ED6", "#F2A45A",
          "#E2857E", "#4E8EC0", "#8CB88E", "#FDF8EE"]
CANDY = ["#E2857E", "#F6C6C1", "#C2655E", "#F2A45A", "#F4CF65", "#8EC7BA",
         "#8CB88E", "#74B3E0", "#4E8EC0", "#8E9ED6", "#6B7BB5", "#FDF8EE"]
SAUCES = ["#6B3A2E", "#C2655E", "#D98C3A", "#6B7BB5", "#FDF8EE", "#8CB88E"]
CUSTOMERS = ["bunny", "kitty", "bear", "puppy", "panda", "fox", "piggy", "frog"]

# Old bakery.json "tinted" list: toppings whose body recolors with candy pick.
TINTED_TOPPINGS = {"bow", "butterfly", "candle", "cream", "crown", "donut",
                   "flower", "gumdrop", "gummy", "heart", "lollipop",
                   "macaron", "marshmallow", "mochi", "pearl", "star"}

# Explicit rect/fit overrides where the old sprite is a layer/tile/needle,
# not the whole object the flat art depicts. Rects are native sprite coords.
# fit: fill | contain (center) | containBottom | containTop
RECT_OVERRIDES = {
    # batter surface ellipse in bowl coords; flat mound parts only (below)
    "batter": ([48, 52, 304, 100], "fill"),
    # dial needle rotates around (240,64); flat art is the static face under it
    "dial": ([203, 27, 74, 74], "contain"),
    # glass pane over the oven window; parts made translucent (below)
    "oven_glass": ([80, 170, 320, 200], "fill"),
    # 1200x260 repeating tile; flat display counter scale-to-fills the tile
    "counter": ([0, 0, 1200, 260], "fill"),
    "awning": ([-4, -3, 1208, 111], "fill"),  # raster plate, not an item
    # speckles overlay the scoop at the scoop's own rect
    "scoop_chips": ([-106, -92, 213, 139], "fill"),
    "scoop_bits": ([-106, -92, 213, 139], "fill"),
    "sauce": ([-98, -96, 196, 148], "containTop"),
    "bottle": (None, "containBottom"),
    "cone_waffle": (None, "containBottom"),
    "cone_sugar": (None, "containBottom"),
    "cone_choco": (None, "containBottom"),
    "cone_pinkdip": (None, "containBottom"),
    "cone_cup": (None, "containBottom"),
    "top_wafer": (None, "contain"),
    "top_mint": (None, "contain"),
    "top_horn": (None, "contain"),
    "lump_flour": (None, "contain"),
    "lump_sugar": (None, "contain"),
    "lump_egg": (None, "contain"),
    "lump_milk": (None, "contain"),
    "lump_butter": (None, "contain"),
}
CUSTOMER_RECT = [16, 0, 368, 440]  # Box.customer 400x440, bottom-center rest

# Parts dropped because the flat art depicts the whole object while the old
# sprite is only one layer of it (the rest is drawn by neighbouring sprites).
DROP_FILLS = {
    "counter": {"#DCF2EC"},  # display glass; wood front fills the tile
    "batter": {"#81C8FA", "#74B3E0"},        # its own bowl; bowl_back/front draw it
    "cupcake_top": {"#A97A52"},              # wrapper shade; liner draws it
    "scoop_chips": {"#F4EBD9", "#E6D7BC"},   # scoop base; scoop draws it
    "scoop_bits": {"#D4829C", "#AD6A7F", "#C2655E"},  # scoop base + shading
}
# Translucent overlays: the pan/heat must stay visible through the glass.
PART_OPACITY = {"oven_glass": 0.32}

# Tint families by sprite: fill -> role. Sprites not listed but with old "c"
# shapes (or in TINTED_TOPPINGS) get the generic dominant-family treatment.
TINT_FILLS = {
    "batter": {"#FFC8A9": "main", "#E1B788": "shade"},
    "bottle": {"#F2A45A": "main", "#BD885B": "shade"},
    "tub": {"#C76B88": "main", "#B2607A": "shade", "#F4EBD9": "light"},
    "shaker": {"#81C8FA": "main"},
    "pipingbag": {"#F4EBD9": "main", "#E6D7BC": "shade"},
    "sauce": {"#C2655E": "main"},
    "saucebottle": {"#D78F71": "main", "#B96D67": "shade", "#E2857E": "main"},
    "scoop": {"#F4EBD9": "main", "#E6D7BC": "shade"},
    "liner": {"#E2857E": "main", "#B96D67": "shade", "#D78F71": "light"},
    "cupcake_top": {"#D78F71": "main"},
    "cone_cup": {"#8E9ED6": "main", "#9FB0EF": "light"},
    "top_donut": {"#D97169": "main", "#C2655E": "shade"},
    "top_cream": {"#F4EBD9": "main", "#E6D7BC": "shade"},
    "bit_sprinkle": {"#E2857E": "main"},
    "bit_nonpareil": {"#74B3E0": "main", "#DCEEFB": "light"},
    "bit_confheart": {"#D4829C": "main"},
    "bit_confstar": {"#F4CF65": "main"},
    "bit_curl": {"#8CB88E": "main"},
}
# Whole-body tint: every non-highlight part recolors (cake coating, frosting).
TINT_ALL = {f"cake_body{i}" for i in range(3)} | {f"cake_frost{i}" for i in range(3)} | {
    f"frost_{s}{k}" for s in ("swirl", "cloud", "dome") for k in (1, 2, 3)}

# Mouth placement per customer in art fractions (cx, cy, w, h): just below the
# baked nose/muzzle, derived from the navy nose/mouth subpaths in each SVG.
MOUTH_FRAC = {
    "bear": (0.50, 0.385, 0.16, 0.07), "bunny": (0.50, 0.505, 0.15, 0.06),
    "fox": (0.50, 0.495, 0.15, 0.07), "frog": (0.50, 0.295, 0.16, 0.07),
    "kitty": (0.50, 0.435, 0.15, 0.07), "panda": (0.50, 0.345, 0.15, 0.06),
    "piggy": (0.50, 0.455, 0.16, 0.07), "puppy": (0.50, 0.465, 0.16, 0.07),
}
# Traced layer-order defects: inner disc painted under the outer disc.
# Scale the inner part about the art center and paint it on top.
PART_SCALE = {("top_kiwi", "#9CCE9F"): 0.90, ("top_orange", "#FCE8D2"): 0.92}


def load_svg(path):
    """Traced/code SVG -> (w, h, [{subs, fill, stroke, strokeWidth}]) paint order.

    Inherits group fills (vtracer), converts circle/ellipse/rect (with the
    sprinkle's rotate transform) to paths, keeps stroke-only code shapes.
    """
    tree = ET.parse(path)
    root = tree.getroot()
    vb = root.get("viewBox")
    if vb:
        _, _, w, h = [float(v) for v in vb.split()]
    else:
        w, h = float(root.get("width")), float(root.get("height"))
    shapes = []

    def walk(el, fill):
        fill = el.get("fill", fill)
        tag = el.tag.rsplit("}", 1)[-1]
        if tag == "path":
            shapes.append({"subs": parse_path(el.get("d")), "fill": fill,
                           "stroke": el.get("stroke"),
                           "strokeWidth": float(el.get("stroke-width") or 0) or None})
        elif tag in ("circle", "ellipse"):
            cx, cy = float(el.get("cx")), float(el.get("cy"))
            rx = float(el.get("rx") or el.get("r"))
            ry = float(el.get("ry") or el.get("r"))
            shapes.append({"subs": ellipse_subs(cx, cy, rx, ry), "fill": fill,
                           "stroke": el.get("stroke"),
                           "strokeWidth": float(el.get("stroke-width") or 0) or None})
        elif tag == "rect":
            x, y = float(el.get("x")), float(el.get("y"))
            rw, rh = float(el.get("width")), float(el.get("height"))
            pts = [(x, y), (x + rw, y), (x + rw, y + rh), (x, y + rh)]
            tr = el.get("transform") or ""
            if "rotate" in tr:
                import re
                m = re.search(r"rotate\(([-\d.]+) ([\d.]+) ([\d.]+)\)", tr)
                ang, cx, cy = float(m.group(1)), float(m.group(2)), float(m.group(3))
                a = math.radians(ang)
                pts = [(cx + (px - cx) * math.cos(a) - (py - cy) * math.sin(a),
                        cy + (px - cx) * math.sin(a) + (py - cy) * math.cos(a))
                       for px, py in pts]
            subs = [[("M",) + pts[0]] + [("L",) + p for p in pts[1:]] + [("Z",)]]
            shapes.append({"subs": subs, "fill": fill, "stroke": el.get("stroke"),
                           "strokeWidth": None})
        for child in el:
            walk(child, fill)

    walk(root, None)
    return w, h, shapes


def union_bbox(shapes_d):
    bs = [subs_bbox(parse_path(d)) for d in shapes_d]
    x = min(b[0] for b in bs)
    y = min(b[1] for b in bs)
    return [round(x, 1), round(y, 1),
            round(max(b[0] + b[2] for b in bs) - x, 1),
            round(max(b[1] + b[3] for b in bs) - y, 1)]


def generic_tints(item_id, parts):
    """Dominant fill family -> main/shade/light (dressup classify, simplified)."""
    by_fill = {}
    for p in parts:
        if p["fill"]:
            by_fill[p["fill"]] = by_fill.get(p["fill"], 0) + p["area"]
    if not by_fill:
        return
    main = max(by_fill, key=by_fill.get)
    for p in parts:
        if not p["fill"]:
            continue
        if item_id in TINT_ALL:
            if lum(p["fill"]) > 0.97:
                continue  # white highlight stays
            p["tintRole"] = "main" if p["fill"] == main else (
                "shade" if lum(p["fill"]) < lum(main) else "light")
        elif p["fill"] == main:
            p["tintRole"] = "main"
        elif abs(lum(p["fill"]) - lum(main)) > 0.03 and \
                _same_family(p["fill"], main):
            p["tintRole"] = "shade" if lum(p["fill"]) < lum(main) else "light"


def _same_family(a, b):
    import colorsys
    ha, sa, _ = colorsys.rgb_to_hsv(*hex_rgb(a))
    hb, sb, _ = colorsys.rgb_to_hsv(*hex_rgb(b))
    if sa < 0.14 or sb < 0.14:
        return sa < 0.14 and sb < 0.14
    d = abs(ha - hb) % 1.0
    return min(d, 1 - d) < 0.09


def star_subs(cx, cy, r):
    pts = []
    for i in range(10):
        rad = r if i % 2 == 0 else r * 0.45
        a = -math.pi / 2 + i * math.pi / 5
        pts.append((cx + rad * math.cos(a), cy + rad * math.sin(a)))
    return [[("M",) + pts[0]] + [("L",) + p for p in pts[1:]] + [("Z",)]]


def code_shape(item_id):
    """Synthesized repo expression shapes the production set lacks."""
    if item_id == "eyes_star":
        return 120, 120, [
            {"subs": star_subs(35, 60, 26), "fill": "#F4CF65", "stroke": None, "strokeWidth": None},
            {"subs": star_subs(85, 60, 26), "fill": "#F4CF65", "stroke": None, "strokeWidth": None},
        ]
    if item_id == "mouth_chew":
        return 120, 120, [
            {"subs": ellipse_subs(60, 62, 20, 15), "fill": "#C2655E", "stroke": None, "strokeWidth": None},
            {"subs": ellipse_subs(60, 70, 12, 7), "fill": "#E2857E", "stroke": None, "strokeWidth": None},
        ]
    raise KeyError(item_id)


def sample_cover(png_path, cx, cy, rx, ry):
    """Median opaque color on a ring around (cx, cy) in the production PNG."""
    from PIL import Image
    im = Image.open(png_path).convert("RGBA")
    px = im.load()
    vals = []
    for i in range(24):
        a = i * math.pi / 12
        x = int(cx + rx * 1.18 * math.cos(a))
        y = int(cy + ry * 1.18 * math.sin(a))
        if 0 <= x < im.width and 0 <= y < im.height:
            r, g, b, alpha = px[x, y]
            if alpha > 200:
                vals.append((r, g, b))
    if not vals:
        return "#FDF8EE"
    med = [sorted(v[i] for v in vals)[len(vals) // 2] for i in range(3)]
    return "#%02X%02X%02X" % tuple(med)


def face_anchors(name, w, h, shapes, png_path):
    """Eye-pair + mouth anchors in repo customer coords (400x440).

    Eyes are the symmetric navy subpath pair in the upper face; the flat art
    is contain-bottom fitted into CUSTOMER_RECT, so art coords map through
    that same transform. Cover color is sampled around the left eye; panda
    eyes sit in navy patches, so its cover is the patch and ink is cream.
    """
    subs = []
    for s in shapes:
        if s["fill"] and lum(s["fill"]) < 0.30:
            for sub in s["subs"]:
                b = subs_bbox([sub])
                if b[2] > 8 and b[3] > 8 and b[1] < h * 0.5:
                    subs.append(b)
    # symmetric pair: similar y/size, mirrored around center, widest apart
    best = None
    for a in subs:
        for b in subs:
            if a is b or a[0] >= b[0]:
                continue
            if abs(a[1] - b[1]) > h * 0.06 or abs(a[2] - b[2]) > w * 0.12:
                continue
            if min(a[2], b[2]) < w * 0.05 or min(a[3], b[3]) < h * 0.03:
                continue  # catchlight / nose, not an eye
            if (b[0] + b[2] - a[0]) > w * 0.68:
                continue  # ears, not the eye pair (panda)
            if not (h * 0.05 < a[1] < h * 0.45):
                continue
            if abs((a[0] + a[2] / 2) + (b[0] + b[2] / 2) - w) > w * 0.30:
                continue
            score = (b[0] - a[0]) - abs(a[1] - b[1]) * 4
            if best is None or score > best[0]:
                best = (score, a, b)
    if best is None:
        raise ValueError(f"cust_{name}: no symmetric eye pair in {subs}")
    _, ea, eb = best
    scale = min(CUSTOMER_RECT[2] / w, CUSTOMER_RECT[3] / h)
    tx = CUSTOMER_RECT[0] + (CUSTOMER_RECT[2] - w * scale) / 2
    ty = CUSTOMER_RECT[1] + CUSTOMER_RECT[3] - h * scale

    def map_rect(b):
        return [round(tx + b[0] * scale, 1), round(ty + b[1] * scale, 1),
                round(b[2] * scale, 1), round(b[3] * scale, 1)]

    eyes = [map_rect(ea), map_rect(eb)]
    mcx, mcy, mw, mh = MOUTH_FRAC[name]
    mouth = map_rect([mcx * w - mw * w / 2, mcy * h - mh * h / 2, mw * w, mh * h])
    if name == "panda":
        cover, ink = "#253447", "#FDF8EE"
    else:
        cover = sample_cover(png_path, ea[0] + ea[2] / 2, ea[1] + ea[3] / 2,
                             ea[2] / 2, ea[3] / 2)
        ink = "#2E4057"
    mouth_cover = sample_cover(png_path, mcx * w, mcy * h, mw * w / 2, mh * h / 2) \
        if name != "panda" else "#FDF8EE"
    return {"eyes": eyes, "mouth": mouth, "cover": cover, "ink": ink,
            "mouthCover": mouth_cover}


def build(bakery_dir, repo_json, out_manifest, out_plate_dir):
    with open(os.path.join(bakery_dir, "manifest.json")) as f:
        prod = json.load(f)
    with open(repo_json) as f:
        repo = json.load(f)
    repo_sprites = repo["sprites"]
    os.makedirs(out_plate_dir, exist_ok=True)
    os.makedirs(os.path.dirname(os.path.abspath(out_manifest)), exist_ok=True)

    # production asset id -> svg path (items/customers/props/code)
    svg_paths = {}
    for entry in prod["assets"]:
        svg_paths[entry["id"]] = os.path.join(bakery_dir, entry["svg"])
    for code_id in prod["code_shapes"]:
        svg_paths[code_id] = os.path.join(bakery_dir, "code", f"{code_id}.svg")
    # repo expression keys <- production code shapes
    svg_paths["eyes_blink"] = svg_paths["eyes_closed"]
    svg_paths["mouth_chew_src"] = svg_paths["mouth_o"]  # synthesized instead

    def old_c_tones(name):
        tones = set()
        for s in repo_sprites.get(name, []):
            for key in ("f", "s"):
                v = s.get(key)
                if v and not v.startswith("#"):
                    tones.add(v)
            for v in s.get("g") or []:
                if not v.startswith("#"):
                    tones.add(v)
        return tones

    items = {}
    # awning ships as a raster plate, not a traced item
    all_ids = [i for i in repo_sprites if i != "awning"] + ["cheeks", "eyes_closed", "mouth_o"] + \
        [a["id"] for a in prod["assets"] if a["id"].startswith("filler-")]
    for item_id in all_ids:
        coverage = item_id in repo_sprites
        if item_id in ("eyes_star", "mouth_chew"):
            w, h, shapes = code_shape(item_id)
            category = "expression"
        else:
            w, h, shapes = load_svg(svg_paths[item_id])
            category = next((a["category"] for a in prod["assets"]
                             if a["id"] == item_id), "code")
        drop = DROP_FILLS.get(item_id, set())
        parts = []
        for s in shapes:
            fill = s["fill"].upper() if s["fill"] and s["fill"] != "none" else None
            if fill in drop:
                continue
            bb = subs_bbox(s["subs"])
            if item_id == "counter" and bb[1] < 20 and bb[3] > h * 0.85:
                continue  # whole-object silhouette behind the glass
            if item_id == "cone_waffle" and bb[0] > w * 0.7:
                continue  # extra cone from the neighbouring sprite cell
            scale_part = PART_SCALE.get((item_id, fill))
            if scale_part:
                cx, cy = w / 2, h / 2
                def scaled(seg):
                    if seg[0] == "Z":
                        return seg
                    pts = []
                    for j in range(1, len(seg), 2):
                        pts.append(cx + (seg[j] - cx) * scale_part)
                        pts.append(cy + (seg[j + 1] - cy) * scale_part)
                    return (seg[0],) + tuple(pts)
                s = dict(s)
                s["subs"] = [[scaled(seg) for seg in sub] for sub in s["subs"]]
                s["_on_top"] = True
            part = {"d": emit_path(s["subs"]), "fill": fill,
                    "bbox": [round(v, 1) for v in subs_bbox(s["subs"])],
                    "area": subs_area(s["subs"])}
            if s["stroke"] and s["stroke"] != "none":
                part["stroke"] = s["stroke"].upper()
                part["strokeWidth"] = s["strokeWidth"] or 6
            if item_id in PART_OPACITY:
                part["opacity"] = PART_OPACITY[item_id]
            if s.get("_on_top"):
                part["_on_top"] = True
            parts.append(part)
        parts.sort(key=lambda p: bool(p.pop("_on_top", False)))
        if item_id == "cust_panda":
            # Trace painted the white head over navy ears/patches; restore
            # body -> white head/belly -> navy details paint order.
            def panda_key(part):
                if part["fill"] == "#253447" and part["bbox"][1] > 200:
                    return 0
                return 1 if part["fill"] == "#FFF6F3" else 2
            parts.sort(key=panda_key)
        if item_id == "counter":
            # Solid front behind the panel rects (gaps showed the floor).
            bs = [p["bbox"] for p in parts]
            ax, ay = min(b[0] for b in bs), min(b[1] for b in bs)
            aw = max(b[0] + b[2] for b in bs) - ax
            ah = max(b[1] + b[3] for b in bs) - ay
            backing = [[("M", ax, ay), ("L", ax + aw, ay),
                        ("L", ax + aw, ay + ah), ("L", ax, ay + ah), ("Z",)]]
            parts.insert(0, {"d": emit_path(backing), "fill": "#C98A64",
                             "bbox": [ax, ay, aw, ah], "area": 0})
        if not parts:
            raise ValueError(f"{item_id}: no parts after drops")
        # tint roles
        tintable = bool(old_c_tones(item_id)) or \
            item_id.removeprefix("top_") in TINTED_TOPPINGS or item_id in TINT_FILLS
        if item_id in TINT_FILLS:
            for p in parts:
                role = TINT_FILLS[item_id].get(p["fill"])
                if role:
                    p["tintRole"] = role
        elif tintable:
            generic_tints(item_id, parts)
        for p in parts:
            del p["area"]
        # repo rect + fit
        if item_id.startswith("cust_"):
            rect, fit = CUSTOMER_RECT, "containBottom"
        elif item_id in RECT_OVERRIDES:
            rect, fit = RECT_OVERRIDES[item_id]
            if rect is None:
                rect = union_bbox([s["d"] for s in repo_sprites[item_id]])
        elif coverage:
            rect, fit = union_bbox([s["d"] for s in repo_sprites[item_id]]), "fill"
        elif item_id.startswith("filler-"):
            rect, fit = [-50, -50, 100, 100], "contain"
        else:  # cheeks / eyes_closed / mouth_o extras
            rect, fit = [110, 172, 180, 67], "fill"
        if item_id.startswith("lump_"):
            rect = [rect[0], rect[1] - rect[3] * 0.6, rect[2], rect[3] * 2.2]
        # Source crop: kept parts' union (dropped layers leave empty art).
        # Customers keep full art (face anchors map through it); scoop
        # speckles keep full art (positions are relative to the scoop).
        if item_id.startswith("cust_") or item_id in (
                "scoop_bits", "scoop_chips", "cheeks") or \
                item_id.startswith(("eyes_", "mouth_")):
            art_rect = [0, 0, w, h]
        else:
            bs = [p["bbox"] for p in parts]
            ax, ay = min(b[0] for b in bs), min(b[1] for b in bs)
            art_rect = [round(ax - 2, 1), round(ay - 2, 1),
                        round(max(b[0] + b[2] for b in bs) - ax + 4, 1),
                        round(max(b[1] + b[3] for b in bs) - ay + 4, 1)]
        item = {"category": category, "coverage": coverage,
                "art": [w, h], "artRect": art_rect, "repo": rect, "fit": fit,
                "anchor": [0.5, 1.0], "parts": parts}
        if item_id.startswith("cust_"):
            name = item_id.removeprefix("cust_")
            item["face"] = face_anchors(
                name, w, h, shapes,
                os.path.join(bakery_dir, "customers", f"{item_id}.png"))
        items[item_id] = item

    # raster plates: backdrop + awning (never traced, per pipeline rules)
    shutil.copyfile(os.path.join(bakery_dir, "backdrop", "plate-bakery-apricot.png"),
                    os.path.join(out_plate_dir, "bakery-backdrop.png"))
    shutil.copyfile(os.path.join(bakery_dir, "props", "awning.png"),
                    os.path.join(out_plate_dir, "bakery-awning.png"))

    manifest = {
        "schema": SCHEMA, "id": "bakery",
        "customerRect": CUSTOMER_RECT,
        "meta": repo["meta"],
        "flavors": FLAVORS, "frostings": FROSTINGS, "liners": LINERS,
        "candy": CANDY, "sauces": SAUCES,
        "plates": {"backdrop": {"file": "bakery-backdrop.png",
                                "design": [1536, 1152]},
                   "awning": {"file": "bakery-awning.png",
                              "design": [1536, 441]}},
        "items": items,
    }
    errors = validate(manifest, plate_dir=out_plate_dir,
                      repo_ids=set(repo_sprites) - {"awning"})
    if errors:
        raise ValueError("built manifest invalid: " + "; ".join(errors))
    with open(out_manifest, "w") as f:
        json.dump(manifest, f, separators=(",", ":"), sort_keys=True)
        f.write("\n")
    coverage = sum(1 for i in items.values() if i["coverage"])
    print(f"items {len(items)} ({coverage} repo coverage + "
          f"{len(items) - coverage} extras), plates 2 -> {out_manifest}")
    return manifest


def validate(manifest, plate_dir=None, repo_ids=None):
    errors = []
    if manifest.get("schema") != SCHEMA:
        errors.append(f"schema {manifest.get('schema')}")
    items = manifest.get("items", {})
    coverage = {i for i, v in items.items() if v.get("coverage")}
    if repo_ids is not None and coverage != repo_ids:
        errors.append(f"coverage != repo sprites: "
                      f"{sorted(coverage ^ repo_ids)}")
    if len(coverage) != 111:  # 112 repo sprites minus raster awning
        errors.append(f"coverage items {len(coverage)} != 111")
    for name in CUSTOMERS:
        item = items.get(f"cust_{name}")
        if not item or not item.get("face"):
            errors.append(f"cust_{name}: missing face anchors")
    for key, count in (("flavors", 13), ("frostings", 12), ("liners", 10),
                       ("candy", 12), ("sauces", 6)):
        if len(manifest.get(key, [])) != count:
            errors.append(f"{key} {len(manifest.get(key, []))} != {count}")
    for item_id, item in items.items():
        if not item.get("parts"):
            errors.append(f"{item_id}: no parts")
        if item.get("anchor") != [0.5, 1.0]:
            errors.append(f"{item_id}: anchor {item.get('anchor')}")
        if item.get("fit") not in ("fill", "contain", "containBottom", "containTop"):
            errors.append(f"{item_id}: fit {item.get('fit')}")
        if len(item.get("repo", [])) != 4 or item["repo"][2] <= 0 or item["repo"][3] <= 0:
            errors.append(f"{item_id}: repo rect {item.get('repo')}")
        for p in item.get("parts", []):
            for key in ("fill", "stroke"):
                fill = p.get(key)
                if fill:
                    r, g, b = hex_rgb(fill)
                    if max(r, g, b) * 255 < 40:
                        errors.append(f"{item_id}: near-black {key} {fill}")
            try:
                parse_path(p["d"])
            except Exception as e:  # noqa: BLE001
                errors.append(f"{item_id}: unparseable path {e}")
    if plate_dir:
        for plate in manifest.get("plates", {}).values():
            path = os.path.join(plate_dir, plate["file"])
            if not os.path.isfile(path) or os.path.getsize(path) == 0:
                errors.append(f"missing plate {plate['file']}")
    return errors


# ---------------------------------------------------------------- sheets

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
        if len(pts) >= 2:
            polys.append(pts)
    return polys


def _rgb(hexcolor):
    r, g, b = hex_rgb(hexcolor)
    return (round(r * 255), round(g * 255), round(b * 255))


def _tint(role, base_hex):
    base = _rgb(base_hex)
    if role == "main":
        return base
    if role == "shade":
        return tuple(round(c * f) for c, f in zip(base, (0.91, 0.86, 0.80)))
    if role == "light":
        return tuple(round(c + (253 - c) * 0.48) for c in base)
    return base


def item_rect(item, rect):
    """Destination rect for flat art under the item's fit mode (like runtime)."""
    x, y, w, h = rect
    if item["fit"] == "fill":
        return rect
    aw, ah = item["artRect"][2], item["artRect"][3]
    s = min(w / aw, h / ah)
    dw, dh = aw * s, ah * s
    dx = x + (w - dw) / 2
    if item["fit"] == "containBottom":
        dy = y + h - dh
    elif item["fit"] == "containTop":
        dy = y
    else:
        dy = y + (h - dh) / 2
    return [dx, dy, dw, dh]


def draw_item(draw, item, rect, tint_hex=None, ink_hex=None):
    """Draw one manifest item into rect exactly like the Swift runtime."""
    dx, dy, dw, dh = item_rect(item, rect)
    sx, sy = dw / item["artRect"][2], dh / item["artRect"][3]
    dx -= item["artRect"][0] * sx
    dy -= item["artRect"][1] * sy
    for part in item["parts"]:
        alpha = round(255 * part.get("opacity", 1))
        polys = _flatten(parse_path(part["d"]), sx, sy, dx, dy)
        if part.get("fill"):
            rgb = _tint(part["tintRole"], tint_hex) \
                if tint_hex and part.get("tintRole") else _rgb(part["fill"])
            if ink_hex and lum(part["fill"]) < 0.3:
                rgb = _rgb(ink_hex)
            for poly in polys:
                if len(poly) >= 3:
                    draw.polygon(poly, fill=rgb + (alpha,))
        if part.get("stroke"):
            rgb = _rgb(ink_hex) if ink_hex else _rgb(part["stroke"])
            width = max(1, round((part.get("strokeWidth") or 6) * (sx + sy) / 2))
            for poly in polys:
                draw.line(poly, fill=rgb + (alpha,), width=width, joint="curve")


def draw_customer(draw, manifest, name, rect, eyes="open", mouth="smile"):
    item = manifest["items"][f"cust_{name}"]
    # map repo customer coords (400x440) into rect
    kx, ky = rect[2] / 400, rect[3] / 440

    def map_rect(r):
        return [rect[0] + r[0] * kx, rect[1] + r[1] * ky, r[2] * kx, r[3] * ky]

    draw_item(draw, item, map_rect(item["repo"]))
    face = item["face"]
    if eyes != "open":
        for eye in face["eyes"]:
            r = map_rect(eye)
            pad = r[2] * 0.06
            draw.ellipse([r[0] - pad, r[1] - pad, r[0] + r[2] + pad,
                          r[1] + r[3] + pad], fill=_rgb(face["cover"]) + (255,))
        pair_w = face["eyes"][1][0] + face["eyes"][1][2] - face["eyes"][0][0]
        pair_h = max(face["eyes"][0][3], face["eyes"][1][3]) * 1.6
        pair_cy = face["eyes"][0][1] + face["eyes"][0][3] / 2
        pair = [face["eyes"][0][0], pair_cy - pair_h / 2, pair_w, pair_h]
        draw_item(draw, manifest["items"][f"eyes_{eyes}"], map_rect(pair),
                  ink_hex=face["ink"])
    if mouth != "smile":
        r = map_rect(face["mouth"])
        draw.ellipse([r[0], r[1], r[0] + r[2], r[1] + r[3]],
                     fill=_rgb(face["mouthCover"]) + (255,))
        mr = [r[0] - r[2] * 0.15, r[1] - r[3] * 0.35, r[2] * 1.3, r[3] * 1.7]
        draw_item(draw, manifest["items"][f"mouth_{mouth}"], mr,
                  ink_hex=face["ink"])


def sheet(manifest, out_dir, plate_dir):
    from PIL import Image, ImageDraw
    os.makedirs(out_dir, exist_ok=True)
    cream = (253, 248, 238, 255)
    ink = (46, 64, 87, 255)
    items = manifest["items"]

    # 1. Every coverage item at its repo rect (scaled to cell), tinted where
    #    the game tints it; repo rect outlined.
    coverage = sorted(i for i, v in items.items() if v["coverage"])
    extras = sorted(i for i, v in items.items() if not v["coverage"])
    cols, cell_w, cell_h = 8, 200, 215
    rows = math.ceil((len(coverage) + len(extras)) / cols)
    img = Image.new("RGBA", (cols * cell_w, rows * cell_h + 30), cream)
    d = ImageDraw.Draw(img, "RGBA")
    d.text((10, 8), "Bakery flat items in exact repo rects (outline), "
           "tinted sprites shown in a game color", fill=ink)
    tint_demo = {}
    for i, hexcolor in enumerate(FLAVORS):
        tint_demo.setdefault("flavor", hexcolor)
    for n, item_id in enumerate(coverage + extras):
        item = items[item_id]
        cx, cy = (n % cols) * cell_w, 30 + (n // cols) * cell_h
        repo = item["repo"]
        scale = min((cell_w - 24) / repo[2], (cell_h - 52) / repo[3])
        w, h = repo[2] * scale, repo[3] * scale
        rect = [cx + (cell_w - w) / 2, cy + cell_h - 38 - h, w, h]
        d.rectangle([rect[0], rect[1], rect[0] + w, rect[1] + h],
                    outline=(201, 164, 122, 170))
        tint = None
        if any(p.get("tintRole") for p in item["parts"]):
            tint = "#E2857E" if item_id.startswith(("top_", "bit_")) else \
                "#FFA8C0" if "frost" in item_id or item_id == "pipingbag" else \
                "#9B6146" if item_id.startswith("cake_body") else "#74B3E0"
        if item_id.startswith("cust_"):
            draw_customer(d, manifest, item_id[5:],
                          [rect[0] - 16 * scale, rect[1], 400 * scale, 440 * scale])
        else:
            draw_item(d, item, rect, tint_hex=tint)
        d.text((cx + 8, cy + cell_h - 30),
               f"{item_id} {repo[2]:.0f}x{repo[3]:.0f} {item['fit']}", fill=ink)
    img.convert("RGB").save(os.path.join(out_dir, "bakery-flat-items.png"))

    # 2. Customers: every expression state.
    states = [("open", "smile"), ("blink", "smile"), ("happy", "open"),
              ("star", "open"), ("happy", "chew")]
    img = Image.new("RGBA", (len(states) * 210, len(CUSTOMERS) * 245 + 30), cream)
    d = ImageDraw.Draw(img, "RGBA")
    d.text((10, 8), "Bakery flat customers: expression swaps over baked faces",
           fill=ink)
    for row, name in enumerate(CUSTOMERS):
        for col, (eyes, mouth) in enumerate(states):
            x, y = col * 210 + 5, 30 + row * 245
            draw_customer(d, manifest, name, [x, y, 200, 220],
                          eyes=eyes, mouth=mouth)
            d.text((x + 4, y + 222), f"{name} {eyes}/{mouth}", fill=ink)
    img.convert("RGB").save(os.path.join(out_dir, "bakery-flat-customers.png"))

    # 3. Scene proof: backdrop plate + awning tiles + window + counter +
    #    customer + treat stack, in game paint order (1024x834 design).
    plate = Image.open(os.path.join(plate_dir, "bakery-backdrop.png")).convert("RGBA")
    awning = Image.open(os.path.join(plate_dir, "bakery-awning.png")).convert("RGBA")
    img = plate.resize((1024, 834))
    tile_w = 512
    tile = awning.resize((tile_w, round(tile_w * 441 / 1536)))
    img.alpha_composite(tile, (0, 0))
    img.alpha_composite(tile, (512, 0))
    d = ImageDraw.Draw(img, "RGBA")
    draw_item(d, items["window"], [800, 150, 256, 208])
    draw_customer(d, manifest, "bunny", [270, 170, 400, 440],
                  eyes="happy", mouth="open")
    draw_item(d, items["oven"], [30, 330, 330, 315])
    overlay = Image.new("RGBA", img.size, (0, 0, 0, 0))
    od = ImageDraw.Draw(overlay, "RGBA")
    draw_item(od, items["oven_glass"], [85, 446, 220, 137])
    img.alpha_composite(overlay)
    d = ImageDraw.Draw(img, "RGBA")
    draw_item(d, items["dial"], [170, 348, 51, 51])
    draw_item(d, items["counter"], [-88, 574, 1200, 260])
    draw_item(d, items["counter"], [1112 - 1200, 574, 1200, 260])
    # treat stack on the counter (stage coords -> scene, scale 0.55)
    def stage(item_id, tint=None):
        repo = items[item_id]["repo"]
        rect = [470 + (repo[0] - 300) * 0.55, 520 + (repo[1] - 300) * 0.55,
                repo[2] * 0.55, repo[3] * 0.55]
        draw_item(d, items[item_id], rect, tint_hex=tint)
    stage("plate")
    stage("cake_body0", "#FFF0C8")
    stage("cake_frost0", "#E2857E")
    draw_item(d, items["top_strawberry"], [470 - 30, 520 - 128, 60, 60])
    d.text((10, 812), "scene proof: backdrop + awning + window + counter + "
           "customer + cake + oven/glass/dial", fill=ink)
    img.convert("RGB").save(os.path.join(out_dir, "bakery-flat-scene.png"))

    # 4. Tint proof: flavors on bottle/scoop, frostings, liners, candy bits.
    img = Image.new("RGBA", (13 * 110, 4 * 150 + 30), cream)
    d = ImageDraw.Draw(img, "RGBA")
    d.text((10, 8), "Bakery flat tint identity: flavors / frostings / liners / candy",
           fill=ink)
    for i, hexcolor in enumerate(FLAVORS):
        draw_item(d, items["bottle"], [i * 110 + 15, 35, 80, 110], tint_hex=hexcolor)
        draw_item(d, items["scoop"], [i * 110 + 15, 35 + 150, 80, 110], tint_hex=hexcolor)
    for i, hexcolor in enumerate(FROSTINGS):
        draw_item(d, items["frost_swirl3"], [i * 110 + 15, 35 + 300, 80, 110],
                  tint_hex=hexcolor)
    for i, hexcolor in enumerate(LINERS):
        draw_item(d, items["liner"], [i * 110 + 5, 35 + 450, 100, 60],
                  tint_hex=hexcolor)
    for i, hexcolor in enumerate(CANDY):
        draw_item(d, items["bit_sprinkle"], [i * 110 + 65, 35 + 450, 40, 40],
                  tint_hex=hexcolor)
    img.convert("RGB").save(os.path.join(out_dir, "bakery-flat-tints.png"))
    print(f"sheets -> {out_dir}")


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    sub = ap.add_subparsers(dest="cmd", required=True)
    b = sub.add_parser("build")
    b.add_argument("--bakery", required=True)
    b.add_argument("--repo-bakery-json", required=True)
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
        build(args.bakery, args.repo_bakery_json, args.out_manifest,
              args.out_plate_dir)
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
