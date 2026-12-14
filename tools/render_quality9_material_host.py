"""Reconstruct selected tactile effect poses from source at phone/iPad sizes."""
import argparse
from pathlib import Path
import re
import subprocess
import tempfile
from types import SimpleNamespace
from math import atan2,degrees

from render_modes_identity_host import (ROOT,GAMES,SRC,load,stage,fog,rect,txt,plate)
from render_quality3_paint_host import frame
from render_water_paint_host import DEMO,mask,clips

OUT=ROOT/"docs/art/proof/native-aaa-quality9/material-contact-host.jpg"


def moisture(w,h,key,wet):
    cells=set().union(*(mask(points,96,72,3) for points in DEMO))
    bits=frame(0,0,w,h,key,{key:clips(cells,96,72)})
    if not wet: return bits
    bw=w-60
    for i,((x,y),age) in enumerate(zip(DEMO[-1],(.81,.64,.46,.25,.08))):
        a=.24*(1-max(0,(age-.22)/.64))
        spread=.65+.53*min(1,age/.22)
        tag=f"{key}-damp-{i}"
        bits+=f'<defs><radialGradient id="{tag}"><stop offset=".36" stop-color="#559EBD" stop-opacity="0"/><stop offset=".74" stop-color="#559EBD" stop-opacity="{a}"/><stop offset=".90" stop-color="#B0E2EC" stop-opacity="{a*.6}"/><stop offset="1" stop-color="#B0E2EC" stop-opacity="0"/></radialGradient></defs>'
        bits+=f'<ellipse cx="{60+x*bw}" cy="{y*h}" rx="{4*bw/96*spread}" ry="{4*h/72*spread}" fill="url(#{tag})"/>'
    return bits


def refog(w,h,key,window,bunny,elapsed=.33):
    prior=fog(w,h,key+"-prior",window,bunny)
    q=h-59
    inset=min(12,max(6,w*.014))
    pw,ph=w-2*inset,q-24
    f=max(0,min(1,(elapsed-.08)/.56))
    eased=f*f*(3-2*f)
    cx,cy=inset+pw*.50,59+7+ph*.72
    rx,ry=pw*.85*eased,ph*1.07*eased
    empty=SimpleNamespace(rect=window.rect,runs=window.runs,CONTACTS=window.CONTACTS,
                          cells=lambda *args:set(),ell=window.ell)
    clean=set().union(*(window.cells(p,96,72) for p in window.CONTACTS))
    def ellipse_path(ax,ay):
        return f"M{cx-ax} {cy}a{ax} {ay} 0 1 0 {2*ax} 0a{ax} {ay} 0 1 0 {-2*ax} 0z"
    rim=ellipse_path(rx*1.08,ry*1.08)+ellipse_path(rx,ry)
    return (prior+f'<defs><clipPath id="{key}-breath"><ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}"/></clipPath>'
            +f'<clipPath id="{key}-clean" transform="translate({inset} {59+7})">'
            +window.runs(clean,pw,ph,96,72,"white")+"</clipPath></defs>"
            +f'<g clip-path="url(#{key}-breath)"><g clip-path="url(#{key}-clean)">'
            +fog(w,h,key+"-full",empty,bunny)+"</g></g>"
            +f'<path d="{rim}" fill="#DAE9EB" fill-opacity=".29" fill-rule="evenodd" clip-path="url(#{key}-clean)"/>')


def held(w,h,bubble):
    q=h-59
    bits=rect(0,0,w,h,"#FDF8EE")+rect(0,57,w,2,"#2E4057")
    bits+=f'<svg y="59" width="{w}" height="{q}" overflow="hidden">'
    s=max(w/400,q/300)
    bits+=f'<use xlink:href="#meadow" transform="translate({(w-400*s)/2} {(q-300*s)/2}) scale({s})"/>'
    radius=bubble.fixture_size(w,h)
    for i,(u,v) in enumerate(bubble.POSITIONS):
        if i==0:
            u+=58/w
            v-=38/q
        x,y=u*w,v*q
        scale=(1.17,.90) if i==0 else (1,1)
        angle=degrees(atan2(-38,58)) if i==0 else 0
        r=radius
        bits+=f'<g transform="translate({x} {y}) rotate({angle}) scale({scale[0]} {scale[1]}) rotate({-angle})">'
        bits+=bubble.dot(0,0,r,"#D4F0F0",'fill-opacity=".49" stroke="#6FAEB9" stroke-width="2.6"')
        bits+=bubble.dot(0,0,r-4,"none",'stroke="#FDF8EE" stroke-opacity=".92" stroke-width="1.5"')
        cx,cy=-r*.36,-r*.49
        bits+=rect(cx-r*.305,cy-r*.075,r*.61,r*.15,"#FFFFFF",f'rx="{r*.075}" transform="rotate(-44 {cx} {cy})"')
        bits+=bubble.dot(r*.51,r*.42,r*.095,"#FFF2BE")+"</g>"
    return bits+"</svg>"


def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--check",action="store_true")
    args=ap.parse_args()
    checks={
        SRC/"WaterPaintDampTrail.swift":("0.86","0.65 + 0.53","0.24 *"),
        GAMES/"WindowFog/WindowFogDetails.swift":("breathDuration = 0.64","elapsed > 0.08"),
        GAMES/"BubbleGarden/BubbleGardenMotion.swift":("1 + 0.17 * strength","1 - 0.10 * strength"),
    }
    for source,values in checks.items():
        code=source.read_text(encoding="utf-8")
        assert all(v in code for v in values),source
    bubble,window=load("bubble_garden"),load("window_fog")
    water=(SRC/"WaterPaintArt.swift").read_text(encoding="utf-8")
    fogart=(GAMES/"WindowFog/WindowFogArt.swift").read_text(encoding="utf-8")
    bubbleart=(GAMES/"BubbleGarden/BubbleGardenArt.swift").read_text(encoding="utf-8")
    bunny,count=window.art(fogart,"garden")
    defs=[]
    for tone,wet in (("dry",False),("wet",True)):
        parts=re.findall(r'<(?:rect|ellipse|path) .*?/>',plate(water,"unicorn",wet))
        assert len(parts)==22
        defs.extend(f'<g id="{tone}-{i}">{part}</g>' for i,part in enumerate(parts))
    defs.append('<g id="meadow">'+"".join(bubble.plate(bubbleart,"meadow"))+"</g>")
    print(f"Production Unicorn and Meadow plus Fog Bunny:{count} command rows; six equal-scale viewport boxes")
    if args.check: return
    width,height=1320,2040
    svg=(f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="{width}" height="{height}">'
         +rect(0,0,width,height,"#FFF4E1")+txt(22,43,"Three materials under a finger",34)
         +txt(22,77,"HOST SOURCE REPLAY • Production scene assets • Not an iOS screenshot",22)
         +"<defs>"+"".join(defs)+"</defs>")
    for i,title in enumerate(("Water Paint · color blooms into paper",
                               "Window Fog · soft breath fills the wiped glass",
                               "Bubble Garden · the held membrane stretches")):
        row=118+i*634
        svg+=txt(22,row,title,25)
        for n,(x,w,h,name) in enumerate(((22,1024,768,"iPad"),(810,667,375,"iPhone SE"))):
            caption=(", wet trail" if n==0 else ", dry reveal") if i==0 else (", 0.27 s" if n==0 else ", 0.23 s") if i==1 else ""
            svg+=txt(x,row+29,f"{name} · {w} × {h} pt{caption}",19)
            k=f"pose-{i}-{n}"
            if i==0: bits=moisture(w,h,k,n==0)
            elif i==1: bits=refog(w,h,k,window,bunny,.27 if n==0 else .23)
            else: bits=held(w,h,bubble)
            svg+=f'<g transform="translate({x} {row+41}) scale(.735)">'+stage(0,0,w,h,bits)+"</g>"
    svg+=txt(22,2017,"Equal relative point scale. Static zero-inset source fixtures; native glyphs, timing and physical feedback omitted.",18)+"</svg>"
    OUT.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory() as temp:
        p=Path(temp)/"material.svg"
        p.write_text(svg,encoding="utf-8")
        subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-c:v","librsvg","-i",str(p),
                        "-frames:v","1","-q:v","3","-update","1",str(OUT)],check=True)
    print(f"{OUT.relative_to(ROOT)}: {width} × {height}; {OUT.stat().st_size} bytes")


if __name__=="__main__":
    main()
