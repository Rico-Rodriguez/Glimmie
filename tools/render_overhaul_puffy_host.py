"""New production Puffy raster board inside source-derived viewport geometry."""
import argparse
import hashlib
import json
import math

from PIL import Image, ImageDraw, ImageOps
from render_puffy_boards_host import ART, ROOT, font, layout, stamp

OUT=ROOT/"docs/art/proof/native-aaa-overhaul-home-puffy/moonlit-library-host.jpg"
VIEWS=((1024,768,"iPad"),(667,375,"iPhone SE"))


def board_data():
    data=json.loads((ART/"catalog.json").read_text(encoding="utf-8"))
    matches=[b for b in data["boards"] if b["id"]=="moonlit-library"]
    assert len(matches)==1, "actual production Moonlit Library is required"
    b=matches[0]
    assert sorted(s["id"] for s in b["stickers"])==list(range(12))
    paths=[(b["scene"],(1800,1350),(255,255))]
    paths.extend((s["image"],(384,384),(0,255)) for s in b["stickers"])
    hashes=set()
    for rel,size,alpha in paths:
        path=ART/rel
        assert "moonlit-library/" in rel
        with Image.open(path) as im:
            assert im.format=="PNG" and im.size==size
            assert im.convert("RGBA").getchannel("A").getextrema()==alpha
        hashes.add(hashlib.sha256(path.read_bytes()).digest())
    assert len(hashes)==13
    return b


def pane(b,w,h):
    _,dock,row,side,scenery,left,spread=layout(w,h)
    safe=Image.new("RGBA",(w,h),"#"+b["sheetColor"])
    with Image.open(ART/b["scene"]) as im:
        safe.alpha_composite(ImageOps.fit(im.convert("RGBA"),(round(scenery),h),Image.Resampling.LANCZOS))
    ImageDraw.Draw(safe).rectangle((round(scenery),0,round(scenery)+2,h),fill="#FDF8EE")
    items={s["id"]:s for s in b["stickers"]}
    order=b.get("order",list(range(12)))
    bank=order[:4]
    assert len(bank)==4
    # Fixture uses two suggestions in the displayed sheet bank (zero rotation).
    for i,item in enumerate(bank):
        info=items[item]
        with Image.open(ART/info["image"]) as im:
            piece=im.convert("RGBA")
        x,y=scenery+dock/2,6+(i+.5)*row
        if i in (0,1):
            hole=Image.new("RGBA",piece.size,"#AD928A")
            hole.putalpha(piece.getchannel("A").point(lambda a:round(a*.56)))
            stamp(safe,hole,x,y,side)
            scale=min(2.10,max(.65,info["side"]*min(spread,h)/side))
            margin=min(math.ceil(side*scale/math.sqrt(2))+2,min(spread,h)/2)
            x=min(left+spread-margin,max(left+margin,left+spread*info["x"]))
            y=min(h-margin,max(margin,h*info["y"]))
            stamp(safe,piece,x,y,side*scale)
        else:
            stamp(safe,piece,x,y,side)
    return safe


def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--check",action="store_true")
    b=board_data()
    path=ROOT/"App/Sources/Games/PuffyStickers/PuffyStickerContact.swift"
    source=path.read_text(encoding="utf-8")
    for phrase in ("(size.height - 36) / toolCount","size.height * 0.236","targetSide * 0.97","let rail = button + 14"):
        assert phrase in source,phrase
    stages=[pane(b,w,h) for w,h,_ in VIEWS]
    print("New production Moonlit Library; 12 alpha cutouts + scene verified; two native point-box geometries")
    if ap.parse_args().check:
        return
    canvas=Image.new("RGB",(1776,931),"#FFF4E1")
    d=ImageDraw.Draw(canvas)
    def label(x,y,s,n):
        d.text((x,y),s,font=font(n),fill="#513740")
    label(24,18,"Puffy Sticker • Moonlit Library",34)
    label(24,62,"HOST SOURCE REPLAY • new production board and PNGs • not an iOS screenshot",21)
    for x,(w,h,kind),stage in zip((24,1072),VIEWS,stages):
        label(x,98,f"{kind} landscape • {w} × {h} pt",22)
        canvas.paste(stage,(x,132))
    label(1072,560,"Source board crop and physical sheet",23)
    label(1072,601,"Two seated fixtures; exact native PNG alpha holes.",18)
    label(1072,635,"All other controls and live gestures omitted.",18)
    label(1072,669,"Exact relative point boxes, zero assumed safe insets.",18)
    OUT.parent.mkdir(parents=True,exist_ok=True)
    canvas.save(OUT,"JPEG",quality=88,optimize=True)
    print(OUT.relative_to(ROOT),OUT.stat().st_size,hashlib.sha256(OUT.read_bytes()).hexdigest())


if __name__=="__main__":
    main()
