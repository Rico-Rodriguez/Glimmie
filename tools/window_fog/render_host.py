"""Original Window Fog vectors, source-mask replay and viewport fixtures, not iOS."""
import argparse
import html
import math
from pathlib import Path
import re
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "App/Sources/Games/WindowFog"
OUT = ROOT / "docs/art/proof/native-aaa-window-fog/window-fog-host-viewport.jpg"
CONTACTS = (
    ((.375,.42),(.435,.385),(.52,.38),(.59,.414),(.610,.46),(.57,.505),(.50,.515),(.426,.506),(.373,.535),
     (.405,.574),(.502,.569),(.598,.55),(.629,.60),(.578,.642),(.48,.646),(.399,.635),(.367,.673),
     (.44,.716),(.54,.711),(.629,.692),(.645,.737),(.590,.787),(.489,.799),(.41,.778)),
    ((.43,.46),(.52,.455),(.56,.475),(.52,.50),(.455,.482),(.425,.515),(.445,.551)),
    ((.48,.588),(.54,.602),(.587,.627),(.588,.675),(.53,.713),(.473,.756)),
)


def rect(x,y,w,h,fill,extra=""):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{fill}" {extra}/>'


def ell(x,y,w,h,fill,extra=""):
    return f'<ellipse cx="{x+w/2}" cy="{y+h/2}" rx="{w/2}" ry="{h/2}" fill="{fill}" {extra}/>'


def text(x,y,s,size=21):
    return (f'<text x="{x}" y="{y}" font-size="{size}" font-family="DejaVu Sans, sans-serif" fill="#533F42">'
            f'{html.escape(s)}</text>')


def art(art_source,name):
    rows=re.search(rf'(?ms)^\s*"{name}": """\s*(.*?)\s*^\s*""",?',art_source)[1].splitlines()
    assert len(rows)>=20
    rendered=""
    for line in rows:
        kind,code,args=line.strip().split(maxsplit=2)
        assert re.fullmatch(r"[0-9A-Fa-f]{6}",code)
        col="#"+code
        if kind=="P":
            assert re.fullmatch(r"[MLCZ0-9 .+-]+",args), args
            rendered+=f'<path d="{args}" fill="{col}"/>'
        else:
            x,y,w,h=map(float,args.split())
            assert w>0 and h>0 and kind in ("R","E")
            rendered+=(rect if kind=="R" else ell)(x,y,w,h,col)
    return rendered,len(rows)


def cells(points,cols,rows):
    result=set()

    def stamp(x,y):
        cx,cy=math.floor(x+.5),math.floor(y+.5)
        for dx in range(-3,4):
            for dy in range(-3,4):
                a,b=cx+dx,cy+dy
                if dx*dx+dy*dy<=9 and 0<=a<cols and 0<=b<rows:
                    result.add(b*cols+a)

    scaled=[(x*(cols-1),y*(rows-1)) for x,y in points]
    stamp(*scaled[0])
    for p,q in zip(scaled,scaled[1:]):
        a,b=sorted((p,q))
        dx,dy=b[0]-a[0],b[1]-a[1]
        steps=max(1,math.ceil(max(abs(dx),abs(dy))))
        stamp(*a)
        for i in range(1,steps+1):
            stamp(a[0]+dx*(i/steps),a[1]+dy*(i/steps))
    return result


def runs(mask,w,h,cols,rows,fill):
    parts=""
    for row in range(rows):
        start=None
        for x in range(cols+1):
            if x<cols and row*cols+x in mask:
                if start is None:
                    start=x
            elif start is not None:
                parts+=rect(start*w/cols,row*h/rows,(x-start)*w/cols,h/rows,fill, 'shape-rendering="crispEdges"')
                start=None
    return parts


def marks(w,h,points,age):
    result=""
    shrink=max(0,1-max(0,age)/1.7)
    if shrink<=0:
        return result
    for i,(x,y) in enumerate(points[:16]):
        r=min(3.5,max(1.1,min(w,h)*.0045))*shrink
        cx=x*w+(i%3+2)*r*(1 if i%2==0 else -1)
        cy=y*h+min(age,.65)*r*3
        result+=ell(cx-r,cy-r,2*r,r*(3 if i%3==0 else 2),"#85C2DE")
        if i%4==0:
            result+=ell(cx-r*.3,cy-r*.45,r,r,"#FFFFFF")
    return result


def pane(w,h,mask,cols,rows,state,rail):
    q=h-rail
    fog_id="fog"+state
    clear_id="clear"+state
    glass_id="glass"+state
    gradient_id="grad"+state
    result=rect(0,0,w,rail,"#FDF8EE")+rect(0,rail-2,w,2,"#2E4057")
    out=(f'<defs><clipPath id="{glass_id}"><path d="M0 0H{w}V{q}H0Z"/></clipPath>'
         +f'<mask id="{fog_id}" maskUnits="userSpaceOnUse" x="0" y="0" width="{w}" height="{q}">'
         +rect(0,0,w,q,"white")+runs(mask,w,q,cols,rows,"black")+"</mask>"
         +f'<mask id="{clear_id}" maskUnits="userSpaceOnUse" x="0" y="0" width="{w}" height="{q}">'
         +rect(0,0,w,q,"black")+runs(mask,w,q,cols,rows,"white")+"</mask>"
         +f'<linearGradient id="{gradient_id}" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="{w/2}" y2="{q}">'
         +'<stop stop-color="#DDECEB" stop-opacity=".83"/><stop offset="1" stop-color="#AFCED5" stop-opacity=".94"/>'
         +'</linearGradient></defs>')
    out+=f'<g clip-path="url(#{glass_id})"><use xlink:href="#original-garden" transform="scale({w/400} {q/300})"/>'
    out+=f'<g mask="url(#{fog_id})">'+rect(0,0,w,q,f"url(#{gradient_id})")
    for i in range(44):
        x=((i*71+7)%103)/103*w
        y=((i*43+21)%107)/107*q
        r=2+i%4
        out+=ell(x+1,y+1,r*1.5,r*2.1,"#64949F",'opacity=".49"')
        out+=ell(x,y,r*1.5,r*2.1,"#FFFFFF",'opacity=".46"')
    out+="</g>"
    out+=rect(2,2,w-4,q-4,"none",'stroke="#9A7054" stroke-width="4"')
    if state=="wiped":
        out+=marks(w,q,[CONTACTS[-1][0]],.34)
    elif state=="later":
        t=(32-12)/28
        incoming=.15*t*t*(3-2*t)
        out+=rect(0,0,w,q,"white",f'opacity="{incoming:.6f}" mask="url(#{clear_id})"')
    out+="</g>"
    return result+f'<g transform="translate(0 {rail})">{out}</g>'


def main():
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--check",action="store_true")
    flags=cli.parse_args()
    source=(SRC/"WindowFogArt.swift").read_text(encoding="utf-8")
    model=(SRC/"WindowFogStore.swift").read_text(encoding="utf-8")
    room=(SRC/"WindowFogRoom.swift").read_text(encoding="utf-8")
    assert "CGSize(width: 400, height: 300)" in source and "dx * dx + dy * dy <= 9" in model
    assert all(k in room for k in ("0xDDECEB","0xAFCED5","0x9A7054","0..<44"))
    rail=int(re.search(r"controls.frame\(height: (\d+)\)",room)[1])
    cols,rows=(int(re.search("static let "+n+r" = (\d+)",model)[1]) for n in ("columns","rows"))
    g,n=art(source,"garden")
    counts={"garden":n,**{k:art(source,k)[1] for k in ("lantern","seaside")}}
    strokes=[cells(p,cols,rows) for p in CONTACTS]
    mask=set().union(*strokes)
    assert all(strokes[i]==cells(tuple(reversed(p)),cols,rows) for i,p in enumerate(CONTACTS))
    assert 0 < len(mask) < cols*rows and all(0 <= p < cols*rows for p in mask)
    print(f"Original command plate rows {counts}; {len(mask)}/{cols*rows} clear cells across 3 contacts; opposite directions identical")
    if flags.check:
        return

    w,h=1787,1052
    result=(f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="{w}" height="{h}" viewBox="0 0 {w} {h}">'
            + rect(0,0,w,h,"#FFF4E1")
            + text(27,53,"Foggy Window · same art, same saved wipe",39)
            + text(27,91,"HOST SOURCE REPLAY  •  Original native Bunny Garden plate and mask  •  Not an iOS screenshot",22)
            + '<defs><g id="original-garden">'+g+"</g></defs>")
    for x,y,ww,hh,sel,title in [
        (27,160,1024,768,"fogged","1 · Before · landscape iPad 1,024 × 768 pt"),
        (1091,160,667,375,"wiped","2 · Wiped · landscape iPhone SE 667 × 375 pt"),
        (1091,592,667,375,"later","3 · Cosmetic mist · same phone at 32 s")]:
        result+=text(x,y-14,title,24)
        result+=f'<g transform="translate({x} {y})">'+pane(ww,hh,mask if sel!="fogged" else set(),cols,rows,sel,rail)+"</g>"
    result+=text(27,994,"True relative viewport proportions; zero-inset fixtures include the 59-point top rail. Native control icons omitted.",20)
    result+=text(27,1026,"Cosmetic sheen softens the wiped glass in state 3; the same 938 clear cells remain saved. No device timing.",20)
    result+="</svg>"
    OUT.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        s=Path(tmp)/"window-fog.svg"
        s.write_text(result,encoding="utf-8")
        subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-c:v","librsvg","-i",str(s),
                        "-frames:v","1","-q:v","3","-update","1",str(OUT)],check=True)


if __name__=="__main__":
    main()
