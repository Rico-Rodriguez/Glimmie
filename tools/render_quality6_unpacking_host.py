"""Source proof of the Unpacking nine-point box-edge assist, not an app capture."""
import argparse
from pathlib import Path
import subprocess
import tempfile
from io import BytesIO
import json
from PIL import Image

from render_station_host_samples import ROOT,group,plate,rect,text
from render_unpacking2_host import metrics
import base64

OUT=ROOT/"docs/art/proof/native-aaa-quality6/unpacking-floor-seat-host.jpg"
ROOM=ROOT/"App/Sources/Games/Tidy"
X_BOX,RIGHT,WIDTH,REST=448,574,86,748


def slipper_sprite():
    root=ROOT/"App/Resources/Games/Tidy/sprites"
    atlas=json.loads((root/"atlas.json").read_text(encoding="utf-8"))
    layers=next(x["layers"] for x in atlas["sprites"] if x["id"]=="bunny-slippers")
    canvas=Image.new("RGBA",(atlas["canvas"]["w"],atlas["canvas"]["h"]))
    for layer in layers:
        with Image.open(root/layer["image"]) as face:
            canvas.alpha_composite(face.convert("RGBA"))
    b=[layer["bounds"] for layer in layers]
    canvas=canvas.crop((min(r["x"] for r in b),min(r["y"] for r in b),
                        max(r["x"]+r["w"] for r in b),max(r["y"]+r["h"] for r in b)))
    encoded=BytesIO()
    canvas.save(encoded,"PNG")
    return base64.b64encode(encoded.getvalue()).decode("ascii")


def hint(w,h,x,y,accepted):
    sx,sy,rail,field=metrics(w,h)
    yy=sy*field
    top=h*(1-field)
    s=min(sx,yy)
    box=rect(X_BOX,642,126,108,"#D9A66F",8,'stroke="#87604F" stroke-width="2.5"')
    box+=rect(497,642,28,108,"#EFD2A6",3)+rect(449,639,123,13,"#F5DFB5",3)
    body=plate("tidy-room-bedroom.png",(0,0,1024,834))+box
    held=RIGHT+WIDTH/2-8
    settled=RIGHT+WIDTH/2+1
    if accepted:
        png=slipper_sprite()
        body+=(f'<image x="{settled-WIDTH*s/sx/2}" y="{REST-42*s/yy}" width="{WIDTH*s/sx}" '
               f'height="{42*s/yy}" xlink:href="data:image/png;base64,{png}" '
               'preserveAspectRatio="xMidYMax meet"/>')
    xx=settled if accepted else held
    stroke="#547765" if accepted else "#A04540"
    body+=rect(xx-WIDTH/2,REST-42,WIDTH,42,"none",5,f'stroke="{stroke}" stroke-width="3" stroke-dasharray="6 4"')
    screen=group(body,f"translate(0 {top}) scale({sx} {yy})")
    screen+=rect(0,0,w,rail,"#FDF8EE")+rect(0,rail-2,w,2,"#2E4057")
    screen+=text(14,rail*.58,f"{rail} pt control rail · icons omitted",17)
    return f'<svg x="{x}" y="{y}" width="{w}" height="{h}" overflow="hidden">{screen}</svg>'


def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--check",action="store_true")
    args=ap.parse_args()
    world=(ROOM/"UnpackingWorld.swift").read_text(encoding="utf-8")
    rooms=(ROOM/"UnpackingRooms.swift").read_text(encoding="utf-8")
    model=(ROOM/"UnpackingModel.swift").read_text(encoding="utf-8")
    assert "clearFloorSeat" in world and "var best: CGFloat = 28" in world
    assert "CGRect(x: 448, y: 642, width: 126, height: 108)" in rooms
    assert "width: 86, height: 42" in model and "restY: 748" in rooms
    assert (RIGHT+WIDTH/2+1)-(RIGHT+WIDTH/2-8)==9
    print("Source test geometry: requested x609, accepted x618, support y748; 1024×768 and 667×375 point fixtures")
    if args.check:
        return
    w,h=1785,1060
    svg=(f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="{w}" height="{h}">'
         +rect(0,0,w,h,"#FFF4E1")+text(22,51,"Unpacking · a small miss finds a nearby clear seat",36)
         +text(22,89,"HOST SOURCE DIAGRAM • Production bedroom and slipper art • Not an iOS screenshot",22))
    svg+=text(22,139,"iPad 1024 × 768 pt · assisted floor position",24)+hint(1024,768,22,155,True)
    svg+=text(1090,139,"iPhone SE 667 × 375 pt · requested footprint",23)+hint(667,375,1090,155,False)
    svg+=text(1090,573,"Same phone · clear floor 9 design points right",23)+hint(667,375,1090,589,True)
    svg+=text(22,999,"Dashed outlines illustrate requested/accepted floor footprints. Untinted slippers, simplified box; unrelated items omitted.",19)
    svg+=text(22,1032,"Equal-scale zero-inset viewport boxes. No native controls, live gesture, animation, audio, or device timing captured.",19)+"</svg>"
    OUT.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory() as temp:
        p=Path(temp)/"unpack.svg"
        p.write_text(svg,encoding="utf-8")
        subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-c:v","librsvg","-i",str(p),
                        "-frames:v","1","-q:v","3","-update","1",str(OUT)],check=True)
    print(f"{OUT.relative_to(ROOT)}: {w} × {h}; {OUT.stat().st_size} bytes")


if __name__=="__main__":
    main()
