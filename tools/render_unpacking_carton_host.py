"""Replay the native carton transfer in real-proportion phone and iPad point boxes.

Uses the shipped Rainy Entryway geometry and original rain items. A static
source fixture, not a runtime screenshot, gesture/video or device measurement.
"""
import argparse
import ast
import hashlib
import math
from pathlib import Path
import re
import subprocess
import tempfile

from render_station_host_samples import ROOT, group, rect, text
from render_unpacking2_host import metrics
from render_overhaul_unpacking_host import literal, svg_art, ellipse

OUT=ROOT/"docs/art/proof/native-aaa-overhaul-unpacking/carton-transfer-host.jpg"
SRC=ROOT/"App/Sources/Games/Tidy"


def source_assets():
    swift=(SRC/"UnpackingCozyRoomsArt.swift").read_text(encoding="utf-8")
    model=(SRC/"UnpackingRooms.swift").read_text(encoding="utf-8")
    for piece in ('id: "rain-box-1", rect: CGRect(x: 154, y: 642, width: 126, height: 106)',
                  'id: "rain-box-2", rect: CGRect(x: 808, y: 642, width: 126, height: 106)',
                  'id: "rain-0", kind: .rainBoots','id: "rain-1", kind: .rainUmbrella',
                  'restY: 724, onlyKinds: [.rainBoots, .slippers]'):
        assert piece in model,piece
    result={key:svg_art(literal(swift,key))[0] for key in ("rainy","rainBoots","rainUmbrella")}
    carton=(SRC/"UnpackingCartonArt.swift").read_text(encoding="utf-8")
    for marker in ("0.255 * cos(hinge) - 0.36 * sin(hinge)","0.16 * sin(hinge)",
                   "0.13 * sin(hinge)","0.28 * sin(hinge)","0.035 * sin(hinge)"):
        assert marker in carton,marker
    panels=re.findall(r"Panel\(0x([0-9A-F]{6}), \[([^\]]+)\]\)",carton)
    assert len(panels)==15
    result["panels"]=panels
    return result


def item(bits,cx,cy,w,h,sx,sy,scale=1):
    unit=min(sx,sy)
    ww=w*unit/sx*scale
    hh=h*unit/sy*scale
    return group(bits,f"translate({cx-ww/2} {cy-hh/2}) scale({ww/100} {hh/100})")


def coordinate(expr,terms):
    def value(node):
        if isinstance(node,ast.Constant) and isinstance(node.value,(int,float)):
            return node.value
        if isinstance(node,ast.Name):
            return terms[node.id]
        if isinstance(node,ast.BinOp) and isinstance(node.op,(ast.Add,ast.Sub)):
            return value(node.left)+(1 if isinstance(node.op,ast.Add) else -1)*value(node.right)
        raise ValueError(expr)
    return value(ast.parse(expr.strip(),mode="eval").body)


def carton(assets,x,y,progress,next_id,sx,sy):
    w,h=126,106
    phase=progress*math.pi/2
    q=math.sin(phase)
    terms={"rearY":.105+.255*math.cos(phase)-.36*q,"wing":.16*q,"wingY":.13*q,
           "flapY":.36+.28*q,"flapX":.035*q}

    def draw(panels):
        out=""
        for c,coords in panels:
            a=[coordinate(v,terms) for v in coords.split(",")]
            points=" ".join(f"{x+xx*w},{y+yy*h}" for xx,yy in zip(a[::2],a[1::2]))
            out+=f'<polygon points="{points}" fill="#{c}"/>'
        return out

    behind=ellipse(x+w/2-w*1.12/2,y+h-6,w*1.12,16,"#825F48",'fill-opacity=".22"')
    behind+=draw(assets["panels"][:8])
    if next_id is not None and progress>.20:
        pw,ph=(108,91) if next_id=="rainBoots" else (106,124)
        scale=min(.68*w/pw,48/ph)*(.72+.28*progress)
        # The flaps and queue peek draw before the front lip, which clips
        # the lower ink with native opaque source layers rather than a mask.
        behind+=item(assets[next_id],x+w/2,y+12+h*.25*(1-progress),pw,ph,1,1,scale)
    return behind+draw(assets["panels"][8:])


def closed_carton(x,y):
    # Same idle p=0 sealed native shape (TidySceneArt.movingBox + tape/pips).
    w,h=126,106
    def mix(a,b,k):
        return "#"+"".join(f"{round(v+(t-v)*k):02x}" for v,t in zip(bytes.fromhex(a),bytes.fromhex(b)))
    card="D9A66F"
    light=mix(card,"FFFFFF",.42)
    shade=mix(card,"4A2E57",.26)
    deep=mix(card,"4A2E57",.42)
    line=mix(card,"4A2E57",.55)
    mid=x+w/2
    q=ellipse(mid-w*1.12/2,y+h-6,w*1.12,16,"#825F48",'fill-opacity=".22"')
    q+=f'<defs><linearGradient id="sealed-card"><stop stop-color="{light}"/><stop offset=".5" stop-color="#{card}"/><stop offset="1" stop-color="{shade}"/></linearGradient></defs>'
    for xc in (x,mid):
        q+=rect(xc,y-4,w/2,10,light,3,f'stroke="{line}" stroke-opacity=".8" stroke-width="2"')
    q+=rect(x+4,y,w-8,14,deep)
    q+=rect(x,y,w,h,"url(#sealed-card)",8,f'stroke="{line}" stroke-opacity=".8" stroke-width="3"')
    q+=rect(mid-14,y,28,h,"#EFD2A6",0,'fill-opacity=".9"')
    q+=group('<path d="M0 -5.6 C2.8 -15.4 21 -1.4 0 14 C-21 -1.4 -2.8 -15.4 0 -5.6 Z" fill="#D4829C"/>',
             f"translate({mid} {y+h/2+10})")
    q+=rect(mid-w*.48,y-6,w*.96,13,"#F5DFB5",3,'stroke="#C99E65" stroke-width="1.8"')
    for i in range(4):
        xx=mid+(i-1.5)*13
        q+=ellipse(xx-4.2,y+h-18.2,8.4,8.4,"#FFFFFF",'fill-opacity=".92"')
        q+=ellipse(xx-2.6,y+h-16.6,5.2,5.2,"#E2857E")
    return q


def carton_scene(assets,pose,sx,sy):
    first="rainBoots" if pose=="open" else "rainUmbrella"
    bits=carton(assets,154,642,.45 if pose=="open" else 1,first,sx,sy)+closed_carton(808,642)
    if pose=="held":
        cx,cy=377,701
        glyph_h=34*91/108
        bits+=rect(cx-25,cy-25,50,50,"#FFF4D9",10,'stroke="#825F48" stroke-width="2.5"')
        bits+=group(assets["rainBoots"],f"translate({cx-17} {cy-glyph_h/2}) scale(.34 {glyph_h/100})")
        bits+=item(assets["rainBoots"],325,560,108,91,sx,sy)
    if pose=="seated":
        bits+=item(assets["rainBoots"],435,678.5,108,91,sx,sy)
    return bits


def scene(assets,w,h,pose):
    sx,sy,rail,a=metrics(w,h)
    field_y=h*(1-a)
    items=carton_scene(assets,pose,sx,sy*a)
    bits=group(assets["rainy"]+items,f"translate(0 {field_y}) scale({sx} {sy*a})")
    bits+=rect(0,0,w,rail,"#FDF8EE")+rect(0,rail-2,w,2,"#2E4057")
    return f'<svg width="{w}" height="{h}" overflow="hidden">{bits}</svg>'


def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--check",action="store_true")
    args=ap.parse_args()
    assets=source_assets()
    W,H=1454,940
    d=rect(0,0,W,H,"#FFF4E1")
    d+=text(24,43,"Unpacking • from carton to boot tray",35)
    d+=text(24,79,"HOST SOURCE REPLAY • native carton, prop and room art • not iOS screenshots",21)
    for x,y,w,h,pose,title in (
            (24,157,1024,768,"open","1 · Halfway open • actual boots waiting"),
            (868,157,667,375,"held","2 · Picked up • next prop stays in carton"),
            (868,542,667,375,"seated","3 · Placed on the boot tray")):
        d+=text(x,y-32,title,24)
        d+=text(x,y-8,f'{"iPad" if w==1024 else "iPhone SE"} landscape • {w} × {h} pt',18)
        d+=group(scene(assets,w,h,pose),f"translate({x} {y}) scale(.82)")
    d+=text(24,885,"Equal relative point scale with nominal zero insets. Static source poses, not a live recording.",18)
    d+=text(24,915,"Toolbar glyphs and live feedback omitted. The source prop and support coordinates are unchanged.",18)
    svg=f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}">{d}</svg>'
    print("Rainy Entryway / two real cartons / actual boots and umbrella / three nominal viewport fixtures")
    if args.check:
        return
    OUT.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        path=Path(tmp)/"carton.svg"
        path.write_text(svg,encoding="utf-8")
        subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-c:v","librsvg",
                        "-i",str(path),"-frames:v","1","-q:v","3","-update","1",str(OUT)],check=True)
    print(OUT.relative_to(ROOT),OUT.stat().st_size,hashlib.sha256(OUT.read_bytes()).hexdigest())


if __name__=="__main__":
    main()
