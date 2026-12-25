"""CPU proofs of UIKit states. Run geometry.py first for Swift layout snapshots."""
import json, math
from pathlib import Path
import cv2 as cv
import numpy as np
from PIL import Image, ImageFilter, ImageDraw, ImageFont, ImageOps
from functools import lru_cache
root=Path(__file__).resolve().parents[2]
media=root/'Media'
out=root.parent/'Twilight-Review'
frames=json.loads((root/'build/frames.json').read_text())
read=lambda file:json.loads((media/(file+'.json')).read_text())
pages=read('paper-lines')
boxes=read('tour-placements')
hands=read('cuts')['deals'][7][0]
atlas=Image.open(media/'tour-cast.png')
subjects=read('subjects')
navy='#2b2b4f'
mint='#75edb2'
cream='#fffdf4'
L=Image.Resampling.LANCZOS
S=3
def pt(*args):return tuple(round(a*S) for a in args)
def canvas(w,h,color=None):return Image.new('RGBA',pt(w,h),color)
def letter(im,x,y,msg,size,c=navy,stroke=0,edge=cream):
    ImageDraw.Draw(im).text(pt(x,y),msg,font=ImageFont.truetype('C:/Windows/Fonts/ARLRDBD.TTF',round(size*S)),anchor='mm',fill=c,stroke_width=round(stroke*S),stroke_fill=edge)
def box(im,x,y,w,h,r,c,edge=None,l=1):
    ImageDraw.Draw(im).rounded_rectangle(pt(x,y,x+w,y+h),r*S,c,edge,round(l*S))
def paste(im,a,x,y,shadow=0):
    if shadow:
        sh=Image.new('L',im.size)
        sh.paste(a.getchannel('A'),pt(x+.27*shadow,y+shadow))
        im.paste('#49211c',(0,0,*im.size),sh.filter(ImageFilter.GaussianBlur(shadow*S*.88)).point(lambda a:a*.47))
    im.alpha_composite(a,pt(x,y))
def desk(w,h):
    wood=ImageOps.fit(ImageOps.mirror(Image.open(media/'maple.jpg')),pt(w,h),L)
    return Image.blend(wood,Image.new('RGB',wood.size,'#8c301f'),.41).convert('RGBA')
@lru_cache(None)
def art(i):
    if 124<=i<160:
        x,y=(i-124)%6*320,(i-124)//6*320
        return atlas.crop((x,y,x+320,y+320))
    ref=subjects[i];n=ref['side'];x,y=ref['x'],ref['y']
    name='garden parlor tide voyage meadow matinee afterparty nightline moonbay midway sideshow snackbar'.split()[ref['atlas']]
    a=np.array(Image.open(media/(name+'.png')).convert('RGBA').crop((x,y,x+n,y+n)))
    _,labels=cv.connectedComponents((a[:,:,3]>=48).astype('uint8'))
    a[labels!=labels.flat[ref['seed']]]=0
    return Image.fromarray(a)
def save(im,name):
    im.convert('RGB').save(out/(name+'.png'))
    im.thumbnail((680,710),L);im.save(root/'build'/(name+'.png'))
def sheet(index,placed,scale):
    data=frames[str(index)];u=data['unitX'];v=data['unitY'];pad=data['pad']
    w,h=data['width'],data['height']
    R=scale*S
    def coord(x,y):return (round((pad+x*u)*R),round((pad+y*v)*R))
    paper=Image.new('RGBA',(round(w*R),round(h*R)),'#f6f3ff')
    step=120*u*R
    tile=Image.open(media/'tour-paper.png').resize((round(step),round(step)),L)
    for y in range(-1,10):
        for x in range(-1,11):paper.alpha_composite(tile,(round(x*step+pad*R),round(y*step+pad*R)))
    dies={};faces={};holes=np.zeros((paper.height,paper.width),'uint8')
    for key,cell in pages[index].items():
        i=int(key)
        points=np.array(data['dies'][key]).reshape(-1,2)
        dies[i]=poly=np.rint((points*[u,v]+pad)*R).astype('int32')
        left,top,width,height=cv.boundingRect(poly)
        tile=paper.crop((left,top,left+width,top+height))
        x,y,d,b=boxes[str(index)][key]
        a=art(cell['art']).resize((round(d*u*R),round(b*v*R)),L)
        x,y=coord(x-d/2,y-b/2)
        tile.alpha_composite(a,(x-left,y-top))
        mask=cv.fillPoly(np.zeros((height,width),'uint8'),[poly-[left,top]],255,lineType=cv.LINE_AA)
        tile.putalpha(Image.fromarray(mask))
        faces[i]=tile
        if i not in placed:cv.fillPoly(holes,[poly],255)
    shade=Image.fromarray(holes)
    backing=Image.open(media/('tour-underlay-wide.png' if index==17 else 'tour-underlay.png')).convert('RGB').resize(paper.size,L)
    shadow=ImageOps.invert(shade).filter(ImageFilter.GaussianBlur(3*u*R))
    backing.paste('#372236',(0,0,*paper.size),Image.fromarray(np.roll(np.array(shadow),round(3*u*R),axis=0)).point(lambda a:a*.36))
    paper.paste(backing,mask=shade)
    lines=np.zeros_like(holes)
    for i in placed:
        paper.alpha_composite(faces[i],cv.boundingRect(dies[i])[:2])
        cv.polylines(lines,[dies[i]],True,255,round(max(.46,u*.92)*R),cv.LINE_AA)
    paper.paste('#5d5362',(0,0,*paper.size),Image.fromarray(lines))
    d=paper.width*.016
    for i,t in enumerate([.15,.61,.38,.86,.23,.76]):
        xx,yy=((d if i%2==0 else paper.width-d),t*paper.height) if i<4 else (paper.width*t,paper.height-d)
        ImageDraw.Draw(paper).polygon([(xx+math.cos(j*math.pi/4)*d*k,yy+math.sin(j*math.pi/4)*d*k) for j,k in enumerate([.64,.17]*4)],'#d7c9ef')
    bh=round(data['header']*R)
    bar=Image.open(media/'tour-band.png').resize((paper.width,bh),L)
    hole=(paper.width*.086,bh*.37,paper.width*.209,bh*.57)
    draw=ImageDraw.Draw(bar);draw.rounded_rectangle(hole,bh*.1,fill=(0,0,0,0),outline=cream,width=max(1,round(.03*bh)))
    letter(bar,paper.width*.147/S,bh*.77/S,'SUGARWING',.20*bh/S,cream)
    combined=Image.new('RGBA',(paper.width,paper.height+bh))
    combined.alpha_composite(bar);combined.alpha_composite(paper,(0,bh))
    side=round(bh*1.18)
    combined.alpha_composite(art(132).resize((side,side),L).rotate(-6),(paper.width-round(side*1.09),round(bh*.38-side/2)))
    return combined,faces
def control(a,x,y,kind):
    tile=canvas(44,44)
    box(tile,0,0,44,44,22 if kind=='bulb' else 14,cream,'white',2)
    d=ImageDraw.Draw(tile)
    if kind=='bulb':
        d.ellipse(pt(14,10,30,27),navy);box(tile,18,23,8,6,2,navy)
        box(tile,18,30,8,2,1,navy)
    elif kind=='back':
        d.line(pt(21,13,12,22,21,31),navy,3*S);d.line(pt(12,22,32,22),navy,3*S)
    else:
        for yy in (16,22,28):d.line(pt(12,yy,32,yy),navy,2*S)
    paste(a,tile,x-22,y-22,2)
def board(i,state,overview=False):
    wide=i==17;W,H=(844,390) if wide else (390,844)
    placed=sum(hands[:state*3],[])
    hand=hands[state*3] if state<2 else []
    cfg=frames[str(i)]
    z,ox,oy=cfg['poses'][2 if overview else state]
    card,faces=sheet(i,placed,z)
    a=desk(W,H)
    paste(a,card,-ox,-oy-cfg['header']*z,5)
    if hand:
        x,y=(654.5,0) if wide else (0,H*.81)
        plank=desk(W,H).crop(pt(x,y,W,H))
        a.paste(Image.blend(plank,Image.new('RGBA',plank.size,'#271418'),.49),pt(x,y))
        line=Image.new('RGBA',a.size)
        cross=(x+797)/2 if wide else (y+810)/2
        sizes=[faces[k].size[int(wide)]/S for k in hand]
        gap=-min(8*z,min(sizes)*.06)
        length=20*z+sum(sizes)+gap*(len(sizes)-1)
        pos=max(0,((369 if wide else W)-length)/2)+10*z
        for k,extent in zip(hand,sizes):
            t=faces[k]
            left,top=(cross-t.width/(2*S),pos) if wide else (pos,cross-t.height/(2*S))
            paste(line,t,left,top,3);pos+=extent+gap
        a.alpha_composite(line)
        control(a,77 if wide else 30,24 if wide else 71,'back')
        control(a,x-30 if wide else W-30,24 if wide else 71,'bulb')
    save(a,('Wide-' if wide else '')+('Mid-overview' if overview else ['Board-start','Mid-game','Completion'][state]))
if __name__=='__main__':
    for i in (7,17):
        for s in range(3):board(i,s)
        board(i,1,True)


def stdpack(page):
    # Neighbouring wrappers only, a CPU approximation of PackDesign.printPacket.
    title,c,a,b,slot={20:('PEARL REMIX','#15516b','#42b8b2','#ff9560',32),8:('HONEY HOLLOW','#ed8021','#ffc632','#ffee87',68),
        9:('STARLIGHT FAIR','#942542','#f16a41','#ffce49',32),0:('THE INVITATIONS','#c83250','#f7ad9e','#ffd552',0),
        1:('TEA FOR TWO','#166358','#96dabf','#f6bb65',20)}[page]
    im=canvas(200,240,c);dr=ImageDraw.Draw(im,'RGBA')
    for j in range(18):
        angle=math.pi*j/9
        dr.polygon([(300,265)]+[(300+760*math.cos(angle+o),265+760*math.sin(angle+o)) for o in [-.09,.09]],a)
    dr.ellipse((84,70,516,502),outline=cream,width=6)
    dr.ellipse((94,80,506,492),b)
    icon=art(pages[page][str(slot)]['art']).resize((410,410),L)
    im.alpha_composite(icon,(95,55))
    first,last=title.split(' ',1)
    for msg,y,col in [(first,137,cream),(last,169,b)]:
        letter(im,100,y,msg,min(34,240/len(msg)),col,3,navy)
    box(im,0,187,50,26,3,navy);box(im,0,212,84,18,3,mint)
    letter(im,21,199,'M' if page in (8,9) else ('XS' if page==0 else 'S'),21,cream)
    letter(im,40,220,'HARD' if page in (8,9) else ('VERY EASY' if page==0 else 'EASY'),11)
    for x in range(0,600,8):
        for y in (0,691):dr.rectangle((x,y,x+2,y+28),cream)
    return im
def seal(im,x,y,d):
    box(im,x-d/2,y-d/2,d,d,d/2,'#eb3d56','white',1.6)
    letter(im,x,y,'NEW',d*.31,'white')
def grid():
    im=desk(390,844)
    letter(im,57,63,'Sugarwing',20,navy,2.5)
    box(im,28,75,60,60,30,cream)
    ImageDraw.Draw(im).arc(pt(32,79,84,131),-90,170,'#2bcc7b',12)
    paste(im,art(68).resize(pt(42,42),L),37,84)
    box(im,23,129,70,17,5,cream);letter(im,58,137,'Collector',11)
    box(im,119,47,217,102,5,cream)
    letter(im,186,65,'Tasks',20)
    box(im,132,57,14,16,3,cream,navy,2)
    letter(im,198,91,'Finish 2 Packs of Hard',12)
    letter(im,198,106,'difficulty.',12)
    box(im,133,120,130,19,9,'#d4e6e5');box(im,133,120,65,19,9,mint)
    letter(im,198,129,'1/2',12)
    box(im,279,62,42,51,7,'#1eaa78','white',2);letter(im,300,87,'?',38,'#ffef81');letter(im,300,127,'Reward',12)
    control(im,363,72,'menu')
    for j,page in enumerate([20,8,7,9,0,1]):
        w=390*.304*.813;h=w*1.2
        x=195+(j%3-1)*390*.304;y=156+(j//3+.85)*h*1.26
        p=Image.open(media/'tour-wrapper.png') if page==7 else stdpack(page)
        if j>=3:p=ImageOps.grayscale(p).convert('RGBA')
        p=p.resize(pt(w,h),L)
        paste(im,p,x-w/2,y-h/2,4)
        if j<3:seal(im,x+w*.40,y-h*.42,w*.34)
        if j==3:
            tag=canvas(106,32,mint)
            letter(tag,53,9,'Complete 1 more',10);letter(tag,53,21,'task to unlock!',10)
            paste(im,tag.rotate(6,expand=True),x-55,y-20,2)
        if j in (1,2,4,5):
            box(im,x+w*.30,y+h*.28,16,18,3,mint if j>=4 else cream,navy,2)
            if j>=4:ImageDraw.Draw(im).line(pt(x+33,y+41,x+36,y+45,x+43,y+38),navy,6)
    for x in (309,362):box(im,x-22,762,44,44,14,cream)
    paste(im,art(184).resize(pt(38,38),L),290,765)
    dr=ImageDraw.Draw(im)
    dr.polygon([pt(349,783),pt(362,796),pt(375,783)],'#e65067')
    for x in [355,368]:dr.ellipse(pt(x-7,774,x+7,787),'#e65067')
    bg=im.copy()
    save(im,'Grid')
    focus=Image.blend(bg.filter(ImageFilter.GaussianBlur(31)),canvas(390,844,'#fff8ed'),.52)
    w=390*.55;h=w*1.2;left=195-w/2;top=428.5-h/2
    box(focus,left+w*.06,top,.88*w,h*.11,1,navy)
    for j,i in enumerate([132,159]):
        d=w*(.47 if j==0 else .39)
        a=art(i).resize(pt(d,d),L).rotate(13 if j==0 else -14,Image.Resampling.BICUBIC)
        paste(focus,a,left+w*(.34 if j==0 else .68)-d/2,top-d*.345,3)
    p=Image.open(media/'tour-wrapper.png').resize(pt(w,h),L)
    lip=[pt(w*(.09+.82*k/68),h*(.032+.024*math.sin(math.pi*k/68)+.008*math.sin(k*3.7)+.004*math.cos(k*1.3))) for k in range(1,68)]
    ImageDraw.Draw(p).polygon([pt(w*.09,0)]+lip+[pt(w*.91,0)],(0,0,0,0))
    paste(focus,p,left,top,9)
    box(focus,left+w*.80,top+h*.785,w*.15,w*.18,6,cream,navy,4)
    control(focus,37,777,'back')
    box(focus,134,751,122,52,24,mint,'white',3);letter(focus,195,777,'PLAY',28)
    save(focus,'Focus')
if __name__=='__main__':grid()

