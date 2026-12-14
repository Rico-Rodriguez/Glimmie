"""Host replay of original Felt Board vectors and relative landscape source layouts."""
import argparse
from html import escape
from math import isclose
from pathlib import Path
import re
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "App/Sources/Games/FeltBoard"
OUT = ROOT / "docs/art/proof/native-aaa-felt-board/felt-board-viewport-host.jpg"
THEMES = "princess unicorn mermaid fairy bakery aquarium".split()


def box(x,y,w,h,c,extra=""):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{c}" {extra}/>'


def label(x,y,s,n=19):
    return (f'<text x="{x}" y="{y}" font-size="{n}" font-family="DejaVu Sans, sans-serif" '
            f'fill="#523D44">{escape(s)}</text>')


def read_plates():
    code = (SRC/"FeltBoardArt.swift").read_text(encoding="utf-8")
    raw = re.findall(r'(?ms)^\s*"([a-zA-Z0-9_-]+)": """\s*(.*?)\s*^\s*""",?',code)
    assert len(raw) == 30
    assert {key for key,_ in raw[:6]} == set(THEMES)
    out = {}
    rows = 0
    stitches = 0
    for index,(key,art) in enumerate(raw):
        name = ("board-" if index < 6 else "piece-")+key
        bits = []
        for line in art.splitlines():
            command,hexcolor,coordinates = line.strip().split(maxsplit=2)
            assert re.fullmatch(r"[\dA-Fa-f]{6}",hexcolor)
            op = command[-1]
            assert command in ("R","E","P","SR","SE","SP")
            if op == "P":
                assert re.fullmatch(r"[MLCZ0-9 .+-]+",coordinates)
                shape = f'path d="{coordinates}"'
            else:
                x,y,w,h = map(float,coordinates.split())
                assert w > 0 and h > 0
                shape = (f'rect x="{x}" y="{y}" width="{w}" height="{h}"' if op == "R" else
                         f'ellipse cx="{x+w/2}" cy="{y+h/2}" rx="{w/2}" ry="{h/2}"')
                if not bits and index < 6:
                    assert op == "R" and (x,y,w,h) == (0,0,400,300)
            rows += 1
            bits.append(f'<{shape} fill="#{hexcolor}"/>')
            if command.startswith("S"):
                clip = f"stitch-{name}-{rows}"
                bits.append(f'<clipPath id="{clip}"><{shape}/></clipPath>')
                bits.append(f'<{shape} clip-path="url(#{clip})" fill="none" stroke="#FFF1D8" '
                            'stroke-width="2.2" stroke-dasharray="1.8 3.6" stroke-linecap="round"/>')
                stitches += 1
        assert bits,name
        out[name] = "".join(bits)
    return out, rows, stitches


def use(name,x,y,scale):
    return f'<use xlink:href="#{name}" transform="translate({x} {y}) scale({scale})"/>'

def layout(w,h):
    rail = 59
    tray = max(74,min(148,w*.18))
    return w-tray,h-rail,tray,rail,min(96,max(50,(h-rail)*.20))


def stage(w,h,ox,oy,state,theme,pieces):
    bw,bh,tray,rail,d = layout(w,h)
    y_board = rail
    scale = max(bw/400,bh/300)
    bx,by = (bw-400*scale)/2,(bh-300*scale)/2
    bits = f'<g transform="translate({ox} {oy})">'
    bits += box(0,0,w,rail,"#FDF8EE") + box(0,rail-2,w,2,"#2E4057")
    bits += label(18,36,"59 pt native controls · icons omitted",16)
    bits += f'<svg y="{y_board}" width="{bw}" height="{bh}" overflow="hidden">'
    bits += use("board-"+theme,bx,by,scale)
    for i in range(120):
        x,y = ((i*71)%127)/127*bw,((i*43)%131)/131*bh
        bits += f'<path d="M{x} {y}l2 1" stroke="#FDF8EE" stroke-opacity=".32" stroke-width="1"/>'
    places = ((.29,.42),(.69,.42),(.29,.72))
    # Center grip; (-18.4,+13.8) is a 23-point excursion:
    # half the live flex range from the 12-point drag threshold to 34-point detachment.
    crown = bw*.69-18.4,bh*.42+13.8
    for index in range(len(places)):
        if state == "held" and index == 1:
            continue
        u,v = places[index]
        if state == "resat" and index == 1:
            u,v = crown[0]/bw,crown[1]/bh
        bits += use(pieces[index],bw*u-d/2,bh*v-d/2,d/100)
    if state == "held":
        cx,cy = crown
        bits += f'<g transform="translate({cx} {cy}) rotate(-5) translate(0 {d/2}) scale(1.026 .86) translate(0 {-d/2})">'
        bits += f'<g opacity=".23" transform="translate(1 4)">{use("ink-"+pieces[1],-d/2,-d/2,d/100)}</g>'
        bits += use(pieces[1],-d/2,-d/2,d/100) + "</g>"
    bits += "</svg>"
    bits += box(bw,rail,tray,bh,"#FDF8EE")
    bits += box(bw+4,rail+4,tray-8,bh-8,"#DBB89E",'rx="17" stroke="#2E4057" stroke-width="1.5" stroke-dasharray="5 4"')
    for i,name in enumerate(pieces):
        x,y = bw+tray/2,rail+bh*(i*2+1)/8
        bits += use(("slot-" if i < len(places) else "")+name,x-d/2,y-d/2,d/100)
    bits += box(0,0,w,h,"none",'stroke="#8E6878" stroke-width="1.5"') + "</g>"
    return bits


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--check",action="store_true")
    args = ap.parse_args()
    layers, rows, stitches = read_plates()
    room = (SRC/"FeltBoardRoom.swift").read_text(encoding="utf-8")
    store = (SRC/"FeltBoardStore.swift").read_text(encoding="utf-8")
    for term in ("static let chromeHeight: CGFloat = 59", "max(74, min(148, size.width * 0.18))",
                 "min(96, max(50, size.height * 0.20))", "(CGFloat(id) * 2 + 1) / 8"):
        assert term in room, term
    inventory = dict(re.findall(r"case \.(\w+): return \[([^\n\]]+)\]",store))
    assert set(inventory) == set(THEMES)
    for theme, names in inventory.items():
        assert len(re.findall(r'"([^"]+)"',names))==4, theme
    assert {key for key in layers if key.startswith("piece-")} == {
        "piece-"+key for names in inventory.values() for key in re.findall(r'"([^"]+)"',names)}
    assert layout(1024,768) == (876,709,148,59,96)
    assert all(isclose(a,b) for a,b in zip(layout(667,375),(546.94,316,120.06,59,63.2)))
    pieces = tuple("piece-"+key for key in ("princess","crown","carriage","rose"))
    assert set(pieces) <= layers.keys()
    print(f"6 boards, 24 pieces; {rows} original vector rows including {stitches} stitched shapes; 2 source layouts")
    if args.check:
        return
    w,h = 1787,1042
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="{w}" height="{h}">'
           + box(0,0,w,h,"#FFF4E1")
           + label(28,48,"Felt Board · put it down, lift it, place it again",36)
           + label(28,88,"HOST SOURCE REPLAY • Original native felt vectors • Not an iOS screenshot",23)
           + "<defs>")
    for name, art in layers.items():
        svg += f'<g id="{name}">{art}</g>'
        if name.startswith("piece-"):
            for kind, ink in (("slot","#A38273"),("ink","#2E4057")):
                recolored = re.sub(r'(?<==")#[\dA-Fa-f]{6}(?=")',ink,art)
                recolored = re.sub(r'(id="|url\(#)stitch-',r'\g<1>'+kind+"-stitch-",recolored)
                svg += f'<g id="{kind}-{name}">{recolored}</g>'
    svg += "</defs>"
    svg += label(28,139,"1 · Placed board · iPad landscape 1024 × 768 pt",25)
    svg += stage(1024,768,28,153,"placed","princess",pieces)
    svg += label(1089,139,"2 · Half peel at 23 pt · iPhone SE 667 × 375 pt",25)
    svg += stage(667,375,1089,153,"held","princess",pieces)
    svg += label(1089,564,"3 · Seated again · same phone viewport",25)
    svg += stage(667,375,1089,578,"resat","princess",pieces)
    svg += label(28,988,"Equal point scale, zero-inset fixture. Original matte faces and clipped dashed stitches.",21)
    svg += label(28,1019,"Static host proof only. No Apple runtime rendering, measured touch latency, sound or haptic verification.",21) + "</svg>"
    OUT.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        source = Path(tmp)/"replay.svg"
        source.write_text(svg,encoding="utf-8")
        subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-c:v","librsvg","-i",str(source),
                        "-frames:v","1","-q:v","3","-update","1",str(OUT)],check=True)
    print(f"{OUT.relative_to(ROOT)}: {w} × {h}; {OUT.stat().st_size} bytes")


if __name__ == "__main__":
    main()
