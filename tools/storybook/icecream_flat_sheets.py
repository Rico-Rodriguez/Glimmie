"""IceCream registration studies, not simulator captures.

Read the *bundled* paths, plate and shared Bakery customers. Replay fixed
order-picture, grip and interactive states in ICMap points. Animation, touch,
bob/blink timing and native chrome belong to the simulator tests, not here.
"""
from functools import lru_cache
import json
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageOps
from bakery_flat import draw_customer
from petvet_flat import draw_item

WASH, SKY, BLUE = "#DCEEFB", "#74B3E0", "#4E8EC0"
PAPER, OAT, WOOD = "#FDF8EE", "#F4EBD9", "#C9A47A"
MINT, SAGE, PEACH, ROSE, GOLD = "#8EC7BA", "#8CB88E", "#F2A45A", "#E2857E", "#F4CF65"
SCALE = 2


def px(v):
    return round(v*SCALE)


def points(rect):
    return tuple(map(px, rect))


def shade(color, amount=.14):
    return "#" + bytes(round(v*(1-amount)*k) for v, k in zip(bytes.fromhex(color[1:]), (.95, .9, .98))).hex()


def canvas(w, h, color=WASH):
    return Image.new("RGBA", points((w, h)), color)


def box(im, rect, fill, radius=0, stroke=None, width=2):
    x, y, w, h = rect
    ImageDraw.Draw(im).rounded_rectangle(points((x, y, x+w, y+h)), px(radius), fill, stroke, px(width))


def oval(im, x, y, rx, ry, fill, stroke=None, width=2):
    ImageDraw.Draw(im).ellipse(points((x-rx, y-ry, x+rx, y+ry)), fill, stroke, px(width))


def line(im, path, fill, width):
    ImageDraw.Draw(im).line([points(p) for p in path], fill, px(width), joint="curve")
    for x, y in (path[0], path[-1]):
        oval(im, x, y, width/2, width/2, fill)


def sample_rope(im, x, y, floor, colors):
    """ICBuild.sampleSwirl and two passes of ICArt.drawRuns."""
    beads = []
    turn, h = 0, floor
    for i in range(600):
        if h-floor >= 128:
            break
        loops = turn/(2*math.pi)
        rho = max(0, 30*(1-loops/6.4))
        turn += 5/max(rho, 6)
        h = floor+loops*19+(i % 7 if rho < 3 else 0)
        z = -rho*math.sin(turn)
        beads.append(((x+rho*math.cos(turn), y-h+z*.3), z > -.5, colors[int(turn/.9) % 2],
                      10.4 if rho < 4 else 13))
    for front in (False, True):
        i = 0
        while i < len(beads):
            _, side, color, _ = beads[i]
            j = i+1
            while j < len(beads) and beads[j][1:3] == (side, color):
                j += 1
            if side == front:
                path = [p[0] for p in beads[i:j+1]]
                r = sum(p[-1] for p in beads[i:j])/(j-i)
                color = color if front else shade(color, .1)
                line(im, path, shade(color, .45), 2*r+3)
                line(im, path, shade(color, .1), 2*r)
                line(im, [(u, v-r*.16) for u, v in path], color, r*1.55)
            i = j


def render(data, plates, out):
    out.mkdir(parents=True, exist_ok=True)
    items, geo, ids, tints = (data[k] for k in ("items", "geometry", "coverage", "tints"))
    shared = Path(__file__).resolve().parents[2] / "App/Resources/Games/Storybook/storybook-bakery.json"
    bakery = json.loads(shared.read_text(encoding="utf8"))
    plate = Image.open(plates / "icecream-parlor-sky.png").convert("RGBA")
    room = ImageOps.fit(plate, points(geo["stage"]), Image.Resampling.LANCZOS, centering=(.5, 0))

    def save(im, name):
        size = tuple(v//SCALE for v in im.size)
        im.convert("RGB").resize(size, Image.Resampling.LANCZOS).save(out / (name+".png"))
        print(f"{name}.png {size[0]}x{size[1]}")

    @lru_cache(maxsize=180)
    def sprite(name, w, h, tint, stretch, crop):
        item = items[name]
        if tint:
            shadow = WASH if name == "shape_snowMound" else shade(tint)
            item = dict(item, parts=[dict(p, fill=shadow if p["fill"] in ("#E6D7BC", "#DCF2EC") else tint)
                                     for p in item["parts"]])
        if stretch or crop:
            item = dict(item, fit="fill")
        rect = [0, 0, w, h]
        if crop:
            x, y, cw, ch = crop
            rect = [-x*w/cw, -y*h/ch, w/cw, h/ch]
        layer = Image.new("RGBA", (w, h))
        draw_item(ImageDraw.Draw(layer), item, rect)
        return layer

    def paint(im, name, rect, tint=None, stretch=False, crop=None, turn=None, cut=0):
        x, y, w, h = points(rect)
        layer = sprite(name, w, h, tint, stretch, crop)
        if cut:
            layer = layer.crop((0, px(cut), w, h))
            y += px(cut)
        if turn:
            cx, cy, a = turn
            dx, dy = x+w/2-px(cx), y+h/2-px(cy)
            layer = layer.rotate(-math.degrees(a), Image.Resampling.BICUBIC, expand=True)
            x = round(px(cx)+math.cos(a)*dx-math.sin(a)*dy-layer.width/2)
            y = round(px(cy)+math.sin(a)*dx+math.cos(a)*dy-layer.height/2)
        im.alpha_composite(layer, (x, y))

    def center(im, name, x, y, w, h=None, **opts):
        h = h or w
        paint(im, name, (x-w/2, y-h/2, w, h), **opts)

    def customer(im, index, x, y, eyes="open", mouth="smile"):
        k = geo["customerScale"][0]
        draw_customer(ImageDraw.Draw(im), bakery, ids["customers"][index][5:],
                      points((x-200*k, y+20-220*k, 400*k, 440*k)), eyes, mouth)

    def glass(im, x, y, straw):
        # Two visible liquid bands, both within the solid traced glass.
        mask = Image.new("L", im.size)
        wall = [(-43, 10), (43, 10), (29, 98)]
        for i in range(1, 25):
            t = i/24
            u = 1-t
            wall.append((29*(u**3-t**3)+72*u*t*(u-t), 98+90*t*u))
        ImageDraw.Draw(mask).polygon([points((x+a, y+b)) for a, b in wall], fill=255)
        layer = im.copy()
        for level, fill in [(.43, tints["fruit"][2]), (.86, tints["fruit"][0])]:
            v = y+123-115*level
            box(layer, (x-50, v, 100, 50), fill)
            oval(layer, x, v, 45, 6, fill)
        if straw:
            ImageDraw.Draw(mask).rectangle(points((x-170, y-240, x+170, y+10)), fill=255)
            paint(layer, "top_straw", (x+12, y-94, 67.2, 210), stretch=True, turn=(x+18, y+116, .08))
        im.paste(layer, mask=mask)

    def snow(im, x, y, hero):
        line(im, [(x+26, y-18), (x+80, y-123)], ROSE, 12)
        oval(im, x+80, y-123, 10, 9, ROSE)
        def height(dx):
            return -6+134*max(0, 1-(dx/60)**2)**.72
        edge = [(x-60, y+10)] + [(x+d, y-height(d)) for d in range(-60, 61, 2)] + [(x+60, y+10)]
        mask = Image.new("L", im.size)
        ImageDraw.Draw(mask).polygon([points(p) for p in edge], 255)
        layer = canvas(im.width/SCALE, im.height/SCALE)
        paint(layer, "shape_snowMound", (x-60, y-128, 120, 138), PAPER, True)
        im.paste(layer, mask=mask)
        if hero:
            offsets = {7: [0], 9: [-26, 0, 26]}.get(hero, [-28, -10, 12, 29])
            for i, d in enumerate(offsets):
                cy = y-height(d)+(4 if hero == 7 else 6+14*(i % 2))
                width = 46*1.05 if hero == 7 else 28*.95
                center(im, ids["toppings"][hero], x+d, cy, width, width*2/3)

    def treat(im, x, y, base, flavors=(), topping=None, soft=None):
        name = ids["bases"][base]
        w, h = items[name]["repo"][2:]
        rect = (x-w/2, y, w, h)
        paint(im, name, rect, stretch=True)
        top = y
        if base == 3:
            glass(im, x, y, topping == 6)
            top = y+24
        elif base == 4:
            snow(im, x, y, topping if topping in (7, 8, 9, 10) else None)
            top = y-128
        elif soft is not None:
            floor = geo["floor"][base]
            cone = im.copy()
            sample_rope(cone, x, y, floor, (tints["soft"][soft], tints["softSecond"][soft]))
            im.paste(cone.crop((0, 0, im.width, px(y+10))))
            top = y-138-floor
        else:
            for i, flavor in enumerate(flavors):
                cy = y-44*(.62+i*1.33)
                center(im, "shape_scoop", x, cy, 88, tint=tints["flavor"][flavor], stretch=True)
                top = cy-44
        if base != 3:
            paint(im, name, rect, stretch=True, cut=14 if base < 2 else 12 if base == 4 else 8)
        if topping == 4:
            paint(im, "top_cherry", (x-12, top-32, 34, 35))
        elif topping == 5:
            paint(im, "top_wafer", (x+4, top-66, 38, 86), turn=(x+14, top+18, .17))
        elif topping in (0, 1, 2, 3, 11):
            # Registration of staged drape art. The app uses the particles,
            # sauce columns and rope beads actually deposited by the player.
            name = ids["toppings"][topping]
            w, h = items[name]["repo"][2:]
            center(im, name, x, top+(-18 if topping == 3 else 15), w, h)

    recipes = [(0, (3, 2), 4, None), (1, (), 4, 2), (3, (), 6, None), (4, (), 7, None)]

    def order(im, station, x, y):
        box(im, (x, y, 244, 158), PAPER, 32)
        base, flavors, topping, soft = recipes[station]
        depth = geo["depth"][base]
        k = min(.6, 136/(depth+[160, 164, 94, 128][station]+20))
        sample = canvas(240, 440, (0, 0, 0, 0))
        treat(sample, 120, 240, *recipes[station])
        scaled = sample.resize(points((240*k, 440*k)), Image.Resampling.LANCZOS)
        im.alpha_composite(scaled, points((x+69-120*k, y+147-(depth+254)*k)))
        for cy in (29, 79, 129):
            oval(im, x+181, y+cy, 23, 23, WASH)
        k = [.22, .22, .20, .16][station]*1.15
        center(im, ids["bases"][base], x+181, y+29, k*geo["rim"][base]*2, k*depth, stretch=True)
        if station == 0:
            for cx, f in zip((174, 188), flavors):
                center(im, "shape_scoop", x+cx, y+79, 23, tint=tints["flavor"][f], stretch=True)
        elif station == 1:
            center(im, "shape_softSwirl", x+181, y+79, 34, 37, tint=tints["soft"][soft])
            half = im.copy()
            center(half, "shape_softSwirl", x+181, y+79, 34, 37, tint=tints["softSecond"][soft])
            sliver = points((x+181, y+60, x+199, y+98))
            im.paste(half.crop(sliver), sliver)
        else:
            center(im, "fruit_strawberry" if station == 2 else "top_redBean", x+181, y+79, 32)
        center(im, ids["toppings"][topping], x+181, y+129, 37)

    def dock(im, station, y):
        choices = [range(7), range(7), (3, 4, 0, 6), range(7, 12)][station]
        step = [94, 94, 136, 126][station]
        first = 374 if station < 2 else 512-step*(len(choices)-1)/2
        width = [972, 972, 592, 684][station]
        box(im, (512-width/2, y-50, width, 100), OAT, 34)
        for i, j in enumerate(choices):
            x = first+i*step
            box(im, (x-38, y-38, 76, 76), PAPER, 22)
            center(im, ids["toppings"][j], x, y, 60)
        if station < 2:
            for i, x in enumerate((84, 170, 256)):
                box(im, (x-38, y-38, 76, 76), PAPER, 22)
                name = ids["bases"][i]
                w, h = items[name]["repo"][2:]
                k = .50 if i == 2 else .42
                center(im, name, x, y+3, w*k, h*k, stretch=True)

    def bin_fruit(im, i, x, y):
        r = geo["radius"][i] * (1 if i == 2 else .8)
        for k in range(6):
            u, v = x-20+k % 3*20, y-4-(14 if k >= 3 else 0)
            center(im, ids["fruit"][i], u, v, 2*r, turn=(u, v, math.sin(i+k)))
        box(im, (x-34, y-6, 68, 42), WOOD, 8, shade(WOOD, .45))
        line(im, [(x-30, y+14), (x+30, y+14)], shade(WOOD, .3), 2)

    def machine(im, station):
        name = ids["stations"][station]
        if station == 0:
            paint(im, name, (24, 378, 432, 284))
            box(im, (54, 412, 372, 195), WASH, 7)
            for y in (488, 604):
                box(im, (48, y, 384, 10), PAPER)
            for i, fill in enumerate(tints["flavor"]):
                x, y = geo["tubs"][2*i:2*i+2]
                box(im, (x-56, y, 112, 58), shade(fill, .15), 18)
                oval(im, x, y, 58, 24, PAPER)
                oval(im, x, y, 53, 21, fill)
            box(im, (448, 588, 56, 74), BLUE, 13)
            oval(im, 476, 598, 28, 11, SKY, WASH, 4)
            x, y = geo["tubs"][4:6]
            line(im, [(x-34, y+6), (x-16, y), (x, y)], shade(tints["flavor"][2], .22), 9)
            paint(im, "tool_dipper", (x-116, y-37, 152, 152), turn=(x, y, -math.pi/4))
            center(im, "shape_scoop", x, y-13, 60, 54, tint=tints["flavor"][2], stretch=True)
        elif station == 1:
            paint(im, name, (92, 294, 440, 368), crop=(0, .62, 1, .38))
            paint(im, name, (78, 112, 608, 192), crop=(0, 0, 1, .62))
            box(im, (101, 135, 558, 167), OAT, 16)
            box(im, (80, 161, 604, 45), SKY)
            for i, fill in enumerate(tints["soft"]):
                x, y = geo["softButtons"][2*i:2*i+2]
                y += 26 if i == 2 else -4
                box(im, (x-11, 158, 22, 106), WOOD, 11)
                lever = (x-31, y-40, 62, 80)
                box(im, lever, fill, 30)
                mask = Image.new("L", points((62, 80)))
                box(mask, (0, 0, 62, 80), 255, 30)
                box(mask, (0, 0, 31 if i == 2 else 47, 80), 0)
                color = tints["softSecond"][i] if i == 2 else shade(fill, .12)
                im.paste(color, points((x-31, y-40, x+31, y+40)), mask)
                box(im, lever, None, 30, "#5B534C", 3)
            paint(im, "shape_softSwirl", (566, 165, 68, 80), "#FFF6DE")
        elif station == 2:
            paint(im, name, (72, 556, 164, 106), crop=(.264, .58, .370, .42))
            for y in (360, 480):
                box(im, (252, y+8, 280, 14), shade(WOOD), 6)
                box(im, (252, y, 280, 14), WOOD, 6)
            for i in range(6):
                bin_fruit(im, i, *geo["bins"][2*i:2*i+2])
            oval(im, 154, 609, 32, 32, ROSE)
            oval(im, 154, 616, 34, 34, PAPER)
            oval(im, 154, 616, 28, 28, SAGE, "#67946A", 3)
            ImageDraw.Draw(im).arc(points((141, 603, 167, 629)), 0, 258, PAPER, px(4))
            x, y = geo["jarHome"]
            b, t, h = geo["jarBottomHW"][0], geo["jarTopHW"][0], geo["jarH"][0]
            wall = [(x-t, y-h), (x-b, y), (x+b, y), (x+t, y-h)]
            ImageDraw.Draw(im).polygon([points(pt) for pt in wall], WASH, BLUE, px(5))
            for i in range(6):
                center(im, ids["fruit"][i], x+(i % 2-.5)*34, y-25-i*39, 2*geo["radius"][i])
            x, y = geo["milkHome"]
            box(im, (380, 626, 128, 36), WOOD, 12)
            oval(im, 444, 628, 42, 5, shade(WOOD))
            oval(im, x-30, y, 20, 24, None, BLUE, 9)
            ImageDraw.Draw(im).polygon([points((x+u, y+v)) for u, v in ((10, -40), (31, -55), (29, -27))], PAPER)
            box(im, (x-30, y-44, 60, 88), PAPER, 14)
            box(im, (x-30, y-6, 60, 30), SKY)
            oval(im, x, y+9, 9, 9, PAPER)
            center(im, "fruit_strawberry", 154, 242, 2*19*1.15)
        else:
            box(im, (394, 138, 122, 524), BLUE, 28)
            box(im, (408, 144, 260, 154), SKY, 30)
            box(im, (380, 632, 300, 32), SKY, 16)
            paint(im, name, (526, 108, 148, 166), crop=(0, 0, 1, .44))
            box(im, (543, 129, 114, 128), WASH, 15)
            box(im, (543, 208, 114, 49), PAPER, 15)
            oval(im, 600, 256, 46, 5, BLUE)
            box(im, (50, 636, 276, 26), WOOD, 10)
            paint(im, "fruit_ice", (82, 554, 100, 92))
            for y in (596, 577):
                paint(im, "base_bowl", (214, y, 82, 50))
            oval(im, 454, 196, 48, 48, BLUE, PAPER, 6)
            center(im, "snowflake", 454, 196, 46)
            for i in range(-2, 3):
                line(im, [(600+i*8, 310), (600+i*9, 384), (600+i*7, 454)], PAPER, 7-abs(i))
        if station in (1, 3):
            x, y = geo["nozzle" if station == 1 else "snowNozzle"]
            box(im, (x-26, y-42, 52, 42), BLUE, 10)
            oval(im, x, y, 22, 7, "#2E4057")

    def window(im, index, eyes="open", mouth="smile"):
        x, y, w, h = geo["window"]
        box(im, (x-10, y-10, w+20, h+20), WOOD, 34)
        box(im, (x, y, w, h), WASH, 24)
        hills = canvas(w, h)
        oval(hills, 0, h, 218, 142, MINT)
        oval(hills, w, h, 188, 106, SAGE)
        im.alpha_composite(hills, points((x, y)))
        box(im, (x, y, w, h), None, 24, PAPER, 7)
        customer(im, index, *geo["customer"], eyes, mouth)
        box(im, (734, 506, 290, 30), shade(WOOD), 10)
        box(im, (734, 500, 290, 30), WOOD, 10)

    for station, recipe in enumerate(recipes):
        im = room.copy()
        window(im, station)
        machine(im, station)
        box(im, (0, 662, 1024, 172), MINT)
        box(im, (0, 662, 1024, 26), PAPER)
        for panel in range(0, 1024, 120):
            box(im, (panel+6, 700, 108, 148), None, 12, shade(MINT, .08))
        bx, by = geo["serveBell"]
        oval(im, bx, by, 41, 41, GOLD, PAPER, 5)
        box(im, (bx-12, by-15, 24, 26), PAPER, 10)
        line(im, [(bx-14, by+8), (bx+14, by+8)], PAPER, 5)
        oval(im, bx, by+13, 4, 4, PAPER)
        box(im, (165, 18, 229, 56), PAPER, 26)
        for j, name in enumerate(ids["stations"]):
            box(im, (172+55*j, 23, 50, 46), OAT, 18, ROSE if station == j else OAT, 3)
            paint(im, name, (176+55*j, 26, 42, 40))
        x, y = 600, 658-geo["depth"][recipe[0]]
        if station == 1:
            y = 478
        oval(im, x, 664, 46, 8, SKY, BLUE)
        if recipe[0] < 2:
            box(im, (x-7, y+66, 14, 662-y-66), SKY, 5, BLUE)
            oval(im, x, y+66, 34, 9, None, SKY, 6)
        treat(im, x, y, *recipe)
        order(im, station, 752, 109)
        dock(im, station, geo["dockY"][0])
        save(im, ids["stations"][station])

    for name, eyes, mouth in (("customers", "open", "smile"), ("customers-happy", "happy", "open")):
        im = canvas(4*304, 2*422)
        for i in range(8):
            cell = room.copy()
            window(cell, i, eyes, mouth)
            im.alpha_composite(cell.crop(points((720, 120, 1024, 542))), points((i % 4*304, i//4*422)))
        save(im, name)

    im = canvas(1024, 624)
    for i in range(4):
        order(im, i, 6+i*254, 6)
        dock(im, i, 226+110*i)
    save(im, "orders-docks")

    im = canvas(6*190, 710)
    im.alpha_composite(ImageOps.fit(plate, im.size, Image.Resampling.LANCZOS))
    for i in range(12):
        if i < 6:
            recipe = (i % 3, (i, (i+2) % 6) if i % 2 else (i,), i, None)
        elif i == 6:
            recipe = recipes[2]
        else:
            recipe = (4, (), i, None)
        x, y = 95+i % 6*190, 340+i//6*352
        oval(im, x, y, 56, 6, SKY)
        treat(im, x, y-geo["depth"][recipe[0]], *recipe)
    save(im, "toppings")

    im = canvas(984, 604)
    for i in range(6):
        x = i*164+82
        for row, name in enumerate(("shape_scoop", "shape_softSwirl")):
            paint(im, name, (x-46, 10+row*120, 92, 112), tints["flavor"][i])
        bin_fruit(im, i, x, 293)
        center(im, ids["fruit"][i], x, 375, 2*geo["radius"][i])
    for i in range(4):
        treat(im, 90+i*160, 498, 2, soft=i)
    paint(im, "swirl_twist", (704, 421, 92, 112))
    save(im, "flavors-fruit")

    im = canvas(1000, 284)
    for j, fill in enumerate((PAPER, WASH)):
        box(im, (268, 8+j*138, 722, 130), fill, 18)
        for i, name in enumerate(ids["finds"]):
            center(im, name, 328+120*i, 73+138*j, 100)
    tile = canvas(240, 240, PAPER)
    # IceCreamTileIcon's common translate/scale, followed by the cone turn.
    for x, y, angle, recipe in ((56, 30, 0, (4, (), 9, None)), (-70, -22, -12, recipes[0])):
        sample = canvas(600, 600, (0, 0, 0, 0))
        treat(sample, 300+x, 300+y, *recipe)
        if angle == 0:
            center(sample, "top_redBean", 300+x-24, 300+y-104, 36, 24)
            center(sample, "top_redBean", 300+x+24, 300+y-104, 36, 24)
        sample = sample.rotate(-angle, Image.Resampling.BICUBIC)
        tile.alpha_composite(sample.resize(points((408, 408)), Image.Resampling.LANCZOS), points((-86, -76)))
    im.alpha_composite(tile, points((12, 22)))
    save(im, "tile-finds")

    # Tip registration: handle runs through the lifted finger, dispenser
    # nozzle lands on the treat, and held fruit shares its centre with touch.
    im = canvas(980, 360)
    paint(im, "tool_dipper", (14, 51, 152, 152), turn=(130, 88, -math.pi/4))
    for i in range(6):
        center(im, ids["fruit"][i], 60+82*i, 294, 2*geo["radius"][i]*1.15)
    for i, j in enumerate((4, 5, 6, 7, 8, 9, 10)):
        center(im, ids["toppings"][j], 268+80*(i % 4), 78+i//4*128, 140 if j == 6 else 90 if j == 5 else 56)
    for k, j in enumerate((1, 2, 11)):
        x = 607+145*k
        treat(im, x, 253, 2, (k+2,), j)
        color = tints["sauce"][k]
        line(im, [(x, 132), (x, 183)], color, 7)
        box(im, (x-31, 12, 62, 96), color, 18, "#5B534C", 3)
        oval(im, x, 60, 27, 27, WASH)
        center(im, ids["toppings"][j], x, 60, 46, 44)
        box(im, (x-19, 101, 38, 16), BLUE, 6)
        box(im, (x-6.5, 114, 13, 20), SKY, 4)
    save(im, "held")
