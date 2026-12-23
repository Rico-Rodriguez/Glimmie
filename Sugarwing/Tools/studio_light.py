"""Bake linear, half-float latitude-longitude lighting for Sugarwing.
Levels 0...5 store the room filtered by GGX lobes for perceptual roughness
0...1. Level 6 stores cosine-weighted irradiance / pi. Only NumPy is needed.
"""
from pathlib import Path
import numpy as np


def room(d):
    # +Y down, +Z toward the viewer. A maple table, cool ceiling,
    # a tilted two-pane softbox and a long warm reflected strip.
    x,y,z = d.T
    floor = np.clip(0.5-4*z,0,1)[:,None]
    sky = np.array([.57,.62,.70])-.12*y[:,None]
    light = sky*(1-floor)+[.40,.215,.115]*floor
    for center,extent,energy in [
        ((-.58,-.77,1),(.29,.19),(8,7.7,7.25)),
        ((.86,.02,.48),(.055,.7),(4.5,5,6.1)),
        ((-.9,.14,.23),(.10,.5),(2.7,2.1,1.6)),
    ]:
        normal = np.array(center)/np.linalg.norm(center)
        u = np.cross([0,1,0],normal)
        u /= np.linalg.norm(u)
        v = np.cross(normal,u)
        t = np.maximum(1e-6,d@normal)
        a,b = (d@u)/t,(d@v)/t
        inside = (np.abs(a)<extent[0]) & (np.abs(b)<extent[1])
        if extent[0]>.2:
            inside &= np.abs(a)>.012
        light += inside[:,None]*energy
    return light


def bake(level):
    w,h = 256>>level,128>>level
    y,x = np.indices((h,w)).reshape(2,-1)+.5
    theta = (x/w-.5)*2*np.pi
    phi = (y/h-.5)*np.pi
    tangent = np.stack([np.cos(theta),0*x,-np.sin(theta)],axis=1)
    normal = np.stack([np.sin(theta)*np.cos(phi),np.sin(phi),np.cos(theta)*np.cos(phi)],axis=1)
    bitangent = np.cross(normal,tangent)
    if not level:
        return room(normal)
    total = np.zeros_like(normal)
    weight = 0
    count = 1 << (7+level)
    for i in range(count):
        t = (i+.5)/count
        angle = 2*np.pi*int(f"{i:016b}"[::-1],2)/65536
        if level==6:
            z = np.sqrt(1-t)
            k = 1
        else:
            z = 2*(1-t)/(1+((level/5)**4-1)*t)-1
            if z<=0:
                continue
            k = z
        xy = np.cos(angle)*tangent+np.sin(angle)*bitangent
        total += k*room(np.sqrt(1-z*z)*xy+z*normal)
        weight += k
    return total/weight


if __name__=="__main__":
    with (Path(__file__).resolve().parents[1]/"Media"/"studio.ibl").open("wb") as out:
        for level in range(7):
            rgb = bake(level)
            assert np.all(np.isfinite(rgb)) and rgb.min()>=0
            np.column_stack([rgb,np.ones(len(rgb))]).astype("<f2").tofile(out)
