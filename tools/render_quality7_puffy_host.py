"""Snapshot production Puffy art and fold-strip geometry, not an iOS capture."""
import argparse
import json
import math
from PIL import Image,ImageDraw,ImageOps
from render_puffy_boards_host import ART,ROOT,font,layout,stamp

OUT=ROOT/"docs/art/proof/native-aaa-quality7/puffy-contact-host.jpg"


def curl(face,side,p,grip=.42):
    clamp=lambda x:max(0,min(1,x))
    front=.48-.68*p*p*(3-2*p)
    angle=math.sin(math.pi*p)*2.36
    roll=.21
    t=clamp((p-.55)/.45)
    tension=4*t*(1-t)
    def projected(x):
        d=x-front
        if d<=0: return x
        return front+math.sin(angle*min(roll,d)/roll)*roll/angle+max(0,d-roll)*math.cos(angle)
    crest=front+roll/angle if angle>math.pi/2 else projected(grip)
    shift=max(0,grip-crest)
    def surface(x):
        amount=clamp((front-x)/.38)*(1-clamp((p-.55)/.40))
        return projected(x)+(1-amount)*(shift-tension*max(0,grip-x)*.10)
    points=[-.72+i*1.44/22 for i in range(23)]
    features=[front,front+roll]
    if angle>math.pi/2:
        features.append(front+roll*math.pi/(2*angle))
    for edge in features:
        points=[u for u in points if not (abs(u-edge)<.0001 and abs(u)<.7199)]
        points.append(edge)
    points=sorted(set(max(-.72,min(.72,x)) for x in points))
    w=round(side*2)
    d=round(w*1.6)
    front_image=face.resize((w,w),Image.Resampling.LANCZOS)
    back_image=Image.new("RGBA",(w,w),"#AD928A")
    back_image.putalpha(front_image.getchannel("A"))
    result=Image.new("RGBA",(d,d))
    for u,v in zip(points,points[1:]):
        a,b=surface(u),surface(v)
        slope=(b-a)/(v-u)
        if abs(slope)<=.002:
            continue
        x0=max(0,math.floor(d/2+min(a,b)*w-.7))
        x1=min(d,math.ceil(d/2+max(a,b)*w+.7))
        if x1<=x0:
            continue
        src=back_image if slope<0 else front_image
        strip_image=src.transform((x1-x0,d),Image.Transform.AFFINE,
            (1/slope,0,(x0-d/2-a*w)/slope+u*w+w/2,0,1,(w-d)/2),Image.Resampling.BICUBIC)
        light=.08+.19*abs(slope) if slope<0 else max(-.08,.31*(1-slope))
        rgb=strip_image.split()
        out=Image.merge("RGBA",tuple(c.point(lambda n:round(max(0,min(255,n+255*light)))) for c in rgb[:3])+(rgb[3],))
        result.alpha_composite(out,(x0,0))
    return result.resize((round(d/2),round(d/2)),Image.Resampling.LANCZOS)


def art(sticker):
    with Image.open(ART/sticker["image"]) as src:
        return src.convert("RGBA")


def panel(board,w,h,mode):
    _,dock,row,side,scenery,left,spread=layout(w,h)
    base=Image.new("RGBA",(w,h),"#"+board["sheetColor"])
    with Image.open(ART/board["scene"]) as bg:
        base.alpha_composite(ImageOps.fit(bg.convert("RGBA"),(round(scenery),h),Image.Resampling.LANCZOS))
    ImageDraw.Draw(base).rectangle((round(scenery),0,round(scenery)+2,h),fill="#FDF8EE")
    byid={s["id"]:s for s in board["stickers"]}
    for i,k in enumerate((4,5,6,7)):
        a=art(byid[k])
        x,y=scenery+dock/2,6+(i+.5)*row
        if k==7:
            ghost=Image.new("RGBA",a.size,"#AD928A")
            ghost.putalpha(a.getchannel("A").point(lambda v:round(v*.56)))
            stamp(base,ghost,x,y,side)
            if mode=="curl":
                image=curl(a,side,.57)
                base.alpha_composite(image,(round(x-image.width/2),round(y-image.height/2)))
                continue
            else:
                entry=byid[k]
                scale=min(1.65,max(.65,entry["side"]*min(spread,h)/side))
                margin=min(math.ceil(side*scale/math.sqrt(2))+2,min(spread,h)/2)
                px=max(left+margin,min(left+spread-margin,left+entry["x"]*spread))
                py=max(margin,min(h-margin,entry["y"]*h))
                stamp(base,a,px,py,side*scale)
                continue
        stamp(base,a,x,y,side)
    return base


def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--check",action="store_true")
    flags=ap.parse_args()
    swift=(ROOT/"App/Sources/Games/PuffyStickers/PuffyStickerMotion.swift").read_text(encoding="utf-8")
    for term in ("func stripEdges()", "front + roll * (.pi / 2) / angle",
                 "0.48 - 0.68 * reveal","height * 2.36","roll: CGFloat = 0.21","abs($0 - edge) < 0.0001"):
        assert term in swift,term
    bundle=json.loads((ART/"catalog.json").read_text(encoding="utf-8"))
    board=next(b for b in bundle["boards"] if b["id"]=="princess-garden")
    panels=[(22,150,1024,768,"curl","iPad 1024 × 768 pt · sampled .57 edge curl"),
            (1090,150,667,375,"curl","iPhone SE 667 × 375 pt · same curl sample"),
            (1090,574,667,375,"seat","Same phone · flat seated face")]
    rendered=[panel(board,w,h,mode) for _,_,w,h,mode,_ in panels]
    print("Catalog PNGs + ranked fold endpoints; 2 exact relative viewport sizes")
    if flags.check:
        return
    image=Image.new("RGB",(1784,1040),"#FFF4E1")
    dr=ImageDraw.Draw(image)
    def text(x,y,s,n):
        dr.text((x,y),s,font=font(n),fill="#513740")
    text(22,20,"Puffy · the backing stays put while the lip rolls",36)
    text(22,66,"HOST SOURCE REPLAY • Production Princess Garden PNGs • Not an iOS screenshot",22)
    for (x,y,w,h,mode,title),frame in zip(panels,rendered):
        text(x,y-36,title,23)
        image.paste(frame,(x,y))
    text(22,985,"Equal relative point scale. Fold split at crease, crest and lip; fixed side grip and zero pull for the diagram.",20)
    text(22,1013,"Static sampled pose and settled face only. Native chrome, live audio, haptics and device timings not captured.",20)
    OUT.parent.mkdir(parents=True,exist_ok=True)
    image.save(OUT,"JPEG",quality=88,optimize=True)
    print(f"{OUT.relative_to(ROOT)}: {image.width} × {image.height}; {OUT.stat().st_size} bytes")


if __name__=="__main__":
    main()
