"""Exact native art + Swift reveal contour replay. These are not iOS screenshots.

Run from repository root with Pillow and cached Swift 6 container + FFmpeg/librsvg.
Default writes overview JPG and pixel-resolution detail PNG beside this script.
"""
import argparse
import hashlib
import json
import math
from pathlib import Path
import re
import subprocess
import sys
import tempfile

from PIL import Image

ROOT=Path(__file__).resolve().parents[4]
sys.path.insert(0,str(ROOT/"tools"))
from render_station_host_samples import group, rect, text

GAMES=ROOT/"App/Sources/Games"
OUT=Path(__file__).resolve().parent
MODES=("WaterPaint","WindowFog")
VIEWPORTS=((1024,768,"iPad"),(667,375,"iPhone SE"))
SIZE={"WaterPaint":(96,72),"WindowFog":(96,72)}
KEY={"WaterPaint":"castle-garden","WindowFog":"lantern"}


def path_bounds_x(d):
    tokens=re.findall(r"[MLCQVHZ]|[+-]?(?:\d*\.\d+|\d+)",d)
    current,start=0,0
    vals=[]
    i=0
    while i<len(tokens):
        op=tokens[i]; i+=1
        if op=="Z":
            current=start
        elif op in ("M","L","H","V"):
            if op!="V":
                current=float(tokens[i]); vals.append(current)
            if op=="M":
                start=current
            i+=1 if op in ("H","V") else 2
        elif op in ("C","Q"):
            n=3 if op=="C" else 2
            xs=[current]+[float(tokens[i+2*j]) for j in range(n)]
            i+=2*n
            current=xs[-1]; vals.append(current)
            if n==2:
                x,y,z=xs
                t=(x-y)/(x-2*y+z) if x-2*y+z else -1
                if 0<t<1:
                    u=1-t
                    vals.append(u*u*x+2*u*t*y+t*t*z)
            else:
                x,y,z,b=xs
                a=-x+3*y-3*z+b
                v=2*(x-2*y+z)
                u=y-x
                roots=[]
                if abs(a)<1e-9:
                    if v: roots=[-u/v]
                elif v*v-4*a*u>=0:
                    disc=math.sqrt(v*v-4*a*u)
                    roots=[(-v-disc)/(2*a),(-v+disc)/(2*a)]
                for t in roots:
                    if 0<t<1:
                        p=1-t
                        vals.append(p**3*x+3*p*p*t*y+3*p*t*t*z+t**3*b)
        else:
            raise ValueError(d)
    return min(vals),max(vals)


def source(room,name):
    return (GAMES/room/name).read_text(encoding="utf-8")


def rows(room):
    swift=source(room,room+"Art.swift")
    key=KEY[room]
    pattern=rf'(?ms)^\s*"{key}":\s*"""\s*(.*?)\s*^\s*"""'
    table=re.search(pattern,swift)[1]
    pieces=[line.strip().split(maxsplit=2) for line in table.splitlines() if line.strip()]
    assert len(pieces)>=60, (room,len(pieces))
    return pieces


def enclosure(x,y,w,h,color,extra=""):
    return f'<ellipse cx="{x+w/2}" cy="{y+h/2}" rx="{w/2}" ry="{h/2}" fill="{color}" {extra}/>'


def plate(room,w,h,wet):
    s=h/300
    bits=[]
    for kind,ink,coords in rows(room):
        c="#"+ink
        if room=="WaterPaint" and not wet:
            assert "shadow ? 0.57 : 0.24" in source(room,room+"Art.swift")
            channels=tuple(bytes.fromhex(ink))
            strength=.57 if sum(a*b for a,b in zip(channels,(.2126,.7152,.0722)))<130 else .24
            c="rgb("+",".join(f"{100*(a*(1-strength)+b*strength)/255:.5f}%" for a,b in zip((250,241,218),channels))+")"
        if kind=="P":
            assert re.fullmatch(r"[MLCQHVZ0-9 .+-]+",coords),coords
            lo,hi=path_bounds_x(coords)
            elem=f'<path d="{coords}" fill="{c}"/>'
        else:
            x,y,width,height=map(float,coords.split())
            lo,hi=x,x+width
            assert kind in ("R","E")
            elem=(rect if kind=="R" else enclosure)(x,y,width,height,c)
        full=lo<=0 and hi>=400
        bits.append(group(elem,f"scale({w/400} {s})" if full else f"translate({(w-400*s)/2} 0) scale({s})"))
    return "".join(bits)


def pane(room,w,h):
    if room=="WaterPaint":
        return 60,0,w-60,h,0
    rail=59
    content=h-rail
    side=min(24,max(12,w*.023),w/4)
    top=min(14,max(8,content*.023),content/4)
    sill=min(46,max(26,content*.072),content/4)
    return side,rail+top,w-2*side,content-top-sill,sill


def fixture(room,w,h):
    # Stable test strokes in relative pane space. Convert from canonical
    # 400x300 art coordinates through actual centered full-height subject fit.
    art_strokes={
        "WaterPaint":(
            ((158,48),(181,40),(217,46),(242,61),(227,73),(175,69),(150,90),
             (163,108),(218,97),(256,113),(250,134),(215,125),(161,132),(155,152),
             (181,156),(213,146),(246,151),(263,174),(233,175),(198,177),(151,185),
             (135,208),(168,215),(229,203),(271,202),(289,222),(256,224),(210,231),
             (149,230),(123,253),(145,273),(199,270),(251,259),(294,254)),
            ((285,102),(315,92),(343,103),(353,124),(328,133),(287,131),
             (289,152),(310,153),(337,168),(352,190))),
        "WindowFog":(
            ((85,139),(117,137),(159,140),(176,155),(149,158),(97,160),(70,171),
             (83,187),(111,178),(152,177),(179,185),(165,202),(126,195),(77,202),
             (70,224),(101,223),(143,215),(172,230),(213,216),(229,234),(203,245),
             (160,250),(119,243),(67,246),(80,267),(132,267),(168,273),(214,263)),
            ((228,155),(259,142),(289,139),(323,156),(316,172),(285,161),(246,166),
             (230,182),(265,184),(317,189),(324,213),(287,210),(247,207),(233,224),
             (260,240),(303,227),(332,247))),
    }[room]
    scale=h/300
    return [[((w-400*scale)/2/w+x*scale/w,y/300) for x,y in s] for s in art_strokes]


def native_geometry():
    contour=source("WaterPaint","RevealContour.swift")
    bits=[contour]
    names=[]
    for room in MODES:
        whole=source(room,room+"Store.swift")
        a=whole.index(f"struct {room}Point")
        tail={"WaterPaint":"enum WaterPaintLayout","WindowFog":"struct WindowFogCanvas"}[room]
        bits.append(whole[a:whole.index(tail,a)])
        for i,(w,h,_) in enumerate(VIEWPORTS):
            _,_,pw,ph,_=pane(room,w,h)
            points=fixture(room,pw,ph)
            assert all(0<=x<=1 and 0<=y<=1 for stroke in points for x,y in stroke), (room,w)
            key=f"{room}-{i}"
            parts=[]
            for stroke in points:
                values=",".join(f"{room}Point(x:{x:.12f}, y:{y:.12f})" for x,y in stroke)
                parts.append(f"{room}Mask.cells(for:[{values}])")
            terms=".union(".join(parts)+")"*(len(parts)-1)
            bits.append(f'out["{key}"] = describe({terms})')
            names.append(key)
    main=r"""
func describe(_ cells: Set<Int>) -> [String: Any] {
    ["cells": cells.sorted(), "loops": RevealContour.smooth(cells, columns:96, rows:72).map { loop in
        loop.map { c in [c.enter.x,c.enter.y,c.vertex.x,c.vertex.y,c.exit.x,c.exit.y].map { Double($0) } }
    }]
}
var out: [String: Any] = [:]
"""
    script="\n".join(bits[:1]+bits[1:2]+[main]+bits[2:])
    script+="\nprint(String(data: try JSONSerialization.data(withJSONObject: out, options:[.sortedKeys]), encoding:.utf8)!)"
    raw=subprocess.run(["docker","run","--rm","-i","--network","none","--pull","never","swift:6.0","swift","-"],
                       input=script,text=True,capture_output=True)
    if raw.returncode:
        raise RuntimeError(raw.stderr)
    shapes=json.loads(raw.stdout)
    assert set(shapes)==set(names)
    adapter=source("WaterPaint","RevealContourPath.swift")
    assert "RevealContour.smooth" in adapter and "path.addQuadCurve" in adapter, "Native path adapter changed"
    for key,s in shapes.items():
        rounded=sum(z[:2]!=z[2:4] for loop in s["loops"] for z in loop)
        assert rounded>0 and 300<len(s["cells"])<4200
        print(key,len(s["cells"]),"exact native cells;",rounded,"curved joins")
    return shapes


def outline(s,w,h):
    sx,sy=w/96,h/72
    result=[]
    for loop in s["loops"]:
        for i,(a,b,c,d,e,f) in enumerate(loop):
            append=result.append
            append(f'{"M" if i==0 else "L"}{a*sx:.4f} {b*sy:.4f}')
            if (a,b)!=(e,f):
                append(f"Q{c*sx:.4f} {d*sy:.4f} {e*sx:.4f} {f*sy:.4f}")
        result.append("Z")
    return " ".join(result)


def raw_cells(s,w,h):
    sx,sy=w/96,h/72
    return "".join(f"M{x*sx} {y*sy}h{sx}v{sy}h{-sx}z" for n in s["cells"] for x,y in [(n%96,n//96)])


def stage(room,id,w,h,shape,old=False):
    x,y,pw,ph,sill=pane(room,w,h)
    path=raw_cells(shape,pw,ph) if old else outline(shape,pw,ph)
    tag=f"{id}-edge"
    d=rect(0,0,w,h,"#FDF8EE")
    if room=="WaterPaint":
        d+=rect(58,0,2,h,"#2E4057")
        d+=f'<svg x="{x}" width="{pw}" height="{ph}" overflow="hidden">'
        d+=f'<defs><clipPath id="{tag}"><path d="{path}"/></clipPath></defs>'
        d+=plate(room,pw,ph,False)+f'<g clip-path="url(#{tag})">'+plate(room,pw,ph,True)+"</g></svg>"
    else:
        e=y+ph
        d+=rect(0,57,w,2,"#2E4057")+rect(0,59,w,h-59,"#98716A")
        d+=rect(3,62,w-6,h-65,"#C6A284",5)+rect(x-5,y-5,pw+10,ph+10,"#826768",4)
        d+=rect(x-2,y-2,pw+4,ph+4,"#5D5665",1)
        d+=rect(0,e+2,w,sill*.57,"#E9BD91")+rect(0,e+2+sill*.57,w,sill*.28,"#A97D6D")
        d+=rect(w/2-31,e+5,62,min(12,sill*.39),"#997362",4)+rect(w/2-16,e+3,32,min(9,sill*.30),"#F6D395",4)
        d+=f'<svg x="{x}" y="{y}" width="{pw}" height="{ph}" overflow="hidden">'
        if old:
            d+=f'<defs><mask id="{tag}" maskUnits="userSpaceOnUse" x="0" y="0" width="{pw}" height="{ph}">'
            d+=rect(0,0,pw,ph,"white")+f'<path d="{path}" fill="black"/></mask></defs>'
        else:
            d+=f'<defs><clipPath id="{tag}"><path d="M0 0H{pw}V{ph}H0Z {path}" clip-rule="evenodd"/></clipPath></defs>'
        d+=plate(room,pw,ph,True)
        for pattern in (((.07,.13),(.19,.13),(.10,.37),(.04,.37)),((.21,.13),(.24,.13),(.15,.37),(.12,.37))):
            p=" ".join(f"{u*pw},{v*ph}" for u,v in pattern)
            d+=f'<polygon points="{p}" fill="#FFF4D2" opacity=".16"/>'
        d+=f'<defs><linearGradient id="{id}-wash" gradientUnits="userSpaceOnUse" x2="{pw/2}" y2="{ph}">'
        d+='<stop stop-color="#DDECEB" stop-opacity=".83"/><stop offset="1" stop-color="#AFCED5" stop-opacity=".94"/></linearGradient></defs>'
        d+=f'<g {"mask" if old else "clip-path"}="url(#{tag})">'+rect(0,0,pw,ph,f"url(#{id}-wash)")
        for i in range(44):
            bx=((i*71+7)%103)/103*pw
            by=((i*43+21)%107)/107*ph
            r=2+i%4
            if i%5==0:
                d+=rect(bx+r*.55,by,1.3,r*4.5,"#64949F",.65,'opacity=".26"')
            d+=enclosure(bx+1,by+1,r*1.5,r*2.1,"#64949F",'opacity=".49"')
            d+=enclosure(bx,by,r*1.5,r*2.1,"#FFFFFF",'opacity=".46"')
        d+="</g>"+rect(1,1,pw-2,ph-2,"none",0,'stroke="#5D5665" stroke-width="2"')+"</svg>"
    return f'<svg width="{w}" height="{h}" overflow="hidden">{d}</svg>'


def overview(shapes):
    w,h=1396,959
    d=rect(0,0,w,h,"#FFF4E1")
    d+=text(24,42,"Water Paint and Window Fog • newly illustrated scenes",33)
    d+=text(24,74,"HOST SOURCE REPLAY • actual native contour helper and painted vectors • not iOS screenshots",19)
    for i,room in enumerate(MODES):
        x=24+690*i
        d+=text(x,111,("Water Paint · Castle Garden","Window Fog · Moon Cottage")[i],25)
        for j,(vw,vh,device) in enumerate(VIEWPORTS):
            y=(156,674)[j]
            d+=text(x,y-12,f"{device} landscape • {vw} × {vh} pt",18)
            d+=group(stage(room,f"overview-{i}-{j}",vw,vh,shapes[f"{room}-{j}"]),
                     f"translate({x} {y}) scale(.63)")
    d+=text(24,936,"Equal nominal zero-inset point scale. Native glyphs, device DPI and physical contact omitted. See the separate edge detail.",17)
    return d,w,h


def detail(shapes):
    w,h=1426,1176
    d=rect(0,0,w,h,"#FFF4E1")
    d+=text(24,43,"Boundary zoom • identical saved cells before and after",33)
    d+=text(24,75,"HOST SOURCE REPLAY • lossless PNG • 1× nominal and 3× direct vector render • not iOS",19)
    for i,room in enumerate(MODES):
        y=142+500*i
        d+=text(24,y-15,("Water Paint · Castle Garden","Window Fog · Moon Cottage")[i],25)
        vw,vh,_=VIEWPORTS[1]
        x0,y0,pw,ph,_=pane(room,vw,vh)
        crop=(.37,.61) if i==0 else (.29,.59)
        for j,older in enumerate((True,False)):
            x=24+j*700
            cw=670
            d+=text(x,y+13,"Old: square grid outline" if older else "New: actual native smooth contour",19)
            center=(x0+pw*crop[0],y0+ph*crop[1])
            for idx,(zoom,dy,ch) in enumerate(((1,42,129),(3,204,253))):
                d+=text(x, y+dy-5, f"{zoom}× direct vector", 16)
                to=(cw/2-zoom*center[0],ch/2-zoom*center[1])
                view=stage(room,f"detail-{i}-{j}-{idx}",vw,vh,shapes[f"{room}-1"],old=older)
                d+=f'<svg x="{x}" y="{y+dy}" width="{cw}" height="{ch}" overflow="hidden">'+group(view,f"translate({to[0]} {to[1]}) scale({zoom})")+"</svg>"
    d+=text(24,1140,"Identical art and 96×72 saved cells. The newer path smooths the boundary without blurring the art or changing save bits.",18)
    return d,w,h


def render(build,stem,ext):
    body,w,h=build
    svg=f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}">{body}</svg>'
    with tempfile.TemporaryDirectory() as tmp:
        f=Path(tmp)/"fixture.svg"
        f.write_text(svg,encoding="utf-8")
        path=OUT/(stem+"."+ext)
        cmd=["ffmpeg","-hide_banner","-loglevel","error","-y","-c:v","librsvg","-i",str(f),"-frames:v","1"]
        if ext=="jpg":
            cmd+=["-q:v","3"]
        subprocess.run(cmd+["-update","1",str(path)],check=True)
        with Image.open(path) as img:
            assert img.size==(w,h)
        print(path.relative_to(ROOT),w,h,path.stat().st_size,hashlib.sha256(path.read_bytes()).hexdigest())


def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--check",action="store_true")
    args=ap.parse_args()
    shapes=native_geometry()
    main_scene=overview(shapes)
    zoom_scene=detail(shapes)
    if not args.check:
        render(main_scene,"water-fog-hd-host","jpg")
        render(zoom_scene,"water-fog-hd-edge-detail","png")


if __name__=="__main__":
    main()
