"""Lane B composition sheets from checked-in reference captures and proposed UI overlays."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageOps

HERE=Path(__file__).resolve()
ROOT=HERE.parents[3]
PICS=ROOT/"docs"/"screenshots"
OUT=ROOT/"build"/"ux-scenes-chrome-review"
C={"ink":"#2E4057","paper":"#FDF8EE","oat":"#F4EBD9","sand":"#E6D7BC","wood":"#C9A47A","ledge":"#A8825A","green":"#67946A","pale":"#DDF0DE","sky":"#DCEEFB","blue":"#4E8EC0","berry":"#B2607A","gold":"#D9AE3B","rose":"#D4829C"}
W,H=1024,834

def font(size, serif=False):
    bundled=Path("C:/Windows/Fonts")/("georgia.ttf" if serif else "segoeui.ttf")
    linux=Path("/usr/share/fonts/truetype/dejavu")/("DejaVuSerif.ttf" if serif else "DejaVuSans.ttf")
    p=bundled if bundled.is_file() else linux
    return ImageFont.truetype(str(p),size) if p.is_file() else ImageFont.load_default(size=size)

def photo(name):
    with Image.open(PICS/name) as raw:
        return ImageOps.fit(raw.convert("RGB"),(W,H))

def line(d,p,fill="ink",width=7):
    d.line(p, fill=C.get(fill,fill),width=width,joint="curve")

def icon(d, x,y,k, name):
    def e(a,b,c,f,color):
        d.ellipse(tuple((int(x+a*k),int(y+b*k),int(x+c*k),int(y+f*k))),fill=C.get(color,color))
    def l(seg,color="ink",width=6):
        line(d,[(x+a*k,y+b*k) for a,b in seg],color,max(2,round(width*k)))
    def rr(a,b,c,f,color,r=7):
        d.rounded_rectangle((x+a*k,y+b*k,x+c*k,y+f*k),radius=r*k,fill=C.get(color,color))
    if name=="arrow":
        l([(-23,0),(21,0),(6,-14)],"green",8);l([(21,0),(6,14)],"green",8)
    elif name=="box":
        rr(-30,-12,30,27,"wood");l([(-27,-10),(-18,-25),(17,-25),(30,-12)],"ledge",7)
        l([(0,-24),(0,10)],"paper",8)
    elif name=="tray":
        l([(-27,4),(-22,25),(23,25),(28,3)],"ledge",8)
        l([(0,-24),(0,9),(11,-2)],"blue",7);l([(0,9),(-11,-2)],"blue",7)
    elif name=="vet":
        l([(-23,-20),(4,9),(15,-2),(13,-11)],"blue",10)
        rr(10,-20,28,-2,"ink",5);e(-26,-24,-16,-14,"rose")
    elif name=="cake":
        rr(-38,13,38,20,"ledge");rr(-28,-12,28,17,"wood");rr(-29,-20,29,-4,"rose")
        for a in [-15,0,15]: e(a-4,-15,a+4,-7,"paper")
    elif name=="water":
        rr(-29,-11,18,24,"blue",10);l([(14,4),(37,-20)],"blue",10)
        d.arc((x-40*k,y-7*k,x-10*k,y+24*k),80,280,fill=C["blue"],width=max(1,int(7*k)))
    elif name=="seed":
        rr(-27,-27,27,27,"wood")
        l([(0,17),(0,-13)],"green",6);e(-17,-16,0,-2,"green");e(0,-22,18,-9,"green")
    elif name=="feed":
        rr(-27,-17,27,27,"blue",9);rr(-26,-28,26,-13,"wood");e(-12,-2,1,11,"paper");e(5,4,14,13,"paper")
    elif name=="hoop":
        d.ellipse((x-23*k,y-26*k,x+23*k,y+20*k),outline=C["blue"],width=max(3,int(6*k)))
        l([(20,13),(29,28)],"wood",8)
    else:
        rr(-28,-16,28,16,"blue");e(-20,-8,-5,5,"paper")

def shelf(d,x,y,w,h,art):
    d.rounded_rectangle((x-w/2-7,y+h/2-1,x+w/2+7,y+h/2+10),radius=5,fill=C["ledge"])
    d.rounded_rectangle((x-w/2,y-h/2,x+w/2,y+h/2),radius=17,fill=C["paper"],outline=C["wood"],width=4)
    art()

def tag(d, text,x,y,tx,ty):
    d.line((x+3,y+17,tx,ty),fill=C["gold"],width=4)
    d.ellipse((tx-5,ty-5,tx+5,ty+5),fill=C["gold"])
    d.rounded_rectangle((x,y,x+38,y+34),radius=11,fill=C["ink"])
    d.text((x+9,y+3),text,font=font(22),fill=C["paper"])

def picker():
    keys=["2-dressup.jpg","petvet-1-lobby.jpg","bakery-1-shop.jpg","tidy-2-fridge.jpg","aqua-1.jpg",
          "icecream-1-shop.jpg","4-dressup-clothes.jpg","6-coloring.jpg","tidy-3-bookshelf.jpg"]
    keys[4]="aquarium-1-tank.jpg"
    im=Image.new("RGB",(W,H),C["oat"]);d=ImageDraw.Draw(im)
    d.rounded_rectangle((26,31,998,805),radius=32,outline=C["wood"],width=6)
    d.text((45,37),"Picker composition • picture scale",font=font(34,True),fill=C["ink"])
    for i,key in enumerate(keys):
        col,row=i%3,i//3
        x,y=64+col*307,101+row*222
        d.rounded_rectangle((x,y+6,x+280,y+202),radius=18,fill=C["ledge"])
        d.rounded_rectangle((x,y,x+280,y+196),radius=18,fill=C["paper"])
        with Image.open(PICS/key) as ref:
            crop=ImageOps.fit(ref.convert("RGB"),(252,168))
        im.paste(crop,(x+14,y+14))
    return im

def one(name,photo_name):
    if name=="garden":
        with Image.open(ROOT/"App/Resources/Games/Storybook/garden-backyard.png") as raw:
            im=ImageOps.fit(raw.convert("RGB"),(W,H))
    else:
        im=photo(photo_name)
    # Dampen the archived scene: the illustrated mounted controls are the proposed changes.
    im=Image.blend(im,Image.new("RGB",im.size,C["oat"]),.25)
    d=ImageDraw.Draw(im)
    if name=="petvet":
        shelf(d,512,152,154,80,lambda:(icon(d,473,149,.75,"vet"),icon(d,548,148,.65,"arrow")))
        tag(d,"01",598,176,573,184)
    if name=="bakery":
        shelf(d,773,252,198,156,lambda:icon(d,773,235,1.6,"cake"))
        shelf(d,895,417,112,75,lambda:icon(d,895,411,1,"arrow"))
        tag(d,"02",642,303,691,287)
    if name=="tidy":
        shelf(d,98,153,88,76,lambda:icon(d,98,148,1,"tray"))
        d.ellipse((329,396,420,462),outline=C["green"],width=8)
        d.ellipse((524,603,610,669),outline=C["gold"],width=8)
        tag(d,"03",140,247,113,185)
    if name=="garden":
        shelf(d,106,158,92,78,lambda:icon(d,105,157,.90,"water"))
        shelf(d,512,148,216,76,lambda:(icon(d,458,145,.82,"seed"),icon(d,514,147,.7,"seed"),icon(d,569,145,.75,"arrow")))
        tag(d,"04",620,222,593,170)
    if name=="aquarium":
        shelf(d,123,159,100,82,lambda:icon(d,123,156,1,"feed"))
        shelf(d,243,159,100,82,lambda:icon(d,243,153,.9,"arrow"))
        tag(d,"05",139,239,129,192)
    return im

def sheet(title, cards, out):
    ww,hh=1580,710
    im=Image.new("RGB",(ww,hh),C["paper"]);d=ImageDraw.Draw(im)
    d.text((42,31),"GLIMMIE  /  UX LANE B  /  REVIEW SHEET",font=font(23),fill=C["berry"])
    d.text((42,69),title,font=font(49,True),fill=C["ink"])
    for i,(label,note,art) in enumerate(cards):
        x,y=42+i*508,160
        im.paste(ImageOps.contain(art,(480,391)),(x,y))
        d.rounded_rectangle((x,y,x+480,y+391),radius=8,outline=C["sand"],width=3)
        d.text((x,y+403),label,font=font(25,True),fill=C["ink"])
        d.text((x,y+440),note,font=font(18),fill=C["ink"],spacing=6)
    d.line((42,663,ww-42,663),fill=C["sand"],width=2)
    d.text((42,672),"Illustrative composition overlays on archived references. Not current iOS captures.",font=font(16),fill=C["berry"])
    im.save(OUT/out,quality=91,optimize=True)

def main():
    OUT.mkdir(parents=True,exist_ok=True)
    sheet("Big pictures, clear first moves",[
        ("Picker","Art grows when written labels leave.\nVoiceOver still reads each title.",picker()),
        ("01  Pet Vet","See the next treatment and matching tool.\nThe arrow calls the next patient when healed.",one("petvet","petvet-2-exam.jpg")),
        ("02  Bakery","Treat on the order ledge; serve in place.\nThe child, not a timer, calls the next guest.",one("bakery","bakery-1-shop.jpg")),
    ],"glimmie-ux-b-picker-care.jpg")
    sheet("A place for every next action",[
        ("03  Tidy","Match a loose thing to a real shelf slot.\nUnpacking offers the next real box.",one("tidy","tidy-3-bookshelf.jpg")),
        ("04  Garden","Show the next useful tool or the market order.\nThe real garden and farmstand stay playable.",one("garden","")),
        ("05  Aquarium","Feed, play, polish, or switch to night.\nThe next arrow follows actual wish fulfillment.",one("aquarium","aquarium-1-tank.jpg")),
    ],"glimmie-ux-b-scenes.jpg")

if __name__=="__main__":
    main()
