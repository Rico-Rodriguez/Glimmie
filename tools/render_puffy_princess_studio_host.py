"""Portable source replay of one real Puffy design ID through dress, peel, land, return."""
import argparse
import hashlib
import json
import math
import subprocess

from PIL import Image, ImageDraw
from render_puffy_irl_dense_host import ART, ROOT, catalog, face, font, stamp

SWIFT = ROOT / "App/Sources/Games/PuffyStickers"
OUT = ROOT / "docs/art/proof/native-aaa-puffy-irl-dense/princess-studio-host.jpg"
BOARDS = ("sun-court","moon-court")
SIZES = ((1024,768),(667,375))
ROSE=(0,6,4,10,8,2)
PEARL=(1,7,5,11,9,3)


def exact_fixture():
    swift = (SWIFT/"PuffyStickerMotion.swift").read_text(encoding="utf-8")
    motion=swift[swift.index("struct PuffyStickerMotion"):swift.index("/// A tap has no finger travel.")]
    shim=r"""
import Foundation
protocol ObservableObject {}
@propertyWrapper struct Published<T> { var wrappedValue: T }
enum PuffyStickerPage: String, Codable { case sun = "sun-court", moon = "moon-court" }
enum GameStorage {
  enum ReadResult<T> { case missing, saved(T), recovered(T), protected }
  static func read<T>(_ type: T.Type, game: String, file: String) -> ReadResult<T> { .missing }
  static func save<T>(_ value: T, game: String, file: String) -> Bool { true }
}
"""
    store=(SWIFT/"PuffyPrincessStore.swift").read_text(encoding="utf-8").replace("import Combine","")
    geometry=(SWIFT/"PuffyPrincessPlayGeometry.swift").read_text(encoding="utf-8")
    fixture=r"""
let store = PuffyPrincessStore(read: .missing, write: { _ in true })
let rose = store.create(studio: .sun)!, pearl = store.create(studio: .moon)!
precondition(rose != pearl)
let roseOutfit = [0,6,4,10,8,2], pearlOutfit = [1,7,5,11,9,3]
for id in roseOutfit { precondition(store.wear(id, on: rose)) }
for id in pearlOutfit { precondition(store.wear(id, on: pearl)) }
let before = store.design(rose)!
var output: [[String: Any]] = []
for size in [CGSize(width:1024,height:768), CGSize(width:667,height:375)] {
  let layout = PuffyPrincessPlayLayout(size:size)
  let stock = layout.stockPoint
  let side = layout.stockSide
  let start = CGPoint(x:stock.x - 0.42 * side, y:stock.y)
  var grip = PuffyPrincessGrip(start:start,origin:stock,side:side)
  let distance = 6 + 0.57 * (max(20, side * 0.32) - 6)
  grip.follow(CGPoint(x:start.x-distance,y:start.y))
  let motion = PuffyStickerMotion(progress:grip.progress)
  let p = layout.panel
  let coords = [(0.35,0.736),(0.66,0.754)]
  let landed = coords.map {
    layout.placement(for:layout.point(x:$0.0,y:$0.1))
  }
  output.append(["panel":[p.minX,p.minY,p.width,p.height].map(Double.init),
    "tools":[layout.tool,layout.rail,layout.dock].map(Double.init),
    "wardrobe":[Double(layout.wardrobeColumns),Double(layout.wardrobeSide)],
    "stock":[stock.x,stock.y,side].map(Double.init),
    "curl":[grip.point.x,grip.point.y,grip.edgeGrip,grip.progress,CGFloat(grip.axis)].map(Double.init),
    "seated":Double(layout.seatedSide),
    "positions":landed.map{[Double($0.x),Double($0.y)]},
    "vertices":motion.stripEdges().map { x in
      let s = motion.surface(x,grip:grip.edgeGrip,pull:grip.pull)
      return [Double(x),Double(s.x),Double(s.y)]
    }])
}
let positions = output[0]["positions"] as! [[Double]]
precondition(store.move(rose,to:.sun,x:positions[0][0],y:positions[0][1]))
precondition(store.move(pearl,to:.sun,x:positions[1][0],y:positions[1][1]))
let onBoard = store.design(rose)!
precondition(store.takeBack(rose))
let returned = store.design(rose)!
precondition(before.id == onBoard.id && onBoard.id == returned.id)
precondition(before.outfit == onBoard.outfit && onBoard.outfit == returned.outfit && returned.placement == nil)
precondition(store.design(pearl)!.placement != nil)
print(String(data:try JSONSerialization.data(withJSONObject:output,options:[.sortedKeys]),encoding:.utf8)!)
"""
    source="\n".join((shim,store,geometry,motion,fixture))
    run=subprocess.run(["docker","run","--rm","-i","--network","none","--pull","never","swift:6.0","swift","-"],
                       input=source,text=True,capture_output=True)
    if run.returncode: raise RuntimeError(run.stderr)
    return json.loads(run.stdout)


def source_art(key,name):
    with Image.open(ART/"stages"/key/(name+".png")) as src:
        return src.convert("RGBA")


def compose(b,outfit):
    base=source_art(b["id"],"base")
    for pair in ((4,5),(0,1),(6,7),(8,9),(10,11),(2,3)):
        idx=next((i for i in pair if i in outfit),None)
        if idx is None: continue
        s=b["stickers"][idx]
        stamp(base,face(b,idx),s["x"]*1800,s["y"]*1350,s["side"]*1350)
    return base.crop((420,180,1380,1140))


def curled(image,side,vertices):
    # Native Swift strip samples in local peel coordinates. Mirror x for the
    # illustrated leftward pull (pi axis); unlike a fake flat cut, each strip
    # crops from the same painted RGBA and reversed strips use its alpha only.
    w=round(side*2); d=round(w*1.6)
    im=image.resize((w,w),Image.Resampling.LANCZOS).transpose(Image.Transpose.ROTATE_180)
    back=Image.new("RGBA",(w,w),"#AD928A")
    back.putalpha(im.getchannel("A"))
    result=Image.new("RGBA",(d,d))
    for (u,a,ay),(v,b,by) in zip(vertices,vertices[1:]):
        slope=(b-a)/(v-u)
        if abs(slope)<=.002: continue
        x0=max(0,math.floor(d/2+min(a,b)*w-.7)); x1=min(d,math.ceil(d/2+max(a,b)*w+.7))
        if x1<=x0: continue
        ox=(x0-d/2-a*w)/slope+u*w+w/2
        shear=(by-ay)/(v-u)
        oy=(w-d)/2-ay*w-shear*(ox-w/2-u*w)
        sample=(back if slope<0 else im).transform((x1-x0,d),Image.Transform.AFFINE,
            (1/slope,0,ox,-shear/slope,1,oy),Image.Resampling.BICUBIC)
        light=.08+.19*abs(slope) if slope<0 else max(-.08,.31*(1-slope))
        channels=sample.split()
        sample=Image.merge("RGBA",tuple(c.point(lambda n:round(max(0,min(255,n+255*light))))
                          for c in channels[:3])+(channels[3],))
        result.alpha_composite(sample,(x0,0))
    return result.transpose(Image.Transpose.ROTATE_180).resize((round(d/2),round(d/2)),Image.Resampling.LANCZOS)


def paste_rect(dst,src,box):
    x,y,w,h=box
    dst.alpha_composite(src.resize((round(w),round(h)),Image.Resampling.LANCZOS),(round(x),round(y)))


def scene(b,w,h,data,phase,rose,pearl):
    out=Image.new("RGBA",(w,h),"#"+b["sheetColor"])
    x,y,pw,ph=data["panel"]
    stock_x,stock_y,side=data["stock"]
    stage=phase in ("peel","land")
    draw=ImageDraw.Draw(out)
    paste_rect(out,source_art("sun-court","stage" if stage else "dressing"),data["panel"])
    if phase in ("dress","return"):
        # The native crop projects back on its exact registration.
        overlay=compose(b,ROSE[:3]) if phase=="dress" else rose
        paste_rect(out,overlay,(x+pw*280/1200,y+ph*120/900,pw*640/1200,ph*640/900))
        cols,item=data["wardrobe"]
        cols=int(cols); rows=12//cols
        wearing=ROSE[:3] if phase=="dress" else ROSE
        for i in range(12):
            r,c=divmod(i,cols)
            ix=stock_x+(c-(cols-1)/2)*(item+4)
            item_y=h*.49+(r-(rows-1)/2)*(item+4)
            draw.rounded_rectangle((ix-item/2,item_y-item/2,ix+item/2,item_y+item/2),radius=14,
                                   fill="#FFF6E8",outline="#2E4057" if i in wearing else "#FFF6E8",width=2)
            stamp(out,face(b,i),ix,item_y,item)
    else:
        ww,hh=data["tools"][2]-12,h*.44
        draw.rounded_rectangle((stock_x-ww/2,stock_y-hh/2,stock_x+ww/2,stock_y+hh/2),radius=20,
                               fill="#FFF6E8",outline="#A59A91",width=2)
        if phase=="peel":
            _,_,_,_,axis=data["curl"]
            assert abs(axis-math.pi)<1e-8
            image=curled(rose,side,data["vertices"])
            out.alpha_composite(image,(round(stock_x-image.width/2),round(stock_y-image.height/2)))
        else:
            for i,art in enumerate((rose,pearl)):
                u,v=data["positions"][i]
                stamp(out,art,x+u*pw,y+v*ph,data["seated"])
    return out


def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--check",action="store_true")
    flags=ap.parse_args()
    boards=catalog()
    a,b=(boards[k] for k in BOARDS)
    native=(SWIFT/"PuffyPrincessStudio.swift").read_text(encoding="utf-8")
    for marker in ("ForEach(0..<12","layout.wardrobeColumns","file = scene == nil ?",
                   "PuffyRoll(key: \"whole-princess\"","stage.png","? hand.grip.origin : hand.grip.point"):
        assert marker in native, marker
    rose,pearl=compose(a,ROSE),compose(b,PEARL)
    for version in (rose,pearl):
        alpha=version.getchannel("A")
        assert version.size==(960,960) and alpha.getextrema()==(0,255)
    assert rose.tobytes()!=pearl.tobytes()
    data=exact_fixture()
    titles=(("dress","1 · Dress on the mannequin"),("peel","2 · Peel the composite from its paper"),
            ("land","3 · Play with two independent princesses"),("return","4 · The same dress returns for redesign"))
    page=Image.new("RGB",(1540,1680),"#FFF3DE")
    draw=ImageDraw.Draw(page)
    def lab(x,y,s,n):
        draw.text((x,y),s,font=font(n),fill="#4B333B")
    lab(20,15,"One dress becomes one reusable Puffy Sticker",37)
    lab(20,62,"HOST SOURCE REPLAY • actual native art and portable interaction geometry • not iOS",22)
    for i,(phase,label) in enumerate(titles):
        x,y=20+i%2*766,105+i//2*752
        lab(x,y,label,27)
        for idx,(w,h) in enumerate(SIZES):
            dy=(51,493)[idx]
            lab(x,y+dy-22,f"{'iPad' if idx==0 else 'iPhone SE'} {w} × {h} pt",18)
            pane=scene(a,w,h,data[idx],phase,rose,pearl)
            page.paste(pane.resize((round(.54*w),round(.54*h)),Image.Resampling.LANCZOS),(x,y+dy))
    lab(20,1634,"Fold strips sample one transparent dress and its backing. No mannequin is baked into the play scene.",18)
    lab(20,1659,"The wardrobe shows all 12 individual layers. Native glyphs, shadows and frame pacing are omitted.",18)
    if not flags.check:
        page.save(OUT,"JPEG",quality=88,optimize=True)
    print("Independent store IDs; returned six pieces match exactly; genuine SVG-free PNG RGBA")
    if not flags.check:
        print(OUT.relative_to(ROOT),page.size,OUT.stat().st_size,hashlib.sha256(OUT.read_bytes()).hexdigest())


if __name__=="__main__":
    main()
