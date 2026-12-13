"""Garden placement proofs, not screenshots.

Replay the bundled ordered paths at game size. Simplified code props stand
in for live soil, weather, fixtures, particles and controls; see simulator
captures for the actual SwiftUI drawing and state animation.
"""
from functools import lru_cache
import math

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont, ImageOps

from bakery_flat import _flatten
from dressup_flat import parse_path

PAPER, INK, SAGE = "#FDF8EE", "#2E4057", "#DDF0DE"
SPECIAL = "FF8CC6 4FC3F7 A8F5FF FF7EC8 8E4FD8 FFC21E FFF1EA FF9A2E".split()
PACKETS = "F4CF65 D4829C E6D7BC 8E9ED6 F2A45A D97169 AD6A7F D6833A".split()
WRAPS = "E6C39A FFD9E8 CCF2E4 DFD0FF FFF0B5".split()
ACCENTS = "C99E6E FF9AC0 7ED8BC B394FA FFD24D".split()
BOWS = "FF7CA8 FFD654 7EC8FF BC9CFF 6FDAB8".split()
LIDS = "FF8CAE FFB578 86C5FF C6A8FF 7CE0BC".split()
STRIPES = "FF5D8E F08B42 4E9BE8 9B76EB 47BC94".split()
# Center of flower and lower cut below its petals. Only the stem section
# changes length, so the head stays round at the simulation's pollen anchor.
HEADS = {"plant_sunflower": (.194, .4), "plant_tulip": (.17, .34), "plant_daisy": (.2, .41),
         "plant_lavender": (.19, .39), "hybrid_starlightRose": (.31, .64),
         "hybrid_cottonSunflower": (.32, .65), "hybrid_moonberryTulip": (.32, .62),
         "hybrid_rainbowLavender": (.18, .41)}
CROWNS = [(0, -55, .77), (0, -40, .65), (17, -32, .46), (17, -47, .68),
          (14, -41, .53), (0, -60, .9), (12, -43, .48)]
LANCZOS = Image.Resampling.LANCZOS


def shade(color):
    return tuple(int(v * .79) for v in bytes.fromhex(color.lstrip("#")))


def dot(draw, x, y, r, color):
    draw.ellipse((x-r, y-r, x+r, y+r), color)


def put(im, art, x, y, bottom=False):
    pos = (round(x-art.width/2), round(y-art.height*(1 if bottom else .5)))
    if im.mode == "RGBA":
        im.alpha_composite(art, pos)
    else:
        im.paste(art, pos, art)


def tilt(art, degrees, bottom=False):
    if bottom:
        square = Image.new("RGBA", (art.width, art.height*2))
        square.paste(art)
        art = square
    return art.rotate(degrees, Image.Resampling.BICUBIC, expand=True)


def render(m, plate, out):
    out.mkdir(parents=True, exist_ok=True)
    items, names = m["items"], m["coverage"]
    font = ImageFont.load_default()

    def save(im, name):
        im.convert("RGB").save(out / (name+".png"))
        print(out / (name+".png"))

    @lru_cache(None)
    def polys(d):
        return _flatten(parse_path(d), 1, 1, 0, 0)

    def sprite(key, w=None, h=None, colors=None, skip=()):
        a = items[key]
        x, y, aw, ah = a["artRect"]
        if w is None:
            w, h = a["repo"]
        scale = min(w/aw, h/ah)
        dest = (max(1, round(aw*scale)), max(1, round(ah*scale)))
        size = tuple(n*3 for n in dest)
        art = Image.new("RGBA", size)
        for i, p in enumerate(a["parts"]):
            if i in skip:
                continue
            fill = (colors or {}).get(p.get("tintRole"), p["fill"])
            mask = Image.new("1", size)
            for poly in polys(p["d"]):
                path = [((u-x)*size[0]/aw, (v-y)*size[1]/ah) for u, v in poly]
                hole = Image.new("1", size)
                ImageDraw.Draw(hole).polygon(path, 1)
                mask = ImageChops.logical_xor(mask, hole)
            art.paste(fill, (0, 0, *size), mask)
        return art.resize(dest, LANCZOS)

    def carrot(tint=None):
        # The staged trace ends at the shoulder: extend, don't paint a
        # second shoulder. This is the existing pull-up root silhouette.
        col = tint or "#F2A45A"
        crown = plant("plant_carrot", tint=tint)
        x, y = crown.width//2, crown.height
        im = Image.new("RGBA", (crown.width, y+62))
        d = ImageDraw.Draw(im)
        d.polygon([(x-12, y-1), (x+12, y-1), (x+8, y+32), (x, y+61), (x-8, y+32)], col)
        d.polygon([(x+8, y-1), (x+12, y-1), (x+8, y+32), (x, y+61)], shade(col))
        for j in range(1, 5):
            x0 = x-11+j
            d.line((x0, y+j*10, x0+7-j, y+j*10+1), shade(col), 1)
        put(im, crown, x, y, True)
        return im

    def crop(key, size, tint=None):
        if key == "plant_carrot":
            a = carrot(tint)
            return a.resize((round(a.width*size/a.height), round(size)), LANCZOS)
        return sprite(key, size, size, {"bloom": tint, "shade": shade(tint)} if tint else {})

    def packet(i, w, h):
        a = sprite("tool_seedPacket", w, h, {"packet": "#"+PACKETS[i]})
        dot(ImageDraw.Draw(a), a.width/2, a.height/2, a.width*.3, PAPER)
        put(a, crop("plant_"+names["plant"][i], a.width*.5), a.width/2, a.height/2)
        return a

    def plant(key, growth=1, tint=None, giant=False):
        w, h = items[key]["repo"]
        if growth < .5:
            stage, lo, hi, start, end = next(v for v in [
                ("sprout", 0, .15, 0, 16), ("seedling", .15, .25, 16, 25),
                ("bud", .25, .5, 25, 36)] if growth < v[2])
            return sprite("growth_"+stage, 100, start+(end-start)*(growth-lo)/(hi-lo))
        colors = {"bloom": tint, "shade": shade(tint)} if tint else {}
        a = sprite(key, w, h, colors)
        if key in HEADS:
            center, split = HEADS[key]
            cut = round(a.height*split)
            length = round(h + a.height*center)
            b = Image.new("RGBA", (a.width, length))
            b.paste(a.crop((0, 0, a.width, cut)))
            b.paste(a.crop((0, cut, a.width, a.height)).resize((a.width, length-cut), LANCZOS), (0, cut))
            a = b
        if giant:
            factor = {"plant_pumpkin": 1.52, "hybrid_crystalPumpkin": 1.24}.get(key, 1)
            a = a.resize(tuple(round(v*factor) for v in a.size), LANCZOS)
        u = min(1, (growth-.5)/.45)
        height = round(36+(a.height-36)*u*u*(3-2*u))
        return a.resize((max(1, round(a.width*height/a.height)), height), LANCZOS)

    def decor(name, state=0):
        key = "decor_"+name
        a = sprite(key)
        if name in ("pinwheel", "birdhouse", "lantern", "flag"):
            w, h = a.size
            height = {"birdhouse": 162, "lantern": 133, "pinwheel": 150, "flag": 140}[name]
            split = round(h * (.68 if name != "flag" else .6))
            b = Image.new("RGBA", (w, height))
            b.paste(a.crop((0, 0, w, split)))
            b.paste(a.crop((0, split, w, h)).resize((w, height-split), LANCZOS), (0, split))
            a = b
        d = ImageDraw.Draw(a)
        if name == "pinwheel" and state:
            # Crop about the actual hub, not the center of the carrier.
            cx, cy = round(w*.505), round(h*.283)
            rotor = a.crop((cx-35, cy-35, cx+35, cy+35))
            a.paste((0, 0, 0, 0), (0, 0, w, cy+35))
            d.rectangle((cx-3, cy, cx+3, cy+36), "#C7927B")
            padded = Image.new("RGBA", (w+20, a.height+10))
            padded.paste(a, (10, 10))
            put(padded, tilt(rotor, 37), cx+10, cy+10)
            a = padded
        if name == "flag" and state:
            pole = round(w*.25)
            pennant = a.crop((pole, 0, w, 62))
            a.paste((0, 0, 0, 0), (pole, 0, w, 62))
            a.alpha_composite(pennant.rotate(-7, Image.Resampling.BICUBIC, center=(0, h*.33)), (pole-1, 0))
        if name == "lantern" and state:
            dot(d, 25, 37, 9, "#FFE771")
        if name == "birdbath":
            d.ellipse((9, 4, 95, 16), "#74B3E0" if state else "#CEBEAC")
        if name == "birdhouse" and state:
            put(a, sprite("visitor_bluebird", 21, 18), 32, 35)
        return a

    def visitor(im, i, x, y, scale=1, flip=False, crown=False, wish=False):
        name = names["visitor"][i]
        key = "visitor_"+name
        h = items[key]["repo"][1]
        art = sprite(key, 160, h*scale)
        hover = i == 6 and wish
        put(im, ImageOps.mirror(art) if flip else art, x, y, not hover)
        d = ImageDraw.Draw(im)
        if crown:
            cx, cy, s = CROWNS[i]
            cx *= -1 if flip else 1
            d.line([(x+cx+j*8*s, y+cy+j*j*s) for j in range(-2, 3)], "#67946A", max(1, round(5*s)))
            for j, c in enumerate(["#D4829C", "#F4CF65", "#8E9ED6", "#F2A45A", "#8EC7BA"]):
                u, v = x+cx+(j-2)*8*s, y+cy+(j-2)**2*s
                dot(d, u, v, 4.5*s, c)
                dot(d, u, v, 1.5*s, PAPER)
        if wish:
            perched = i in (4, 5)
            lift = 58 if hover else h+(44 if i in (1, 2) else 36)
            xx, yy, r = (x+28, y-71, 18) if perched else (x+14, y-lift, 26)
            dot(d, xx-8, yy+r+4, 3, PAPER)
            dot(d, xx, yy, r, PAPER)
            k = ["plant_carrot", "fx_raindrop", "fx_raindrop", "plant_pumpkin",
                 "decor_birdhouse", "fx_moon", "wish_flower"][i]
            icon = crop(k, 22 if perched else 30)
            put(im, tilt(icon, -20) if i == 0 else icon, xx, yy)

    species = [cat+"_"+n for cat in ("plant", "hybrid") for n in names[cat]]
    for page in range(2):
        im = Image.new("RGB", (1420, 7*320+35), PAPER)
        d = ImageDraw.Draw(im)
        for j, label in enumerate(["sprout", "seedling", "bud", "growing", "ripe", "giant", "special"]):
            d.text((170+j*190, 8), label, INK, font)
        for i, key in enumerate(species[7*page:7*page+7]):
            y = 334+320*i
            d.rectangle((0, y, im.width, y+9), "#C9A47A")
            d.text((6, y-26), key.split("_")[1], INK, font)
            for j, g in enumerate([.13, .23, .45, .76, 1, 1, 1]):
                tint = "#"+SPECIAL[7*page+i] if j == 6 and 7*page+i < 8 else None
                put(im, plant(key, g, tint, j == 5), 190+j*190, y, True)
        save(im, f"growth-{page+1}")

    # Pairs straddling every stage change. Verify the final growth threshold
    # at native resolution too, even though it keeps the same ripe stack.
    im = Image.new("RGB", (970, 14*68+42), SAGE)
    d = ImageDraw.Draw(im)
    for i, key in enumerate(species):
        y = 94+i*68
        d.line((0, y, 970, y), "#C9A47A", 2)
        d.text((6, y-26), key, INK, font)
        for j, threshold in enumerate(m["geometry"]["growth"]):
            left, right = (plant(key, threshold+delta) for delta in (-.0001, .0001))
            if abs(left.height-right.height) > 1:
                raise ValueError(f"{key} height discontinuity at {threshold}")
            if j < 3:
                x = 220+228*j
                if not i:
                    d.text((x-24, 8), f"before / after {threshold:g}", INK, font)
                put(im, left, x, y, True)
                put(im, right, x+80, y, True)
    save(im, "growth-boundaries")

    im = Image.new("RGB", (1160, 700), PAPER)
    d = ImageDraw.Draw(im)
    for i, key in enumerate(HEADS):
        x, y = 130+290*(i%4), 328+350*(i//4)
        h = items[key]["repo"][1]
        d.line((x-100, y, x+100, y), "#C9A47A", 2)
        a = plant(key)
        for bend in (0, .28):
            # Match GardenSim.head, pollenOrbPos and base rotation.
            bx = x-60 if not bend else x+35
            hx, hy = bx+math.sin(bend)*h, y-math.cos(bend)*h
            put(im, tilt(a, -math.degrees(bend), True), bx, y)
            d.ellipse((hx-5, hy-5, hx+5, hy+5), outline=INK, width=1)
            dot(d, hx+38, hy-38, 9, "#F4CF65")
        d.text((x-85, y+3), key, INK, font)
    save(im, "pollen-anchors")

    im = Image.new("RGB", (1280, 600), SAGE)
    d = ImageDraw.Draw(im)
    for i, name in enumerate(names["decor"]):
        x, y = 96+192*(i%6), 185+200*(i//6)
        put(im, decor(name), x, y, True)
        d.text((x-35, y+1), name, INK, font)
    for i, name in enumerate(["pinwheel", "flag", "birdbath", "birdhouse", "lantern"]):
        put(im, decor(name, 1), 96+192*i, 578, True)
    d.rectangle((957, 530, 1279, 599), "#C9A47A")
    for j, pull in enumerate([0, .5, 1]):
        x, y = 1010+106*j, 530-42*pull
        if pull:
            put(im, carrot(), x, y+62, True)
        else:
            put(im, plant("plant_carrot"), x, y, True)
    save(im, "decor-pull")

    im = Image.new("RGB", (980, 544), SAGE)
    d = ImageDraw.Draw(im)
    for i, n in enumerate(names["visitor"]):
        x = 70+140*i
        visitor(im, i, x, 150, wish=True)
        visitor(im, i, x, 245, flip=True)
        visitor(im, i, x, 358, 1.55 if i == 6 else 1.45 if i in (1, 2) else 1.25)
        visitor(im, i, x, 456, crown=True)
    for i, n in enumerate(names["critter"]):
        a = sprite("critter_"+n)
        x = 90+i*230
        put(im, a, x, 503)
        put(im, ImageOps.mirror(a), x+64, 503)
        dot(d, x+124, 503, 22, PAPER)
        put(im, sprite("critter_"+n, 26, 26), x+124, 503)
    save(im, "visitors")

    im = Image.new("RGB", (1110, 700), PAPER)
    d = ImageDraw.Draw(im)
    for i, f in enumerate(m["finds"].values()):
        col = f["tint"]
        s = 96 if i == 7 else 80
        put(im, crop(f["base"], s, col), 66+(i%8)*138, 62+i//8*116)
    for i, key in enumerate(species):
        put(im, crop(key, 48), 45+i*78, 284)
    for i in range(len(PACKETS)):
        put(im, packet(i, 46, 60), 50+i*92, 375)
    # Compare daisy and cotton sunflower at icon scale, side by side.
    for j, k in enumerate(("plant_daisy", "hybrid_cottonSunflower")):
        put(im, crop(k, 48), 872+92*j, 350)
    for i, key in enumerate(names["tool"]):
        put(im, packet(0, 65, 64) if i == 2 else sprite("tool_"+key, 65, 64), 70+i*92, 493)
        carried = packet(1, 64, 84) if i == 2 else sprite("tool_"+key)
        put(im, carried, [424, 589, 751, 751][i], 648 if i == 3 else 550)
    tile = Image.new("RGB", (300, 300), "#8CB88E")
    ImageDraw.Draw(tile).polygon([(x, 310-232*((x+10)/320)*(1-(x+10)/320)) for x in range(-10, 311)], "#A8825A")
    a = plant("plant_sunflower")
    put(tile, tilt(a.resize(tuple(round(v*.82) for v in a.size), LANCZOS), 3.44, True), 108, 256)
    can = sprite("tool_can", 161, 100)
    mask = ImageOps.expand(can.getchannel("A"), 4).filter(ImageFilter.MaxFilter(9))
    rim = Image.new("RGBA", mask.size, PAPER)
    rim.putalpha(mask)
    rim.alpha_composite(can, (4, 4))
    # The traced spout at (.069,.117) must meet local (-112,-6).
    dx, dy = -112+(.5-.069)*206, -6+(.5-.117)*125
    put(tile, tilt(rim, math.degrees(.22)), 224+.78*(dx*math.cos(.22)+dy*math.sin(.22)),
        176+.78*(dy*math.cos(.22)-dx*math.sin(.22)))
    for x, y, r in [(244, 66, 18), (56, 74, 12)]:
        put(tile, sprite("fx_sparkle", r*2, r*2), x, y)
    im.paste(tile, (810, 400))
    save(im, "finds-tools-tile")

    def landscape(season, weather):
        back = ImageOps.fit(Image.open(plate).convert("RGB"), (1024, 834))
        d = ImageDraw.Draw(back)
        # A small, opaque cloud covers the plate's fixed sun.
        for dx, dy, r in [(-29, 2, 21), (0, -7, 33), (29, 4, 22)]:
            dot(d, 644+dx, 270+dy, r, "#DCEEFB")
        color, opacity = [("#DDF0DE", .06), ("#F4CF65", .12), ("#F2A45A", .24), ("#DCEEFB", .52)][season]
        back = Image.blend(back, Image.new("RGB", back.size, color), opacity)
        if weather in (1, 3):
            back = Image.blend(back, Image.new("RGB", back.size, INK), .63 if weather == 3 else .22)
        d = ImageDraw.Draw(back)
        if weather != 1:
            put(back, sprite("fx_moon" if weather == 3 else "fx_sun", 74, 74), 192, 154)
        for y in [426, 456]:
            d.rectangle((0, y, 1024, y+8), "#E6D7BC")
        for x in range(0, 1024, 30):
            d.polygon([(x, 478), (x, 416), (x+9, 405), (x+18, 416), (x+18, 478)], PAPER)
        if weather in (1, 2):
            for i in range(60):
                x, y = i*243 % 1024, i*109 % 450
                d.line((x, y, x+(3 if weather == 1 else 30), y+(16 if weather == 1 else 2)), "#DCEEFB", 2)
        return back

    def bed(season, weather):
        back = landscape(season, weather)
        d = ImageDraw.Draw(back)
        for x, n in [(185, "pinwheel"), (433, "birdhouse"), (698, "lantern")]:
            put(back, decor(n, 1), x, 496, True)
        visitor(back, 4, 433, 334)
        visitor(back, 5, 759, 408)
        d.rounded_rectangle((52, 524, 820, 606), 10, "#A8825A")
        d.rectangle((52, 590, 820, 611), "#C9A47A")
        put(back, sprite("critter_worm"), 477, 552)
        for i, k in enumerate([0, 1, 5, 2, 9, 7]):
            x = m["geometry"]["plotX"][i]
            put(back, plant(species[k], .42 if i == 3 else 1, "#4FC3F7" if i == 1 else None), x, 524, True)
            if i in (0, 1, 4):
                dot(d, x+38, 524-items[species[k]]["repo"][1]-38, 9, "#F4CF65")
        put(back, sprite("critter_bee"), 153, 272)
        visitor(back, 1, 320, 574, wish=True)
        d.rounded_rectangle((775, 659, 933, 733), 15, "#F9DCD9")
        visitor(back, 0, 802, 688, crown=True)
        visitor(back, 3, 898, 695, flip=True)
        put(back, sprite("plant_strawberry", 34, 34), 858, 701)
        for i, n in enumerate(names["tool"]):
            dot(d, 371+94*i, 740, 42, PAPER)
            put(back, packet(0, 58, 58) if i == 2 else sprite("tool_"+n, 58, 58), 371+94*i, 740)
        return back

    save(bed(0, 0), "bed")
    seasons = Image.new("RGB", (2048, 1668))
    for i in range(4):
        for j in range(4):
            seasons.paste(bed(i, j).resize((512, 417), LANCZOS), (512*j, 417*i))
    save(seasons, "seasons")

    def vessel(canvas, x, y, kind, i):
        d = ImageDraw.Draw(canvas)
        colors = dict(wrap="#"+WRAPS[i], accent="#"+ACCENTS[i], fold=shade(WRAPS[i]),
                      ribbon="#"+BOWS[i], knot=shade(BOWS[i]), stripe="#"+STRIPES[i],
                      lid="#"+LIDS[i], jam="#B2607A", glass="#"+STRIPES[i])
        if kind == 0:
            for j, ox in enumerate([-44, 0, 44]):
                yy = y+(-92 if not ox else -74)
                d.line((x, y, x+ox, yy), "#67946A", 4)
                put(canvas, sprite(species[j], 55, 72), x+ox, yy)
            a = sprite("farmstand_bouquet", colors=colors)
            b = tilt(a, 40)
            put(canvas, b.crop((0, b.height//2+7, b.width, b.height)), x, y-70+b.height//2, True)
        elif kind == 1:
            put(canvas, sprite("farmstand_jamJar", colors=colors), x, y-2)
            put(canvas, sprite("fx_heart", 22, 22), x, y+18)
        else:
            d.arc((x-84, y-90, x+84, y+72), 180, 360, "#C9A47A", 10)
            d.ellipse((x-90, y-22, x+90, y+12), "#A8825A")
            for j, ox in enumerate([-60, 0, 60]):
                put(canvas, sprite(species[5+j], 52, 48), x+ox, y+(-26 if not ox else -16))
            a = sprite("farmstand_basket")
            put(canvas, a.crop((0, round(.56*a.height), a.width, a.height)), x, y+68, True)
        return colors

    im = Image.new("RGB", (1110, 850), PAPER)
    for i in range(5):
        for kind in range(3):
            x, y = 111+222*i, 152+kind*253
            colors = vessel(im, x, y, kind, i)
            if kind == 0:
                put(im, sprite("farmstand_wrapPaper", colors=colors), x-32, y+94)
                put(im, sprite("farmstand_ribbon", colors=colors), x+32, y+94)
            if kind == 1:
                a = sprite("farmstand_jamJar", 38, 38, colors)
                put(im, a.crop((0, 0, 38, 16)), x, y+94)
    save(im, "vessels")
    im = Image.new("RGB", (1024, 834*3))
    for kind in range(3):
        back = landscape(0, 0)
        d = ImageDraw.Draw(back)
        for j in range(12):
            d.rounded_rectangle((74+j*73, 96, 147+j*73, 170), 12, "#E2857E" if j%2 else PAPER)
        d.rounded_rectangle((78, 486, 946, 632), 16, "#C9A47A")
        d.rounded_rectangle((70, 480, 954, 514), 14, "#E1B788")
        d.ellipse((181, 456, 291, 492), "#A8825A")
        visitor(back, [0, 5, 2][kind], 236, 468, 1.45 if kind == 2 else 1.25)
        d.rounded_rectangle((123, 194, 361, 298), 40, PAPER)
        dot(d, 240, 315, 10, PAPER)
        put(back, sprite("farmstand_"+names["farmstand"][kind], 40, 40), 165, 246)
        for j in range(3):
            put(back, sprite(species[j if not kind else 5+j], 40, 40), 212+j*48, 246)
        vessel(back, 548, 438, kind, 2)
        dot(d, 854, 442, 38, "#F4CF65")
        for i in range(5):
            colors = dict(wrap="#"+WRAPS[i], accent="#"+ACCENTS[i], ribbon="#"+BOWS[i],
                          knot=shade(BOWS[i]), lid="#"+LIDS[i], stripe="#"+STRIPES[i], glass="#"+STRIPES[i])
            if kind == 0:
                put(back, sprite("farmstand_wrapPaper", colors=colors), 344+48*i, 562)
                put(back, sprite("farmstand_ribbon", colors=colors), 612+48*i, 562)
            if kind == 1:
                put(back, sprite("farmstand_jamJar", 38, 38, colors).crop((0, 0, 38, 16)), 436+56*i, 562)
        im.paste(back, (0, 834*kind))
    save(im, "farmstand")
