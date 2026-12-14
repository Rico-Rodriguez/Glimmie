"""Replay the new native mannequin artwork, seated outfits and viewport proportions.

Requires Python 3.10+ and Pillow. No generated approximation of production
assets; not an iOS screenshot, gesture trace, screen test or device measurement.
"""
import argparse
import hashlib
import json
import math
import re

from PIL import Image, ImageDraw
from render_puffy_boards_host import ART, ROOT, font, layout, stamp

OUT=ROOT/"docs/art/proof/native-aaa-overhaul-puffy-mannequin/mannequin-courts-host.jpg"
IDS=("sun-court","moon-court")
VIEWS=((1024,768,"iPad"),(667,375,"iPhone SE"))
ORDER=(4,0,6,8,10,2)  # Directly put on hair, dress, shoes, wand, necklace, crown.


def boards():
    data=json.loads((ART/"catalog.json").read_text(encoding="utf-8"))
    out={b["id"]:b for b in data["boards"] if b["id"] in IDS}
    assert set(out)==set(IDS), "both new runtime boards are required"
    source=(ROOT/"App/Sources/Games/PuffyStickers/PuffyMannequinSnap.swift").read_text(encoding="utf-8")
    frame=(ROOT/"App/Sources/Games/PuffyStickers/PuffyStickerContact.swift").read_text(encoding="utf-8")
    room=(ROOT/"App/Sources/Games/PuffyStickers/PuffyStickerRoom.swift").read_text(encoding="utf-8")
    for literal in ("available.width * 0.75","height * 4 / 3","target.side * Double(spread.height / stickerSide)"):
        assert literal in frame,literal
    for literal in ("book.mannequin ? book.spread : r","Color(hex: page.dock)","rotation: target == nil ? session.rotation : 0"):
        assert literal in room,literal
    zones=re.findall(r"case (\d+), (\d+): return Zone\(x: ([\d.]+), y: ([\d.]+), radiusX: [\d.]+, radiusY: [\d.]+, side: ([\d.]+)\)",source)
    anchors={int(k):(float(x)/1200,float(y)/900,float(s)) for a,b,x,y,s in zones for k in (a,b)}
    assert len(anchors)==12
    seen={}
    for key,b in out.items():
        assert sorted(s["id"] for s in b["stickers"])==list(range(12))
        for piece in b["stickers"]:
            assert all(math.isclose(piece[k],n,abs_tol=.001) for k,n in zip(("x","y","side"),anchors[piece["id"]])),piece
        assets=[(b["scene"],(1800,1350),(255,255))]
        assets.extend((s["image"],(384,384),(0,255)) for s in b["stickers"])
        for rel,size,alpha in assets:
            assert rel.startswith(key+"/"),rel
            p=ART/rel
            with Image.open(p) as im:
                assert im.format=="PNG" and im.size==size
                assert im.convert("RGBA").getchannel("A").getextrema()==alpha,rel
            seen.setdefault(hashlib.sha256(p.read_bytes()).digest(),[]).append(rel)
    assert sum(map(len,seen.values()))==26
    assert len(seen)==26
    return out


def fitted(left,w,h):
    width=min(w,h*4/3)
    height=width*3/4
    return left+(w-width)/2,(h-height)/2,width,height


def target_view(b,w,h):
    button,dock,row,side,scenery,left,spread=layout(w,h)
    tile=Image.new("RGBA",(w,h),"#"+b["sheetColor"])
    draw=ImageDraw.Draw(tile)
    draw.rectangle((round(scenery),0,w,h),fill="#"+b["sheetColor"])
    draw.rectangle((round(scenery),0,round(scenery)+2,h),fill="#FDF8EE")
    fx,fy,fw,fh=fitted(left,spread,h)
    with Image.open(ART/b["scene"]) as im:
        scaled=im.convert("RGBA").resize((round(fw),round(fh)),Image.Resampling.LANCZOS)
        tile.alpha_composite(scaled,(round(fx),round(fy)))
    by_id={s["id"]:s for s in b["stickers"]}
    seated=tuple(i+(b["id"]=="moon-court") for i in ORDER)
    for item in seated:
        info=by_id[item]
        visual_side=info["side"]*fh
        inset=min(math.ceil(visual_side/math.sqrt(2))+2,min(fw,fh)/2)
        xx=fx+min(fw-inset,max(inset,info["x"]*fw))
        yy=fy+min(fh-inset,max(inset,info["y"]*fh))
        with Image.open(ART/info["image"]) as im:
            stamp(tile,im.convert("RGBA"),xx,yy,visual_side)
    for i,item in enumerate(range(4)):
        with Image.open(ART/by_id[item]["image"]) as im:
            face=im.convert("RGBA")
        if item in seated:
            hole=Image.new("RGBA",face.size,"#AD928A")
            hole.putalpha(face.getchannel("A").point(lambda a:round(a*.56)))
            face=hole
        stamp(tile,face,scenery+dock/2,6+(i+.5)*row,side)
    return tile


def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--check",action="store_true")
    data=boards()
    records={(k,w):target_view(data[k],w,h) for k in IDS for w,h,_ in VIEWS}
    print("2 original mannequin court scenes, 24 playable wearables in two sheets, 4 viewport poses")
    if ap.parse_args().check:
        return
    img=Image.new("RGB",(1668,1664),"#FFF4E1")
    d=ImageDraw.Draw(img)
    def label(x,y,mark,n):
        d.text((x,y),mark,font=font(n),fill="#513740")
    label(24,18,"Puffy Sticker • dress the princess",36)
    label(24,66,"HOST SOURCE REPLAY • original production art • not iOS screenshots",22)
    for idx,(key,name) in enumerate(zip(IDS,("Sun Court","Moon Court"))):
        start=113+idx*745
        for x,(w,h,device) in zip((24,998),VIEWS):
            label(x,start,f"{name} • {device} {w} × {h} pt",22)
            sm=.91
            img.paste(records[key,w].resize((round(w*sm),round(h*sm)),Image.Resampling.LANCZOS),(x,start+32))
        label(998,start+413,"Six separate glossy PNGs seated in body zones.",19)
        label(998,start+445,"Actual production mannequin and unicorn scenery.",19)
        label(998,start+477,"Shown after dressing; stock holes use native cutout alpha.",18)
    label(24,1624,"Equal relative point scales, zero-inset viewport fixtures. Live Apple controls, motion, sound and haptics not captured.",18)
    OUT.parent.mkdir(parents=True,exist_ok=True)
    img.save(OUT,"JPEG",quality=88,optimize=True)
    print(OUT.relative_to(ROOT),img.size,OUT.stat().st_size,hashlib.sha256(OUT.read_bytes()).hexdigest())


if __name__=="__main__":
    main()
