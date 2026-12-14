"""Host fixture of one staged Unpacking item with its matching rail picture."""
import argparse
import json
from PIL import Image,ImageDraw
from render_puffy_boards_host import ROOT,OUT,font

OUTPUT=OUT.with_name("unpacking-polish-host.jpg")
BG=ROOT/"App/Resources/Games/Storybook/tidy-room-koreanKitchen.png"
ATLAS=ROOT/"App/Resources/Games/Tidy/sprites"


def rice_cooker():
    data=json.loads((ATLAS/"atlas.json").read_text(encoding="utf-8"))
    layers=next(x["layers"] for x in data["sprites"] if x["id"]=="rice-cooker")
    surface=Image.new("RGBA",(data["canvas"]["w"],data["canvas"]["h"]))
    for layer in layers:
        with Image.open(ATLAS/layer["image"]) as src:
            surface.alpha_composite(src.convert("RGBA"))
    b=[layer["bounds"] for layer in layers]
    return surface.crop((min(r["x"] for r in b),min(r["y"] for r in b),
                         max(r["x"]+r["w"] for r in b),max(r["y"]+r["h"] for r in b)))


def fixture(w,h):
    sx,sy=w/1024,h/834
    control=64 if w>=900 and h>=560 else 48
    rail=control+12
    field=min(1,(834-rail/sy)/(834-110))
    fsy=sy*field
    s=min(sx,fsy)
    top=h*(1-field)
    with Image.open(BG) as art:
        rgba=art.convert("RGBA")
        im=rgba.resize((w,h),Image.Resampling.LANCZOS)
        im.alpha_composite(rgba.resize((w,round(h*fsy/sy)),Image.Resampling.LANCZOS),(0,round(top)))
    draw=ImageDraw.Draw(im)
    draw.rectangle((0,0,w,rail),fill="#FDF8EE")
    draw.line((0,rail,w,rail),fill="#2E4057",width=2)
    sprite=rice_cooker()
    # First empty slot when opening kit-box-1 (116,638,126×108).
    x,y=179,min(638-36-24,748-36-120)
    cx,cy=x*sx,top+y*fsy+36*(fsy-s)
    prop=sprite.resize((round(76*s),round(71*s)),Image.Resampling.LANCZOS)
    foot_y=top+(y+36)*fsy
    hw=82*s*1.10/2
    draw.ellipse((cx-hw,foot_y-5*fsy,cx+hw,foot_y+7*fsy),fill="#F8DEAB",outline="#90634D",width=max(1,round(s*2)))
    im.alpha_composite(prop,(round(cx-prop.width/2),round(cy-prop.height/2)))
    # Only the changed cue is pictured. The other rail glyphs are omitted.
    px=8+control*2+16+(control+12)/2
    side=control*.56*76/82
    icon=sprite.resize((round(side),round(side*71/76)),Image.Resampling.LANCZOS)
    draw.rounded_rectangle((px-(control+10)/2,6,px+(control+10)/2,6+control),radius=12,fill="#FFF2D6",outline="#2E4057",width=2)
    im.alpha_composite(icon,(round(px-control*.06-icon.width/2),round(rail/2+control*.05-icon.height/2)))
    return im


def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--check",action="store_true")
    args=ap.parse_args()
    stage=ROOT/"App/Sources/Games/Tidy/UnpackingRooms.swift"
    code=stage.read_text(encoding="utf-8")
    assert 'id: "kit-0", kind: .riceCooker' in code
    assert "CGRect(x: 116, y: 638, width: 126, height: 108)" in code
    view=(stage.parent/"UnpackingView.swift").read_text(encoding="utf-8")
    for term in ("side * 0.56","y: foot - 5, width: width, height: 12","0xF8DEAB"):
        assert term in view,term
    phones=((24,1024,768,"iPad"),(1090,667,375,"iPhone SE"))
    for _,w,h,_ in phones:
        assert fixture(w,h).size==(w,h)
    print("Two exact relative layout boxes and bundled room/cutout decoded")
    if args.check:
        return
    image=Image.new("RGB",(1780,1010),"#FFF4E1")
    draw=ImageDraw.Draw(image)
    def t(x,y,text,n):
        draw.text((x,y),text,fill="#513740",font=font(n))
    t(24,22,"Unpacking · the next picture matches the piece",36)
    t(24,67,"HOST SOURCE REPLAY • Korean Kitchen production art • Not an iOS screenshot",22)
    for x,w,h,name in phones:
        t(x,122,f"{name} landscape · {w} × {h} pt",24)
        image.paste(fixture(w,h),(x,159))
    t(1090,577,"The same rice cooker is pictured in the control rail.",20)
    t(1090,610,"Inset rails, quiet baseline, no required reading.",20)
    t(24,950,"Equal point scale and zero-inset boxes. Shipped backdrop and sprite; staged props and cue from source geometry.",20)
    t(24,979,"Untinted prop, box/animation details and other rail glyphs omitted. Not a device capture or performance result.",20)
    OUTPUT.parent.mkdir(parents=True,exist_ok=True)
    image.save(OUTPUT,"JPEG",quality=88,optimize=True)
    print(f"{OUTPUT.relative_to(ROOT)}: {image.width}×{image.height}, {OUTPUT.stat().st_size} bytes")


if __name__=="__main__":
    main()
