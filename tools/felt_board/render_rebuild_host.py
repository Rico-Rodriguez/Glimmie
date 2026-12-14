"""Felt Rebuild source-art and fixed viewport illustration, not iOS."""
import argparse
from pathlib import Path
import re
import subprocess
import tempfile

from render_host import ROOT, SRC, box, label

OUT = ROOT / "docs/art/proof/native-aaa-felt-rebuild/press-and-smooth-host.jpg"
PIECES = ("princess","crown","carriage","rose")


def mix(a,b,k):
    return "#" + "".join(f"{round(x+(y-x)*k):02x}" for x,y in zip(bytes.fromhex(a),bytes.fromhex(b)))


def weave(w,h,light,dark):
    paths = [[],[]]
    for row,y in enumerate(range(1,h,5)):
        for x in range(2 if row%2 else 5,w,8):
            paths[0].append(f"M{x} {y}l4 -.7")
            paths[1].append(f"M{x+2} {y+2}l.5 2")
    return "".join(f'<path d="{" ".join(d)}" stroke="{c}" stroke-opacity="{a}" stroke-width=".85" stroke-linecap="round"/>'
                   for d,c,a in zip(paths,("#FFF2D5","#7E6254"),(light,dark)))


def artwork():
    swift = (SRC/"FeltBoardArt.swift").read_text(encoding="utf-8")
    raw = re.findall(r'(?ms)^\s*"([a-zA-Z0-9_-]+)": """\s*(.*?)\s*^\s*""",?',swift)
    assert len(raw) == 30
    defs = []
    for index,(name,part) in enumerate(raw):
        if name not in PIECES:
            continue
        board = index < 6
        key = ("board-" if board else "piece-")+name
        art, silhouette = [], []
        for n,line in enumerate(part.splitlines()):
            cmd,col,coords = line.strip().split(maxsplit=2)
            op = cmd[-1]
            if op=="P":
                assert re.fullmatch(r"[MLCZ0-9 .+-]+",coords)
                shape=f'path d="{coords}"'
            else:
                x,y,w,h=map(float,coords.split())
                shape=(f'rect x="{x}" y="{y}" width="{w}" height="{h}"' if op=="R" else
                       f'ellipse cx="{x+w/2}" cy="{y+h/2}" rx="{w/2}" ry="{h/2}"')
            if cmd.startswith("S"):
                art.append(f'<{shape} fill="none" stroke="{mix(col,"E4C9A6",.17)}" stroke-width="2.5" stroke-dasharray=".4 2.3 1.4 4.1 .7 3.4" stroke-linecap="round"/>')
            art.append(f'<{shape} fill="#{col}"/>')
            silhouette.append(f'<{shape}/>')
            if cmd.startswith("S"):
                clip=f"{key}-edge-{n}"
                art.append(f'<clipPath id="{clip}"><{shape}/></clipPath>')
                art.append(f'<{shape} clip-path="url(#{clip})" fill="none" stroke="{mix(col,"FFF1D8",.5)}" stroke-width="2.2" stroke-dasharray="1.8 3.6" stroke-linecap="round"/>')
        defs.append(f'<g id="{key}">'+"".join(art))
        if board:
            defs.append(weave(400,300,.34,.20))
        else:
            defs.append(f'<clipPath id="{key}-face">'+ "".join(silhouette) + "</clipPath>")
            defs.append(f'<g clip-path="url(#{key}-face)">'+weave(100,100,.28,.23)+"</g>")
        defs.append("</g>")
    return "".join(defs)


def use(key,x,y,sx,sy=None):
    return f'<use xlink:href="#{key}" transform="translate({x} {y}) scale({sx} {sx if sy is None else sy})"/>'


def stage(x,y,w,h,state):
    rail=59
    tray=max(74,min(148,w*.18))
    bw,bh=w-tray,h-rail
    d=min(96,max(50,bh*.20))
    a=max(bw/400,bh/300)
    bits=f'<svg x="{x}" y="{y}" width="{w}" height="{h}" overflow="hidden">'
    bits+=box(0,0,w,h,"#FDF8EE")+box(0,rail-2,w,2,"#2E4057")
    bits+=label(14,36,"59 pt controls area · native glyphs omitted",16)
    bits+=f'<svg y="{rail}" width="{bw}" height="{bh}" overflow="hidden">'
    bits+=use("board-princess",(bw-400*a)/2,(bh-300*a)/2,a)
    for i,(key,u,v) in enumerate((("princess",.29,.42),("carriage",.29,.72),("crown",.65,.49))):
        if i==2 and state=="rest":
            continue
        xx,yy=u*bw,v*bh
        s=.96 if i==2 and state=="press" else .97 if i==2 and state=="smooth" else 1
        bits+=use("piece-"+key,xx-d*s/2,yy-d*s/2,d*s/100)
    bits+="</svg>"
    bits+=box(bw,rail,tray,bh,"#D7B7A2")+box(bw,rail,2,bh,"#2E4057")
    for i,key in enumerate(PIECES):
        xx,yy=bw+tray/2,rail+bh*(2*i+1)/8
        bits+=box(xx-d/2,yy-d/2,d,d,"#FDF8EE" if i==1 else "#E5C8B2",'rx="13"')
        if i==1:
            bits+=box(xx-d/2+1.5,yy-d/2+1.5,d-3,d-3,"none",'rx="11.5" stroke="#2E4057" stroke-width="3"')
        bits+=use("piece-"+key,xx-d/2,yy-d/2,d/100)
    return bits+"</svg>"


def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--check",action="store_true")
    args=ap.parse_args()
    source=(SRC/"FeltBoardRoom.swift").read_text(encoding="utf-8")
    for token in ("static let chromeHeight: CGFloat = 59", "max(74, min(148, size.width * 0.18))",
                  "min(96, max(50, size.height * 0.20))", "0xD7B7A2", "0xE5C8B2",
                  ".scaleEffect(reduced ? 1 : 0.96)", "? 0.97 : 1"):
        assert token in source, token
    layers=artwork()
    assert all("piece-"+key in layers for key in PIECES)
    print("Exact viewport fixtures: 1024x768 iPad and 667x375 iPhone SE, same point scale")
    if args.check:
        return
    w,h=1787,1042
    svg=f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="{w}" height="{h}">'
    svg+=box(0,0,w,h,"#FFF4E1")+label(28,48,"Felt Storyboard · lay down, press and smooth",37)
    svg+=label(28,88,"HOST SOURCE REPLAY • Original felt vectors • Not an iOS screenshot",23)
    svg+="<defs>"+layers+"</defs>"
    for (x,y,ww,hh,state,name) in ((28,153,1024,768,"rest","1 · Felt mat · iPad 1024 × 768 pt"),
                                  (1089,153,667,375,"press","2 · Press pose · iPhone SE 667 × 375 pt"),
                                  (1089,578,667,375,"smooth","3 · Smooth seated piece · same phone viewport")):
        svg+=label(x,y-14,name,24)+stage(x,y,ww,hh,state)
    svg+=label(28,984,"Equal-scale zero-inset landscape fixtures. Matte weave and reusable stock; no sticker silhouettes.",20)
    svg+=label(28,1017,"Static contact diagram, not iOS rendering, an audio/haptic test or a measured touch trace.",20)+"</svg>"
    OUT.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory() as t:
        p=Path(t)/"felt-rebuild.svg"
        p.write_text(svg,encoding="utf-8")
        subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-c:v","librsvg",
                        "-i",str(p),"-frames:v","1","-q:v","3","-update","1",str(OUT)],check=True)
    print(f"{OUT.relative_to(ROOT)}: {w} × {h}; {OUT.stat().st_size} bytes")


if __name__=="__main__":
    main()
