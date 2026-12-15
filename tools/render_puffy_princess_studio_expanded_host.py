"""Draw only actual production Puffy Studio art with executable Swift fixtures.

Run from this worktree on WSL with Pillow and cached Docker swift:6.0.
These are host point-model sheets, not iOS captures.
"""
import argparse
import hashlib
import json
import math
import subprocess

from PIL import Image, ImageDraw

from render_puffy_irl_dense_host import ART, font, stamp
from render_puffy_princess_studio_host import ROOT, SIZES, SWIFT, curled, paste_rect, source_art

OUT=ROOT/"docs/art/proof/native-aaa-puffy-irl-dense/princess-studio-expanded-host.jpg"


def label(draw,x,y,s,n):
    draw.text((x,y),s,font=font(n),fill="#4B333B")


def render_sheet(panels,frames):
    """Use a whole viewport for each state, no cropped-in replacement."""
    result=Image.new("RGB",(1690,2500),"#FFF3DE")
    draw=ImageDraw.Draw(result)
    label(draw,23,15,"Puffy Princess Studio · choose, peel, play and redesign",37)
    label(draw,23,62,"HOST SOURCE REPLAY • native art, saved identities and touch geometry • not iOS screenshots",21)
    for i,(name,state) in enumerate(panels):
        x,y=23+(i%2)*843,112+(i//2)*775
        label(draw,x,y,name,26)
        for j,(w,h) in enumerate(SIZES):
            offset=(52,515)[j]
            label(draw,x,y+offset-24,f"{'iPad' if j==0 else 'iPhone SE'} · {w} × {h} pt",18)
            frame=frames[state,j]
            result.paste(frame.resize((round(w*.56),round(h*.56)),Image.Resampling.LANCZOS),(x,y+offset))
    label(draw,23,2446,"All placed outfits are deliberate model fixtures. None is baked into scenery or auto-added to an existing save.",18)
    label(draw,23,2473,"Nominal landscape safe boxes; glyph and Apple-renderer differences are not depicted.",18)
    return result


def source_fixture():
    shim=r"""
import Foundation
protocol ObservableObject {}
@propertyWrapper struct Published<T> { var wrappedValue:T }
enum PuffyStickerPage: String, Codable, CaseIterable {
  case sunCourt="sun-court", moonCourt="moon-court", roseCourt="rose-court", fernBrook="fern-brook", bonbonSalon="bonbon-salon"
}
enum GameStorage {
  enum ReadResult<T> { case missing, saved(T), recovered(T), protected }
  static func read<T>(_ type:T.Type, game:String, file:String) -> ReadResult<T> { .missing }
  static func save<T>(_ value:T, game:String, file:String) -> Bool { true }
}
"""
    fixture=r"""
let store=PuffyPrincessStore(read:.missing,write:{_ in true})
let main=store.create(studio:.roseCourt)!
let other=store.create(studio:.moonCourt)!
let chosen=[12,15,14,17,16,13]
let second=[1,7,5,11,9,3]
for id in chosen { precondition(store.wear(id,on:main)) }
for id in second { precondition(store.wear(id,on:other)) }
precondition(main != other)
var out:[[String:Any]]=[]
for size in [CGSize(width:1024,height:768),CGSize(width:667,height:375)] {
    let g=PuffyPrincessPlayLayout(size:size)
    let stock=g.stockPoint
    let side=g.stockSide
    let start=CGPoint(x:stock.x-0.42*side,y:stock.y)
    var hand=PuffyPrincessGrip(start:start,origin:stock,side:side)
    hand.follow(CGPoint(x:start.x-(6+0.57*(max(20,side*0.32)-6)),y:start.y))
    let m=PuffyStickerMotion(progress:hand.progress)
    precondition(abs(hand.progress-0.57)<0.001)
    let p=g.panel
    let samples=[(0.38,0.735),(0.67,0.751)].map { g.placement(for:g.point(x:$0.0,y:$0.1)) }
    out.append([
      "panel":[p.minX,p.minY,p.width,p.height].map(Double.init),
      "stock":[stock.x,stock.y,side,g.dock,g.stockTarget.height].map(Double.init),
      "wardrobe":[Double(g.wardrobeColumns),Double(g.wardrobeSide),Double(g.wardrobeCenter.y)],
      "pages":(0..<g.wardrobePages).map { Array(g.wardrobeIDs(page:$0)) },
      "positions":samples.map{[Double($0.x),Double($0.y)]},
      "seated":Double(g.seatedSide),
      "vertices":m.stripEdges().map { x in
         let p=m.surface(x,grip:hand.edgeGrip,pull:hand.pull)
         return [Double(x),Double(p.x),Double(p.y)]
      }])
}
let positions=out[0]["positions"] as! [[Double]]
for to in PuffyPrincessPlacement.sceneChoices {
    precondition(store.move(main,to:to,x:positions[0][0],y:positions[0][1]))
    precondition(store.design(main)!.outfit==chosen)
    precondition(store.design(main)!.placement?.scene==to)
}
precondition(store.move(other,to:.fernBrook,x:positions[1][0],y:positions[1][1]))
precondition(store.takeBack(main))
precondition(store.design(main)!.id==main && store.design(main)!.outfit==chosen && store.design(main)!.placement==nil)
precondition(store.design(other)!.id==other && store.design(other)!.placement?.scene == .fernBrook)
print(String(data:try JSONSerialization.data(withJSONObject:out,options:[.sortedKeys]),encoding:.utf8)!)
"""
    motion=(SWIFT/"PuffyStickerMotion.swift").read_text(encoding="utf-8")
    store=(SWIFT/"PuffyPrincessStore.swift").read_text(encoding="utf-8").replace("import Combine","")
    geometry=(SWIFT/"PuffyPrincessPlayGeometry.swift").read_text(encoding="utf-8")
    swift="\n".join((shim,store,geometry,motion[motion.index("struct PuffyStickerMotion"):motion.index("/// A tap has no finger travel.")],fixture))
    run=subprocess.run(["docker","run","--rm","-i","--network","none","--pull","never","swift:6.0","swift","-"],
                       input=swift,text=True,capture_output=True)
    if run.returncode:
        raise RuntimeError(run.stderr)
    return json.loads(run.stdout)


def png(path):
    with Image.open(path) as im:
        return im.convert("RGBA")


def art_path(boards,studio,k):
    if k>=12:
        return ART/"stages"/studio/"wardrobe"/f"{k}.png"
    return ART/boards["sun-court" if studio=="rose-court" else studio]["stickers"][k]["image"]


def compose(boards,studio,outfit):
    base=source_art(studio,"base")
    by_slot={k//2 if k<12 else k-12:k for k in outfit}
    for slot in (2,0,3,4,5,1):
        if slot not in by_slot: continue
        key=by_slot[slot]
        a=boards["sun-court"]["stickers"][slot*2]
        stamp(base,png(art_path(boards,studio,key)),a["x"]*1800,a["y"]*1350,a["side"]*1350)
    return base.crop((420,180,1380,1140))


def frame(boards,g,w,h,state,art):
    theme="rose-court"; warm="#F9DFDC"  # PuffyStickerPage.dock fallback without a legacy sheet.
    x,y,pw,ph=g["panel"]
    stock_x,stock_y,side,dock,well=g["stock"]
    out=Image.new("RGBA",(w,h),warm)
    draw=ImageDraw.Draw(out)
    full,half,moon=art
    if state in ("dress","return"):
        paste_rect(out,source_art(theme,"dressing"),g["panel"])
        paste_rect(out,half if state=="dress" else full,(x+pw*280/1200,y+ph*120/900,pw*640/1200,ph*640/900))
        cols,item,center=g["wardrobe"]; cols=int(cols)
        page=0 if state=="dress" else len(g["pages"])-1
        ids=g["pages"][page]; rows=len(g["pages"][0])//cols
        compact=len(g["pages"])>1
        grid_center=center-(24 if compact else 0)
        worn={12,15,14} if state=="dress" else {12,15,14,17,16,13}
        for i,k in enumerate(ids):
            r,c=divmod(i,cols)
            ix=stock_x+(c-(cols-1)/2)*(item+4)
            iy=grid_center+(r-(rows-1)/2)*(item+4)
            draw.rounded_rectangle((ix-item/2,iy-item/2,ix+item/2,iy+item/2),radius=14,
                                   fill="#FFF6E8",outline="#2E4057" if k in worn else "#FFF6E8",width=2)
            stamp(out,png(art_path(boards,theme,k)),ix,iy,item)
        if compact:
            top=grid_center+(rows*item+(rows-1)*4)/2+4
            draw.ellipse((stock_x-22,top,stock_x+22,top+44),fill="#FFF6E8",outline="#2E4057",width=2)
            sign=1 if page==0 else -1
            draw.line(((stock_x-7,top+22-3*sign),(stock_x,top+22+4*sign),
                       (stock_x+7,top+22-3*sign)),fill="#2E4057",width=3)
        return out
    dest={"peel":"fern-brook","forest":"fern-brook","salon":"bonbon-salon","castle":"sun-court"}[state]
    plate=source_art(dest,"stage") if dest=="sun-court" else png(ART/boards[dest]["scene"])
    paste_rect(out,plate,g["panel"])
    ww=dock-12
    draw.rounded_rectangle((stock_x-ww/2,stock_y-well/2,stock_x+ww/2,stock_y+well/2),radius=20,
                           fill="#FFF6E8",outline="#A59A91",width=2)
    if state=="peel":
        roll=curled(full,side,g["vertices"])
        out.alpha_composite(roll,(round(stock_x-roll.width/2),round(stock_y-roll.height/2)))
    else:
        for i,actor in enumerate((full,moon) if state=="forest" else (full,)):
            u,v=g["positions"][i]
            stamp(out,actor,x+u*pw,y+v*ph,g["seated"])
    return out


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--check",action="store_true")
    flags=p.parse_args()
    boards={b["id"]:b for b in json.loads((ART/"catalog.json").read_text(encoding="utf-8"))["boards"]}
    art=(compose(boards,"rose-court",(12,15,14,17,16,13)),
         compose(boards,"rose-court",(12,15,14)),
         compose(boards,"moon-court",(1,7,5,11,9,3)))
    assert all(p.size==(960,960) and p.getchannel("A").getextrema()==(0,255) for p in art)
    assert len({hashlib.sha256(p.tobytes()).digest() for p in art})==3
    data=source_fixture()
    assert list(map(len,data[0]["pages"]))==[18] and list(map(len,data[1]["pages"]))==[12,6]
    native=(SWIFT/"PuffyPrincessStudio.swift").read_text(encoding="utf-8")
    for marker in ("layout.wardrobeIDs(page:","pendingTransfer","stages/","stage.png"):
        assert marker in native, marker
    panels=(("1 · Dress the new Rose mannequin","dress"),
            ("2 · Peel the whole design at the Forest dock","peel"),
            ("3 · Rose and a second design in Fern Brook","forest"),
            ("4 · Same Rose identity back in the wardrobe","return"),
            ("Destination · Bonbon Salon","salon"),
            ("Destination · Castle courtyard","castle"))
    images={(state,i):frame(boards,data[i],*size,state,art)
            for _,state in panels for i,size in enumerate(SIZES)}
    page=render_sheet(panels,images)
    print("One exact Rose UUID across four destinations and back; Moon UUID retains its separate placement")
    print("True 18-item iPad grid; compact phone shows 12, then 6 actual unique pieces")
    if not flags.check:
        page.save(OUT,"JPEG",quality=87,optimize=True)
        print(OUT.relative_to(ROOT),page.size,OUT.stat().st_size,hashlib.sha256(OUT.read_bytes()).hexdigest())


if __name__=="__main__":
    main()
