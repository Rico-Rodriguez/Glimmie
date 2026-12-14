"""Compose original native mode assets at equal iPad/phone point proportions."""
import argparse
import importlib.util
from pathlib import Path
import re
import subprocess
import tempfile
from math import cos,sin,pi

from render_water_paint_host import ROOT, SRC, DEMO, rect, txt, plate, mask, clips
from render_quality3_paint_host import frame as paint_frame

OUT = ROOT / "docs/art/proof/native-aaa-modes-identity/three-modes-host.jpg"
GAMES = ROOT / "App/Sources/Games"


def load(folder):
    spec=importlib.util.spec_from_file_location("host_"+folder,ROOT/"tools"/folder/"render_host.py")
    mod=importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def stage(x,y,w,h,bits):
    return f'<svg x="{x}" y="{y}" width="{w}" height="{h}" overflow="hidden">{bits}</svg>'


def plate_layers(commands,w,h):
    scale=h/300
    x0=(w-400*scale)/2
    bits=""
    for part in re.findall(r'<(?:rect|ellipse|path) .*?/>',commands):
        wide='width="400.0"' in part or 'width="400"' in part
        x,sx=(0,w/400) if wide else (x0,scale)
        bits+=f'<g transform="translate({x} 0) scale({sx} {scale})">{part}</g>'
    assert bits
    return bits


def paint(w,h,key):
    cells=set().union(*(mask(points,96,72,3) for points in DEMO))
    bits=paint_frame(0,0,w,h,key,{key:clips(cells,96,72)})
    bw=w-60
    x,y=DEMO[-1][-1]
    a,b=4*bw/96,4*h/72
    xx,yy=x*bw+60,y*h
    bits+=f'<defs><radialGradient id="{key}-wet"><stop offset=".59" stop-color="#7DCBE2" stop-opacity="0"/><stop offset=".80" stop-color="#7DCBE2" stop-opacity=".32"/><stop offset="1" stop-color="#7DCBE2" stop-opacity="0"/></radialGradient></defs>'
    bits+=f'<ellipse cx="{xx}" cy="{yy}" rx="{a}" ry="{b}" fill="url(#{key}-wet)"/>'
    angle=-.35
    x1,y1=xx+a*.78*cos(angle-.52),yy+b*.78*sin(angle-.52)
    x2,y2=xx+a*.78*cos(angle+.52),yy+b*.78*sin(angle+.52)
    bits+=f'<path d="M{x1} {y1} A{a*.78} {b*.78} 0 0 1 {x2} {y2}" fill="none" stroke="#FFFFFF" stroke-opacity=".52" stroke-width="1.2" stroke-linecap="round"/>'
    return bits


def bubbles(w,h,popped,mod):
    q=h-59
    bits=rect(0,0,w,h,"#FDF8EE")+rect(0,57,w,2,"#2E4057")
    bits+=f'<svg y="59" width="{w}" height="{q}" overflow="hidden">'
    s=max(w/400,q/300)
    bits+=f'<use xlink:href="#meadow" transform="translate({(w-400*s)/2} {(q-300*s)/2}) scale({s})"/>'
    radius=mod.fixture_size(w,h)
    for i,(u,v) in enumerate(mod.POSITIONS):
        x,y=u*w,v*q
        r=radius*(.62 if i==0 and not popped else 1)
        if i==0 and popped:
            d=r*1.75
            top=y-d*.80
            bits+=f'<ellipse cx="{x}" cy="{top+d*.94}" rx="{d*.29}" ry="{d*.08}" fill="#47634A" opacity=".20"/>'
            bits+=f'<use xlink:href="#daisy" transform="translate({x-d/2} {top}) scale({d/100})"/>'
            t=.25
            ring=17+24*t
            bits+=mod.dot(x,y,ring,"none",f'stroke="#FDF8EE" stroke-width="{2.4*(1-t)}"')
            for k in range(5):
                theta=k*2*pi/5
                bits+=mod.dot(x+cos(theta)*ring,y+sin(theta)*ring,3.4*(1-t),"#F5CE72" if k%2==0 else "#FDF8EE")
            continue
        bits+=mod.dot(x,y,r,"#D4F0F0",'fill-opacity=".49" stroke="#6FAEB9" stroke-width="2.6"')
        bits+=mod.dot(x,y,r-4,"none",'stroke="#FDF8EE" stroke-opacity=".92" stroke-width="1.5"')
        cx,cy=x-r*.36,y-r*.49
        bits+=rect(cx-r*.305,cy-r*.075,r*.61,r*.15,"#FFFFFF",f'rx="{r*.075}" transform="rotate(-44 {cx} {cy})"')
        bits+=mod.dot(x+r*.51,y+r*.42,r*.095,"#FFF2BE")
    return bits+"</svg>"


def fog(w,h,key,mod,original):
    rail=59
    b=h-rail
    l=min(12,max(6,w*.014))
    pw,ph=w-l*2,b-24
    reveal=set().union(*(mod.cells(points,96,72) for points in mod.CONTACTS))
    fogged=mod.rect(0,0,pw,ph,"white")+mod.runs(reveal,pw,ph,96,72,"black")
    bits=rect(0,0,w,h,"#BD8D68")+rect(0,0,w,rail,"#FDF8EE")+rect(0,rail-2,w,2,"#2E4057")
    bits+=rect(0,h-17,w,17,"#D9AD84")
    bits+=rect(0,h-17,w,3,"#8F6453")
    bits+=f'<svg x="{l}" y="{rail+7}" width="{pw}" height="{ph}" overflow="hidden">'
    bits+=f'<defs><mask id="{key}-fog" maskUnits="userSpaceOnUse" x="0" y="0" width="{pw}" height="{ph}">{fogged}</mask>'
    bits+=f'<linearGradient id="{key}-wash" gradientUnits="userSpaceOnUse" x2="{pw/2}" y2="{ph}"><stop stop-color="#DDECEB" stop-opacity=".83"/><stop offset="1" stop-color="#AFCED5" stop-opacity=".94"/></linearGradient></defs>'
    bits+=plate_layers(original,pw,ph)
    for coords in (((.07,.13),(.19,.13),(.10,.37),(.04,.37)),((.21,.13),(.24,.13),(.15,.37),(.12,.37))):
        xy=" ".join(f"{x*pw},{y*ph}" for x,y in coords)
        bits+=f'<polygon points="{xy}" fill="#FFF4D2" opacity=".16"/>'
    bits+=f'<g mask="url(#{key}-fog)">'
    bits+=rect(0,0,pw,ph,f"url(#{key}-wash)")
    for i in range(44):
        x=((i*71+7)%103)/103*pw
        y=((i*43+21)%107)/107*ph
        r=2+i%4
        if i%5==0:
            bits+=rect(x+r*.55,y,1.3,r*4.5,"#64949F",'rx=".65" opacity=".26"')
        bits+=mod.ell(x+1,y+1,r*1.5,r*2.1,"#64949F",'opacity=".49"')
        bits+=mod.ell(x,y,r*1.5,r*2.1,"#FFFFFF",'opacity=".46"')
    bits+="</g>"
    bits+=rect(1,1,pw-2,ph-2,"none",'stroke="#8F6453" stroke-width="2"')
    return bits+"</svg>"


def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--check",action="store_true")
    args=ap.parse_args()
    bubble,window=load("bubble_garden"),load("window_fog")
    water=(SRC/"WaterPaintArt.swift").read_text(encoding="utf-8")
    fog_art=(GAMES/"WindowFog/WindowFogArt.swift").read_text(encoding="utf-8")
    bubble_art=(GAMES/"BubbleGarden/BubbleGardenArt.swift").read_text(encoding="utf-8")
    garden,count=window.art(fog_art,"garden")
    defs=[]
    for tone,wet in (("dry",False),("wet",True)):
        parts=re.findall(r'<(?:rect|ellipse|path) .*?/>',plate(water,"unicorn",wet))
        assert len(parts)==22
        defs.extend(f'<g id="{tone}-{i}">{part}</g>' for i,part in enumerate(parts))
    for key in ("meadow","daisy"):
        defs.append(f'<g id="{key}">{"".join(bubble.plate(bubble_art,key))}</g>')
    print(f"Original Unicorn and Meadow vectors, Fog Bunny {count} command rows; six equal-scale viewport boxes")
    if args.check:
        return
    ww,hh=1320,2040
    svg=(f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="{ww}" height="{hh}">'
         +rect(0,0,ww,hh,"#FFF4E1")+txt(22,43,"Three tactile modes · three different materials",34)
         +txt(22,77,"HOST SOURCE REPLAY • Original native scene assets • Not an iOS screenshot",22)
         +"<defs>"+"".join(defs)+"</defs>")
    for i,(title,mode) in enumerate((("Water Paint · wet color appears","paint"),
                                    ("Window Fog · a clear trail through glass","fog"),
                                    ("Bubble Garden · pop and reveal","bubble"))):
        row=118+i*634
        svg+=txt(22,row,title,26)
        svg+=txt(22,row+29,"iPad landscape 1024 × 768 pt",19)+txt(810,row+29,"iPhone SE landscape 667 × 375 pt",19)
        for n,(x,w,h) in enumerate(((22,1024,768),(810,667,375))):
            key=f"{mode}-{n}"
            if mode=="paint": bits=paint(w,h,key)
            elif mode=="fog": bits=fog(w,h,key,window,garden)
            else: bits=bubbles(w,h,n==1,bubble)
            svg+=f'<g transform="translate({x} {row+41}) scale(.735)">'+stage(0,0,w,h,bits)+"</g>"
    svg+=txt(22,2017,"Equal-scale zero-inset fixtures; native control icons and hardware playback/timing not shown.",18)+"</svg>"
    OUT.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory() as td:
        p=Path(td)/"modes.svg"
        p.write_text(svg,encoding="utf-8")
        subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-c:v","librsvg",
                        "-i",str(p),"-frames:v","1","-q:v","3","-update","1",str(OUT)],check=True)
    print(f"{OUT.relative_to(ROOT)}: {ww}×{hh}; {OUT.stat().st_size} bytes")


if __name__=="__main__":
    main()
