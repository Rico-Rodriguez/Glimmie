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


def cuts(labels, count):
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
    shapes = coverage_simplify(shapes,1.75)
    assert all(s.geom_type=='Polygon' and s.is_valid for s in shapes)
    assert abs(sum(s.area for s in shapes)-union_all(shapes).area)<.01
    return shapes


def fit(sheet, prints, wide):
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
    owners = np.zeros_like(occupied)
    best = np.full_like(occupied,np.inf,dtype='f')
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
        dist = cv2.distanceTransform(1-ink,cv2.DIST_L2,cv2.DIST_MASK_PRECISE)
        width = np.ptp(np.where(ink)[1])+1
        eligible = inside & (dist<=width*.05)
        y,x = np.where(eligible)
        target = y+origin[1],x+origin[0]
        occupied[target] += ink[y,x]
        use = dist[y,x]<best[target]
        region = tuple(a[use] for a in target)
        owners[region] = i
        best[region] = dist[y[use],x[use]]
    assert occupied.max()==1, np.sum(occupied>1)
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
        result.append(fit(sheet,{int(k):v for k,v in prints[i].items()},10<=i<20 or i==21))
    (MEDIA/'paper-lines.json').write_text(json.dumps(result,separators=(',',':'))+'\n',newline='\n')


if __name__=='__main__':
    build()
