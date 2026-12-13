"""Game-size registration proofs. See PizzaFlatTests for actual simulator renders."""
import json
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageOps
from petvet_flat import draw_item
from bakery_flat import draw_customer
from dressup_flat import parse_path, emit_path
from spa_flat import transform

NAVY, PAPER, ROSE, GOLD = "#2E4057", "#FDF8EE", "#E2857E", "#F4CF65"


def render(m, plates, out):
    out.mkdir(parents=True, exist_ok=True)
    bakery = Path(__file__).resolve().parents[2] / "App/Resources/Games/Storybook/storybook-bakery.json"
    customers = json.loads(bakery.read_bytes())
    ids = m["coverage"]
    wall = Image.open(plates / "pizza-pizzeria-wall.png").convert("RGB")
    sky = wall.crop((467, 635, 901, 1010)).resize((190, 185))
    # Mirror the right half of the awning/beam, not the baked left window.
    room = wall.resize((1024, 834)).crop((0, 38, 1024, 872))
    room.paste(ImageOps.mirror(room.crop((512, 0, 1024, 834))), (0, 0))
    items = m["items"]

    def draw(im):
        return ImageDraw.Draw(im, "RGBA")

    def paint(im, key, x, y, scale=1, tint=None, angle=0):
        item = items[key]
        l, t, w, h = item["repo"]
        if tint:
            parts = [dict(p, fill=tint) if p.get("tintRole") == "sauce" else p for p in item["parts"]]
            item = dict(item, parts=parts)
        if angle:
            # Rotate in repo points about the actual contact, not the bounding-box centre.
            a, b, u, v = item["artRect"]
            c, s = math.cos(angle), math.sin(angle)

            def rotate(i, j):
                px, py = l+(i-a)*w/u, t+(j-b)*h/v
                return c*px-s*py, s*px+c*py
            parts = [dict(p, d=emit_path(transform(parse_path(p["d"]), rotate))) for p in item["parts"]]
            item = dict(item, artRect=[0, 0, w, h], fit="fill", parts=parts)
            l, t = 0, 0
        draw_item(draw(im), item, [x+l*scale, y+t*scale, w*scale, h*scale])

    def pie(im, x, y, key="round", scale=1, baked=False, sauce="tomato", cheese=True):
        d = draw(im)
        rays = m["profiles"][key]
        for inset, col in [(0, "#D6833A" if baked else "#FCE8D2"), (18, "#F2A45A" if baked else "#F4EBD9"),
                           (26, m["fills"][sauce]), (38, GOLD if cheese else None)]:
            if col:
                pts = [(x+scale*(218*r-inset)*math.cos(i*math.tau/96), y+scale*(218*r-inset)*math.sin(i*math.tau/96))
                       for i, r in enumerate(rays)]
                d.polygon(pts, fill=col, outline="#A8825A" if not inset else None, width=2)
        if scale < .55:
            for i, k in enumerate(["pepperoni", "basil", "pepperoni", "basil", "pepperoni", "basil"]):
                a = i*math.tau/6 + .3
                paint(im, k, x+scale*100*math.cos(a), y+scale*100*math.sin(a), scale*2)
            return
        for i, k in enumerate(ids["toppings"]):
            a = i*math.tau/10
            distance = min(125, 218*rays[round(i*9.6)]-63)
            shrink = dict(pepperoni=.92, mushroom=.92, basil=.86, tomato=.94).get(k, 1) if baked else 1
            paint(im, k, x+scale*distance*math.cos(a), y+scale*distance*math.sin(a), scale*shrink)

    def customer(im, name):
        d = draw(im)
        d.rounded_rectangle((775, 104, 989, 313), 46, fill="#C2655E")
        d.rounded_rectangle((782, 111, 982, 310), 43, fill=PAPER)
        mask = Image.new("L", sky.size)
        ImageDraw.Draw(mask).rounded_rectangle((0, 0, 189, 207), 39, fill=255)
        pane = sky.copy()
        draw_customer(draw(pane), customers, name, [3, 2, 184, 202.4])
        im.paste(pane, (787, 119), mask)
        d.rounded_rectangle((769, 300, 995, 323), 8, fill="#C9A47A", outline="#A8825A", width=3)
        d.rounded_rectangle((786, 350, 978, 514), 26, fill=PAPER, outline=ROSE, width=4)
        pie(im, 882, 409, scale=50/218, baked=True)
        paint(im, "pepperoni", 851, 485, .7)
        paint(im, "basil", 913, 485, .7)

    board = Image.new("RGB", (1024, 834), "#C9A47A")
    paint(board, "counter", 0, 0)
    # Use the right-hand planks behind the round board to avoid drawing it twice.
    plank = board.crop((685, 0, 978, 834)).resize((293, 676))
    for x in range(0, 1024, 293):
        room.paste(plank, (x, 158))
    draw(room).rectangle((0, 153, 1024, 157), fill="#A8825A")
    mask = Image.new("L", (492, 492))
    ImageDraw.Draw(mask).ellipse((0, 0, 491, 491), fill=255)
    draw(room).ellipse((184, 171, 676, 663), fill="#8A6443")
    room.paste(board.crop((170, 191, 610, 631)).resize(mask.size), (184, 162), mask)
    draw(room).ellipse((184, 162, 676, 654), outline="#A8825A", width=5)
    customer(room, "bunny")
    base = room.copy()
    pie(base, 430, 408)
    draw(base).rounded_rectangle((122, 690, 902, 790), 28, fill=PAPER)
    for i, key in enumerate(ids["toppings"]):
        paint(base, key, 188+i*72, 740, 1.15)
    base.save(out / "counter.png")

    oven = Image.new("RGB", (1024, 834), "#F4EBD9")
    k = 402/346
    paint(oven, "oven", 512-512*k, 430-582*k, k)
    oven.paste(oven.crop((0, 431, 1024, 624)).resize((1024, 404)), (0, 430))
    d = draw(oven)
    d.pieslice((110, 28, 914, 832), 180, 360, fill=NAVY)
    d.rectangle((110, 429, 914, 834), fill=NAVY)
    mask = Image.new("L", (1024, 834))
    clip = ImageDraw.Draw(mask)
    clip.pieslice((110, 28, 914, 832), 180, 360, fill=255)
    clip.rectangle((110, 429, 914, 834), fill=255)
    floor = oven.copy()
    draw(floor).ellipse((-80, 282, 1104, 858), fill="#A8825A")
    draw(floor).rectangle((110, 570, 914, 834), fill="#A8825A")
    oven.paste(floor, (0, 0), mask)
    for x, s in [(258, 1.9), (315, 2.6), (372, 1.5)]:
        paint(oven, "flame", x, 336-23*s, s)
    d.ellipse((181, 350, 449, 395), fill="#5B534C")
    d.rounded_rectangle((213, 312, 417, 366), 24, fill="#A8825A")
    d.ellipse((366, 313, 417, 365), fill="#D8C5A3")
    layer = Image.new("RGB", (480, 480), "#A8825A")
    pie(layer, 240, 240, baked=True)
    oven.paste(layer.resize((442, 221)), (291, 490))
    customer(oven, "kitty")
    oven.save(out / "oven.png")

    matrix = Image.new("RGB", (2048, 4*834))
    for i, key in enumerate(ids["crusts"]):
        for j in (0, 1):
            im = room.copy()
            pie(im, 430, 408, key, baked=bool(j))
            matrix.paste(im, (j*1024, i*834))
    matrix.save(out / "crusts.png")

    trays = Image.new("RGB", (1024, 834), "#F9DCD9")
    for i, kind in enumerate(("tomato", "garlicWhite", "goguma")):
        x = 175+i*336
        pie(trays, x, 171, scale=.65, sauce=kind, cheese=False)
        paint(trays, "sauceBowl", x, 363, 1.5, m["fills"][kind])
    for i, key in enumerate(("cheeseShaker", "cornCheeseBowl")):
        paint(trays, key, 125+i*188, 507)
    pie(trays, 735, 516, baked=True, scale=110/218)
    for i, key in enumerate(ids["finds"]):
        paint(trays, key, 87+i*170, 722)
    trays.save(out / "trays-tile-finds.png")

    held = Image.new("RGB", (2048, 3*834))
    for i, key in enumerate(("rollingPin", "sauceBrush", "cheeseShaker", "topping", "cutter", "starCutter")):
        im = base.copy()
        dx, dy, a, s = m["poses"]["cutter" if key == "starCutter" else key]
        if key == "rollingPin":
            im = room.copy()
            paint(im, "doughBall", 430, 408)
        paint(im, "pepperoni" if key == "topping" else key, 430+dx, 408+dy, s, angle=a)
        held.paste(im, (i%2*1024, i//2*834))
    held.save(out / "tools.png")
