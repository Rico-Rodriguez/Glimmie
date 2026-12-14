"""Replay authored Bubble Garden plates and an explicitly labeled presentation fixture."""
import argparse
from html import escape
from math import cos, pi, sin
from pathlib import Path
import re
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "App/Sources/Games/BubbleGarden"
OUT = ROOT / "docs/art/proof/native-aaa-bubble-garden/bubble-garden-viewport-host.jpg"
SCENES = "meadow pond twilight".split()
REVEALS = "daisy tulip sunflower butterfly ladybug bunny".split()
POSITIONS = ((.28,.50),(.51,.67),(.72,.44))
RAIL = 59


def box(x,y,w,h,color,attrs=""):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{color}" {attrs}/>'


def dot(x,y,r,color,attrs=""):
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{color}" {attrs}/>'


def label(x,y,word,size=20):
    return (f'<text x="{x}" y="{y}" font-size="{size}" fill="#58444B" '
            f'font-family="DejaVu Sans, sans-serif">{escape(word)}</text>')


def plate(code, key):
    pattern = rf'(?ms)^\s*"{key}": """\s*(.*?)\s*^\s*""",?'
    parsed = re.search(pattern, code)
    if not parsed:
        raise ValueError(f"Missing canonical rows for {key}")
    commands = []
    for row in parsed[1].splitlines():
        kind, ink, args = row.strip().split(maxsplit=2)
        assert re.fullmatch(r"[\dA-Fa-f]{6}", ink)
        color = "#" + ink
        if kind == "P":
            assert re.fullmatch(r"[MLCZ0-9 .+-]+", args), args
            commands.append(f'<path d="{args}" fill="{color}"/>')
        else:
            x,y,w,h = map(float,args.split())
            assert kind in ("R","E") and w > 0 and h > 0
            commands.append(box(x,y,w,h,color) if kind == "R" else
                            f'<ellipse cx="{x+w/2}" cy="{y+h/2}" rx="{w/2}" ry="{h/2}" fill="{color}"/>')
    assert len(commands) >= 4, key
    return commands


def fixture_size(width, height):
    return min(54, max(25, min(width,height-RAIL)*.083))


def stage(width, height, ox, oy, state):
    scene_h = height-RAIL
    radius = fixture_size(width,height)
    puffs = [(x*width,y*scene_h) for x,y in POSITIONS]
    source = f'<g transform="translate({ox} {oy})">' + box(0,0,width,RAIL,"#FDF8EE")
    source += label(18,37,"59 pt native rail area · control icons omitted",16)
    source += box(0,RAIL-2,width,2,"#2E4057")
    source += f'<svg y="{RAIL}" width="{width}" height="{scene_h}" overflow="hidden">'
    art_scale = max(width/400,scene_h/300)
    art_x,art_y = (width-400*art_scale)/2,(scene_h-300*art_scale)/2
    source += f'<use xlink:href="#meadow" transform="translate({art_x} {art_y}) scale({art_scale})"/>'
    for i,(x,y) in enumerate(puffs):
        if i == 0 and state in ("drag","seat"):
            x += width*.055
            y -= scene_h*.095
        if i == 0 and state == "seat":
            d = radius*1.75
            top = y-d*.80
            source += f'<ellipse cx="{x}" cy="{top+d*.94}" rx="{d*.29}" ry="{d*.08}" fill="#47634A" opacity=".20"/>'
            source += f'<use xlink:href="#daisy" transform="translate({x-d/2} {top}) scale({d/100})"/>'
            continue
        source += dot(x,y,radius,"#D4F0F0",'fill-opacity=".49" stroke="#6FAEB9" stroke-width="2.6"')
        source += dot(x,y,radius-4,"none",'stroke="#FDF8EE" stroke-opacity=".92" stroke-width="1.5"')
        cx,cy = x-radius*.36,y-radius*.49
        source += box(cx-radius*.305,cy-radius*.075,radius*.61,radius*.15,"#FFFFFF",
                      f'rx="{radius*.075}" transform="rotate(-44 {cx} {cy})"')
        source += dot(x+radius*.51,y+radius*.42,radius*.095,"#FFF2BE")
    if state == "seat":
        cx,cy = puffs[0][0]+width*.055,puffs[0][1]-scene_h*.095
        t = .25
        for k in range(7):
            theta, offset = k*2*pi/7, 14+30*t
            source += dot(cx+cos(theta)*offset,cy+sin(theta)*offset,4*(1-t),
                          "#F4CF65" if k%2 == 0 else "#FDF8EE")
    return source + "</svg>" + box(0,0,width,height,"none",'stroke="#8E6878" stroke-width="1.5"') + "</g>"


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--check",action="store_true")
    arg = ap.parse_args()
    code = (SRC/"BubbleGardenArt.swift").read_text(encoding="utf-8")
    room = (SRC/"BubbleGardenRoom.swift").read_text(encoding="utf-8")
    layers = {key:plate(code,key) for key in SCENES+REVEALS}
    assert re.search(r"static let rail: CGFloat = 59\b",room)
    assert "min(54, max(25, min(size.width, size.height) * 0.083))" in room
    assert "* 1.75" in room and "0..<7" in room and "14 + 30 * t" in room
    assert tuple(map(lambda pt: tuple(map(float,pt)),
                     re.findall(r"CGPoint\(x: (0\.\d+), y: (0\.\d+)\)",room)[:3])) == POSITIONS
    assert fixture_size(1024,768)==54
    assert fixture_size(667,375)==26.228
    print(f"{len(SCENES)} settings, {len(REVEALS)} reveals, "
          f"{sum(map(len,layers.values()))} canonical shape rows; exact 1024×768 and 667×375 point proportions")
    if arg.check:
        return
    w,h = 1787,1044
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="{w}" height="{h}">'
           + box(0,0,w,h,"#FFF4E1")
           + label(28,48,"Bubble Garden · blow, drag, pop",37)
           + label(28,88,"HOST SOURCE REPLAY • Original native vector art • Not an iOS screenshot",23)
           + "<defs>")
    for key, layer in layers.items():
        svg += f'<g id="{key}">'+"".join(layer)+"</g>"
    svg += "</defs>"
    svg += label(28,139,"1 · Fresh bubbles · iPad landscape 1024 × 768 pt",25)
    svg += stage(1024,768,28,153,"fresh")
    svg += label(1089,139,"2 · Drag · iPhone SE 667 × 375 pt",25)
    svg += stage(667,375,1089,153,"drag")
    svg += label(1089,565,"3 · Flower revealed · same iPhone SE fixture",24)
    svg += stage(667,375,1089,579,"seat")
    svg += label(28,989,"Equal point scale, zero-inset fixture. Original scene and reveal art; static gloss and ¼-way sparkle pose.",21)
    svg += label(28,1020,"No Apple runtime capture, measured frame timing, sound, or haptic validation.",21) + "</svg>"
    OUT.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp)/"replay.svg"
        path.write_text(svg,encoding="utf-8")
        subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-c:v","librsvg",
                        "-i",str(path),"-frames:v","1","-q:v","3","-update","1",str(OUT)],check=True)
    print(f"{OUT.relative_to(ROOT)}: {w} × {h}; {OUT.stat().st_size} bytes")


if __name__ == "__main__":
    main()
