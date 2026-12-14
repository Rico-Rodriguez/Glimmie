"""Replay exact authored mode art in source-derived iPad and iPhone point boxes.

Requirements: Python 3.10+ and FFmpeg with librsvg; no network. These are host
source poses, not iOS UI screenshots or device timing traces.
"""
import argparse
import hashlib
import math
import re
import subprocess
import tempfile
from pathlib import Path

from render_station_host_samples import ROOT, group, rect, text

GAMES=ROOT/"App/Sources/Games"
OUT=ROOT/"docs/art/proof/native-aaa-overhaul-modes-gemini/modes-overhaul-host.jpg"
VIEWPORTS=((1024,768,"iPad"),(667,375,"iPhone SE"))


def read(room, name):
    return (GAMES/room/name).read_text(encoding="utf-8")


def table(source, key):
    # Native source stores canonical rows in a keyed triple-quoted dictionary.
    rows=re.search(rf'(?ms)^\s*"{key}":\s*"""\s*(.*?)\s*^\s*""",?',source)
    assert rows, key
    return [row.strip().split(maxsplit=2) for row in rows.group(1).splitlines() if row.strip()]


def ellipse(x,y,w,h,color,extra=""):
    return f'<ellipse cx="{x+w/2}" cy="{y+h/2}" rx="{w/2}" ry="{h/2}" fill="{color}" {extra}/>'


def circle(x,y,r,color,extra=""):
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{color}" {extra}/>'


def art(rows, color=lambda v:"#"+v):
    out=[]
    for kind,ink,values in rows:
        c=color(ink)
        if kind in ("P","SP"):
            assert re.fullmatch(r"[MLCZ .+0-9-]+",values),values
            command=f'<path d="{values}" fill="{c}"/>'
        else:
            x,y,w,h=map(float,values.split())
            assert kind in ("R","E","SR","SE") and min(w,h)>0
            command=(rect if kind.endswith("R") else ellipse)(x,y,w,h,c)
        out.append(command)
    return "".join(out)


def fit(body,source,w,h,x=0,y=0,fill=False):
    sw,sh=source
    s=(max if fill else min)(w/sw,h/sh)
    return f'<svg x="{x}" y="{y}" width="{w}" height="{h}" viewBox="0 0 {sw} {sh}" preserveAspectRatio="xMidYMid {"slice" if fill else "meet"}">{body}</svg>'


def bounds(b,room,w,h):
    assert w>0 and h>0,room
    return f'<svg width="{w}" height="{h}" viewBox="0 0 {w} {h}">{b}</svg>'


from render_modes_identity_host import load
from render_water_paint_host import mask as paint_mask, clips as paint_clips, rgb as paint_rgb
import importlib.util
import sys


def wire_felt():
    here=ROOT/"tools/felt_board"
    sys.path.insert(0,str(here))
    try:
        spec=importlib.util.spec_from_file_location("overhaul_felt",here/"render_rebuild_host.py")
        obj=importlib.util.module_from_spec(spec)
        spec.loader.exec_module(obj)
        return obj
    finally:
        sys.path.pop(0)


def spans(row):
    kind,_,values=row
    if kind!="P":
        x,_,width,_=map(float,values.split())
        return x<=0 and x+width>=400
    tokens=re.findall(r"[MLCZ]|[+-]?(?:\d*\.\d+|\d+)",values)
    points=[]
    x=start=0
    n=0
    while n<len(tokens):
        op=tokens[n]
        n+=1
        if op=="Z":
            x=start
        elif op in "ML":
            x=float(tokens[n]); n+=2
            if op=="M":
                start=x
            points.append(x)
        elif op=="C":
            a,b,c=(float(tokens[n+i]) for i in (0,2,4)); n+=6
            points.append(c)
            w=-x+3*a-3*b+c
            v=2*(x-2*a+b)
            u=a-x
            roots=[]
            if abs(w)<1e-9:
                if abs(v)>1e-9:
                    roots=[-u/v]
            elif v*v-4*w*u>=0:
                discriminant=math.sqrt(v*v-4*w*u)
                roots=[(-v-discriminant)/(2*w),(-v+discriminant)/(2*w)]
            for t in roots:
                if 0<t<1:
                    p=1-t
                    points.append(p**3*x+3*p*p*t*a+3*p*t*t*b+t**3*c)
            x=c
        else:
            raise ValueError(values)
    return min(points)<=0 and max(points)>=400


def reveal_art(rows,w,h,color=lambda v:"#"+v):
    s=h/300
    return "".join(group(art([row],color),
                    f"scale({w/400} {s})" if spans(row) else f"translate({(w-400*s)/2} 0) scale({s})")
                   for row in rows)


def paint(w,h,key):
    source=read("WaterPaint","WaterPaintArt.swift")
    rows=table(source,"kingfisher")
    assert len(rows)>=18
    rail=60
    bw=w-rail
    contacts=(
        ((.40,.37),(.48,.32),(.59,.28),(.70,.30),(.81,.34),(.86,.39),(.78,.40),(.67,.35),(.57,.37),(.48,.41)),
        ((.52,.43),(.61,.41),(.72,.42),(.79,.45),(.76,.47),(.64,.48),(.55,.50)),
        ((.25,.59),(.34,.55),(.44,.54),(.53,.56),(.60,.58),(.67,.58),(.76,.56),(.86,.56)),
        ((.32,.68),(.43,.69),(.55,.70),(.66,.70),(.75,.68),(.90,.66)),
    )
    cells=set().union(*(paint_mask(seg,96,72,3) for seg in contacts))
    assert 0.12*6912<len(cells)<.5*6912
    out=rect(0,0,w,h,"#FDF8EE")+rect(rail-2,0,2,h,"#2E4057")
    out+=f'<svg x="{rail}" width="{bw}" height="{h}" overflow="hidden">'
    out+=f'<defs><clipPath id="{key}-mask" transform="scale({bw/400} {h/300})">'
    out+=paint_clips(cells,96,72)+"</clipPath></defs>"
    for wet in (False,True):
        if wet: out+=f'<g clip-path="url(#{key}-mask)">'
        out+=reveal_art(rows,bw,h,lambda hex:paint_rgb(hex,wet))
        if wet: out+="</g>"
    x,y=contacts[-1][-1]
    out+=f'<defs><radialGradient id="{key}-wet"><stop offset=".59" stop-color="#64B6AE" stop-opacity="0"/>'
    out+='<stop offset=".80" stop-color="#64B6AE" stop-opacity=".32"/>'
    out+='<stop offset="1" stop-color="#64B6AE" stop-opacity="0"/></radialGradient></defs>'
    out+=ellipse(x*bw-4*bw/96,y*h-4*h/72,8*bw/96,8*h/72,f"url(#{key}-wet)")
    return out+"</svg>"


def fog(w,h,key):
    mod=load("window_fog")
    source=read("WindowFog","WindowFogDetails.swift")
    for literal in ("size.width * 0.023","size.height * 0.072","0xC6A284","0xF6D395"):
        assert literal in source,literal
    rows=table(read("WindowFog","WindowFogArt.swift"),"garden")
    assert len(rows)>=49, "must use the new window art"
    rail=59
    bh=h-rail
    side=min(24,max(12,w*.023),w/4)
    top=min(14,max(8,bh*.023),bh/4)
    sill=min(46,max(26,bh*.072),bh/4)
    pw,ph=w-2*side,bh-top-sill
    edge=rail+top+ph
    out=rect(0,0,w,h,"#FDF8EE")+rect(0,rail-2,w,2,"#2E4057")
    out+=rect(0,rail,w,bh,"#98716A")+rect(3,rail+3,w-6,bh-6,"#C6A284",5)
    out+=rect(side-5,rail+top-5,pw+10,ph+10,"#826768",4)
    out+=rect(side-2,rail+top-2,pw+4,ph+4,"#5D5665",1)
    out+=rect(0,edge+2,w,sill*.57,"#E9BD91")
    out+=rect(0,edge+2+sill*.57,w,sill*.28,"#A97D6D")
    out+=rect(w/2-31,edge+5,62,min(12,sill*.39),"#997362",4)
    out+=rect(w/2-16,edge+3,32,min(9,sill*.30),"#F6D395",4)
    paths=(
        ((.37,.35),(.46,.33),(.57,.35),(.60,.41),(.53,.43),(.43,.41),(.37,.43),(.35,.49),(.43,.51),
         (.53,.48),(.60,.49),(.65,.55),(.57,.57),(.47,.55),(.38,.58),(.36,.64),(.47,.65),(.56,.63)),
        ((.46,.69),(.55,.69),(.63,.65),(.72,.64),(.76,.68),(.71,.74),(.62,.74),(.55,.76),(.47,.75)),
    )
    revealed=set().union(*(mod.cells(p,96,72) for p in paths))
    out+=f'<svg x="{side}" y="{rail+top}" width="{pw}" height="{ph}" overflow="hidden">'
    out+=f'<defs><mask id="{key}-fog" maskUnits="userSpaceOnUse" x="0" y="0" width="{pw}" height="{ph}">'
    out+=rect(0,0,pw,ph,"white")+mod.runs(revealed,pw,ph,96,72,"black")+"</mask>"
    out+=f'<linearGradient id="{key}-wash" gradientUnits="userSpaceOnUse" x2="{pw/2}" y2="{ph}">'
    out+='<stop stop-color="#DDECEB" stop-opacity=".83"/><stop offset="1" stop-color="#AFCED5" stop-opacity=".94"/></linearGradient></defs>'
    out+=reveal_art(rows,pw,ph)
    for reflect in (((.07,.13),(.19,.13),(.10,.37),(.04,.37)),((.21,.13),(.24,.13),(.15,.37),(.12,.37))):
        xy=" ".join(f"{x*pw},{y*ph}" for x,y in reflect)
        out+=f'<polygon points="{xy}" fill="#FFF4D2" opacity=".16"/>'
    out+=f'<g mask="url(#{key}-fog)">'+rect(0,0,pw,ph,f"url(#{key}-wash)")
    for i in range(44):
        x=((i*71+7)%103)/103*pw
        y=((i*43+21)%107)/107*ph
        r=2+i%4
        if i%5==0:
            out+=rect(x+r*.55,y,1.3,r*4.5,"#64949F",.65,'opacity=".26"')
        out+=ellipse(x+1,y+1,r*1.5,r*2.1,"#64949F",'opacity=".49"')
        out+=ellipse(x,y,r*1.5,r*2.1,"#FFFFFF",'opacity=".46"')
    out+="</g>"+rect(1,1,pw-2,ph-2,"none",0,'stroke="#5D5665" stroke-width="2"')
    return out+"</svg>"


def vignette():
    pond=ellipse(541,386,558,281,"#618B76")+ellipse(550,394,540,265,"#83C5C6")
    pond+=ellipse(572,411,496,231,"none",'stroke="#AFDDCF" stroke-width="4"')
    for i,(x,y) in enumerate(((679,498),(847,471),(910,540))):
        pond+=group('<path d="M13 0 Q-26 -35 -37 0 Q-21 31 38 6 Q47 -9 28 -10 Z" '
                    'fill="#729C78" stroke="#50765B" stroke-width="3"/>',f"translate({x} {y})")
        if i!=1:
            for dx in (-17,0,17):
                pond+=ellipse(x-13+dx,y-24+abs(dx)*.45,26,27,"#F4A69C",'stroke="#BA756C" stroke-width="2"')
            pond+=ellipse(x-6,y-13,12,12,"#FFE296")
    for i,x in enumerate((174,259,347,430,503)):
        y=548-16*i
        pond+=ellipse(x,y+5,72-3*i,28,"#8B8C74")
        pond+=ellipse(x,y,72-3*i,28,"#CBBF9D",'stroke="#897F66" stroke-width="2"')
    return pond


def wand():
    out=""
    for c,s in (("#653D36",8),("#FFBF79",4)):
        out+=f'<path d="M23 26 L30 43" stroke="{c}" stroke-width="{s}" stroke-linecap="round"/>'
    for c,s in (("#653D36",5),("#73BD9A",2.5)):
        out+=circle(20,18,11,"none",f'stroke="{c}" stroke-width="{s}"')
    for x,y,r in ((33,9,5),(40,16,3)):
        out+=circle(x,y,r,"#D4F0F0",'stroke="#6FAEB9" stroke-width="1.5"')
    return out


def bubble(w,h,key):
    src=read("BubbleGarden","BubbleGardenVignette.swift")
    for literal in ("x: 550, y: 394, width: 540, height: 265","x: 679, y: 498",
                    "174.0, 259, 347, 430, 503","x: 23, y: 26"):
        assert literal in src,literal
    sky=art(table(read("BubbleGarden","BubbleGardenArt.swift"),"meadow"))
    rail=59
    ph=h-rail
    out=rect(0,0,w,h,"#FDF8EE")+rect(0,rail-2,w,2,"#2E4057")
    out+=fit(wand(),(48,48),42,42,w-52,8)
    out+=f'<svg y="{rail}" width="{w}" height="{ph}" overflow="hidden">'
    out+=fit(sky,(400,300),w,ph,fill=True)+group(vignette(),f"scale({w/1000} {ph/600})")
    x,y=w*.28,ph*.50
    r=min(54,max(25,min(w,ph)*.083))
    out+=circle(x,y,r,"#D4F0F0",'fill-opacity=".49" stroke="#6FAEB9" stroke-width="2.6"')
    out+=circle(x,y,r-4,"none",'stroke="#FDF8EE" stroke-opacity=".92" stroke-width="1.5"')
    xx,yy=x-r*.36,y-r*.49
    out+=rect(xx-r*.305,yy-r*.075,r*.61,r*.15,"#FFFFFF",r*.075,f'transform="rotate(-44 {xx} {yy})"')
    out+=circle(x+r*.51,y+r*.42,r*.095,"#FFF2BE")
    return out+"</svg>"


def felt(w,h,key):
    mod=wire_felt()
    # Inherited rendering algorithm reads the CURRENT canonical native art rows.
    art_source=read("FeltBoard","FeltBoardArt.swift")
    assert len(table(art_source,"princess"))>=31, "must use stitched castle replacement"
    stage=mod.stage(0,0,w,h,"smooth")
    return re.sub(r'<text [^>]+>59 pt controls area[^<]+</text>',"",stage)


def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--check",action="store_true")
    args=ap.parse_args()
    modes=(("Water Paint · Kingfisher at Willow Bridge",paint),
           ("Window Fog · Raincoat bunny window",fog),
           ("Bubble Garden · new lily pond and blow wand",bubble),
           ("Felt Board · new stitched castle mat",felt))
    cw,ch=1312,2710
    d=rect(0,0,cw,ch,"#FFF4E1")+'<defs>'+wire_felt().artwork()+'</defs>'
    d+=text(22,43,"Four native play rooms • new illustrated scenes",32)
    d+=text(22,77,"HOST SOURCE REPLAY • production art • not iOS screenshots",22)
    for i,(title,render) in enumerate(modes):
        y=118+i*650
        d+=text(22,y,title,26)
        for j,(w,h,device) in enumerate(VIEWPORTS):
            x=(22,792)[j]
            d+=text(x,y+30,f"{device} landscape • {w} × {h} pt",19)
            bits=render(w,h,f"mode-{i}-{j}")
            d+=group(bounds(bits,title,w,h),f"translate({x} {y+43}) scale(.73)")
    d+=text(22,ch-22,"Equal relative point scale, zero-inset fixtures. Live Apple controls and physical timing not recorded.",18)
    svg=f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="{cw}" height="{ch}">{d}</svg>'
    print("4 visibly new native samples; 8 relative viewport boxes (1024x768 / 667x375)")
    if args.check:
        return
    OUT.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        path=Path(tmp)/"new-modes.svg"
        path.write_text(svg,encoding="utf-8")
        subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-c:v","librsvg","-i",str(path),
                        "-frames:v","1","-q:v","4","-update","1",str(OUT)],check=True)
    print(OUT.relative_to(ROOT),OUT.stat().st_size,hashlib.sha256(OUT.read_bytes()).hexdigest())


if __name__=="__main__":
    main()
