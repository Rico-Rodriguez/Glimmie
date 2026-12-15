"""Three actual native dense Puffy states at iPad and iPhone point proportions.

Pillow composites deployed scene/cutout PNGs using native spread and dock
geometry. It is source replay, not iOS rendering or hardware evidence.
"""
import argparse
import hashlib
import json
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageOps
from render_puffy_boards_host import ART, ROOT, font, stamp

OUT=ROOT/"docs/art/proof/native-aaa-puffy-irl-dense/puffy-dense-host.jpg"
SIZES=((1024,768,"iPad"),(667,375,"iPhone SE"))
DRESS_ORDER=(0,6,4,10,8,2,13,14)
SPEC=("sun-court","fern-brook","bonbon-salon")


def catalog():
    docs=json.loads((ART/"catalog.json").read_text(encoding="utf-8"))
    data={b["id"]:b for b in docs["boards"]}
    assert set(SPEC)<=data.keys()
    for key in SPEC:
        b=data[key]
        pieces=b["stickers"]
        assert 15<=len(pieces)<=25 and [v["id"] for v in pieces]==list(range(len(pieces))),key
        rgba_shapes=0
        with Image.open(ART/b["scene"]) as scene:
            assert scene.size==(1800,1350) and scene.format=="PNG"
        for s in pieces:
            path=ART/s["image"]
            assert path.is_file(),s
            with Image.open(path) as image:
                assert image.format=="PNG" and image.size==(384,384),path
                a=image.convert("RGBA").getchannel("A")
                assert a.getextrema()==(0,255) and a.getbbox()!=(0,0,*a.size),path
                rgba_shapes+=1
        assert rgba_shapes==len(pieces)
    source=(ROOT/"App/Sources/Games/PuffyStickers/PuffyStickerContact.swift").read_text(encoding="utf-8")
    room=(ROOT/"App/Sources/Games/PuffyStickers/PuffyStickerRoom.swift").read_text(encoding="utf-8")
    for key in ("(size.height - 16) / CGFloat(denseRows)","(size.width * 0.43 - 16) / 4","4 * densePitch + 16",
                "dense ? 0.98 : 0.97","let rowCount = min(4, denseCount - row * 4)"):
        assert key in source,key
    for key in ("book.dense ? order :","min(15, book.densePitch * 0.20)","r.width - 7, height: r.height - 7"):
        assert key in room,key
    return data


def geometry(w,h,count,mannequin):
    rows=(count+3)//4
    pitch=max(1,math.floor(min((h-16)/rows,(w*.43-16)/4)))
    side=.98*pitch
    dock=4*pitch+16
    sx=w-dock
    button=min(72,max(44,math.floor((h-36)/(7 if h>=320 else 6))))
    x=button+14
    fw,fh=max(1,sx-x-3),h
    y=0
    if mannequin:
        hh=min(fh,fw*.75)
        ww=hh*4/3
        x+=(fw-ww)/2
        y+=(fh-hh)/2
        fw,fh=ww,hh
    return rows,pitch,side,dock,sx,(x,y,fw,fh)


def face(b,index):
    spec=b["stickers"][index]
    with Image.open(ART/spec["image"]) as png:
        return png.convert("RGBA")


def board(b,w,h,wear=()):
    n=len(b["stickers"])
    mannequin=b["id"] in ("sun-court","moon-court")
    rows,pitch,side,dock,sx,(x,y,fw,fh)=geometry(w,h,n,mannequin)
    tint="#"+b["sheetColor"]
    output=Image.new("RGBA",(w,h),tint)
    with Image.open(ART/b["scene"]) as raw:
        raw=raw.convert("RGBA")
        if mannequin:
            display=raw.resize((round(fw),round(fh)),Image.Resampling.LANCZOS)
            output.alpha_composite(display,(round(x),round(y)))
        else:
            output.alpha_composite(ImageOps.fit(raw,(sx,h),Image.Resampling.LANCZOS))
    draw=ImageDraw.Draw(output)
    draw.rectangle((sx,0,sx+2,h),fill="#FDF8EE")
    draw.rounded_rectangle((sx+3.5,3.5,w-3.5,h-3.5),radius=min(15,pitch*.20),fill=tint,outline="#FDF8EE",width=3)
    for i,index in enumerate(range(n)):
        row,col=divmod(i,4)
        row_count=min(4,n-row*4)
        bx=sx+dock/2+(col-(row_count-1)/2)*pitch
        by=h/2+(row-(rows-1)/2)*pitch
        cutout=face(b,index)
        if index in wear:
            silhouette=Image.new("RGBA",cutout.size,"#AD928A")
            silhouette.putalpha(cutout.getchannel("A").point(lambda a:round(a*.56)))
            stamp(output,silhouette,bx,by,side)
        else:
            stamp(output,cutout,bx,by,side)
    for index in wear:
        info=b["stickers"][index]
        if mannequin:
            pw=info["side"]*fh
        else:
            pw=min(1.65,max(.65,info["side"]*min(fw,fh)/side))*side
        inset=min(math.ceil(pw/math.sqrt(2))+2,min(fw,fh)/2)
        # Fern Brook is free-play: choose legal settled positions low along
        # the path and banks instead of suggesting faces in the treetops.
        forest={0:(.30,.75),1:(.60,.83),12:(.81,.87),19:(.46,.67)}
        u,v=forest[index] if b["id"]=="fern-brook" else (info["x"],info["y"])
        px=x+min(fw-inset,max(inset,fw*u))
        py=y+min(fh-inset,max(inset,fh*v))
        stamp(output,face(b,index),px,py,pw)
    return output,side,dock,(x,y,fw,fh)


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check",action="store_true")
    parser.add_argument("--output",type=Path,default=OUT)
    args=parser.parse_args()
    data=catalog()
    views=(("Packed sheet • Bonbon Salon",data["bonbon-salon"],()),
           ("Dressed princess • Sun Court",data["sun-court"],DRESS_ORDER),
           ("Rich scene • Fern Brook",data["fern-brook"],(0,1,12,19)))
    page=Image.new("RGB",(1788,1040),"#FFF4E1")
    d=ImageDraw.Draw(page)
    def title(x,y,mark,n):
        d.text((x,y),mark,font=font(n),fill="#513740")
    title(20,17,"Puffy Sticker • a full die-cut sheet, a dressed princess, and a forest spread",31)
    title(20,55,"HOST SOURCE REPLAY • native production PNGs and slot geometry • not iOS screenshots",21)
    for i,(label,b,wear) in enumerate(views):
        x=20+i*595
        title(x,103,label,23)
        for j,(w,h,device) in enumerate(SIZES):
            f=.55
            y=(158,629)[j]
            frame,side,dock,field=board(b,w,h,wear)
            title(x,y-25,f"{device} {w} × {h} pt • {round(side,1)}-pt sheet cells",17)
            page.paste(frame.resize((round(w*f),round(h*f)),Image.Resampling.LANCZOS),(x,y))
            print(f"{b['id']} {device}: {len(b['stickers'])} faces, side {side:.2f}, dock {dock}, field {field}")
            if i==1 and j==0:
                a,c,fw,fh=field
                detail=frame.crop(tuple(round(v) for v in (a+fw*.30,c+fh*.13,a+fw*.95,c+fh*.86)))
                preview=ImageOps.contain(detail,(190,182),Image.Resampling.LANCZOS)
                page.paste(preview,(x+382,646))
                title(x+382,623,"Dressed detail (crop)",16)
        note=("All 20 die-cuts shown together on matte sheet.",
              "Six original wearables plus new carriage and roses.",
              "Original forest, four cutouts low along path and banks.")[i]
        title(x,850,note,18)
    title(20,926,"Equal relative point scale; phone and iPad use nominal zero-inset landscape boxes.",19)
    title(20,960,"Sun Court fits its 4:3 art without cutting off the princess. Native toolbar glyphs, movement and touch omitted.",19)
    print("3 genuine production views, 6 relative viewport fixtures")
    if not args.check:
        args.output.parent.mkdir(parents=True,exist_ok=True)
        page.save(args.output,"JPEG",quality=89,optimize=True)
        print(args.output.relative_to(ROOT),page.size,args.output.stat().st_size,hashlib.sha256(args.output.read_bytes()).hexdigest())


if __name__=="__main__":
    main()
