"""Reconstruct the repaired Kitchen preview card in source point geometry, not iOS."""
import argparse
from pathlib import Path
from PIL import Image, ImageDraw, ImageOps
from render_unpacking_polish_host import ROOT,rice_cooker
from render_puffy_boards_host import font

OUT=ROOT/"docs/art/proof/native-aaa-quality8/unpacking-staged-preview-host.jpg"
ART=ROOT/"App/Resources/Games/Storybook"


def kitchen():
    with Image.open(ART/"tidy-room-koreanKitchen.png") as src:
        im=src.convert("RGBA").resize((1024,834),Image.Resampling.LANCZOS)
    draw=ImageDraw.Draw(im)
    for i,(x,y) in enumerate(((116,638),(452,642),(778,638))):
        draw.rounded_rectangle((x,y,x+126,y+108),radius=8,fill="#D9A66F",outline="#87604F",width=3)
        if i==0:
            draw.polygon(((x,y),(x-12,y-19),(x+45,y-23),(x+52,y)),fill="#F5DFB5",outline="#87604F")
            draw.polygon(((x+126,y),(x+138,y-19),(x+81,y-23),(x+74,y)),fill="#F5DFB5",outline="#87604F")
        else:
            draw.rectangle((x+49,y,x+77,y+108),fill="#EFD2A6")
        count=(4,4,5)[i]
        for j in range(count):
            xx=x+63+(j-(count-1)/2)*13
            draw.ellipse((xx-4,y+91,xx+4,y+99),fill="#FFF4DB")
    x,y=220,500
    half=82*.55
    draw.ellipse((x-half,y+31,x+half,y+43),fill="#F8DEAB",outline="#90634D",width=2)
    cooker=rice_cooker().resize((76,71),Image.Resampling.LANCZOS)
    im.alpha_composite(cooker,(x-38,y-35))
    return im


def viewport(w,h):
    s=min(w/1024,h/834)
    ox,oy=(w-1024*s)/2,(h-834*s)/2
    im=Image.new("RGBA",(w,h),"#F8EAD8")
    draw=ImageDraw.Draw(im)
    draw.line((0,round(144*s+oy),w,round(144*s+oy)),fill="#D1A794",width=2)
    stage=Image.new("RGBA",(1024,834),"#F8EAD8")
    d=ImageDraw.Draw(stage)
    ids=("bedroom","artNook","koreanKitchen","fairyPlayroom","livingRoom","starlightBalcony",None,None)
    for i,room in enumerate(ids):
        x,y=49+(i%4)*236,265+(i//4)*210
        if room=="koreanKitchen":
            art=kitchen()
        elif room:
            with Image.open(ART/("tidy-room-"+room+".png")) as source:
                art=source.convert("RGBA")
        else:
            art=Image.new("RGBA",(218,188),"#EEDFCB")
        card=ImageOps.fit(art,(218,188),Image.Resampling.LANCZOS)
        m=Image.new("L",(218,188)); ImageDraw.Draw(m).rounded_rectangle((0,0,217,187),radius=28,fill=255)
        card.putalpha(m)
        stage.alpha_composite(card,(x,y))
        d.rounded_rectangle((x+2,y+2,x+215,y+185),radius=28,
                            outline="#7B5A60" if room=="koreanKitchen" else "#FDF8EE",width=5)
    im.alpha_composite(stage.resize((round(1024*s),round(834*s)),Image.Resampling.LANCZOS),(round(ox),round(oy)))
    return im


def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--check",action="store_true")
    args=ap.parse_args()
    game=(ROOT/"App/Sources/Games/Tidy/TidyGame.swift").read_text(encoding="utf-8")
    renderer=(ROOT/"App/Sources/Games/Tidy/UnpackingView.swift").read_text(encoding="utf-8")
    test=(ROOT/"Tests/UnpackingRoomPreviewTests.swift").read_text(encoding="utf-8")
    assert all(s in game for s in ("cardWidth: 218","cardHeight: 188","spacing: 18","count: 4"))
    assert "preview.remaining(in: box)" in renderer and "waiting.anchor" in renderer
    assert "x: 220, y: 500" in test and "box.items.count - 1" in test
    print("Card 218×188 stage units; saved cooker at x220,y500; 4 remaining in box; iPad/phone fixture sizing")
    panels=[(22,152,1024,768),(1090,152,667,375)]
    views=[viewport(w,h) for _,_,w,h in panels]
    if args.check:
        return
    whole=Image.new("RGB",(1780,1024),"#FFF4E1"); d=ImageDraw.Draw(whole)
    def title(x,y,s,n=20):
        d.text((x,y),s,font=font(n),fill="#513740")
    title(22,20,"Unpacking · a room preview remembers the waiting piece",36)
    title(22,65,"HOST SOURCE DIAGRAM • Original Korean Kitchen and rice cooker layers • Not an iOS screenshot",22)
    title(22,114,"iPad · 1024 × 768 pt",24); title(1090,114,"iPhone SE · 667 × 375 pt",24)
    for (x,y,_,_),view in zip(panels,views):
        whole.paste(view,(x,y))
    title(1090,562,"Magnified Kitchen card · diagnostic detail",23)
    detail=ImageOps.fit(kitchen(),(436,376),Image.Resampling.LANCZOS)
    whole.paste(detail,(1090,603))
    title(1544,660,"Cooker at",18);title(1544,688,"saved anchor",18)
    title(1544,733,"Four left in",18);title(1544,761,"the open box",18)
    title(22,961,"True relative viewport boxes; card size/spacing from source, simplified grid positions and other room states.",19)
    title(22,992,"Untinted cooker and illustrative box shells; native chrome, flow and real device rendering omitted.",19)
    OUT.parent.mkdir(parents=True,exist_ok=True)
    whole.save(OUT,"JPEG",quality=88,optimize=True)
    print(f"{OUT.relative_to(ROOT)}: 1780×1024, {OUT.stat().st_size} bytes")


if __name__=="__main__":
    main()
