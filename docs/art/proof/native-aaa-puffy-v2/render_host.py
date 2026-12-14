"""Replay catalog PNGs, actual v2 layout, and a fixed native-math 22-strip peel.

Run with Python 3.10+/Pillow from this checkout. The result is a host image.
"""
import argparse
import hashlib
import json
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parents[4]
ASSETS = ROOT / "App/Resources/Games/PuffyContent"
OUT = Path(__file__).with_name("puffy-v2-host-viewport.jpg")
CATALOG = json.loads((ASSETS / "catalog.json").read_text(encoding="utf-8"))
PRINCESS = next(x for x in CATALOG["boards"] if x["id"] == "princess")
SLOTS = (7, 9, 8, 2)
BG = "#FFF2DE"
INK = "#513740"
SILHOUETTE = "#AD928A"


def fnt(size, bold=False):
    names = (["DejaVuSans-Bold.ttf", "Arial Bold.ttf", "C:/Windows/Fonts/arialbd.ttf"] if bold
             else ["DejaVuSans.ttf", "arial.ttf", "C:/Windows/Fonts/arial.ttf"])
    for path in names:
        try:
            return ImageFont.truetype(path, size)
        except OSError:
            pass
    raise RuntimeError("Install Arial or DejaVu Sans")


def verify():
    boards = CATALOG["boards"]
    assert CATALOG["version"] == 1 and len(boards) == len({b["id"] for b in boards}) == 12
    assert all(sorted(s["id"] for s in b["stickers"]) == list(range(12)) for b in boards)
    q = [(b["scene"],(1800,1350),False) for b in boards]
    q += [(s["image"],(384,384),True) for b in boards for s in b["stickers"]]
    local = {f.relative_to(ASSETS).as_posix() for f in ASSETS.rglob("*.png")}
    assert len(q) == len(local) == 156 and local == {f for f,_,_ in q}
    hashes = set()
    total = 0
    for name,size,alpha in q:
        path = ASSETS/name
        with Image.open(path) as im:
            assert im.format == "PNG" and im.size == size, name
            extrema = im.convert("RGBA").getchannel("A").getextrema()
            assert extrema == ((0,255) if alpha else (255,255)), name
        with Image.open(path) as im:
            im.verify()
        data = path.read_bytes()
        hashes.add(hashlib.sha256(data).digest())
        total += len(data)
    assert len(hashes) == 156
    print(f"12 boards; 144 stickers; 156 distinct validated PNGs, {total} source bytes")


def dims(w,h):
    button = min(72,max(44,math.floor((h-40)/6)))
    dock = max(64,min(168,w*.17,h*.236))
    row = (h-button-12)/4
    target = max(44,min(row,dock-4))
    sheet = w-dock
    left = button+14
    spread = max(1,sheet-left-3)
    return button,dock,row,target*.97,sheet,left,spread


def asset(sticker):
    with Image.open(ASSETS/sticker["image"]) as im:
        return im.convert("RGBA")


def mask_image(png, opacity=1):
    out = Image.new("RGBA",png.size,SILHOUETTE)
    out.putalpha(png.getchannel("A").point(lambda x: round(x*opacity)))
    return out


def paste_center(canvas, sticker, x,y):
    canvas.alpha_composite(sticker, (round(x-sticker.width/2),round(y-sticker.height/2)))


def roll(png, side, p):
    """Hold at the right edge, axis=0, progress=.57, no translation/pull."""
    w = max(1,round(side*2))
    d = round(w*1.6)
    out = Image.new("RGBA",(d,d))
    face = png.resize((w,w), Image.Resampling.LANCZOS)
    back = mask_image(face)
    h = math.sin(math.pi*p)
    front = .48 - .88 * p*p*(3-2*p)
    angle = h*2.68
    arc_limit = .23

    def projected(x):
        distance = x-front
        if distance <= 0 or angle <= .001:
            return x
        arc = min(distance,arc_limit)
        return front + math.sin(angle*arc/arc_limit)*arc_limit/angle + max(0,distance-arc_limit)*math.cos(angle)

    strip = w*1.44/22
    for i in range(22):
        u = (i-11)*strip
        a,b = projected(u/w)*w, projected((u+strip)/w)*w
        slope = (b-a)/strip
        if abs(slope) <= .002:
            continue
        left = max(0,math.floor(d/2+min(a,b)-.7))
        right = min(d,math.ceil(d/2+max(a,b)+.7))
        if right <= left:
            continue
        image = (back if slope < 0 else face).transform(
            (right-left,d),Image.Transform.AFFINE,
            (1/slope,0,(left-d/2-a)/slope+u+w/2,0,1,w/2-d/2),Image.Resampling.BICUBIC)
        light = -.28*(1-abs(slope)) if slope < 0 else .34*(1-slope)
        if abs(light) > .01:
            channels = image.split()
            image = Image.merge("RGBA",tuple(c.point(lambda x: round(max(0,min(255,x+255*light)))) for c in channels[:3])+(channels[3],))
        out.alpha_composite(image, (left,0))
    return out.resize((round(d/2),round(d/2)),Image.Resampling.LANCZOS)


def stage(w,h,state):
    button,dock,row,side,sheet,left,spread = dims(w,h)
    byid = {p["id"]:p for p in PRINCESS["stickers"]}
    board = Image.new("RGBA",(w,h),"#"+PRINCESS["sheetColor"])
    with Image.open(ASSETS/PRINCESS["scene"]) as image:
        fit = ImageOps.fit(image.convert("RGBA"),(round(sheet),h),Image.Resampling.LANCZOS,centering=(.5,.5))
        board.alpha_composite(fit)
    draw = ImageDraw.Draw(board)
    draw.rectangle((round(sheet),0,round(sheet)+2,h),fill="#FDF8EE")

    def placed(id):
        p = byid[id]
        ratio = min(1.65,max(.65,p["side"]*min(spread,h)/side))
        margin = min(math.ceil(side*ratio/math.sqrt(2))+2,min(spread,h)/2)
        x = max(left+margin,min(left+spread-margin,left+p["x"]*spread))
        y = max(margin,min(h-margin,p["y"]*h))
        s = round(side*ratio)
        paste_center(board,asset(p).resize((s,s),Image.Resampling.LANCZOS),x,y)

    seated = (7,9,8,2,4,11) if state == "seated" else ()
    for i,id in enumerate(SLOTS):
        pad = 6+(i+.5)*row
        x = sheet+dock/2
        source = asset(byid[id])
        image = source.resize((round(side),round(side)),Image.Resampling.LANCZOS)
        if id in seated or (state=="peel" and i==0):
            paste_center(board,mask_image(image,.56),x,pad)
            if state=="peel":
                paste_center(board,roll(source,side,.57),x,pad)
        else:
            paste_center(board,image,x,pad)
    for id in seated:
        placed(id)
    print(f"{w}x{h}, scenery {sheet:.2f}x{h}, dock {dock:.2f}, target {side/.97:.2f}, {state}")
    return board


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check",action="store_true")
    if parser.parse_args().check:
        verify()
        return
    verify()
    canvas=Image.new("RGBA",(1789,1041),BG)
    painter=ImageDraw.Draw(canvas)
    painter.text((24,19),"Puffy Stickers v2 · Princess Castle",font=fnt(38,True),fill=INK)
    painter.text((26,76),"HOST SOURCE REPLAY  •  Actual catalog PNGs and native geometry  •  Not an iOS screenshot",font=fnt(23),fill=INK)
    cards=((25,157,1024,768,"seated","3 · Seated page · landscape iPad 1,024 × 768 pt"),
           (1095,157,667,375,"sheet","1 · Sheet · landscape iPhone SE 667 × 375 pt"),
           (1095,587,667,375,"peel","2 · Held edge at 57% · same landscape iPhone SE"))
    for ox,oy,w,h,state,title in cards:
        painter.text((ox,oy-37),title,font=fnt(24,True),fill=INK)
        canvas.alpha_composite(stage(w,h,state),(ox,oy))
        painter.rectangle((ox-1,oy-1,ox+w,oy+h),outline=INK)
    painter.text((25,970),"Panels use true relative point sizes, zero-inset fixtures, aspect-fill scenery and original PNG alpha.",font=fnt(21),fill=INK)
    painter.text((25,1003),"Pictorial native chrome and interaction timing are not shown. Curl lighting is a host approximation.",font=fnt(20),fill=INK)
    canvas.convert("RGB").save(OUT,quality=88,subsampling=0,optimize=True)


if __name__ == "__main__":
    main()
