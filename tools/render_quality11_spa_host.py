"""Spa toy contact source replay, not an Apple screenshot or playback proof."""
import argparse
from pathlib import Path
import subprocess
import tempfile

from render_station_host_samples import ROOT,group,manifest,plate,rect,text,path_stack

OUT=ROOT/"docs/art/proof/native-aaa-quality11/spa-whale-contact-host.jpg"


def sprite(item,dest=None):
    ax,ay,aw,ah=item["artRect"]
    x,y,w,h=dest or item["repo"]
    sx,sy=w/aw,h/ah
    if item["fit"]!="fill":
        sx=sy=min(sx,sy)
    u,v=item["anchor"]
    offx=x+(w-aw*sx)*u
    offy=y+(h-ah*sy)*v
    return group(path_stack(item["parts"]),f"translate({offx} {offy}) scale({sx} {sy}) translate({-ax} {-ay})")


def circle(x,y,r,ink,alpha=1):
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{ink}" opacity="{alpha}"/>'


def stage(w,h,x,y,wet):
    m=manifest("spa")
    art=m["items"]
    tubL,tubR,bottom,lip,full,floor=m["geometry"]["tub"]
    scale=min(w/1024,h/834)
    ox,oy=(w-1024*scale)/2,(h-834*scale)/2
    def item(k,d=None): return sprite(art[k],d)
    body=rect(0,0,1024,floor,"#F7E8D9")+rect(0,floor,1024,834-floor,"#C9A47A")
    body+=item("wall-shelf")+item("mirror")+item("tub-back")
    pool=f"spa-pool-{w}-{wet}"
    body+=f'<defs><clipPath id="{pool}"><path d="M122 436H862V566Q862 624 804 624H180Q122 624 122 566Z"/></clipPath></defs>'
    body+=f'<g clip-path="url(#{pool})">'+item("water-surface",(tubL,full-8,tubR-tubL,bottom-full+10))+"</g>"
    mask=f"spa-front-{w}-{wet}"
    body+=f'<defs><mask id="{mask}" maskUnits="userSpaceOnUse" width="1024" height="834">'
    body+=rect(0,0,1024,834,"white")+rect(378,lip+14,tubR-390,bottom-lip-26,"black",42)+rect(378,430,472,75,"black")+"</mask></defs>"
    body+=f'<g mask="url(#{mask})">'+item("tub-front")+"</g>"+item("faucet")
    px,py=700,(full if wet else 270)
    body+=item("toy-whale",(px-52,py-32,104,64))
    if wet:
        # Five representative droplets; transient integration is not replayed.
        for dx,dy in ((-20,-28),(-9,-50),(0,-57),(13,-49),(24,-29)):
            body+=circle(px+dx,py+dy,3,"#62B7DF",.82)
    return (f'<svg x="{x}" y="{y}" width="{w}" height="{h}" overflow="hidden">'
            +rect(0,0,w,h,"#F7E8D9")+group(body,f"translate({ox} {oy}) scale({scale})")+"</svg>")


def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--check",action="store_true")
    args=ap.parse_args()
    m=manifest("spa")
    assert m["geometry"]["tub"]==[122,862,624,448,468,678]
    assert m["geometry"]["whale"]==[52,32]
    print("Production tub and whale geometry; exact 1024×768 and 667×375 point boxes")
    if args.check: return
    w,h=1784,1060
    svg=(f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="{w}" height="{h}">'
         +rect(0,0,w,h,"#FFF4E1")+text(22,52,"Spa · the whale spouts only on water contact",36)
         +text(22,89,"HOST SOURCE DIAGRAM • Original Spa vectors • Not an iOS screenshot",22))
    svg+=text(22,139,"iPad 1024 × 768 pt · seated on bath water",24)+stage(1024,768,22,155,True)
    svg+=text(1090,139,"iPhone SE 667 × 375 pt · airborne, no spray",24)+stage(667,375,1090,155,False)
    svg+=text(1090,573,"Same phone · first water contact",24)+stage(667,375,1090,589,True)
    svg+=text(22,999,"Tub and whale use production paths. Droplets are illustrative; unrelated character and native controls omitted.",19)
    svg+=text(22,1032,"Equal-scale zero-inset viewport boxes. No simulator, live audio, physical haptics, or frame cadence evidence.",19)+"</svg>"
    OUT.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory() as temp:
        p=Path(temp)/"spa.svg"
        p.write_text(svg,encoding="utf-8")
        subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-c:v","librsvg","-i",str(p),
                        "-frames:v","1","-q:v","3","-update","1",str(OUT)],check=True)
    print(f"{OUT.relative_to(ROOT)}: {w}×{h}, {OUT.stat().st_size} bytes")


if __name__=="__main__":
    main()
