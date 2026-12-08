"""Color roles. The same math lives in Swift (DressUpArt.swift: `Shades`). Keep them identical."""

def hx(h):
    h = h.lstrip('#'); return tuple(int(h[i:i+2], 16) / 255 for i in (0, 2, 4))

def to_hex(c):
    return '#' + ''.join(f"{max(0, min(255, round(v * 255))):02X}" for v in c)

INK = hx('#2E4057')

def mix(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))

def mul(a, k):
    return tuple(a[i] * k[i] for i in range(3))

def shade(c):   return mul(c, (0.91, 0.86, 0.80))
def light(c):   return mix(c, hx('#FDF8EE'), 0.48)
def deep(c):    return mul(c, (0.72, 0.65, 0.59))
def outline(c): return mix(mul(c, (0.66, 0.60, 0.54)), INK, 0.24)

def role(c, suffix):
    return {'': c, 's': shade(c), 'l': light(c), 'd': deep(c), 'o': outline(c)}[suffix]

SKIN = ['#FFEBE1', '#FFDCCB', '#F7C6A5', '#E9AE86', '#D69468', '#B47350', '#8E563B', '#6C402E']
HAIR = ['#2E3342', '#5B463B', '#8F5A3E', '#BA804F', '#DFB66A', '#F4E5BE', '#D97B48', '#B8544A',
        '#EBA4B4', '#D47B96', '#B3BCE2', '#7D8BC4', '#8FC4DF', '#5287B8', '#8EC7BA', '#54968A',
        '#D9D5CC', '#FAF4E8']
EYES = ['#7A503B', '#9D7B42', '#D4943A', '#5F9E6E', '#468C7D', '#4E9AA6', '#4E8EC0', '#74B3E0',
        '#7B89C4', '#D4829C', '#C2655E', '#7E8A99']
CLOTH = ['#FFFFFF', '#FDF5E4', '#FCE0D8', '#F3B397', '#E2857E', '#C2655E', '#EB8E70', '#F4BFA2',
         '#F2A45A', '#F4CF65', '#D9AE3B', '#A8D8C6', '#8CB88E', '#67946A', '#66A395', '#DCEEFB',
         '#74B3E0', '#2E4057', '#C9D0EE', '#8E9ED6', '#6B7BB5', '#A8825A', '#C8C2B8', '#3D4859']
