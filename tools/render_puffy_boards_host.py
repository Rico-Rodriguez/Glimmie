"""Render new catalog PNGs in the current native Puffy geometry, not iOS."""
import argparse
import hashlib
import json
import math
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont,ImageOps

ROOT=Path(__file__).resolve().parents[1]
ART=ROOT/"App/Resources/Games/PuffyContent"
OUT=ROOT/"docs/art/proof/native-aaa-puffy-boards/puffy-boards-host.jpg"
IDS=("princess-garden","unicorn-cloud")


def font(n):
    for k in ("DejaVuSans.ttf","C:/Windows/Fonts/arial.ttf"):
        try:
            return ImageFont.truetype(k,n)
        except OSError:
            pass
    raise RuntimeError("Arial or DejaVu Sans required")


def validate():
    catalog=json.loads((ART/"catalog.json").read_text(encoding="utf-8"))
    assert catalog["version"]==1 and len(catalog["boards"])==14
    boards={b["id"]:b for b in catalog["boards"]}
    hashes=set()
    for b in boards.values():
        assert sorted(s["id"] for s in b["stickers"])==list(range(12))
        files=[(b["scene"],(1800,1350),(255,255))]
        files.extend((s["image"],(384,384),(0,255)) for s in b["stickers"])
        for name,size,alpha in files:
            p=ART/name
            with Image.open(p) as im:
                assert im.format=="PNG" and im.size==size and im.convert("RGBA").getchannel("A").getextrema()==alpha,name
            hashes.add(hashlib.sha256(p.read_bytes()).digest())
    assert len(hashes)==182
    print("14 boards, 168 stickers and 182 distinct PNGs decoded; canonical art and alpha verified")
    return boards


def layout(w,h):
    tools=7 if h>=320 else 6
    button=min(72,max(44,math.floor((h-36)/tools)))
    dock=max(64,min(168,w*.17,h*.236))
    row=(h-button-12)/4
    side=max(44,min(row,dock-4))*.97
    scenery=w-dock
    left=button+14
    spread=max(1,scenery-left-3)
    return button,dock,row,side,scenery,left,spread


def stamp(image,src,x,y,side):
    a=src.resize((round(side),round(side)),Image.Resampling.LANCZOS)
    image.alpha_composite(a,(round(x-a.width/2),round(y-a.height/2)))


def paste_board(b,w,h):
    _,dock,row,side,scenery,left,spread=layout(w,h)
    tile=Image.new("RGBA",(w,h),"#"+b["sheetColor"])
    with Image.open(ART/b["scene"]) as im:
        tile.alpha_composite(ImageOps.fit(im.convert("RGBA"),(round(scenery),h),Image.Resampling.LANCZOS))
    ImageDraw.Draw(tile).rectangle((round(scenery),0,round(scenery)+2,h),fill="#FDF8EE")
    byid={s["id"]:s for s in b["stickers"]}
    first=(4,5,6,7)  # Second raster bank, with the authored hero in slot 7.
    seated=(5,7)
    for i,id in enumerate(first):
        p=byid[id]
        with Image.open(ART/p["image"]) as im:
            src=im.convert("RGBA")
        if id in seated:
            silhouette=Image.new("RGBA",src.size,"#AD928A")
            silhouette.putalpha(src.getchannel("A").point(lambda a:round(a*.56)))
            stamp(tile,silhouette,scenery+dock/2,6+(i+.5)*row,side)
            scale=min(1.65,max(.65,p["side"]*min(spread,h)/side))
            margin=min(math.ceil(side*scale/math.sqrt(2))+2,min(spread,h)/2)
            x=max(left+margin,min(left+spread-margin,left+p["x"]*spread))
            y=max(margin,min(h-margin,p["y"]*h))
            stamp(tile,src,x,y,side*scale)
        else:
            stamp(tile,src,scenery+dock/2,6+(i+.5)*row,side)
    return tile


def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--check",action="store_true")
    args=ap.parse_args()
    boards=validate()
    assert set(IDS)<=boards.keys()
    source=(ROOT/"App/Sources/Games/PuffyStickers/PuffyStickerContact.swift").read_text(encoding="utf-8")
    for phrase in ("size.height >= 320","(size.height - 36) / toolCount","size.height * 0.236","targetSide * 0.97","let rail = button + 14"):
        assert phrase in source,phrase
    if args.check:
        return
    image=Image.new("RGB",(1688,1680),"#FFF4E1")
    draw=ImageDraw.Draw(image)
    def title(x,y,text,n):
        draw.text((x,y),text,fill="#513740",font=font(n))
    title(22,18,"Two new Puffy boards: Princess Garden and Unicorn Cloud",34)
    title(22,65,"HOST SOURCE REPLAY • Original production PNGs • Not an iOS screenshot",22)
    for i,(id,name) in enumerate(zip(IDS,("Princess Garden","Unicorn Cloud"))):
        top=114+i*752
        for x,w,h,viewport in ((22,1024,768,"iPad"),(930,667,375,"iPhone SE")):
            title(x,top,f"{name} · {viewport} {w} × {h} pt",22)
            stage=paste_board(boards[id],w,h)
            image.paste(stage.resize((round(w*.84),round(h*.84)),Image.Resampling.LANCZOS),(x,top+35))
    title(22,1611,"Equal-scale zero-inset landscape boxes. Production art/cutout alpha and sheet geometry replayed.",20)
    title(22,1642,"Selected placements are fixtures; native controls, live input, color management, timing and haptics not captured.",20)
    OUT.parent.mkdir(parents=True,exist_ok=True)
    image.save(OUT,"JPEG",quality=88,optimize=True)
    print(f"{OUT.relative_to(ROOT)}: {image.width}×{image.height}, {OUT.stat().st_size} bytes")


if __name__=="__main__":
    main()
