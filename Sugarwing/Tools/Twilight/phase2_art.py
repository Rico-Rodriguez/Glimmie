"""Vector masters for the two play tables. Only writes themed PNGs."""
from printshop import (path,e,dot,rect,g,at,star,moon,ink,gold,milk,sky,peach,pink,
                       mint,sun,word,glyphs,render,media,root)
from PIL import Image,ImageDraw,ImageFont
import math,json
import numpy as np, cv2
sea='#256963'; sage='#61B579'; leaf='#A8D961'; honey='#FFB51F'
syrup='#AB4925'; shell='#FFF5CD'; cherry='#EF5864'; night='#24224E'; violet='#514499'
def solid(d,c):return path(d,c,0)
def line(d,c,w):return path(d,'none',w,c)
def box(x,y,w,h,c,r=0):return rect(x,y,w,h,r,c,0)
def write(name,d,w,h,n):
    a=render(d,w,h,n)
    if a.getchannel('A').getextrema()==(255,255):a=a.convert('RGB')
    a.save(media/(name+'.png'))
def petals(x,y,r,col=milk,mid=honey,rot=0):
    return at(''.join(at(dot(0,-6,3.4,col,4.5),0,0,1,i*45) for i in range(8))+dot(0,0,4.3,mid)+dot(-1,-1,1.4,sun),x,y,r/10,rot)
def sprig(x,y,k,a,c=sea,hi=sage):
    return at(solid('M0 0 Q-19 -9 -8 -33 Q12 -21 0 0Z',c)+line('M0 0L-6 -23',hi,1.4),x,y,k,a)
def bouquet(x,y,k,angle=0):
    d=''.join(sprig(0,0,r,a,col,hi) for a,r,col,hi in [
        (-69,1.8,sea,sage),(-26,1.65,sea,sage),(48,1.8,sea,sage),(89,1.4,sea,sage),
        (-47,1.38,leaf,sage),(11,1.55,sage,leaf),(66,1.04,leaf,sage)])
    d+=petals(-18,-14,10,cherry,sun)+petals(15,-25,12,shell,honey,14)+petals(2,-4,17,'#FFFFEB',honey)+petals(25,-8,7,gold,syrup)
    return at(d,x,y,k,angle)
def comb(x,y,r,c,l=1.5):
    return at(line('M0 -10L8.66 -5V5L0 10L-8.66 5V-5Z',c,l),x,y,r/10)
def drizzle(w,k=1):
    d=box(0,0,w,10,'#E78922')
    for x in range(-10,int(w)+35,40):
        d+=at(solid('M0 5H40V14Q40 21 33 21C25 21 32 32 22 32S18 15 11 15Q0 15 0 9Z','#DE7325')+
          solid('M0 3H40V11Q40 18 33 18C25 18 32 29 22 29S18 12 11 12Q0 12 0 6Z',honey)+
          line('M19 20V23Q19 26 22 26M29 14H34',sun,2.3),x,0,1)
    return g(d,f'scale(1 {k})')
def hive(x,y,k):
    d=path('M-7 -27Q-9 -45 4 -45T8 -27', 'none',3,syrup)
    for i,width in enumerate([18,24,28,31,33]):
        d+=rect(-width,-32+11*i,width*2,15,8,[gold,honey][i%2],2).replace(ink,syrup)
        d+=line(f'M{-width+6} {-26+11*i}h6',sun,2.4)
    d+=e(0,11,10,syrup,13,2,shell)+dot(1,14,7,'#5E3431',9)
    return at(d,x,y,k)
def fir(x,y,k,col,hi=None):
    d=solid('M0 -48L-10 -27H-6L-15 -13H-10L-20 0Q-10 4 20 0L10 -13H15L6 -27H10Z',col)
    if hi:d+=solid('M0 -48L-10 -27L0 -31L-15 -13L-4 -16L-20 0L0 -6Z',hi)
    return at(d,x,y,k)
def cloud(x,y,k,col):
    return at(solid('M-46 0Q-47 -9 -30 -9Q-27 -21 -15 -18C-5 -40 21 -34 23 -14Q40 -18 41 -7Q56 -7 55 0Z',col)+box(-59,4,32,3,col,2)+box(23,6,14,2,col,1),x,y,k)
def comet(x,y,k):
    return at(solid('M0 0Q30 -27 94 -31Q45 -26 1 3Z',peach)+solid('M0 2Q38 -19 69 -18Q32 -15 0 4Z',pink)+star(0,0,9,sun,4,0),x,y,k)
def lights(x,y,k):
    d=line('M-12 0H12M0 0v15',night,2)+box(-9,15,18,23,'#FF9455',6)
    d+=box(-6,16,12,18,sun,4)+star(0,25,6,'#FFFFEB',4,0)
    d+=solid('M-13 17Q-9 8 0 9T13 17Z',night)+box(-10,36,20,4,night,2)+dot(0,42,2,gold)
    return at(d,x,y,k)
def stars(w,h,n):
    d=''
    for i in range(n):
        x=(19+i*107+i*i*13)%(w+1);y=(31+i*41+i*i*3)%(h+1)
        d+=star(x,y,2.6+i%5,[peach,sun,sky,milk][i%4],4,0) if i%4==0 or i%7==0 else dot(x,y,.62+i%4*.32,['#8179CC','#F6BCEF',sky][i%3])
    return d
def engine():
    d=rect(6,10,35,31,5,'#F66D75',3)+rect(2,6,42,8,4,mint,3)
    d+=rect(12,18,16,14,4,sun,2.3)+dot(20,24,3,milk)
    d+=rect(47,11,10,16,2,violet,3)+rect(44,9,16,6,2,gold,2.6)
    d+=rect(33,21,31,22,8,'#43BFB9',3)+e(61,32,6,gold,10,2.5)+star(44,31,7,sun,5,1.1)
    d+=rect(5,40,61,6,2,peach,3)
    for x in (17,34,53):d+=e(x,46,7,violet,w=3)+dot(x,46,3,gold)
    return d
def worker():
    d=path('M14 35L2 32L14 26',ink)+e(24,16,14,'#A2EAEE',10,3)+e(39,12,11,milk,10,3)
    d+=e(30,33,21,honey,15,3)+line('M22 21Q14 34 23 45M33 21Q27 33 34 45',ink,6)
    d+=line('M46 21L42 10M53 21L59 12',ink,2.5)+dot(42,10,3,ink)+dot(59,12,3,ink)
    return d+e(50,32,16,gold,15,3)+dot(54,28,2.5,ink,3.3)+dot(47,34,4,'#FF896A',2.5)+path('M54 35Q56 40 60 35')
def desk(w,h,bee,tablet=False):
    wide=w>h
    if bee:
        d=box(0,0,w,h,'#FFCF5D')
        for i in range(-3,13):
            d+=at(solid(f'M0 0L-52 {-h}H52Z','#FFDC77'),w*.64,h*.77,1,i*19)
        for j in range(3):
            d+=cloud(w*(.16+j*.37),h*(.21-j%2*.08),.8+j*.19,shell)
        for i,c in enumerate(['#C6DF6A','#79BF72','#389975',sea]):
            y=h*(.53+.078*i)
            d+=solid(f'M0 {y}q{w*.18} {-100+i*15} {w*.42} 0t{w*.58} -38V{h}H0Z',c)
        d+=line(f'M{w*.83} 0V92',syrup,3)+hive(w*.83,115,1.05)
        for i in range(9):
            x=w*i/8
            d+=bouquet(x,h*.8+math.sin(i*4)*21,1.5+.2*(i%4),-25+i*17%54)
        y=h*.83
        d+=box(0,y,w,h-y,'#D35A47')+box(0,y,w,3,shell)
        for i in range(0,int(w)+1,22):d+=box(i,y+3,11,h-y,'#E67351')
        for j in range(0,int(h-y),22):
            d+=box(0,y+3+j,w,11,'#E67351')
            for i in range(0,int(w)+1,22):d+=box(i,y+3+j,11,11,'#FC9663')
        d+=drizzle(w,1.45)
        for x,y,k,a in [(0,4,2.3,130),(w,0,2.4,215),(0,h,2.5,40),(w,h,2.1,-26),(w*.27,0,1.27,180),(w*.75,h,1.3,5)]:
            d+=bouquet(x,y,k,a)
    else:
        d=box(0,0,w,h,'#292558')+stars(w,int(h*.75),int(w*h/1400))
        d+=moon(.22*w,.149*h,33,sun).replace(ink,gold)+star(.256*w,.135*h,8,gold,4,0)+comet(w*.59,h*.17,1.32)
        for i,c in enumerate(['#514698','#8261B2','#CA78A3','#FFAB86']):
            y=h*(.48+i*.056)
            d+=solid(f'M0 {y}q{w*.18} -56 {w*.5} 0t{w*.5} -11V{h}H0Z',c)
        for i in range(19):
            d+=fir(i*w/18,h*.83,1.7+(i*7%5)*.45,'#314277','#425599')
        d+=box(0,h*.82,w,h*.19,'#314277')
        for i in range(13):
            x=i*w/12
            d+=fir(x,h*.91,1.2+(i*11%7)*.27,night,'#235373')
        y=h*.923
        d+=box(0,y,w,h-y,night)+box(0,y,w,2.6,gold)
        for x in range(-20,w,52):
            d+=box(x,y+10,44,88,'#6E589E',22)+box(x+3,y+14,38,81,'#39346B',19)+dot(x-4,y+8,1.4,peach)
        for x in (23,w-25):
            d+=line(f'M{x} 0V45',gold,1.5)+lights(x,40,1.3)
        d+=line(f'M0 8H{w}',gold,2)
    write(('honey' if bee else 'tour')+'-table'+('-pad' if tablet else '')+('-wide' if wide else ''),d,w,h,(2 if tablet else 3)*w)

def trim(bee):
    prefix='honey' if bee else 'tour'
    d=box(0,0,480,110,'#FFE098' if bee else '#2A2759')
    if bee:
        for i in range(15):
            for j in range(4):d+=comb(i*34+(j%2)*17,12+30*j,17,'#FFC454',1.25)
        d+=drizzle(480)
        for x in (0,480,215):
            d+=bouquet(x,0,1.18,180)
        d+=bouquet(88,110,.83,15)+bouquet(403,110,.74,-5)
        d+=box(0,106,480,4,syrup)+box(0,105,480,2,shell)
    else:
        d+=stars(480,100,69)+comet(266,45,.94)
        d+=moon(70,34,19,gold).replace(ink,peach)+star(78,28,6,milk,4,0)
        for x,y in [(22,18),(437,10),(370,-7),(126,-4)]:
            d+=line(f'M{x} 0V{y+10}',peach,1)+lights(x,y,.84)
        for i in range(26):d+=fir(20*i,109,.45+i*7%5*.1,'#3F397F')
        d+=box(0,106,480,4,night)+box(0,105,480,2,gold)
    write(prefix+'-canopy',d,480,110,1440)
    if bee:
        d=box(0,0,120,120,'#C75C38')
        for i in range(0,120,30):
            d+=box(i,0,15,120,'#D2693D')+box(0,i,120,15,'#D2693D')
            for j in range(0,120,30):d+=box(i,j,15,15,'#DF7A46')
        for x,y in [(18,17),(78,77)]:d+=petals(x,y,7,'#F28F56','#C75C38')
        rim=box(0,0,120,7,syrup)+box(0,1,120,2,shell)+g(drizzle(120,.45),'translate(0 4)')
    else:
        d=box(0,0,120,120,night)
        for x,y in [(18,28),(72,93)]:
            d+=at(line('M-20 6L0 0L25 10L29 -11','#494375',1)+''.join(star(a,b,r,'#585387',4,0) for a,b,r in [(-20,6,3),(0,0,5),(25,10,4),(29,-11,3)]),x,y)
        d+=moon(81,34,11,'#494375').replace(ink,'#494375')+star(24,85,6,'#494375',4,0)
        rim=box(0,0,120,12,night)+box(0,1,120,1.7,peach)+box(0,7,120,1.3,'#B48280')
        for x in (10,40,70,100):rim+=star(x,7,5,gold,4,0)
    write(prefix+'-fabric',d,120,120,360)
    write(prefix+'-trim',rim,120,20,360)
    write(prefix+'-runner',worker() if bee else engine(),70,56,280)
    write(prefix+'-stop',petals(12,12,11,shell,honey) if bee else star(12,12,11,sun,4,0),24,24,96)
def orchard(w):
    # Soft silkscreen print. Keep the unfilled seats free of matching symbols.
    d=box(0,0,w,640,'#EABB75')
    for x in range(0,w+36,54):
        for y in range(0,385,94):
            for dx,dy in ((0,0),(27,47)):d+=comb(x+dx,y+dy,31,'#EFC783',.48)
    d+=dot(w*.68,165,85,'#F2CB83')+dot(w*.68,165,67,'#F8D994')
    for x,y,k in [(.12,115,.84),(.28,203,.65),(.61,205,1.16),(.8,118,.73),(.93,262,1.24)]:d+=cloud(w*x,y,k,'#FBE1A7')
    for j in range(2):
        p='M-15 0C45 -65 110 5 75 18S21 -51 114 -61S229 12 306 -34'
        d+=at(line(p,'#C98B50',2.4).replace('<path','<path stroke-dasharray="4 8"'),w*(.09+j*.55),304-j*15,1,-17+j*36)
    for i,c in enumerate(['#D8AE5B','#BBAB61','#95A268']):
        y=370+44*i
        d+=solid(f'M0 {y}q{w*.21} {-160+i*85} {w*.46} 0T{w} {y-32}V640H0Z',c)
    for i in range(28):
        x=w*i/27
        y=430+math.cos(i*.71)*29
        d+=box(x-3,y-63,6,63,'#948353')+dot(x,y-60,16+i%3*5,'#A29B56',30+i%3*6)
    d+=solid(f'M0 438Q{w*.3} 401 {w*.55} 460T{w} 432V640H0Z','#94A469')
    for x,y,k in [(.31,408,1.3),(.17,450,.86),(.81,429,1.16)]:
        d+=dot(w*x,y+55*k,106*k,'#94A469',65*k)
        tower=solid('M-29 4L-22 -82H22L29 4Z','#FFE4A5')+solid('M-33 -75Q0 -132 33 -75Z','#C06946')
        tower+=box(-9,-28,18,33,'#AA7045',9)+dot(0,-53,8,'#C88754')
        tower+=solid('M-47 7Q-42 -4 -33 -4L-28 0H25Q38 -14 51 7Z','#8E9958')
        for xx in (-28,24,35):tower+=petals(xx,-2,5,'#FBE7AB','#D78B4D')
        d+=at(tower,w*x,y,k)
    sails=dot(0,0,7,'#BB6745')
    for i in range(4):
        sails+=at(solid('M-2 0L-2 -63H12V-27L2 -18V0Z','#FFF0BE')+line('M-2 0V-65','#B07647',3),0,0,1,29+i*90)
    write('honey-sails',at(sails+dot(0,0,7,'#BB6745'),70,70),140,140,560)
    d+=solid(f'M0 469Q{w*.22} 398 {w*.49} 491T{w} 472V640H0Z','#B6B96B')
    d+=solid(f'M0 536Q{w*.26} 583 {w*.52} 511T{w} 540V640H0Z','#7D9E69')
    for i in range(82):
        x=(i*93+47+13*i*i)%w;y=516+(i*71+9*i*i)%125
        d+=sprig(x,y,.42+i%5*.11,(i%8-4)*17,'#638861','#97AA62')
        if i%2:d+=petals(x,y-19,7+i%6,['#F4D478','#FCD6A0','#F7E4B2'][i%3],'#CD894D')
    write('honey-underlay'+('-wide' if w>640 else ''),d,w,640,w*3)
def beePaper():
    c='#EDD4AA';b='#EED6B3'
    d=comb(15,15,7,c,2)+comb(21,26,5,c,2.5)+comb(27,15,6,c,2.3)
    d+=petals(58,19,7,b,'#FFF9EB')+sprig(104,26,.54,43,c,shell)
    d+=at(line('M-9 0Q-6 -7 0 -4Q10 -5 9 1T0 6Q-7 6 -9 0ZM-5 -3V4M-1 -3V5M-4 -4Q-11 -12 -4 -11T0 -4Q5 -12 7 -9Q10 -6 3 -4',c,1.6),31,60,.95,-23)
    d+=comb(78,54,7,c,2)+comb(89,54,5.6,c,2)+petals(103,95,8,c,'#FFF9EB',15)
    d+=at(line('M0 -8C-15 10 12 10 0 -8ZM-2 0V2',c,1.6),17,94,1,20)
    d+=at(line('M-8 7H8L6 -3H-6ZM-4 -3C-4 -11 4 -11 4 -3M-7 0H7M-7 4H7',b,1.55),57,91,1,-16)
    write('honey-paper',d,120,120,480)
def label(text,x,y,w,c):
    return word(text,x,y,w,c).replace(ink,'#59302C').replace('#704579','#AB4B2B')
def stationery():
    glyphs.update({'N':(34,'M0 44V0L34 44V0'),'E':(27,'M27 0H0V44H27M1 21H22'),'Y':(34,'M0 0L17 23L34 0M17 23V44')})
    d=box(0,0,1000,87,'#FFCE46')+drizzle(1000,.79)
    d+=bouquet(23,86,1.5,17)+bouquet(251,85,1.08,8)+bouquet(835,83,1.13,-19)+bouquet(1000,85,1.3,-11)
    d+=label('HONEY',393,42,211,shell)+label('HOLLOW',638,42,254,'#FFE355')
    write('honey-band',d,1000,87,3000)
    d=box(0,0,600,720,'#F68A24')
    for i in range(24):
        d+=at(solid('M0 0L-34 -510H34Z','#FFAC27'),300,276,1,i*15)
    d+=dot(300,288,197,milk)+dot(300,288,189,'#FFDB62')
    for j in range(4):
        for k in range(8):d+=comb(19+k*81+j%2*40,34+j*70,43,'#FFBB39',.78)
    for j in range(10):
        d+=dot(j*72,458+87*math.sin(j*.39),141,sea)
    d+=box(0,485,600,235,sea)
    for x,y,k,a in [(6,372,3,57),(594,385,3,-57),(85,503,3,32),(532,498,3,-26),(402,701,2,-19),(584,686,2,-24),(15,96,2.24,142),(568,78,2,205)]:d+=bouquet(x,y,k,a)
    d+=drizzle(600,2.4)
    for y in (0,691):d+=box(0,y,600,29,syrup)+''.join(box(x,y,3,29,honey) for x in range(0,600,8))
    base=render(d,600,720,1200)
    s=json.loads((media/'subjects.json').read_text())[68]
    x,y,n=s['x'],s['y'],s['side']
    a=np.array(Image.open(media/'meadow.png').crop((x,y,x+n,y+n)).convert('RGBA'))
    _,labels=cv2.connectedComponents((a[:,:,3]>=48).astype('uint8'))
    a[labels!=labels.flat[s['seed']]]=0
    queen=Image.fromarray(a);queen=queen.crop(queen.getbbox())
    queen=queen.resize((round(694*queen.width/queen.height),694),Image.Resampling.LANCZOS)
    base.alpha_composite(queen,((1200-queen.width)//2,198))
    d=g(label('HONEY',296,440,430,shell)+label('HOLLOW',332,547,454,'#FFE355'),'rotate(-6 300 484)')
    d+=solid('M0 561H89L112 600L89 638H0Z',leaf)+solid('M0 561H78L101 600L78 638H0Z',ink)+solid('M0 636H148L170 663L148 690H0Z',gold)
    base.alpha_composite(render(d,600,720,1200))
    for msg,x,y,sz,c in [('M',44,597,60,milk),('HARD',76,661,40,ink)]:
        ImageDraw.Draw(base).text((2*x,2*y),msg,font=ImageFont.truetype('C:/Windows/Fonts/seguibl.ttf',sz*2),anchor='mm',fill=c)
    base.convert('RGB').save(media/'honey-wrapper.png')
if __name__=='__main__':
    for bee in [False,True]:
        for wh in [(390,844),(844,390)]:desk(*wh,bee)
        for wh in [(600,800),(800,600)]:desk(*wh,bee,True)
        trim(bee)
    for w in [640,976]:orchard(w)
    beePaper();stationery()
    from printshop import liner
    liner(1000);liner(1525)
