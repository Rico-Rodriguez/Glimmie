"""Run phase2_geometry.py first. 3x CPU proofs with the locked camera and real tray order."""
import json, math
from pathlib import Path
import cv2 as cv
import numpy as np
from PIL import Image, ImageFilter, ImageDraw, ImageFont
from functools import lru_cache
root=Path(__file__).resolve().parents[2]
media=root/'Media'
out=root.parent/'Twilight-Review'/'Phase2'
out.mkdir(exist_ok=True)
frames=json.loads((root/'build/phase2.json').read_text())
read=lambda file:json.loads((media/(file+'.json')).read_text())
pages=read('paper-lines')
boxes=read('tour-placements')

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
def stock(name):
    return Image.open(media/(name+'.png')).convert('RGBA')
def save(im,name):
    proof=im if ('liner' in name or 'half' in name) else im.convert('RGB')
    proof.save(out/(name+'.png'))
    im.thumbnail((820,720),L);im.save(root/'build'/(name+'.png'))
def molded(i,key):
    n=subjects[int(key)]['side']
    a=np.fromfile(root/f'build/phase{i}/{key}.face',np.uint8).reshape(n,n,4)
    return Image.fromarray(a[:,:,[2,1,0,3]],'RGBa').convert('RGBA')
def repeat(im,piece,x=0,y=0):
    for j in range(y,im.height,piece.height):
        for i in range(x,im.width,piece.width):im.alpha_composite(piece,(i,j))
def sheet(index,placed,z):
    data=frames[str(index)];u=data['unitX'];v=data['unitY'];pad=data['pad']
    w,h=data['width'],data['height']
    bee=index%10==8
    prefix='honey' if bee else 'tour'
    R=min(z*S,3060/w)
    paper=Image.new('RGBA',(round(w*R),round(h*R)),'#fff9eb' if bee else '#f6f3ff')
    step=round(120*u*R)
    repeat(paper,stock(prefix+'-paper').resize((step,step),L),round(pad*R)-step,round(pad*R)-step)
    dies={};faces={};holes=np.zeros((paper.height,paper.width),'uint8')
    lw=max(1,round(max(.46,u*.92)*R))
    for key,cell in pages[index].items():
        i=int(key)
        assert len(cell['die'])==1
        points=np.array(data['dies'][key]).reshape(-1,2)
        dies[i]=poly=np.rint((points*[u,v]+pad)*R).astype('int32')
        left,top,width,height=cv.boundingRect(poly)
        tile=paper.crop((left,top,left+width,top+height))
        if bee:
            x,y,d=cell['box'];b=d;a=molded(index,key)
        else:
            x,y,d,b=boxes[str(index)][key];a=art(cell['art'])
        a=a.resize((round(d*u*R),round(b*v*R)),L)
        tile.alpha_composite(a,(round((pad+(x-d/2)*u)*R)-left,round((pad+(y-b/2)*v)*R)-top))
        local=poly-[left,top]
        mask=cv.fillPoly(np.zeros((height,width),'uint8'),[local],255,lineType=cv.LINE_AA)
        rim=cv.polylines(np.zeros_like(mask),[local],True,255,lw,cv.LINE_AA)
        tile.paste('#5d5362',(0,0,width,height),Image.fromarray(rim))
        tile.putalpha(Image.fromarray(mask))
        faces[i]=tile
        if i not in placed:cv.fillPoly(holes,[poly],255)
    if holes.any():
        for contour in cv.findContours(holes,cv.RETR_LIST,cv.CHAIN_APPROX_SIMPLE)[0]:
            if cv.contourArea(contour)<max(4,2*(u*R)**2):cv.fillPoly(holes,[contour],255)
        backing=stock(prefix+'-underlay'+('-wide' if index>=10 else '')).resize(paper.size,L)
        if bee:
            for x,y,k in [(.31,408,1.3),(.17,450,.86),(.81,429,1.16)]:
                r=round(70*k*paper.height/640)
                backing.alpha_composite(stock('honey-sails').resize((2*r,2*r),L),(round(paper.width*x)-r,round((y-77*k)*paper.height/640)-r))
        shadow=cv.GaussianBlur(255-holes,(0,0),3*u*R)
        backing.paste('#372236',(0,0,*paper.size),Image.fromarray(np.roll(shadow,round(3*u*R),axis=0)).point(lambda a:a*.36))
        paper.paste(backing,mask=Image.fromarray(holes))
    for i in placed:paper.alpha_composite(faces[i],cv.boundingRect(dies[i])[:2])
    if not bee:
        d=paper.width*.016
        for i,t in enumerate([.15,.61,.38,.86,.23,.76]):
            xx,yy=((d if i%2==0 else paper.width-d),t*paper.height) if i<4 else (paper.width*t,paper.height-d)
            ImageDraw.Draw(paper).polygon([(xx+math.cos(j*math.pi/4)*d*k,yy+math.sin(j*math.pi/4)*d*k) for j,k in enumerate([.64,.17]*4)],'#d7c9ef')
    bh=round(data['header']*R)
    bar=stock(prefix+'-band').resize((paper.width,bh),L)
    hole=(paper.width*.086,bh*.37,paper.width*.209,bh*.57)
    draw=ImageDraw.Draw(bar);draw.rounded_rectangle(hole,bh*.1,fill=(0,0,0,0),outline=cream,width=max(1,round(.03*bh)))
    letter(bar,paper.width*.147/S,bh*.77/S,'SUGARWING',.20*bh/S,navy if bee else cream)
    margin=round(.25*bh)
    combined=Image.new('RGBA',(paper.width,paper.height+bh+margin))
    combined.alpha_composite(bar,(0,margin));combined.alpha_composite(paper,(0,margin+bh))
    side=round(bh*1.18)
    combined.alpha_composite(art(68 if bee else 132).resize((side,side),L).rotate(-6),(paper.width-round(side*1.09),margin+round(bh*.38-side/2)))
    return combined,faces,z*S/R,(bh+margin)*z/R
def controls(im,cfg,prefix,n,total):
    x,y,w,_=cfg['viewport']
    bee=prefix=='honey'
    enamel,edge,porcelain=('#27645b','#ffac34','#fff7da') if bee else ('#433878','#ffcd72','#fff4d9')
    canopy=canvas(x+w,y)
    repeat(canopy,stock(prefix+'-canopy'),0,canopy.height-330)
    im.alpha_composite(canopy)
    for cx,bulb in [(x+30,False),(x+w-30,True)]:
        tile=canvas(44,44)
        box(tile,0,0,44,44,22 if bulb else 14,porcelain,edge,2)
        d=ImageDraw.Draw(tile)
        if bulb:
            d.ellipse(pt(14,10,30,26),enamel);box(tile,18,23,8,6,2,enamel)
            box(tile,18,30,8,2,1,enamel)
        else:
            d.line(pt(21,13,12,22,21,31),enamel,3*S);d.line(pt(12,22,32,22),enamel,3*S)
        paste(im,tile,cx-22,y-47,2)
    width=min(272,w-122);span=width-97
    bar=canvas(width,34)
    box(bar,0,0,width,34,17,enamel,edge,2)
    letter(bar,width-29.5,17,f'{n}/{total}',14,porcelain)
    box(bar,21,16,span,2,1,edge)
    for i in range(7):
        icon=stock(prefix+'-stop').resize(pt(13,13),L)
        if i*total>n*6:icon.putalpha(icon.getchannel('A').point(lambda a:a*.44))
        bar.alpha_composite(icon,pt(14.5+span*i/6,10.5))
    bar.alpha_composite(stock(prefix+'-runner').resize(pt(39,31.2),L),pt(1.5+span*n/total,1.4))
    paste(im,bar,x+(w-width)/2,y-42,2)
def board(i,state):
    wide=i>10;bee=i%10==8;W,H=(844,390) if wide else (390,844)
    prefix='honey' if bee else 'tour'
    hands=read('bonus')['deals'][0][0] if bee else read('cuts')['deals'][7][7]
    placed=sum(hands[:state*3],[])
    hand=hands[state*3] if state<2 else []
    if hand:
        lead={7:[42,43],17:[47,44],8:[74,86],18:[70,90]}[i][state]
        hand.remove(lead);hand.insert(0,lead)
    cfg=frames[str(i)]
    z,ox,oy=cfg['poses'][str(hand[0] if hand else -1)]
    if state<2:
        sample,_,_,_=sheet(i,placed,1.7)
        save(sample,prefix+'-'+('liner' if state==0 else 'half')+('-wide' if wide else ''))
    card,faces,ratio,above=sheet(i,placed,z)
    a=stock(prefix+'-table'+('-wide' if wide else ''))
    size=.17*390
    a.alpha_composite(stock(prefix+'-runner').resize(pt(size,.8*size),L),pt(W*(.87 if wide else .55)-size/2,H*.886-.4*size if bee else H*.923-.77*size))
    if state==2:save(a.copy(),prefix+'-table'+('-wide' if wide else ''))
    # Crop at the stage before enlarging. The landscape completion still uses the left viewport.
    panel=canvas(cfg['plank'][0] if wide else W,H if wide else cfg['plank'][1])
    left,top=pt(-ox,-oy-above)
    panel.alpha_composite(card,(left,top)) if abs(ratio-1)<1e-5 else panel.alpha_composite(card.transform(panel.size,Image.Transform.AFFINE,(1/ratio,0,-left/ratio,0,1/ratio,-top/ratio),Image.Resampling.BICUBIC))
    paste(a,panel,0,0,5)
    if hand:
        controls(a,cfg,prefix,len(placed),len(pages[i]))
        x,y,w,h=cfg['plank']
        plank=canvas(h,w) if wide else canvas(w,h)
        repeat(plank,stock(prefix+'-fabric'))
        seam=canvas(plank.width/S,20);repeat(seam,stock(prefix+'-trim'));plank.alpha_composite(seam)
        a.alpha_composite(plank.transpose(Image.Transpose.ROTATE_90) if wide else plank,pt(x,y))
        x,y,w,h=cfg['tray']
        sizes=[faces[k].size[int(wide)]*ratio/S for k in hand]
        gap=-min(8*z,min(sizes)*.06)
        length=20*z+sum(sizes)+gap*(len(sizes)-1)
        pos=max(0,((h if wide else w)-length)/2)+10*z
        for k,extent in zip(hand,sizes):
            t=faces[k]
            t=t.resize(tuple(round(q*ratio) for q in t.size),L)
            left,top=(x+w/2-t.width/(2*S),y+pos) if wide else (x+pos,y+h/2-t.height/(2*S))
            paste(a,t,left,top,4);pos+=extent+gap
    save(a,prefix+'-'+['start','mid','completion'][state]+('-wide' if wide else ''))
if __name__=='__main__':
    for name in ['tour-wrapper','honey-wrapper']:
        save(stock(name),name)
    for i in (7,8,17,18):
        for state in (0,1,2):board(i,state)
