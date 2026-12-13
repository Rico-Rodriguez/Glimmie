"""Flat Spa registration studies. Simulator tests supply the final captures."""
from pathlib import Path
import json
import math

from PIL import Image, ImageDraw, ImageOps
from petvet_flat import draw_item
from dressup_flat import parse_path, emit_path

WASH = "#DCEEFB"
SKY = "#74B3E0"
PAPER = "#FDF8EE"
NAVY = "#2E4057"


def render(data, plates, out):
    items = data["items"]
    out.mkdir(parents=True, exist_ok=True)
    backdrop = ImageOps.mirror(Image.open(plates / "spa-sky.png").convert("RGB"))
    scale = 173/197
    room = backdrop.resize((round(1536*scale), round(1152*scale)), Image.Resampling.LANCZOS)
    left, top = (room.width-1024)//2, room.height-834
    room = room.crop((left, top, left+1024, top+834))
    art = Path(__file__).resolve().parents[2] / "App/Resources/Games/DressUp/dressup.json"
    doll = json.loads(art.read_text(encoding="utf8"))["items"]

    def paint(im, name, rect=None, tint=None, keep=None):
        a = items[name]
        parts = [p if not (tint and p.get("tintRole")) else dict(p, fill=tint)
                 for p in a["parts"] if not keep or keep(p)]
        draw_item(ImageDraw.Draw(im, "RGBA"), dict(a, parts=parts), rect or a["repo"])

    def sprite(im, name, cx, cy, size, tint=None):
        paint(im, name, (cx-size/2, cy-size/2, size, size), tint)

    def girl(im, expr, mask=None, half=False, sheep=False, cucumbers=False, foam=False):
        target = [48, 75.4, 468, 702]
        before = im.copy()
        layers = []
        for name in ["body", "face_round", "under", "hb_bob", "hf_classic", "n_button", "b_soft", "br_soft"]:
            for layer in doll[name]["layers"]:
                if (name == "hb_bob" and layer["z"] > 40) or (name == "br_soft" and expr == "surprised"):
                    continue
                layers.append((layer["z"], name, layer))
        def draw_layer(name, layer):
            base = {"face_round": "#F8BDA4", "n_button": "#DF8068", "b_soft": "#F48274"}.get(name, "#78523F")
            colors = {"skin": "#F9CCAB", "skin.o": "#D78F71", "skin.s": "#EDAA84",
                      "c": base, "c.s": "#654636", "c.d": "#5B534C", "a": "#DF8068"}
            parts = []
            for s in layer["shapes"]:
                p = dict(d=emit_path(parse_path(s["d"])), opacity=s.get("o", 1))
                for src, dst in [("f", "fill"), ("s", "stroke")]:
                    if src in s:
                        p[dst] = colors.get(s[src], s[src])
                p["strokeWidth"] = s.get("w", 1)
                parts.append(p)
            draw_item(ImageDraw.Draw(im, "RGBA"), dict(parts=parts, artRect=[0, 0, 600, 900], fit="fill"), target)
        for z, name, layer in sorted(layers):
            if z < 40:
                draw_layer(name, layer)
        if mask:
            m = Image.new("L", im.size)
            clip = ImageDraw.Draw(m)
            clip.ellipse((172, 228, 392, 403), 255)
            for x in (233.64, 330.36):
                clip.ellipse((x-35, 300, x+35, 359), 0)
            clip.ellipse((254, 360, 310, 396), 0)
            if half:
                clip.rectangle((282, 210, 400, 410), 0)
            layer = im.copy()
            r = (171.24, 228.28, 221.52, 180.96)
            ImageDraw.Draw(layer).rectangle((171, 228, 393, 409), items[mask]["parts"][0]["fill"])
            paint(layer, mask, r)
            im.paste(layer, mask=m)
        paint(im, "girl-spa-"+expr, target)
        for z, name, layer in sorted(layers):
            if z >= 40:
                draw_layer(name, layer)
        if expr == "cozy":
            layer = im.copy()
            paint(layer, "find-cozyWrap", (205, 352, 154, 209))
            im.paste(layer.crop((180, 405, 390, 450)), (180, 405))
        if cucumbers:
            paint(im, "overlay-cucumbers-on-eyes", target)
        if sheep:
            paint(im, "tool-sheepTowel", (128.34, 141.7, 307.32, 166.92))
        if foam:
            for x, y in [(200, 215), (243, 196), (285, 185), (332, 207)]:
                sprite(im, "foam-cluster", x, y, 78)
        im.paste(before.crop((0, 450, 1024, 834)), (0, 450))

    def scene(expr="happy", water=488, fog=False, bubbles=False, **opts):
        im = room.copy()
        paint(im, "wall-shelf")
        paint(im, "mirror")
        d = ImageDraw.Draw(im, "RGBA")
        if fog:
            for x in range(579, 705, 12):
                for y in range(186, 316, 12):
                    d.ellipse((x-9, y-9, x+9, y+9), fill=(253, 248, 238, 120))
        d.ellipse((122, 658, 862, 696), fill=(168, 130, 90, 82))
        paint(im, "tub-back")
        d.rectangle((122, 436, 862, 624), fill=WASH)
        girl(im, expr, **opts)
        if water < 624:
            d.rectangle((122, water, 862, 624), fill=SKY)
            paint(im, "water-surface", (122, water-5, 740, 629-water))
            for x, toy in zip([430, 517, 617, 722, 804], data["coverage"]["toys"]):
                _, _, w, h = items[toy]["repo"]
                paint(im, toy, (x-w/2, water-h*0.60, w, h))
            d.rectangle((122, water, 862, 624), fill=(116, 179, 224, 56))
            if bubbles:
                for x in (390, 474, 568, 670, 761, 845):
                    sprite(im, "foam-cluster", x, water-2, 29)
        inside = im.copy()
        d.rounded_rectangle((104, 446, 880, 644), 36, fill=PAPER)
        paint(im, "tub-front")
        window = Image.new("L", im.size)
        ImageDraw.Draw(window).rounded_rectangle((378, 462, 850, 612), 42, fill=255)
        d.rounded_rectangle((378, 462, 850, 612), 42, outline="#4E8EC0", width=3)
        ImageDraw.Draw(window).rectangle((378, 430, 850, 504), fill=255)
        im.paste(inside, mask=window)
        for x in (180, 804):
            paint(im, "claw-foot", (x-22, 634, 44, 44))
        if water < 624:
            d.line((808, 384, 798, water), fill=SKY, width=10)
        for keys, x, y, u, v, sx, sy in [(["pipe", "shade"], 836, 295, 172, 90, .57, .52),
                                         (["mouth", "spout"], 808, 384, 68, 138, .30, .56),
                                         (["handle"], 836, 308, 172, 150, .75, .75)]:
            a = items["faucet"]
            parts = [p for p in a["parts"] if p["piece"] in keys]
            draw_item(d, dict(a, parts=parts, artRect=[0, 0, 260, 380], fit="fill"),
                      [x-u*sx, y-v*sy, 260*sx, 380*sy])
        return im

    scene(water=624).save(out/"empty.png")
    scene(water=468, fog=True, bubbles=True, foam=True).save(out/"full.png")
    for name, cases in {
        "expressions": [dict(expr=k[9:]) for k in data["coverage"]["hero"]],
        "masks": [dict(mask=k, half=half) for k in data["coverage"]["masks"] for half in (True, False)],
        "overlays": [dict(sheep=True), dict(cucumbers=True, expr="zen"), dict(foam=True),
                     dict(expr="cozy", sheep=True, cucumbers=True)]
    }.items():
        im = Image.new("RGB", (2048, 834*(len(cases)//2)), WASH)
        for i, case in enumerate(cases):
            im.paste(scene(**case), (1024*(i%2), 834*(i//2)))
        im.save(out/(name+".png"))

    toys = data["coverage"]["toys"] + data["coverage"]["bombs"][:-1]
    im = Image.new("RGB", (12*115, 3*135), WASH)
    d = ImageDraw.Draw(im, "RGBA")
    for i, key in enumerate(toys):
        x = 115*i+57
        _, _, w, h = items[key]["repo"]
        for row, state in enumerate(("held", "float", "dive")):
            y = row*135+65
            if row:
                edge = y+7 if row == 1 else y-48
                d.rectangle((x-57, edge, x+57, y+67), fill=SKY)
            paint(im, key, (x-w/2, y-h/2, w, h))
            if row:
                d.rectangle((x-57, edge, x+57, y+67), fill=(116, 179, 224, 70))
            if key == "toy-goldenDuck":
                sprite(im, "sparkle", x+27, y-23, 18)
    im.save(out/"toys-bombs.png")

    def dock_key(id):
        prefix, _, kind = id.partition("_")
        if prefix == "mask":
            return "tool-mask", data["tints"]["mask"][int(kind)]
        if prefix == "sponge":
            return "tool-sponge", data["tints"]["foam"][["cloud", "berry", "lavender", "mint"].index(kind)]
        if prefix in ("toy", "bomb"):
            return prefix+"-"+kind, None
        return "tool-"+prefix, None
    im = Image.new("RGB", (960, 460), WASH)
    d = ImageDraw.Draw(im)
    for i, (tab, category) in enumerate(zip(["bomb-rainbow", "tool-sponge", "tool-mask", "toy-duck"],
                                             ("fizz", "wash", "pamper", "toys"))):
        y = 59+i*112
        sprite(im, tab, 54, y, 44)
        for j, key in enumerate(data["dock"][category]):
            x = 160+j*104
            d.rounded_rectangle((x-38, y-38, x+38, y+38), 22, fill=PAPER)
            key, tint = dock_key(key)
            sprite(im, key, x, y, 56, tint)
    im.save(out/"trays.png")

    im = Image.new("RGB", (1100, 435), WASH)
    d = ImageDraw.Draw(im)
    for i, key in enumerate(data["coverage"]["finds"]):
        sprite(im, key, 340+97*i, 75, 92)
    for i, k in enumerate(["bomb-rainbow", "tool-sponge", "tool-cucumbers", "toy-whale", "tool-towel", "tool-mask"]):
        x = 410+110*i
        d.ellipse((x-43, 180, x+43, 266), fill=PAPER)
        sprite(im, k, x, 223, 52)
    for k, r in [("bubble-cluster", [38, 100, 118, 88]), ("tub-back", [34, 206, 232, 80]),
                 ("foam-cluster", [47, 174, 130, 90]), ("toy-duck", [122, 142, 130, 118]),
                 ("tub-front", [34, 238, 232, 104]), ("claw-foot", [58, 334, 40, 24]),
                 ("claw-foot", [202, 334, 40, 24]), ("sparkle", [236, 124, 32, 32])]:
        paint(im, k, r)
    im.save(out/"tile-wishes-finds.png")

    # Working-end and fingertip registration diagnostic. Rotation adapts to
    # variable lift; the rendered Swift captures also exercise real fingers.
    tools = data["coverage"]["tools"]
    grips = {"wand": (53, 89, 61, 217, 96), "mask": (255, 55, 237, 238, 96),
             "shower": (54, 52, 82, 158, 110), "sponge": (74, 44, 125, 150, 64),
             "towel": (74, 53, 140, 141, 64), "cucumbers": (139, 30, 47, 122, 100),
             "sheepTowel": (125, 23, 197, 120, 100), "mist": (94, 42, 56, 178, 100),
             "soap": (121, 31, 89, 196, 100)}
    im = Image.new("RGB", (3*350, 3*285), WASH)
    d = ImageDraw.Draw(im)
    for i, k in enumerate(tools):
        x, y = (i%3)*350+155, (i//3)*285+106
        u, v, gx, gy, lift = grips[k[5:]]
        fx, fy = x+.42*lift, y+lift
        if k == "tool-soap":
            y -= 58
        a = items[k]
        parts = [p for p in a["parts"] if (k != "tool-mask" or p["piece"] == "brush")
                 and (k != "tool-shower" or p["bbox"][1] < 169)]
        length = math.hypot(gx-u, gy-v)
        scale = min(1.45, math.hypot(fx-x, fy-y)/length)
        theta = math.atan2(fy-y, fx-x)-math.atan2(gy-v, gx-u)
        c, s = scale*math.cos(theta), scale*math.sin(theta)
        for part in parts:
            from spa_flat import transform
            paths = transform(parse_path(part["d"]), lambda a, b: (x+c*(a-u)-s*(b-v), y+s*(a-u)+c*(b-v)))
            draw_item(d, dict(a, artRect=[0, 0, 1, 1], parts=[dict(part, d=emit_path(paths))]), [0, 0, 1, 1])
        for px, py in [(x, y), (fx, fy)]:
            d.ellipse((px-4, py-4, px+4, py+4), outline=NAVY, width=2)
    im.save(out/"held-tools.png")
