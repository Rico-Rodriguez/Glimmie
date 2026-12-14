"""Exact native Water Paint command and grid-mask replay from source, not iOS."""
import argparse
import html
import math
from pathlib import Path
import re
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "App/Sources/Games/WaterPaint"
OUT = ROOT / "docs/art/proof/native-aaa-water-paint/water-paint-viewport-host.jpg"

# Chosen normalized gesture samples. Three distinct contacts: no bridging.
DEMO = (
    ((.28, .29), (.355, .25), (.42, .27), (.47, .34), (.45, .40), (.38, .43), (.32, .47), (.26, .49)),
    ((.60, .48), (.70, .44), (.77, .47), (.80, .52), (.78, .61), (.70, .65)),
    ((.34, .66), (.39, .68), (.45, .68), (.53, .65), (.62, .61)),
)


def rect(x, y, w, h, fill, extra=""):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{fill}" {extra}/>'


def txt(x, y, message, size=20):
    return (f'<text x="{x}" y="{y}" font-size="{size}" fill="#543943" '
            f'font-family="DejaVu Sans, sans-serif">{html.escape(message)}</text>')


def rgb(color, wet):
    c = tuple(bytes.fromhex(color))
    if wet:
        return "#" + color
    k = .32 if sum(a*b for a, b in zip(c, (.2126,.7152,.0722))) < 130 else .22
    return "rgb(" + ",".join(f"{100*(a*(1-k)+b*k)/255:.5f}%" for a,b in zip((250,241,218), c)) + ")"


def plate(src, scene, wet):
    pattern = rf'(?ms)^\s*"{re.escape(scene)}": """\s*(.*?)\s*^\s*""",?'
    rows = re.search(pattern, src)[1].splitlines()
    assert len(rows) >= 18
    out = ""
    for l in rows:
        typ, hexcolor, args = l.strip().split(maxsplit=2)
        color = rgb(hexcolor, wet)
        if typ == "P":
            assert re.fullmatch(r"[MLCZ0-9 .+-]+", args), args
            out += f'<path d="{args}" fill="{color}"/>'
        elif typ in ("R","E"):
            x,y,w,h = map(float,args.split())
            assert w > 0 and h > 0
            if typ == "R":
                out += rect(x,y,w,h,color)
            else:
                out += f'<ellipse cx="{x+w/2}" cy="{y+h/2}" rx="{w/2}" ry="{h/2}" fill="{color}"/>'
        else:
            raise ValueError(typ)
    return out


def mask(points, cols, rows, radius):
    cells = set()

    def stamp(x,y):
        cx,cy = math.floor(x+.5),math.floor(y+.5)
        for dy in range(-radius,radius+1):
            for dx in range(-radius,radius+1):
                a,b = cx+dx,cy+dy
                if dx*dx+dy*dy <= radius*radius and 0 <= a < cols and 0 <= b < rows:
                    cells.add(b*cols+a)

    x,y = points[0]
    px,py = x*(cols-1),y*(rows-1)
    stamp(px,py)
    for x,y in points[1:]:
        ax,ay = x*(cols-1),y*(rows-1)
        dx,dy = ax-px,ay-py
        n = max(1,math.ceil(max(abs(dx),abs(dy))))
        for i in range(1,n+1):
            stamp(px+dx*i/n,py+dy*i/n)
        px,py = ax,ay
    return cells


def clips(cells,cols,rows):
    parts = []
    for y in range(rows):
        start = None
        for x in range(cols+1):
            if x < cols and y*cols+x in cells:
                if start is None:
                    start = x
            elif start is not None:
                parts.append(rect(start*400/cols,y*300/rows,(x-start)*400/cols,300/rows,"white"))
                start = None
    return "".join(parts)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check",action="store_true",help="Verify seven authored dry/wet pairs and grid replay without writing proof.")
    arg = parser.parse_args()
    art = (SRC / "WaterPaintArt.swift").read_text(encoding="utf-8")
    assert "CGSize(width: 400, height: 300)" in art and "< 130 ? 0.32 : 0.22" in art
    m = (SRC / "WaterPaintStore.swift").read_text(encoding="utf-8")
    cols,rows,radius = (int(re.search("static let "+n+r" = (\d+)",m)[1]) for n in ("columns","rows","radius"))
    cells = set().union(*(mask(p,cols,rows,radius) for p in DEMO))
    assert len(cells) > cols*rows*.08 and len(cells) < cols*rows*.35
    assert all(0 <= i < cols*rows for i in cells)
    for scene in ("princess","unicorn","fairy","mermaid","forest","bakery","aquarium"):
        d,w=plate(art,scene,False),plate(art,scene,True)
        geometry=lambda s: re.sub(r'fill="[^"]+"',"",s)
        assert d and geometry(d)==geometry(w) and d!=w,scene
    print(f"7 registered dry/wet plates; {len(cells)}/{cols*rows} cells in replay ({len(DEMO)} independent contacts)")
    if arg.check:
        return

    w,h = 1787,1040
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="{w}" height="{h}" viewBox="0 0 {w} {h}">'
           + rect(0,0,w,h,"#FFF4E1")
           + txt(28,52,"Water Paint Reveal · one picture, three states",38)
           + txt(28,91,"HOST SOURCE REPLAY • Original native art and mask geometry • Not an iOS screenshot",22))
    svg += '<defs><g id="dry">' + plate(art,"unicorn",False) + '</g><g id="wet">' + plate(art,"unicorn",True) + "</g>"
    svg += '<clipPath id="whole"><path d="M0 0H400V300H0Z"/></clipPath>'
    svg += '<clipPath id="mask">' + clips(cells,cols,rows) + "</clipPath></defs>"

    def stage(ox,oy,x,y,state):
        use = lambda key: f'<use xlink:href="#{key}"/>'
        bits = use("wet" if state=="wet" else "dry")
        if state=="partial":
            bits += '<g clip-path="url(#mask)">' + use("wet") + "</g>"
        return (f'<g transform="translate({ox} {oy}) scale({x/400:.12f} {y/300:.12f})">'
                f'<g clip-path="url(#whole)">{bits}</g></g>'
                + rect(ox,oy,x,y,"none",'stroke="#805866" stroke-width="1.5"'))

    svg += txt(28,147,"1 · Dry paper · iPad 1,024 × 768 pt",25)
    svg += stage(28,164,1024,768,"dry")
    svg += txt(1089,147,"2 · During · iPhone SE 667 × 375 pt",25)
    svg += stage(1089,164,667,375,"partial")
    svg += txt(1089,572,"3 · Fully revealed · same iPhone SE viewport",24)
    svg += stage(1089,588,667,375,"wet")
    svg += txt(28,985,"Actual relative landscape point size, zero-inset fixture. Native chrome, runtime haptics and measured performance are not shown.",20)
    svg += txt(28,1017,"Same authored paths in all states. Partial state clips wet art with the 96 × 72 radius-3 cell brush from three sample gestures.",19)
    svg += "</svg>"
    OUT.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory() as t:
        source=Path(t)/"replay.svg"
        source.write_text(svg,encoding="utf-8")
        subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-c:v","librsvg","-i",
                        str(source),"-frames:v","1","-q:v","3","-update","1",str(OUT)],check=True)


if __name__ == "__main__":
    main()
