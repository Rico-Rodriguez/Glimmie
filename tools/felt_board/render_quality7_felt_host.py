"""Show fixed-frame source felt nap on real-size iPad and phone layout boxes."""
import argparse
from pathlib import Path
import subprocess
import tempfile

from render_rebuild_host import ROOT,SRC,artwork,box,label,stage

OUT=ROOT/"docs/art/proof/native-aaa-quality7/felt-contact-host.jpg"


def mark(x,y,w,h,rubbed):
    rail=59
    bw=w-max(74,min(148,w*.18))
    bh=h-rail
    d=min(96,max(50,bh*.20))
    ox=x+bw*.65-d/2
    oy=y+rail+bh*.49-d/2
    u,v=65,40
    r=23 if rubbed else 16
    ink=f'<ellipse cx="{u}" cy="{v}" rx="{r}" ry="{r*.72}" fill="#453B39" opacity=".19"/>'
    for row in range(-2,3):
        ly=v+row*r*.22
        length=r*(.95 if row%2==0 else 1.30)
        ink+=(f'<path d="M{u-length/2} {ly}Q{u} {ly+1.4} {u+length/2} {ly-2.8}" fill="none" '
              f'stroke="#FDF8EE" stroke-opacity=".78" stroke-width="{max(100/d,1.8)}" '
              'stroke-linecap="round" stroke-dasharray="4.6 2.3"/>')
    return f'<g transform="translate({ox} {oy}) scale({d/100})"><g clip-path="url(#piece-crown-face)">{ink}</g></g>'


def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--check",action="store_true")
    args=ap.parse_args()
    room=(SRC/"FeltBoardRoom.swift").read_text(encoding="utf-8")
    for term in ("0x453B39","rubbed ? 0.23 : 0.16","radius * 0.22","unit * 0.046"):
        assert term in room,term
    layers=artwork()
    assert "piece-crown-face" in layers
    print("Exact off-center native nap recipe; 1024×768 and 667×375 point layouts")
    if args.check:
        return
    w,h=1787,1042
    svg=(f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="{w}" height="{h}">'
         +box(0,0,w,h,"#FFF4E1")+label(28,48,"Felt · smoothing flattens the fabric nap in place",36)
         +label(28,88,"HOST SOURCE REPLAY • Original matte felt vectors • Not an iOS screenshot",23)
         +"<defs>"+layers+"</defs>")
    for x,y,ww,hh,state,title in ((28,153,1024,768,"rub","iPad 1024 × 768 pt · settled crown, rubbed off-center"),
                                  (1089,153,667,375,"press","iPhone SE 667 × 375 pt · local press"),
                                  (1089,578,667,375,"rub","Same phone · wider nap under the same contact")):
        svg+=label(x,y-14,title,23)
        svg+=stage(x,y,ww,hh,"settled")
        svg+=mark(x,y,ww,hh,state=="rub")
    svg+=label(28,985,"Equal relative point scale. Recipe uses off-center grip (.65,.40), clipped to the cutout face.",20)
    svg+=label(28,1015,"Static mark and source layout only. Native glyphs, SwiftUI compositing, live input, sound and haptics not captured.",20)+"</svg>"
    OUT.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory() as folder:
        f=Path(folder)/"felt.svg"
        f.write_text(svg,encoding="utf-8")
        subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-c:v","librsvg",
                        "-i",str(f),"-frames:v","1","-q:v","3","-update","1",str(OUT)],check=True)
    print(f"{OUT.relative_to(ROOT)}: {w}×{h}, {OUT.stat().st_size} bytes")


if __name__=="__main__":
    main()
