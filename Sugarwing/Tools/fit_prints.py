"""Fit ink to the shipped dies. Run after sculpt_cuts.py with scipy installed.
Only print-fit.json is written. Neither cut geometry nor deals are regenerated.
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


def build():
    volumes = [json.loads((MEDIA / (name + ".json")).read_text()) for name in ("cuts", "bonus")]
    result = []
    for orientation in range(2):
        for volume in volumes:
            n = len(volume["deals"])
            for sheet in volume["sheets"][orientation*n:(orientation+1)*n]:
                result.append({p["id"]: expand_print(p, fit(p)) for p in sheet})
    (MEDIA / "print-fit.json").write_text(json.dumps(result, separators=(",", ":"))+"\n", newline="\n")


if __name__ == "__main__":
    build()
