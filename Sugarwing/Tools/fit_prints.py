"""Fit ink to the shipped dies. Run after sculpt_cuts.py with scipy installed.
Only print-fit.json is written. Neither cut geometry nor deals are regenerated.
"""
import json

import numpy as np
from scipy.ndimage import binary_erosion
from scipy.optimize import linprog
from sculpt_cuts import MEDIA, silhouette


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
                result.append({p["id"]: fit(p) for p in sheet})
    (MEDIA / "print-fit.json").write_text(json.dumps(result, separators=(",", ":"))+"\n")


if __name__ == "__main__":
    build()
