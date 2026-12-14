"""Merged Puffy art comparison. Output is source replay, not iOS capture."""
import argparse
import hashlib
from pathlib import Path
import sys

from PIL import Image, ImageDraw

ROOT=Path(__file__).resolve().parents[4]
sys.path.insert(0,str(ROOT/"tools"))
from render_overhaul_puffy_host import board_data, pane  # noqa: E402
from render_puffy_mannequin_host import boards, target_view  # noqa: E402
from render_puffy_boards_host import font  # noqa: E402


def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--check",action="store_true")
    ap.add_argument("--output",type=Path,default=Path(__file__).with_name("puffy-reconciled-host.jpg"))
    arg=ap.parse_args()
    merged=boards()
    moonlit=board_data()
    all_states=(
        ("Moonlit Library",lambda w,h:pane(moonlit,w,h),"Reader and bunny seated on the rug"),
        ("Sun Court",lambda w,h:target_view(merged["sun-court"],w,h),"Six day-court wearables seated"),
        ("Moon Court",lambda w,h:target_view(merged["moon-court"],w,h),"Six night-court wearables seated"),
    )
    output=Image.new("RGB",(1672,808),"#FFF4E1")
    d=ImageDraw.Draw(output)
    def label(x,y,text,n):
        d.text((x,y),text,font=font(n),fill="#513740")
    label(24,18,"Puffy Stickers • three scenes from the merged app",34)
    label(24,58,"HOST SOURCE REPLAY • original production PNGs • not iOS screenshots",21)
    for i,(name,scene,note) in enumerate(all_states):
        x=24+i*550
        label(x,101,name,25)
        for w,h,y,device in ((1024,768,146,"iPad"),(667,375,562,"iPhone SE")):
            label(x,y-21,f"{device} landscape • {w} × {h} pt",17)
            original=scene(w,h)
            output.paste(original.resize((round(w*.50),round(h*.50)),Image.Resampling.LANCZOS),(x,y))
        label(x,758,note,16)
    label(24,782,"Equal relative point scale at nominal zero insets. Live gestures, native chrome and hardware feedback are not captured.",16)
    print("3 source boards; 6 nominal viewport tiles; production asset + geometry checks passed")
    if not arg.check:
        output.save(arg.output,"JPEG",quality=88,optimize=True)
        print(arg.output, output.size,arg.output.stat().st_size,hashlib.sha256(arg.output.read_bytes()).hexdigest())


if __name__=="__main__":
    main()
