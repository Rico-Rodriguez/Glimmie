"""Host viewport replay of physical Princess Studio wardrobe and full-bleed play.

Uses actual production raster source and portable Swift geometry. Not an iOS
capture or evidence of hardware peel feel. Run from WSL with Pillow and Swift6.
"""
import argparse
import hashlib
import json
import math
import subprocess

from PIL import Image, ImageDraw, ImageFilter

from render_puffy_princess_studio_expanded_host import (
    ART, ROOT, SIZES, SWIFT, art_path, compose, curled, font, paste_rect, png, source_art, stamp,
)

OUT=ROOT/"docs/art/proof/native-aaa-puffy-irl-dense/princess-studio-physical-host.jpg"
FULL=(12,15,14,17,16,13)
PART=(12,15,14)


def sheet(panels,panes):
    paper=Image.new("RGB",(1690,2500),"#FFF3DE")
    draw=ImageDraw.Draw(paper)
    def label(x,y,s,n):
        draw.text((x,y),s,font=font(n),fill="#4B333B")
    label(23,15,"Princess Studio · peel one garment, then play with the whole princess",37)
    label(23,62,"HOST SOURCE REPLAY • native art and contact geometry • not iOS screenshots",21)
    for i,(key,title) in enumerate(panels):
        x,y=23+i%2*843,112+i//2*775
        label(x,y,title,26)
        for j,(w,h) in enumerate(SIZES):
            dy=(52,515)[j]
            label(x,y+dy-24,f"{'iPad' if j==0 else 'iPhone SE'} · {w} × {h} pt",18)
            paper.paste(panes[key,j].resize((round(w*.56),round(h*.56)),Image.Resampling.LANCZOS),(x,y+dy))
    label(23,2446,"Whole scene and wardrobe shown, no crop insert. Changes to selected zones or save state are produced by the source fixture.",18)
    label(23,2473,"Nominal landscape safe boxes; native glyphs, playback timing and physical feel omitted.",18)
    return paper


def trace():
    shim=r"""
import Foundation
protocol ObservableObject {}
@propertyWrapper struct Published<T> { var wrappedValue:T }
enum PuffyStickerPage: String, CaseIterable, Codable {
  case sunCourt="sun-court", moonCourt="moon-court", roseCourt="rose-court", fernBrook="fern-brook", bonbonSalon="bonbon-salon"
}
enum GameStorage {
  enum ReadResult<T> { case missing, saved(T), recovered(T), protected }
  static func read<T>(_ type:T.Type, game:String, file:String) -> ReadResult<T> { .missing }
  static func save<T>(_ value:T, game:String, file:String) -> Bool { true }
}
"""
    program=r"""
let model=PuffyPrincessStore(read:.missing,write:{_ in true})
let rose=model.create(studio:.roseCourt)!
let moon=model.create(studio:.moonCourt)!
for n in [15,14] { precondition(model.wear(n,on:rose)) }
var results:[[String:Any]]=[]
func xy(_ p:CGPoint)->[Double] { [Double(p.x),Double(p.y)] }
func rect(_ r:CGRect)->[Double] { [r.minX,r.minY,r.width,r.height].map(Double.init) }
func peel(_ origin:CGPoint,_ side:CGFloat)->PuffyPrincessGrip {
    let start=CGPoint(x:origin.x-side*0.42,y:origin.y)
    var hand=PuffyPrincessGrip(start:start,origin:origin,side:side)
    hand.follow(CGPoint(x:start.x-(6+0.57*(max(20,side*0.32)-6)),y:start.y))
    return hand
}
func strips(_ grip:PuffyPrincessGrip)->[[Double]] {
    let motion=PuffyStickerMotion(progress:grip.progress)
    return motion.stripEdges().map { n in
        let p=motion.surface(n,grip:grip.edgeGrip,pull:grip.pull)
        return [Double(n),Double(p.x),Double(p.y)]
    }
}
for size in [CGSize(width:1024,height:768),CGSize(width:667,height:375)] {
    let g=PuffyPrincessPlayLayout(size:size)
    let page=g.page(forGarment:12)
    let role=PuffyMannequinSnap.target(stickerID:0,boardID:"sun-court")!
    let target=CGPoint(x:g.panel.minX+role.x*g.panel.width,y:g.panel.minY+role.y*g.panel.height)
    let origin=g.wardrobeSlot(12,page:page)!
    let grip=peel(origin,g.wardrobeSide)
    precondition(PuffyPrincessGarmentDrop.intent(id:12,fromBody:false,grip:grip,finger:target,layout:g) == .seat)
    let landed=PuffyPrincessGrip(start:target,origin:target,side:role.side*g.panel.height)
    precondition(PuffyPrincessGarmentDrop.intent(id:12,fromBody:true,grip:landed,finger:origin,layout:g) == .restock)
    let picks=Array(g.wardrobeIDs(page:page)).map { ($0,g.wardrobeSlot($0,page:page)!) }
    let centers=[(0.38,0.72),(0.67,0.745)].map {
       g.stageCenter(x:$0.0,y:$0.1)
    }
    results.append(["panel":rect(g.panel),"backdrop":rect(g.stageBackdrop),"area":rect(g.stageArea),
        "wardrobeSide":Double(g.wardrobeSide),"stockSide":Double(g.stockSide),"stock":xy(g.stockPoint),
        "well":[Double(g.dock-12),Double(g.stockTarget.height)],"seatedSide":Double(g.seatedSide),
        "origin":xy(origin),"target":[Double(target.x),Double(target.y),role.side*Double(g.panel.height)],
        "pager":xy(g.wardrobePager),"page":page,"points":centers.map(xy),
        "garments":picks.map{[Double($0.0),Double($0.1.x),Double($0.1.y)]},
        "garmentStrips":strips(grip),"wholeStrips":strips(peel(g.stockPoint,g.stockSide))]
    )
}
precondition(model.wear(12,on:rose))
precondition(model.remove(12,from:rose))
precondition(model.design(rose)!.outfit==[15,14])
for n in [12,17,16,13] { precondition(model.wear(n,on:rose)) }
for n in [1,7,5,11,9,3] { precondition(model.wear(n,on:moon)) }
let before=model.design(rose)!
precondition(model.move(rose,to:.fernBrook,x:0.38,y:0.72))
precondition(model.move(moon,to:.fernBrook,x:0.67,y:0.745))
precondition(model.takeBack(rose))
precondition(model.design(rose)!.id==before.id && model.design(rose)!.outfit==before.outfit)
precondition(model.design(moon)!.placement?.scene == .fernBrook)
print(String(data:try JSONSerialization.data(withJSONObject:results),encoding:.utf8)!)
"""
    names=("PuffyPrincessStore.swift","PuffyMannequinSnap.swift","PuffyPrincessPlayGeometry.swift","PuffyPrincessGarmentDrop.swift")
    code=[shim,*[(SWIFT/n).read_text(encoding="utf-8").replace("import Combine","") for n in names]]
    motion=(SWIFT/"PuffyStickerMotion.swift").read_text(encoding="utf-8")
    code.extend((motion[motion.index("struct PuffyStickerMotion"):motion.index("/// A tap has no finger travel.")],program))
    cmd=["docker","run","--rm","-i","--network","none","--pull","never","swift:6.0","swift","-"]
    run=subprocess.run(cmd,input="\n".join(code),text=True,capture_output=True)
    if run.returncode: raise RuntimeError(run.stderr)
    return json.loads(run.stdout)


def round_guide(draw,cx,cy,side):
    half=side*.36
    radius=side*.20
    border=[]
    for i,(x,y) in enumerate(((cx+half-radius,cy-half+radius),(cx+half-radius,cy+half-radius),
                              (cx-half+radius,cy+half-radius),(cx-half+radius,cy-half+radius))):
        for j in range(21):
            theta=(i-1+j/20)*math.pi/2
            border.append((x+radius*math.cos(theta),y+radius*math.sin(theta)))
    walked=0
    for a,b in zip(border,border[1:]+border[:1]):
        di=math.dist(a,b)
        step=0
        while step<di:
            offset=(walked+step)%12
            drawn=offset<5
            end=min(di,step+((5 if drawn else 12)-offset))
            if end<=step: break
            if drawn:
                def point(t):
                    f=t/di
                    return a[0]+(b[0]-a[0])*f,a[1]+(b[1]-a[1])*f
                draw.line((point(step),point(end)),fill="#FFF6E8",width=2)
            step=end
        walked+=di


def with_shadow(out,art,x,y,alpha,radius,dy):
    box=Image.new("L",out.size)
    at=(round(x-art.width/2),round(y-art.height/2))
    box.paste(art.getchannel("A"),(at[0],at[1]+dy))
    shade=Image.new("RGBA",out.size,"#2E4057")
    shade.putalpha(box.filter(ImageFilter.GaussianBlur(radius)).point(lambda a:round(a*alpha)))
    out.alpha_composite(shade)
    out.alpha_composite(art,at)


def render(boards,poses,g,w,h,phase):
    out=Image.new("RGBA",(w,h),"#F9DFDC")
    d=ImageDraw.Draw(out)
    x,y,pw,ph=g["panel"]
    sx,sy=g["stock"]
    if phase in ("garment-peel","seat","restock","redesign"):
        paste_rect(out,source_art("rose-court","dressing"),g["panel"])
        pose={"garment-peel":"before","seat":"seated","restock":"before","redesign":"whole"}[phase]
        paste_rect(out,poses[pose],(x+pw*280/1200,y+ph*120/900,pw*640/1200,ph*640/900))
        side=g["wardrobeSide"]
        worn={"garment-peel":{15,14},"seat":{12,14,15},"restock":{14,15},"redesign":set(FULL)}[phase]
        for key,ix,iy in g["garments"]:
            key=int(key)
            d.rounded_rectangle((ix-side/2,iy-side/2,ix+side/2,iy+side/2),radius=14,
                                fill="#FFF6E8",outline="#2E4057" if key in worn else "#FFF6E8",width=2)
            face=png(art_path(boards,"rose-court",key))
            if key==12 and phase=="garment-peel":
                ghost=Image.new("RGBA",face.size,"#AD928A")
                ghost.putalpha(face.getchannel("A"))
                face=ghost
            stamp(out,face,ix,iy,side)
        if w==667:
            px,py=g["pager"]
            d.ellipse((px-22,py-22,px+22,py+22),fill="#FFF6E8",outline="#2E4057",width=2)
            d.line(((px-7,py+3),(px,py-4),(px+7,py+3)),fill="#2E4057",width=3)
        if phase=="garment-peel":
            px,py=g["origin"]
            round_guide(d,*g["target"])
            overlay=curled(poses["garment"],side,g["garmentStrips"])
            with_shadow(out,overlay,px,py,.35,4,4)
    else:
        bx,by,bw,bh=g["backdrop"]
        dest=png(ART/boards["fern-brook"]["scene"])
        paste_rect(out,dest,(bx,by,bw,bh))
        ww,hh=g["well"]
        well=Image.new("RGBA",(w,h))
        ImageDraw.Draw(well).rounded_rectangle((sx-ww/2,sy-hh/2,sx+ww/2,sy+hh/2),radius=20,
                                               fill="#FFF6E8BD",outline="#2E405757",width=2)
        out.alpha_composite(well)
        if phase=="whole-peel":
            overlay=curled(poses["whole"],g["stockSide"],g["wholeStrips"])
            with_shadow(out,overlay,sx,sy,.31,7,7)
        else:
            for key,(px,py) in zip(("whole","moon"),g["points"]):
                stamp(out,poses[key],px,py,g["seatedSide"])
    return out


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check",action="store_true")
    args=parser.parse_args()
    boards={b["id"]:b for b in json.loads((ART/"catalog.json").read_text(encoding="utf-8"))["boards"]}
    native=(SWIFT/"PuffyPrincessStudio.swift").read_text(encoding="utf-8")
    for term in ("PuffyPrincessGarmentDrop.intent","layout.stageBackdrop","layout.stageCenter"):
        assert term in native,term
    poses={key:compose(boards,"rose-court",ids) for key,ids in
           (("before",(15,14)),("seated",PART),("whole",FULL))}
    poses["moon"]=compose(boards,"moon-court",(1,7,5,11,9,3))
    poses["garment"]=png(art_path(boards,"rose-court",12))
    data=trace()
    panels=(("garment-peel","1 · Peel the individual Rose gown"),
            ("seat","2 · Seat the gown at the body’s fit zone"),
            ("restock","3 · Same gown back in its wardrobe slot"),
            ("whole-peel","4 · Peel the combined princess from stock"),
            ("forest","5 · Two dolls on the full-bleed forest"),
            ("redesign","6 · Same Rose identity back for redesign"))
    rendered={(name,j):render(boards,poses,data[j],*size,name)
              for name,_ in panels for j,size in enumerate(SIZES)}
    out=sheet(panels,rendered)
    for size,value in zip(SIZES,data):
        print(size,"actual full-bleed aspect-fill",value["backdrop"],"safe placement",value["area"],
              "garment seat and restock resolved by native drop function")
    print("Same model UUID after whole-sticker retrieval; independent companion stayed in Forest.")
    if not args.check:
        out.save(OUT,"JPEG",quality=87,optimize=True)
        print(OUT.relative_to(ROOT),out.size,OUT.stat().st_size,hashlib.sha256(OUT.read_bytes()).hexdigest())


if __name__=="__main__":
    main()
