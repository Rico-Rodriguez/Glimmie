"""Source replay of committed and provisional Water Paint layers; not iOS."""
import argparse
from pathlib import Path
import re
import subprocess
import tempfile

from render_water_paint_host import ROOT, SRC, DEMO, rect, txt, plate, mask, clips

OUT = ROOT / "docs/art/proof/native-aaa-quality3/paint-interrupt-host.jpg"


def frame(x,y,w,h,key,stacks):
    rail = 60
    bw = w-rail
    s = h/300
    art_x = (bw-400*s)/2
    items = f'<svg x="{x}" y="{y}" width="{w}" height="{h}" overflow="hidden">'
    items += rect(0,0,w,h,"#FDF8EE") + rect(rail-2,0,2,h,"#2E4057")
    items += f'<svg x="{rail}" width="{bw}" height="{h}" overflow="hidden">'
    items += f'<defs><clipPath id="{key}-clip" clipPathUnits="userSpaceOnUse" transform="scale({bw/400} {s})">{stacks[key]}</clipPath></defs>'
    for tone in ("dry","wet"):
        if tone=="wet": items += f'<g clip-path="url(#{key}-clip)">'
        for i in range(22):
            wide = i in (0,4)  # Only full-width rectangles in canonical Unicorn.
            xx,sx = (0,bw/400) if wide else (art_x,s)
            items += f'<use xlink:href="#{tone}-{i}" transform="translate({xx} 0) scale({sx} {s})"/>'
        if tone=="wet": items += "</g>"
    return items + "</svg></svg>"


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--check",action="store_true")
    args = ap.parse_args()
    source = (SRC/"WaterPaintArt.swift").read_text(encoding="utf-8")
    room = (SRC/"WaterPaintRoom.swift").read_text(encoding="utf-8")
    store = (SRC/"WaterPaintStore.swift").read_text(encoding="utf-8")
    assert "finishStroke(released: true)" in room and "guard released," in room
    assert "static let rail: CGFloat = 60" in store
    cols,rows,r = (int(re.search("static let "+n+r" = (\d+)",store)[1]) for n in ("columns","rows","radius"))
    old = mask(DEMO[0],cols,rows,r)
    preview = old | mask(DEMO[1],cols,rows,r)
    states = {"before":clips(old,cols,rows),"preview":clips(preview,cols,rows),"cancel":clips(old,cols,rows)}
    assert old < preview and states["before"] == states["cancel"]
    layers = {name:re.findall(r'<(?:rect|ellipse|path) .*?/>',plate(source,"unicorn",wet))
              for name,wet in (("dry",False),("wet",True))}
    assert all(len(parts)==22 for parts in layers.values())
    assert [i for i,shape in enumerate(layers["dry"]) if 'width="400.0"' in shape] == [0,4]
    print(f"2 exact viewport point boxes; {len(old)} committed cells; {len(preview)-len(old)} additional preview cells; rejected preview does not change committed layer")
    if args.check:
        return
    w,h = 1787,1044
    out = (f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="{w}" height="{h}">'
           + rect(0,0,w,h,"#FFF4E1")
           + txt(28,49,"Water Paint · an interrupted brush does not change the saved picture",35)
           + txt(28,88,"HOST SOURCE REPLAY • Original Unicorn art and native mask geometry • Not an iOS screenshot",22)
           + "<defs>")
    for tone,pieces in layers.items():
        for i,piece in enumerate(pieces):
            out += f'<g id="{tone}-{i}">{piece}</g>'
    out += "</defs>"
    out += txt(28,139,"1 · Saved stroke · iPad 1024 × 768 pt",25)
    out += frame(28,153,1024,768,"before",states)
    out += txt(1089,139,"2 · New stroke in hand · iPhone SE 667 × 375 pt",23)
    out += frame(1089,153,667,375,"preview",states)
    out += txt(1089,564,"3 · Interrupted · same saved picture reappears",23)
    out += frame(1089,578,667,375,"cancel",states)
    out += txt(28,988,"Equal-scale zero-inset landscape fixtures. Left 60 pt reserved for native controls; icons omitted.",21)
    out += txt(28,1020,"Three static states illustrate the released-vs-interrupted rule. No Apple gesture, disk or performance proof.",21) + "</svg>"
    OUT.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory() as folder:
        f = Path(folder)/"replay.svg"
        f.write_text(out,encoding="utf-8")
        subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-c:v","librsvg","-i",str(f),
                        "-frames:v","1","-q:v","3","-update","1",str(OUT)],check=True)
    print(f"{OUT.relative_to(ROOT)}: {w} × {h}; {OUT.stat().st_size} bytes")


if __name__ == "__main__":
    main()
