"""Offline composition proof; does not launch or claim to capture iOS."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageOps
import io, json
import resvg_py

ROOT=Path(__file__).resolve().parents[3]
ART=ROOT/"App/Resources/Games/Storybook"
OUT=ROOT/"build/simple-character-review"
PAPER="#FDF8EE"; INK="#2E4057"; LITE="#F4EBD9"; GOLD="#D9AE3B"; WOOD="#A8825A"; WASH="#E6D7BC"

def font(n,serif=False):
    p=Path("C:/Windows/Fonts")/("georgia.ttf" if serif else "segoeui.ttf")
    return ImageFont.truetype(str(p),n) if p.is_file() else ImageFont.load_default(size=n)

def manifest(name):
    return json.loads((ART/f"storybook-{name}.json").read_text(encoding="utf-8"))

def sprite(parts, source, width, height):
    path=lambda p: (f'<path d="{p["d"]}" fill="{p.get("fill") or "none"}" stroke="{p.get("stroke") or "none"}" '
                     f'stroke-width="{p.get("strokeWidth") or 1}" opacity="{p.get("opacity") or 1}"/>')
    src=" ".join(map(str,source))
    svg=f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="{src}">'+ "".join(map(path,parts))+"</svg>"
    return Image.open(io.BytesIO(resvg_py.svg_to_bytes(svg_string=svg))).convert("RGBA")

def render(im, art, at, size, box=None):
    p=art.get("parts",[])
    if not p: return
    box=box or art.get("artRect") or art.get("bbox") or (0,0,1024,1024)
    bmp=sprite(p,box,*size)
    im.paste(bmp, at, bmp)

def glyph(d, x, y, name, size=1):
    colors={"dress":"#D4829C","wing":"#D4829C","clip":"#D4829C","duck":"#F4CF65","foot":"#67946A",
            "closet":"#C9A47A","door":"#C9A47A","comb":"#C9A47A","water":"#4E8EC0","back":"#4E8EC0"}
    color=colors.get(name,INK)
    def e(a,b,c,w): d.ellipse((x+a*size,y+b*size,x+c*size,y+w*size),fill=color)
    def l(a,w=4): d.line([(x+i*size,y+j*size) for i,j in a],fill=color,width=max(2,int(w*size)),joint="curve")
    if name=="more":
        for dx in (-12,0,12): e(dx-3,-3,dx+3,3)
    elif name=="reset":
        d.arc((x-17*size,y-17*size,x+17*size,y+17*size),35,337,fill=color,width=max(2,int(5*size)))
        l([(-19,-7),(-18,-18),(-7,-15)],5)
    elif name in ("back","next"):
        z=-1 if name=="back" else 1
        l([(-18*z,0),(18*z,0),(4*z,-10)],5);l([(18*z,0),(4*z,10)],5)
    elif name=="comb":
        l([(-17,-10),(17,-10)],6)
        for k in range(-15,18,6):l([(k,-8),(k,12)],4)
    elif name=="foot":
        e(-10,0,10,15);e(-16,-8,-6,3);e(-4,-13,5,0);e(6,-8,16,3)
    elif name in ("dress","wing","clip"):
        pts=([(-9,-15),(-4,-12),(4,-12),(9,-15),(6,-1),(17,15),(-17,15),(-6,-1)]
             if name=="dress" else [(-20,-12),(0,-2),(20,-12),(15,11),(0,4),(-15,11)])
        d.polygon([(x+a*size,y+b*size) for a,b in pts],fill=color)
    elif name=="duck":
        e(-13,-12,3,4);e(-4,-3,18,13)
        d.ellipse((x-10*size,y-8*size,x-7*size,y-5*size),fill=INK)
    elif name=="water":
        d.polygon([(x,y-17*size),(x-12*size,y+3*size),(x+12*size,y+3*size)],fill=color);e(-12,-1,12,16)
    else:
        d.rounded_rectangle((x-14*size,y-16*size,x+14*size,y+16*size),radius=5,fill=color)
        d.ellipse((x-4*size,y-2*size,x+2*size,y+4*size),fill=PAPER)

def room(plate):
    with Image.open(ART/plate) as x:
        return Image.blend(ImageOps.fit(x.convert("RGB"),(490,340)),Image.new("RGB",(490,340),PAPER),.13)

def strip(im, buttons):
    d=ImageDraw.Draw(im); cx=245
    first=cx-(len(buttons)-1)*26
    total=len(buttons)*52+12
    d.rounded_rectangle((cx-total/2,271,cx+total/2,332),radius=27,fill=LITE)
    for i,key in enumerate(buttons):
        x=first+52*i
        d.rounded_rectangle((x-21,278,x+21,325),radius=11,fill=PAPER if i==0 else "#F8F1E5",outline=GOLD if i==0 else WASH,width=3 if i==0 else 1)
        glyph(d,x,301,key,.76)
    d.rounded_rectangle((229,18,261,44),radius=12,fill=PAPER,outline=WASH,width=2)
    glyph(d,245,31,buttons[0],.48)

def make():
    dress=manifest("dressup")
    items=dress["items"]
    standard=["hb_buns","face_round","e_sparkle","br_soft","n_dot","b_soft","m_smile"]
    body=list(dress.get("body",[]))
    sample=items.get("d_green",next(value for value in items.values() if value.get("category")=="dress"))
    body.extend(sample["parts"])
    for name in standard:
        body.extend(items.get(name,{}).get("parts",[]))
    fairy=manifest("fairies")["items"]
    salon=manifest("salon")["items"]
    spa=manifest("spa")["items"]
    d=room("bg_bedroom.png")
    ImageDraw.Draw(d).ellipse((185,267,306,286),fill="#D8C5A3")
    render(d,{"parts":body},(111,51),(260,236),(225,125,570,794))
    strip(d,["dress","closet","door","back"])
    f=room("fairies-berry.png")
    ImageDraw.Draw(f).ellipse((108,198,381,262),fill="#D8C5A3")
    for i,key in enumerate(["fairy-heart","fairy-star","fairy-berry"]):
        render(f,fairy[key],(117+86*i,117+(i%2)*15),(82,115))
    strip(f,["wing","door","foot","more"])
    s=room("storybook-salon-berry.png")
    render(s,salon["chair-back"],(154,127),(181,140))
    render(s,salon["cape"],(171,165),(150,91))
    face=[part for name in standard for part in items.get(name,{}).get("parts",[])]
    render(s,{"parts":face},(164,59),(164,139),(245,140,536,430))
    strip(s,["comb","clip","more"])
    b=room("spa-sky.png")
    render(b,spa["tub-back"],(74,181),(344,90))
    bg=ImageDraw.Draw(b)
    bg.ellipse((145,138,212,212),fill="#F3B397")
    bg.arc((143,133,213,187),180,355,fill=WOOD,width=13)
    bg.ellipse((161,169,166,174),fill=INK);bg.ellipse((189,169,194,174),fill=INK)
    render(b,spa["tub-front"],(74,197),(344,98))
    strip(b,["water","reset","more"])
    p=room("bg_garden.png")
    ImageDraw.Draw(p).ellipse((163,210,332,254),fill="#DDF0DE",outline="#67946A",width=3)
    render(p,dress["pets"]["kitty"],(151,65),(185,174))
    collar=ImageDraw.Draw(p)
    collar.arc((207,162,276,185),9,163,fill="#B2607A",width=5)
    collar.ellipse((237,176,246,185),fill="#F4CF65",outline="#A8825A",width=1)
    strip(p,["dress","closet","more","back"])
    r=room("spa-sky.png")
    render(r,spa["tub-front"],(72,177),(345,104))
    strip(r,["reset","back"])
    return [
        ("01  Dress Up","One outfit action; everything else is a separate page.",d),
        ("02  Fairies","No frame; a maximum of three live visitors.",f),
        ("03  Salon","The client is the focus. One tool is suggested.",s),
        ("04  Spa","Small wish chip, one act, and a separate reset.",b),
        ("05  Pet wardrobe","One fitted try-on on the pet, with no side grid.",p),
        ("06  Fresh bath","Explicit reset or keep playing.",r),
    ]

def verify_sources():
    files=(ROOT/"App/Sources/Games")
    core=(files/"DressUp/CharacterChoices.swift").read_text(encoding="utf-8")
    assert "static let maximum = 4" in core and "static let pageSize = 2" in core
    assert core.count('simplicity.nextTap')==1 and "accessibilityReduceMotion" in core
    fair=(files/"Fairies/FairiesSim.swift").read_text(encoding="utf-8")
    assert "static let maxCompactFairies = 3" in fair
    a=(files/"Fairies/FairiesArt.swift").read_text(encoding="utf-8")
    stage=a[a.index("private static func drawCompactStageScene"):a.index("private static func drawActiveRainbowTrails")]
    assert "drawHeartCompactShell" not in stage
    for c,f,m in [("DressUp","DressUpView","simpleDressingControls"),("Salon","SalonGame","simpleSalonControls"),("Spa","SpaGame","simpleBathControls"),("Fairies","FairiesGame","simpleFairyControls")]:
        body=(files/c/(f+".swift")).read_text(encoding="utf-8")
        assert body.count(m)>=2 and "CharacterGoalChip" in body
    print("6 source contracts passed; not a Swift or device test")

if __name__=="__main__":
    verify_sources()
    OUT.mkdir(parents=True,exist_ok=True)
    w,h=1590,1000
    all=Image.new("RGB",(w,h),PAPER);d=ImageDraw.Draw(all)
    d.text((32,22),"GLIMMIE / SIMPLICITY LANE A",font=font(21),fill=WOOD)
    d.text((32,52),"One scene. One next move.",font=font(42,True),fill=INK)
    for i,(title,note,panel) in enumerate(make()):
        x=32+(i%3)*510;y=128+(i//3)*414
        all.paste(panel,(x,y))
        d.rounded_rectangle((x,y,x+490,y+340),radius=9,outline=WASH,width=3)
        d.text((x,y+350),title,font=font(24,True),fill=INK)
        d.text((x,y+383),note,font=font(16),fill=INK)
    d.text((32,969),"Offline composition from the bundled art. Not a native screenshot or touch test.",font=font(18),fill=WOOD)
    all.save(OUT/"glimmie-simple-character-proof.jpg",quality=90,optimize=True)
    print("Rendered 6 scene panels")
