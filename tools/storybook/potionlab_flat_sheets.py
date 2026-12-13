"""Game-size PotionLab registration studies from the shipping part streams."""
from PIL import Image, ImageDraw
from dressup_flat import parse_path
from bakery_flat import _flatten
from petvet_flat import draw_item, item_rect

WASH = "#E3E8F8"
PAPER = "#FDF8EE"
BANDS = ["#E2857E", "#F2A45A", "#F4CF65", "#8CB88E", "#74B3E0", "#8E9ED6"]
MOODS = [("open", "smile"), ("closed", "smile"), ("happy", "grin"),
         ("sparkle", "grin"), ("open", "o"), ("wince", "wavy")]


def rect(cx, cy, side):
    return [cx-side/2, cy-side/2, side, side]


def render(data, plates, out):
    out.mkdir(parents=True, exist_ok=True)
    items, coverage = data["items"], data["coverage"]
    backgrounds = [Image.open(plates / (name+".png")).convert("RGB").resize((1024, 834), Image.Resampling.LANCZOS)
                   for name in data["plates"].values()]

    def paint(im, name, target=None, keep=None):
        item = items[name]
        if keep:
            item = dict(item, parts=[p for p in item["parts"] if keep(p)])
        draw_item(ImageDraw.Draw(im, "RGBA"), item, target or item["repo"])

    def creature(im, pet, mood):
        paint(im, "tools/cushion")
        ImageDraw.Draw(im, "RGBA").ellipse((107, 559, 263, 575), (46, 64, 87, 46))
        key = "creatures/"+pet
        target = (83, 342.6, 204, 224.4)
        paint(im, key, target)
        a, b, w, h = items[key]["artRect"]
        x, y, dx, dy = item_rect(items[key], target)
        l, r, v, u, m, eyes, mouth = data["faces"][pet]
        for px, py, size, name in [(l, v, eyes, "eye_"+mood[0]), (r, v, eyes, "eye_"+mood[0]),
                                   (u, m, mouth, "mouth_"+mood[1])]:
            paint(im, "code/"+name, rect(x+(px-a)*dx/w, y+(py-b)*dy/h, 120*size*dx/w))

    def outline(key, path, target):
        item = items[key]
        a, b, w, h = item["artRect"]
        x, y, dx, dy = item_rect(item, target)
        return _flatten(parse_path(path), dx/w, dy/h, x-a*dx/w, y-b*dy/h)[0]

    def liquid(im, poly, y, color):
        mask = Image.new("L", im.size)
        ImageDraw.Draw(mask).polygon(poly, 255)
        layer = im.copy()
        draw = ImageDraw.Draw(layer)
        bottom = max(p[1] for p in poly)
        if y < bottom:
            colors = BANDS if color == "rainbow" else [color]
            for i, c in enumerate(colors):
                draw.rectangle((0, y+i*(bottom-y)/len(colors), im.width, bottom+1), c)
            draw.line((0, y, im.width, y), PAPER, 2)
            im.paste(layer, mask=mask)

    def bottle(im, name, x, y, scale, level, tint):
        key = "bottles/"+name
        target = [x-51*scale, y-62*scale, 102*scale, 120*scale]
        paint(im, key, target, lambda p: p.get("fill"))
        poly = outline(key, items[key]["parts"][0]["d"], target)
        if level:
            # Integrate area from bottom to top for a horizontal surface.
            mask = Image.new("L", im.size)
            ImageDraw.Draw(mask).polygon(poly, 1)
            a, b, c, d = mask.getbbox()
            remain = mask.histogram()[1]*level
            for row in reversed(range(b, d)):
                remain -= mask.crop((a, row, c, row+1)).histogram()[1]
                if remain < .01:
                    break
            liquid(im, poly, row, tint)
        paint(im, key, target, lambda p: p.get("stroke"))
        paint(im, "code/cork", rect(x, y-(78-38/3)*scale, 40*scale))

    def stand(im, start, level):
        paint(im, "tools/tastingStand")
        for i, (x, y) in enumerate(zip(data["geometry"]["slots"][::2], data["geometry"]["slots"][1::2])):
            shape = coverage["bottles"][(start+i) % 7]
            bottle(im, shape, x, y, .72, level, BANDS[(start+i) % 6] if i != 3 else "rainbow")

    def boiler(im, heat):
        paint(im, "tools/tripod")
        paint(im, "tools/burner", keep=lambda p: p["piece"] != "flame")
        paint(im, "tools/flameDial")
        paint(im, "tools/basin")
        ImageDraw.Draw(im).line((602, 539, 668, 570, 718, 570, 718, 576), "#C9A47A", 8)
        paint(im, "tools/drainValve")
        key = "cauldron/cauldron"
        paint(im, key, keep=lambda p: p["piece"] == "back")
        item = items[key]
        poly = outline(key, item["parts"][1]["clip"], item["repo"])
        liquid(im, poly, [570, 446, 330][heat], ["#74B3E0", "#8EC7BA", "#D4829C"][heat])
        paint(im, key, keep=lambda p: p["piece"] == "front")
        if heat:
            paint(im, "tools/burner", [498, 532 if heat == 2 else 545, 84, 96 if heat == 2 else 70],
                  lambda p: p["piece"] == "flame")
        paint(im, "tools/paddle", [471, 229, 42, 294])

    def room(n):
        im = backgrounds[n % 2].copy()
        creature(im, coverage["creatures"][n % 4], MOODS[n % 6])
        boiler(im, n % 3)
        stand(im, n, [.12, .55, .9][n % 3])
        ImageDraw.Draw(im).ellipse((305, 543, 359, 597), PAPER)
        paint(im, "tools/waterBucket", [312, 548, 40, 44])
        for i, ingredient in enumerate(coverage["ingredients"]):
            x = 183+94*i
            ImageDraw.Draw(im).rounded_rectangle((x-42, 698, x+42, 782), 16, PAPER)
            paint(im, "ingredients/"+ingredient, rect(x, 740, 66))
        paint(im, "ingredients/"+coverage["ingredients"][n], rect(545, 205, .86*96))
        return im

    for i in range(8):
        im = room(i)
        im.save(out / ("room-"+("night" if i % 2 else "day")+"-"+coverage["ingredients"][i]+".png"))
    faces = Image.new("RGB", (6*246, 4*302), WASH)
    for row, pet in enumerate(coverage["creatures"]):
        for col, mood in enumerate(MOODS):
            im = backgrounds[row % 2].copy()
            creature(im, pet, mood)
            faces.paste(im.crop((62, 320, 308, 622)), (246*col, 302*row))
    faces.save(out / "expressions.png")
    bottles = Image.new("RGB", (4*272, 2*336), WASH)
    for row in range(2):
        for col, fill in enumerate([0, .2, .55, 1]):
            im = backgrounds[row].copy()
            stand(im, row*5, fill)
            bottles.paste(im.crop((738, 300, 1010, 636)), (272*col, 336*row))
    bottles.save(out / "stand.png")
    levels = Image.new("RGB", (3*390, 480), WASH)
    for col in range(3):
        im = backgrounds[col % 2].copy()
        boiler(im, col)
        levels.paste(im.crop((360, 180, 750, 660)), (390*col, 0))
    levels.save(out / "cauldron.png")
    finds = Image.new("RGB", (860, 380), PAPER)
    bottle(finds, "round", 150, 170, 1.55, .64, "#8E9ED6")
    for i, name in enumerate(coverage["finds"]):
        x, y = 370+134*(i % 4), 64+125*(i//4)
        paint(finds, "finds/"+name, rect(x, y, 100))
    finds.save(out / "tile-finds.png")
