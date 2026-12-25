"""Twilight Tour. Vector masters in 100-unit viewboxes, in album order.
Run with numpy, Pillow, resvg_py, opencv-python. Never writes the shared dies.
"""
from pathlib import Path
import io, json, math
import cv2 as cv
import numpy as np
from PIL import Image,ImageDraw,ImageFont
import resvg_py
from tour_index import register_cast
root=Path(__file__).resolve().parents[2]
media=root/'Media'
out=root.parent/'Twilight-Review'
out.mkdir(exist_ok=True)
ink='#36233F'; navy='#51448C'; blue='#7976CF'; sky='#9DDEEF'; mint='#61CEBC'
teal='#248489'; gold='#FFCA53'; sun='#FFEF96'; peach='#FFA06C'; rose='#F76A80'
pink='#FFB0B8'; plum='#AB78C0'; lilac='#CFB6FA'; milk='#FFF5D7'; brown='#B96854'
def path(d,c='none',w=2.35,s=ink):
    return f'<path d="{d}" fill="{c}" stroke="{s}" stroke-width="{w}"/>'
def e(x,y,r,c,h=None,w=2.35,s=ink):
    return f'<ellipse cx="{x}" cy="{y}" rx="{r}" ry="{h or r}" fill="{c}" stroke="{s}" stroke-width="{w}"/>'
def dot(x,y,r,c,h=None):return e(x,y,r,c,h,0)
def rect(x,y,w,h,r,c,l=2.35):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{c}" stroke="{ink}" stroke-width="{l}"/>'
def g(d,t):return f'<g transform="{t}">{d}</g>'
def at(d,x,y,k=1,a=0):return g(d,f'translate({x} {y}) rotate({a}) scale({k})')
def mirror(d):return d+g(d,'translate(100 0) scale(-1 1)')
def star(x,y,r,c=gold,n=5,w=1.5):
    pts=[(x+r*math.sin(i*math.pi/n)*k,y-r*math.cos(i*math.pi/n)*k) for i in range(2*n) for k in [1 if i%2==0 else (.55 if n==5 else .32)]]
    return path('M'+'L'.join(f'{a:.2f} {b:.2f}' for a,b in pts)+'Z',c,w)
def moon(x,y,r,c=gold):
    return at(path('M2 -10C-14 -10 -12 14 2 10Q8 9 10 3Q-2 6 2 -10Z',c,1.5),x,y,r/10)
def face(x,y,k=1,sleep=False):
    eyes=path('M-15 -2q4 6 8 0M7 -2q4 6 8 0','none',2.3) if sleep else ''.join(dot(i,-1,2.55,ink,3.35)+dot(i-.65,-2.35,.72,milk) for i in [-11,11])
    return at(dot(-15,4,4.1,'#FF8985',2.3)+dot(15,4,4.1,'#FF8985',2.3)+eyes+path('M-3 3Q0 7 3 3','none',1.65),x,y,k)
def wheel(x,y,r=9):return e(x,y,r,navy)+e(x,y,r*.54,gold,w=1.6)+dot(x,y,r*.19,milk)
def hat(x,y,k=1):
    return at(path('M-16 1L-21 -8Q-24 -19 0 -19T21 -8L16 1Z',navy)+rect(-17,-5,34,6,2,gold)+path('M-17 1Q0 14 17 1Z',blue)+star(0,-10,6),x,y,k)
def lamp(x,y,k=1):
    return at(e(0,-13,6,'none')+rect(-11,-10,22,23,6,sun)+rect(-12,-13,24,5,2,teal)+rect(-12,10,24,5,2,teal)+star(0,1,7,gold,4,0),x,y,k)
def pine(x,y,k=1,c=teal):
    return at(rect(-4,0,8,12,1,brown)+path('M0 -36L-12 -18H-7L-18 -4H-11L-22 5Q0 12 22 5L11 -4H18L7 -18H12Z',c),x,y,k)
def mapcard():
    return path('M-24 -15L-8 -10L8 -16L24 -11V16L8 11L-8 17L-24 12Z',milk)+path('M-8 -10V16M8 -15V11','none',1.5)+path('M-20 3Q-13 -4 -4 3T15 -3','none',2,teal)+star(16,-3,5,rose)
def boot():
    return path('M-22 -18H4Q4 -2 15 0Q26 0 26 13L24 16H-22Z',peach)+rect(-25,12,53,7,3,teal)+rect(-24,-22,30,8,4,milk)+path('M-2 -9H5M0 -4H8M4 1H11','none',2,milk)
pics=[]
add=pics.append
# 124–131, station and platform
add(rect(15,49,73,24,7,rose)+rect(42,34,43,32,11,mint)+rect(15,19,32,49,4,blue)+rect(10,15,42,8,4,gold)+rect(21,27,20,16,3,milk)+star(31,35,7)+rect(66,24,10,12,2,rose)+rect(62,20,18,6,2,gold)+e(85,47,6,sun)+wheel(29,71,14)+wheel(60,74)+wheel(80,74)+face(63,49,.83)+dot(70,12,5,milk)+dot(59,8,3,milk))
add(rect(7,24,86,48,10,blue)+rect(4,17,92,11,5,mint)+rect(13,33,74,25,8,milk)+mirror(path('M14 34Q37 40 17 56Z',rose,1.6))+face(50,44,1,True)+rect(6,63,88,8,4,gold)+wheel(25,77)+wheel(75,77))
add(g(path('M10 23H90V40C76 40 76 60 90 60V77H10V60C24 60 24 40 10 40Z',gold)+rect(25,30,36,40,6,milk,1.6)+moon(42,43,9,peach)+face(43,58,.8)+path('M68 28V34M68 40V46M68 52V58M68 64V70')+star(77,36,4,rose),'rotate(-26 50 50)'))
add(e(50,26,17,'none',19,5)+rect(23,32,54,49,11,sun)+rect(20,27,60,12,6,navy)+rect(19,76,62,13,6,teal)+star(50,49,11,gold,4,0)+face(50,61,1.22)+mirror(path('M29 40Q24 57 29 76','none',3,peach)))
add(e(50,14,9,gold)+e(50,55,37,peach)+e(50,54,31,milk)+mirror(star(26,53,4,gold,4,0))+path('M34 73L44 48L67 31L56 57Z',rose)+path('M34 73L44 48L56 57Z',sky)+e(50,53,5,gold)+star(38,35,5,navy,4,0))
add(rect(45,21,10,70,3,teal)+''.join(g(rect(10,29,80,13,4,gold)+mirror(rect(18,29,8,13,1,rose,1.5)),f'rotate({a} 50 35)') for a in [-35,35])+e(50,35,12,milk)+face(50,35,.55)+rect(29,59,42,16,8,navy)+e(40,67,5,rose)+e(60,67,5,sun))
add(rect(33,13,34,22,7,mint)+rect(8,26,84,56,10,peach)+rect(8,44,84,8,2,brown)+mirror(rect(20,26,8,56,2,gold))+rect(42,41,16,14,4,milk)+face(50,65,.94)+star(74,66,9,mint))
add(hat(50,64,2.04)+mirror(dot(29,41,3,milk)+dot(30,42,1.4,ink)+dot(30,47,4,pink,2)))
# 132–139, the owl's midnight run
owl=mirror(e(36,84,10,gold,6))+e(50,62,31,brown,25)+e(50,65,22,milk,20)+mirror(path('M25 49Q7 56 12 76Q28 74 32 60Z',peach))+path('M16 21Q29 31 39 23Q52 19 62 23Q76 29 84 20L81 38Q91 65 50 66Q9 65 19 38Z',peach)+path('M50 39C25 19 7 58 41 59L50 63L59 59C93 58 75 19 50 39Z',milk,0)+face(50,45,1.35)+path('M45 50Q50 47 55 50L50 56Z',gold,1.6)+path('M28 61Q50 70 72 61Q80 67 70 71Q50 78 27 69Z',teal)+path('M64 72L85 83L87 71L73 65Z',mint)+hat(50,28,1.17)+lamp(20,72,.84)
add(owl)
add(mirror(path('M39 46Q18 20 4 41Q16 40 9 59Q26 52 23 72L45 60Z',blue))+path('M28 28L25 7L44 21H56L75 7L72 28Q85 59 50 59Q15 59 28 28Z',plum)+face(50,36,1.16)+at(mapcard(),50,68,1.21)+mirror(e(23,58,5,lilac,7)))
add(g(rect(37,11,26,19,5,gold)+rect(15,22,70,50,12,mint)+mirror(rect(23,22,7,50,2,teal))+face(50,46,1.11)+star(73,31,8,sun)+mirror(rect(20,72,24,8,4,rose)+wheel(25,83,6)+wheel(39,83,6)),'rotate(-10 50 50)'))
add(e(50,24,15,'none',16,4)+rect(19,30,62,51,15,sun)+rect(21,24,58,10,5,teal)+rect(17,77,66,10,5,navy)+mirror(e(38,57,9,sky,6))+e(50,62,9,gold,12)+e(50,49,11,brown)+face(50,48,.53)+mirror(star(28,42,5,peach,4,0)))
add(e(61,58,31,peach,23)+e(64,70,22,milk,11)+path('M25 42Q0 39 8 20Q25 18 31 36M43 37Q52 13 66 24Q64 44 43 42',peach)+e(34,53,25,peach,22)+dot(34,60,22,milk,13)+face(34,52,1.03,True)+dot(34,57,3,ink,2)+''.join(dot(x,y,3,milk) for x,y in [(64,46),(75,51),(82,58),(69,57)])+e(30,75,13,brown,6))
add(moon(68,28,20)+pine(46,73,1.72)+star(46,13,9)+face(46,68,1.28)+mirror(star(33,51,4,milk,4,0)))
add(path('M6 77L35 27Q43 11 53 24L72 47L78 43L95 77Q74 91 6 77Z',blue)+path('M26 42L36 25Q44 13 53 24L69 45L51 39L46 49L38 38Z',milk)+face(46,60,1.11,True)+e(46,68,4,ink,5)+pine(81,73,.7))
add(rect(18,43,66,40,4,peach)+rect(67,19,11,23,2,brown)+path('M6 47L45 15Q50 11 56 15L94 47L87 55L50 26L13 55Z',teal)+rect(27,52,19,30,7,brown)+rect(53,51,23,19,4,sun)+path('M64 52V69M54 60H75','none',1.5)+moon(50,39,7)+dot(40,69,2,gold))


# 140–151, forest passengers
add(path('M36 72C8 89 4 47 16 50C29 53 8 65 20 73','none',6,brown)+rect(17,35,30,36,10,teal)+mirror(e(38,83,10,navy,6))+e(46,64,22,plum,20)+mirror(e(32,29,12,pink))+path('M24 39Q39 8 68 30L81 44Q77 58 52 58Q20 60 24 39Z',lilac)+face(52,40,1.05)+dot(79,44,5,ink)+path('M77 46L83 85','none',4,brown)+e(70,61,9,lilac,6)+rect(27,55,38,8,4,rose))
add(mirror(e(37,84,13,gold,6))+e(50,56,28,navy,31)+e(50,56,21,milk,28)+e(50,33,28,navy,24)+e(50,34,22,milk,18)+path('M43 44L50 57L57 44Z',gold)+rect(24,28,52,10,4,teal)+mirror(e(35,34,14,teal)+e(35,34,10,sky)+dot(32,31,3,milk)+path('M22 45Q5 52 20 69Q30 63 32 51Z',navy)))
add(path('M44 73Q12 97 6 54Q22 65 36 54',blue)+e(54,65,23,blue,21)+e(60,78,24,milk,8)+path('M32 36L31 13L48 25L65 23L83 9L80 29Q91 62 57 62Q26 61 32 36Z',blue)+dot(57,49,23,milk,12)+face(57,42,1.09,True)+e(57,51,4,ink,5)+path('M33 58Q53 65 76 58L76 67Q51 74 33 66Z',rose)+moon(15,29,10))
add(path('M47 77Q3 87 5 51Q18 63 38 52',brown)+e(47,62,33,brown,20)+e(49,64,22,milk,16)+mirror(e(34,29,9,peach))+e(50,43,26,brown,22)+dot(50,51,20,milk,12)+face(50,44,1.12,True)+dot(50,50,4,ink,2)+star(72,62,14)+e(59,66,9,peach,6))
add(rect(6,25,88,48,12,teal)+rect(6,23,88,11,6,mint)+rect(6,55,88,10,3,gold)+''.join(rect(x,35,15,17,4,sun,1.7) for x in [12,31,50,69])+wheel(25,73,11)+wheel(75,73,11)+moon(20,44,6,peach)+face(42,44,.5,True)+star(58,43,5,peach)+dot(88,60,4,milk))
add(mirror(path('M43 69L27 50L18 82H8','none',5,teal)+path('M42 25Q34 6 21 13')+dot(21,13,4,ink))+e(50,62,17,teal,24)+e(50,65,11,sun,18)+e(50,38,26,mint,20)+face(50,38,1.12)+path('M46 59L56 67L46 74Z',rose)+mirror(e(32,62,7,mint,5)))
add(mirror(path('M48 40Q7 0 5 33Q4 53 28 56Q8 67 28 82Q44 89 48 59Z',plum)+e(24,38,11,pink)+star(24,38,7,sun)+path('M45 30Q39 11 31 12')+e(31,12,4,gold))+e(50,60,11,gold,25)+path('M40 60H60M42 71H58','none',5,brown)+e(50,41,17,milk)+face(50,44,.8)+rect(33,31,34,6,3,brown)+mirror(e(41,33,7,sky)))
add(path('M60 80Q90 91 94 46Q64 51 60 80Z',peach)+path('M86 68L83 60L76 60L78 52L94 46Z',milk,1.5)+e(46,68,23,peach,19)+e(46,73,12,milk,14)+path('M16 39L17 10L37 24H55L74 10L75 40Q74 60 46 61Q17 59 16 39Z',peach)+path('M18 42Q37 42 46 53Q54 42 74 42Q69 60 46 60Q22 59 18 42',milk,0)+face(46,42,1.23)+dot(46,48,4,ink,2.5)+path('M24 56Q45 64 67 56L70 65Q53 74 25 67Z M65 59L89 65L80 76L63 66Z',mint))
add(mirror(e(39,84,9,brown,6))+path('M34 56L24 79Q53 88 76 79L66 55Z',gold)+e(50,50,22,milk,17)+face(50,51,1.05)+path('M10 43C6 28 28 10 50 10S94 28 90 43Q86 48 50 42Q14 48 10 43Z',rose)+dot(49,21,9,milk,6)+mirror(dot(26,31,6,milk))+path('M50 66V81M34 67L29 73M66 67L71 73','none',1.75))
add(rect(56,31,29,40,11,mint)+rect(65,40,12,21,5,milk)+rect(23,21,45,69,11,blue)+rect(23,9,45,22,6,teal)+rect(21,27,49,9,3,gold)+face(45,52,1.01)+moon(44,72,10)+star(56,66,4,milk,4,0))
add(g(path('M40 38Q18 43 29 58C2 94 91 94 67 58Q78 39 54 38Z',peach)+rect(43,15,10,36,4,brown)+rect(39,6,18,17,5,rose)+e(48,53,10,navy)+rect(37,67,22,5,2,teal)+path('M47 14V69M50 14V69','none',1,milk)+mirror(star(31,65,5,sun,4,0)),'rotate(31 50 50)'))
add(g(rect(20,21,60,71,26,navy)+mirror(e(32,22,13,pink))+e(50,35,23,peach,19)+face(50,35,1.16,True)+path('M20 44Q45 55 80 44V68Q80 92 50 92Q20 92 20 69Z',blue)+rect(19,43,62,11,5,lilac)+moon(52,71,11)+star(66,61,5,milk,4,0),'rotate(30 50 50)'))
# 152–159, Moon Bay
add(rect(32,10,36,20,8,peach)+rect(10,46,80,33,9,teal)+rect(21,21,58,67,10,mint)+rect(20,21,60,26,10,teal)+mirror(rect(31,36,8,17,3,gold))+rect(28,57,44,24,6,milk)+face(50,68,1.03)+star(50,33,9,gold))
add(at(mapcard(),50,50,1.66,-12)+pine(26,50,.48)+moon(57,35,10)+face(56,60,.74))
add(path('M27 83L38 33H62L73 83Z',milk)+path('M36 43H64L67 55H33ZM30 69H70L73 81H27Z',rose)+rect(34,18,32,17,3,sun)+path('M27 20L50 6L73 20Z',teal)+rect(29,30,42,8,3,navy)+rect(39,62,22,21,9,teal)+path('M8 82Q20 74 35 82T65 82T92 82L85 91H14Z',sky)+star(50,25,6,gold,4,0))
add(rect(14,44,72,39,5,teal)+path('M15 49A35 34 0 0 1 85 49Z',blue)+path('M33 48Q34 23 49 16Q61 28 63 48Z',navy)+g(rect(46,30,47,14,4,gold)+rect(79,25,13,24,4,peach),'rotate(-33 46 36)')+rect(10,45,80,9,4,mint)+rect(42,63,16,21,7,navy)+mirror(rect(22,61,12,13,5,sun))+star(32,34,6,milk,4,0))
add(rect(27,24,14,24,3,rose)+rect(22,18,24,9,3,navy)+rect(17,38,63,28,6,milk)+rect(14,35,70,8,4,gold)+''.join(e(x,51,5,sky) for x in (29,45,61))+path('M7 59H95L77 82H25Z',blue)+face(50,68,1.01)+path('M8 80Q18 73 29 80T50 80T71 80T92 80','none',5,mint)+moon(67,21,10))
add(at(boot(),46,52,1.54,12)+star(33,54,10,gold))
add(e(74,52,19,teal,16)+e(74,52,10,milk,8)+path('M11 32H73V60Q73 85 42 85Q11 85 11 60Z',mint)+e(42,32,31,milk,8)+dot(42,33,27,brown,5)+rect(24,24,12,10,3,milk,1.4)+star(47,29,8,sun)+face(42,57,1.3)+path('M35 19Q23 14 34 8M51 19Q42 12 54 7','none',3,brown))
add(rect(15,19,16,12,4,rose)+rect(56,15,24,20,4,teal)+rect(6,25,88,57,10,peach)+rect(6,41,88,25,4,rose)+e(56,53,24,milk)+e(56,53,18,navy)+e(56,53,12,blue)+star(52,49,8,milk,4,0)+dot(62,58,3,sky)+rect(15,30,13,7,2,sun)+face(19,53,.52))
assert len(pics)==36

def render(d,w,h,size):
    svg=f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{round(h*size/w)}" viewBox="0 0 {w} {h}" stroke-linejoin="round" stroke-linecap="round">{d}</svg>'
    return Image.open(io.BytesIO(resvg_py.svg_to_bytes(svg_string=svg,skip_system_fonts=True))).convert("RGBA")
def cast():
    atlas=Image.new("RGBA",(1920,1920))
    for i,d in enumerate(pics):
        atlas.alpha_composite(render(d,100,100,320),(320*(i%6),320*(i//6)))
    atlas.save(media/'tour-cast.png',optimize=True)
    index=media/'subjects.json'
    subjects=json.loads(index.read_text())
    register_cast(subjects,np.asarray(atlas)[:,:,3])
    index.write_text(json.dumps(subjects,separators=(',',':'))+'\n',newline='\n')
    card=Image.new("RGB",atlas.size,"#fffaed")
    card.paste(atlas,mask=atlas.getchannel('A'))
    card.save(out/'Cast.png')
    return atlas


def fit(atlas):
    # Search in half-unit steps, reserving clearance for the antialias filter.
    sheets=json.loads((media/'paper-lines.json').read_text())
    ans={}
    for page in [7,17]:
        boxes={}
        for key,cell in sheets[page].items():
            i=cell['art']-124
            x,y=i%6*320,i//6*320
            alpha=np.asarray(atlas)[y:y+320,x:x+320,3]
            pts=[np.rint(np.array(r).reshape(-1,2)*2).astype('int32') for r in cell['die']]
            x,y,w,h=cv.boundingRect(np.vstack(pts))
            center=np.array(cell['box'][:2])*2-[x,y]
            mask=cv.fillPoly(np.zeros((h,w),np.uint8),[r-[x,y] for r in pts],1)
            # Treat the actual outer boundary as closed as well.
            inside=cv.erode(mask,cv.getStructuringElement(cv.MORPH_ELLIPSE,(11,11)),borderValue=0)
            best=0
            for ratio in [1,.86,1.16,.76,1.30]:
                a,b=58,round(max(w,h)*2.2)
                while b-a>1:
                    d=(a+b)//2
                    u=round(d*ratio**.5);v=round(d/ratio**.5)
                    shape=(cv.resize(alpha,(u,v),interpolation=cv.INTER_AREA)>0).astype('uint8')
                    l,t,m,n=cv.boundingRect(shape)
                    if m>w or n>h:b=d;continue
                    corr=cv.matchTemplate(1-inside,shape[t:t+n,l:l+m],cv.TM_CCORR)
                    yy,xx=np.where(corr<.25)
                    if not len(xx):b=d;continue
                    a=d
                    score=d*(1-.20*abs(math.log(ratio)))
                    if score>best:
                        best=score
                        xx=xx-l+u/2;yy=yy-t+v/2
                        j=np.argmin((xx-center[0])**2+(yy-center[1])**2)
                        boxes[key]=[(x+xx[j])/2,(y+yy[j])/2,u/2,v/2]
            assert best, key
        ans[page]=boxes
    (media/'tour-placements.json').write_text(json.dumps(ans,indent=2)+'\n')
    return ans


# Hand-lettered caps. Keep the outline continuous where the letters meet.
glyphs={
'T':(32,'M0 0H32M16 0V44'),
'W':(49,'M0 0L10 44L24 17L38 44L49 0'),
'I':(1,'M0 0V44'),
'L':(25,'M0 0V44H25'),
'G':(33,'M30 5C21 -5 0 -1 0 22S29 52 33 29V24H20'),
'H':(31,'M0 0V44M0 22H31M31 0V44'),
'O':(34,'M17 0C-6 0 -6 44 17 44S40 0 17 0Z'),
'U':(32,'M0 0V27C0 50 32 50 32 27V0'),
'R':(30,'M0 44V0H13C34 0 34 25 13 25H0M12 25L31 44')}
def word(text,x,y,width,color):
    span=sum(glyphs[ch][0]+22 for ch in text)-22
    pieces=''
    for dy,line,tint in [(4,31,ink),(0,30,ink),(0,23,'#704579'),(0,16,color)]:
        pos=0
        for j,ch in enumerate(text):
            advance,d=glyphs[ch]
            pieces+=at(path(d,'none',line,tint),pos,dy+[0,-2,1,-1,1,0][j%6],1,[-3,2,0,-2,2,-1][j%6])
            pos+=advance+22
    k=width/(span+32)
    return at(pieces,x-k*span/2,y-k*22,k)
def skyprint(w,h):
    d=rect(0,0,w,h,0,'#36316E',0)
    for j in range(36):
        x=(j*137+19)%w;y=(j*67+42)%h
        d+=star(x,y,(3+j%4)*h/360,[gold,sky,lilac,milk][j%4],4,0)
    return d
def packet():
    d=skyprint(600,720)
    d+=path('M0 234Q67 170 136 232T292 240T423 202T600 216V720H0Z',blue,0)
    d+=path('M0 298Q85 231 155 293T308 314T454 251T600 258V720H0Z',plum,0)
    d+=e(301,299,189,gold,w=5,s=milk)+dot(301,299,172,sun)
    d+=path('M0 352Q47 352 67 368Q97 332 149 368T321 387T600 334V720H0Z',pink,0)
    for j in range(13):d+=pine(j*61-67,467-(j*51%56),2.55+j%3*.5,teal if j%2 else navy)
    d+=path('M0 427Q140 477 271 436T600 425V720H0Z','#293057',0)
    for j in range(11):d+=pine(j*72-37,524-(j*73%63),2.7+j%2,'#293057').replace(ink,'#293057').replace(brown,'#293057')
    d+=at(owl,125,88,3.50)
    for x,y,r in [(63,140,21),(141,180,12),(86,231,9),(494,162,23),(544,213,11),(447,124,9),(471,273,17),(151,287,14),(41,616,11),(483,553,13),(512,606,20),(342,646,10)]:
        d+=star(x,y,r,milk if r<16 else gold,4,0)
    d+=g(word('TWILIGHT',300,439,517,milk)+word('TOUR',305,558,341,gold),'rotate(-5 300 452)')
    d+=path('M184 641Q345 588 455 608Q345 601 184 641',mint,4,mint)+star(455,609,20,peach)
    for y in (0,691):
        d+=rect(0,y,600,29,0,navy,0)+''.join(rect(x,y,3,29,0,blue,0) for x in range(0,600,8))
    d+=path('M0 561H112L140 600L112 638H0Z',mint,0)+path('M0 561H90L118 600L90 638H0Z',ink,0)+path('M0 636H148L170 663L148 690H0Z',lilac,0)
    im=render(d,600,720,1200)
    draw=ImageDraw.Draw(im)
    for msg,x,y,sz,c in [('M',53,597,66,milk),('HARD',76,661,40,ink)]:
        draw.text((2*x,2*y),msg,font=ImageFont.truetype('C:/Windows/Fonts/seguibl.ttf',sz*2),anchor='mm',fill=c)
    im.save(media/'tour-wrapper.png')
    return im
def band():
    d=skyprint(1000,87)+moon(42,38,29)+star(72,30,10,milk,4,0)
    d+=path('M0 75Q88 67 184 77T415 75T610 73T826 75T1000 70V87H0Z',blue,0)
    for x,k in [(221,.55),(243,1.02),(265,.71),(844,.8),(872,1.16),(901,.74),(985,1.1)]:
        d+=pine(x,76,k,mint if k<1 else teal)
    d+=word('TWILIGHT',464,42,327,milk)+word('TOUR',734,42,184,gold)
    d+=star(282,32,13,gold,4,0)+star(840,24,10,gold,4,0)
    render(d,1000,87,3000).save(media/'tour-band.png')
def paper():
    c='#D2CBE8';m='#D6C6DB'
    d=star(16,16,7,c,4,0)+star(24,10,2.4,c,4,0)
    d+=at(path('M2 -8C-12 -7 -6 14 8 5Q-1 5 2 -8Z','none',1.5,c),55,19)
    d+=at(path('M-7 -8H7V-3Q3 0 7 3V8H-7V3Q-3 0 -7 -3ZM-3 3H3','none',1.4,m),94,16,1,30)
    d+=at(path('M0 -10L-6 -1H-3L-8 6H8L3 -1H6ZM0 6V10','none',1.45,c),33,54,1,-14)
    d+=star(75,53,6,'#E5C8B7',4,0)+star(82,47,2.4,c,4,0)
    d+=at(path('M-8 -5H8V7H-8ZM-4 -5V-9H4V-5M-5 -1V3M5 -1V3','none',1.35,c),109,54,.9,12)
    d+=at(path('M-8 4Q2 12 8 -3M-5 -2Q-1 5 4 0','none',1.45,m)+star(7,-4,5,c,4,0),16,94)
    d+=at(path('M-5 -5H5V7H-5ZM-3 -5Q0 -14 3 -5M-7 -5H7M-7 7H7','none',1.35,c)+star(0,1,3.5,c,4,0),57,92,1,16)
    d+=at(path('M-8 4L0 -6L8 4M-6 2V8H6V2M-1 8V4H2V8','none',1.45,c),96,92,1,-14)
    render(d,120,120,480).save(media/'tour-paper.png')
if __name__=='__main__':
    fit(cast());packet();band();paper()


def liner(w):
    # A pale train route printed underneath the removable sheet.
    d=rect(0,0,w,1000,0,'#7878B4',0)
    for i,c in enumerate(['#8481BC','#9088C3','#A38FC3','#BE99BE']):
        y=238+108*i
        d+=path(f'M0 {y}q{w*.24} -116 {w*.54} -18T{w} {y-55}V1000H0Z',c,0)
    d+=dot(w*.66,301,125,'#9A90C9')+dot(w*.66,301,103,'#ABA0D1')
    for j in range(96):
        x=(j*179+53)%w;y=(j*251+19+j*j*7)%840
        d+=dot(x,y,2+j%3,'#B3ADD1')
    for j in range(28):
        d+=star((j*131+49)%w,(j*181+105+j*j*13)%755,7+(j%4)*3,'#C3BBDD',4,0)
    for x,y,k in [(w*.265,350,.77),(w*.693,582,1),(w*.79,168,.68)]:
        line='M-91 -51L-56 -5L8 -19L51 27L90 13'
        d+=at(path(line,'none',2,'#B3ADD1')+''.join(star(a,b,r,'#CAC2E1',4,0) for a,b,r in [(-91,-51,11),(-56,-5,8),(8,-19,12),(51,27,8),(90,13,10)]),x,y,k)
    d+=moon(w*.66,301,80,'#FFE1AA').replace(ink,'#FFE1AA')
    d+=star(w*.699,265,19,'#FFF0BB',4,0)+star(w*.75,316,10,'#D5CBE4',4,0)
    for x,y,k in [(.18,190,1.05),(.46,385,.7),(.81,223,.6),(.26,532,.84)]:
        d+=at(path('M0 0Q83 -77 213 -82Q84 -65 1 5Z','#DDADC1',0)+path('M0 6Q54 -33 116 -40Q63 -26 0 9Z','#F8CDAD',0)+star(0,0,18,'#FFE1AA',4,0),w*x,y,k)
    for x,y,k in [(.12,394,1.2),(.5,477,.85),(.59,367,.65),(.81,452,1.24),(.33,250,.69)]:
        d+=at(path('M-93 0Q-82 -19 -58 -13Q-36 -44 -12 -32C17 -67 52 -36 53 -20Q75 -23 89 0Z','#D2B1CF',0)+rect(-102,7,74,5,2,'#E6BDCC',0)+rect(53,11,32,5,2,'#E6BDCC',0),w*x,y,k)
    for i in range(8):
        x=w*(i-.5)/6
        y=594+67*math.cos(i*1.74)
        d+=at(path('M-215 238L-14 3Q0 -14 14 3L215 238Z','#807BB0',0)+path('M0 -3L14 3L215 238H117Z','#726FA5',0)+path('M-65 64L-13 2Q0 -13 13 2L67 66L22 44L-4 68L-30 46Z','#E1C3D5',0),x,y)
    d+=path(f'M0 720Q{w*.18} 584 {w*.34} 704T{w*.64} 714T{w} 666V1000H0Z','#7C79AE',0)
    d+=path(f'M0 762Q{w*.22} 675 {w*.51} 770T{w} 720V1000H0Z','#696D9F',0)
    for j in range(w//55+2):
        x=j*55;y=839+22*math.cos(j*.94)
        d+=pine(x,y,2.3+(j*7%5)*.5,'#545F90').replace(ink,'#545F90').replace(brown,'#545F90')
    d+=path(f'M0 832Q{w*.33} 741 {w*.64} 838T{w} 801V1000H0Z','#545F90',0)
    # The hillside station and the observatory sit on opposite sides of the track.
    for x,y,k in [(.19,758,1.2),(.82,704,.82)]:
        tower=rect(-45,0,90,198,3,'#565581',0)+path('M-54 0Q-52 -54 0 -55T54 0Z','#565581',0)
        tower+=path('M-26 -45Q-1 -58 24 -45L40 -43Q15 -71 -26 -45Z','#BC9DC7',0)
        tower+=at(rect(-13,-79,26,66,4,'#565581',0)+rect(-18,-87,36,13,4,'#F7C392',0),0,0,1,36)
        tower+=rect(-54,-3,108,9,4,'#C7ACD1',0)
        for kx in [-30,-6,18]:tower+=rect(kx,17,12,28,6,'#FFD590',0)
        d+=at(tower,w*x,y,k)
    base=862
    d+=rect(0,base,w,9,2,'#444A7E',0)
    for x in range(0,w,106):
        d+=rect(x,base,95,173,42,'#444A7E',0)+rect(x+9,base+18,77,155,37,'#8586AF',0)
    for j in range(4):
        x=w*.70-117*j
        d+=rect(x,804,108,55,10,'#3D4776',0)
        d+=rect(x,802,108,10,5,'#B1A7C9',0)
        for k in range(4):d+=rect(x+9+24*k,818,16,18,4,'#FFD590',0)
        for k in [22,86]:d+=dot(x+k,857,7,'#555F8C')
    d+=rect(w*.70+70,781,20,24,3,'#3D4776',0)
    for j in range(4):d+=dot(w*.70+76-j*17,770-j*11,6+j*2,'#C4BAD5')
    render(d,w,1000,w*2).save(media/('tour-underlay'+('-wide' if w>1000 else '')+'.png'))
if __name__=='__main__':
    liner(1000);liner(1525)

