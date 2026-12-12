"""Paint Fairies review sheets from the shipped manifest, not the source PNGs.

These are deterministic placement studies, not simulator captures. The shell,
mirror and tea furniture are simplified guides to the code-drawn surfaces.
"""
from functools import lru_cache
from math import atan2, cos, degrees, hypot, pi, sin
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageOps

from bakery_flat import _flatten, item_rect
from dressup_flat import parse_path
from fairies_wing_masks import design

PAPER, WASH, BERRY, INK = "#FDF8EE", "#F6DEE6", "#D4829C", "#2E4057"
KINDS = "heart star berry cloud ribbon moon melody peach dewdrop honey blossom silk".split()
HAIR = "twinPuffs curls bob twinPuffs twinTails curls twinTails twinTails bob twinPuffs bob braidCrown".split()
SALON_COLORS = [
    ("#D4829C", "#B2607A", "#E2857E"),
    ("#F4CF65", "#D9AE3B", "#F4CF65"),
    ("#E2857E", "#C2655E", "#D4829C"),
    ("#74B3E0", "#4E8EC0", "#DCEEFB"),
    ("#8E9ED6", "#6B7BB5", "#D4829C"),
    ("#6B7BB5", "#2E4057", "#F4CF65"),
    ("#8EC7BA", "#66A395", "#2E4057"),
    ("#F3B397", "#D78F71", "#F3B397"),
    ("#74B3E0", "#4E8EC0", "#74B3E0"),
    ("#F2A45A", "#D6833A", "#F4CF65"),
    ("#F6DEE6", "#D4829C", "#D4829C"),
    ("#D4829C", "#2E4057", "#F4CF65"),
]
SPOTS = [
    ("cloudBed", 288, 306, -14, "sleepy"), ("rainbowSwing", 736, 302, 8, "giggle"),
    ("danceStage", 512, 404, -32, "celebrate"), ("teacupBath", 300, 492, -18, "happy"),
    ("treatTable", 724, 492, -26, "yum"),
]
ACCESSORIES = {
    "bow": (18, -32, .72, .28), "crown": (0, -44, .75, 0),
    "flower": (-19, -30, .75, 0), "starClip": (17, -27, .70, 0),
    "daenggiRibbon": (20, -26, .75, 0),
}


def _label(im, x, y, name):
    draw = ImageDraw.Draw(im)
    draw.text((round(x - draw.textlength(name) / 2), y), name, fill=INK)


def _grid(cols, rows, w, h, heading):
    im = Image.new("RGBA", (cols * w, rows * h + 32), PAPER)
    draw = ImageDraw.Draw(im)
    _label(im, im.width / 2, 8, heading)
    for i in range(cols * rows):
        x, y = (i % cols) * w, 32 + (i // cols) * h
        if (i % cols + i // cols) % 2 == 1:
            draw.rectangle((x, y, x + w - 1, y + h - 1), fill=WASH)
    return im


def _bounds(r):
    return (r[0], r[1], r[0] + r[2], r[1] + r[3])


def _at(x, y, k, rect):
    a, b, w, h = rect
    return [x + k * a, y + k * b, w * k, h * k]


def _centered(x, y, w, h):
    return [x - w / 2, y - h / 2, w, h]


@lru_cache(maxsize=1024)
def _paths(d):
    return parse_path(d)


def _mask(size, paths):
    mask = Image.new("1", size)
    for poly in paths:
        if len(poly) >= 3:
            layer = Image.new("1", size)
            ImageDraw.Draw(layer).polygon(poly, fill=1)
            mask = ImageChops.logical_xor(mask, layer)
    return mask.convert("L")


def _render(item, width, height, tint):
    # Oversample each vector independently; never resample a whole contact
    # sheet (labels and 1:1 game-size cells stay on exact pixel boundaries).
    w, h = width * 3, height * 3
    out = Image.new("RGBA", (w, h))
    ax, ay, aw, ah = item["artRect"]
    sx, sy = w / aw, h / ah

    def polys(d):
        return _flatten(_paths(d), sx, sy, -ax * sx, -ay * sy)

    for p in item["parts"]:
        paths = polys(p["d"])
        opacity = round(255 * p.get("opacity", 1))
        layer = Image.new("RGBA", out.size)
        if p.get("fill"):
            fill = p["fill"]
            if tint and p.get("tintRole"):
                fill = tint
                if p["tintRole"] == "shade":
                    fill = tuple(round(c * .8) for c in bytes.fromhex(tint.lstrip("#")))
            layer.paste(fill, (0, 0, w, h), _mask(out.size, paths))
        if p.get("stroke"):
            draw = ImageDraw.Draw(layer)
            line = max(1, round(p["strokeWidth"] * (sx + sy) / 2))
            for sub, poly in zip(_paths(p["d"]), paths):
                if sub[-1][0] == "Z":
                    poly = poly + [poly[0]]
                draw.line(poly, p["stroke"], width=line, joint="curve")
                for x, y in (poly[0], poly[-1]):
                    draw.ellipse((x-line/2, y-line/2, x+line/2, y+line/2), p["stroke"])
        if p.get("clip"):
            layer.putalpha(ImageChops.multiply(layer.getchannel("A"), _mask(out.size, polys(p["clip"]))))
        if opacity < 255:
            layer.putalpha(layer.getchannel("A").point(lambda v: v * opacity / 255))
        out.alpha_composite(layer)
    return out.resize((width, height), Image.Resampling.LANCZOS)


class Painter:
    def __init__(self, manifest):
        self.items = manifest["items"]
        self.sprite = lru_cache(maxsize=200)(
            lambda name, w, h, tint: _render(self.items[name], w, h, tint))

    def art(self, im, name, rect, tint=None, stretch=False, rotation=0, clip=None):
        dest = rect if stretch else item_rect(self.items[name], rect)
        x, y, w, h = dest
        sprite = self.sprite(name, max(1, round(w)), max(1, round(h)), tint)
        if rotation:
            sprite = sprite.rotate(-degrees(rotation), resample=Image.Resampling.BICUBIC, expand=True)
            x += (w - sprite.width) / 2
            y += (h - sprite.height) / 2
        x, y = round(x), round(y)
        if clip:
            left, top, right, bottom = map(round, _bounds(clip))
            # Both station layers share the same half-open pixel edge.
            a, b, c, d = max(x, left), max(y, top), min(x+sprite.width, right), min(y+sprite.height, bottom)
            if a < c and b < d:
                im.alpha_composite(sprite.crop((a-x, b-y, c-x, d-y)), (a, b))
        else:
            im.alpha_composite(sprite, (x, y))
        return dest

    def icon(self, im, name, x, y, size, **kw):
        return self.art(im, name, _centered(x, y, size, size), **kw)

    def accessory(self, im, name, x, y, k):
        dx, dy, scale, angle = ACCESSORIES[name]
        side, lift = {"bow": (24, 0), "crown": (28, 0), "flower": (23, 6),
                      "starClip": (21, 9), "daenggiRibbon": (21, 0)}[name]
        self.icon(im, "acc-" + name, x + k*dx, y + k*(dy-lift), k*scale*1.2*side, rotation=angle)

    def fairy(self, im, kind, x, y, k, mood="happy", acc=None, wings=None, wand=None, pinned=False):
        key = "fairy-" + kind
        item = self.items[key]
        dest = self.art(im, key, _at(x, y, k, item["repo"]))
        if wings is not None:
            center, half = ((x, y+12*k), (44, 34)) if pinned else ((x, y+10*k), (46, 34))
            design(im, center, (half[0]*k, half[1]*k), k, item, dest, masked=wings, items=self.items)
        face = item["face"]
        draw = ImageDraw.Draw(im)
        for a, b, w, h in face["eyes"]:
            cover = _centered(a+w/2, b+h/2, w*1.18, h*1.18)
            draw.ellipse(_bounds(_at(x, y, k, cover)), fill=face["cover"])
        a, b, w, h = face["mouth"]
        draw.rectangle(_bounds(_at(x, y, k, [a-.4, b-.4, w+.8, h+.8])), fill=face["cover"])
        eyes = {"blink": "closed", "sleepy": "sleepy", "giggle": "happy"}.get(mood, "open")
        mouth = {"sleepy": "o", "giggle": "open", "celebrate": "open"}.get(mood, "smile")
        left, right = face["eyes"]
        if eyes == "open":
            # The coupled 76 x 38 eye sprite has centers at 13 and 63.
            # Preserve the ovals independently of each fairy's eye spacing.
            h = max(6.5, left[3], right[3]) * 1.06
            s = h / 38
            for i, (a, b, w, hh) in enumerate(face["eyes"]):
                cx, cy = a+w/2, b+hh/2
                rect = [cx-(13+50*i)*s, cy-h/2, 76*s, h]
                clip = [cx-19*s, cy-h/2-.4, 38*s, h+.8]
                self.art(im, "eyes_open", _at(x, y, k, rect), stretch=True, clip=_at(x, y, k, clip))
        else:
            top = min(left[1], right[1])
            h = max(left[1]+left[3], right[1]+right[3]) - top
            box = [left[0], top+h/4, right[0]+right[2]-left[0], h/2]
            self.art(im, "eyes_" + eyes, _at(x, y, k, box), stretch=True)
        a, b, w, h = face["mouth"]
        mh = {"open": min(3.3, w*30/44), "o": 3.0}.get(mouth, h)
        self.art(im, "mouth_" + mouth, _at(x, y, k, [a, b+(h-mh)/2, w, mh]))
        if wand is not None:
            if pinned:
                self.wand(im, wand, (x+34*k, y-5*k), (x+15*k, y+25*k), .44*k)
            else:
                self.wand(im, wand, (x+40*k, y-11*k), (x+20*k, y+20*k), .34*k)
        if acc:
            self.accessory(im, acc, x, y, k*(.9 if pinned else 1))

    def station(self, im, spot, x, y, k, kind):
        name, _, _, offset, mood = spot
        key = "station-" + name
        item = self.items[key]
        rect = _at(x, y, k, item["repo"])
        split = item.get("split")
        self.art(im, key, rect, clip=_at(x, y, k, split["back"]) if split else None)
        self.fairy(im, kind, x, y+offset*k, k*.94, mood)
        if split:
            self.art(im, key, rect, clip=_at(x, y, k, split["front"]))
        if name == "treatTable":
            for n in range(3):
                self.art(im, "treat-macaron", _at(x, y, k, [-46, -1-n*10, 32, 18]))
            self.art(im, "treat-bungeoppang", _at(x, y, k, [4, 8-44/3, 44, 44*2/3]))

    def wand(self, im, i, tip, tail, scale):
        topper, shaft, ribbon = [sorted(n for n in self.items if n.startswith(prefix + "-"))[i]
                                  for prefix in ("topper", "shaft", "ribbon")]
        tx, ty = tip
        dx, dy = tx-tail[0], ty-tail[1]
        collar = (tx-.18*dx, ty-.18*dy)
        # Same spline and offsets as drawWand at time 0, waveEnergy 0.
        colors = {"roseSilk": [BERRY, WASH], "rainbowStream": [BERRY, "#F4CF65", "#8EC7BA", "#74B3E0"],
                  "starlightGold": ["#F4CF65", "#FDF2CC"], "celadonJade": ["#8EC7BA", BERRY],
                  "lavenderMist": ["#8E9ED6", WASH]}
        for j, col in enumerate(colors[ribbon.split("-")[1]]):
            side, spread, sway = (-1 if j % 2 == 0 else 1), (j+1)*9, sin(j*1.3)*10
            path = [[("M", 0, 0), ("C", side*18 - .4*sway, 18, side*(12+spread) + .8*sway, 38,
                                     side*(22+spread)+sway, 54+j*10)]]
            points = _flatten(path, scale, scale, *collar)[0]
            ImageDraw.Draw(im).line(points, fill=col, width=max(1, round(scale*4.6)))
        aw, ah = (.91 if shaft == "shaft-mintVine" else .84), 1
        u = .79 if shaft == "shaft-mintVine" else .86
        vx, vy = (u-.05)*aw, -.90*ah
        ratio = hypot(dx, dy)/hypot(vx, vy)
        angle = atan2(dy, dx)
        theta = angle - atan2(vy, vx)
        du, dv = (.5-u)*aw*ratio, .45*ah*ratio
        cx, cy = tx+du*cos(theta)-dv*sin(theta), ty+du*sin(theta)+dv*cos(theta)
        self.art(im, shaft, _centered(cx, cy, aw*ratio, ah*ratio), rotation=theta, stretch=True)
        self.icon(im, topper, tx, ty, 52*scale, rotation=angle+pi/2)

    def bubble(self, im, wish, x, y, k):
        self.art(im, "wish-thoughtBubble", _at(x, y, k, [-.82*74, -31, 1.32*74, 1.04*62]), stretch=True)
        self.icon(im, "wish-"+wish, x, y, k*36)


def _shell(im, x, y, w, h, color):
    path = ("M0,-0.34 C0.34,-0.64 1.06,-0.46 1,-0.08 "
            "C0.96,0.32 0.38,0.48 0,0.5 C-0.38,0.48 -0.96,0.32 -1,-0.08 "
            "C-1.06,-0.46 -0.34,-0.64 0,-0.34 Z")
    pts = _flatten(_paths(path), w/2, h, x, y)[0]
    ImageDraw.Draw(im).polygon(pts, fill=color, outline="#F4CF65", width=3)


def sheet(manifest, plate_dir, out_dir):
    """Render proofs with game-space anchors from the bundled art only."""
    out_dir = Path(out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)
    paths = []
    p = Painter(manifest)
    geometry, coverage = manifest["geometry"], manifest["coverage"]

    def save(im, name):
        path = out_dir / (name + ".png")
        im.convert("RGB").save(path)
        paths.append(path)

    moods = ("happy", "giggle", "sleepy", "yum", "celebrate", "blink")
    for first in (0, 6):
        im = _grid(6, 6, 200, 240, "From the bundle   /   mood swaps and closed-eye blink")
        for row, kind in enumerate(KINDS[first:first+6]):
            for col, mood in enumerate(moods):
                x, y = 100+200*col, 160+240*row
                p.fairy(im, kind, x, y, 2.1, mood)
                _label(im, x, y+91, kind + " / " + mood)
        save(im, f"moods-{first+1:02}-{first+6:02}")

    im = _grid(5, 12, 184, 156, "Every on-head accessory   /   bow, crown, flower, star clip, daenggi")
    for row, kind in enumerate(KINDS):
        for col, name in enumerate(ACCESSORIES):
            x, y = 92+184*col, 119+156*row
            p.fairy(im, kind, x, y, 1.35, acc=name, wings=True)
            _label(im, x, y+54, kind)
    save(im, "accessories")

    im = _grid(3, 4, 486, 308, "Same saved strokes  /  unmasked left, masked right  /  46 x 34 half-span at (0,10)")
    for i, kind in enumerate(KINDS):
        x, y = 243+486*(i%3), 184+308*(i//3)
        for dx, masked in [(-118, False), (118, True)]:
            p.fairy(im, kind, x+dx, y, 2.38, wings=masked)
        _label(im, x, y+124, kind)
    save(im, "wings-before-after")

    im = _grid(6, 12, 184, 198, "Call-site scale   /   seated .94, rider .68, salon 1.65, tea 1.72, rail .56, pinned design")
    for row, kind in enumerate(KINDS):
        for col, k in enumerate((.94, .68, 1.65, 1.72, .56, 1.4)):
            x, y = 92+184*col, 132+198*row
            pinned = col == 5
            p.fairy(im, kind, x, y, k, wings=True, pinned=pinned, acc="bow" if pinned else None,
                    wand=row % 5 if pinned else None)
            _label(im, x, y+73, kind)
    save(im, "call-site-scales")

    im = _grid(3, 2, 450, 420, "Station cutlines   /   back, seated fairy at .94, foreground")
    for i, spot in enumerate(SPOTS):
        x, y = 225+450*(i%3), 248+420*(i//3)
        p.station(im, spot, x, y, 2.5, KINDS[i])
        _label(im, x, y+169, spot[0])
    x, y = 1125, 661
    _shell(im, x, y, 220, 220, BERRY)
    _shell(im, x, y+2, 170, 170, PAPER)
    p.fairy(im, "heart", x, y+4, 1.72, acc="crown")
    _label(im, x, y+174, "Drawer tile / 1.72")
    save(im, "stations-tile")

    with Image.open(Path(plate_dir) / manifest["plates"]["berry"]) as plate:
        im = ImageOps.fit(plate.convert("RGBA"), (1024, 834))
    _shell(im, 512, 406, 824, 556, BERRY)
    _shell(im, 512, 406, 778, 512, PAPER)
    for i, spot in enumerate(SPOTS):
        p.station(im, spot, spot[1], spot[2], 1, KINDS[i])
    p.fairy(im, "silk", 421, 495, .96, wings=True, wand=0)
    p.bubble(im, "bubbles", 404, 388, 1)
    p.art(im, "scene-chandelier", [459, 229, 106, 84])
    save(im, "placement")

    im = _grid(3, 4, 526, 415, "Salon   /   canonical 248 x 184   /   live design behind tinted back hair")
    for i, kind in enumerate(KINDS):
        x, y = 263+526*(i%3), 226+415*(i//3)
        key = "wing-" + kind
        dest = p.art(im, key, _centered(x, y, 496, 368), stretch=True)
        design(im, (x, y), (248, 184), 1, p.items[key], dest, masked=True, items=p.items)
        dress = "M-14,-14 C-24,6 -32,26 -30,42 Q0,52 30,42 C32,26 24,6 14,-14 Z"
        d = ImageDraw.Draw(im)
        fabric, trim, emblem = SALON_COLORS[i]
        outline = tuple(round(c * .72) for c in bytes.fromhex(trim[1:]))
        d.polygon(_flatten(_paths(dress), 1.55, 1.55, x, y+10)[0], fill=fabric, outline=outline, width=4)
        d.rounded_rectangle(_bounds(_at(x, y+10, 1.55, [-15, 2, 30, 10])), radius=8, fill=trim)
        for side in (-15, 1):
            d.ellipse(_bounds(_at(x, y+10, 1.55, [side, -1, 14, 12])), fill=emblem, outline=outline, width=2)
        cy = y+10-32*1.55
        tint = p.items["fairy-"+kind]["hairTint"]
        d.ellipse(_bounds(_at(x, cy, 1.55, [-23, -31, 46, 52])), fill=tint)
        p.art(im, "hair-"+HAIR[i], _at(x, cy, 1.55, [-32, -37, 64, 54]), tint=tint)
        p.accessory(im, "starClip", x, cy, 1.55)
        _label(im, x, y+195, kind)
    save(im, "salon")

    im = _grid(5, 1, 284, 655, "Five wand sets   /   tray, composed at 1.65, held at .34 with .94 fairy")
    for i in range(5):
        x = 142 + i*284
        for j, prefix in enumerate(("topper", "shaft", "ribbon")):
            key = sorted(coverage[prefix])[i]
            p.icon(im, key, x+(j-1)*88, 84, 64)
            _label(im, x+(j-1)*88, 131, key.split("-")[1])
        p.wand(im, i, (x+12, 218), (x-18, 456), 1.65)
        p.fairy(im, KINDS[i], x-12, 584, .94, wand=i, wings=True)
    save(im, "wands")

    im = _grid(4, 2, 230, 184, "Compact wish icons   /   thought bubble and tail")
    for i, key in enumerate(coverage["wish"]):
        if key == "wish-thoughtBubble":
            continue
        x, y = 132+230*(i%4), 111+184*(i//4)
        p.bubble(im, key.split("-")[1], x, y, 2)
        _label(im, x-17, y+72, key)
    save(im, "wishes")

    im = _grid(6, 2, 204, 227, "Finds   /   1.8x detail and 100-point sticker box")
    for i, key in enumerate(coverage["find"]):
        x = 102+204*i
        p.icon(im, key, x, 136, 180)
        _label(im, x, 233, key)
        p.icon(im, key, x, 360, 100)
    save(im, "finds")

    keys = [key for cat in ("stationIcon", "tool", "stamp", "acc", "tea", "treat", "sugarStar", "teapot")
            for key in coverage[cat]]
    im = _grid(5, (len(keys)+4)//5, 174, 138, "Trays and icons   /   selected brush and glitter color, saved stamp tint")
    for i, key in enumerate(keys):
        x, y = 87+174*(i%5), 90+138*(i//5)
        tint = "#74B3E0" if key.startswith(("stamp-", "tool-")) else None
        p.icon(im, key, x, y, 94, tint=tint)
        _label(im, x, y+54, key)
    save(im, "trays")

    # Deliberately compare baked static props with live geometry. The guides
    # show why the table, mirror, carousel and cup remain code-driven.
    im = _grid(2, 2, 540, 345, "Static prop fit study   /   not used as replacements for live interactions")
    for i, key in enumerate(("scene-teaTableSurface", "scene-wingSalonMirror", "scene-carousel", "tea-cupPlate")):
        x, y = 270+540*(i%2), 182+345*(i//2)
        p.art(im, key, _centered(x, y, 500, 264))
        _label(im, x, y+147, key)
    save(im, "props")

    im = Image.new("RGBA", (1024, 834), WASH)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((108, 122, 936, 658), 120, fill=PAPER, outline=BERRY, width=6)
    p.fairy(im, "peach", 332, 342, 1.72, "yum", "flower", True)
    for nectar in ("rosePetal", "moonberry", "sunflowerHoney", "jadeMint"):
        p.icon(im, "teapot-"+nectar, *geometry[nectar], 94)
    d.ellipse((194, 428, 830, 586), fill=WASH, outline=BERRY, width=5)
    d.ellipse((580, 462, 716, 514), fill=PAPER, outline="#74B3E0", width=4)
    p.icon(im, "treat-berryTart", 648, 476, 65)
    d.rounded_rectangle((423, 436, 521, 510), radius=26, fill=PAPER, outline=BERRY, width=3)
    d.ellipse((423, 427, 521, 454), fill="#8EC7BA", outline=BERRY, width=3)
    p.icon(im, "sugarStar-sunbeam", 464, 438, 22)
    p.icon(im, "tea-serveBell", 825, 559, 65)
    _label(im, 512, 735, "Tea positions   /   code vessel and table shown as guides")
    save(im, "tea")
    return paths
