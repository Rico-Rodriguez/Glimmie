"""Run after phase2_geometry.py. Check the unclipped Swift ink against each original die."""
import json,cv2,shapely as sh,numpy as np
from itertools import combinations
from pathlib import Path
from hashlib import md5
root=Path(__file__).resolve().parents[2]
media=root/'Media'
def read(name,expected):
    data=(media/(name+'.json')).read_bytes()
    assert md5(data).hexdigest()==expected
    return json.loads(data)
pages=read('paper-lines','4ea745392667bce993a297f87dc1d582')
outlines=read('sheet-outlines','fba99ac63296bdd2a59c41960f4faf4f')
def raster(p,R):
    # Pixel-centre scan conversion with half-open intervals and even-odd winding.
    q=np.array(p.exterior.coords)*R-.5
    a,b=q[:-1],q[1:]
    left=np.minimum(a[:,1],b[:,1]);right=np.maximum(a[:,1],b[:,1])
    y=np.arange(np.ceil(left.min()),np.ceil(right.max()),dtype=int)
    iy,k=np.where((left<=y[:,None])&(y[:,None]<right))
    x=a[k,0]+(y[iy]-a[k,1])*(b[k,0]-a[k,0])/(b[k,1]-a[k,1])
    x=np.ceil(x).astype(int)
    xmin,xmax=x.min(),x.max()
    mask=np.zeros((len(y),xmax-xmin+1),np.uint8)
    np.bitwise_xor.at(mask,(iy,x-xmin),1)
    mask=np.bitwise_xor.accumulate(mask,axis=1)
    assert not mask[:,-1].any()
    return np.s_[y.min():y.max()+1,xmin:xmax],mask[:,:-1].astype(bool)
def draw(face,box,R):
    x,y,d=box
    p=np.array([x,y])-d/2
    start=np.floor(p*R).astype(int)
    end=np.ceil((p+d)*R).astype(int)
    uv=np.stack(np.meshgrid(*[np.arange(a,b) for a,b in zip(start,end)]),-1)
    uv=(((uv+.5)/R-p)*(len(face)/d)-.5).astype('f')
    return tuple(slice(a,b) for a,b in zip(start[::-1],end[::-1])),cv2.remap(face,uv,None,cv2.INTER_LINEAR)

for i in (8,18):
    cells=pages[i]
    field=sh.Polygon(np.array(outlines[str(i)]['points']).reshape(-1,2))
    polys={int(k):sh.Polygon(np.array(c['die'][0]).reshape(-1,2)) for k,c in cells.items()}
    assert set(polys)==set(range(68,92))
    for k,p in polys.items():
        c=cells[str(k)]
        assert len(c['die'])==1 and p.is_valid and field.covers(p)
        assert p.contains(sh.Point(c['box'][:2])) and c['art']==k
        assert set(c['links'])=={j for j,q in polys.items() if k!=j and p.intersection(q).length>1}
        for r in range(1,7):
            mask=raster(p,r)[1].astype('uint8')
            assert cv2.connectedComponents(mask,connectivity=4)[0]==2
    assert all(a.intersection(b).area==0 for a,b in combinations(polys.values(),2))
    print(i,'field coverage',100*sh.union_all(list(polys.values())).area/field.area)
    for r in (4,6):
        rows=[]
        for k,p in polys.items():
            face=np.fromfile(root/f'build/phase{i}/{k}.face',np.uint8).reshape(258,258,4)
            sl,b=draw(face,cells[str(k)]['box'],r)
            die,mask=raster(p,r)
            height,width=outlines[str(i)]['size'][::-1]
            plane=np.zeros((height*r,width*r),bool)
            plane[die]=mask
            alpha=b[:,:,3]
            assert not np.any((alpha>0)&~plane[sl]),(i,k,r)
            area=int(mask.sum())
            ink=int((alpha>=48).sum())
            rows.append((k,area,ink,ink/area))
        pooled=sum(row[2] for row in rows)/sum(row[1] for row in rows)
        print(r,'x','ink',pooled,'min',min(rows,key=lambda row:row[-1]),'max',max(rows,key=lambda row:row[-1]),'escapes 0')
        if r==4:
            # The approved pixel-centre audit uses OpenCV bilinear remapping.
            # Its separate Cairo print audit resamples twice and has different totals.
            assert (sum(row[1] for row in rows),sum(row[2] for row in rows))=={8:(5125148,3082966),18:(8155025,4916713)}[i]
            (root.parent/'Twilight-Review/Phase2'/f'fill-{i}.json').write_text(json.dumps([dict(id=k,die=area,ink=ink,coverage=f) for k,area,ink,f in rows],indent=2))
