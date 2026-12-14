"""Unpacking safe-contact proof with the shipped Bathroom vectors; not an iOS capture."""
import argparse
from pathlib import Path
import subprocess
import tempfile

from render_unpacking_new_rooms import scene, group
from render_unpacking_viewports import ROOT, rect, txt, dot

OUT = ROOT / "docs/art/proof/native-aaa-unpacking2/unpacking2-contact-host.jpg"
VIEW = ROOT / "App/Sources/Games/Tidy/UnpackingView.swift"


def metrics(w,h):
    sx,sy = w/1024,h/834
    rail = (64 if w >= 900 and h >= 560 else 48)+12
    a = max(.01,min(1,(834-rail/sy)/(834-110)))
    return sx,sy,rail,a


def screen(x,y,w,h):
    sx,sy,_,a = metrics(w,h)
    return x*sx,(834-(834-y)*a)*sy


def accepted(x,y,w,h):
    rail = metrics(w,h)[2]
    return 0 <= x < w and rail <= y < h


def verify():
    source = VIEW.read_text(encoding="utf-8")
    assert "func acceptsFieldContact" in source and "screenPoint.y >= railHeight" in source
    assert "world.cancelTouch()" in source and "viewport.acceptsFieldContact(v.location)" in source
    for w,h in ((1024,768),(667,375)):
        px,py = screen(678,280,w,h)
        rail = metrics(w,h)[2]
        assert accepted(px,py,w,h)
        assert accepted(px,rail,w,h)
        assert not accepted(px,rail-1,w,h)
        assert not accepted(w,py,w,h)
    print("2 source viewport projections; shelf contact accepted; rail and outside rejected")


def deck(w,h,ox,oy,status):
    sx,sy,rail,scale = metrics(w,h)
    field_y = h*(1-scale)
    subject = group(scene("bathroom",sx,sy*scale),f"translate(0 {field_y}) scale({sx} {sy*scale})")
    subject += rect(0,0,w,rail,0,"#FDF8EE") + rect(0,rail-2,w,2,0,"#2E4057")
    subject += txt(14,rail*.58,f"{rail} pt native controls area · icons omitted",17)
    px,py = screen(678,280,w,h)
    subject += f'<ellipse cx="{px}" cy="{py-18}" rx="27" ry="21" fill="none" stroke="#2E4057" stroke-width="2.4" stroke-dasharray="6 5"/>'
    if status == "reject":
        tx,ty = px,rail-14
        subject += f'<path d="M{px} {py-45} L{tx} {ty+7}" stroke="#A14946" stroke-width="2.4" stroke-dasharray="6 5"/>'
        subject += dot(tx,ty,11,"#A14946")
        subject += f'<path d="M{tx-4} {ty-4}l8 8m0 -8l-8 8" stroke="white" stroke-width="2.2"/>'
    elif status == "seat":
        subject += dot(px+35,py-17,11,"#476952")
        subject += f'<path d="M{px+30} {py-17}l4 4 6 -8" stroke="white" fill="none" stroke-width="2.2"/>'
    subject += rect(0,0,w,h,0,"none",'stroke="#846168" stroke-width="1.3"')
    # Nested SVG is the usable viewport, clipping the replay to exact point box.
    return f'<svg x="{ox}" y="{oy}" width="{w}" height="{h}" overflow="hidden">' + subject + "</svg>"


def main():
    args = argparse.ArgumentParser(description=__doc__)
    args.add_argument("--check",action="store_true")
    verify()
    if args.parse_args().check:
        return
    w,h = 1787,1048
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">'
           + rect(0,0,w,h,0,"#FFF4E1") + txt(28,49,"Unpacking · every drop needs a real surface",38)
           + txt(28,90,"HOST SOURCE REPLAY  •  Original Bathroom art and contact mapping  •  Not an iOS screenshot",22))
    svg += txt(28,139,"1 · Towel seated · iPad 1024 × 768 pt",25)
    svg += deck(1024,768,28,155,"seat")
    svg += txt(1089,139,"2 · Valid shelf contact · iPhone SE 667 × 375 pt",25)
    svg += deck(667,375,1089,155,"seat")
    svg += txt(1089,569,"3 · Rail drop rejected · same phone viewport",24)
    svg += deck(667,375,1089,584,"reject")
    svg += txt(28,994,"Same towel and shelf in each panel. An off-field release keeps the previous seat. The dashed marks are proof annotations.",20)
    svg += txt(28,1026,"Equal point scale, zero-inset layout fixture. No iOS UI, clips, haptic or frame-timing evidence.",20) + "</svg>"
    OUT.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory() as temp:
        source = Path(temp)/"unpacking2.svg"
        source.write_text(svg,encoding="utf-8")
        subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-c:v","librsvg","-i",
                        str(source),"-frames:v","1","-q:v","3","-update","1",str(OUT)],check=True)
    print(f"{OUT.relative_to(ROOT)}: {w} × {h}; {OUT.stat().st_size} bytes")


if __name__ == "__main__":
    main()
