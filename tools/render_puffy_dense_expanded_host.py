"""Production PNG replay of expanded Puffy stock and settled scene poses."""
import argparse
import hashlib
import math

from PIL import Image, ImageDraw, ImageFilter, ImageOps

from render_puffy_irl_dense_host import ART, ROOT, catalog, face, font

OUT = ROOT / "docs/art/proof/native-aaa-puffy-irl-dense/puffy-dense-expanded-host.jpg"
FOREST = ((0,.38,.64),(1,.59,.79),(3,.63,.56),(5,.20,.42),(6,.83,.69),
          (8,.88,.55),(12,.24,.81),(14,.47,.82),(18,.72,.84),(9,.55,.36))
SALON = ((0,.37,.56),(1,.57,.63),(2,.76,.73),(3,.23,.72),(4,.39,.83),
         (7,.72,.48),(8,.78,.57),(12,.84,.81),(14,.45,.75),(19,.19,.50))


def shadowed_stamp(out, sticker, x, y, side, base_side, placed=False):
    # Same production alpha; Pillow Gaussian approximates SwiftUI layer blur.
    base = max(1, round(base_side))
    sticker = sticker.resize((base, base), Image.Resampling.LANCZOS)
    pad = 9
    local = Image.new("RGBA", (base + 2*pad, base + 2*pad))
    layers=((.33,0,min(4,base_side*.026)),(.21,2,3)) if placed else ((.20,2,3),)
    for alpha, blur, dy in layers:
        mask = Image.new("L", local.size)
        mask.paste(sticker.getchannel("A"), (pad, pad + round(dy)))
        if blur:
            mask = mask.filter(ImageFilter.GaussianBlur(blur))
        ink = Image.new("RGBA", local.size, "#2E4057")
        ink.putalpha(mask.point(lambda a:round(a*alpha)))
        local.alpha_composite(ink)
    local.alpha_composite(sticker,(pad,pad))
    dim=max(1,round(local.width*side/base))
    local=local.resize((dim,dim),Image.Resampling.LANCZOS)
    out.alpha_composite(local,(round(x-dim/2),round(y-dim/2)))


def stage(b,w,h,expanded,placements):
    count=len(b["stickers"])
    court=b["id"] in ("sun-court","moon-court")
    rows=(count+3)//4
    button=min(72,max(44,math.floor((h-36)/7)))
    rail=button+14
    # Stock layout sourced from the expanded mode's layout helper.
    stock_width=w-rail-18
    def stock_pitch(columns):
        stock_rows=(count+columns-1)//columns
        return math.floor(min((h-18)/stock_rows,stock_width/columns))
    cols=max(range(4,11),key=stock_pitch)
    stock_rows=(count+cols-1)//cols
    pitch=stock_pitch(cols)
    side=.98*pitch
    play_side=.98*math.floor(min((h-16)/rows,(w*.43-16)/4))
    tint="#"+b["sheetColor"]
    out=Image.new("RGBA",(w,h),tint)
    if expanded:
        draw=ImageDraw.Draw(out)
        draw.rounded_rectangle((rail+5,5,w-5,h-5),radius=17,
                               fill=tint,outline="#FDF8EE",width=3)
        for i in range(count):
            row,col=divmod(i,cols)
            n=min(cols,count-row*cols)
            shadowed_stamp(out,face(b,i),rail+9+stock_width/2+(col-(n-1)/2)*pitch,
                           h/2+(row-(stock_rows-1)/2)*pitch,side,side)
        return out, f"{cols}×{stock_rows}, {side:.1f} pt stock faces"
    x,y,fw,fh=rail,0,w-rail-3,h
    if court:
        dw=min(fh,fw*.75)*4/3
        dh=dw*.75
        x,y,fw,fh=x+(fw-dw)/2,(h-dh)/2,dw,dh
    with Image.open(ART/b["scene"]) as raw:
        src=raw.convert("RGBA")
        if court:
            out.alpha_composite(src.resize((round(fw),round(fh)),Image.Resampling.LANCZOS),(round(x),round(y)))
        else:
            out.alpha_composite(ImageOps.fit(src,(w,h),Image.Resampling.LANCZOS))
    for idx,u,v in placements:
        size=b["stickers"][idx]["side"]*fh if court else play_side*1.24
        inset=min(math.ceil(size/math.sqrt(2))+2,min(fw,fh)/2)
        shadowed_stamp(out,face(b,idx),x+min(fw-inset,max(inset,u*fw)),
                       y+min(fh-inset,max(inset,v*fh)),size,play_side,True)
    note=f"{fw:g} × {fh:g} pt, 6 fitted layers" if court else f"Full-width scene, {len(placements)} placed die-cuts"
    return out,note


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check",action="store_true")
    args=parser.parse_args()
    boards=catalog()
    folder=ROOT/"App/Sources/Games/PuffyStickers"
    layout=(folder/"PuffyStickerContact.swift").read_text(encoding="utf-8")
    room=(folder/"PuffyStickerRoom.swift").read_text(encoding="utf-8")
    for marker in ("let inset: CGFloat = 9","button + 14 + inset",
                   "min(4, count)...min(10, count)","if pitch > best.pitch"):
        assert marker in layout, marker
    for marker in ("let side = pitch * 0.98","cornerRadius: 17",
                   ".opacity(onBoard ? 0 : 0.20)","layout.rect.width + 8"):
        assert marker in room, marker
    sun=boards["sun-court"]
    worn=tuple((i,sun["stickers"][i]["x"],sun["stickers"][i]["y"]) for i in (0,6,4,10,8,2))
    samples=(
        ("Bonbon Salon: full expanded stock",boards["bonbon-salon"],True,()),
        ("Sun Court: dress, shoes, hair, jewel, wand and crown",sun,False,worn),
        ("Fern Brook: a laid-out woodland scene",boards["fern-brook"],False,FOREST),
        ("Bonbon Salon: a laid-out salon scene",boards["bonbon-salon"],False,SALON),
    )
    paper=Image.new("RGB",(1790,1948),"#FFF3DE")
    d=ImageDraw.Draw(paper)
    def label(x,y,s,n):
        d.text((x,y),s,font=font(n),fill="#4B333B")
    label(20,15,"Puffy Sticker • expanded glossy stock and finished spreads",40)
    label(20,67,"HOST SOURCE REPLAY • actual production art • not iOS screenshots",24)
    for i,(title,b,expanded,placements) in enumerate(samples):
        x,y=20+i%2*895,116+i//2*880
        label(x,y,title,26)
        for w,h,dy,device in ((1024,768,68,"iPad"),(667,375,573,"iPhone SE")):
            image,note=stage(b,w,h,expanded,placements)
            label(x,y+dy-25,f"{device} {w} × {h} pt • {note}",19)
            paper.paste(image.resize((round(w*.61),round(h*.61)),Image.Resampling.LANCZOS),(x,y+dy))
            print(b["id"],device,note)
    label(20,1893,"Nominal landscape safe boxes. Background props are baked in the art; laid-out die-cuts are deliberate play fixtures, not automatic saves.",19)
    label(20,1920,"Toolbar glyphs omitted. Sticker shadows use source-style alpha and offsets with a host Gaussian approximation.",19)
    for key in ("sun-court","fern-brook","bonbon-salon"):
        b=boards[key]; digest=hashlib.sha256()
        for name in (b["scene"],*(s["image"] for s in b["stickers"])):
            digest.update(hashlib.sha256((ART/name).read_bytes()).digest())
        print(key,digest.hexdigest())
    if not args.check:
        paper.save(OUT,"JPEG",quality=87,optimize=True)
        print(OUT.relative_to(ROOT),paper.size,OUT.stat().st_size,hashlib.sha256(OUT.read_bytes()).hexdigest())


if __name__=="__main__":
    main()
