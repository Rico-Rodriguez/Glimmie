"""Rebuild fitted WebPs and paired shoulder lights from the album subjects.

Run from Sugarwing with python Tools/sticker_prints.py [--write].
Requires Pillow, NumPy, OpenCV, and Swift for the actual production contours.
Set SWIFT to a WSL Swift executable on Windows. No cut data is written.
"""
import argparse
import base64
from concurrent.futures import ThreadPoolExecutor
from functools import lru_cache
import json
import math
import os
from pathlib import Path
import subprocess

import cv2 as cv
import numpy as np
from PIL import Image

cv.setNumThreads(1)
MEDIA = Path("Media")
ATLAS = "garden parlor tide voyage meadow matinee afterparty nightline moonbay midway sideshow snackbar tour-cast".split()
subjects = json.loads((MEDIA/"subjects.json").read_bytes())
lines = json.loads((MEDIA/"paper-lines.json").read_bytes())
tour = json.loads((MEDIA/"tour-placements.json").read_bytes())
hand = json.loads((MEDIA/"Hand/index.json").read_bytes())
catalog = json.loads((MEDIA/"Fitted/index.json").read_bytes())


def geometry():
    """Use the app's padding and shared edge smoothing. Export both masks."""
    src = Path("Sources")
    book = (src/"Book.swift").read_text(encoding="utf8")
    press = (src/"Press.swift").read_text(encoding="utf8")
    program = ("import Foundation\n" + book[book.index("extension CGFloat"):book.index("struct Cut:")]
               + press[press.index("private enum Rim"):press.index("final class Well")]
               + (src/"VinylContour.swift").read_text(encoding="utf8") + """
struct Cell: Decodable { let die:[[CGFloat]] }
let data = try Data(contentsOf: URL(fileURLWithPath:"Media/paper-lines.json"))
let sheets = try JSONDecoder().decode([[Int:Cell]].self, from:data)
var paths = [[[Int:[CGFloat]]]]()
for (i,sheet) in sheets.enumerated() {
    let wide = (10..<20).contains(i) || i == 21
    let die = sheet.mapValues { cell in
        i == 8 || i == 18 ? cell.die[0] : Rim.contour(cell.die[0],wide:wide,sheet:i)
    }
    paths.append([die, VinylContour.sheet(die)])
}
FileHandle.standardOutput.write(try JSONEncoder().encode(paths))
""")
    build = Path("build")
    build.mkdir(exist_ok=True)
    script = build/"print-contours.swift"
    script.write_text(program,encoding="utf8")
    command = ["wsl","-e"] if os.name == "nt" else []
    return json.loads(subprocess.check_output(command+[os.environ.get("SWIFT","swift"),script.as_posix()]))


@lru_cache(None)
def atlas(index):
    return Image.open(MEDIA/(ATLAS[index]+".png")).convert("RGBA")


@lru_cache(None)
def subject(art):
    """Mirror Art.cut, including the transparent gutter around Tour cells."""
    cell = subjects[art]
    x,y,n = (cell[field] for field in ("x","y","side"))
    pixels = np.array(atlas(cell["atlas"]).crop((x,y,x+n,y+n)))
    if cell["atlas"] != 12:
        _, labels = cv.connectedComponents((pixels[:,:,3]>=48).astype("uint8"))
        seed = labels.flat[cell["seed"]]
        assert seed
        pixels[labels!=seed] = 0
    pixels = pixels.astype("float32")
    pixels[:,:,:3] *= pixels[:,:,3:4]/255
    return pixels


def frame(layout, slot, paths):
    raw, smooth = (np.reshape(p[slot],(-1,2)) for p in paths[layout])
    lo = raw.min(0)
    size = np.ptp(raw,0)
    edge = max(size)
    return lo,edge,size/edge,[(p-lo)/edge for p in (raw,smooth)]


def masks(rings, shape, tier):
    result = []
    for ring in rings:
        mask = np.zeros(shape,"uint8")
        cv.fillPoly(mask,[np.rint((ring*tier-.5)*16).astype("int32")],1,shift=4)
        result.append(mask)
    return result


def mesh(layout,slot,lo,edge,xy):
    cell = lines[layout][slot]
    if layout in [7,17]:
        box = tour[str(layout)][slot]
        return (xy*edge+lo-box[:2])/box[2:]+.5
    grid = np.frombuffer(base64.b64decode(cell["uv"]),"<i2").reshape(49,49,2)/16384
    box = cell["box"]
    p = ((xy*edge+lo-box[:2])/box[2]+.5)*48
    # Bilinear interpolation at full precision to keep the dark outline smooth.
    i,j = np.clip(p.astype(int),0,47).transpose(2,0,1)
    u,v = (p-np.stack((i,j),-1)).transpose(2,0,1)[:,:,:,None]
    a = grid[j,i]*(1-u)+grid[j,i+1]*u
    b = grid[j+1,i]*(1-u)+grid[j+1,i+1]*u
    return a*(1-v)+b*v


def sample(pixels, uv):
    return cv.remap(pixels,(uv*len(pixels)-.5).astype("float32"),None,cv.INTER_LINEAR)


def field(mask):
    padded = np.pad(mask,1)
    return (cv.distanceTransform(padded,cv.DIST_L2,5)
            - cv.distanceTransform(1-padded,cv.DIST_L2,5))[1:-1,1:-1]


def grid(width,height,tier):
    return (np.dstack(np.meshgrid(np.arange(width),np.arange(height))).astype("float32")+.5)/tier


def register(layout,slot,paths):
    # Move and turn the original subject as one piece. Require a printable
    # rim inside both the logical cut and its visually rounded counterpart.
    lo,edge,size,rings = frame(layout,slot,paths)
    pixels = subject(lines[layout][slot]["art"])
    t = 256
    w,h = np.ceil(size*t).astype(int)
    uv = mesh(layout,slot,lo,edge,grid(w,h,t))
    raw,smooth = masks(rings,(h,w),t)
    ink = (sample(pixels,uv)[:,:,3]>=48).astype("uint8")
    outlines = cv.findContours(ink,cv.RETR_EXTERNAL,cv.CHAIN_APPROX_NONE)[0]
    points = np.vstack(outlines).reshape(-1,2)
    center = (points.min(0)+points.max(0))/2
    points = (points-center).astype("float32")
    clearance = field(raw & smooth)
    honey = layout in (8,18)
    cap = min(1.24,math.sqrt((.69 if honey else .79)*raw.sum()/ink.sum()))
    margin = min(size)*t*(.018 if ink.sum()/raw.sum() < .42 else .030)
    if honey:
        margin = min(margin,max(3.5,float(clearance[ink>0].min())))
    angles = np.deg2rad([0,4,-4,9,-9,16,-16,30,-30,90,-90,180])
    shifts = np.arange(-12,13,3)
    theta,dx,dy = np.meshgrid(angles,shifts,shifts)
    theta = theta.ravel()
    c,s = np.cos(theta),np.sin(theta)
    matrix = np.stack((c,-s,s,c),1).reshape(-1,2,2).astype("float32")
    centers = (center+np.stack((dx.ravel(),dy.ravel()),1)).astype("float32")

    def fit(indices,outline):
        v = outline @ matrix[indices].transpose(0,2,1)
        anchor = centers[indices,None,:]
        low,high = np.zeros(len(indices),"float32"),np.full(len(indices),cap,"float32")
        for _ in range(9):
            scale = (low+high)*.5
            pos = v*scale[:,None,None]+anchor
            distance = cv.remap(clearance,pos,None,cv.INTER_LINEAR,borderValue=-1)
            ok = distance.min(1)>=margin
            low[ok],high[~ok] = scale[ok],scale[~ok]
        return low

    # Rank coarse samples, then check every contour pixel of the finalists.
    score = fit(np.arange(len(theta)),points[::max(1,len(points)//64)])
    bias = .01*np.abs(theta)+.0004*np.hypot(dx.ravel(),dy.ravel())
    best = np.unique(np.r_[np.argsort(score-bias)[-24:],np.argmin(bias)])
    # Give selected tumbling characters and props a quarter or half turn
    # when their existing cut admits it without appreciable loss of scale.
    tumble = {4,11,26,118,120,38,44,53,67,130,151,134,147,127,142,126,
              73,89,224,188,213,230,215,194,3,27,13,109,94,34,46,63,
              159,146,145,133,157,85,88,209,228,211,216,162,163}
    if lines[layout][slot]["art"] in tumble:
        turns = np.flatnonzero(abs(theta)>1)
        best = np.unique(np.r_[best,turns[np.argsort(score[turns])[-10:]]])
        bias[turns] -= .075
    scales = fit(best,points)
    index = np.argmax(scales-bias[best])
    k = best[index]
    inverse = matrix[k]/scales[index]
    offset = ((center+.5)-(centers[k]+.5)@inverse)/t
    return pixels,lo,edge,size,rings,inverse,offset


def render(layout,slot,fit,tier):
    pixels,lo,edge,size,rings,inverse,offset = fit
    w,h = np.ceil(size*tier-1e-6).astype(int)
    xy = grid(w,h,tier) @ inverse + offset
    rgba = sample(pixels,mesh(layout,slot,lo,edge,xy))
    rgba[:,:,:3] *= 255/np.maximum(1,rgba[:,:,3:])
    raw,smooth = masks(rings,(h,w),tier)
    # Transparent gutter protects both the hit contour and the smoothed roll.
    safe = cv.erode(raw & smooth,np.ones((5,5),"uint8"),borderType=cv.BORDER_CONSTANT,borderValue=0)
    escaped = np.count_nonzero((rgba[:,:,3] >= 48) & (safe == 0))
    assert not escaped,(layout,slot,tier,escaped)
    rgba[:,:,3] *= safe
    ratio = np.count_nonzero(rgba[:,:,3]>=48)/np.array([raw.sum(),smooth.sum()])
    return rgba.clip(0,255).astype("uint8"),ratio


def lights(image):
    # A grazing reflection anchored to the actual subject, not the paper edge.
    h,w = image.shape[:2]
    scale = 192/max(h,w)
    alpha = cv.resize(image[:,:,3],(round(w*scale),round(h*scale)),interpolation=cv.INTER_AREA)
    depth = field((alpha>=128).astype("uint8"))
    dy,dx = np.gradient(cv.GaussianBlur(depth,(0,0),1.8))
    roll = np.exp(-((depth-3.5)/2.4)**2) * np.minimum(1,np.maximum(0,depth)/2)
    for sign in [1,-1]:
        shine = np.clip((sign*.72*dx+.69*dy)*roll,0,1)
        layer = np.full((*shine.shape,4),(255,246,221,0),"uint8")
        layer[:,:,3] = np.rint(shine*218)
        yield Image.fromarray(layer)


def export(item):
    layout,slot,paths,write = item
    key = f"{layout}-{slot}"
    directory = MEDIA/("Hand" if key in hand else "Fitted")
    entry = hand.get(key,catalog.get(key))
    assert entry["art"] == lines[layout][slot]["art"]
    fit = register(layout,slot,paths)
    results = []
    for tier in entry["tiers"]:
        rgba,ratio = render(layout,slot,fit,tier)
        lower,upper = (.5,.72) if layout in (8,18) else (.35,.76)
        assert ratio.min()>=lower and ratio.max()<=upper,(key,tier,ratio)
        file = directory/f"{key}-{tier}.webp"
        if write:
            Image.fromarray(rgba).save(file,quality=94,method=4)
        else:
            saved = np.array(Image.open(file).convert("RGBA"))
            assert np.array_equal(rgba[:,:,3],saved[:,:,3]),file
        results.append(ratio)
    for side,image in zip("lr",lights(rgba)):
        file = directory/f"{key}-{side}.png"
        if write:
            image.save(file)
        else:
            assert np.array_equal(image,Image.open(file)),file
    return results


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write",action="store_true",help="regenerate pigment and shoulder maps")
    args = parser.parse_args()
    paths = geometry()
    with ThreadPoolExecutor(6) as pool:
        for i,sheet in enumerate(lines):
            rows = pool.map(export,[(i,k,paths,args.write) for k in sheet])
            values = np.vstack(list(rows))
            print(f"Layout {i}: {len(values)} tiers, {values.min():.2%} to {values.max():.2%}",flush=True)
