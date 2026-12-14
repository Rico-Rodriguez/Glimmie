"""Aquarium direct-finger source fixture, not an iOS capture or timing result."""
import argparse
from math import exp,sin
from pathlib import Path
import subprocess
import tempfile

from render_station_host_samples import ROOT,group,manifest,plate,rect,sprite,text

OUT=ROOT/"docs/art/proof/native-aaa-quality10/aquarium-direct-contact-host.jpg"


def circle(x,y,r,fill,extra=""):
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{fill}" {extra}/>'


def stage(w,h,ox,oy,held):
    m=manifest("aquarium")
    plates=m["plates"]
    s=min(w/1024,h/834)
    x0,y0=(w-1024*s)/2,(h-834*s)/2
    decor=m["items"]["decor/castle"]
    art=plate(plates["room-console"],(0,0,1024,834))+plate(plates["reef-tank"],m["geometry"]["tank"])
    x,y=(560,500) if held else (340,624+7*sin(340*.0105+.6)+4*sin(340*.027+2.1)-20*exp(-((340-770)/150)**2)+(340-512)*.018)
    art+=sprite(decor,decor["ink"],x,y,*decor["size"],bottom=True)
    if held:
        art+='<path d="M560 500L602 600" fill="none" stroke="#2E4057" stroke-width="3" stroke-dasharray="6 6"/>'
        art+=circle(560,500,9,"#376C75",'stroke="#FFF7ED" stroke-width="2"')
        art+=circle(602,600,14,"#FFF7ED",'stroke="#376C75" stroke-width="4"')
    apron=y0+696*s
    return (f'<svg x="{ox}" y="{oy}" width="{w}" height="{h}" overflow="hidden">'
            +rect(0,0,w,h,"#DCF2EC")+rect(0,apron,w,h-apron,"#C9A47A")
            +group(art,f"translate({x0} {y0}) scale({s})")+"</svg>")


def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--check",action="store_true")
    args=ap.parse_args()
    sim=(ROOT/"App/Sources/Games/Aquarium/AquariumSim.swift").read_text(encoding="utf-8")
    regression=(ROOT/"Tests/AquariumTests.swift").read_text(encoding="utf-8").split(
        "func testHeldDecorFollowsGestureBeforeAnyFrameTick()",1)[1].split("func test",1)[0]
    assert "decor/castle" in manifest("aquarium")["items"]
    assert all(term in sim for term in ("directDecorAnchor","(hypot(dx, dy) - 12) / 48","moveHeldDecor(i, finger: p)"))
    assert all(term in regression for term in ("x: 602, y: 600","decor[i].x, 560","decor[i].y, 500"))
    print("Shared stage projection, production castle, held anchor (560,500) for finger (602,600)")
    if args.check:
        return
    w,h=1784,1060
    svg=(f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="{w}" height="{h}">'
         +rect(0,0,w,h,"#FFF4E1")+text(22,52,"Aquarium · the castle follows the current touch",36)
         +text(22,89,"HOST SOURCE DIAGRAM • Production reef and castle art • Not an iOS screenshot",22))
    svg+=text(22,139,"iPad 1024 × 768 pt · held at latest sample",24)+stage(1024,768,22,155,True)
    svg+=text(1090,139,"iPhone SE 667 × 375 pt · before pickup",24)+stage(667,375,1090,155,False)
    svg+=text(1090,573,"Same phone · held at latest sample",24)+stage(667,375,1090,589,True)
    svg+=text(22,999,"Dots show the castle anchor and illustrated finger sample. The offset keeps the castle visible above the finger.",19)
    svg+=text(22,1032,"Equal relative zero-inset viewport boxes. Native chrome, other objects and live input omitted; no latency/FPS claim.",19)+"</svg>"
    OUT.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        p=Path(tmp)/"aquarium.svg"
        p.write_text(svg,encoding="utf-8")
        subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-c:v","librsvg","-i",str(p),
                        "-frames:v","1","-q:v","3","-update","1",str(OUT)],check=True)
    print(f"{OUT.relative_to(ROOT)}: {w}×{h}; {OUT.stat().st_size} bytes")


if __name__=="__main__":
    main()
