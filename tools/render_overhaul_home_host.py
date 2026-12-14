"""Replay new Village Home art from native command tables. Not an iOS render."""
import argparse
import hashlib
import re
import subprocess
import tempfile
from pathlib import Path
from render_station_host_samples import ROOT, rect, text, group

SRC=ROOT/"App/Sources/Drawer"
OUT=ROOT/"docs/art/proof/native-aaa-overhaul-home-puffy/village-home-host.jpg"


def commands(source,name,palette=None):
    match=re.search(rf'(?ms)^\s*(?:private\s+)?static\s+let\s+{name}\s*=\s*"""\s*(.*?)\s*^\s*"""',source)
    assert match,name
    svg=[]
    for row in match[1].splitlines():
        if not row.strip():
            continue
        kind,color,*coords=row.split()
        color=(palette or {}).get(color,color)
        assert re.fullmatch(r"[0-9a-fA-F]{6}",color), row
        c="#"+color
        args=list(map(float,coords))
        if kind=="R":
            svg.append(rect(*args[:4],c,args[4]))
        elif kind=="E":
            x,y,w,h=args
            svg.append(f'<ellipse cx="{x+w/2}" cy="{y+h/2}" rx="{w/2}" ry="{h/2}" fill="{c}"/>')
        elif kind=="P":
            pts=" ".join(f"{x},{y}" for x,y in zip(args[::2],args[1::2]))
            svg.append(f'<polygon points="{pts}" fill="{c}"/>')
        elif kind=="L":
            line,*args=args
            pts=" ".join(f"{x},{y}" for x,y in zip(args[::2],args[1::2]))
            svg.append(f'<polyline points="{pts}" fill="none" stroke="{c}" stroke-width="{line}" '
                       'stroke-linecap="round" stroke-linejoin="round"/>')
        else:
            raise ValueError(row)
    return "".join(svg),len(svg)


def art_at(body,source,w,h,x=0,y=0):
    return group(body,f"translate({x} {y}) scale({w/source[0]} {h/source[1]})")


def roots(source):
    art={name:commands(source,name) for name in ("sky","rose","lavender","teal","mascot","openEyes")}
    for tone in ("rose","lavender","teal"):
        line=re.search(rf'{tone}Gate = marks\(gate, palette: \[(.*?)\]\)',source)[1]
        gate,count=commands(source,"gate",dict(re.findall(r'"(\w+)": 0x([A-Fa-f0-9]+)',line)))
        unique,n=art[tone]
        art[tone]=gate+unique,count+n
    return {name:svg for name,(svg,_) in art.items()},sum(rows for _,rows in art.values())


def panes(art,w,h):
    header=82
    h-=header
    body=art_at(art["sky"],(1000,650),w,h)
    width=max(44,min(186,(w-120)/3.65,h*.48))
    height=width*1.27
    for i,name in enumerate(("rose","lavender","teal")):
        x=w/2+(i-1)*width*1.17-width/2
        y=h*.76-height
        body+=art_at(art[name],(200,270),width,height,x,y)
    side=min(106,h*.22)
    body+=art_at(art["mascot"]+art["openEyes"],(140,150),side,side,w/2-side/2,h-side-2)
    for x,direction in ((29,-1),(w-29,1)):
        body+=group('<circle r="23" fill="#FDF8EE" stroke="#2E4057" stroke-width="2"/>'
                    +f'<path d="M{-5*direction} -10 L{5*direction} 0 L{-5*direction} 10" '
                     'fill="none" stroke="#2E4057" stroke-width="3.5" stroke-linecap="round" stroke-linejoin="round"/>',
                    f"translate({x} {h*.49})")
    return rect(0,0,w,header,"#FDF8EE")+rect(0,80,w,2,"#E6D7BC")+group(body,f"translate(0 {header})")


def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--check",action="store_true")
    source=(SRC/"VillageHomeArt.swift").read_text(encoding="utf-8")
    geometry=(SRC/"HomeVillageLayout.swift").read_text(encoding="utf-8")
    for literal in ("(size.width - 120) / 3.65", "size.height * 0.48", "doorWidth * 1.27",
                    "size.height * 0.76", "doorWidth * 1.17", "size.height * 0.22", "size.height * 0.49"):
        assert literal in geometry,literal
    art,rows=roots(source)
    panes_data=((24,120,1024,768,"iPad"),(1072,120,667,375,"iPhone SE"))
    d=rect(0,0,1776,924,"#FFF4E1")
    d+=text(24,42,"Home • storybook village",32)
    d+=text(24,76,"HOST SOURCE REPLAY • new native Canvas vectors • not an iOS screenshot",20)
    for x,y,w,h,device in panes_data:
        d+=text(x,y-10,f"{device} landscape • {w} × {h} pt",21)
        d+=group(panes(art,w,h),f"translate({x} {y})")
    d+=text(1072,552,"Native village, doors, mascot and source positions.",20)
    d+=text(1072,585,"Door game icons and dynamic toolbar contents omitted.",18)
    d+=text(1072,618,"Arrow glyphs approximated; no Apple UI runtime.",18)
    svg=f'<svg xmlns="http://www.w3.org/2000/svg" width="1776" height="924">{d}</svg>'
    print(f"{rows} native vector rows; 2 exact relative viewport point boxes")
    if ap.parse_args().check:
        return
    OUT.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        path=Path(tmp)/"village.svg"
        path.write_text(svg,encoding="utf-8")
        subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-c:v","librsvg",
                        "-i",str(path),"-frames:v","1","-q:v","3","-update","1",str(OUT)],check=True)
    print(OUT.relative_to(ROOT),OUT.stat().st_size,hashlib.sha256(OUT.read_bytes()).hexdigest())


if __name__=="__main__":
    main()
