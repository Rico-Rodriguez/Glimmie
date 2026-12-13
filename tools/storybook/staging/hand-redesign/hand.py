"""Sample only. Coordinates use CloseHand space, with a single cubic silhouette."""
import json
import math
import re
from pathlib import Path

from PIL import Image, ImageColor, ImageDraw

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]
OUT = HERE / "sheets"
PAPER, COCOA = "#FDF8EE", "#5B534C"
SKINS = json.loads((ROOT / "App/Resources/Games/DressUp/dressup.json").read_text("utf8"))["palettes"]["skin"]
BEAUTY = (ROOT / "App/Sources/Games/DressUp/Beauty.swift").read_text("utf8")
POLISH = re.findall(r"#[0-9A-F]{6}", BEAUTY.split("static let polish = [")[1].split("]")[0])
MATCH = (None, "#8E9ED6", None, "#D4829C", "#D4829C")
BARE = (None,) * 5

# Wrist, outer thumb, web, index through little finger, heel of palm.
CONTOUR = """
210 760
213 648 224 587 190 540
172 515 141 494 120 448
104 413 89 385 64 351
47 328 52 306 70 294
89 281 108 288 124 308
142 330 148 349 163 366
177 382 190 375 187 353
181 303 166 239 163 191
163 163 177 144 201 142
226 140 241 158 244 185
248 221 250 253 255 289
257 302 266 301 266 288
267 244 264 191 266 150
268 121 283 103 308 103
334 103 349 123 349 151
349 201 347 241 348 286
348 298 357 300 359 286
363 248 365 217 368 179
370 153 386 134 410 136
435 138 447 158 445 187
442 231 436 266 435 309
434 343 443 345 448 315
452 291 454 271 459 246
464 221 479 208 498 212
519 216 527 234 522 260
514 304 500 348 494 398
487 454 473 488 450 522
417 571 423 621 427 760
"""
# The underside is one warm plane along the little finger and wrist.
# Small tapered returns under the finger pads soften the three webs.
PLANES = [
    """406 762 402 605 394 567 430 514
       461 469 469 432 476 382 484 321 530 238 500 209
       560 196 552 484 543 760""",
    """222 146 245 175 226 270 264 299
       256 258 252 159 222 146""",
    """329 107 351 142 316 266 355 298
       361 241 363 115 329 107""",
    """430 141 450 175 393 301 442 337
       448 268 462 155 430 141""",
    """57 314 58 345 96 368 123 426
       150 483 154 492 181 530 97 495 27 348 57 314""",
]

# Centre, width, length, rotation in degrees. Short, broad nail beds.
NAILS = [(94, 330, 38, 33, -37), (204, 182, 40, 35, -6),
         (308, 144, 41, 36, 0), (406, 176, 39, 34, 5), (491, 247, 33, 29, 13)]
BED = """0 -1  .76 -1 1 -.86 1 -.17  1 .62 .69 1 0 1
         -.69 1 -1 .62 -1 -.17  -1 -.86 -.76 -1 0 -1"""


def curve(data):
    numbers = list(map(float, data.split()))
    assert len(numbers) % 6 == 2
    x, y = numbers[:2]
    points = [(x, y)]
    for i in range(2, len(numbers), 6):
        a, b, c, d, e, f = numbers[i:i + 6]
        for j in range(1, 41):
            t = j / 40
            u = 1 - t
            points.append((u**3*x + 3*u*u*t*a + 3*u*t*t*c + t**3*e,
                           u**3*y + 3*u*u*t*b + 3*u*t*t*d + t**3*f))
        x, y = e, f
    return points


def local(i, u, v):
    x, y, w, h, angle = NAILS[i]
    a = math.radians(angle)
    return (x + (u*w*math.cos(a) - v*h*math.sin(a))/2,
            y + (u*w*math.sin(a) + v*h*math.cos(a))/2)


def target(x, y):
    # Independent of nail size. Resolve overlapping fingertip targets by proximity.
    distance, i = min((math.hypot(cx-x, cy-y), i) for i, (cx, cy, *_) in enumerate(NAILS))
    return i if distance <= 48 else None


def mix(a, b, fraction):
    return tuple(round(x*(1-fraction)+y*fraction) for x, y in zip(a, b))


def mask(size, path):
    result = Image.new("L", size)
    ImageDraw.Draw(result).polygon(path, fill=255)
    return result


def paint(size, i, color, state, scale, origin=(0, 0)):
    # Oversized wet strokes and stickers all pass through the same final mask.
    def at(u, v):
        return tuple(round((p-o)*scale) for p, o in zip(local(i, u, v), origin))
    path = [at(u, v) for u, v in curve(BED)]
    coverage = mask(size, path)
    layer = Image.new("RGBA", size)
    brush = ImageDraw.Draw(layer)
    if color:
        if state == "wet":
            end = at(-.28, -.24)
            r = round(NAILS[i][2]*.32*scale)
            brush.line([at(-.28, 2), end], color, 2*r)
            x, y = end
            brush.ellipse((x-r, y-r, x+r, y+r), color)
        else:
            brush.rectangle((0, 0, *size), color)
        if state == "decorated":
            star = [at(.61*math.cos(j*math.pi/5-math.pi/2)*(1 if j%2 == 0 else .5),
                       .68*math.sin(j*math.pi/5-math.pi/2)*(1 if j%2 == 0 else .5))
                    for j in range(10)]
            brush.polygon(star, "#F4CF65")
            for u, v in [(-.72, -.54), (.78, .35), (.37, -.74)]:
                x, y = at(u, v)
                r = 2*scale
                brush.ellipse((x-r, y-r, x+r, y+r), PAPER)
    return path, coverage, Image.composite(layer, Image.new("RGBA", size), coverage)


def hand(tone, colors=BARE, state="finished", scale=3, region=(0, 0, 600, 760)):
    left, top, width, height = region
    size = (width*scale, height*scale)
    skin = ImageColor.getrgb(SKINS[tone])
    shade = tuple(round(x*m) for x, m in zip(skin, (.92, .87, .80)))
    edge = mix(shade, ImageColor.getrgb(COCOA), .53)
    bare = mix(skin, (255, 209, 219), .55)
    def path(data):
        return [(round((x-left)*scale), round((y-top)*scale)) for x, y in curve(data)]
    line = path(CONTOUR)
    body = mask(size, line)
    canvas = Image.new("RGBA", size, skin)
    draw = ImageDraw.Draw(canvas)
    for plane in PLANES:
        draw.polygon(path(plane), shade)
    canvas.putalpha(body)
    draw.line(line, edge, round(3.5*scale), joint="curve")
    for i, color in enumerate(colors):
        boundary, bed, coat = paint(size, i, color, state, scale, (left, top))
        canvas.paste(bare, mask=bed)
        canvas.alpha_composite(coat)
        draw.line(boundary, mix(edge, (178, 96, 122), .3), 2*scale, joint="curve")
    return canvas


def proof(tone, colors=BARE, state="finished", dimensions=(520, 650)):
    art = hand(tone, colors, state)
    return art.crop((120, 210, 1680, 2160)).resize(dimensions, Image.Resampling.BOX)
