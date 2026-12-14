"""Host source diagram of the actual interrupted Aquarium castle drag fixture."""
import argparse
from math import exp,sin
from pathlib import Path
import subprocess
import tempfile

from render_station_host_samples import ROOT,group,manifest,plate,rect,sprite,text

OUT=ROOT/"docs/art/proof/native-aaa-quality5/aquarium-cancel-host.jpg"


def sand(x):
    return 624+7*sin(x*.0105+.6)+4*sin(x*.027+2.1)-20*exp(-((x-770)/150)**2)+(x-512)*.018


def circle(x,y,r,c,extra=""):
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{c}" {extra}/>'


def stage(w,h,x,y,would_return):
    m=manifest("aquarium")
    plates=m["plates"]
    scale=min(w/1024,h/834)
    ox,oy=(w-1024*scale)/2,(h-834*scale)/2
    board=plate(plates["room-console"],(0,0,1024,834))
    board+=plate(plates["reef-tank"],m["geometry"]["tank"])
    castle=m["items"]["decor/castle"]
    home=(340,sand(340))
    if would_return:
        board+=sprite(castle,castle["ink"],*home,*castle["size"],bottom=True)
        board+=(f'<path d="M{home[0]} {home[1]-60}L924 762" stroke="#FFF4E8" stroke-width="4" '
                'stroke-dasharray="10 10" fill="none"/>')
        board+=circle(924,762,68,"none",'stroke="#FFF4E8" stroke-width="4" stroke-dasharray="8 8"')
        board+=circle(924,762,13,"#BC6961")
    else:
        board+=sprite(castle,castle["ink"],*home,*castle["size"],bottom=True)
        board+=circle(home[0],home[1]-60,13,"#527B62")
    return (f'<svg x="{x}" y="{y}" width="{w}" height="{h}" overflow="hidden">'
            +rect(0,0,w,h,"#DCF2EC")
            +rect(0,oy+696*scale,w,h-(oy+696*scale),"#C9A47A")
            +group(board,f"translate({ox} {oy}) scale({scale})")+ "</svg>")


def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--check",action="store_true")
    args=ap.parse_args()
    source=(ROOT/"App/Sources/Games/Aquarium/AquariumSim.swift").read_text(encoding="utf-8")
    tests=(ROOT/"Tests/AquariumTests.swift").read_text(encoding="utf-8")
    chunk=source.split("func cancelDirectHand()",1)[1].split("func handEnded",1)[0]
    assert all(value in chunk for value in ("home.x","home.y","held = false","hand = nil"))
    assert "testInterruptedDirectDecorDragRestoresHomeWithoutReturningIt" in tests and ".castle, x: 340" in tests
    assert "decor/castle" in manifest("aquarium")["items"]
    print(f"Saved egress fixture: castle x=340, sand y={sand(340):.2f}; return hover target (924,762); true relative iPad/SE boxes")
    if args.check:
        return
    w,h=1784,1060
    svg=(f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="{w}" height="{h}">'
         +rect(0,0,w,h,"#FFF4E1")+text(22,52,"Aquarium · an interrupted gesture is not a drop",36)
         +text(22,89,"HOST SOURCE DIAGRAM • Production tank and castle art • Not an iOS screenshot",22))
    svg+=text(22,139,"1 · Protected home position · iPad 1024 × 768 pt",24)
    svg+=stage(1024,768,22,155,False)
    svg+=text(1090,139,"2 · Drag path · iPhone SE 667 × 375 pt",24)
    svg+=stage(667,375,1090,155,True)
    svg+=text(1090,573,"3 · Cancel keeps the castle · same phone",24)
    svg+=stage(667,375,1090,589,False)
    svg+=text(22,999,"Dashed line maps the test hand path to the Return target. The castle shown is its saved home, not a held-frame sample.",18)
    svg+=text(22,1032,"True relative, zero-inset viewport boxes; fitted stage and native room planes. Native chrome and live input omitted.",18)+"</svg>"
    OUT.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory() as temp:
        path=Path(temp)/"aquarium.svg"
        path.write_text(svg,encoding="utf-8")
        subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-c:v","librsvg",
                        "-i",str(path),"-frames:v","1","-q:v","3","-update","1",str(OUT)],check=True)
    print(f"{OUT.relative_to(ROOT)}: {w}×{h}, {OUT.stat().st_size} bytes")


if __name__=="__main__":
    main()
