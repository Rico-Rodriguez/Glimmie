"""Pack the artwork across the shipped layouts. Run after sculpt_cuts.py with scipy installed.
Writes print-fit.json and paper-lines.json. Keeps cut geometry and deals intact.
"""
import json

import numpy as np
from scipy.ndimage import binary_erosion
from scipy.optimize import linprog
from functools import lru_cache
from shapely import Polygon, contains_xy, prepare
from sculpt_cuts import MEDIA, silhouette, print_cell


@lru_cache(None)
def trimmed_contour(i):
    # Same exterior cream trim as Art.cut. Keep borderline pixels in
    # the fit to allow for differences in WebP decoding and premultiplication.
    cell = print_cell(i)
    mask = silhouette(i).astype(bool)
    r, d = (6, 4) if i >= 68 else (4, 3)
    kernel = np.zeros((2*r+1, 2*r+1), bool)
    for x, y in [(r,0),(0,r),(d,d),(-d,d)]:
        kernel[r+y,r+x] = kernel[r-y,r-x] = True
    fringe = (cell[:,:,:3].min(axis=2) >= 204) | (cell[:,:,3] <= 182)
    trimmed = mask & (~fringe | binary_erosion(mask, kernel))
    y, x = np.where(trimmed & ~binary_erosion(trimmed))
    return np.column_stack((x, y)) + .5 - len(mask)/2


def expand_print(p, fitted):
    # Reuse the optical center. Only enlarge until the first actual ink
    # contour approaches the existing cut, including concave corners.
    scale, dx, dy = fitted
    n = len(silhouette(p["id"]))
    c, s = np.cos(p["angle"]), np.sin(p["angle"])
    loop = np.array(p["line"]).reshape(-1,2) - [p["x"]+dx, p["y"]+dy]
    die = Polygon(loop @ np.array([[c,-s],[s,c]]) * (n/p["d"])).buffer(-1.05)
    prepare(die)
    x, y = trimmed_contour(p["id"]).T
    def fits(size):
        return contains_xy(die, x*size, y*size).all()
    assert fits(scale), p["id"]
    low, high = scale, scale*1.07
    for _ in range(14):
        mid = (low+high)/2
        if fits(mid):
            low = mid
        else:
            high = mid
    return [max(scale, np.floor(low*100000)/100000), dx, dy]


def fit(p):
    mask = silhouette(p["id"])
    n = len(mask)
    # Work in atlas pixels, with the print upright. Leave a little clearance
    # for bilinear filtering. Art.cut trims the extra cream bleed inside this.
    y, x = np.where(mask - binary_erosion(mask))
    ink = np.column_stack((x, y)) + .5 - n / 2
    loop = np.array(p["line"]).reshape(-1, 2)
    c, s = np.cos(p["angle"]), np.sin(p["angle"])
    rotation = np.array([[c, -s], [s, c]])
    a = (loop - [p["x"], p["y"]]) @ rotation * (n / p["d"])
    edge = np.roll(a, -1, axis=0) - a
    length = np.linalg.norm(edge, axis=1)
    tangent = edge / length[:, None]

    # For each contour pixel constrain the print against its closest segment.
    # Re-evaluate after each pass for concave cuts and newly exposed corners.
    # Allow optical centering of the ink only, within 4% of its print width.
    scale, offset = 1, np.zeros(2)
    best = None
    for _ in range(6):
        delta = (ink * scale + offset)[:, None, :] - a
        along = np.einsum('ijk,jk->ij', delta, tangent).clip(0, length)
        diff = delta - along[:, :, None] * tangent
        distance = np.einsum('ijk,ijk->ij', diff, diff)
        closest = distance.argmin(axis=1)
        row = np.arange(len(ink))
        gap = np.sqrt(distance[row, closest])
        direction = diff[row, closest] / np.maximum(.001, gap[:, None])
        # A closest point can be a reflex vertex, so use parity for the sign.
        dx, dy = delta[:, :, 0], delta[:, :, 1]
        crosses = (dy > 0) != (dy > edge[:, 1])
        right = (dx * edge[:, 1] < dy * edge[:, 0]) == (edge[:, 1] > 0)
        sign = 2 * ((crosses & right).sum(axis=1) % 2) - 1
        if (gap * sign).min() > 1.15 and (best is None or scale > best[0]):
            best = scale, offset
        direction *= sign[:, None]
        radial = (direction * ink).sum(axis=1)
        bound = gap * sign - 1.45 - radial * scale - direction @ offset
        result = linprog([-1, 0, 0], -np.column_stack((radial, direction)), bound,
                         bounds=[(1, 1.20)] + [(-.04*n, .04*n)]*2)
        if not result.success or np.linalg.norm(result.x - [scale, *offset]) < .0001:
            break
        scale, offset = result.x[0], result.x[1:]
    assert best and best[0] > 1, p["id"]
    scale, offset = best
    dx, dy = offset @ rotation.T * (p["d"] / n)
    return [round(scale, 5), round(dx, 3), round(dy, 3)]


def pack(sheet, initial, wide):
    """Recompose the sheet on its physical page. Keep the original slots as
    anchors, but fit the ink against nearby ink independently of the dies.

    Each transform is a similarity (a*x-b*y, b*x+a*y) plus translation.
    This lets a fin tuck under a wing without stretching either drawing.
    """
    from scipy.spatial import cKDTree, ConvexHull
    from shapely import Point

    field = np.array([976 if wide else 640, 640])
    ratio = 1 if wide else 640/804
    n = len(sheet)
    centers, local, sides = [], [], []
    for p in sheet:
        scale, dx, dy = initial[p["id"]][:3]
        c, s = np.cos(p["angle"]), np.sin(p["angle"])
        side = p["d"]*scale*ratio
        centers.append([p["x"]+dx, (p["y"]+dy)*ratio])
        local.append(trimmed_contour(p["id"]) @ np.array([[c,s],[-s,c]]) *
                     (side / len(silhouette(p["id"]))))
        sides.append(side)
    centers = np.array(centers)
    widths = np.array([np.ptp(v[:,0]) for v in local])
    rows, rhs, bounds, cost = [], [], [], []
    def constrain(i, a, limit, j=None, b=None):
        row = np.zeros((n,7))
        row[i,:len(a)] = a
        if j is not None:
            row[j,:len(b)] = b
        rows.append(row.ravel())
        rhs.append(limit)

    def projection(pt, axis):
        x,y = pt
        u,v = axis
        return [x*u+y*v, x*v-y*u, u, v]

    for i, side in enumerate(sides):
        travel = side*.19
        bounds.extend([(0,.48),(-.33,.33)]+[(-travel,travel)]*2+[(0,None)]*3)
        cost.extend([-1,0,0,0,.03,.10/side,.10/side])
        for axis in np.eye(3):
            for sign in [-1,1]:
                constrain(i,[0,*(sign*axis),*-axis],0)
        # Only extreme points can cross a page boundary under a similarity.
        for point in local[i][ConvexHull(local[i]).vertices]:
            for axis in np.eye(2):
                for sign in [-1,1]:
                    room = ((field if sign>0 else 0)-centers[i]-point)@(sign*axis)
                    if room < side*.7:
                        constrain(i,projection(point,sign*axis),max(0,room-2))

    state = np.zeros((n,7))
    clearance = {}
    for step in range(40):
        clouds = []
        for i,(a,b,x,y,*_) in enumerate(state):
            clouds.append(local[i] @ [[1+a,b],[-b,1+a]] + centers[i] + [x,y])
        trees = [cKDTree(v) for v in clouds]
        count = 0
        for i, cloud in enumerate(clouds):
            for j in range(i):
                reach = max(widths[i],widths[j])*(.32 if step==0 else .085)
                if (np.maximum(trees[i].mins-trees[j].maxes, trees[j].mins-trees[i].maxes)>reach).any():
                    continue
                distances, indices = trees[j].query(cloud, distance_upper_bound=reach)
                gap = distances.min()
                if not np.isfinite(gap):
                    continue
                target = min(widths[i],widths[j])*.022 + 1.0
                margin = clearance.setdefault((i,j), min(target,gap) if step == 0 else target)
                if step and gap >= margin-.001:
                    continue
                # Each added plane projects a pair of ink samples onto their
                # initial separation. Recheck all concavities after the move.
                selected = []
                for u in np.argsort(distances):
                    if distances[u] > min(reach, gap + .075*widths[i]):
                        break
                    if any(np.linalg.norm(cloud[u]-cloud[k]) < .04*widths[i] for k in selected):
                        continue
                    selected.append(u)
                    v = indices[u]
                    delta = centers[j]-centers[i]+local[j][v]-local[i][u]
                    length = np.linalg.norm(delta)
                    normal = delta/length
                    constrain(i,projection(local[i][u],normal),max(0,length-margin),
                              j,projection(local[j][v],-normal))
                    count += 1
        if step and not count:
            break
        from scipy.sparse import csr_matrix
        solution = linprog(cost,csr_matrix(rows),rhs,bounds=bounds)
        assert solution.success, solution.message
        state = solution.x.reshape(n,7)
    else:
        raise ValueError("Unresolved print contact")
    result = {}
    for i,p in enumerate(sheet):
        a,b,dx,dy = state[i,:4]
        x,y = centers[i]+[dx,dy]
        angle = p["angle"]+np.arctan2(b,1+a)
        side = sides[i]*np.hypot(1+a,b)
        assert Polygon(np.array(p["line"]).reshape(-1,2)).contains(Point(x,y/ratio)), p["id"]
        result[p["id"]] = [round(side/p["d"],6),round(x-p["x"],3),
                           round(y-p["y"]*ratio,3),round(angle,6)]
    return result


def seams(sheet, prints, wide):
    """Build the shared edges used by the renderer, hit testing and joins.
    The original cut IDs still own the saved progress and deal order.
    """
    import cv2
    from scipy.ndimage import binary_fill_holes
    from shapely import Point, linestrings, polygonize, coverage_simplify, union_all

    w, h = (976,640) if wide else (640,640)
    pitch = np.sqrt(w*h/len(sheet))
    labels = np.zeros((h,w), np.int32)
    nearest = np.full((h,w), np.inf)
    for i,p in enumerate(sheet,1):
        idx = p["id"]
        scale, dx, dy, angle = prints[idx]
        n = len(silhouette(idx))
        cell = np.zeros((n,n), np.uint8)
        x, y = (trimmed_contour(idx)+n/2).astype(int).T
        cell[y,x] = 1
        cell = binary_fill_holes(cell).astype(np.uint8)
        half = (n-1)/2
        m = cv2.getRotationMatrix2D((half,half), -np.degrees(angle), p["d"]*scale/n)
        m[:,2] += [p["x"]+dx-half-.5, p["y"]*(1 if wide else 640/804)+dy-half-.5]
        ink = cv2.warpAffine(cell,m,(w,h),flags=cv2.INTER_NEAREST)
        # A subpixel touch can round to one shared grid sample.
        assert np.count_nonzero((nearest == 0) & (ink > 0)) <= 1, idx
        distance = cv2.distanceTransform(1-ink,cv2.DIST_L2,cv2.DIST_MASK_PRECISE)
        labels[distance < nearest] = i
        nearest = np.minimum(nearest,distance)

    # Reserve the largest pockets for small illustrated companions. Each
    # belongs to an adjacent piece and travels with it through pickup, joins
    # and seating. Exclude the sheet margin and closely spaced pinholes.
    yy,xx = np.indices(labels.shape)
    inset = np.minimum.reduce([xx,yy,w-1-xx,h-1-yy])
    available = np.minimum(inset,nearest)
    accents = [[] for _ in sheet]
    origin = labels.copy()
    for rank in range(min(len(sheet),12)):
        y,x = np.unravel_index(available.argmax(),available.shape)
        room = available[y,x]
        if room < max(17,pitch*.139):
            break
        owner = int(origin[y,x])
        radius = int(room-max(3,pitch*.021))
        accents[owner-1].append(dict(x=int(x),y=int(y),radius=radius,rank=rank))
        # Use the full silhouette when routing the joint around a companion.
        dist = np.hypot(xx-x,yy-y)
        labels[dist-radius < nearest] = owner
        nearest = np.minimum(nearest,np.maximum(0,dist-radius))
        available = np.minimum(available,dist-radius)
        available[dist < max(pitch*.42,room*1.85)] = 0
        available[origin==owner] = 0

    # Follow the outer prints but keep one continuous playable field.
    labels[nearest > pitch*.054 + inset*1.42] = 0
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
    pieces = coverage_simplify(pieces,1.9)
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
    for p,loop,shape,details in zip(sheet,loops,shapes,accents):
        links = [q["id"] for q,other in zip(sheet,shapes)
                 if q != p and shape.intersection(other).length > 0]
        for detail in details:
            center = Point(detail["x"],detail["y"])
            assert shape.contains(center) and shape.exterior.distance(center) >= detail["radius"]-1, (p["id"],detail)
        result[p["id"]] = dict(line=loop.ravel().tolist(),links=links,accents=details)
    return result


def build():
    volumes = [json.loads((MEDIA / (name + ".json")).read_text()) for name in ("cuts", "bonus")]
    result, lines = [], []
    for orientation in range(2):
        for volume in volumes:
            n = len(volume["deals"])
            for sheet in volume["sheets"][orientation*n:(orientation+1)*n]:
                seed = {p["id"]: expand_print(p, fit(p)) for p in sheet}
                result.append(pack(sheet, seed, orientation))
                lines.append(seams(sheet, result[-1], orientation))
    for name, data in [("print-fit",result), ("paper-lines",lines)]:
        (MEDIA/(name+".json")).write_text(json.dumps(data,separators=(",",":"))+"\n",newline="\n")


if __name__ == "__main__":
    build()
