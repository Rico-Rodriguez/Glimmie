"""Fit the printed silhouettes together, then cut through the clear vinyl.
All coordinates are sheet points. The original prints are sampled only at
runtime, once per orientation, so ink, relief and the drag use the same map.
"""
import base64
import json

import cv2
import numpy as np
from scipy.fft import dctn, idctn
from scipy.ndimage import gaussian_filter
from shapely import linestrings, polygonize, coverage_simplify, union_all, Polygon
from fit_prints import MEDIA, silhouette

GRID = 49
RES = 3


def sample(field, xy):
    return cv2.remap(field.transpose(1,2,0), (xy-.5).astype("f"), None, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)


def mould(labels, pitch, extra=None):
    """Diffuse empty space into the prints using a common smooth flow.
    The free edges of the drawings move into adjacent bays. Keeping the
    map continuous across the whole page preserves registration and stops
    one subject from crossing another. Reflecting edges pin the page trim.
    `extra` is a static phantom density in page space (the Honey field
    contour's rim): the flow evens ink plus phantom, so ink is pressed
    out of the rim and into the field instead of spreading to the trim.
    """
    h,w = labels.shape
    y,x = np.mgrid[:h,:w]
    xy = np.stack((x,y),-1).astype(float)+.5
    freq = 4-2*np.cos(np.pi*y/h)-2*np.cos(np.pi*x/w)
    freq[0,0] = 1
    back = np.zeros_like(xy)
    for _ in range(4):
        ink = cv2.remap(labels,(xy+back-.5).astype('f'),None,cv2.INTER_LINEAR)
        density = gaussian_filter(ink,pitch*.047)
        if extra is not None:
            density = density+extra
        pressure = idctn(dctn(density)/freq)
        dy,dx = np.gradient(pressure)
        flow = np.stack((dx,dy),-1)*.17
        back = flow + sample(back.transpose(2,0,1),xy+flow)
    # Reject a fold or a local deformation large enough to crush features.
    by,bx = np.gradient(back,axis=(0,1))
    jac = (1+bx[:,:,0])*(1+by[:,:,1])-by[:,:,0]*bx[:,:,1]
    assert jac.min()>.46 and jac.max()<2.2, (jac.min(),jac.max())
    return back.transpose(2,0,1)


def partition(inksets, shape):
    """Divide the whole sheet between the prints: every point belongs to
    the print whose ink is nearest. Neighbours share one traced border,
    so the clear rim on a shared edge is half the local gap between the
    two drawings, varying organically with the contours. No point of the
    sheet is left unowned, and a print's own ink always belongs to it.
    """
    count = len(inksets)
    best = np.full(shape,np.inf,'f')
    owners = np.zeros(shape,np.int32)
    for i,(yy,xx) in enumerate(inksets,1):
        mask = np.ones(shape,np.uint8)
        mask[yy,xx] = 0
        dist = cv2.distanceTransform(mask,cv2.DIST_L2,cv2.DIST_MASK_PRECISE)
        take = dist<best
        owners[take] = i
        best[take] = dist[take]
    # A region can come out in two pieces if another print's ink sits
    # between two parts of it. The app cuts one die per print, so hand
    # each detached island to the neighbour it touches most.
    for _ in range(4):
        detached = False
        for owner in range(1,count+1):
            found,components = cv2.connectedComponents((owners==owner).astype(np.uint8),connectivity=4)
            if found<=2:
                continue
            sizes = np.bincount(components.ravel(),minlength=found)
            main = np.argmax(sizes[1:])+1
            for island in range(1,found):
                if island==main:
                    continue
                detached = True
                mask = components==island
                border = cv2.dilate(mask.astype(np.uint8),np.ones((3,3),np.uint8)).astype(bool)&~mask
                neighbours = owners[border]
                neighbours = neighbours[neighbours>0]
                owners[mask] = np.bincount(neighbours,minlength=count+1).argmax()
        if not detached:
            break
    return owners


def cuts(labels, count, tol=1.75):
    """Trace both sides of a contact from exactly the same vertices."""
    grid = np.pad(labels,1)
    edges = []
    for axis in (0,1):
        y,x = np.where(np.diff(grid,axis=axis))
        a = np.column_stack((x,y)) - np.eye(2,dtype=int)[axis]
        edges.append(np.stack([a,a+np.eye(2)[axis]],axis=1))
    polys = polygonize(linestrings(np.vstack(edges))).geoms
    regions = [[] for _ in range(count)]
    for p in polys:
        a = p.representative_point()
        owner = labels[int(a.y),int(a.x)]
        if owner:
            regions[owner-1].append(p)
    # A nearest-pixel tie can leave a detached speck of clear film.
    shapes = []
    for parts in regions:
        main = max(parts,key=lambda p:p.area)
        assert sum(p.area for p in parts)-main.area<RES**2
        shapes.append(main)
    shapes = coverage_simplify(shapes,tol)
    assert all(s.geom_type=='Polygon' and s.is_valid for s in shapes)
    assert abs(sum(s.area for s in shapes)-union_all(shapes).area)<.01
    return shapes


def _fit_cells(sheet, prints, wide, field=None):
    """Warp every print through the shared flow and resample its ink
    through the exact device mesh. Returns the cells (without die or
    links), the per-print ink pixel sets at RES scale, the occupied
    ink map and the pre-flow label field. `field` (unit-resolution
    boolean, Honey only) marks the sheet contour's interior; the
    rim outside it enters the flow as phantom density at the level
    the field's ink must reach, so the flow packs the field rather
    than the whole card."""
    w,h = (976 if wide else 640),640
    pitch = np.sqrt(w*h/len(sheet))
    xy = np.stack(np.meshgrid(np.arange(w)+.5,np.arange(h)+.5),-1)
    labels = np.zeros((h,w),'f')
    poses = []
    for p in sheet:
        k = p['id']
        scale,dx,dy,angle = prints[k]
        center = np.array([p['x']+dx,p['y']*(1 if wide else 640/804)+dy])
        side = p['d']*scale
        c,s = np.cos(angle),np.sin(angle)
        basis = np.array([[c,-s],[s,c]])/side
        mask = silhouette(p['art'])
        uv = ((xy-center)@basis+.5)*len(mask)-.5
        labels += cv2.remap(mask,uv.astype('f'),None,cv2.INTER_NEAREST)
        poses.append((center,basis,mask,side))
    assert labels.max()==1
    extra = None
    if field is not None:
        target = labels.sum()/field.sum()
        extra = gaussian_filter((~field).astype(float)*target,pitch*.047)
    back = mould(labels,pitch,extra)
    # Map each new square directly to atlas UVs. Use a fixed mesh for both
    # the CPU print and the Metal surface. No per-frame deformation.
    cells = {}
    occupied = np.zeros((h*RES,w*RES),np.uint8)
    inksets = []
    for i,(p,(center,basis,mask,side)) in enumerate(zip(sheet,poses),1):
        extent = np.ceil(side*1.29+pitch*.19)
        n = int(extent*RES)
        origin = np.rint((center-extent/2)*RES).astype(int)
        # Wherever all the warped pixels of this subject landed.
        yy,xx = np.mgrid[:n,:n]
        box = (np.stack((xx,yy),-1)+origin+.5)/RES
        inside = ((box>0)&(box<[w,h])).all(axis=-1)
        uv = (box+sample(back,box)-center)@basis+.5
        ink = cv2.remap(mask,(uv*len(mask)-.5).astype('f'),None,cv2.INTER_NEAREST)
        ink[~inside] = 0
        y,x = np.where(ink)
        assert min(y.min(),x.min(),n-y.max(),n-x.max())>2
        mid = (origin+[(x.min()+x.max()+1)/2,(y.min()+y.max()+1)/2])/RES
        length = np.ceil((max(np.ptp(x),np.ptp(y))+1)/RES*1.06)
        t = np.linspace(-.5,.5,GRID)*length
        nodes = mid+np.stack(np.meshgrid(t,t),-1)
        coords = (nodes+sample(back,nodes)-center)@basis+.5
        packed = np.rint(coords*16384).clip(-32768,32767).astype('<i2')
        cells[p['id']] = dict(art=p['art'],box=[*mid,length],
                              uv=base64.b64encode(packed.tobytes()).decode())
        # Re-sample through the exact same mesh as the device.
        # Tuck the Pearl seahorse into the curve above the captain's
        # tentacle. Move the ink and its cut together before dividing rims.
        if not wide and p['art']==34:
            mid += [-11,5]
            cells[p['id']]['box']=[*mid,length]
        grid = ((box-mid)/length+.5)*(GRID-1)
        uv = sample((packed/16384).transpose(2,0,1),grid+.5)
        ink = cv2.remap(mask,(uv*len(mask)-.5).astype('f'),None,cv2.INTER_NEAREST)
        ink[~inside] = 0
        y,x = np.where(ink)
        target = y+origin[1],x+origin[0]
        occupied[target] += ink[y,x]
        inksets.append((target[0].copy(),target[1].copy()))
    assert occupied.max()==1, np.sum(occupied>1)
    return cells,inksets,occupied,labels


def fit(sheet, prints, wide):
    cells,inksets,occupied,labels = _fit_cells(sheet,prints,wide)
    # The page is divided between the prints only after every print is
    # placed: the die is the print's share of the page, not a halo grown
    # around the print on its own.
    owners = partition(inksets,occupied.shape)
    shapes = cuts(owners,len(sheet))
    for p,poly in zip(sheet,shapes):
        cell = cells[p['id']]
        cell['die'] = [np.round(np.array(line.coords)[:-1]/RES,4).ravel().tolist()
                       for line in [poly.exterior,*poly.interiors]]
        cell['links'] = [q['id'] for q,other in zip(sheet,shapes)
                         if q!=p and poly.intersection(other).length>1]
    reached = {sheet[0]['id']}
    for _ in sheet:
        reached.update(j for i in tuple(reached) for j in cells[i]['links'])
    assert reached == set(cells), set(cells)-reached
    print('ink %.1f -> %.1f, vinyl %.1f, ink/film %.1f' %
          (100*labels.mean(),100*occupied.mean(),100*(owners>0).mean(),
           100*occupied.sum()/(owners>0).sum()),flush=True)
    return cells


# --- Refinement pass (user direction, Dec 24 2026, with Claude's
# measured addendum A1/A2): thin borders, art dominant, and an
# organic inner sheet contour for the Honey Hollow layouts.
# Claude's u converts at 1u = 0.54 sheet units (spec §0).
# A1: the die boundary's distance to its own ink (the margin) is at
# least MIN_U everywhere; per piece the median margin sits between
# 5 and 11 percent of the piece's art short side S, and the 95th
# percentile stays under min(50u, 0.18*S); distances past BRIDGE_U
# are tolerated only across concavity bridges. Sheet ink/die
# coverage is at least 0.58, per piece 0.50 to 0.72, pooled at 0.62.
# The 1.25 band (offset 10.8, clearance 5.4 to 18.9, poses shrunk
# to 0.747, coverage 43.5 percent) is superseded: the poses grow
# back up and the margins come from the partition of a denser sheet.
MIN_U = 5.4      # minimum margin anywhere: 10u
MED_LO = 0.05    # median margin band, fraction of art short side
MED_HI = 0.11
P95_CAP = 27.0   # 95th percentile margin cap: 50u
BRIDGE_U = 32.4  # 60u, concavity bridges only
GAP_U = 10.3     # solver target: pairwise ink gap (acceptance needs
                 # a 5.05 margin, a 10.1 gap; this keeps a little room)
TRIM_U = 5.6     # solver target: ink distance from the contour
COVER_GOAL = 0.615  # pose loop growth target (A1 pool 0.62)
COVER_MIN = 0.58    # sheet acceptance floor
PIECE_COVER_MIN = 0.50
# A2: the card stays rectangular; the printed rim's inner edge is
# the organic contour. Rim width (card edge to contour) in sheet
# units: 50u minimum, 80u typical, 145u maximum.
RIM_MIN = 27.0
RIM_TYP = 43.0
RIM_MAX = 78.0
CORNER_R = 46.0  # contour corner radius: 85u (A2 band 70 to 100u)
# Mirror of Well.inkScale in Press.swift (1.24). Survivors of the
# clearance test below are printed by honey_fit; Press.swift must
# carry exactly the surviving entries.
INKSCALE = {68:1.09, 71:1.11, 75:1.09, 76:1.15, 80:1.07, 81:1.03,
            82:1.02, 83:1.10, 84:1.09, 86:1.01, 87:1.05, 88:1.01,
            89:1.08, 90:1.05, 91:1.02}
HONEY_LAYOUTS = (8,18)


def _ink_gaps(inksets, shape, field_dist):
    """Per print: closest approach of any other print's ink (and
    which print that is), and the closest approach of the field
    contour (the distance field of the contour's interior, in
    raster pixels), in sheet units."""
    labels = np.zeros(shape,np.int32)
    for i,(yy,xx) in enumerate(inksets,1):
        labels[yy,xx] = i
    gaps,trim,near = {},{},{}
    for i,(yy,xx) in enumerate(inksets,1):
        other = ((labels>0)&(labels!=i)).astype(np.uint8)
        dist = cv2.distanceTransform(1-other,cv2.DIST_L2,cv2.DIST_MASK_PRECISE)
        edge = np.zeros(shape,np.uint8)
        edge[yy,xx] = 1
        edge = edge-cv2.erode(edge,np.ones((3,3),np.uint8))
        if (edge>0).any():
            gaps[i] = float(dist[edge>0].min())/RES
            src = np.ones(shape,np.uint8)
            src[yy,xx] = 0
            back = cv2.distanceTransform(src,cv2.DIST_L2,cv2.DIST_MASK_PRECISE)
            cand = (labels>0)&(labels!=i)
            near[i] = int(labels[cand][int(np.argmin(back[cand]))]) if cand.any() else i
        else:
            gaps[i],near[i] = 999.0,i
        trim[i] = float(field_dist[yy,xx].min())/RES
    return gaps,trim,near


def sheet_contour(wide, layout, rim_typ=None):
    """A2: the field contour of one Honey layout, in sheet units.
    The base is a rounded rectangle inset rim_typ (default
    RIM_TYP) from the card edge; the boundary is displaced along
    its inward normal by a slow undulation (wavelength 108 to 173
    units, 200 to 320u), scallop runs (wavelength 32 to 76, 60 to
    140u) covering a third to a half of the perimeter, and two to
    three knobs or bites per edge (36 to 48 wide, 33 to 39 deep:
    the deep end of A2's 70 to 100u by 60 to 70u, clipped by the
    rim clamp). The total inset, which is the printed rim's
    width, is clamped
    to [RIM_MIN, RIM_MAX], so no stretch of rim is ever thinner or
    thicker than A2 allows. A smaller rim_typ stays inside A2
    (rim minimum 50u) and buys field area when the typical rim
    leaves the field too tight. Deterministic per layout.
    Returns (points, splits, inset): splits are the point indices
    where the top, right and bottom runs end (the left run wraps
    to the start)."""
    if rim_typ is None:
        rim_typ = RIM_TYP
    W,H = (976,640) if wide else (640,640)
    rng = np.random.default_rng(20240+layout)
    x0,y0,x1,y1 = rim_typ,rim_typ,W-rim_typ,H-rim_typ
    def line(a,b):
        a,b = np.array(a,float),np.array(b,float)
        n = max(2,int(np.hypot(*(b-a))/2.0))
        return [a+(b-a)*t/n for t in range(n)]
    def arc(c,a0,a1):
        c = np.array(c,float)
        n = max(2,int(abs(a1-a0)*CORNER_R/2.0))
        return [c+CORNER_R*np.array([np.cos(a0+(a1-a0)*t/n),
                                     np.sin(a0+(a1-a0)*t/n)]) for t in range(n)]
    runs = [line((x0+CORNER_R,y0),(x1-CORNER_R,y0)) + arc((x1-CORNER_R,y0+CORNER_R),-np.pi/2,0),
            line((x1,y0+CORNER_R),(x1,y1-CORNER_R)) + arc((x1-CORNER_R,y1-CORNER_R),0,np.pi/2),
            line((x1-CORNER_R,y1),(x0+CORNER_R,y1)) + arc((x0+CORNER_R,y1-CORNER_R),np.pi/2,np.pi),
            line((x0,y1-CORNER_R),(x0,y0+CORNER_R)) + arc((x0+CORNER_R,y0+CORNER_R),np.pi,3*np.pi/2)]
    pts = np.array([p for run in runs for p in run])
    splits = [len(runs[0]),len(runs[0])+len(runs[1]),
              len(runs[0])+len(runs[1])+len(runs[2])]
    closed = np.vstack([pts,pts[:1]])
    seg = np.hypot(*np.diff(closed,axis=0).T)
    s = np.concatenate([[0],np.cumsum(seg)])[:-1]
    total = seg.sum()
    disp = np.zeros(len(pts))
    for _ in range(2):
        lam = rng.uniform(108,173); ph = rng.uniform(0,2*np.pi)
        disp += rng.uniform(4.5,7.0)*np.sin(2*np.pi*s/lam+ph)
    covered,target = 0.0,rng.uniform(0.32,0.48)*total
    while covered < target:
        start = rng.uniform(0,total); length = rng.uniform(0.10,0.22)*total
        lam = rng.uniform(32,76); amp = rng.uniform(3.0,11.0)
        ph = rng.uniform(0,2*np.pi)
        d = (s-start) % total
        ramp = np.clip(np.minimum(d,length-d)/(0.18*length),0,1)
        win = np.where(d<length,ramp*ramp*(3-2*ramp),0)
        disp += amp*np.sin(2*np.pi*d/lam+ph)*win
        covered += length
    bounds = [(0,splits[0]),(splits[0],splits[1]),
              (splits[1],splits[2]),(splits[2],len(pts))]
    for a,b in bounds:
        for _ in range(int(rng.integers(2,4))):
            lo,hi = s[a]+16,s[b-1]-16
            mid = rng.uniform(lo,hi) if hi>lo else 0.5*(s[a]+s[b-1])
            sigma = rng.uniform(12,16)
            depth = rng.uniform(33,39)*rng.choice([-1,1])
            d = np.abs((s-mid+total/2) % total-total/2)
            disp += depth*np.exp(-(d/sigma)**2)
    inset = np.clip(rim_typ+disp,RIM_MIN,RIM_MAX)
    nxt,prv = np.roll(pts,-1,axis=0),np.roll(pts,1,axis=0)
    tan = nxt-prv
    tan /= np.hypot(tan[:,0],tan[:,1])[:,None]
    nrm = np.stack([-tan[:,1],tan[:,0]],axis=1)
    out = pts+nrm*(inset-rim_typ)[:,None]
    return out,splits,inset


def _partition_domain(inksets, shape, domain):
    """Nearest-ink partition restricted to the field contour:
    pixels outside the contour stay unowned, so border dies end
    exactly at the contour when the traced shapes are intersected
    with it. Densification in the pose loop, not a runaway cap, is
    what keeps open bays small now (A1)."""
    owners = partition(inksets,shape)
    owners[~domain] = 0
    return owners


def _round_spikes(poly, radius):
    """Round every corner of a die by a small radius: convex spikes
    (interior angle under 90 degrees) cannot survive an out-and-back
    round-join buffer, and the shared-edge discipline tolerates the
    sub-unit slivers this leaves between neighbours."""
    if poly.is_empty:
        return poly
    out = poly.buffer(radius,join_style=1,resolution=3).buffer(-radius,join_style=1,resolution=3)
    if out.geom_type=='MultiPolygon':
        out = max(out.geoms,key=lambda p:p.area)
    return out if out.is_valid and not out.is_empty else poly


def _round_all(poly, radius):
    """_round_spikes applied per part, so a multi-part die keeps
    every part (the single-polygon version keeps only the
    largest)."""
    parts = [_round_spikes(p,radius) for p in _parts(poly)]
    parts = [p for p in parts if not p.is_empty]
    if not parts:
        return poly
    return union_all(parts) if len(parts)>1 else parts[0]


def _min_convex_angle(poly):
    """Smallest convex interior angle over all rings, in degrees."""
    from shapely import Polygon as _P
    worst = 180.0
    rings = [ring for part in _parts(poly)
             for ring in [part.exterior,*part.interiors]]
    for ring in rings:
        pts = np.array(ring.coords)
        if len(pts)<4:
            continue
        area = 0.5*np.sum(pts[:,0]*np.roll(pts[:,1],-1)-np.roll(pts[:,0],-1)*pts[:,1])
        for k in range(len(pts)-1):
            a,b,c = pts[k-1],pts[k],pts[(k+1)%(len(pts)-1)]
            v1,v2 = a-b,c-b
            n1,n2 = np.hypot(*v1),np.hypot(*v2)
            if n1<1e-9 or n2<1e-9:
                continue
            cross = v1[0]*v2[1]-v1[1]*v2[0]
            dot = float(np.clip(np.dot(v1,v2)/(n1*n2),-1,1))
            angle = np.degrees(np.arccos(dot))
            convex = (cross>0)==(area>0)
            if convex:
                worst = min(worst,angle)
    return worst


def _parts(poly):
    return list(poly.geoms) if poly.geom_type=='MultiPolygon' else [poly]


def _raster(poly, shape):
    mask = np.zeros(shape,np.uint8)
    for part in _parts(poly):
        cv2.fillPoly(mask,[np.rint(np.array(part.exterior.coords)).astype(np.int32)],1)
        for hole in part.interiors:
            cv2.fillPoly(mask,[np.rint(np.array(hole.coords)).astype(np.int32)],0)
    return mask


def _margin_report(inksets, shapes, shape):
    """A1's distance-transform test, run on the polygons that will
    ship. For each die, every boundary pixel's distance to the
    die's own ink is a margin sample: the minimum must clear
    MIN_U, the median must sit inside 5 to 11 percent of the
    piece's art short side S, the 95th percentile must stay under
    min(50u, 0.18*S), and samples past BRIDGE_U (60u) may only be a
    trace of concavity bridges. Per-piece ink/die coverage joins
    the same report. Returns (rows, ok)."""
    rows = []
    ok = True
    kernel = np.ones((3,3),np.uint8)
    for i,poly in enumerate(shapes,1):
        mask = _raster(poly,shape)
        die = mask>0
        boundary = die&~(cv2.erode(mask,kernel)>0)
        src = np.ones(shape,np.uint8)
        yy,xx = inksets[i-1]
        src[yy,xx] = 0
        own = cv2.distanceTransform(src,cv2.DIST_L2,cv2.DIST_MASK_PRECISE)[boundary]/RES
        short = min(np.ptp(yy),np.ptp(xx))/RES
        row = dict(piece=i,short=short,min=float(own.min()),
                   median=float(np.median(own)),
                   p95=float(np.percentile(own,95)),
                   max=float(own.max()),
                   bridge_frac=float((own>BRIDGE_U).mean()),
                   cover=len(yy)/float(die.sum()))
        row['ok'] = (row['min']>=MIN_U-0.35
                     and MED_LO*short-1.0<=row['median']<=MED_HI*short+1.0
                     and row['p95']<=min(P95_CAP,0.18*short)+0.75
                     and row['bridge_frac']<=0.02
                     and row['cover']>=PIECE_COVER_MIN-0.02)
        rows.append(row)
        ok = ok and row['ok']
    return rows,ok


def _despeckle(owners, count):
    """Re-home sub-threshold specks of an owner map (the contour
    mask can pinch a speck off a region where a knob crosses it;
    cuts() refuses those). Only components smaller than cuts'
    own speck threshold move, to the neighbour they touch most."""
    owners = owners.copy()
    for owner in range(1,count+1):
        found,components = cv2.connectedComponents((owners==owner).astype(np.uint8),connectivity=4)
        if found<=2:
            continue
        sizes = np.bincount(components.ravel(),minlength=found)
        for island in range(1,found):
            if sizes[island]>=RES**2:
                continue
            mask_i = components==island
            border = cv2.dilate(mask_i.astype(np.uint8),np.ones((3,3),np.uint8)).astype(bool)&~mask_i
            neighbours = owners[border]
            neighbours = neighbours[neighbours>0]
            if len(neighbours):
                owners[mask_i] = np.bincount(neighbours,minlength=count+1).argmax()
    return owners


def _accept(owners, inksets, count, contour):
    """cuts() with a tolerance ladder, spike rounding, and an exact
    clip to the field contour (A2: a border die's outer edge is the
    contour itself); each candidate runs the A1 margin test and the
    first passing set wins. Returns (shapes, rows, ok); the caller
    decides whether to keep growing the poses or to refuse."""
    owners = _despeckle(owners,count)
    last = (None,None,False)
    for tol in (1.75,1.0,0.55,0.3):
        try:
            shapes = cuts(owners,count,tol)
        except AssertionError:
            continue
        shapes = [_round_spikes(s,0.8*RES) for s in shapes]
        clipped = []
        for s in shapes:
            s = s.intersection(contour)
            if s.geom_type=='MultiPolygon':
                s = max(s.geoms,key=lambda p:p.area)
            clipped.append(s)
        shapes = clipped
        if any(s.is_empty or not s.is_valid for s in shapes):
            continue
        angles = [_min_convex_angle(s) for s in shapes]
        rows,ok = _margin_report(inksets,shapes,owners.shape)
        last = (shapes,rows,ok and min(angles)>=89.0)
        print('  tol %.2f: A1 margins %s, worst convex angle %.0f' %
              (tol,'PASS' if last[2] else 'FAIL',min(angles)),flush=True)
        if last[2]:
            return shapes,rows,True
    return last


def _inkscale_survivors(inksets, shapes, shape):
    """Grow each tabled print's ink about its own centroid by the
    1.24 factor and re-run the minimum-clearance test against the
    new dies. Only survivors may stay in Well.inkScale."""
    survivors = {}
    kernel = np.ones((3,3),np.uint8)
    for slot,factor in INKSCALE.items():
        i = slot-68
        yy,xx = inksets[i]
        cy,cx = yy.mean(),xx.mean()
        grown = np.zeros(shape,np.uint8)
        gy = np.clip(np.rint(cy+(yy-cy)*factor).astype(int),0,shape[0]-1)
        gx = np.clip(np.rint(cx+(xx-cx)*factor).astype(int),0,shape[1]-1)
        grown[gy,gx] = 1
        grown = cv2.dilate(grown,kernel)
        dist = cv2.distanceTransform(1-grown,cv2.DIST_L2,cv2.DIST_MASK_PRECISE)
        mask = _raster(shapes[i],shape)
        die = mask>0
        boundary = die&~(cv2.erode(mask,kernel)>0)
        clear = float(dist[boundary].min())/RES
        print('  inkScale %d x%.2f: grown min clearance %.1f -> %s' %
              (slot,factor,clear,'keep' if clear>=MIN_U-0.35 else 'drop'),flush=True)
        if clear>=MIN_U-0.35:
            survivors[slot] = factor
    return survivors


def _measure(inksets, shape, domain, field_dist):
    """One distance-transform sweep over the ink sets, returning
    everything the repair loop steers by: the domain-restricted
    nearest-ink owners, the distance-to-nearest-ink field, the
    per-piece nearest gap and which piece gives it, and the
    per-piece trim against the field passed in (the caller
    passes the signed distance to the contour, so trim is
    negative while a piece's ink sits outside the field).
    Gaps and trim are sheet units, keyed 1..n like _ink_gaps."""
    count = len(inksets)
    best = np.full(shape,np.inf,'f')
    owners = np.zeros(shape,np.int32)
    labels = np.zeros(shape,np.int32)
    for i,(yy,xx) in enumerate(inksets,1):
        labels[yy,xx] = i
    gaps,trim,near = {},{},{}
    ink_mask = labels>0
    for i,(yy,xx) in enumerate(inksets,1):
        mask = np.ones(shape,np.uint8)
        mask[yy,xx] = 0
        dist = cv2.distanceTransform(mask,cv2.DIST_L2,cv2.DIST_MASK_PRECISE)
        take = dist<best
        owners[take] = i
        best[take] = dist[take]
        others = ink_mask&(labels!=i)
        vals = dist[others]
        labs = labels[others]
        gmin = np.full(count+1,np.inf)
        np.minimum.at(gmin,labs,vals)
        j = int(np.argmin(gmin[1:]))+1
        gaps[i] = float(gmin[j])/RES
        near[i] = j
        trim[i] = float(field_dist[yy,xx].min())/RES
    owners[~domain] = 0
    return owners,best,gaps,trim,near


def _raster_margins(owners, best, count):
    """Per piece, margin samples along its cell boundary inside
    the field: the distance from each boundary pixel to the
    piece's own ink (the nearest ink, since the pixel sits in
    the piece's own cell). These are the raster analogue of the
    samples _margin_report judges on the final polygons."""
    kernel = np.ones((3,3),np.uint8)
    out = []
    for i in range(1,count+1):
        cell = (owners==i).astype(np.uint8)
        if not cell.any():
            out.append(None)
            continue
        boundary = (cell>0)&~(cv2.erode(cell,kernel)>0)
        out.append(best[boundary]/RES)
    return out


def _seed_reference(sheet, prints, wide):
    """The proven 1.24 arrangement: the print-fit poses through
    the standard flow, no field. Layout 18's poses overlap by a
    few hundred pixels at unit resolution, so shrink uniformly
    until the fit accepts them; the factor is recorded and the
    seeded map works from the ink that actually results."""
    ref = {k:list(v) for k,v in prints.items()}
    s_ref = 1.0
    for _ in range(14):
        try:
            _,inksets,_,_ = _fit_cells(sheet,ref,wide)
            return inksets,s_ref
        except (AssertionError,ValueError):
            s_ref *= 0.97
            for k in ref:
                ref[k][0] = prints[k][0]*s_ref
    raise AssertionError('seed reference fit never succeeded')


def _seed_map(inksets, contour_u, field_dist, shape):
    """Affine-map the seeded ink into the field: one uniform
    scale t about the ink cloud's centroid, landing on the
    contour's centroid. The scale is set by ink area, not by
    the worst ink point: t makes the mapped ink cover
    COVER_GOAL of the field (capped by the ratio of field span
    to cloud span, so the cloud never starts wider than the
    field). A worst-point trim scale was tried first and threw
    away a third of the ink area before the repair began (one
    corner pixel set the scale for the whole sheet; the seeded
    cover sat at 0.44 against the 0.58 floor and no repair
    recovered it). Border pieces that land outside the contour
    at the area scale are the repair loop's job: its signed
    trim pushes walk them in. contour_u is the contour polygon
    in sheet units. Returns (targets, t): per-piece target ink
    centroids, and the ink scale factor relative to the
    reference fit."""
    centre = np.array([contour_u.centroid.x,contour_u.centroid.y])
    cents,areas = [],[]
    for yy,xx in inksets:
        cents.append(np.array([xx.mean(),yy.mean()])/RES)
        areas.append(len(yy))
    cents = np.array(cents); areas = np.array(areas,float)
    cloud = (cents*areas[:,None]).sum(axis=0)/areas.sum()
    pts = np.concatenate([np.stack((xx,yy),1) for yy,xx in inksets]).astype(float)/RES
    a_ref = float(areas.sum())/RES**2
    field_area = float((field_dist>0).sum())/RES**2
    t_area = np.sqrt(COVER_GOAL*field_area/a_ref)
    span_cloud = pts.max(axis=0)-pts.min(axis=0)
    bx = contour_u.bounds
    span_field = np.array([bx[2]-bx[0],bx[3]-bx[1]])
    t_span = float((span_field/span_cloud).min())
    t = float(min(t_area,t_span))
    if t < 0.40:
        return None,None
    targets = centre+(cents-cloud)*t
    return targets,t


def _repair_layout(sheet, prints, wide, layout, rim_typ):
    """Seeded packing for one rim width. Poses start at the
    mapped 1.24 arrangement; each iteration renders the exact
    ink through the field-constrained flow and repairs the
    poses against measured gaps, trim, margins and coverage:
    violating pairs are pushed apart, contour crowds are pushed
    in, loose pieces grow, tight pieces shrink, and every pose
    stays anchored to its target centroid so the seeded
    arrangement is preserved, not re-placed. Returns a result
    dict; 'ok' says whether the A1 acceptance test passed on
    the real polygons."""
    base = {k:list(v) for k,v in prints.items()}
    ids = [p['id'] for p in sheet]
    n = len(sheet)
    wide_y = 1.0 if wide else 640/804
    pose0 = {p['id']: np.array([p['x']+base[p['id']][1],
                                p['y']*wide_y+base[p['id']][2]])
             for p in sheet}
    pts,splits,inset = sheet_contour(wide,layout,rim_typ)
    contour = Polygon(pts*RES)
    shape = (640*RES,(976 if wide else 640)*RES)
    mask = np.zeros(shape,np.uint8)
    cv2.fillPoly(mask,[np.rint(pts*RES).astype(np.int32)],1)
    domain = mask>0
    field_area = float(domain.sum())/RES**2
    field_unit = mask.reshape(640,RES,mask.shape[1]//RES,RES).mean(axis=(1,3))>0.5
    field_dist = cv2.distanceTransform(mask,cv2.DIST_L2,cv2.DIST_MASK_PRECISE)
    # Signed distance to the contour: positive inside the field,
    # negative outside it. The unsigned field reads 0 and has no
    # gradient everywhere outside, so a trim push for ink that
    # starts outside the field (the area-scaled seed puts some
    # border ink there) had no direction to follow; the signed
    # field's gradient points into the field from both sides.
    sdf = field_dist-cv2.distanceTransform(1-mask,cv2.DIST_L2,
                                           cv2.DIST_MASK_PRECISE)
    fd_gy,fd_gx = np.gradient(sdf)
    ref_ink,s_ref = _seed_reference(sheet,base,wide)
    targets,t_map = _seed_map(ref_ink,Polygon(pts),field_dist,shape)
    if targets is None:
        print('honey %d rim %.0f: seeded ink does not fit the field at all' %
              (layout,rim_typ),flush=True)
        return dict(ok=False,rim=rim_typ,why='seed does not fit')
    # Ink centroid offset from the pose centre at reference
    # scale; it scales with the piece's ink factor, so the pose
    # centre for a target centroid divides it back out.
    offset = {}
    for (yy,xx),p in zip(ref_ink,sheet):
        offset[p['id']] = np.array([xx.mean(),yy.mean()])/RES-pose0[p['id']]
    factor = {k:s_ref*t_map for k in ids}
    centre = {k:targets[i].copy() for i,k in enumerate(ids)}
    pose = {k:centre[k]-offset[k]*(factor[k]/s_ref) for k in ids}
    work = {k:list(v) for k,v in base.items()}
    best = None
    for attempt in range(14):
        for p in sheet:
            k = p['id']
            work[k][0] = base[k][0]*factor[k]
            work[k][1] = pose[k][0]-p['x']
            work[k][2] = pose[k][1]-p['y']*wide_y
            work[k][3] = base[k][3]
        try:
            cells,inksets,occupied,labels = _fit_cells(sheet,work,wide,field_unit)
        except (AssertionError,ValueError):
            for k in ids:
                factor[k] *= 0.97
            print('honey %d rim %.0f attempt %d: ink overlap, shrinking' %
                  (layout,rim_typ,attempt),flush=True)
            continue
        owners,bestd,gaps,trim,near = _measure(inksets,occupied.shape,
                                               domain,sdf)
        margins = _raster_margins(owners,bestd,n)
        cents = np.array([[xx.mean(),yy.mean()] for yy,xx in inksets])/RES
        shorts = np.array([min(np.ptp(yy),np.ptp(xx)) for yy,xx in inksets])/RES
        cell_area = np.array([float((owners==i).sum()) for i in range(1,n+1)])/RES**2
        ink_area = np.array([len(yy) for yy,xx in inksets],float)/RES**2
        covers = ink_area/np.maximum(cell_area,1.0)
        sheet_cover = float(ink_area.sum())/field_area
        med = np.array([np.median(m) if m is not None and len(m) else 0.0
                        for m in margins])
        p95 = np.array([np.percentile(m,95) if m is not None and len(m) else 0.0
                        for m in margins])
        score = (min(gaps.values()),min(trim.values()),sheet_cover)
        print('honey %d rim %.0f attempt %d: min gap %.1f, min trim %.1f, '
              'sheet cover %.3f, worst cover %.3f, mean factor %.3f' %
              (layout,rim_typ,attempt,score[0],score[1],score[2],
               covers.min(),float(np.mean(list(factor.values())))),flush=True)
        if best is None or (score[0]+score[1]) > best[0]:
            best = (score[0]+score[1],score,sheet_cover,covers.copy(),
                    med.copy(),p95.copy(),shorts.copy(),
                    np.array([gaps[i+1] for i in range(n)]),
                    np.array([trim[i+1] for i in range(n)]))
        steer_ok = (score[0] >= GAP_U-0.35 and score[1] >= TRIM_U-0.35
                    and sheet_cover >= COVER_MIN
                    and covers.min() >= PIECE_COVER_MIN-0.02
                    and covers.max() <= 0.72+0.02
                    and all(MED_LO*shorts[i]-1.0 <= med[i] <= MED_HI*shorts[i]+1.0
                            for i in range(n))
                    and all(p95[i] <= min(P95_CAP,0.18*shorts[i])+0.75
                            for i in range(n)))
        grew = False
        if steer_ok or attempt in (7,11,13):
            owners_d = _partition_domain(inksets,occupied.shape,domain)
            shapes,rows,ok = _accept(owners_d,inksets,n,contour)
            if ok:
                sheet_cover_poly = sum(len(s2[0]) for s2 in inksets)/sum(
                    _raster(poly,occupied.shape).sum() for poly in shapes)
                cover_max = max(r['cover'] for r in rows)
                if sheet_cover_poly >= COVER_MIN and cover_max <= 0.72+0.02:
                    return dict(ok=True,rim=rim_typ,cells=cells,inksets=inksets,
                                occupied=occupied,labels=labels,shapes=shapes,
                                rows=rows,sheet_cover=sheet_cover_poly,
                                owners=owners_d,inset=inset,
                                outline=dict(points=np.round(pts,2).ravel().tolist(),
                                             splits=splits,
                                             size=[976 if wide else 640,640]))
                print('honey %d rim %.0f: A1 margins pass but sheet cover %.3f '
                      'or max piece cover %.3f out of band' %
                      (layout,rim_typ,sheet_cover_poly,cover_max),flush=True)
                if sheet_cover_poly < COVER_MIN:
                    for k in ids:
                        factor[k] *= 1.02
                    grew = True
            if grew:
                continue
        # --- repair step ---
        factor_used = dict(factor)
        move = np.zeros((n,2))
        for i in range(n):
            gi = gaps[i+1]
            if gi < GAP_U+1.0:
                j = near[i+1]-1
                d = cents[i]-cents[j]
                dist = max(np.hypot(*d),1e-6)
                push = 0.35*(GAP_U+1.0-gi)
                move[i] += d/dist*push
                move[j] -= d/dist*push
            if trim[i+1] < TRIM_U+1.0:
                yy,xx = inksets[i]
                at = int(np.argmin(sdf[yy,xx]))
                gx = fd_gx[yy[at],xx[at]]; gy = fd_gy[yy[at],xx[at]]
                norm = max(np.hypot(gx,gy),1e-6)
                move[i] += np.array([gx,gy])/norm*0.7*(TRIM_U+1.0-trim[i+1])
            if p95[i] > min(P95_CAP,0.18*shorts[i])+0.75 and margins[i] is not None:
                ys,xs = np.where((owners==i+1) & (bestd/RES > BRIDGE_U))
                if len(ys):
                    bay = np.array([xs.mean(),ys.mean()])/RES
                    move[i] += (bay-cents[i])*0.12
        step = np.hypot(move[:,0],move[:,1])
        move *= (8.0/np.maximum(step,8.0))[:,None]
        # scale steering
        for i,p in enumerate(sheet):
            k = p['id']
            if med[i] > MED_HI*shorts[i]+1.0 and gaps[i+1] > GAP_U+2.0:
                factor[k] *= 1.025
            elif med[i] < MED_LO*shorts[i]-1.0:
                factor[k] *= 0.975
            if covers[i] < PIECE_COVER_MIN and gaps[i+1] > GAP_U+2.0 \
                    and trim[i+1] > TRIM_U+2.0:
                factor[k] *= 1.02
            elif covers[i] > 0.72:
                factor[k] *= 0.98
        if sheet_cover < COVER_MIN-0.005 and min(gaps.values()) > GAP_U+2.0:
            for k in ids:
                factor[k] *= 1.015
        # apply target moves, then re-derive pose centres from
        # the targets with the measured flow error folded back
        for i,p in enumerate(sheet):
            k = p['id']
            centre[k] = centre[k]+move[i]
            predicted = pose[k]+offset[k]*(factor_used[k]/s_ref)
            err = cents[i]-predicted
            pose[k] = centre[k]-offset[k]*(factor[k]/s_ref)-0.85*err
    why = 'no state passed A1 acceptance'
    if best is not None:
        _,score,sc,covers,med,p95,shorts,gaps_a,trim_a = best
        worst = int(np.argmin([min(gaps_a[i],2*trim_a[i]) for i in range(n)]))
        why = ('best state: min gap %.1f (need %.1f), min trim %.1f (need %.1f), '
               'sheet cover %.3f (need %.2f), worst piece cover %.3f, '
               'worst margins on piece %d (median %.1f of band %.1f to %.1f, '
               'p95 %.1f of cap %.1f)' %
               (score[0],GAP_U-0.35,score[1],TRIM_U-0.35,sc,COVER_MIN,
                covers.min(),ids[worst],med[worst],
                MED_LO*shorts[worst],MED_HI*shorts[worst],p95[worst],
                min(P95_CAP,0.18*shorts[worst])))
    return dict(ok=False,rim=rim_typ,why=why,best=best)


# --- Third approach (Dec 24 2026, Frosty's call after the
# partition solvers failed A1 acceptance): the die is a distance
# offset of the piece's own ink, exactly as in the user-approved
# direction sample. Each die is the offset of its ink silhouette
# at m = clamp(0.08*S, 14u, 24u) (A1's formula, S the art bbox
# short side), with the established rounding. Where two offset
# dies overlap, the overlap splits along the midline between the
# two inks (the nearest-ink side wins, but only inside the
# overlap: uncontested offset paper is never taken by a
# neighbour's cell). Where a die meets the sheet contour, the
# contour wins and the die ends on the contour's own points.
# Poses are the 1.24 print-fit arrangement fitted into the A2
# contour field by one uniform scale and translation (the ink
# union's silhouette, dilated by the largest offset, must sit
# inside the contour), rendered through the field-constrained
# flow with measured centroid error folded back; no global
# repair flow, only small local nudges for split margins under
# 5u, taken against the roomiest side. Acceptance is Frosty's
# revised set: HARD gates are sheet coverage at least 0.58,
# per-piece coverage inside 0.50 to 0.72, no ink or die outside
# the contour, no art pixel under another die, and no spikes;
# the margin band (median 5 to 11 percent of S, the 10u floor,
# the p95 cap) is a target to maximise and report, not a gate.
# One honest deviation the formula forces: a compact piece's
# offset die at the formula m can run hotter than the 0.72
# coverage ceiling (the cats pooled 0.62 with no piece over
# 0.67; this cast has pieces whose alone-coverage at the
# formula offset is 0.80). Those offsets grow past the formula
# (bisected on the piece's own distance field) until the
# alone-coverage sits at COVER_GROW_TO; the growth and the
# resulting median margins are printed per piece.
U_SU = 0.54            # sheet units per Claude u
M_MIN_SU = 14*U_SU     # 7.56 su: A1 offset floor (14u)
M_MAX_SU = 24*U_SU     # 12.96 su: A1 offset cap (24u)
COVER_HI = 0.72        # per-piece coverage ceiling (HARD)
COVER_GROW_TO = 0.70   # alone-coverage a grown offset aims for
NUDGE_UNDER = 5*U_SU   # 2.7 su: split margins under 5u nudge


def _die_offsets(inksets, shape):
    """Per piece: the distance transform of the ink's complement
    (raster px), the formula offset in raster px, and the art
    bbox short side in sheet units."""
    dists,ms,shorts = [],[],[]
    for yy,xx in inksets:
        src = np.ones(shape,np.uint8)
        src[yy,xx] = 0
        dists.append(cv2.distanceTransform(src,cv2.DIST_L2,
                                           cv2.DIST_MASK_PRECISE))
        S = min(np.ptp(yy),np.ptp(xx))/RES
        shorts.append(S)
        ms.append(min(24.0,max(14.0,0.08*S/U_SU))*U_SU*RES)
    return dists,ms,shorts


def _grow_offset(dist, ink_area, m_px):
    """Grow one piece's offset threshold until the alone ink/die
    coverage (the die before splits and clipping, which can only
    shrink it further) sits at COVER_GROW_TO. Bisection on the
    distance field; returns the new threshold in raster px."""
    target = ink_area/COVER_GROW_TO
    if float((dist<=m_px).sum()) >= target:
        return m_px
    lo,hi = m_px,m_px*1.3+1.0
    while float((dist<=hi).sum()) < target and hi < 120*RES:
        lo,hi = hi,hi*1.3+1.0
    for _ in range(20):
        mid = 0.5*(lo+hi)
        if float((dist<=mid).sum()) >= target:
            hi = mid
        else:
            lo = mid
    return hi


def _die_owners(inksets, dists, ms, domain):
    """The offset-die owner map. A pixel belongs to piece i when
    it lies inside i's offset and either i's ink is the nearest
    ink or no other piece's offset reaches it: overlaps split on
    the midline between the two inks, uncontested offset paper
    stays with its own piece. Everything is clipped to the
    field domain, so a die never crosses the contour."""
    shape = domain.shape
    n = len(inksets)
    owners = np.zeros(shape,np.int32)
    best = np.full(shape,np.inf,'f')
    for i,d in enumerate(dists,1):
        take = d<best
        owners[take] = i
        best[take] = d[take]
    offs = [dists[i]<=ms[i] for i in range(n)]
    cnt = np.zeros(shape,np.int32)
    for o in offs:
        cnt += o
    die = np.zeros(shape,np.int32)
    for i in range(n):
        m = offs[i]&((owners==i+1)|(cnt==1))&domain
        die[m] = i+1
    # Bridge pass (A1's concavity-bridge allowance, applied to
    # neighbour gaps): where two dies stop short of each other
    # by a few units, the corridor between them is split on the
    # excess-distance midline, the same split the overlaps get,
    # so neighbouring dies share a real seam. The game's link
    # graph (and so group joining) runs on shared edges; a die
    # that touches nothing would strand its piece. Corridors
    # wider than twice the bridge reach stay open backing.
    e1 = np.full(shape,np.inf,'f'); e2 = np.full(shape,np.inf,'f')
    o1 = np.zeros(shape,np.int32)
    for j,d in enumerate(dists):
        e = d-ms[j]
        closer = e<e1
        e2[closer] = e1[closer]
        e1[closer] = e[closer]
        o1[closer] = j+1
        mid = (~closer)&(e<e2)
        e2[mid] = e[mid]
    # Only a true corridor qualifies: the two offsets must be
    # within twice the reach of each other THROUGH the pixel
    # (e1 + e2 small), so the claimed tongue stays attached to
    # both dies, while open backing, where the second-nearest
    # ink is far away, keeps a clean apron of bare field around
    # a die that faces nobody. Corridors up to twice the reach
    # are split whole; the widest Honey gap measured 9.1 units.
    gap = domain&(die==0)&(e1+e2<=2*5.2*RES)
    die[gap] = o1[gap]
    return die


def _die_islands(die, inksets, count):
    """A die component carrying none of its piece's ink is a
    modelling error (a pinch at a contour knob or a midline
    sliver): hand it to the neighbour it touches most, as
    partition() does for detached cells. Components carrying
    ink always stay with their piece."""
    die = die.copy()
    labels = np.zeros(die.shape,np.int32)
    for i,(yy,xx) in enumerate(inksets,1):
        labels[yy,xx] = i
    for owner in range(1,count+1):
        found,comp = cv2.connectedComponents((die==owner).astype(np.uint8),
                                             connectivity=8)
        if found<=2:
            continue
        for island in range(1,found):
            mask = comp==island
            if (labels[mask]==owner).any():
                continue
            border = cv2.dilate(mask.astype(np.uint8),
                                np.ones((3,3),np.uint8)).astype(bool)&~mask
            nb = die[border]
            nb = nb[(nb>0)&(nb!=owner)]
            die[mask] = np.bincount(nb,minlength=count+1).argmax() \
                if len(nb) else 0
    return die


def _trace_dies(labels, count, tol=1.0):
    """Polygonize an owner map like cuts(), but a die may come
    out in several parts (a multi-component ink keeps every
    part, unioned); shared edges still come from one polygonize
    pass and one coverage simplify over the whole set, so the
    two sides of a split stay registered."""
    grid = np.pad(labels,1)
    edges = []
    for axis in (0,1):
        y,x = np.where(np.diff(grid,axis=axis))
        a = np.column_stack((x,y)) - np.eye(2,dtype=int)[axis]
        edges.append(np.stack([a,a+np.eye(2)[axis]],axis=1))
    polys = list(polygonize(linestrings(np.vstack(edges))).geoms)
    tagged = []
    for p in polys:
        a = p.representative_point()
        owner = labels[int(a.y),int(a.x)]
        if owner:
            tagged.append((owner,p))
    if tol:
        simple = list(coverage_simplify([p for _,p in tagged],tol))
        tagged = [(o,p) for (o,_),p in zip(tagged,simple)]
    shapes = []
    for owner in range(1,count+1):
        parts = [p for o,p in tagged if o==owner]
        assert parts, owner
        shapes.append(union_all(parts))
    return shapes


def _accept3(die_owners, inksets, count, contour, shape):
    """Vectorize the offset dies and judge them on Frosty's
    revised acceptance. Returns (shapes, rows, hard, info):
    hard is True only when every HARD gate passes on the final
    polygons (per-piece and sheet coverage, ink inside its own
    die and under no other, nothing outside the contour, no
    convex angle under 89 degrees). rows is _margin_report's
    per-piece margin table, reported either way."""
    die_owners = _despeckle(die_owners,count)
    die_owners = _die_islands(die_owners,inksets,count)
    ink_masks = []
    for yy,xx in inksets:
        m = np.zeros(shape,np.uint8)
        m[yy,xx] = 1
        ink_masks.append(m>0)
    last = (None,None,False,{})
    for tol in (1.75,1.0,0.55,0.3):
        try:
            shapes = _trace_dies(die_owners,count,tol)
        except AssertionError:
            continue
        shapes = [_round_all(s,0.8*RES) for s in shapes]
        clipped = []
        for s in shapes:
            s = s.intersection(contour)
            clipped.append(s)
        shapes = clipped
        if any(s.is_empty or not s.is_valid for s in shapes):
            continue
        rasters = [_raster(s,shape)>0 for s in shapes]
        own_out = [int((ink_masks[i]&~rasters[i]).sum())
                   for i in range(count)]
        cross = 0
        for i in range(count):
            others = np.zeros(shape,bool)
            for j in range(count):
                if j!=i:
                    others |= rasters[j]
            cross += int((ink_masks[i]&others).sum())
        overlap = 0
        for i in range(count):
            for j in range(i+1,count):
                overlap += int((rasters[i]&rasters[j]).sum())
        angles = [_min_convex_angle(s) for s in shapes]
        rows, _ = _margin_report(inksets,shapes,shape)
        sheet_cover = sum(len(s2[0]) for s2 in inksets) / \
            max(1,sum(int(r.sum()) for r in rasters))
        covers = [r['cover'] for r in rows]
        hard = (sheet_cover >= COVER_MIN
                and all(COVER_HI+0.002 >= c >= PIECE_COVER_MIN-0.01
                        for c in covers)
                and max(own_out) == 0 and cross == 0
                and min(angles) >= 89.0)
        info = dict(sheet_cover=sheet_cover, covers=covers,
                    own_out=own_out, cross=cross, overlap=overlap,
                    min_angle=min(angles))
        last = (shapes,rows,hard,info)
        print('  tol %.2f: cover sheet %.3f, pieces %.3f..%.3f, '
              'ink out %d, ink crossed %d, die overlap %d px, '
              'worst angle %.0f -> %s' %
              (tol,sheet_cover,min(covers),max(covers),max(own_out),
               cross,overlap,min(angles),'HARD PASS' if hard else 'short'),
              flush=True)
        if hard:
            return shapes,rows,True,info
    return last


def _fit3(sheet, prints, wide, layout, rim_typ):
    """Fit the seeded 1.24 arrangement into one rim width's
    contour field: one uniform scale and translation from the
    ink union's silhouette (dilated by the largest formula
    offset, it must sit inside the contour), then the
    field-constrained flow with measured centroid error folded
    back until every ink pixel is inside the field. Returns a
    state dict, or None when the seed cannot be kept inside."""
    base = {k:list(v) for k,v in prints.items()}
    ids = [p['id'] for p in sheet]
    n = len(sheet)
    wide_y = 1.0 if wide else 640/804
    pose0 = {p['id']: np.array([p['x']+base[p['id']][1],
                                p['y']*wide_y+base[p['id']][2]])
             for p in sheet}
    pts,splits,inset = sheet_contour(wide,layout,rim_typ)
    contour = Polygon(pts*RES)
    shape = (640*RES,(976 if wide else 640)*RES)
    mask = np.zeros(shape,np.uint8)
    cv2.fillPoly(mask,[np.rint(pts*RES).astype(np.int32)],1)
    domain = mask>0
    field_unit = mask.reshape(640,RES,mask.shape[1]//RES,RES).mean(axis=(1,3))>0.5
    sdf = cv2.distanceTransform(mask,cv2.DIST_L2,cv2.DIST_MASK_PRECISE) \
        - cv2.distanceTransform(1-mask,cv2.DIST_L2,cv2.DIST_MASK_PRECISE)
    ref_ink,s_ref = _seed_reference(sheet,base,wide)
    cents_ref = np.array([[xx.mean(),yy.mean()] for yy,xx in ref_ink])/RES
    areas = np.array([len(yy) for yy,xx in ref_ink],float)
    cloud = (cents_ref*areas[:,None]).sum(axis=0)/areas.sum()
    centre = np.array([contour.centroid.x,contour.centroid.y])/RES
    shorts_ref = np.array([min(np.ptp(yy),np.ptp(xx)) for yy,xx in ref_ink])/RES
    union = np.zeros(shape,np.uint8)
    for yy,xx in ref_ink:
        union[yy,xx] = 1
    # Geometric fit: binary-search the largest uniform scale
    # whose dilated ink union fits the field, about the cloud
    # centroid, landing on the field centroid.
    src_pts = np.column_stack(np.where(union>0))[:,::-1].astype(float)/RES
    def fits(t):
        m_max = min(24.0,max(14.0,0.08*(shorts_ref*t).max()/U_SU))*U_SU*RES
        moved = centre+(src_pts-cloud)*t
        trial = np.zeros(shape,np.uint8)
        xi = np.clip(np.rint(moved[:,0]*RES).astype(int),0,shape[1]-1)
        yi = np.clip(np.rint(moved[:,1]*RES).astype(int),0,shape[0]-1)
        trial[yi,xi] = 1
        trial = cv2.dilate(trial,np.ones((3,3),np.uint8))
        dist = cv2.distanceTransform(1-trial,cv2.DIST_L2,
                                     cv2.DIST_MASK_PRECISE)
        return float(sdf[trial>0].min()) >= m_max-1.0
    lo,hi = 0.40,1.20
    if not fits(lo):
        print('honey %d rim %.0f: seed does not fit the field at all' %
              (layout,rim_typ),flush=True)
        return None
    for _ in range(7):
        mid = 0.5*(lo+hi)
        if fits(mid):
            lo = mid
        else:
            hi = mid
    t = lo
    targets = centre+(cents_ref-cloud)*t
    offset = {p['id']: cents_ref[i]-pose0[p['id']]
              for i,p in enumerate(sheet)}
    factor = {k: s_ref*t for k in ids}
    pose = {k: targets[i].copy()-offset[k]*t for i,k in enumerate(ids)}
    work = {k:list(v) for k,v in base.items()}
    state = None
    for attempt in range(6):
        for p in sheet:
            k = p['id']
            work[k][0] = base[k][0]*factor[k]
            work[k][1] = pose[k][0]-p['x']
            work[k][2] = pose[k][1]-p['y']*wide_y
            work[k][3] = base[k][3]
        try:
            cells,inksets,occupied,labels = _fit_cells(sheet,work,wide,
                                                       field_unit)
        except (AssertionError,ValueError):
            for k in ids:
                factor[k] *= 0.97
            print('honey %d rim %.0f fit %d: ink overlap, shrinking' %
                  (layout,rim_typ,attempt),flush=True)
            continue
        cents = np.array([[xx.mean(),yy.mean()] for yy,xx in inksets])/RES
        worst = min(float(sdf[yy,xx].min()) for yy,xx in inksets)
        print('honey %d rim %.0f fit %d: scale %.3f, worst ink sdf %.1f px' %
              (layout,rim_typ,attempt,t,worst),flush=True)
        state = dict(cells=cells,inksets=inksets,occupied=occupied,
                     labels=labels,work={k:list(v) for k,v in work.items()},
                     factor=dict(factor),pose={k:v.copy() for k,v in pose.items()},
                     offset=offset,s_ref=s_ref,targets=targets.copy(),
                     contour=contour,pts=pts,splits=splits,inset=inset,
                     domain=domain,sdf=sdf,shape=shape,t=t)
        if worst >= 0:
            return state
        # Fold the measured centroid error back and pull the
        # targets a step toward the field centroid; shrink a
        # little when ink still crosses the contour.
        for i,p in enumerate(sheet):
            k = p['id']
            predicted = pose[k]+offset[k]*(factor[k]/s_ref)
            err = cents[i]-predicted
            targets[i] = targets[i]+0.35*(centre-targets[i])
            pose[k] = targets[i]-offset[k]*(factor[k]/s_ref)-0.85*err
        if worst < -2.0:
            for k in ids:
                factor[k] *= 0.98
            t *= 0.98
    return state


def _build_dies3(state):
    """Offsets, coverage growth, owner map and acceptance for
    one fitted state. Returns (shapes, rows, hard, info, ms)."""
    inksets,shape,domain,contour = (state['inksets'],state['shape'],
                                    state['domain'],state['contour'])
    dists,ms,shorts = _die_offsets(inksets,shape)
    grown = {}
    shapes = rows = info = None
    hard = False
    prev_key = None
    for rnd in range(4):
        die_owners = _die_owners(inksets,dists,ms,domain)
        shapes,rows,hard,info = _accept3(die_owners,inksets,len(inksets),
                                         contour,shape)
        if hard:
            break
        over = [i for i,c in enumerate(info['covers']) if c > COVER_HI+0.002] \
            if info else []
        if not over:
            break
        # A clustered piece's die is bounded by its midlines, so
        # growing its offset changes nothing; when the over set
        # and the worst cover stop moving, stop growing and let
        # the pose nudges (which move ink, not offsets) take it.
        key = (tuple(over),round(max(info['covers']),3))
        if key == prev_key:
            break
        prev_key = key
        for i in over:
            new = _grow_offset(dists[i],len(inksets[i][0]),ms[i])
            if new > ms[i]+0.5:
                grown[i] = new
                ms[i] = new
        if not grown and rnd == 0:
            break
        print('  coverage growth round %d: offsets now %s' %
              (rnd+1,{i:round(float(m)/RES,1) for i,m in grown.items()}),
              flush=True)
    info = dict(info or {},grown={i:float(m)/RES for i,m in grown.items()},
                ms=[float(m)/RES for m in ms],shorts=shorts)
    return shapes,rows,hard,info,ms


def honey_fit(sheet, prints, wide, layout):
    """A1/A2 for Honey Hollow, third approach: the die is a
    distance offset of the piece's own ink (see the section
    header above), not a cell of a global partition. The
    print-fit poses seed the arrangement, fitted into the A2
    contour field by one uniform scale and translation; the
    typical A2 rim is tried first, then narrower rims down to
    Claude's 50u minimum. Returns (cells, outline)."""
    prints = {k:list(v) for k,v in prints.items()}
    ids = [p['id'] for p in sheet]
    n = len(sheet)
    wide_y = 1.0 if wide else 640/804
    failures = []
    for rim_typ in (RIM_TYP,35.0,RIM_MIN):
        state = _fit3(sheet,prints,wide,layout,rim_typ)
        if state is None:
            failures.append('rim %.0f: seed does not fit' % rim_typ)
            continue
        shapes,rows,hard,info,ms = _build_dies3(state)
        # Small local nudges only: a piece whose split margin
        # sits under 5u is pushed away from the neighbour that
        # crowds it, and a piece still over the coverage ceiling
        # after offset growth is pushed away from its nearest
        # neighbour; each round re-renders through the flow and
        # keeps the best state seen.
        best = (shapes,rows,hard,info,state)
        for rnd in range(4):
            if hard:
                break
            inksets,shape = state['inksets'],state['shape']
            _,_,gaps,_,near = _measure(inksets,shape,state['domain'],
                                       state['sdf'])
            cents = np.array([[xx.mean(),yy.mean()]
                              for yy,xx in inksets])/RES
            move = np.zeros((n,2))
            shrink = {}
            for i,row in enumerate(rows):
                tight = row['min'] < NUDGE_UNDER-0.35
                over = info['covers'][i] > COVER_HI+0.002
                if over:
                    # The die is midline-bounded, so the only
                    # lever left is the ink itself: trim the
                    # piece's print scale a few percent. Its
                    # margins shrink far less than its area.
                    shrink[sheet[i]['id']] = 0.96
                if not tight:
                    continue
                j = near[i+1]-1
                d = cents[i]-cents[j]
                dist = max(np.hypot(*d),1e-6)
                push = min(NUDGE_UNDER-row['min'],3.0)
                move[i] += d/dist*push*0.6
                move[j] -= d/dist*push*0.4
            if not np.abs(move).max() and not shrink:
                break
            work = {k:list(v) for k,v in state['work'].items()}
            pose = {k:v.copy() for k,v in state['pose'].items()}
            factor = dict(state['factor'])
            for i,p in enumerate(sheet):
                pose[p['id']] = pose[p['id']]+move[i]
            ok = False
            for p in sheet:
                k = p['id']
                work[k][0] = state['work'][k][0]*shrink.get(k,1.0)
                factor[k] = factor[k]*shrink.get(k,1.0)
                work[k][1] = pose[k][0]-p['x']
                work[k][2] = pose[k][1]-p['y']*wide_y
                work[k][3] = state['work'][k][3]
            try:
                cells,inksets2,occupied,labels = _fit_cells(
                    sheet,work,wide,
                    state['domain'].reshape(640,RES,state['shape'][1]//RES,RES).mean(axis=(1,3))>0.5)
                ok = all(float(state['sdf'][yy,xx].min()) >= 0
                         for yy,xx in inksets2)
            except (AssertionError,ValueError):
                ok = False
            if not ok:
                print('honey %d rim %.0f nudge %d: render rejected' %
                      (layout,rim_typ,rnd),flush=True)
                break
            state = dict(state,cells=cells,inksets=inksets2,
                         occupied=occupied,labels=labels,work=work,pose=pose,
                         factor=factor)
            shapes,rows,hard,info,ms = _build_dies3(state)
            print('honey %d rim %.0f nudge %d: hard=%s, min margin %.1f, '
                  'covers %.3f..%.3f' %
                  (layout,rim_typ,rnd,hard,
                   min(r['min'] for r in rows),
                   min(info['covers']),max(info['covers'])),flush=True)
            if hard:
                best = (shapes,rows,hard,info,state)
                break
            if min(info['covers']) >= 0 and sum(c > COVER_HI+0.002
                                               for c in info['covers']) <= \
                    sum(c > COVER_HI+0.002 for c in best[3]['covers']):
                best = (shapes,rows,hard,info,state)
        shapes,rows,hard,info,state = best
        if not hard:
            failures.append('rim %.0f: cover sheet %.3f, pieces %.3f..%.3f, '
                            'min margin %.1f' %
                            (rim_typ,info['sheet_cover'],min(info['covers']),
                             max(info['covers']),
                             min(r['min'] for r in rows)))
            print('honey %d rim %.0f failed: %s' %
                  (layout,rim_typ,failures[-1]),flush=True)
            continue
        cells,inksets = state['cells'],state['inksets']
        occupied,labels = state['occupied'],state['labels']
        for p,poly in zip(sheet,shapes):
            cell = cells[p['id']]
            rings = []
            for part in _parts(poly):
                rings.append(np.round(np.array(part.exterior.coords)[:-1]/RES,4).ravel().tolist())
                for hole in part.interiors:
                    rings.append(np.round(np.array(hole.coords)[:-1]/RES,4).ravel().tolist())
            cell['die'] = rings
            cell['links'] = [q['id'] for q,other in zip(sheet,shapes)
                             if q!=p and poly.intersection(other).length>1]
        survivors = _inkscale_survivors(inksets,shapes,occupied.shape)
        print('honey %d inkScale survivors: %s' % (layout,survivors),flush=True)
        for r,p in enumerate(sheet):
            row = rows[r]
            print('  piece %d: margin min %.1f median %.1f (%.0f%% of S) p95 %.1f max %.1f bridge %.1f%% ink/die %.3f offset %.1f%s' %
                  (p['id'],row['min'],row['median'],100*row['median']/row['short'],
                   row['p95'],row['max'],100*row['bridge_frac'],row['cover'],
                   info['ms'][r],' (grown)' if r in info['grown'] else ''),flush=True)
        print('honey %d sheet ink/die %.3f (floor %.2f), fit scale %.3f, rim base %.0f units, inset %.0fu to %.0fu' %
              (layout,info['sheet_cover'],COVER_MIN,state['t'],rim_typ,
               float(state['inset'].min())/0.54,float(state['inset'].max())/0.54),flush=True)
        print('ink %.1f -> %.1f, dies %.1f' %
              (100*labels.mean(),100*occupied.mean(),
               100*sum(_raster(s,occupied.shape).sum() for s in shapes)/occupied.size),flush=True)
        outline = dict(points=np.round(state['pts'],2).ravel().tolist(),
                       splits=state['splits'],
                       size=[976 if wide else 640,640])
        return cells,outline
    raise AssertionError('honey %d: offset-die model failed the HARD gates at '
                         'every rim width. %s' % (layout,'; '.join(failures)))

def build_honey():
    """Recompute only the Honey layouts and splice them into the
    existing paper-lines.json; every other layout is carried over
    byte for byte."""
    volumes = [json.loads((MEDIA/(v+'.json')).read_text()) for v in ('cuts','bonus')]
    sheets = []
    for orientation in (0,1):
        for volume in volumes:
            n = len(volume['deals'])
            sheets.extend(volume['sheets'][orientation*n:(orientation+1)*n])
    prints = json.loads((MEDIA/'print-fit.json').read_text())
    result = json.loads((MEDIA/'paper-lines.json').read_text())
    outlines = {}
    for i in HONEY_LAYOUTS:
        layout = sheets[i]
        page = i%10
        offset = {3:92,7:92,9:140,-1:128}.get(page,0)
        sheet = [dict(p,art=p['id']+offset) for p in layout]
        print(i,end=' ',flush=True)
        result[i],outlines[str(i)] = honey_fit(sheet,{int(k):v for k,v in prints[i].items()},
                                               10<=i<20 or i==21,i)
    (MEDIA/'paper-lines.json').write_text(json.dumps(result,separators=(',',':'))+'\n',newline='\n')
    (MEDIA/'sheet-outlines.json').write_text(json.dumps(outlines,separators=(',',':'))+'\n',newline='\n')


def build():
    sheets = []
    volumes = [json.loads((MEDIA/(v+'.json')).read_text()) for v in ('cuts','bonus')]
    for orientation in (0,1):
        for volume in volumes:
            n = len(volume['deals'])
            sheets.extend(volume['sheets'][orientation*n:(orientation+1)*n])
    prints = json.loads((MEDIA/'print-fit.json').read_text())
    result = []
    for i,layout in enumerate(sheets+[sheets[4],sheets[14]]):
        print(i,end=' ',flush=True)
        page = i%10 if i<20 else -1
        offset = {3:92,7:92,9:140,-1:128}.get(page,0)
        sheet = [dict(p,art=p['id']+offset) for p in layout]
        if i in HONEY_LAYOUTS:
            result.append(honey_fit(sheet,{int(k):v for k,v in prints[i].items()},
                                    10<=i<20 or i==21,i)[0])
        else:
            result.append(fit(sheet,{int(k):v for k,v in prints[i].items()},10<=i<20 or i==21))
    (MEDIA/'paper-lines.json').write_text(json.dumps(result,separators=(',',':'))+'\n',newline='\n')


if __name__=='__main__':
    build()
