"""Replay the final authored Unpacking rooms/props as static host source fixtures."""
from pathlib import Path
import re
import subprocess
import tempfile

from render_unpacking_viewports import ROOT, SOURCE, rect, txt, dot, mix

SOURCES = ROOT / "App/Sources/Games/Tidy"
OUT = ROOT / "docs/art/proof/native-aaa-unpacking/unpacking-new-rooms-host.jpg"
ROOMS = SOURCE.read_text(encoding="utf-8")
ITEMS = (SOURCES / "UnpackingItems.swift").read_text(encoding="utf-8")
MODEL = (SOURCES / "UnpackingModel.swift").read_text(encoding="utf-8")


def paint(name, colors, vertical=False):
    vector = 'x2="0" y2="1"' if vertical else 'x2="1" y2="1"'
    stops = "".join(f'<stop offset="{i/(len(colors)-1)}" stop-color="{color}"/>'
                    for i, color in enumerate(colors))
    return f'<defs><linearGradient id="{name}" {vector}>{stops}</linearGradient></defs>'


def ellipse(x, y, w, h, color, extra=""):
    return f'<ellipse cx="{x+w/2}" cy="{y+h/2}" rx="{w/2}" ry="{h/2}" fill="{color}" {extra}/>'


def group(bits, transform):
    return f'<g transform="{transform}">{bits}</g>'


def prop(kind, x, rest_y, sx, sy):
    # Parse the authored literal panel/dot/poly commands and the two fixed dot
    # loops. Do not substitute stock icon art. Local 100×100 art is bottom-fit.
    art = ITEMS.split("private static func drawAuthoredItem(", 1)[1]
    section = re.search(rf'(?ms)^        case \.{kind}:\s*(.*?)(?=^        (?:case |default:))', art)[1]
    size = re.search(rf'case \.{kind}: return CGSize\(width: (\d+), height: (\d+)\)', MODEL)
    w, h = map(int, size.groups())
    bits = ""
    for match in re.finditer(r'panel\(([^)]+)\)|dot\((\d+), (\d+), ([\d.]+), (0x[0-9A-F]+)\)|let (spout|stem|blade) = TPaint.poly\(\[([^\]]+)\]\)', section):
        panel, px, py, rad, color, name, coords = match.groups()
        if panel:
            xx, yy, ww, hh, rr, col = (n.strip() for n in panel.split(","))
            bits += rect(xx, yy, ww, hh, rr, "#" + col[2:], 'stroke="#805A59" stroke-width="2.5"')
        elif name:
            points = re.findall(r'CGPoint\(x: (\d+), y: (\d+)\)', coords)
            col = re.search(rf'g.fill\({name}, with: \.color\(Color\(hex: 0x([0-9A-F]+)', section)[1]
            sid = ' stroke="#805A59" stroke-width="2.5"' if f"g.stroke({name}" in section else ""
            bits += '<polygon points="' + " ".join(",".join(p) for p in points) + f'" fill="#{col}"{sid}/>'
        else:
            bits += dot(px, py, rad, "#" + color[2:])
    if kind == "bathSponge":
        bits += "".join(dot(*point, 4.5, "#C79559") for point in [(22,36),(48,57),(72,34),(29,78),(70,78)])
    if kind == "seedPacket":
        bits += "".join(dot(xx, 48, 11, "#93B982") for xx in (38,62))
    assert bits, kind
    scale = min(sx, sy)
    ww, hh = w*scale/sx, h*scale/sy
    return group(bits, f"translate({x-ww/2} {rest_y-hh}) scale({ww/100} {hh/100})")


def scene(room, sx, sy):
    bath = room == "bathroom"
    wood, trim = ("9CCFC2", "FFF6EB") if bath else ("CEA77C", "E6BB8D")
    wall = ["#ECF7ED", "#D9EFEB"] if bath else ["#F9ECD1", "#F0D9B6"]
    rug = "BDE0D1" if bath else "E6D4AB"
    key = "bath-" if bath else "shed-"
    outline = lambda col: mix(col, "4A2E57", .55)
    bits = paint(key+"wall", wall, True) + paint(key+"floor", ["#DFB182","#EFCC9F"], True)
    bits += rect(0,0,1024,556,0,"url(#"+key+"wall)")
    bits += rect(0,556,1024,278,0,"url(#"+key+"floor)")
    count = 0
    for yy in range(112, 526, 74):
        for xx in range(38 if count % 2 == 0 else 82,1024,88):
            bits += dot(xx,yy,4.2,"#FFFFFF",.45)
        count += 1
    for yy in range(582, 582+5*44, 44):
        bits += f'<path d="M0 {yy} H1024" stroke="{mix("DFB182","4A2E57",.26)}" stroke-width="2" opacity=".28"/>'

    def furniture(x, y, width, height, radius, color, kind="box"):
        name = key+kind+color
        light = mix(color, "FFFFFF", .42)
        normal = "#"+color
        shade = mix(color, "4A2E57", .26)
        colors = [shade,normal,light] if kind == "inside" else [light,normal,shade]
        line = 2 if kind == "plank" else 3
        opacity = .7 if kind == "plank" else .8
        extra = "" if kind == "inside" else f'stroke="{outline(color)}" stroke-width="{line}" stroke-opacity="{opacity}"'
        return paint(name,colors,kind != "box") + rect(x,y,width,height,radius,"url(#"+name+")",extra)

    plank = lambda x,y,w,h,c: furniture(x,y,w,h,3,c,"plank")
    inside = lambda x,y,w,h,r,c: furniture(x,y,w,h,r,c,"inside")
    bits += plank(-4,544,1032,15,"FFFBF5")
    bits += furniture(126,137,321,187,24,trim)
    bits += inside(138,149,297,163,16,"B9E2DE" if bath else "AFD7B7")
    if bath:
        bits += ellipse(193,168,182,116,"#D9F0EA")
    else:
        bits += ellipse(348,163,49,49,"#F9DC8C") + plank(282.5,149,8,163,wood)
    bits += furniture(560,149,357,297,16,trim)
    bits += inside(580,169,317,257,9,"EDF8F1" if bath else "F8E8CD")
    body = ROOMS.split("static let "+room,1)[1].split("static let" if bath else "static func spec",1)[0]
    surfaces = re.findall(r'SurfaceZone\(id: "[^"]+", kind: \.(shelf|desk), rect: CGRect\(x: (\d+), y: \d+, width: (\d+), height: \d+\), restY: (\d+)\)',body)
    assert len(surfaces) == 3, surfaces
    for kind,x,w,y in surfaces:
        if kind == "shelf":
            bits += plank(x,y,w,14,wood)
        else:
            y = int(y)
            bits += furniture(123,y+10,350,108,16,wood)
            for cx in (157,317):
                bits += inside(cx,y+36,115,56,10,trim) + dot(cx+57,y+52,5,"#866458")
            bits += plank(x,y,w,17,trim)
    fx = ROOMS.split("private static func drawAuthoredRoom",1)[1]
    if bath:
        assert "x: 589, y: 521, width: 321, height: 85" in fx
        bits += plank(614,592,17,27,wood) + plank(863,592,17,27,wood)
        bits += furniture(589,521,321,85,32,trim)
        bits += inside(603,524,293,26,12,"AAD9D0") + plank(857,504,9,28,"C28F70") + plank(835,501,31,9,"C28F70")
    else:
        assert "x: 615, y: 542, width: 255, height: 75" in fx
        bits += furniture(615,542,255,75,12,wood)
        for x in (675,741,807):
            bits += f'<path d="M{x} 574 V520" stroke="#698F77" stroke-width="5"/>'
            bits += ellipse(x-23,514,26,15,"#91B18B") + ellipse(x-2,502,26,15,"#9ABF85")
        bits += plank(603,563,279,13,trim)
    bits += ellipse(316,660,392,92,"#"+rug,f'fill-opacity=".9" stroke="{outline(rug)}" stroke-opacity=".45" stroke-width="2.5"')
    bits += ellipse(332,669,360,74,"none",'stroke="#FFF4DB" stroke-opacity=".85" stroke-width="3.2" stroke-dasharray="11 8"')
    names = ("foldedTowel","soapPump","bathSponge") if bath else ("wateringCan","seedPacket","handTrowel")
    for k,x,y in zip(names,(678,807,298),(280,404,472)):
        bits += prop(k,x,y,sx,sy)
    return bits


def main():
    w,h = 1750,965
    result = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">'
              + rect(0,0,w,h,0,"#FFF4E1")
              + txt(30,54,"Unpacking · Bathroom and Garden Shed",42)
              + txt(30,94,"HOST SOURCE RENDER  •  Static room and seated-prop fixtures  •  Not iOS screenshots",23))
    for i, (room,title) in enumerate((("bathroom","Bathroom"),("gardenShed","Garden Shed"))):
        # The screen fixture is 1024×768; both panels are reduced uniformly for
        # the attachment, not cropped. Props are corrected about floor anchors.
        x, scale = 30 + 856*i, .8
        result += txt(x,156,title+"  ·  1024 × 768 pt landscape",24)
        result += group(scene(room,1,768/834),
                        f"translate({x} 177) scale({scale} {scale*768/834})")
    result += txt(30,846,"Furniture geometry, palette and props replay the native Swift definitions. Seedling and bath fixtures are native authored shapes.",22)
    result += txt(30,883,"Placement centers are a proof selection at authored shelf and worktop heights. Moving boxes, chrome and effects omitted.",21)
    result += txt(30,920,"The rasterizer is not SwiftUI; shadow/antialias treatment and real viewport insets are not tested.",21)
    result += "</svg>"
    with tempfile.TemporaryDirectory() as folder:
        path = Path(folder)/"unpacking-rooms.svg"
        path.write_text(result,encoding="utf-8")
        subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-c:v","librsvg","-i",
                        str(path),"-frames:v","1","-q:v","3","-update","1",str(OUT)],check=True)


if __name__ == "__main__":
    main()
