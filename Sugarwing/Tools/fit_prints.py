"""Build Sugarwing's atlas index and shared paper paths from connected ink.
Run with NumPy, scipy, opencv-python and shapely 2.1. No atlas resampling or
image rewriting: the Metal and UIKit paths read the same source texels.
"""
import json
from functools import lru_cache

import cv2
import numpy as np
from scipy.optimize import linprog
from scipy.sparse import csr_matrix
from scipy.spatial import cKDTree, ConvexHull
from shapely import Polygon, Point, linestrings, polygonize, coverage_simplify, union_all
from sculpt_cuts import MEDIA

ATLASES = [('garden',4,4), ('parlor',4,4), ('tide',3,4), ('voyage',4,6), ('meadow',4,6),
           ('matinee',4,5), ('afterparty',4,5), ('nightline',4,5), ('moonbay',4,5),
           ('midway',4,5), ('sideshow',4,5), ('snackbar',4,5)]


@lru_cache(None)
def index():
    entries, masks = [], []
    for atlas,(name,cols,rows) in enumerate(ATLASES):
        alpha = cv2.imread(str(MEDIA/(name+'.png')),cv2.IMREAD_UNCHANGED)[:,:,3]
        _,labels,stats,centers = cv2.connectedComponentsWithStats((alpha>=48).astype(np.uint8))
        order = sorted(range(1,len(stats)),key=lambda i:-stats[i,4])[:rows*cols]
        cells = {}
        for i in order:
            cx,cy = centers[i]
            slot = int(cy*rows/alpha.shape[0])*cols+int(cx*cols/alpha.shape[1])
            assert slot not in cells and stats[i,4]>10000
            cells[slot]=i
        for k in range(rows*cols):
            i = cells[k]
            x,y,w,h,_ = map(int,stats[i])
            n = max(w,h)+12
            ox,oy = x-(n-w)//2, y-(n-h)//2
            mask = np.zeros((n,n),np.uint8)
            mask[y-oy:y-oy+h,x-ox:x-ox+w] = (labels[y:y+h,x:x+w]==i)
            distance = cv2.distanceTransform(mask,cv2.DIST_L2,cv2.DIST_MASK_PRECISE)
            # The centre of an S, heart key or crescent can be transparent.
            entries.append(dict(atlas=atlas,x=ox,y=oy,side=n,seed=int(distance.argmax())))
            masks.append(mask)
    assert len(entries)==232
    return entries,masks


def silhouette(i):
    return index()[1][i]


@lru_cache(None)
def contour(i):
    mask=silhouette(i)
    y,x=np.where(mask-cv2.erode(mask,np.ones((3,3),np.uint8)))
    return (np.column_stack((x,y))+.5)/len(mask)-.5


def pack(sheet,wide,compact=False):
    """Use similarities to nest adjacent prints, with each centre constrained
    to its original save slot. Solve in increments, rechecking the full
    resolution contour at each step as fins and tails pass one another.
    """
    field=np.array([976 if wide else 640,640])
    ratio=1 if wide else 640/804
    n=len(sheet)
    pitch=np.sqrt(field.prod()/n)
    centers=np.array([[p['x'],p['y']*ratio] for p in sheet])
    outlines=[]
    for p in sheet:
        c,s=np.cos(p['angle']),np.sin(p['angle'])
        outlines.append(contour(p['art']) @ [[c,s],[-s,c]] * pitch)
    state=np.zeros((n,8))
    # Start below the first contact, including on the densest sheets.
    for i in range(n):
        d=np.linalg.norm(centers-centers[i],axis=1)
        state[i,0]=min(.64,.60*d[d>0].min()/pitch,1.35*min(*centers[i],*(field-centers[i]))/pitch)

    def project(v,normal):
        x,y=v
        u,w=normal
        return [x*u+y*w,x*w-y*u,u,w]

    rows,rhs,bounds,cost=[],[],[],[]
    def constrain(i,a,limit,j=None,b=None):
        row=np.zeros((n,8))
        row[i,:len(a)]=a
        if j is not None:
            row[j,:len(b)]=b
        rows.append(row.ravel())
        rhs.append(limit)

    for i,p in enumerate(sheet):
        # a,b describe a scaled rotation. Absolute values in the final
        # three columns penalise large turns and unnecessary travel.
        bounds.extend([(.3,1.35),(-.53,.53)]+[(-.245*pitch,.245*pitch)]*2+[(0,None)]*4)
        # Compare visible ink area, not the square texture or paper box.
        # Give the smallest prints priority before growing their neighbours.
        density=np.sqrt(silhouette(p["art"]).mean())
        cost.extend([-1,0,0,0,.045,.16/pitch,.16/pitch,3.5])
        constrain(i,[-density,0,0,0,0,0,0,-1],-.655)
        # Put a much steeper cost on tiny outliers in crowded corners.
        constrain(i,[-6*density,0,0,0,0,0,0,-1],-6*.575)
        for turn in np.linspace(-.85,.85,15):
            constrain(i,[np.cos(turn),np.sin(turn)],min(1.32,.865/density))
        for axis in np.eye(3):
            for sign in [-1,1]:
                constrain(i,[0,*(sign*axis),*-axis],0)
        for pt in outlines[i][ConvexHull(outlines[i]).vertices]:
            for axis in np.eye(2):
                for sign in [-1,1]:
                    room=((field if sign>0 else 0)-centers[i])@(sign*axis)
                    if room < pitch*1.7:
                        constrain(i,project(pt,sign*axis),room-3)

    for step in range(48):
        clouds=[outlines[i] @ [[a,b],[-b,a]]+centers[i]+[x,y]
                for i,(a,b,x,y,*_) in enumerate(state)]
        trees=[cKDTree(v) for v in clouds]
        count=0
        for i,cloud in enumerate(clouds):
            for j in range(i):
                reach=pitch*(.88 if step==0 else .20)
                if (np.maximum(trees[i].mins-trees[j].maxes,trees[j].mins-trees[i].maxes)>reach).any():
                    continue
                distances,indices=trees[j].query(cloud,distance_upper_bound=reach)
                gap=distances.min()
                margin=(1.55+.006*pitch if compact else 1.15+pitch*(.027+.012*np.sin(1.76*i+2.39*j)))
                if not np.isfinite(gap) or (step and gap>=margin-.002):
                    continue
                selected=[]
                for u in np.argsort(distances):
                    if distances[u]>min(reach,gap+.085*pitch):
                        break
                    if any(np.linalg.norm(cloud[u]-cloud[k]) < .045*pitch for k in selected):
                        continue
                    selected.append(u)
                    v=indices[u]
                    delta=clouds[j][v]-cloud[u]
                    normal=delta/max(distances[u],.0001)
                    # A rejected trial may already cross. Orient its new
                    # separating plane from the last collision-free pose.
                    if step:
                        safe=prior[j][v]-prior[i][u]
                        if normal@safe < margin:
                            normal=safe/np.linalg.norm(safe)
                    constrain(i,project(outlines[i][u],normal),(centers[j]-centers[i])@normal-margin,
                              j,project(outlines[j][v],-normal))
                    count+=1
        if not step or not count:
            prior=clouds
            if step and np.max(np.abs(state[:,:4]-previous[:,:4]))<.001:
                break
            previous=state
        limits=list(bounds)
        for i in range(n):
            for k,change in enumerate([.15,.10,.050*pitch,.050*pitch]):
                lo,hi=bounds[8*i+k]
                limits[8*i+k]=max(lo,previous[i,k]-change),min(hi,previous[i,k]+change)
        result=linprog(cost,csr_matrix(rows),rhs,bounds=limits)
        assert result.success,(step,result.message)
        state=result.x.reshape(n,8)
    else:
        raise ValueError('Unresolved print contact')
    out={}
    for i,p in enumerate(sheet):
        a,b,dx,dy=state[i,:4]
        angle=p['angle']+np.arctan2(b,a)
        side=pitch*np.hypot(a,b)
        out[p['id']]=[round(side/p['d'],6),round(dx,3),round(dy,3),round(angle,6)]
    return out


def seams(sheet,prints,wide):
    """Route one continuous sheet, varying the margin with the local
    direction of each stroke. Preserve narrow necks and irregular bays."""
    w,h=(976,640) if wide else (640,640)
    pitch=np.sqrt(w*h/len(sheet))
    labels=np.zeros((h,w),np.int32)
    best=np.full((h,w),np.inf)
    nearest=best.copy()
    yy,xx=np.indices(labels.shape,dtype='f')
    inset=np.minimum.reduce([xx,yy,w-1-xx,h-1-yy])
    inkIds=np.zeros_like(labels)
    for i,p in enumerate(sheet,1):
        idx=p["id"]
        scale,dx,dy,angle=prints[idx]
        cell=silhouette(p['art'])
        half=(len(cell)-1)/2
        m=cv2.getRotationMatrix2D((half,half),-np.degrees(angle),p["d"]*scale/len(cell))
        m[:,2]+=[p["x"]+dx-half-.5,p["y"]*(1 if wide else 640/804)+dy-half-.5]
        ink=cv2.warpAffine(cell,m,(w,h),flags=cv2.INTER_NEAREST)
        assert not np.any(inkIds[ink>0]),idx
        inkIds[ink>0]=i
        distance=cv2.distanceTransform(1-ink,cv2.DIST_L2,cv2.DIST_MASK_PRECISE)
        # Ease into shoulders in broad pockets and pinch into neighboring
        # concavities. Keep the field monotone alongside the ink itself.
        phase=i*2.39996
        weight=1+.32*np.sin((xx+yy*.52)*8/pitch+phase)+.16*np.cos((yy-xx*.35)*16/pitch-phase)
        score=distance*weight
        labels[score<best]=i
        best=np.minimum(best,score)
        nearest=np.minimum(nearest,distance)
    # Cut into the outer edge where the perimeter turns away from the art.
    labels[nearest>pitch*.045+inset*.93]=0
    grid = np.pad(labels, 1)
    edges = []
    for axis in (0,1):
        y,x = np.where(np.diff(grid,axis=axis))
        start = np.column_stack((x,y)) - np.eye(2,dtype=int)[axis]
        edges.append(np.stack([start,start+np.eye(2)[axis]],axis=1))
    regions = polygonize(linestrings(np.vstack(edges))).geoms
    pieces = [None]*len(sheet)
    extra = []
    for poly in sorted(regions,key=lambda p:-p.area):
        pt = poly.representative_point()
        i = labels[int(pt.y),int(pt.x)]-1
        if i >= 0 and pieces[i] is None:
            pieces[i] = poly
        else:
            extra.append(poly)
    for island in extra:
        k = max(range(len(sheet)),key=lambda j:pieces[j].intersection(island).length)
        pieces[k] = pieces[k].union(island)
    pieces = coverage_simplify(pieces,1.45)
    # Average both traversals of each interior segment together. Keep
    # junctions fixed, so neighbours share identical endpoints at any zoom.
    loops = [np.asarray(poly.exterior.coords)[:-1] for poly in pieces]
    nodes = np.cumsum(list(map(len,loops)))[:-1]
    points, ids = np.unique(np.vstack(loops),axis=0,return_inverse=True)
    indices = np.split(ids.ravel(),nodes)
    adjacent = [set() for _ in points]
    for loop in indices:
        for u,v in zip(loop,np.roll(loop,1)):
            adjacent[u].add(v)
            adjacent[v].add(u)
    for _ in range(2):
        smoothed = points.copy()
        for i,neighbors in enumerate(adjacent):
            if len(neighbors) == 2:
                a,b = neighbors
                delta = (points[a]+points[b])/2-points[i]
                smoothed[i] += delta*.48/max(1,np.linalg.norm(delta)/1.5)
        points = smoothed
    loops = [np.round(points[line],2) for line in indices]
    shapes = [Polygon(loop) for loop in loops]
    assert all(s.is_valid and not s.interiors for s in shapes)
    whole = union_all(shapes)
    assert whole.geom_type == "Polygon" and not whole.interiors
    assert abs(sum(s.area for s in shapes)-whole.area)<.001
    # Match new loose joins to a real shared segment, never a corner.
    result = {}
    for p,loop,shape in zip(sheet,loops,shapes):
        links = [q["id"] for q,other in zip(sheet,shapes)
                 if q != p and shape.intersection(other).length > 0]
        result[p["id"]] = dict(art=p["art"],line=loop.ravel().tolist(),links=links)
    return result


def dies(sheet,prints,cells,wide):
    """Separate the physical weld from the invisible interlocking slots.
    Offset each isolated subject in texture space by 5% of rotated width.
    Preserve interior holes and keep a numerical bound on contour error.
    """
    ink_area=film_area=0
    for p in sheet:
        k=p["id"]
        scale,dx,dy,angle=prints[k]
        c,s=np.cos(angle),np.sin(angle)
        mask=silhouette(p["art"])
        width=np.ptp(contour(p["art"]) @ [c,-s])*len(mask)
        pad=int(np.ceil(.07*width))+3
        ink=np.pad(mask,pad)
        distance=cv2.distanceTransform(1-ink,cv2.DIST_L2,cv2.DIST_MASK_PRECISE)
        die=(distance<=.05*width).astype("uint8")
        contours,_=cv2.findContours(die,cv2.RETR_LIST,cv2.CHAIN_APPROX_SIMPLE)
        rings=[]
        for ring in contours:
            xy=cv2.approxPolyDP(ring,.55,True).reshape(-1,2)
            if len(xy)<3: continue
            points=(xy-pad+.5)/len(mask)-.5
            rings.append(np.round(points,5).ravel().tolist())
        assert rings and .05+1.5/width<.07
        cells[k]['die']=rings
        pixel=(scale*p['d']/len(mask))**2
        ink_area+=pixel*ink.sum()
        film_area+=pixel*die.sum()
    print("ink/field %.2f%%, ink/film %.2f%%" %
          (100*ink_area/(640*(976 if wide else 640)),100*ink_area/film_area),flush=True)
    return ink_area


def build():
    volumes = [json.loads((MEDIA / (name + ".json")).read_text()) for name in ("cuts", "bonus")]
    result, lines = [], []
    layouts = []
    for orientation in range(2):
        for volume in volumes:
            n = len(volume["deals"])
            layouts.extend(volume["sheets"][orientation*n:(orientation+1)*n])
    # These four arrangements used to reuse another collection's art.
    # Keep their slot and deal keys independent from the new print IDs.
    offsets = {3:92, 7:92, 9:140, -1:128}
    for i,original in enumerate(layouts+[layouts[4],layouts[14]]):
        page = i%10 if i<20 else -1
        wide = int(10<=i<20 or i==21)
        sheet = [dict(p,art=p['id']+offsets.get(page,0)) for p in original]
        print("Layout",i,flush=True)
        original=pack(sheet,wide)
        def area(fit):
            return sum(silhouette(p["art"]).mean()*(fit[p["id"]][0]*p["d"])**2 for p in sheet)
        fit=original
        try:
            tight=pack(sheet,wide,compact=True)
            if area(tight)>area(original):
                candidate=seams(sheet,tight,wide)
                for p in sheet:
                    k=p['id']
                    _,dx,dy,_=tight[k]
                    point=Point(p['x']+dx,p['y']*(1 if wide else 640/804)+dy)
                    assert Polygon(np.array(candidate[k]['line']).reshape(-1,2)).contains(point)
                    assert Polygon(np.array(p['line']).reshape(-1,2)).contains(Point(point.x,point.y*(1 if wide else 804/640)))
                fit=tight
        except (AssertionError,ValueError) as error:
            print("Using original registration",error)
        result.append(fit)
        lines.append(seams(sheet,fit,wide))
        dies(sheet,fit,lines[-1],wide)
    for name, data in [("subjects",index()[0]),("print-fit",result), ("paper-lines",lines)]:
        (MEDIA/(name+".json")).write_text(json.dumps(data,separators=(",",":"))+"\n",newline="\n")


if __name__ == "__main__":
    build()
