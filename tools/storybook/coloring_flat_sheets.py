"""Game-size registration studies from bundled paths, not staged thumbnails."""
from functools import lru_cache
import math

from PIL import Image, ImageDraw, ImageOps

from bakery_flat import _flatten
from dressup_flat import parse_path
from petvet_flat import fill_compound

WASH, CREAM = "#FDF2CC", "#FDF8EE"


def mix(hex_, t):
    return tuple(round(x*(1-t)+y*t) for x, y in zip(bytes.fromhex(hex_[1:]), (46, 64, 87)))


def sprite(item, side, tint=None, angle=0, selector=False):
    sticker = item["category"] == "stickers"
    n = 3 if side < 200 else 2
    s = side*n
    im = Image.new("RGBA", (s, s))
    draw = ImageDraw.Draw(im)
    x, y, w, h = item["artRect"]
    factor = s*(.88 if sticker else .92 if item["category"] != "code" else 1)/max(w, h)
    dx, dy = s/2-(x+w/2)*factor, s/2-(y+h/2)*factor
    paths = [(_flatten(parse_path(p["d"]), factor, factor, dx, dy), p) for p in item["parts"]]
    if sticker:
        for width, color in [(11, "#A7AFB9"), (8, "#FFFFFF")]:
            spread = round(s*width/100)
            r = (spread-1)/2
            for polygons, p in paths:
                fill_compound(draw, polygons, color)
                for poly in polygons:
                    draw.line(poly+[poly[0]], fill=color, width=spread, joint="curve")
                    # PIL's joint on very short segments can leave pinholes
                    # in wide strokes. Match round CG joins at every vertex.
                    for cx, cy in poly:
                        draw.ellipse((cx-r, cy-r, cx+r, cy+r), fill=color)
    for polygons, p in paths:
        color = p["fill"]
        if tint and p.get("tintRole"):
            color = tint if p["tintRole"] == "paint" else mix(tint, .28)
        fill_compound(draw, polygons, color)
        if selector or (tint and p.get("tintRole") and sum(bytes.fromhex(tint[1:])) > 650 and item["category"] != "code"):
            for poly in polygons:
                draw.line(poly+[poly[0]], fill=mix(tint, .47), width=max(1, round(s*.024)), joint="curve")
    if angle:
        im = im.rotate(-angle, resample=Image.Resampling.BICUBIC, expand=True)
    return im.resize((round(im.width/n), round(im.height/n)), Image.Resampling.LANCZOS)


def paste(im, icon, x, y):
    im.paste(icon, (round(x-icon.width/2), round(y-icon.height/2)), icon)


def tile(im, x, y, size, selected=False):
    r = size/2
    ImageDraw.Draw(im).rounded_rectangle((x-r, y-r, x+r-1, y+r-1), 15,
                                        "#DCEEFB" if selected else "white", "#4E8EC0" if selected else "#E6D7BC", 2)


def render(data, plates, out):
    out.mkdir(parents=True, exist_ok=True)
    stickers, tools, states, code = (data["coverage"][k] for k in ("stickers", "tools", "states", "code"))
    items = data["items"]

    @lru_cache(maxsize=160)
    def icon(key, size, *args):
        return sprite(items[key], size, *args)

    def tray(im, x, y):
        for i, key in enumerate(stickers):
            cx, cy = x+i%3*64, y+i//3*64
            tile(im, cx, cy, 58)
            paste(im, icon(key, 50), cx, cy)

    proof = Image.new("RGB", (1024, 834), WASH)
    draw = ImageDraw.Draw(proof)
    draw.rectangle((512, 0, 1024, 834), CREAM)
    for off in [0, 512]:
        tray(proof, off+57, 64)
        for i, name in enumerate(("unicorn", "butterfly", "kitty", "bunny", "puppy", "cloud")):
            key = "sticker-"+name
            cx, cy = off+355, 81+i*130
            paste(proof, icon(key, 130), cx, cy)
            paste(proof, icon(key, 50), off+254, cy)
        for i, key in enumerate(stickers[-6:]):
            paste(proof, icon(key, 65), off+62+i%3*64, 694+i//3*70)
    proof.save(out/"faces-tray.png")

    # 640pt-wide sheet of paper in the studio (1600 px). The live view
    # clamps small placements to 24pt, independent of the persisted scale.
    for name, size, angle, cols, step in (("min", 24, 0, 9, 64), ("base", 60, 0, 7, 90),
                                          ("rotated", 60, 22.5, 7, 90), ("max", 240, 0, 6, 260)):
        im = Image.new("RGB", (step*cols, step*math.ceil(len(stickers)/cols)), "white")
        for i, key in enumerate(stickers):
            paste(im, icon(key, size, None, angle), (i%cols+.5)*step, (i//cols+.5)*step)
        im.save(out/f"placed-{name}.png")

    im = Image.new("RGB", (1100, 790), WASH)
    for j, tint in enumerate(["#FF4D4D", "#3C8DFF", "#2FB8A6", "#FFFFFF", "#111111"]):
        x = 48+j*135
        for i, key in enumerate(tools):
            y = 49+i*70
            for selected in [False, True]:
                cx = x+selected*65
                tile(im, cx, y, 62, selected)
                paste(im, icon(key, 52, tint), cx, y)
        for i, key in enumerate([tools[7]]+states):
            y = 40+j*156
            tile(im, 748+96*i, y, 62, True)
            paste(im, icon(key, 52, tint), 748+96*i, y)
        for i, key in enumerate(code[:3]):
            paste(im, icon(key, 28, tint, 0, True), 723+i*34, y+68)
            paste(im, icon(key, [77, 82, 77][i], tint, 12 if i == 1 else 0), 860+92*i, y+80)
    im.save(out/"tools-stamps.png")

    plate = Image.open(plates/(data["plates"][0]+".png")).convert("RGB")
    studio = ImageOps.fit(plate, (1024, 834))
    draw = ImageDraw.Draw(studio)
    draw.rounded_rectangle((16, 96, 98, 801), 26, CREAM)
    draw.rounded_rectangle((798, 96, 1008, 801), 28, CREAM)
    draw.rounded_rectangle((112, 153, 784, 662), 22, "#FAF0E4", "#D8C5A3", 3)
    draw.rounded_rectangle((122, 163, 774, 652), 14, "white")
    draw.line((189, 316, 339, 402, 610, 251), fill="#5CD3FF", width=18, joint="curve")
    for i, key in enumerate(tools):
        tile(studio, 57, 144+67*i, 62, i == 9)
        paste(studio, icon(key, 52, "#2FB8A6"), 57, 144+67*i)
    tray(studio, 839, 143)
    for i in range(3):
        paste(studio, icon(code[i], 32, "#FF4D4D"), 215+i*52, 540)
    for i, (key, x, y, scale) in enumerate([("rainbow", 446, 256, 2), ("unicorn", 244, 343, 2),
                                            ("butterfly", 630, 313, 1), ("kitty", 405, 451, 1.5),
                                            ("bunny", 570, 525, 2), ("puppy", 649, 551, 2)]):
        size = round(150*scale*652/1600)
        paste(studio, icon("sticker-"+key, size, None, 22.5 if i == 2 else 0), x, y)
    draw.rounded_rectangle((349, 395, 461, 507), 16, outline="#D4829C", width=3)
    draw.ellipse((446, 380, 476, 410), fill="#D4829C")
    draw.line((455, 389, 467, 401), fill="white", width=3)
    draw.line((455, 401, 467, 389), fill="white", width=3)
    studio.save(out/"studio.png")
    print("7 path-composite proofs:", out)
