"""New authored Unpacking rooms at equal nominal iPad/iPhone point scale.

Runs from the repository root under Python 3.10+ with FFmpeg/librsvg. Static
native source art and support choices, not an iOS screenshot or a touch trace.
"""
import argparse
import hashlib
from pathlib import Path
import re
import subprocess
import tempfile

from render_station_host_samples import ROOT, group, rect, text
from render_unpacking2_host import metrics

SRC=ROOT/"App/Sources/Games/Tidy"
OUT=ROOT/"docs/art/proof/native-aaa-overhaul-unpacking/unpacking-storyrooms-host.jpg"
ROOMS=(("rainyEntryway","Rainy Entryway"),("readingNook","Reading Nook"))
VIEWPORTS=((1024,768,"iPad"),(667,375,"iPhone SE"))


def ellipse(x,y,w,h,color,extra=""):
    return f'<ellipse cx="{x+w/2}" cy="{y+h/2}" rx="{w/2}" ry="{h/2}" fill="{color}" {extra}/>'


def svg_art(rows):
    bits=[]
    for row in rows.splitlines():
        if not row.strip():
            continue
        kind,color,coords=row.strip().split(maxsplit=2)
        assert re.fullmatch(r"[0-9A-Fa-f]{6}",color),row
        color="#"+color
        if kind=="P":
            assert re.fullmatch(r"[MLCQVHZ0-9 .+-]+",coords),row
            bits.append(f'<path d="{coords}" fill="{color}"/>')
        elif kind=="R":
            x,y,w,h,*r=map(float,coords.split())
            bits.append(rect(x,y,w,h,color,r[0] if r else 0))
        elif kind=="E":
            x,y,w,h=map(float,coords.split())
            bits.append(ellipse(x,y,w,h,color))
        else:
            raise ValueError(row)
    assert bits
    return "".join(bits),len(bits)


def literal(source,name):
    key=re.escape(name)
    raw=re.search(rf'(?ms)^\s*(?:(?:"{key}"|\.{key})\s*:\s*|(?:private\s+)?static\s+let\s+{key}\s*=\s*)"""\s*(.*?)\s*^\s*"""',source)
    assert raw,name
    return raw[1]


FIXTURES={
    "rainyEntryway":(
        ("rainBoots",435,724,108,91),
        ("rainUmbrella",697,724,106,124),
        ("rainHat",767,287,98,65),
    ),
    "readingNook":(
        ("popUpBook",299,421,108,68),
        ("foxCushion",724,547,106,91),
        ("moonBookend",380,421,76,94),
    ),
}


def seats(room,art,entries):
    def draw(sx,sy,phone):
        common=min(sx,sy)
        bits=[]
        for name,x,y,w,h in entries:
            w=w*common/sx
            h=h*common/sy
            if name=="rainBoots" and phone:
                # Match a selected/held pair away from the target. Native
                # shows the dedicated rain-boot tray label before hover.
                x,y=270,613
            bits.append(group(art[name],f"translate({x-w/2} {y-h}) scale({w/100} {h/100})"))
        if room=="rainyEntryway" and phone:
            cx,cy=377,701
            symbol_h=34*91/108
            bits.append(rect(cx-25,cy-25,50,50,"#FFF4D9",10,'stroke="#825F48" stroke-width="2.5"'))
            bits.append(group(art["rainBoots"],f"translate({cx-17} {cy-symbol_h/2}) scale({.34} {symbol_h/100})"))
        return "".join(bits)
    return draw


def scene_data():
    swift=(SRC/"UnpackingCozyRoomsArt.swift").read_text(encoding="utf-8")
    view=(SRC/"UnpackingView.swift").read_text(encoding="utf-8")
    for literal_marker in ("controlSide + 12","size.width >= 900 && size.height >= 560","height - 110"):
        assert literal_marker in view,literal_marker
    rooms=(SRC/"UnpackingRooms.swift").read_text(encoding="utf-8")
    model=(SRC/"UnpackingModel.swift").read_text(encoding="utf-8")
    result={}
    rows=0
    for room,_ in ROOMS:
        room_art,n=svg_art(literal(swift,{"rainyEntryway":"rainy","readingNook":"reading"}[room]))
        assert n>=20,room
        rows+=n
        items={}
        for key,x,y,w,h in FIXTURES[room]:
            assert 0<x<1024 and 110<y<834
            assert (f"restY: {y}" in rooms) and f"width: {w}, height: {h}" in model
            items[key],n=svg_art(literal(swift,key))
            rows+=n
        result[room]=(room_art,seats(room,items,FIXTURES[room]))
    print(f"{rows} authored native rows across both rooms and six new props")
    return result


def panel(scene,w,h,prop_bits):
    sx,sy,rail,f=metrics(w,h)
    ty=h*(1-f)
    bits=group(scene+prop_bits(sx,sy*f,w<900),f"translate(0 {ty}) scale({sx} {sy*f})")
    bits+=rect(0,0,w,rail,"#FDF8EE")+rect(0,rail-2,w,2,"#2E4057")
    return f'<svg width="{w}" height="{h}" overflow="hidden">{bits}</svg>'


def compose(scenes):
    width,height=1596,1608
    svg=rect(0,0,width,height,"#FFF4E1")
    svg+=text(24,42,"Unpacking • two new storybook rooms",34)
    svg+=text(24,76,"HOST SOURCE REPLAY • new production art and seated props • not iOS screenshots",21)
    for index,(key,title) in enumerate(ROOMS):
        y=116+index*739
        svg+=text(24,y,title,24)
        for x,(w,h,device) in zip((24,966),VIEWPORTS):
            svg+=text(x,y+30,f"{device} landscape • {w} × {h} pt",19)
            scene,props=scenes[key]
            svg+=group(panel(scene,w,h,props),f"translate({x} {y+47}) scale(.84)")
            if device=="iPhone SE":
                note=("Held boots + actual pictorial tray label." if key=="rainyEntryway"
                      else "Book, bookend and cushion seated on source supports.")
                svg+=text(x,y+390,note,19)
                svg+=text(x,y+420,"Omitted: extra props, crates and live toolbar glyphs.",16)
    svg+=text(24,height-23,"Equal point scales, nominal zero insets. Held pose is a source fixture; not live gesture or hardware capture.",18)
    return (f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="{width}" height="{height}">'
            +svg+"</svg>")


def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--check",action="store_true")
    args=ap.parse_args()
    scenes=scene_data()
    svg=compose(scenes)
    print("New authored Rainy Entryway and Reading Nook, four nominal equal point-scale fixtures.")
    if args.check:
        return
    OUT.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory() as folder:
        file=Path(folder)/"rooms.svg"
        file.write_text(svg,encoding="utf-8")
        subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-c:v","librsvg","-i",str(file),
                        "-frames:v","1","-q:v","3","-update","1",str(OUT)],check=True)
    print(OUT.relative_to(ROOT),OUT.stat().st_size,hashlib.sha256(OUT.read_bytes()).hexdigest())


if __name__=="__main__":
    main()
