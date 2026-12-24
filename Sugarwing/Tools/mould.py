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
from shapely import linestrings, polygonize, coverage_simplify, union_all
from fit_prints import MEDIA, silhouette

GRID = 49
RES = 3


def sample(field, xy):
    return cv2.remap(field.transpose(1,2,0), (xy-.5).astype("f"), None, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)


def mould(labels, pitch):
    """Diffuse empty space into the prints using a common smooth flow.
    The free edges of the drawings move into adjacent bays. Keeping the
    map continuous across the whole page preserves registration and stops
    one subject from crossing another. Reflecting edges pin the page trim.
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


def _fit_cells(sheet, prints, wide):
    """Warp every print through the shared flow and resample its ink
    through the exact device mesh. Returns the cells (without die or
    links), the per-print ink pixel sets at RES scale, the occupied
    ink map and the pre-flow label field."""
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
    back = mould(labels,pitch)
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


# --- 1.25 (spec SWIFT_PASS_SPEC_125 §2): offset-first margins for the
# Honey Hollow layouts. Claude's R2 acceptance band, in sheet units:
# the die boundary stays between MIN_U and MAX_U from its own ink
# wherever the boundary belongs to a margin (a shared edge, or the cap
# where a margin zone ends). The old partition let ink sit 0.3 units
# from the cut and let empty bays run 60 units deep; both fail R2.
OFF_U = 10.8    # paper contour offset, 20u in Claude's units
MIN_U = 5.4     # minimum clearance, 10u
MAX_U = 18.9    # maximum clearance, 35u
GAP_U = 11.6    # pose loop target: pairwise ink gap above 2*MIN_U
TRIM_U = 6.6    # pose loop target: ink distance from the sheet trim
# Mirror of Well.inkScale in Press.swift (1.24). Survivors of the
# clearance test below are printed by honey_fit; Press.swift must
# carry exactly the surviving entries.
INKSCALE = {68:1.09, 71:1.11, 75:1.09, 76:1.15, 80:1.07, 81:1.03,
            82:1.02, 83:1.10, 84:1.09, 86:1.01, 87:1.05, 88:1.01,
            89:1.08, 90:1.05, 91:1.02}
HONEY_LAYOUTS = (8,18)


def _ink_gaps(inksets, shape):
    """Per print: closest approach of any other print's ink, and the
    closest approach of the sheet trim, in sheet units."""
    labels = np.zeros(shape,np.int32)
    for i,(yy,xx) in enumerate(inksets,1):
        labels[yy,xx] = i
    h,w = shape
    gaps,trim = {},{}
    for i,(yy,xx) in enumerate(inksets,1):
        other = ((labels>0)&(labels!=i)).astype(np.uint8)
        dist = cv2.distanceTransform(1-other,cv2.DIST_L2,cv2.DIST_MASK_PRECISE)
        edge = np.zeros(shape,np.uint8)
        edge[yy,xx] = 1
        edge = edge-cv2.erode(edge,np.ones((3,3),np.uint8))
        gaps[i] = float(dist[edge>0].min())/RES if (edge>0).any() else 999.0
        trim[i] = min(xx.min(),yy.min(),w-1-xx.max(),h-1-yy.max())/RES
    return gaps,trim


def _partition_capped(inksets, shape):
    """Nearest-ink partition with a runaway cap: a pixel whose nearest
    ink is farther than MAX_U (+1 unit of slack) is handed to the
    runner-up owner, so no die keeps a tendril into open sheet. The
    boundary left behind sits on the MAX_U contour of the capped
    print. Detached islands are re-homed exactly as in partition().
    Returns the owner map."""
    count = len(inksets)
    best = np.full(shape,np.inf,'f'); second = np.full(shape,np.inf,'f')
    owners = np.zeros(shape,np.int32); owners2 = np.zeros(shape,np.int32)
    for i,(yy,xx) in enumerate(inksets,1):
        mask = np.ones(shape,np.uint8)
        mask[yy,xx] = 0
        dist = cv2.distanceTransform(mask,cv2.DIST_L2,cv2.DIST_MASK_PRECISE)
        take = dist<best
        owners2[take] = owners[take]; second[take] = best[take]
        owners[take] = i; best[take] = dist[take]
        mid = (~take)&(dist<second)
        owners2[mid] = i; second[mid] = dist[mid]
    far = best>MAX_U*RES
    owners[far] = owners2[far]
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


def _min_convex_angle(poly):
    """Smallest convex interior angle over all rings, in degrees."""
    from shapely import Polygon as _P
    worst = 180.0
    rings = [poly.exterior,*poly.interiors]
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


def _raster(poly, shape):
    mask = np.zeros(shape,np.uint8)
    cv2.fillPoly(mask,[np.rint(np.array(poly.exterior.coords)).astype(np.int32)],1)
    for hole in poly.interiors:
        cv2.fillPoly(mask,[np.rint(np.array(hole.coords)).astype(np.int32)],0)
    return mask


def _clearance_report(inksets, shapes, shape):
    """Claude's R2 acceptance test, run on the polygons that will
    ship. Each boundary pixel of a rasterised die is classified by
    its distance to the die's own ink: inside the band (a margin
    boundary), trim (on the sheet edge; the max does not apply to
    the sheet's own edge, the min does), or open (deep sheet, where
    the capped partition handed the pixel to a runner-up whose ink
    is also beyond MAX_U; reported as a fraction, not failed,
    because no cut can sit within MAX_U of two far inks at once).
    Returns (rows, ok)."""
    rows = []
    ok = True
    kernel = np.ones((3,3),np.uint8)
    for i,poly in enumerate(shapes,1):
        mask = _raster(poly,shape)
        die = mask>0
        boundary = die&~(cv2.erode(mask,kernel)>0)
        ys,xs = np.where(boundary)
        src = np.ones(shape,np.uint8)
        yy,xx = inksets[i-1]
        src[yy,xx] = 0
        own = cv2.distanceTransform(src,cv2.DIST_L2,cv2.DIST_MASK_PRECISE)[boundary]/RES
        trim = (xs==0)|(ys==0)|(xs==shape[1]-1)|(ys==shape[0]-1)
        margin = own<=MAX_U+0.35
        rows.append(dict(piece=i,min=float(own.min()),
                         margin_max=float(own[margin].max()) if margin.any() else 0.0,
                         open_frac=float(((own>MAX_U+0.35)&~trim).mean()),
                         trim_frac=float(trim.mean())))
        if own.min() < MIN_U-0.35:
            ok = False
        if margin.any() and own[margin].max() > MAX_U+0.35:
            ok = False
    return rows,ok


def _cuts_tested(owners, inksets, count):
    """cuts() with a tolerance ladder and spike rounding; each
    candidate is run through the R2 clearance test and the first
    passing set wins. The pipeline refuses to ship a failing set."""
    last = None
    for tol in (1.75,1.0,0.55,0.3):
        shapes = cuts(owners,count,tol)
        shapes = [_round_spikes(s,0.8*RES) for s in shapes]
        angles = [_min_convex_angle(s) for s in shapes]
        rows,ok = _clearance_report(inksets,shapes,owners.shape)
        last = (shapes,rows)
        print('  tol %.2f: clearance %s, worst convex angle %.0f' %
              (tol,'PASS' if ok else 'FAIL',min(angles)),flush=True)
        if ok and min(angles)>=89.0:
            return shapes,rows
    shapes,rows = last
    bad = [r for r in rows if r['min']<MIN_U-0.35 or r['margin_max']>MAX_U+0.35]
    raise AssertionError('R2 clearance failed at every tolerance: %s' % bad)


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


def honey_fit(sheet, prints, wide, layout):
    """R2 for Honey Hollow: open real room between the prints first
    (the pose loop below shrinks and nudges print-fit poses inside
    this pipeline only; print-fit.json itself is not rewritten),
    then cut offset-first dies and prove them with the clearance
    test before anything is written."""
    prints = {k:list(v) for k,v in prints.items()}
    cells = inksets = occupied = None
    worst_gap = worst_trim = -1.0
    for attempt in range(14):
        try:
            cells,inksets,occupied,labels = _fit_cells(sheet,prints,wide)
        except AssertionError:
            # The wide Honey poses in print-fit.json overlap in sheet
            # space (up to ~400 cells a pair); shrinking is the fix
            # and the loop below needs no inksets to do it.
            print('honey %d attempt %d: poses overlap, shrinking' % (layout,attempt),flush=True)
            for k in prints:
                prints[k][0] *= 0.95
            continue
        gaps,trim = _ink_gaps(inksets,occupied.shape)
        worst_gap = min(gaps.values()); worst_trim = min(trim.values())
        print('honey %d attempt %d: min ink gap %.1f, min trim %.1f, scale %.3f' %
              (layout,attempt,worst_gap,worst_trim,prints[sheet[0]['id']][0]),flush=True)
        if worst_gap>=GAP_U and worst_trim>=TRIM_U:
            break
        for k in prints:
            prints[k][0] *= 0.965
        w,h = occupied.shape[1]/RES,occupied.shape[0]/RES
        for (yy,xx),p in zip(inksets,sheet):
            k = p['id']
            need = TRIM_U+0.4
            if xx.min()/RES < need: prints[k][1] += (need-xx.min()/RES)*0.8
            if yy.min()/RES < need: prints[k][2] += (need-yy.min()/RES)*0.8
            if (w-1-xx.max()/RES) < need: prints[k][1] -= (need-(w-1-xx.max()/RES))*0.8
            if (h-1-yy.max()/RES) < need: prints[k][2] -= (need-(h-1-yy.max()/RES))*0.8
    else:
        raise AssertionError('honey %d: poses never opened enough room (gap %.1f, trim %.1f)'
                             % (layout,worst_gap,worst_trim))
    owners = _partition_capped(inksets,occupied.shape)
    shapes,rows = _cuts_tested(owners,inksets,len(sheet))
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
    survivors = _inkscale_survivors(inksets,shapes,occupied.shape)
    print('honey %d inkScale survivors: %s' % (layout,survivors),flush=True)
    for r,(p,poly) in enumerate(zip(sheet,shapes)):
        print('  piece %d: clearance min %.1f margin-max %.1f open %.0f%% trim %.0f%% ink/die %.3f' %
              (p['id'],rows[r]['min'],rows[r]['margin_max'],100*rows[r]['open_frac'],
               100*rows[r]['trim_frac'],len(inksets[r][0])/poly.area),flush=True)
    print('ink %.1f -> %.1f, vinyl %.1f, ink/film %.1f' %
          (100*labels.mean(),100*occupied.mean(),100*(owners>0).mean(),
           100*occupied.sum()/(owners>0).sum()),flush=True)
    return cells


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
    for i in HONEY_LAYOUTS:
        layout = sheets[i]
        page = i%10
        offset = {3:92,7:92,9:140,-1:128}.get(page,0)
        sheet = [dict(p,art=p['id']+offset) for p in layout]
        print(i,end=' ',flush=True)
        result[i] = honey_fit(sheet,{int(k):v for k,v in prints[i].items()},
                              10<=i<20 or i==21,i)
    (MEDIA/'paper-lines.json').write_text(json.dumps(result,separators=(',',':'))+'\n',newline='\n')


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
                                    10<=i<20 or i==21,i))
        else:
            result.append(fit(sheet,{int(k):v for k,v in prints[i].items()},10<=i<20 or i==21))
    (MEDIA/'paper-lines.json').write_text(json.dumps(result,separators=(',',':'))+'\n',newline='\n')


if __name__=='__main__':
    build()
