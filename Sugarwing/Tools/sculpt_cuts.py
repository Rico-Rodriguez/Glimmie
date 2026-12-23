"""Bake artwork-aware shared cuts. Run with Python 3.10+, numpy, opencv-python and shapely 2.1+.
The input layouts own IDs, print positions, neighbours and deal order. The app
only reads the resulting polygons, so there is no image analysis at launch.
"""
from collections import Counter
from functools import lru_cache
import json
from pathlib import Path

import cv2
import numpy as np
from shapely import Polygon, Point, union_all, coverage_simplify

HERE = Path(__file__).resolve().parent
MEDIA = HERE.parent / "Media"


@lru_cache(None)
def atlas(name):
    return cv2.imread(str(MEDIA / (name + ".webp")), cv2.IMREAD_UNCHANGED)


@lru_cache(None)
def print_cell(i):
    # Mirror Art.cut, including the touching cream borders in Honey Hollow.
    if i < 32:
        pixels = atlas("tea16" if i < 16 else "teafriends")
        cell = pixels.shape[1] / 4
        x, y = int((i % 4 + .5) * cell), int((i // 4 % 4 + .5) * cell)
        n = 318
        if i == 14:
            x, y, n = 777, 1087, 338
    elif i < 68:
        pixels = atlas(["pearl", "star", "berry"][(i - 32) // 12])
        j = (i - 32) % 12
        x, y, n = j % 3 * 362 + 181, j // 3 * 362 + 181, 396
    else:
        pixels = atlas("honey")
        j = i - 68
        x, y, n = j % 4 * 256 + 128, j // 4 * 256 + 128, 288
    padded = np.pad(pixels, ((n//2, n//2), (n//2, n//2), (0, 0)))
    return padded[y:y+n, x:x+n].copy()


@lru_cache(None)
def silhouette(i):
    mask = (print_cell(i)[:, :, 3] > 58).astype(np.uint8)
    n = len(mask)
    if i >= 68:
        j = i - 68
        yy, xx = np.indices(mask.shape) - 144
        mask[(abs(xx) >= 143) | (abs(yy) >= 143)] = 0
        if j in (6, 17, 20):
            mask[xx >= (131 if j == 6 else 128)] = 0
        if j in (7, 18, 21):
            mask[xx < (-125 if j == 7 else -128)] = 0
        if j == 8:
            mask[yy >= 130] = 0
        if j == 12:
            mask[yy < -126] = 0
    _, labels = cv2.connectedComponents(mask, connectivity=4)
    label = labels[n // 2, n // 2]
    assert label != 0, i
    return (labels == label).astype(np.uint8)


def clearance(sheet, w, h):
    occupied = np.zeros((h + 1, w + 1), np.uint8)
    for p in sheet:
        mask = silhouette(p["id"])
        half = mask.shape[0] / 2
        m = cv2.getRotationMatrix2D((half, half), -np.degrees(p["angle"]), p["d"] / (2 * half))
        m[:, 2] += np.array([p["x"], p["y"]]) - half
        occupied |= cv2.warpAffine(mask, m, (w + 1, h + 1), flags=cv2.INTER_NEAREST)
    return cv2.distanceTransform(1 - occupied, cv2.DIST_L2, cv2.DIST_MASK_PRECISE)


def fit_print(p, loop):
    # Work in the local frame of the printed illustration. Some original
    # bonus silhouettes straddle the seam. Translate first, then reduce
    # the print only if no nearby position fits inside the weld.
    mask = silhouette(p["id"])
    n = mask.shape[0]
    pad = n // 8
    half = n / 2 + pad
    x, y, d = p["x"], p["y"], p["d"]
    transform = cv2.getRotationMatrix2D((x,y), np.degrees(p["angle"]), n / d)
    transform[:,2] += [half-x,half-y]
    outline = loop @ transform[:,:2].T + transform[:,2]
    inside = np.zeros((n+2*pad, n+2*pad), np.uint8)
    cv2.fillPoly(inside, [np.rint(outline).astype(np.int32)], 1)
    inside = cv2.erode(inside, np.ones((7,7), np.uint8))
    if inside[pad:pad+n,pad:pad+n][mask != 0].all():
        return
    for size in range(n, int(n*.75), -2):
        art = cv2.resize(mask, (size,size), interpolation=cv2.INTER_NEAREST)
        missed = cv2.matchTemplate(1-inside, art, cv2.TM_CCORR)
        positions = np.argwhere(missed < .5)
        if not len(positions):
            continue
        shifts = positions[:,::-1] + size/2 - half
        dx, dy = shifts[np.argmin(np.sum(shifts**2,axis=1))]
        angle = p["angle"]
        p["x"] = round(x + (dx*np.cos(angle) - dy*np.sin(angle))*d/n, 3)
        p["y"] = round(y + (dx*np.sin(angle) + dy*np.cos(angle))*d/n, 3)
        p["d"] = round(d*size/n, 3)
        return
    raise ValueError(f'No room for print {p["id"]}')


def sculpt(sheet, w, h, seed):
    field = clearance(sheet, w, h)
    # Insert the same vertices in either traversal direction. Work in sheet
    # coordinates so that even a three-way junction has one physical position.
    def subdivide(p):
        a = np.array(p["line"]).reshape(-1, 2)
        b = np.roll(a, -1, axis=0)
        count = np.ceil(np.linalg.norm(a - b, axis=1) / 2.5).astype(int).clip(1)
        steps = np.arange(count.sum()) - np.repeat(count.cumsum() - count, count)
        return np.round(np.repeat(a, count, axis=0) + np.repeat((b-a)/count[:, None], count, axis=0)*steps[:, None], 5)

    paths = [subdivide(p) for p in sheet]
    points, inverse = np.unique(np.vstack(paths), axis=0, return_inverse=True)
    # Leave a weld around the printed character. Let the open spaces take
    # alternating wide shoulders and smaller hooked bays. The perimeter
    # cuts deeper where the print falls away, e.g. below a raised wing.
    k = np.sqrt(w * h / len(sheet)) / 170
    phase = seed * 2.39996
    def velocity(at):
        x, y = at.T
        air = cv2.remap(field, x.astype("f"), y.astype("f"), cv2.INTER_LINEAR).ravel()
        u, v = x / k, y / k
        dx = np.sin(v*.057 + .86*np.sin(u*.033) + phase) + .38*np.sin(v*.119 + u*.023)
        dy = np.sin(u*.061 + .77*np.sin(v*.026) - phase) + .36*np.sin(u*.137 - v*.031)
        radius = np.minimum(np.maximum(air - 4*k - 1, 0)*.98, 21*k)
        interior = np.column_stack([dx, dy]) / np.maximum(1, np.hypot(dx,dy))[:,None]
        rim = np.stack([x, w-x, y, h-y], axis=1)
        weight = np.maximum(0, 1 - rim / (62*k)) ** 2
        inward = weight @ np.array([[1,0],[-1,0],[0,1],[0,-1]])
        depth = np.minimum(air*1.24, 44*k)
        edge = inward * (depth / np.maximum(1, np.linalg.norm(inward,axis=1)))[:,None]
        return edge + interior * (radius * (1 - weight.max(axis=1)))[:,None]
    nodes = np.cumsum(list(map(len,paths)))[:-1]
    for strength in [1, .88, .75, .6, .45, .3]:
        # Small steps let the path bend around the art without folding
        # the material back onto itself at a tight corner.
        warped = points.copy()
        for _ in range(10):
            warped += strength * velocity(warped) / 10
        warped = np.round(warped, 3)
        loops = np.split(warped[inverse.ravel()], nodes)
        shapes = [Polygon(loop) for loop in loops]
        if not all(poly.is_valid and poly.contains(Point(p["x"],p["y"])) for poly,p in zip(shapes,sheet)):
            continue
        shapes = coverage_simplify(shapes, .65)
        loops = [np.asarray(p.exterior.coords)[:-1] for p in shapes]
        whole = union_all(shapes)
        if whole.geom_type != "Polygon" or whole.interiors or abs(whole.area - sum(s.area for s in shapes)) > .01:
            continue
        assert whole.bounds[0] >= 0 and whole.bounds[1] >= 0 and whole.bounds[2] <= w and whole.bounds[3] <= h
        assert whole.area > .85*w*h
        # A single boundary loop and exact paired interior segments.
        edges = Counter(tuple(sorted((a,b))) for s in shapes for a,b in zip(s.exterior.coords, list(s.exterior.coords)[1:]))
        assert max(edges.values()) == 2 and sum(c == 1 for c in edges.values()) == len(whole.exterior.coords)-1
        for p, loop in zip(sheet, loops):
            fit_print(p,loop)
            p["line"] = loop.ravel().tolist()
        print(f"{seed:2}  pieces {len(sheet):2}  strength {strength:.2f}  coverage {whole.area/(w*h):.1%}")
        return np.asarray(whole.exterior.coords)[:-1].ravel().tolist()
    raise ValueError(f"Invalid die on sheet {seed}")


if __name__ == "__main__":
    for name in ["cuts", "bonus"]:
        book = json.loads((HERE / "Layouts" / (name+".json")).read_text())
        book["rims"] = []
        for index, sheet in enumerate(book["sheets"]):
            w,h = (640,804) if index < len(book["deals"]) else (976,640)
            book["rims"].append(sculpt(sheet,w,h,index + (16 if name == "bonus" else 0)))
        (MEDIA / (name+".json")).write_text(json.dumps(book,separators=(",",":"))+"\n",encoding="utf8",newline="\n")
