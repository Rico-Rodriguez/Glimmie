#!/usr/bin/env python3
"""Generate crisp, dense, saturated flat Bluey picture-book Retina PNG plates
for Water Paint Reveal (10 scenes x wet + dry) and Window Fog (3 scenes).

Outputs:
  - App/Resources/Games/WaterPaint/wp-<id>-wet.png (1920x1200, 16:10 full-bleed)
  - App/Resources/Games/WaterPaint/wp-<id>-dry.png (1920x1200, pixel-registered watercolor paper sketch)
  - App/Resources/Games/WindowFog/wf-<id>.png      (2160x1200, 18:10 full-bleed)

Design system: Glimmie Sunlit Storybook / flat Bluey picture-book:
  - Zero near-black ink (warm navy #2E4057 & cocoa #5C443B rounded strokes)
  - Saturated warm palette, crisp two-plane tonal shading, grounded shadows
  - Big, charming, uncropped heroes inside the cross-device safe viewport
"""
import math
import subprocess
import tempfile
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
WP_OUT = ROOT / "App/Resources/Games/WaterPaint"
WF_OUT = ROOT / "App/Resources/Games/WindowFog"

# Warm Sunlit Storybook / Bluey palette (ZERO near-black!)
INK = "#2E4057"
COCOA = "#5C443B"
WARM_LINE = "#7A5B4B"
CREAM = "#FFF8EC"
OAT = "#F6EBD6"
PAPER = "#FAF3E3"


def hex_to_rgb(h: str):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def rgb_to_hex(r: float, g: float, b: float) -> str:
    return "#{:02X}{:02X}{:02X}".format(
        max(0, min(255, int(round(r)))),
        max(0, min(255, int(round(g)))),
        max(0, min(255, int(round(b)))),
    )


def dry_fill(color: str) -> str:
    """Convert a wet pigment color into a tactile warm dry watercolor-paper tone."""
    if not color or color == "none" or color.startswith("url("):
        return color
    r, g, b = hex_to_rgb(color)
    lum = (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255.0
    # Warm ivory paper base (#FAF3E3) with gentle sepia-parchment value separation
    # so the child clearly reads the illustration without spoiling wet colors.
    t = 0.06 + (1.0 - lum) * 0.16
    pr, pg, pb = 250.0, 243.0, 227.0
    sr, sg, sb = 198.0, 179.0, 154.0
    # Mix a tiny whisper (7%) of original hue for organic paper warmth
    rr = pr * (1 - t) + sr * t
    gg = pg * (1 - t) + sg * t
    bb = pb * (1 - t) + sb * t
    return rgb_to_hex(rr * 0.93 + r * 0.07, gg * 0.93 + g * 0.07, bb * 0.93 + b * 0.07)


OUTLINE_COLORS = {INK, COCOA, WARM_LINE, "#8E7A6B", "#485B8C", "#D67C9A", "#5BBBC6", "#6AC4CC", "#BC4274", "#774C9E", "#CA5B7B"}


def dry_stroke(color: str, sw: float = 4.0) -> str:
    if not color or color == "none":
        return "none"
    # Thick colored strokes (arms, sashes, rainbow bands, grass blades) represent
    # painted fills rather than ink outlines, so tint them like dry paper fills.
    if sw >= 9.5 and color not in OUTLINE_COLORS:
        return dry_fill(color)
    if color not in OUTLINE_COLORS and sw >= 6.0:
        return dry_fill(color)
    return "#836E5C"


class Art:
    """SVG builder supporting synchronized wet and dry watercolor-paper plates."""

    def __init__(self, w: int, h: int, dry: bool = False):
        self.w = w
        self.h = h
        self.dry = dry
        self.defs = []
        self.items = []

    def f(self, color: str) -> str:
        return dry_fill(color) if self.dry else color

    def s(self, color: str, sw: float = 4.0) -> str:
        return dry_stroke(color, sw) if self.dry else color

    def add_def(self, snippet: str):
        self.defs.append(snippet)

    def raw(self, snippet: str):
        self.items.append(snippet)

    def _style(self, fill, stroke, sw, opacity):
        parts = []
        if fill is not None:
            parts.append(f'fill="{self.f(fill)}"')
        if stroke and stroke != "none":
            parts.append(f'stroke="{self.s(stroke, sw)}" stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round"')
        if opacity < 1.0:
            parts.append(f'opacity="{opacity:.3f}"')
        return " ".join(parts)

    def rect(self, x, y, w, h, fill, rx=0, stroke=None, sw=4, opacity=1.0):
        st = self._style(fill, stroke, sw, opacity)
        r_attr = f' rx="{rx}"' if rx else ""
        self.items.append(f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}"{r_attr} {st}/>')

    def ellipse(self, cx, cy, rx, ry, fill, stroke=None, sw=4, opacity=1.0, rot=0):
        st = self._style(fill, stroke, sw, opacity)
        tr = f' transform="rotate({rot:.1f} {cx:.1f} {cy:.1f})"' if rot else ""
        self.items.append(f'<ellipse cx="{cx:.1f}" cy="{cy:.1f}" rx="{rx:.1f}" ry="{ry:.1f}" {st}{tr}/>')

    def circle(self, cx, cy, r, fill, stroke=None, sw=4, opacity=1.0):
        self.ellipse(cx, cy, r, r, fill, stroke=stroke, sw=sw, opacity=opacity)

    def path(self, d, fill="none", stroke=None, sw=4, opacity=1.0, transform=None):
        st = self._style(fill, stroke, sw, opacity)
        tr = f' transform="{transform}"' if transform else ""
        self.items.append(f'<path d="{d}" {st}{tr}/>')

    def poly(self, pts, fill, stroke=None, sw=4, opacity=1.0):
        d = "M " + " L ".join(f"{x:.1f} {y:.1f}" for x, y in pts) + " Z"
        self.path(d, fill=fill, stroke=stroke, sw=sw, opacity=opacity)

    def grad_sky(self, gid: str, top: str, mid: str, bot: str):
        self.add_def(
            f'<linearGradient id="{gid}" x1="0" y1="0" x2="0" y2="1">'
            f'<stop offset="0%" stop-color="{self.f(top)}"/>'
            f'<stop offset="58%" stop-color="{self.f(mid)}"/>'
            f'<stop offset="100%" stop-color="{self.f(bot)}"/>'
            f'</linearGradient>'
        )
        self.rect(-10, -10, self.w + 20, self.h + 20, f"url(#{gid})")

    def dry_paper_texture(self):
        if not self.dry:
            return
        for i in range(90):
            x = ((i * 197 + 43) % self.w)
            y = ((i * 131 + 29) % self.h)
            rx = 18 + (i % 5) * 9
            ry = 11 + (i % 4) * 6
            col = "#E7D7BC" if i % 2 == 0 else "#FFFDF6"
            self.items.append(
                f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="{col}" opacity="0.16"/>'
            )

    def to_svg(self) -> str:
        defs_str = f"<defs>{''.join(self.defs)}</defs>" if self.defs else ""
        return (
            f'<svg xmlns="http://www.w3.org/2000/svg" width="{self.w}" height="{self.h}" '
            f'viewBox="0 0 {self.w} {self.h}">{defs_str}{"".join(self.items)}</svg>'
        )


# ---------------------------------------------------------------------------
# Reusable Bluey / Sunlit Storybook Picture-Book Primitives
# ---------------------------------------------------------------------------

def draw_sun(a: Art, cx, cy, r, core="#FFE26A", rim="#FFC442", glow="#FFF4C2"):
    a.circle(cx, cy, r * 1.65, glow, opacity=0.22 if not a.dry else 0.12)
    a.circle(cx, cy, r * 1.30, glow, opacity=0.35 if not a.dry else 0.16)
    for i in range(12):
        ang = i * math.tau / 12
        x1 = cx + math.cos(ang) * (r * 1.12)
        y1 = cy + math.sin(ang) * (r * 1.12)
        x2 = cx + math.cos(ang) * (r * 1.42)
        y2 = cy + math.sin(ang) * (r * 1.42)
        a.path(f"M {x1:.1f} {y1:.1f} L {x2:.1f} {y2:.1f}", stroke=rim, sw=7, opacity=0.85)
    a.circle(cx, cy, r, rim, stroke=WARM_LINE, sw=4)
    a.circle(cx - r * 0.08, cy - r * 0.08, r * 0.80, core)


def draw_moon(a: Art, cx, cy, r):
    a.circle(cx, cy, r * 2.1, "#9BAEE0", opacity=0.18 if not a.dry else 0.10)
    a.circle(cx, cy, r * 1.5, "#C8D4F5", opacity=0.28 if not a.dry else 0.14)
    a.circle(cx, cy, r, "#FCE18A", stroke=WARM_LINE, sw=4)
    a.circle(cx - r * 0.12, cy - r * 0.1, r * 0.78, "#FFF2BA")
    a.circle(cx + r * 0.25, cy - r * 0.18, r * 0.16, "#EBC96E", opacity=0.55)
    a.circle(cx - r * 0.22, cy + r * 0.25, r * 0.12, "#EBC96E", opacity=0.45)
    a.circle(cx + r * 0.12, cy + r * 0.30, r * 0.08, "#EBC96E", opacity=0.45)


def draw_star(a: Art, cx, cy, r, fill="#FFE57F", points=4, stroke=None, sw=2.5):
    pts = []
    for i in range(points * 2):
        ang = i * math.tau / (points * 2) - math.pi / 2
        rad = r if i % 2 == 0 else r * (0.36 if points == 4 else 0.48)
        pts.append((cx + math.cos(ang) * rad, cy + math.sin(ang) * rad))
    a.poly(pts, fill=fill, stroke=stroke, sw=sw)


def draw_cloud(a: Art, cx, cy, s=1.0, fill="#FFF9EE", shade="#EBE0CC", stroke="#8E7A6B"):
    # Clean single-contour rounded Bluey cloud with soft interior underside shade
    a.raw(f'<g transform="translate({cx:.1f} {cy:.1f}) scale({s:.3f})">')
    a.path(
        "M -74 28 C -98 28, -102 -8, -74 -12 C -72 -42, -38 -56, -12 -40 "
        "C 4 -66, 52 -60, 58 -24 C 92 -24, 102 28, 70 28 Z",
        fill=fill, stroke=stroke, sw=3.6
    )
    a.path(
        "M -72 24 C -40 16, 40 16, 68 24 C 50 28, -50 28, -72 24 Z",
        fill=shade, opacity=0.65
    )
    a.raw("</g>")


def draw_tree(a: Art, x, y, s=1.0, canopy="#5EA866", hi="#83C978", sh="#428252", trunk="#9D6B4A", fruits=None):
    a.ellipse(x, y + 6 * s, 68 * s, 16 * s, "#2E5E42", opacity=0.25)
    a.path(
        f"M {x - 18 * s:.1f} {y + 4 * s:.1f} Q {x - 14 * s:.1f} {y - 75 * s:.1f} {x - 10 * s:.1f} {y - 135 * s:.1f} "
        f"L {x + 12 * s:.1f} {y - 135 * s:.1f} Q {x + 15 * s:.1f} {y - 75 * s:.1f} {x + 22 * s:.1f} {y + 4 * s:.1f} Z",
        fill=trunk, stroke=COCOA, sw=4 * s
    )
    a.path(
        f"M {x - 4 * s:.1f} {y - 68 * s:.1f} Q {x - 36 * s:.1f} {y - 98 * s:.1f} {x - 48 * s:.1f} {y - 118 * s:.1f}",
        stroke=COCOA, sw=7 * s
    )
    a.path(
        f"M {x + 5 * s:.1f} {y - 82 * s:.1f} Q {x + 34 * s:.1f} {y - 108 * s:.1f} {x + 48 * s:.1f} {y - 125 * s:.1f}",
        stroke=COCOA, sw=6.5 * s
    )
    a.circle(x - 48 * s, y - 142 * s, 56 * s, sh, stroke=INK, sw=4 * s)
    a.circle(x + 50 * s, y - 138 * s, 54 * s, sh, stroke=INK, sw=4 * s)
    a.circle(x, y - 182 * s, 72 * s, canopy, stroke=INK, sw=4 * s)
    a.circle(x - 44 * s, y - 150 * s, 48 * s, canopy)
    a.circle(x + 44 * s, y - 146 * s, 46 * s, canopy)
    a.ellipse(x - 16 * s, y - 208 * s, 48 * s, 30 * s, hi, rot=-10)
    a.ellipse(x + 28 * s, y - 178 * s, 34 * s, 22 * s, hi, rot=12)
    if fruits:
        for fx, fy in [(-42, -148), (12, -196), (48, -142), (-10, -138), (28, -165)]:
            a.circle(x + fx * s, y + fy * s, 10 * s, fruits, stroke=COCOA, sw=2.5 * s)
            a.circle(x + (fx - 3) * s, y + (fy - 3) * s, 3 * s, CREAM, opacity=0.8)


def draw_flower(a: Art, x, y, r=18, petal="#F27A88", inner="#FBB1B5", center="#FFD35C", leaves=True):
    if leaves:
        a.ellipse(x - r * 1.05, y + r * 0.72, r * 0.72, r * 0.34, "#4C995F", stroke=INK, sw=2.5, rot=-24)
        a.ellipse(x + r * 1.05, y + r * 0.72, r * 0.72, r * 0.34, "#67B56E", stroke=INK, sw=2.5, rot=24)
    for i in range(5):
        ang = i * math.tau / 5 - math.pi / 2
        px = x + math.cos(ang) * r * 0.62
        py = y + math.sin(ang) * r * 0.62
        a.circle(px, py, r * 0.52, petal, stroke=COCOA, sw=2.6)
    for i in range(5):
        ang = i * math.tau / 5 - math.pi / 2
        px = x + math.cos(ang) * r * 0.44
        py = y + math.sin(ang) * r * 0.44
        a.circle(px, py, r * 0.30, inner)
    a.circle(x, y, r * 0.36, center, stroke=COCOA, sw=2.4)
    a.circle(x - r * 0.1, y - r * 0.1, r * 0.12, CREAM, opacity=0.85)


def draw_bush(a: Art, cx, cy, w, h, main="#4D9760", hi="#72BA72", sh="#38774E"):
    a.ellipse(cx - w * 0.28, cy + h * 0.08, w * 0.32, h * 0.44, sh, stroke=INK, sw=4)
    a.ellipse(cx + w * 0.28, cy + h * 0.08, w * 0.32, h * 0.44, sh, stroke=INK, sw=4)
    a.ellipse(cx, cy - h * 0.08, w * 0.42, h * 0.52, main, stroke=INK, sw=4)
    a.ellipse(cx - w * 0.24, cy + h * 0.04, w * 0.27, h * 0.36, main)
    a.ellipse(cx + w * 0.24, cy + h * 0.04, w * 0.27, h * 0.36, main)
    a.ellipse(cx - w * 0.08, cy - h * 0.24, w * 0.26, h * 0.22, hi, rot=-6)


def draw_butterfly(a: Art, x, y, s=1.0, wing="#FFD15C", accent="#F27E8C", rot=-12):
    a.raw(f'<g transform="translate({x:.1f} {y:.1f}) rotate({rot:.1f}) scale({s:.2f})">')
    a.ellipse(-18, -10, 20, 14, wing, stroke=INK, sw=3, rot=-25)
    a.ellipse(18, -10, 20, 14, wing, stroke=INK, sw=3, rot=25)
    a.ellipse(-14, 10, 14, 10, accent, stroke=INK, sw=3, rot=20)
    a.ellipse(14, 10, 14, 10, accent, stroke=INK, sw=3, rot=-20)
    a.circle(-18, -11, 5, CREAM, opacity=0.85)
    a.circle(18, -11, 5, CREAM, opacity=0.85)
    a.ellipse(0, 2, 4.5, 16, INK)
    a.path("M -2 -12 Q -10 -24 -16 -22 M 2 -12 Q 10 -24 16 -22", stroke=INK, sw=2.5)
    a.raw("</g>")


def draw_storybook_face(a: Art, cx, cy, s=1.0, cheek="#F4969A", happy_eyes=False, open_smile=False):
    for side in (-1, 1):
        ex = cx + side * 36 * s
        ey = cy - 4 * s
        a.ellipse(cx + side * 52 * s, cy + 18 * s, 14 * s, 8 * s, cheek, opacity=0.72)
        if happy_eyes:
            a.path(
                f"M {ex - 12 * s:.1f} {ey + 2 * s:.1f} Q {ex:.1f} {ey - 14 * s:.1f} {ex + 12 * s:.1f} {ey + 2 * s:.1f}",
                stroke=INK, sw=5 * s
            )
        else:
            a.ellipse(ex, ey, 9.5 * s, 12.5 * s, INK)
            a.circle(ex - 2.8 * s, ey - 4.2 * s, 3.6 * s, CREAM)
            a.circle(ex + 2.6 * s, ey + 3.5 * s, 1.8 * s, CREAM, opacity=0.8)
    a.ellipse(cx, cy + 10 * s, 4 * s, 2.8 * s, "#D89A7C", opacity=0.75)
    if open_smile:
        a.path(
            f"M {cx - 17 * s:.1f} {cy + 20 * s:.1f} Q {cx:.1f} {cy + 42 * s:.1f} {cx + 17 * s:.1f} {cy + 20 * s:.1f} Z",
            fill="#D8667A", stroke=INK, sw=3.5 * s
        )
        a.ellipse(cx, cy + 30 * s, 8 * s, 4 * s, "#F59EA4")
    else:
        a.path(
            f"M {cx - 15 * s:.1f} {cy + 21 * s:.1f} Q {cx:.1f} {cy + 35 * s:.1f} {cx + 15 * s:.1f} {cy + 21 * s:.1f}",
            stroke=INK, sw=4.2 * s
        )


def draw_crown(a: Art, cx, cy, s=1.0):
    a.path(
        f"M {cx - 64 * s:.1f} {cy + 26 * s:.1f} L {cx - 72 * s:.1f} {cy - 28 * s:.1f} "
        f"L {cx - 34 * s:.1f} {cy - 4 * s:.1f} L {cx:.1f} {cy - 54 * s:.1f} "
        f"L {cx + 34 * s:.1f} {cy - 4 * s:.1f} L {cx + 72 * s:.1f} {cy - 28 * s:.1f} "
        f"L {cx + 64 * s:.1f} {cy + 26 * s:.1f} Z",
        fill="#F8C847", stroke=COCOA, sw=4.5 * s
    )
    a.rect(cx - 66 * s, cy + 12 * s, 132 * s, 18 * s, "#E2A52C", rx=7 * s, stroke=COCOA, sw=4 * s)
    a.circle(cx, cy - 54 * s, 9 * s, "#FFE88A", stroke=COCOA, sw=3 * s)
    a.circle(cx - 72 * s, cy - 28 * s, 7.5 * s, "#FFE88A", stroke=COCOA, sw=3 * s)
    a.circle(cx + 72 * s, cy - 28 * s, 7.5 * s, "#FFE88A", stroke=COCOA, sw=3 * s)
    a.ellipse(cx, cy - 4 * s, 11 * s, 14 * s, "#E65C73", stroke=COCOA, sw=3 * s)
    a.circle(cx - 3 * s, cy - 8 * s, 3.5 * s, CREAM, opacity=0.9)
    a.circle(cx - 34 * s, cy + 20 * s, 5.5 * s, "#67BDE8", stroke=COCOA, sw=2 * s)
    a.circle(cx + 34 * s, cy + 20 * s, 5.5 * s, "#67BDE8", stroke=COCOA, sw=2 * s)


def draw_princess_hero(a: Art, cx, cy, s=1.0, dress="#E86694", dress_sh="#BC4274", trim="#FFD464",
                       hair="#6E423D", hair_hi="#935C52", skin="#FAD0AE", skin_sh="#EBB28B",
                       wand=False, rose=True):
    """Full-height, gracefully proportioned, uncropped Bluey storybook princess."""
    # Ground shadow
    a.ellipse(cx, cy + 268 * s, 165 * s, 26 * s, "#7A5B4B", opacity=0.22)

    # Flowing back hair (lush, rounded, layered)
    a.path(
        f"M {cx - 110 * s:.1f} {cy - 98 * s:.1f} "
        f"C {cx - 135 * s:.1f} {cy - 220 * s:.1f}, {cx + 135 * s:.1f} {cy - 220 * s:.1f}, {cx + 110 * s:.1f} {cy - 98 * s:.1f} "
        f"C {cx + 132 * s:.1f} {cy - 30 * s:.1f}, {cx + 124 * s:.1f} {cy + 40 * s:.1f}, {cx + 88 * s:.1f} {cy + 60 * s:.1f} "
        f"L {cx - 88 * s:.1f} {cy + 60 * s:.1f} "
        f"C {cx - 124 * s:.1f} {cy + 40 * s:.1f}, {cx - 132 * s:.1f} {cy - 30 * s:.1f}, {cx - 110 * s:.1f} {cy - 98 * s:.1f} Z",
        fill=hair, stroke=INK, sw=5 * s
    )

    # Cute rounded storybook slippers peeking cleanly under the hem (never cropped!)
    a.ellipse(cx - 46 * s, cy + 258 * s, 26 * s, 14 * s, trim, stroke=COCOA, sw=3.5 * s)
    a.ellipse(cx + 46 * s, cy + 258 * s, 26 * s, 14 * s, trim, stroke=COCOA, sw=3.5 * s)

    # Full billowing royal gown with soft scallop petticoat hem
    a.path(
        f"M {cx - 60 * s:.1f} {cy + 36 * s:.1f} L {cx + 60 * s:.1f} {cy + 36 * s:.1f} "
        f"C {cx + 96 * s:.1f} {cy + 98 * s:.1f}, {cx + 150 * s:.1f} {cy + 185 * s:.1f}, {cx + 162 * s:.1f} {cy + 244 * s:.1f} "
        f"Q {cx:.1f} {cy + 276 * s:.1f} {cx - 162 * s:.1f} {cy + 244 * s:.1f} "
        f"C {cx - 150 * s:.1f} {cy + 185 * s:.1f}, {cx - 96 * s:.1f} {cy + 98 * s:.1f}, {cx - 60 * s:.1f} {cy + 36 * s:.1f} Z",
        fill=dress, stroke=INK, sw=5 * s
    )
    # Two-plane shade on right skirt fold
    a.path(
        f"M {cx + 38 * s:.1f} {cy + 58 * s:.1f} "
        f"C {cx + 84 * s:.1f} {cy + 115 * s:.1f}, {cx + 132 * s:.1f} {cy + 184 * s:.1f}, {cx + 154 * s:.1f} {cy + 239 * s:.1f} "
        f"Q {cx + 95 * s:.1f} {cy + 258 * s:.1f} {cx + 58 * s:.1f} {cy + 256 * s:.1f} "
        f"C {cx + 58 * s:.1f} {cy + 180 * s:.1f}, {cx + 44 * s:.1f} {cy + 110 * s:.1f}, {cx + 38 * s:.1f} {cy + 58 * s:.1f} Z",
        fill=dress_sh, opacity=0.45
    )
    # Center blush-cream overskirt panel
    a.path(
        f"M {cx - 34 * s:.1f} {cy + 98 * s:.1f} Q {cx:.1f} {cy + 114 * s:.1f} {cx + 34 * s:.1f} {cy + 98 * s:.1f} "
        f"C {cx + 56 * s:.1f} {cy + 156 * s:.1f}, {cx + 76 * s:.1f} {cy + 210 * s:.1f}, {cx + 82 * s:.1f} {cy + 256 * s:.1f} "
        f"Q {cx:.1f} {cy + 266 * s:.1f} {cx - 82 * s:.1f} {cy + 256 * s:.1f} "
        f"C {cx - 76 * s:.1f} {cy + 210 * s:.1f}, {cx - 56 * s:.1f} {cy + 156 * s:.1f}, {cx - 34 * s:.1f} {cy + 98 * s:.1f} Z",
        fill="#FCE3E8", stroke=dress_sh, sw=3.5 * s
    )
    # Gold scalloped trim along gown hem
    a.path(
        f"M {cx - 146 * s:.1f} {cy + 228 * s:.1f} "
        f"Q {cx - 110 * s:.1f} {cy + 250 * s:.1f} {cx - 74 * s:.1f} {cy + 236 * s:.1f} "
        f"Q {cx - 38 * s:.1f} {cy + 256 * s:.1f} {cx:.1f} {cy + 240 * s:.1f} "
        f"Q {cx + 38 * s:.1f} {cy + 256 * s:.1f} {cx + 74 * s:.1f} {cy + 236 * s:.1f} "
        f"Q {cx + 110 * s:.1f} {cy + 250 * s:.1f} {cx + 146 * s:.1f} {cy + 228 * s:.1f}",
        stroke=trim, sw=6.5 * s
    )
    # Sash & brooch at waist
    a.path(
        f"M {cx - 66 * s:.1f} {cy + 96 * s:.1f} Q {cx:.1f} {cy + 112 * s:.1f} {cx + 66 * s:.1f} {cy + 96 * s:.1f}",
        stroke=trim, sw=12 * s
    )
    a.circle(cx, cy + 102 * s, 11 * s, "#FFF2B2", stroke=COCOA, sw=3 * s)

    # Graceful CURVED arms & soft rounded hands (ZERO blocky rectangles!)
    # Left arm gently curved down holding skirt edge
    a.path(
        f"M {cx - 60 * s:.1f} {cy + 58 * s:.1f} C {cx - 115 * s:.1f} {cy + 78 * s:.1f}, "
        f"{cx - 132 * s:.1f} {cy + 128 * s:.1f}, {cx - 112 * s:.1f} {cy + 162 * s:.1f}",
        stroke=INK, sw=30 * s
    )
    a.path(
        f"M {cx - 60 * s:.1f} {cy + 58 * s:.1f} C {cx - 115 * s:.1f} {cy + 78 * s:.1f}, "
        f"{cx - 132 * s:.1f} {cy + 128 * s:.1f}, {cx - 112 * s:.1f} {cy + 162 * s:.1f}",
        stroke=skin, sw=21 * s
    )
    a.circle(cx - 112 * s, cy + 164 * s, 15 * s, skin, stroke=INK, sw=3.5 * s)

    # Right arm gracefully raised welcoming a butterfly / holding rose or wand
    a.path(
        f"M {cx + 60 * s:.1f} {cy + 58 * s:.1f} C {cx + 115 * s:.1f} {cy + 68 * s:.1f}, "
        f"{cx + 146 * s:.1f} {cy + 40 * s:.1f}, {cx + 154 * s:.1f} {cy + 4 * s:.1f}",
        stroke=INK, sw=30 * s
    )
    a.path(
        f"M {cx + 60 * s:.1f} {cy + 58 * s:.1f} C {cx + 115 * s:.1f} {cy + 68 * s:.1f}, "
        f"{cx + 146 * s:.1f} {cy + 40 * s:.1f}, {cx + 154 * s:.1f} {cy + 4 * s:.1f}",
        stroke=skin, sw=21 * s
    )
    a.circle(cx + 154 * s, cy + 2 * s, 15 * s, skin, stroke=INK, sw=3.5 * s)

    if rose:
        # Blooming golden-pink garden rose held in her right hand
        a.path(
            f"M {cx + 152 * s:.1f} {cy + 8 * s:.1f} Q {cx + 162 * s:.1f} {cy - 28 * s:.1f} {cx + 178 * s:.1f} {cy - 54 * s:.1f}",
            stroke="#428B56", sw=6 * s
        )
        draw_flower(a, cx + 182 * s, cy - 60 * s, r=24 * s, petal="#F26B82", inner="#FBB1BA", center="#FFE06B")
    elif wand:
        a.path(f"M {cx + 154 * s:.1f} {cy + 6 * s:.1f} L {cx + 196 * s:.1f} {cy - 76 * s:.1f}", stroke="#D89F48", sw=7 * s)
        draw_star(a, cx + 200 * s, cy - 84 * s, 30 * s, fill="#FFE26A", points=5, stroke=COCOA, sw=3.5 * s)

    # Puff sleeves
    a.circle(cx - 64 * s, cy + 54 * s, 28 * s, dress, stroke=INK, sw=4.5 * s)
    a.circle(cx + 64 * s, cy + 54 * s, 28 * s, dress, stroke=INK, sw=4.5 * s)
    a.ellipse(cx - 68 * s, cy + 44 * s, 14 * s, 10 * s, "#F8A2BE", opacity=0.6)
    a.ellipse(cx + 60 * s, cy + 44 * s, 14 * s, 10 * s, "#F8A2BE", opacity=0.6)

    # Neck & head
    a.rect(cx - 18 * s, cy + 16 * s, 36 * s, 30 * s, skin_sh, rx=12 * s)
    a.ellipse(cx, cy - 52 * s, 98 * s, 88 * s, skin, stroke=INK, sw=5 * s)

    # Sweeping storybook bangs & hair sheen tucked cleanly inside hair
    a.path(
        f"M {cx - 102 * s:.1f} {cy - 54 * s:.1f} "
        f"C {cx - 108 * s:.1f} {cy - 152 * s:.1f}, {cx + 108 * s:.1f} {cy - 152 * s:.1f}, {cx + 102 * s:.1f} {cy - 54 * s:.1f} "
        f"Q {cx + 42 * s:.1f} {cy - 68 * s:.1f} {cx + 4 * s:.1f} {cy - 104 * s:.1f} "
        f"Q {cx - 36 * s:.1f} {cy - 62 * s:.1f} {cx - 102 * s:.1f} {cy - 54 * s:.1f} Z",
        fill=hair, stroke=INK, sw=4.5 * s
    )
    a.ellipse(cx - 42 * s, cy - 106 * s, 22 * s, 8 * s, hair_hi, rot=-18, opacity=0.72)
    a.ellipse(cx + 44 * s, cy - 104 * s, 22 * s, 8 * s, hair_hi, rot=18, opacity=0.72)

    # Crown seated cleanly on top of her head
    draw_crown(a, cx, cy - 150 * s, s=1.02 * s)

    # Expressive face
    draw_storybook_face(a, cx, cy - 36 * s, s=1.08 * s, open_smile=False)


# ===========================================================================
# WINDOW FOG SCENES (1800 x 1000 logical -> 2160 x 1200 Retina PNG)
# Safe hero core: x in [320, 1480], y in [125, 895] (fits both iPad & iPhone SE!)
# ===========================================================================

def scene_wf_lantern(a: Art):
    """Moonlit Cottage & Lantern Cat — rich, cozy, glowing twilight Bluey scene."""
    a.grad_sky("wf_lan_sky", "#2E3F6E", "#48609A", "#6D85B8")

    for sx, sy, sr in [
        (160, 165, 11), (285, 220, 7), (430, 145, 13), (620, 190, 9), (790, 140, 12),
        (960, 210, 8), (1440, 160, 12), (1600, 215, 10), (1710, 150, 8), (520, 265, 7),
        (1060, 145, 10), (1530, 280, 7),
    ]:
        draw_star(a, sx, sy, sr, fill="#FFF0A8")

    draw_moon(a, 1220, 215, 80)
    draw_cloud(a, 345, 235, 1.05, fill="#7D91C4", shade="#6477AA", stroke="#485B8C")
    draw_cloud(a, 1560, 245, 0.92, fill="#7D91C4", shade="#6477AA", stroke="#485B8C")

    # Distant silhouetted twilight pines along ridge
    for px, py, ps in [(445, 455, 0.95), (520, 445, 1.15), (845, 425, 1.05), (925, 435, 0.85), (1465, 435, 1.0)]:
        a.poly([(px, py - 88 * ps), (px - 38 * ps, py + 24 * ps), (px + 38 * ps, py + 24 * ps)], fill="#3B6262")
        a.poly([(px, py - 122 * ps), (px - 28 * ps, py - 24 * ps), (px + 28 * ps, py - 24 * ps)], fill="#46726D")

    # Far layered twilight hills (extended past edges so zero vertical border)
    a.path("M -30 510 Q 280 410 560 470 Q 900 390 1240 465 Q 1540 400 1830 460 L 1830 1030 L -30 1030 Z",
           fill="#4B7B6B", stroke=INK, sw=4)
    a.path("M -30 590 Q 340 500 700 565 Q 1120 485 1520 555 Q 1680 530 1830 545 L 1830 1030 L -30 1030 Z",
           fill="#59916F", stroke=INK, sw=4)
    a.path("M -30 680 Q 420 620 920 665 Q 1380 615 1830 660 L 1830 1030 L -30 1030 Z",
           fill="#6BA86E", stroke=INK, sw=4)

    # Winding warm cobblestone path
    a.path(
        "M 1195 695 Q 1085 755 1095 810 Q 1105 880 1235 1020 L 780 1020 "
        "Q 905 870 925 798 Q 940 738 1105 695 Z",
        fill="#E5C08D", stroke=WARM_LINE, sw=4
    )
    for px, py, prx, pry in [(1030, 748, 40, 13), (985, 804, 46, 15), (1055, 864, 54, 17), (955, 922, 60, 18)]:
        a.ellipse(px, py, prx, pry, "#D5A770", opacity=0.72)

    draw_tree(a, 180, 695, s=1.48, canopy="#427C60", hi="#5E9C71", sh="#31614E", trunk="#7C5646")
    draw_tree(a, 1650, 690, s=1.38, canopy="#427C60", hi="#5E9C71", sh="#31614E", trunk="#7C5646")

    # COZY STORYBOOK COTTAGE (richer & bigger!)
    cx, cy = 1175, 560
    a.ellipse(cx, cy + 144, 260, 34, "#355E4B", opacity=0.35)
    a.rect(cx + 92, cy - 245, 60, 130, "#9E6D6B", rx=8, stroke=INK, sw=4.5)
    a.rect(cx + 82, cy - 258, 80, 24, "#B8847A", rx=6, stroke=INK, sw=4.5)
    for smx, smy, smr in [(cx + 136, cy - 282, 21), (cx + 164, cy - 322, 29), (cx + 202, cy - 362, 35)]:
        a.circle(smx, smy, smr, "#D8E0F4", opacity=0.52)
    a.rect(cx - 210, cy - 86, 420, 224, "#E79573", rx=16, stroke=INK, sw=5)
    a.rect(cx + 68, cy - 86, 142, 224, "#CE7A5B", rx=14, opacity=0.52)
    # Cozy timber siding beams
    for sy_ in (cy - 34, cy + 18, cy + 70):
        a.path(f"M {cx - 205} {sy_} H {cx + 205}", stroke="#C47458", sw=3, opacity=0.45)
    a.rect(cx - 218, cy + 108, 436, 36, "#AE9385", rx=8, stroke=INK, sw=4.5)
    # Steep pitched shingled roof
    a.poly([(cx - 252, cy - 72), (cx, cy - 270), (cx + 252, cy - 72), (cx + 226, cy - 44), (cx - 226, cy - 44)],
           fill="#755387", stroke=INK, sw=5)
    a.poly([(cx, cy - 258), (cx + 232, cy - 70), (cx + 212, cy - 54), (cx, cy - 212)],
           fill="#5B3F6E", opacity=0.45)
    # Shingle rows
    for ry_, rxw in [(cy - 180, 95), (cy - 135, 145), (cy - 92, 195)]:
        a.path(f"M {cx - rxw} {ry_} H {cx + rxw}", stroke="#9674AB", sw=3, opacity=0.55)
    a.path(f"M {cx - 238} {cy - 72} L {cx} {cy - 262} L {cx + 238} {cy - 72}", stroke="#F4D398", sw=10)
    a.circle(cx, cy - 142, 30, "#FFDF7D", stroke=INK, sw=4.5)
    a.path(f"M {cx - 30} {cy - 142} H {cx + 30} M {cx} {cy - 172} V {cy - 112}", stroke=COCOA, sw=3.5)
    # Arched door
    a.path(f"M {cx - 52} {cy + 140} V {cy + 24} A 52 52 0 0 1 {cx + 52} {cy + 24} V {cy + 140} Z",
           fill="#8A5E4B", stroke=INK, sw=5)
    a.path(f"M {cx - 38} {cy + 136} V {cy + 28} A 38 38 0 0 1 {cx + 38} {cy + 28} V {cy + 136} Z",
           fill="#A8765D")
    a.circle(cx, cy + 32, 17, "#FFE284", stroke=INK, sw=3.5)
    a.circle(cx + 26, cy + 84, 7.5, "#F8CF65", stroke=INK, sw=2.5)
    # Glowing windows + flower boxes
    for wx in (cx - 168, cx + 86):
        a.ellipse(wx + 40, cy + 44, 84, 68, "#FFE38C", opacity=0.24 if not a.dry else 0.08)
        a.rect(wx, cy - 10, 80, 84, "#FFE07C", rx=12, stroke=INK, sw=4.5)
        a.rect(wx + 8, cy - 2, 64, 68, "#FFF2B2", rx=6)
        a.path(f"M {wx + 40} {cy - 10} V {cy + 74} M {wx} {cy + 32} H {wx + 80}", stroke=COCOA, sw=4)
        a.rect(wx - 8, cy + 72, 96, 22, "#9A6750", rx=6, stroke=INK, sw=3.5)
        for fx in (wx + 12, wx + 40, wx + 68):
            draw_flower(a, fx, cy + 68, r=11, petal="#EE7280", center="#FFE06B", leaves=False)

    # BIG HERO: COZY GINGER TABBY CAT HOLDING GLOWING LANTERN (+10% scale!)
    kx, ky = 595, 645
    a.ellipse(kx + 195, ky + 158, 225, 78, "#FFE282", opacity=0.32 if not a.dry else 0.10)
    a.ellipse(kx, ky + 178, 185, 34, "#355E4B", opacity=0.35)
    a.path(
        f"M {kx - 122} {ky + 126} C {kx - 238} {ky + 132}, {kx - 260} {ky + 20}, {kx - 182} {ky - 12} "
        f"C {kx - 154} {ky - 22}, {kx - 138} {ky + 12}, {kx - 162} {ky + 34} "
        f"C {kx - 196} {ky + 54}, {kx - 175} {ky + 96}, {kx - 108} {ky + 98} Z",
        fill="#E88B4D", stroke=INK, sw=5.5
    )
    a.path(f"M {kx - 218} {ky + 54} Q {kx - 194} {ky + 48} {kx - 176} {ky + 58}", stroke="#C06430", sw=9.5)
    a.path(f"M {kx - 208} {ky + 12} Q {kx - 184} {ky + 10} {kx - 168} {ky + 20}", stroke="#C06430", sw=9.5)

    a.ellipse(kx, ky + 66, 158, 130, "#EE9554", stroke=INK, sw=5.5)
    a.ellipse(kx + 48, ky + 78, 92, 102, "#D97B3F", opacity=0.45)
    a.ellipse(kx - 4, ky + 94, 92, 78, "#FDF0D5")

    a.path(
        f"M {kx - 118} {ky - 18} Q {kx} {ky + 38} {kx + 118} {ky - 18} "
        f"L {kx + 124} {ky + 28} Q {kx} {ky + 78} {kx - 124} {ky + 28} Z",
        fill="#9D68BA", stroke=INK, sw=5
    )
    a.path(
        f"M {kx - 98} {ky + 22} L {kx - 144} {ky + 110} L {kx - 88} {ky + 122} L {kx - 56} {ky + 34} Z",
        fill="#B684D2", stroke=INK, sw=4.5
    )
    a.path(f"M {kx - 130} {ky + 90} L {kx - 82} {ky + 100}", stroke="#FCD46A", sw=7.5)
    a.path(f"M {kx - 58} {ky + 20} Q {kx} {ky + 44} {kx + 58} {ky + 20}", stroke="#FCD46A", sw=6.5, opacity=0.85)

    a.poly([(kx - 124, ky - 116), (kx - 112, ky - 252), (kx - 22, ky - 178)], fill="#EE9554", stroke=INK, sw=5.5)
    a.poly([(kx - 104, ky - 136), (kx - 98, ky - 218), (kx - 42, ky - 172)], fill="#F6B2AC")
    a.poly([(kx + 124, ky - 116), (kx + 112, ky - 252), (kx + 22, ky - 178)], fill="#EE9554", stroke=INK, sw=5.5)
    a.poly([(kx + 104, ky - 136), (kx + 98, ky - 218), (kx + 42, ky - 172)], fill="#F6B2AC")

    a.ellipse(kx, ky - 102, 144, 120, "#F29D5B", stroke=INK, sw=5.5)
    a.path(f"M {kx} {ky - 218} V {ky - 172}", stroke="#C46834", sw=13)
    a.path(f"M {kx - 32} {ky - 210} L {kx - 24} {ky - 172}", stroke="#C46834", sw=11)
    a.path(f"M {kx + 32} {ky - 210} L {kx + 24} {ky - 172}", stroke="#C46834", sw=11)
    a.path(f"M {kx - 136} {ky - 94} H {kx - 100} M {kx - 132} {ky - 72} H {kx - 102}", stroke="#C46834", sw=7.5)
    a.path(f"M {kx + 100} {ky - 94} H {kx + 136} M {kx + 102} {ky - 72} H {kx + 132}", stroke="#C46834", sw=7.5)

    for side in (-1, 1):
        ex = kx + side * 52
        ey = ky - 108
        a.ellipse(kx + side * 72, ky - 78, 19, 11, "#F5989D", opacity=0.75)
        a.ellipse(ex, ey, 14, 17, INK)
        a.circle(ex - 4.5, ey - 5.5, 5.5, CREAM)
        a.circle(ex + 3.5, ey + 4.5, 2.8, CREAM, opacity=0.8)
    a.ellipse(kx - 20, ky - 68, 28, 19, "#FDF0D5", stroke=COCOA, sw=3)
    a.ellipse(kx + 20, ky - 68, 28, 19, "#FDF0D5", stroke=COCOA, sw=3)
    a.poly([(kx - 15, ky - 86), (kx + 15, ky - 86), (kx, ky - 70)], fill="#D86E7C", stroke=INK, sw=3)
    for wy in (-76, -60):
        a.path(f"M {kx - 54} {ky + wy} L {kx - 116} {ky + wy + (4 if wy > -68 else -5)}", stroke=INK, sw=3)
        a.path(f"M {kx + 54} {ky + wy} L {kx + 116} {ky + wy + (4 if wy > -68 else -5)}", stroke=INK, sw=3)

    a.ellipse(kx - 62, ky + 166, 40, 24, "#F5B076", stroke=INK, sw=4.5)
    a.ellipse(kx + 50, ky + 166, 40, 24, "#F5B076", stroke=INK, sw=4.5)

    a.path(f"M {kx + 122} {ky + 30} Q {kx + 176} {ky + 18} {kx + 218} {ky - 6}", stroke=INK, sw=36)
    a.path(f"M {kx + 122} {ky + 30} Q {kx + 176} {ky + 18} {kx + 218} {ky - 6}", stroke="#F29D5B", sw=26)
    a.circle(kx + 220, ky - 8, 20, "#F5B076", stroke=INK, sw=4)

    lx, ly = kx + 238, ky + 66
    a.circle(lx, ly + 8, 138, "#FFE68A", opacity=0.30 if not a.dry else 0.08)
    a.circle(lx, ly + 8, 88, "#FFF2B2", opacity=0.42 if not a.dry else 0.10)
    a.path(f"M {lx - 28} {ly - 44} A 28 30 0 0 1 {lx + 28} {ly - 44}", stroke=INK, sw=6.5)
    a.rect(lx - 45, ly - 40, 90, 94, "#FFF1A8", rx=14, stroke=INK, sw=5)
    a.rect(lx - 54, ly - 56, 108, 22, "#6E5369", rx=8, stroke=INK, sw=4.5)
    a.rect(lx - 56, ly + 48, 112, 24, "#6E5369", rx=8, stroke=INK, sw=4.5)
    a.path(f"M {lx} {ly - 24} C {lx + 28} {ly + 6}, {lx + 22} {ly + 36}, {lx} {ly + 36} "
           f"C {lx - 22} {ly + 36}, {lx - 28} {ly + 6}, {lx} {ly - 24} Z",
           fill="#FFBE3D", stroke=WARM_LINE, sw=3)
    a.ellipse(lx, ly + 15, 10, 15, "#FFFBE0")

    for fx, fy in [(345, 515), (420, 445), (895, 455), (960, 560), (1485, 510), (1545, 610), (745, 385)]:
        a.circle(fx, fy, 19, "#FFE88A", opacity=0.38 if not a.dry else 0.1)
        a.circle(fx, fy, 6.5, "#FFF9CE")

    draw_bush(a, 140, 880, 340, 175, main="#3F7E5B", hi="#5C9F6D", sh="#2E6248")
    draw_bush(a, 1665, 875, 330, 170, main="#3F7E5B", hi="#5C9F6D", sh="#2E6248")
    for fx, fy, pc in [
        (240, 855, "#F38798"), (345, 895, "#F7C85C"), (1365, 865, "#B78CE0"),
        (1475, 890, "#F38798"), (1590, 850, "#F7C85C"), (115, 845, "#B78CE0"),
    ]:
        draw_flower(a, fx, fy, r=22, petal=pc, inner="#FFE0E5", center="#FFE06B")


def scene_wf_garden(a: Art):
    """Rainy-Day Sunlit Garden with Raincoat Bunny, Striped Umbrella & Rainbow!"""
    a.grad_sky("wf_gar_sky", "#5BB4E6", "#8FD1F2", "#D0EEFB")

    for rad, col in [(620, "#F48288"), (596, "#F8B665"), (572, "#FBE076"), (548, "#82CC86"), (524, "#6ABAE8")]:
        a.path(f"M {900 - rad} 650 A {rad} {rad * 0.72:.1f} 0 0 1 {900 + rad} 650",
               stroke=col, sw=24, opacity=0.72 if not a.dry else 0.25)

    draw_sun(a, 1420, 215, 68)
    draw_cloud(a, 340, 225, 1.15)
    draw_cloud(a, 1140, 200, 0.85)
    draw_cloud(a, 1640, 255, 0.90)

    a.path("M -30 540 Q 340 440 720 505 Q 1160 435 1560 495 Q 1690 480 1830 500 L 1830 1030 L -30 1030 Z",
           fill="#6BB86D", stroke=INK, sw=4)
    a.path("M -30 645 Q 450 570 960 620 Q 1420 560 1830 615 L 1830 1030 L -30 1030 Z",
           fill="#84CA76", stroke=INK, sw=4)

    # White garden picket fence
    a.rect(-10, 588, 1820, 14, "#FFF6E5", stroke=WARM_LINE, sw=3)
    a.rect(-10, 636, 1820, 14, "#FFF6E5", stroke=WARM_LINE, sw=3)
    for fx in range(40, 1800, 74):
        a.path(f"M {fx} 668 V 566 L {fx + 14} 544 L {fx + 28} 566 V 668 Z",
               fill="#FFF8EC", stroke=WARM_LINE, sw=3)

    draw_tree(a, 240, 665, s=1.38, fruits="#F68E73")
    # Cozy potting cottage with arched door & flower box
    gx, gy = 1410, 558
    a.rect(gx - 135, gy - 68, 270, 175, "#FAD8B2", rx=12, stroke=INK, sw=4.5)
    a.poly([(gx - 160, gy - 62), (gx, gy - 185), (gx + 160, gy - 62)], fill="#E26F6B", stroke=INK, sw=4.5)
    a.path(f"M {gx - 34} {gy + 107} V {gy + 28} A 34 34 0 0 1 {gx + 34} {gy + 28} V {gy + 107} Z",
           fill="#A87456", stroke=INK, sw=4)
    a.circle(gx + 18, gy + 72, 5.5, "#FFD35C", stroke=INK, sw=2)
    for wx in (gx - 112, gx + 54):
        a.rect(wx, gy - 28, 58, 66, "#9EDDF4", rx=8, stroke=INK, sw=4)
        a.path(f"M {wx + 29} {gy - 28} V {gy + 38} M {wx} {gy + 5} H {wx + 58}", stroke=INK, sw=3)
        a.rect(wx - 6, gy + 36, 70, 16, "#9A6750", rx=5, stroke=INK, sw=3)
        draw_flower(a, wx + 14, gy + 32, r=9, petal="#F27286", center="#FFE06B", leaves=False)
        draw_flower(a, wx + 44, gy + 32, r=9, petal="#FFD258", center="#F27286", leaves=False)

    # Sparkling blue rainwater puddle
    a.ellipse(845, 845, 295, 64, "#6AC4EA", stroke=INK, sw=4)
    a.ellipse(835, 842, 232, 44, "#9CE0F8")
    a.ellipse(810, 844, 134, 22, "#D2F2FD", opacity=0.8)
    for dx, dy, dr in [(625, 815, 9), (650, 795, 6), (1045, 810, 10), (1025, 788, 7)]:
        a.circle(dx, dy, dr, "#9CE0F8", stroke=INK, sw=2.5)

    # BIG HERO: JOYFUL YELLOW-RAINCOAT BUNNY HOLDING STRIPED UMBRELLA CLEANLY!
    bx, by = 815, 585
    # Striped umbrella held cleanly above-right (zero ear collision!)
    ux, uy = bx + 140, by - 215
    a.path(f"M {ux} {uy + 14} L {bx + 106} {by + 98} Q {bx + 100} {by + 124} {bx + 84} {by + 114}",
           stroke="#8D6147", sw=9.5)
    a.path(f"M {ux - 195} {uy + 24} C {ux - 180} {uy - 135}, {ux + 180} {uy - 135}, {ux + 195} {uy + 24} "
           f"Q {ux + 130} {uy - 4} {ux + 65} {uy + 24} Q {ux} {uy - 4} {ux - 65} {uy + 24} "
           f"Q {ux - 130} {uy - 4} {ux - 195} {uy + 24} Z",
           fill="#EF6D7A", stroke=INK, sw=5)
    a.path(f"M {ux - 65} {uy + 24} C {ux - 65} {uy - 92}, {ux + 65} {uy - 92}, {ux + 65} {uy + 24} "
           f"Q {ux} {uy - 4} {ux - 65} {uy + 24} Z",
           fill="#FFF5DE", stroke=INK, sw=4)
    a.circle(ux, uy - 102, 12, "#F8C847", stroke=INK, sw=3.5)

    for side in (-1, 1):
        rx = bx + side * 48
        a.rect(rx - 22, by + 188, 44, 68, "#DE5868", rx=12, stroke=INK, sw=4.5)
        a.ellipse(rx + side * 10, by + 252, 34, 18, "#DE5868", stroke=INK, sw=4.5)
        a.rect(rx - 24, by + 186, 48, 14, "#FFD45A", rx=5, stroke=INK, sw=3)

    a.path(
        f"M {bx - 68} {by + 20} L {bx + 68} {by + 20} L {bx + 114} {by + 202} "
        f"Q {bx} {by + 224} {bx - 114} {by + 202} Z",
        fill="#FAD04C", stroke=INK, sw=5.5
    )
    a.path(f"M {bx + 36} {by + 22} L {bx + 68} {by + 22} L {bx + 110} {by + 198} L {bx + 54} {by + 210} Z",
           fill="#E2AD2E", opacity=0.45)
    a.path(f"M {bx} {by + 24} V {by + 210}", stroke=COCOA, sw=4)
    for bty in (by + 68, by + 112, by + 156):
        a.circle(bx - 14, bty, 8, "#8A5E4B", stroke=INK, sw=2.5)
    a.path(f"M {bx - 68} {by + 48} Q {bx - 122} {by + 88} {bx - 116} {by + 132}", stroke=INK, sw=38)
    a.path(f"M {bx - 68} {by + 48} Q {bx - 122} {by + 88} {bx - 116} {by + 132}", stroke="#FAD04C", sw=28)
    a.circle(bx - 116, by + 136, 18, "#F5E2CA", stroke=INK, sw=4)
    a.path(f"M {bx + 68} {by + 48} Q {bx + 112} {by + 74} {bx + 108} {by + 98}", stroke=INK, sw=38)
    a.path(f"M {bx + 68} {by + 48} Q {bx + 112} {by + 74} {bx + 108} {by + 98}", stroke="#FAD04C", sw=28)
    a.circle(bx + 108, by + 98, 19, "#F5E2CA", stroke=INK, sw=4)

    a.ellipse(bx - 42, by - 190, 28, 86, "#F5E2CA", stroke=INK, sw=5, rot=-14)
    a.ellipse(bx - 42, by - 186, 14, 58, "#F7B5BD", rot=-14)
    a.ellipse(bx + 42, by - 190, 28, 86, "#F5E2CA", stroke=INK, sw=5, rot=10)
    a.ellipse(bx + 42, by - 186, 14, 58, "#F7B5BD", rot=10)

    a.ellipse(bx, by - 66, 112, 98, "#FAD04C", stroke=INK, sw=5.5)
    a.ellipse(bx, by - 58, 92, 80, "#F5E2CA", stroke=INK, sw=4.5)
    draw_storybook_face(a, bx, by - 56, s=0.95, open_smile=True)
    a.ellipse(bx, by - 44, 10, 7, "#EA8492", stroke=INK, sw=2.5)

    # Friendly green frog
    fx, fy = 1135, 815
    a.ellipse(fx, fy + 24, 52, 22, "#9B9892", stroke=INK, sw=4)
    a.ellipse(fx, fy - 4, 42, 32, "#6AC26B", stroke=INK, sw=4)
    a.ellipse(fx, fy + 6, 26, 16, "#CBEF9A")
    a.circle(fx - 18, fy - 28, 13, "#6AC26B", stroke=INK, sw=3.5)
    a.circle(fx + 18, fy - 28, 13, "#6AC26B", stroke=INK, sw=3.5)
    a.circle(fx - 18, fy - 28, 5.5, INK)
    a.circle(fx + 18, fy - 28, 5.5, INK)
    a.path(f"M {fx - 14} {fy - 6} Q {fx} {fy + 6} {fx + 14} {fy - 6}", stroke=INK, sw=3)

    draw_butterfly(a, 535, 420, s=1.15, wing="#FFD35C", accent="#F27E8C", rot=-15)
    draw_bush(a, 145, 875, 330, 175)
    draw_bush(a, 1665, 870, 320, 170)
    for dx, dy, pc in [
        (250, 845, "#FFFFFF"), (385, 875, "#F47E8B"), (510, 895, "#B78EE0"),
        (1320, 880, "#F47E8B"), (1440, 850, "#FFFFFF"), (1570, 885, "#FFD258"),
    ]:
        draw_flower(a, dx, dy, r=24, petal=pc, inner="#FFF4E5", center="#FFC945")


def scene_wf_seaside(a: Art):
    """Golden-Hour Lighthouse Cove & Cheerful Sailor Duckling on Sunlit Beach."""
    a.grad_sky("wf_sea_sky", "#5FB3DE", "#9FD8EC", "#FAD89E")
    draw_sun(a, 1085, 225, 76, core="#FFF099", rim="#FFC24B", glow="#FFE7A6")
    draw_cloud(a, 340, 210, 1.1)
    draw_cloud(a, 1525, 215, 0.95)

    for gx, gy, gs in [(620, 215, 1.0), (740, 255, 0.78), (1320, 195, 0.85)]:
        a.path(f"M {gx - 34 * gs:.1f} {gy + 8 * gs:.1f} Q {gx - 16 * gs:.1f} {gy - 16 * gs:.1f} {gx:.1f} {gy:.1f} "
               f"Q {gx + 16 * gs:.1f} {gy - 16 * gs:.1f} {gx + 34 * gs:.1f} {gy + 8 * gs:.1f}",
               stroke=INK, sw=4.5 * gs)

    # Sparkling turquoise ocean
    a.rect(-20, 445, 1840, 320, "#3CA6BA", stroke=INK, sw=4)
    a.path("M -30 535 Q 240 500 500 535 Q 820 495 1160 535 Q 1500 495 1830 530 L 1830 765 L -30 765 Z",
           fill="#59C0CC")
    a.path("M -30 620 Q 320 580 680 620 Q 1080 580 1460 618 Q 1650 595 1830 615 L 1830 780 L -30 780 Z",
           fill="#86D9DA")
    for wy, ww in [(475, 240), (510, 190), (548, 150), (585, 110)]:
        a.ellipse(1085, wy, ww, 8, "#FFF3B0", opacity=0.68)

    # Cheerful striped sailboat bobbing on the left water!
    bx_, by_ = 365, 515
    a.path(f"M {bx_ - 68} {by_} L {bx_ + 68} {by_} L {bx_ + 46} {by_ + 36} L {bx_ - 46} {by_ + 36} Z",
           fill="#E6645F", stroke=INK, sw=4)
    a.path(f"M {bx_} {by_} V {by_ - 115}", stroke=COCOA, sw=5)
    a.poly([(bx_ + 4, by_ - 110), (bx_ + 72, by_ - 12), (bx_ + 4, by_ - 12)], fill="#FFF7E6", stroke=INK, sw=4)
    a.poly([(bx_ - 4, by_ - 96), (bx_ - 56, by_ - 12), (bx_ - 4, by_ - 12)], fill="#FFD45A", stroke=INK, sw=4)

    # Headland cliff & Striped Storybook Lighthouse
    a.path("M 1185 695 Q 1275 510 1455 505 Q 1630 505 1830 545 L 1830 755 L 1165 755 Z",
           fill="#6BA86E", stroke=INK, sw=4.5)
    a.path("M 1220 695 Q 1300 555 1465 550 Q 1645 550 1830 590 L 1830 755 L 1220 755 Z",
           fill="#538D62", opacity=0.45)

    lx, ly = 1445, 535
    a.poly([(lx - 20, ly - 245), (lx - 390, ly - 320), (lx - 390, ly - 155)],
           fill="#FFF09A", opacity=0.28 if not a.dry else 0.08)
    a.poly([(lx - 58, ly), (lx - 38, ly - 220), (lx + 38, ly - 220), (lx + 58, ly)],
           fill="#FFF7E6", stroke=INK, sw=5)
    a.poly([(lx - 44, ly - 160), (lx + 44, ly - 160), (lx + 49, ly - 110), (lx - 49, ly - 110)],
           fill="#E6645F", stroke=INK, sw=3.5)
    a.poly([(lx - 53, ly - 60), (lx + 53, ly - 60), (lx + 57, ly - 15), (lx - 57, ly - 15)],
           fill="#E6645F", stroke=INK, sw=3.5)
    a.rect(lx - 48, ly - 234, 96, 18, "#4E6585", rx=5, stroke=INK, sw=4)
    a.rect(lx - 32, ly - 278, 64, 46, "#FFE37B", rx=6, stroke=INK, sw=4)
    a.poly([(lx - 42, ly - 276), (lx, ly - 326), (lx + 42, ly - 276)], fill="#E6645F", stroke=INK, sw=4.5)
    a.rect(lx + 62, ly - 55, 130, 82, "#FCE5C2", rx=8, stroke=INK, sw=4)
    a.poly([(lx + 50, ly - 52), (lx + 127, ly - 112), (lx + 204, ly - 52)], fill="#5887B8", stroke=INK, sw=4)
    a.rect(lx + 112, ly - 18, 30, 32, "#FFE37B", rx=5, stroke=INK, sw=3)

    # Warm sunlit sandy beach
    a.path("M -30 700 Q 420 650 900 705 Q 1380 740 1830 660 L 1830 1030 L -30 1030 Z",
           fill="#FFF5DF", stroke="#6AC4CC", sw=6)
    a.path("M -30 726 Q 420 676 900 730 Q 1380 765 1830 688 L 1830 1030 L -30 1030 Z",
           fill="#F4CE92", stroke=WARM_LINE, sw=4)
    a.path("M -30 830 Q 480 790 980 835 Q 1450 855 1830 810 L 1830 1030 L -30 1030 Z",
           fill="#E9BC7B", opacity=0.65)

    # BIG HERO: CHEERFUL SAILOR DUCKLING + SANDCASTLE + BABY DUCKLING!
    dx, dy = 655, 650
    a.ellipse(dx, dy + 170, 175, 32, "#C4955C", opacity=0.4)
    a.ellipse(dx - 55, dy + 162, 46, 18, "#EE8742", stroke=INK, sw=4.5)
    a.ellipse(dx + 55, dy + 162, 46, 18, "#EE8742", stroke=INK, sw=4.5)
    a.path(f"M {dx - 145} {dy + 25} Q {dx - 215} {dy - 12} {dx - 196} {dy + 55} Q {dx - 175} {dy + 88} {dx - 125} {dy + 95} Z",
           fill="#F9CE52", stroke=INK, sw=5)
    a.ellipse(dx, dy + 54, 152, 118, "#FBD45C", stroke=INK, sw=5.5)
    a.ellipse(dx - 25, dy + 28, 95, 70, "#FFE587", opacity=0.7)
    a.path(f"M {dx - 75} {dy - 22} Q {dx + 22} {dy + 34} {dx + 115} {dy - 14} "
           f"L {dx + 102} {dy + 28} Q {dx + 22} {dy + 64} {dx - 64} {dy + 20} Z",
           fill="#4889C4", stroke=INK, sw=4.5)
    a.path(f"M {dx - 45} {dy + 16} Q {dx + 22} {dy + 44} {dx + 88} {dy + 16}", stroke=CREAM, sw=5)
    a.path(f"M {dx - 65} {dy + 24} C {dx - 10} {dy - 4}, {dx + 68} {dy + 28}, {dx + 52} {dy + 84} "
           f"C {dx + 32} {dy + 122}, {dx - 54} {dy + 112}, {dx - 75} {dy + 68} Z",
           fill="#F3BC3F", stroke=INK, sw=4.5)
    hx, hy = dx + 42, dy - 104
    a.ellipse(hx, hy, 112, 98, "#FBD45C", stroke=INK, sw=5.5)
    a.ellipse(hx - 6, hy - 88, 66, 28, "#FFF9EE", stroke=INK, sw=4.5, rot=-10)
    a.rect(hx - 54, hy - 84, 98, 22, "#4889C4", rx=8, stroke=INK, sw=4)
    a.ellipse(hx + 94, hy + 14, 46, 26, "#F08943", stroke=INK, sw=4.5)
    a.path(f"M {hx + 66} {hy + 16} Q {hx + 106} {hy + 28} {hx + 132} {hy + 10}", stroke=INK, sw=3.5)
    a.ellipse(hx + 34, hy - 14, 13, 16, INK)
    a.circle(hx + 30, hy - 19, 5, CREAM)
    a.ellipse(hx + 20, hy + 18, 18, 10, "#F3928C", opacity=0.72)

    # Charming striped sandcastle + cute baby duckling!
    sx, sy = 1095, 760
    a.ellipse(sx, sy + 64, 132, 24, "#C4955C", opacity=0.35)
    a.rect(sx - 96, sy - 22, 192, 84, "#ECC184", rx=10, stroke=INK, sw=4.5)
    a.rect(sx - 56, sy - 92, 112, 74, "#F5CE93", rx=8, stroke=INK, sw=4.5)
    for bx2 in (sx - 92, sx - 52, sx + 22, sx + 62):
        a.rect(bx2, sy - 42, 30, 24, "#ECC184", rx=4, stroke=INK, sw=3.5)
    a.path(f"M {sx} {sy - 92} V {sy - 155}", stroke=COCOA, sw=4.5)
    a.poly([(sx, sy - 154), (sx + 56, sy - 138), (sx, sy - 120)], fill="#E9666E", stroke=INK, sw=3.5)
    a.path(f"M {sx - 24} {sy + 62} V {sy + 18} A 24 24 0 0 1 {sx + 24} {sy + 18} V {sy + 62} Z",
           fill="#B68557", stroke=INK, sw=4)

    # Cute baby duckling beside sandcastle
    bdx, bdy = 1285, 815
    a.ellipse(bdx, bdy + 22, 46, 34, "#FCD75E", stroke=INK, sw=4)
    a.circle(bdx - 16, bdy - 14, 30, "#FCD75E", stroke=INK, sw=4)
    a.ellipse(bdx - 42, bdy - 8, 14, 9, "#EE8742", stroke=INK, sw=3)
    a.circle(bdx - 22, bdy - 18, 5, INK)

    draw_star(a, 340, 860, 42, fill="#EE736C", points=5, stroke=INK, sw=4)
    a.circle(340, 860, 10, "#FBB2A4")
    a.ellipse(1445, 855, 38, 28, "#F7B3BC", stroke=INK, sw=3.5)
    a.path("M 1445 883 L 1425 836 M 1445 883 L 1445 830 M 1445 883 L 1465 836", stroke=INK, sw=2.5)
    for gx, dir_ in [(110, 1), (1680, -1)]:
        for ang, h_ in [(-24, 155), (-6, 185), (14, 165), (30, 130)]:
            dx_ = math.sin(math.radians(ang * dir_)) * h_
            a.path(f"M {gx} 960 Q {gx + dx_ * 0.5:.1f} {960 - h_ * 0.6:.1f} {gx + dx_:.1f} {960 - h_:.1f}",
                   stroke="#4E9662", sw=12)


# ===========================================================================
# WATER PAINT SCENES (1600 x 1000 logical -> 1920 x 1200 Retina PNG)
# Safe hero core: x in [280, 1320], y in [95, 905]
# ===========================================================================

def scene_wp_castle_garden(a: Art):
    """#1 SHOWCASE: Sunlit Fairy-Tale Rose Castle & Full-Height Princess — dense, saturated, uncropped!"""
    a.grad_sky("wp_cg_sky", "#5BB9E8", "#8ED4F4", "#D2F0FB")
    draw_sun(a, 1275, 170, 74)
    draw_cloud(a, 275, 175, 1.12)
    draw_cloud(a, 945, 155, 0.85)
    draw_cloud(a, 1485, 235, 0.80)

    # Layered sunlit storybook hills
    a.path("M 0 475 Q 290 360 620 435 Q 980 345 1340 425 Q 1490 395 1600 430 L 1600 1000 L 0 1000 Z",
           fill="#6BB872", stroke=INK, sw=4)
    a.path("M 0 585 Q 380 510 780 565 Q 1180 495 1600 565 L 1600 1000 L 0 1000 Z",
           fill="#86CA77", stroke=INK, sw=4)

    # MAJESTIC FAIRY-TALE CASTLE on left-midground hilltop (prominent, crisp, charming!)
    cx, cy = 440, 495
    # Central keep
    a.rect(cx - 125, cy - 135, 250, 220, "#FCE2D8", rx=10, stroke=INK, sw=4.5)
    a.rect(cx + 45, cy - 135, 80, 220, "#ECC2B8", rx=8, opacity=0.55)
    # Center spire
    a.rect(cx - 48, cy - 235, 96, 115, "#FFF0E6", rx=6, stroke=INK, sw=4.5)
    a.poly([(cx - 64, cy - 230), (cx, cy - 348), (cx + 64, cy - 230)], fill="#B65B96", stroke=INK, sw=4.5)
    a.path(f"M {cx} {cy - 348} V {cy - 395}", stroke=INK, sw=4)
    a.poly([(cx, cy - 394), (cx + 52, cy - 378), (cx, cy - 362)], fill="#FCD053", stroke=INK, sw=3)
    # Flanking twin towers
    for tx in (cx - 128, cx + 128):
        a.rect(tx - 40, cy - 175, 80, 260, "#F9D6CE", rx=8, stroke=INK, sw=4.5)
        a.poly([(tx - 54, cy - 170), (tx, cy - 275), (tx + 54, cy - 170)], fill="#C765A3", stroke=INK, sw=4.5)
        a.path(f"M {tx} {cy - 275} V {cy - 314}", stroke=INK, sw=3.5)
        a.poly([(tx, cy - 313), (tx + 42, cy - 300), (tx, cy - 287)], fill="#FCD053", stroke=INK, sw=2.5)
        # Arched turret window
        a.path(f"M {tx - 14} {cy - 92} V {cy - 124} A 14 14 0 0 1 {tx + 14} {cy - 124} V {cy - 92} Z",
               fill="#FFE384", stroke=INK, sw=3.5)
    # Grand arched castle door
    a.path(f"M {cx - 38} {cy + 85} V {cy + 6} A 38 38 0 0 1 {cx + 38} {cy + 6} V {cy + 85} Z",
           fill="#9C6A5B", stroke=INK, sw=4.5)
    a.path(f"M {cx - 28} {cy + 82} V {cy + 12} A 28 28 0 0 1 {cx + 28} {cy + 12} V {cy + 82} Z",
           fill="#F8C872")

    # Lush garden trees framing edges
    draw_tree(a, 140, 665, s=1.35, fruits="#F27E8C")
    draw_tree(a, 1465, 650, s=1.40, fruits="#F27E8C")

    # Winding sunlit golden garden path leading from castle into foreground
    a.path(
        "M 405 580 Q 485 645 645 695 Q 815 745 1045 1000 L 495 1000 "
        "Q 560 765 490 675 Q 445 620 390 580 Z",
        fill="#F6D79E", stroke=WARM_LINE, sw=4
    )
    a.path(
        "M 430 605 Q 520 670 675 725 Q 820 775 945 1000 L 605 1000 "
        "Q 640 785 520 685 Z",
        fill="#FCE7BC", opacity=0.7
    )

    # Sculpted garden hedges behind foreground rose borders
    draw_bush(a, 245, 765, 420, 240, main="#4C9B63", hi="#72BE74", sh="#377A50")
    draw_bush(a, 1345, 760, 440, 245, main="#4C9B63", hi="#72BE74", sh="#377A50")

    # BIG HERO: UNCROPPED FULL-HEIGHT STORYBOOK PRINCESS (center-right, ~72% viewport height!)
    draw_princess_hero(a, 865, 575, s=1.18, dress="#E85E90", dress_sh="#B83D71", trim="#FFD45A",
                       hair="#6C3F3B", hair_hi="#995D52", skin="#FAD0AE", rose=True)

    # Friendly golden butterfly fluttering near her blooming rose!
    draw_butterfly(a, 1140, 415, s=1.35, wing="#FFD35C", accent="#F27E92", rot=-16)
    draw_butterfly(a, 635, 365, s=0.95, wing="#8BD3F5", accent="#F7A7B8", rot=18)

    # Dense lush rose-garden foreground bushes packed with layered roses (both left & right!)
    draw_bush(a, 195, 920, 460, 210, main="#3F8D58", hi="#65B56C", sh="#2E6F46")
    draw_bush(a, 1405, 920, 460, 210, main="#3F8D58", hi="#65B56C", sh="#2E6F46")
    for rx, ry, rr, rc in [
        (110, 825, 30, "#EC667D"), (235, 865, 34, "#F58A94"), (345, 815, 28, "#F8B27A"),
        (430, 895, 30, "#EC667D"), (165, 925, 28, "#F8B27A"),
        (1170, 895, 32, "#EC667D"), (1275, 820, 30, "#F8B27A"), (1385, 870, 34, "#F58A94"),
        (1505, 825, 30, "#EC667D"), (1450, 935, 28, "#F8B27A"),
    ]:
        draw_flower(a, rx, ry, r=rr, petal=rc, inner="#FFD8DC", center="#FFE066")


def scene_wp_reef_parade(a: Art):
    """#2 SHOWCASE: Vibrant Coral Reef Parade with Big Smiling Clownfish & Sea Turtle!"""
    a.grad_sky("wp_rf_sea", "#52C6D4", "#399EB8", "#277B9B")

    # Sunbeams streaming down from shimmering surface waves
    for bx, bw in [(260, 140), (620, 180), (1040, 160), (1360, 120)]:
        a.poly([(bx, 0), (bx + bw, 0), (bx + bw * 1.6 + 80, 880), (bx - 40, 880)],
               fill="#BDF4F2", opacity=0.18 if not a.dry else 0.06)
    a.path("M 0 0 H 1600 V 95 Q 1300 135 1000 95 Q 700 55 400 100 Q 200 125 0 92 Z",
           fill="#9FE8EA", opacity=0.65)

    # Distant reef silhouettes
    a.path("M 0 650 Q 280 540 580 615 Q 920 520 1280 610 Q 1460 560 1600 605 L 1600 1000 L 0 1000 Z",
           fill="#2E8A9E", opacity=0.75)

    # Swaying emerald kelp forests flanking both sides
    for kx, kh, col in [(115, 560, "#3D9A72"), (185, 440, "#59B57D"), (1415, 510, "#3D9A72"), (1495, 430, "#59B57D")]:
        a.path(
            f"M {kx} 920 C {kx - 55} {920 - kh * 0.35:.1f}, {kx + 55} {920 - kh * 0.7:.1f}, {kx - 12} {920 - kh:.1f} "
            f"C {kx + 65} {920 - kh * 0.7:.1f}, {kx - 15} {920 - kh * 0.35:.1f}, {kx + 38} 920 Z",
            fill=col, stroke=INK, sw=4
        )

    # Warm sandy ocean floor
    a.path("M 0 770 Q 380 715 800 765 Q 1240 805 1600 735 L 1600 1000 L 0 1000 Z",
           fill="#F4D399", stroke=WARM_LINE, sw=4)
    a.path("M 0 855 Q 420 815 840 855 Q 1280 885 1600 835 L 1600 1000 L 0 1000 Z",
           fill="#E8BE7D", opacity=0.65)

    # Rich branching pink & coral-orange reefs on left and right
    for cx, cy, col in [(290, 810, "#F06E86"), (1295, 800, "#F48A64"), (1425, 845, "#B57CD6")]:
        a.path(
            f"M {cx - 32} {cy + 40} C {cx - 55} {cy - 40}, {cx - 95} {cy - 95}, {cx - 65} {cy - 135} "
            f"C {cx - 40} {cy - 155}, {cx - 18} {cy - 100}, {cx - 8} {cy - 55} "
            f"C {cx - 4} {cy - 125}, {cx + 22} {cy - 165}, {cx + 48} {cy - 140} "
            f"C {cx + 68} {cy - 115}, {cx + 32} {cy - 65}, {cx + 26} {cy - 30} "
            f"C {cx + 62} {cy - 75}, {cx + 102} {cy - 75}, {cx + 96} {cy - 40} "
            f"C {cx + 90} {cy - 10}, {cx + 42} {cy + 10}, {cx + 38} {cy + 45} Z",
            fill=col, stroke=INK, sw=4.5
        )

    # BIG HERO 1: JOYFUL ORANGE-AND-WHITE STRIPED CLOWNFISH (left-center, HUGE!)
    fx, fy = 665, 435
    # Flowing fanned tail fin
    a.path(f"M {fx - 175} {fy} C {fx - 265} {fy - 95}, {fx - 295} {fy - 40}, {fx - 275} {fy} "
           f"C {fx - 295} {fy + 40}, {fx - 265} {fy + 95}, {fx - 175} {fy} Z",
           fill="#F47D42", stroke=INK, sw=5.5)
    # Dorsal & ventral fins
    a.path(f"M {fx - 65} {fy - 102} C {fx - 35} {fy - 185}, {fx + 55} {fy - 180}, {fx + 88} {fy - 98} Z",
           fill="#F47D42", stroke=INK, sw=5)
    a.path(f"M {fx - 35} {fy + 102} C {fx - 10} {fy + 165}, {fx + 65} {fy + 158}, {fx + 82} {fy + 96} Z",
           fill="#F47D42", stroke=INK, sw=5)
    # Plump fish body
    a.ellipse(fx, fy, 195, 128, "#FA8F47", stroke=INK, sw=6)
    a.ellipse(fx - 20, fy - 42, 130, 58, "#FFB36B", opacity=0.55)
    # Classic crisp cream stripes
    a.path(f"M {fx - 95} {fy - 108} Q {fx - 60} {fy} {fx - 92} {fy + 108} "
           f"L {fx - 42} {fy + 120} Q {fx - 10} {fy} {fx - 42} {fy - 120} Z",
           fill="#FFF9EE", stroke=INK, sw=4.5)
    a.path(f"M {fx + 22} {fy - 124} Q {fx + 54} {fy} {fx + 22} {fy + 124} "
           f"L {fx + 74} {fy + 114} Q {fx + 102} {fy} {fx + 74} {fy - 114} Z",
           fill="#FFF9EE", stroke=INK, sw=4.5)
    # Side pectoral fin
    a.ellipse(fx + 5, fy + 48, 52, 28, "#F8A658", stroke=INK, sw=4.5, rot=18)
    # Big cute smiling face
    a.ellipse(fx + 126, fy - 24, 18, 22, INK)
    a.circle(fx + 121, fy - 31, 7, CREAM)
    a.ellipse(fx + 122, fy + 16, 20, 11, "#F49295", opacity=0.75)
    a.path(f"M {fx + 146} {fy + 18} Q {fx + 172} {fy + 36} {fx + 186} {fy + 10}", stroke=INK, sw=5)

    # BIG HERO 2: GENTLE EMERALD SEA TURTLE (right-center!)
    tx, ty = 1095, 625
    # Flippers
    a.ellipse(tx - 88, ty + 55, 68, 26, "#66B87A", stroke=INK, sw=4.5, rot=-35)
    a.ellipse(tx + 35, ty + 78, 56, 24, "#54A36B", stroke=INK, sw=4.5, rot=24)
    # Cute turtle head
    a.ellipse(tx + 122, ty - 28, 56, 44, "#79C882", stroke=INK, sw=4.5)
    a.ellipse(tx + 138, ty - 38, 10, 12, INK)
    a.circle(tx + 135, ty - 42, 4, CREAM)
    a.path(f"M {tx + 148} {ty - 12} Q {tx + 165} {ty - 4} {tx + 174} {ty - 16}", stroke=INK, sw=3.5)
    # Domed patterned shell
    a.path(f"M {tx - 115} {ty + 22} C {tx - 115} {ty - 98}, {tx + 95} {ty - 98}, {tx + 95} {ty + 22} "
           f"Q {tx - 10} {ty + 52} {tx - 115} {ty + 22} Z",
           fill="#4E9B63", stroke=INK, sw=5)
    a.ellipse(tx - 10, ty - 26, 46, 30, "#75C279", stroke=INK, sw=3.5)
    a.ellipse(tx - 72, ty - 6, 26, 22, "#75C279", stroke=INK, sw=3)
    a.ellipse(tx + 50, ty - 8, 26, 22, "#75C279", stroke=INK, sw=3)

    # Pearly rising bubbles & smiling starfish on sand
    for bx, by, br in [(915, 295, 22), (945, 225, 14), (890, 185, 10), (415, 345, 18), (390, 280, 12), (1245, 365, 20), (1270, 295, 13)]:
        a.circle(bx, by, br, "#DDF9FA", stroke="#5BBBC6", sw=3, opacity=0.82)
        a.circle(bx - br * 0.3, by - br * 0.3, br * 0.28, "#FFFFFF")
    draw_star(a, 540, 865, 42, fill="#F37672", points=5, stroke=INK, sw=4)
    draw_star(a, 945, 885, 34, fill="#FAD15B", points=5, stroke=INK, sw=3.5)
    # Cute background yellow mini-fish trio
    for mfx, mfy, mfs in [(415, 225, 0.72), (1185, 210, 0.65), (1285, 265, 0.55)]:
        a.poly([(mfx - 40 * mfs, mfy), (mfx - 68 * mfs, mfy - 22 * mfs), (mfx - 68 * mfs, mfy + 22 * mfs)],
               fill="#FFD358", stroke=INK, sw=3)
        a.ellipse(mfx, mfy, 42 * mfs, 26 * mfs, "#FFD358", stroke=INK, sw=3)
        a.circle(mfx + 20 * mfs, mfy - 5 * mfs, 5 * mfs, INK)


def scene_wp_princess(a: Art):
    """Starry Sunlit Palace Ballroom Princess — warm lavender & gold storybook palace."""
    a.grad_sky("wp_pr_wall", "#FBE4D8", "#F9D8E4", "#F4D0DC")
    # Palace floor & plush circular rug
    a.rect(0, 735, 1600, 265, "#E9BE96", stroke=WARM_LINE, sw=4)
    a.ellipse(800, 865, 480, 96, "#F8BBD0", stroke="#D67C9A", sw=5)
    a.ellipse(800, 865, 420, 72, "#FCE2EC")

    # Twin arched palace windows revealing blue sky & clouds!
    for wx in (270, 1330):
        a.path(f"M {wx - 120} 610 V 250 A 120 120 0 0 1 {wx + 120} 250 V 610 Z",
               fill="#82CEF0", stroke=INK, sw=5)
        draw_cloud(a, wx, 340, 0.65)
        a.path(f"M {wx} 130 V 610 M {wx - 120} 390 H {wx + 120}", stroke=CREAM, sw=10)
        # Draped curtains
        a.path(f"M {wx - 135} 125 Q {wx - 105} 360 {wx - 135} 620 L {wx - 90} 620 Q {wx - 70} 360 {wx - 75} 125 Z",
               fill="#D9749B", stroke=INK, sw=4)
        a.path(f"M {wx + 135} 125 Q {wx + 105} 360 {wx + 135} 620 L {wx + 90} 620 Q {wx + 70} 360 {wx + 75} 125 Z",
               fill="#D9749B", stroke=INK, sw=4)

    # Golden twinkling palace stars & garland
    a.path("M 120 135 Q 460 220 800 140 Q 1140 220 1480 135", stroke="#F7C74B", sw=7)
    for sx, sy, sr in [(540, 235, 18), (1060, 235, 18), (640, 185, 12), (960, 185, 12)]:
        draw_star(a, sx, sy, sr, fill="#FFE26A", stroke=COCOA, sw=2.5)

    # BIG Hero Ballroom Princess in lilac-plum & gold gown holding star wand
    draw_princess_hero(a, 800, 560, s=1.24, dress="#9C6EC2", dress_sh="#774C9E", trim="#FFD45A",
                       hair="#7E4A3A", hair_hi="#AD6E56", skin="#FBD3B2", wand=True, rose=False)
    # Potted palace flowers on each side
    for px in (360, 1240):
        a.poly([(px - 42, 710), (px + 42, 710), (px + 30, 785), (px - 30, 785)], fill="#E29A74", stroke=INK, sw=4)
        draw_flower(a, px, 680, r=28, petal="#F2728C", center="#FFE066")


def scene_wp_unicorn(a: Art):
    """Rainbow Meadow Unicorn — magical pastel rainbow, rolling emerald meadow, HUGE friendly unicorn!"""
    a.grad_sky("wp_uni_sky", "#87C7F2", "#BEE4FA", "#E9F5FD")
    # Big bright rainbow behind the unicorn
    for rad, col in [(620, "#F57D89"), (592, "#FBA865"), (564, "#FDE06B"), (536, "#83CE85"), (508, "#6BBBE8"), (480, "#A98AE0")]:
        a.path(f"M {800 - rad} 700 A {rad} {rad * 0.72:.1f} 0 0 1 {800 + rad} 700", stroke=col, sw=28)

    draw_sun(a, 240, 170, 68)
    draw_cloud(a, 1340, 195, 1.15)
    draw_cloud(a, 490, 210, 0.85)

    # Sunlit meadow hills
    a.path("M 0 600 Q 380 510 800 570 Q 1220 505 1600 580 L 1600 1000 L 0 1000 Z", fill="#76C275", stroke=INK, sw=4)
    a.path("M 0 715 Q 420 655 860 700 Q 1280 650 1600 710 L 1600 1000 L 0 1000 Z", fill="#95D67B", stroke=INK, sw=4)

    # BIG HERO: CHARMING CREAM UNICORN WITH FLOWING RAINBOW MANE & GOLDEN HORN!
    ux, uy = 815, 575
    a.ellipse(ux, uy + 245, 250, 34, "#5A9B5A", opacity=0.35)
    # Flowing rainbow tail
    a.path(f"M {ux + 175} {uy + 10} C {ux + 315} {uy - 55}, {ux + 355} {uy + 95}, {ux + 255} {uy + 165} "
           f"C {ux + 220} {uy + 110}, {ux + 245} {uy + 52}, {ux + 165} {uy + 62} Z",
           fill="#EC7AA8", stroke=INK, sw=5)
    a.path(f"M {ux + 185} {uy + 22} C {ux + 285} {uy - 18}, {ux + 312} {uy + 88}, {ux + 252} {uy + 142}",
           stroke="#8AD3F4", sw=16)

    # Rounded legs & pastel lavender hooves
    for lx in (ux - 135, ux - 60, ux + 75, ux + 142):
        a.rect(lx - 24, uy + 72, 48, 165, "#FFF6EA", rx=18, stroke=INK, sw=5)
        a.rect(lx - 26, uy + 206, 52, 34, "#C58DD8", rx=12, stroke=INK, sw=4.5)

    # Plump unicorn body
    a.ellipse(ux + 12, uy + 42, 200, 122, "#FFF8EE", stroke=INK, sw=5.5)
    a.ellipse(ux + 32, uy + 82, 145, 52, "#F2E2CC", opacity=0.5)
    # Star cutie mark on flank
    draw_star(a, ux + 105, uy + 38, 28, fill="#FFD35C", points=5, stroke=COCOA, sw=3)

    # Flowing colorful mane behind neck
    a.path(f"M {ux - 88} {uy - 210} C {ux + 25} {uy - 210}, {ux + 62} {uy - 105}, {ux + 25} {uy - 15} "
           f"Q {ux - 38} {uy - 55} {ux - 95} {uy - 110} Z",
           fill="#B683DB", stroke=INK, sw=5)
    a.path(f"M {ux - 65} {uy - 180} C {ux + 8} {uy - 160}, {ux + 26} {uy - 82}, {ux - 5} {uy - 32}",
           stroke="#F688AC", sw=20)

    # Curved neck & adorable rounded unicorn head
    a.path(f"M {ux - 175} {uy + 18} C {ux - 190} {uy - 92}, {ux - 165} {uy - 195}, {ux - 88} {uy - 205} "
           f"C {ux - 32} {uy - 205}, {ux - 22} {uy - 85}, {ux - 58} {uy + 45} Z",
           fill="#FFF8EE", stroke=INK, sw=5.5)
    # Cute ear
    a.poly([(ux - 118, uy - 212), (ux - 134, uy - 292), (ux - 66, uy - 230)], fill="#FFF8EE", stroke=INK, sw=5)
    a.poly([(ux - 112, uy - 220), (ux - 122, uy - 270), (ux - 80, uy - 230)], fill="#F8B5BE")
    # Golden spiraled horn!
    a.poly([(ux - 162, uy - 218), (ux - 216, uy - 348), (ux - 112, uy - 242)], fill="#FBD053", stroke=INK, sw=5)
    a.path(f"M {ux - 182} {uy - 285} L {ux - 144} {uy - 274} M {ux - 172} {uy - 256} L {ux - 130} {uy - 244}",
           stroke="#D6942A", sw=5)

    # Head & rosy muzzle
    a.ellipse(ux - 155, uy - 142, 118, 92, "#FFF8EE", stroke=INK, sw=5.5, rot=-10)
    a.ellipse(ux - 225, uy - 112, 66, 54, "#FAD0D6", stroke=INK, sw=4.5, rot=-8)
    # Sparkling eye & happy smile
    a.ellipse(ux - 138, uy - 158, 14, 18, INK)
    a.circle(ux - 142, uy - 164, 5.5, CREAM)
    a.ellipse(ux - 162, uy - 122, 18, 10, "#F594A0", opacity=0.7)
    a.path(f"M {ux - 252} {uy - 102} Q {ux - 228} {uy - 82} {ux - 204} {uy - 98}", stroke=INK, sw=4.5)
    # Forelock tuft
    a.path(f"M {ux - 145} {uy - 228} Q {ux - 205} {uy - 238} {ux - 218} {uy - 185} Q {ux - 168} {uy - 196} {ux - 122} {uy - 202} Z",
           fill="#F688AC", stroke=INK, sw=4.5)

    # Foreground flowers & butterflies
    draw_butterfly(a, 345, 420, s=1.15)
    draw_butterfly(a, 1285, 385, s=1.05, wing="#A890EB", accent="#FFD35C", rot=16)
    for fx, fy, pc in [(165, 845, "#F2798C"), (310, 885, "#FFD358"), (465, 860, "#A98AE0"),
                       (1140, 865, "#F2798C"), (1295, 885, "#FFD358"), (1440, 840, "#83CCF2")]:
        draw_flower(a, fx, fy, r=26, petal=pc, inner="#FFE4EA", center="#FFE066")


def scene_wp_fairy(a: Art):
    """Sunlit Blossom Fairy — giant glowing flowers, sparkling golden sunbeams, winged fairy hero!"""
    a.grad_sky("wp_fa_sky", "#FCE8B2", "#FEF1CC", "#FFF8DF")
    draw_sun(a, 1310, 175, 76)
    draw_cloud(a, 290, 170, 1.0)

    # Lush sunlit garden hills & giant storybook flowers
    a.path("M 0 560 Q 380 465 800 540 Q 1240 460 1600 535 L 1600 1000 L 0 1000 Z", fill="#77BE78", stroke=INK, sw=4)
    a.path("M 0 705 Q 420 640 850 695 Q 1280 635 1600 695 L 1600 1000 L 0 1000 Z", fill="#97D37E", stroke=INK, sw=4)
    draw_tree(a, 175, 685, s=1.30, fruits="#F8A1AE")
    draw_tree(a, 1445, 675, s=1.25, fruits="#FFD15C")

    # Giant fairy-garden toadstool & tulip stems
    a.rect(315, 725, 48, 125, "#FFF3DC", rx=14, stroke=INK, sw=4.5)
    a.path("M 235 745 C 245 630, 435 630, 445 745 Z", fill="#EC6E7E", stroke=INK, sw=5)
    for dx, dy, dr in [(295, 690, 16), (355, 678, 18), (392, 718, 12)]:
        a.circle(dx, dy, dr, "#FFF8EC")

    # BIG HERO: JOYFUL BLOSSOM FAIRY WITH IRIDESCENT BUTTERFLY WINGS!
    fx, fy = 820, 520
    # Sparkling butterfly wings behind fairy
    for side in (-1, 1):
        a.path(
            f"M {fx} {fy + 25} C {fx + side * 125} {fy - 185}, {fx + side * 345} {fy - 140}, {fx + side * 270} {fy + 25} "
            f"C {fx + side * 235} {fy + 95}, {fx + side * 115} {fy + 85}, {fx} {fy + 45} Z",
            fill="#92E0DC", stroke=INK, sw=5
        )
        a.path(
            f"M {fx} {fy + 45} C {fx + side * 145} {fy + 45}, {fx + side * 245} {fy + 165}, {fx + side * 155} {fy + 215} "
            f"C {fx + side * 90} {fy + 235}, {fx + side * 35} {fy + 145}, {fx} {fy + 65} Z",
            fill="#F9B8CE", stroke=INK, sw=5
        )
        a.circle(fx + side * 185, fy - 35, 32, "#FFF4C4", opacity=0.75)
        a.circle(fx + side * 135, fy + 135, 22, "#FFF4C4", opacity=0.75)

    # Fairy princess body (petal-scalloped dress, star wand, joyful smile!)
    draw_princess_hero(a, fx, fy + 45, s=1.08, dress="#F285A2", dress_sh="#CA5B7B", trim="#FFE066",
                       hair="#B96548", hair_hi="#DF8962", skin="#FAD2B2", wand=True, rose=False)

    # Magic fairy sparkles
    for sx, sy, sr in [(1095, 315, 24), (1165, 385, 16), (1125, 250, 14), (520, 310, 20), (475, 375, 13)]:
        draw_star(a, sx, sy, sr, fill="#FFE676", stroke=COCOA, sw=2.5)
    for rx, ry, pc in [(165, 865, "#F47E8E"), (455, 885, "#FFD358"), (1165, 885, "#A98AE0"),
                       (1315, 855, "#F47E8E"), (1465, 880, "#FFD358")]:
        draw_flower(a, rx, ry, r=28, petal=pc, inner="#FFE4EA", center="#FFE066")


def scene_wp_mermaid(a: Art):
    """Pearl Lagoon Mermaid — sunlit turquoise lagoon, giant clam pearl, big joyful mermaid!"""
    a.grad_sky("wp_mer_sea", "#6ED2DE", "#46ADCA", "#2A85A8")
    for bx, bw in [(240, 130), (760, 190), (1260, 140)]:
        a.poly([(bx, 0), (bx + bw, 0), (bx + bw + 110, 860), (bx - 40, 860)], fill="#C7F7F4", opacity=0.18 if not a.dry else 0.06)

    # Sandy seabed & kelp
    a.path("M 0 775 Q 420 715 840 770 Q 1240 815 1600 740 L 1600 1000 L 0 1000 Z", fill="#F4D399", stroke=WARM_LINE, sw=4)
    for kx, col in [(135, "#3D9A72"), (215, "#59B57D"), (1405, "#3D9A72"), (1485, "#59B57D")]:
        a.path(f"M {kx} 910 C {kx - 50} 720, {kx + 50} 540, {kx - 10} 370 C {kx + 60} 540, {kx - 10} 720, {kx + 36} 910 Z",
               fill=col, stroke=INK, sw=4)

    # Giant open pink pearl shell on right seabed
    a.ellipse(1255, 825, 118, 65, "#F499AC", stroke=INK, sw=4.5)
    a.ellipse(1255, 785, 108, 52, "#FBC2CE", stroke=INK, sw=4)
    a.circle(1255, 792, 34, "#FFFDF5", stroke="#B6C6D4", sw=3.5)
    a.circle(1245, 782, 10, "#FFFFFF")

    # BIG HERO: SMILING MERMAID WITH SHIMMERING TEAL FIN!
    mx, my = 720, 480
    # Flowing auburn-coral mermaid hair
    a.path(f"M {mx - 115} {my - 125} C {mx - 155} {my - 265}, {mx + 145} {my - 265}, {mx + 118} {my - 118} "
           f"C {mx + 165} {my - 20}, {mx + 125} {my + 115}, {mx + 55} {my + 130} L {mx - 95} {my + 130} "
           f"C {mx - 165} {my + 85}, {mx - 155} {my - 45}, {mx - 115} {my - 125} Z",
           fill="#D25D64", stroke=INK, sw=5.5)

    # Sweeping curved mermaid tail & big scalloped fin
    a.path(
        f"M {mx - 65} {my + 118} C {mx - 72} {my + 265}, {mx + 52} {my + 360}, {mx + 225} {my + 310} "
        f"C {mx + 288} {my + 292}, {mx + 305} {my + 225}, {mx + 255} {my + 205} "
        f"C {mx + 205} {my + 260}, {mx + 115} {my + 235}, {mx + 78} {my + 118} Z",
        fill="#47B5A5", stroke=INK, sw=5.5
    )
    # Tail fin lobes
    a.path(f"M {mx + 245} {my + 242} C {mx + 285} {my + 150}, {mx + 385} {my + 155}, {mx + 365} {my + 235} "
           f"C {mx + 405} {my + 285}, {mx + 345} {my + 365}, {mx + 238} {my + 292} Z",
           fill="#78D4C2", stroke=INK, sw=5)
    # Scallop scales on tail
    for sx, sy in [(mx + 12, my + 205), (mx + 56, my + 228), (mx + 104, my + 246), (mx + 32, my + 255), (mx + 82, my + 275)]:
        a.path(f"M {sx - 18} {sy} Q {sx} {sy + 20} {sx + 18} {sy}", stroke="#B6F0E4", sw=4.5)

    # Torso & seashell top + graceful arms
    a.path(f"M {mx - 58} {my + 18} L {mx + 58} {my + 18} L {mx + 68} {my + 128} Q {mx} {my + 144} {mx - 68} {my + 128} Z",
           fill="#FAD0AE", stroke=INK, sw=5)
    a.ellipse(mx - 28, my + 62, 34, 28, "#C988DC", stroke=INK, sw=4)
    a.ellipse(mx + 28, my + 62, 34, 28, "#C988DC", stroke=INK, sw=4)
    # Arms
    a.path(f"M {mx - 58} {my + 36} Q {mx - 128} {my + 75} {mx - 135} {my + 132}", stroke=INK, sw=30)
    a.path(f"M {mx - 58} {my + 36} Q {mx - 128} {my + 75} {mx - 135} {my + 132}", stroke="#FAD0AE", sw=21)
    a.circle(mx - 135, my + 135, 16, "#FAD0AE", stroke=INK, sw=3.5)
    a.path(f"M {mx + 58} {my + 36} Q {mx + 132} {my + 18} {mx + 178} {my - 28}", stroke=INK, sw=30)
    a.path(f"M {mx + 58} {my + 36} Q {mx + 132} {my + 18} {mx + 178} {my - 28}", stroke="#FAD0AE", sw=21)
    a.circle(mx + 180, my - 30, 16, "#FAD0AE", stroke=INK, sw=3.5)

    # Head, starfish hairclip & smiling face
    a.ellipse(mx, my - 98, 102, 92, "#FAD0AE", stroke=INK, sw=5.5)
    a.path(f"M {mx - 104} {my - 104} C {mx - 104} {my - 196}, {mx + 104} {my - 196}, {mx + 104} {my - 104} "
           f"Q {mx + 38} {my - 115} {mx} {my - 156} Q {mx - 42} {my - 108} {mx - 104} {my - 104} Z",
           fill="#D25D64", stroke=INK, sw=5)
    draw_star(a, mx + 72, my - 165, 28, fill="#FFD358", points=5, stroke=INK, sw=3.5)
    draw_storybook_face(a, mx, my - 82, s=1.08, open_smile=True)

    # Bubbles & friendly starfish
    for bx, by, br in [(955, 270, 24), (1005, 195, 16), (920, 160, 11), (425, 250, 20), (395, 185, 13)]:
        a.circle(bx, by, br, "#E2FAFA", stroke="#5BBBC6", sw=3, opacity=0.84)
        a.circle(bx - br * 0.3, by - br * 0.3, br * 0.28, "#FFFFFF")
    draw_star(a, 345, 865, 42, fill="#F37672", points=5, stroke=INK, sw=4)


def scene_wp_forest(a: Art):
    """Woodland Fox & Toadstool Glade — warm golden woodland light, big fluffy smiling fox!"""
    a.grad_sky("wp_fo_sky", "#7DC7E8", "#C8E8DF", "#FBF0C9")
    draw_sun(a, 1295, 170, 72)
    draw_cloud(a, 320, 165, 1.0)

    # Rolling sunlit forest clearing
    a.path("M 0 540 Q 420 445 860 515 Q 1260 455 1600 520 L 1600 1000 L 0 1000 Z", fill="#66AE6B", stroke=INK, sw=4)
    a.path("M 0 675 Q 440 615 900 665 Q 1300 615 1600 665 L 1600 1000 L 0 1000 Z", fill="#88CA76", stroke=INK, sw=4)
    a.path("M 660 665 L 940 665 L 1160 1000 L 440 1000 Z", fill="#F0CD93", stroke=WARM_LINE, sw=4)

    # Lush woodland trees flanking the clearing
    draw_tree(a, 185, 710, s=1.55, canopy="#4D945F", hi="#71BA72", sh="#37734C")
    draw_tree(a, 1425, 700, s=1.50, canopy="#4D945F", hi="#71BA72", sh="#37734C")

    # BIG HERO: COZY FLUFFY ORANGE WOODLAND FOX!
    fx, fy = 795, 620
    a.ellipse(fx, fy + 215, 225, 34, "#5A9255", opacity=0.35)
    # Huge fluffy cream-tipped fox tail curving warmly to the right
    a.path(
        f"M {fx + 95} {fy + 150} C {fx + 295} {fy + 175}, {fx + 355} {fy + 10}, {fx + 245} {fy - 30} "
        f"C {fx + 190} {fy - 48}, {fx + 165} {fy + 35}, {fx + 95} {fy + 88} Z",
        fill="#EA7B43", stroke=INK, sw=5.5
    )
    a.path(f"M {fx + 225} {fy - 25} C {fx + 275} {fy - 40}, {fx + 318} {fy + 2}, {fx + 292} {fy + 52} "
           f"Q {fx + 245} {fy + 42} {fx + 225} {fy - 25} Z",
           fill="#FFF5E4", stroke=INK, sw=4)

    # Seated fox body & fluffy cream chest
    a.ellipse(fx, fy + 85, 148, 134, "#EE844B", stroke=INK, sw=5.5)
    a.ellipse(fx, fy + 102, 86, 102, "#FFF5E4")
    # Cute dark-cocoa paws
    a.ellipse(fx - 52, fy + 204, 34, 20, "#6E4A42", stroke=INK, sw=4.5)
    a.ellipse(fx + 52, fy + 204, 34, 20, "#6E4A42", stroke=INK, sw=4.5)

    # Pointed fox ears
    a.poly([(fx - 118, fy - 110), (fx - 135, fy - 275), (fx - 18, fy - 165)], fill="#EA7B43", stroke=INK, sw=5.5)
    a.poly([(fx - 102, fy - 130), (fx - 112, fy - 232), (fx - 38, fy - 165)], fill="#FFF1DC")
    a.poly([(fx + 118, fy - 110), (fx + 135, fy - 275), (fx + 18, fy - 165)], fill="#EA7B43", stroke=INK, sw=5.5)
    a.poly([(fx + 102, fy - 130), (fx + 112, fy - 232), (fx + 38, fy - 165)], fill="#FFF1DC")

    # Wide charming fox head with cream cheek sweeps
    a.path(
        f"M {fx - 155} {fy - 62} C {fx - 145} {fy - 195}, {fx + 145} {fy - 195}, {fx + 155} {fy - 62} "
        f"Q {fx + 95} {fy + 22} {fx} {fy + 38} Q {fx - 95} {fy + 22} {fx - 155} {fy - 62} Z",
        fill="#EE844B", stroke=INK, sw=5.5
    )
    a.path(
        f"M {fx - 150} {fy - 62} Q {fx - 55} {fy - 55} {fx} {fy - 8} Q {fx + 55} {fy - 55} {fx + 150} {fy - 62} "
        f"Q {fx + 92} {fy + 22} {fx} {fy + 38} Q {fx - 92} {fy + 22} {fx - 150} {fy - 62} Z",
        fill="#FFF5E4", stroke=INK, sw=4
    )
    # Sparkling eyes, cute button nose & smile
    for side in (-1, 1):
        a.ellipse(fx + side * 56, fy - 86, 14, 17, INK)
        a.circle(fx + side * 56 - 4, fy - 92, 5, CREAM)
        a.ellipse(fx + side * 82, fy - 52, 18, 10, "#F59A9B", opacity=0.72)
    a.ellipse(fx, fy - 14, 22, 15, INK)
    a.circle(fx - 6, fy - 18, 5, CREAM, opacity=0.8)
    a.path(f"M {fx - 22} {fy + 8} Q {fx} {fy + 24} {fx + 22} {fy + 8}", stroke=INK, sw=4.5)

    # Charming red-spotted toadstools & wildflowers
    for mx, my, ms in [(310, 815, 1.1), (1260, 825, 1.15)]:
        a.rect(mx - 22 * ms, my - 15 * ms, 44 * ms, 85 * ms, "#FFF3DC", rx=12 * ms, stroke=INK, sw=4)
        a.path(f"M {mx - 76 * ms:.1f} {my:.1f} C {mx - 65 * ms:.1f} {my - 88 * ms:.1f}, {mx + 65 * ms:.1f} {my - 88 * ms:.1f}, {mx + 76 * ms:.1f} {my:.1f} Z",
               fill="#E8626B", stroke=INK, sw=4.5)
        a.circle(mx - 28 * ms, my - 38 * ms, 12 * ms, "#FFF8EC")
        a.circle(mx + 22 * ms, my - 46 * ms, 14 * ms, "#FFF8EC")
        a.circle(mx + 4 * ms, my - 18 * ms, 9 * ms, "#FFF8EC")
    for rx, ry, pc in [(165, 865, "#FFD358"), (455, 895, "#F2798C"), (1120, 890, "#A98AE0"), (1435, 865, "#FFD358")]:
        draw_flower(a, rx, ry, r=24, petal=pc, inner="#FFE8EE", center="#FFE066")


def scene_wp_bakery(a: Art):
    """Berry Cupcake Bakery — warm sunlit bakery counter, striped awning, HUGE frosted cupcake!"""
    a.grad_sky("wp_bk_wall", "#FDF1DC", "#FAE5C8", "#F7D9B4")
    # Cozy bakery window on left & shelving on right
    a.rect(115, 165, 365, 395, "#9FD9F2", rx=18, stroke=INK, sw=5)
    draw_cloud(a, 295, 295, 0.75)
    # Coral-and-cream striped window awning
    a.rect(95, 115, 405, 110, "#EC6D7A", rx=16, stroke=INK, sw=5)
    for ax in (155, 275, 395):
        a.rect(ax, 118, 56, 104, "#FFF6E6")
    # Right wooden shelves with croissants & jam jars
    for sy in (270, 445):
        a.rect(1105, sy, 380, 28, "#B9855E", rx=8, stroke=INK, sw=4.5)
    for jx, jc in [(1175, "#EC6D7A"), (1295, "#F6C24E"), (1405, "#A982D6")]:
        a.rect(jx - 32, 185, 64, 85, jc, rx=16, stroke=INK, sw=4)
        a.rect(jx - 36, 172, 72, 20, "#FFF5DE", rx=6, stroke=INK, sw=3.5)
    for cx_ in (1185, 1345):
        a.ellipse(cx_, 415, 58, 30, "#E7A55E", stroke=INK, sw=4)

    # Warm wooden bakery counter
    a.rect(0, 680, 1600, 320, "#D8A17A", stroke=INK, sw=5)
    a.rect(0, 650, 1600, 56, "#F5CFA1", stroke=INK, sw=5)
    # Cake stand
    a.ellipse(800, 865, 210, 38, "#C68C6B", opacity=0.4)
    a.rect(755, 760, 90, 95, "#F6E7D0", rx=10, stroke=INK, sw=4.5)
    a.ellipse(800, 855, 155, 30, "#FFF6E5", stroke=INK, sw=4.5)
    a.ellipse(800, 760, 275, 46, "#FFF6E5", stroke=INK, sw=5)

    # BIG HERO: GIANT FROSTED BERRY CUPCAKE WITH SMILING FACE & CHERRY ON TOP!
    cx, cy = 800, 535
    # Pleated golden-peach cupcake wrapper
    a.poly([(cx - 210, cy + 25), (cx + 210, cy + 25), (cx + 155, cy + 235), (cx - 155, cy + 235)],
           fill="#F3A65E", stroke=INK, sw=5.5)
    for lx1, lx2 in [(-120, -90), (-45, -32), (45, 32), (120, 90)]:
        a.path(f"M {cx + lx1} {cy + 30} L {cx + lx2} {cy + 230}", stroke="#D37B3E", sw=10)
    # Swirled luscious strawberry-pink frosting mound!
    a.ellipse(cx, cy + 12, 245, 92, "#F68BA8", stroke=INK, sw=5.5)
    a.ellipse(cx, cy - 68, 198, 86, "#FA9DB6", stroke=INK, sw=5.5)
    a.ellipse(cx, cy - 148, 138, 72, "#FCB2C6", stroke=INK, sw=5.5)
    a.path(f"M {cx - 65} {cy - 185} Q {cx} {cy - 275} {cx + 65} {cy - 185} Z", fill="#FCB2C6", stroke=INK, sw=5)
    # Glossy highlights & rainbow sprinkles
    for spx, spy, spc, spr in [
        (cx - 140, cy - 5, "#FFD358", -22), (cx - 75, cy - 78, "#72C7EA", 25), (cx + 85, cy - 65, "#87CE7E", -18),
        (cx + 145, cy + 12, "#FFD358", 30), (cx - 25, cy - 145, "#FFF5CE", -12), (cx + 48, cy - 135, "#72C7EA", 22),
        (cx - 110, cy + 32, "#A98AE0", 15), (cx + 105, cy + 34, "#EC667D", -28),
    ]:
        a.ellipse(spx, spy, 18, 7, spc, stroke=COCOA, sw=2, rot=spr)

    # Glossy red cherry & green leaf on top
    a.path(f"M {cx + 8} {cy - 248} Q {cx + 35} {cy - 325} {cx + 75} {cy - 315}", stroke="#54965C", sw=8)
    a.ellipse(cx + 52, cy - 295, 28, 14, "#6EC274", stroke=INK, sw=3.5, rot=-20)
    a.circle(cx, cy - 245, 52, "#E34E63", stroke=INK, sw=5)
    a.ellipse(cx - 18, cy - 262, 16, 10, "#FFA5B2", rot=-30)

    # Cute smiling face on the cupcake wrapper!
    draw_storybook_face(a, cx, cy + 132, s=1.05, open_smile=True)

    # Flanking mini treats on the counter
    for tx, tc in [(335, "#8CD2EE"), (1265, "#F9B87A")]:
        a.circle(tx, 715, 56, tc, stroke=INK, sw=4.5)
        a.circle(tx, 715, 22, "#D8A17A", stroke=INK, sw=4)


def scene_wp_aquarium(a: Art):
    """Golden Tang & Treasure Reef — sparkling sunlit aquarium with big golden fish & treasure chest!"""
    a.grad_sky("wp_aq_sea", "#65D0DE", "#40A6C4", "#287FA3")
    for bx, bw in [(280, 150), (880, 180), (1320, 120)]:
        a.poly([(bx, 0), (bx + bw, 0), (bx + bw + 90, 860), (bx - 40, 860)], fill="#CFFAF8", opacity=0.18 if not a.dry else 0.06)

    a.path("M 0 770 Q 400 720 820 775 Q 1240 815 1600 740 L 1600 1000 L 0 1000 Z", fill="#F3D299", stroke=WARM_LINE, sw=4)
    # Swaying aquatic plants
    for kx, col in [(155, "#42A274"), (245, "#64BD82"), (1375, "#42A274"), (1455, "#64BD82")]:
        a.path(f"M {kx} 900 C {kx - 55} 710, {kx + 55} 520, {kx - 15} 360 C {kx + 65} 520, {kx - 10} 710, {kx + 40} 900 Z",
               fill=col, stroke=INK, sw=4)

    # Cozy open treasure chest overflowing with gold coins on right seabed
    tx, ty = 1190, 790
    a.rect(tx - 105, ty - 40, 210, 108, "#A9714C", rx=12, stroke=INK, sw=5)
    a.path(f"M {tx - 112} {ty - 42} Q {tx} {ty - 140} {tx + 112} {ty - 42} Z", fill="#8E5B3E", stroke=INK, sw=5)
    for gcx, gcy in [(tx - 55, ty - 38), (tx - 18, ty - 52), (tx + 24, ty - 48), (tx + 58, ty - 36), (tx, ty - 32)]:
        a.circle(gcx, gcy, 22, "#FFD24E", stroke=COCOA, sw=3)
    a.rect(tx - 105, ty + 8, 210, 16, "#F6C245", stroke=INK, sw=3)

    # BIG HERO: CHEERFUL GOLDEN-ORANGE ANGELFISH / TANG!
    fx, fy = 735, 455
    # Flowing sunlit tail
    a.path(f"M {fx + 185} {fy} C {fx + 275} {fy - 110}, {fx + 335} {fy - 55}, {fx + 295} {fy} "
           f"C {fx + 335} {fy + 55}, {fx + 275} {fy + 110}, {fx + 185} {fy} Z",
           fill="#F6A345", stroke=INK, sw=5.5)
    # Top & bottom ribbon fins
    a.path(f"M {fx - 85} {fy - 122} C {fx - 35} {fy - 235}, {fx + 105} {fy - 210}, {fx + 125} {fy - 95} Z",
           fill="#FBD356", stroke=INK, sw=5)
    a.path(f"M {fx - 65} {fy + 122} C {fx - 25} {fy + 225}, {fx + 105} {fy + 205}, {fx + 125} {fy + 95} Z",
           fill="#FBD356", stroke=INK, sw=5)
    # Plump golden body
    a.ellipse(fx, fy, 215, 148, "#F9B84B", stroke=INK, sw=6)
    a.path(f"M {fx - 35} {fy - 144} Q {fx - 65} {fy} {fx - 35} {fy + 144} "
           f"L {fx + 28} {fy + 146} Q {fx - 4} {fy} {fx + 28} {fy - 146} Z",
           fill="#FFE384", stroke=INK, sw=4)
    a.ellipse(fx + 18, fy + 42, 62, 32, "#F29043", stroke=INK, sw=4.5, rot=-18)
    # Big cute smiling face (facing left!)
    a.ellipse(fx - 128, fy - 24, 18, 22, INK)
    a.circle(fx - 133, fy - 31, 7, CREAM)
    a.ellipse(fx - 122, fy + 18, 20, 11, "#F48E8E", opacity=0.75)
    a.path(f"M {fx - 186} {fy + 14} Q {fx - 162} {fy + 38} {fx - 138} {fy + 18}", stroke=INK, sw=5)

    # Rising bubbles & friendly pink crab on sand
    for bx, by, br in [(435, 315, 24), (400, 230, 16), (445, 165, 11), (1145, 365, 20), (1185, 285, 13)]:
        a.circle(bx, by, br, "#E2FAFA", stroke="#5BBBC6", sw=3, opacity=0.84)
        a.circle(bx - br * 0.3, by - br * 0.3, br * 0.28, "#FFFFFF")
    cx, cy = 485, 835
    a.ellipse(cx, cy, 78, 52, "#EE6D68", stroke=INK, sw=4.5)
    a.circle(cx - 28, cy - 52, 16, "#EE6D68", stroke=INK, sw=3.5)
    a.circle(cx + 28, cy - 52, 16, "#EE6D68", stroke=INK, sw=3.5)
    a.circle(cx - 28, cy - 52, 7, INK)
    a.circle(cx + 28, cy - 52, 7, INK)
    a.path(f"M {cx - 22} {cy + 4} Q {cx} {cy + 20} {cx + 22} {cy + 4}", stroke=INK, sw=3.5)


def scene_wp_kingfisher(a: Art):
    """Kingfisher at Willow Bridge — sunlit stream, arched timber bridge, HUGE vibrant blue-orange kingfisher!"""
    a.grad_sky("wp_kf_sky", "#8CD4EE", "#C9ECDF", "#FEF1C8")
    draw_sun(a, 1265, 165, 70)
    draw_cloud(a, 345, 165, 1.0)

    # Layered willow hills & sparkling river
    a.path("M 0 435 Q 320 335 660 405 Q 1060 325 1420 395 Q 1520 375 1600 395 L 1600 665 L 0 665 Z",
           fill="#86C47A", stroke=INK, sw=4)
    a.path("M 0 520 Q 380 465 820 515 Q 1240 460 1600 515 L 1600 695 L 0 695 Z",
           fill="#6BB26F", stroke=INK, sw=4)
    # Sparkling turquoise river
    a.rect(0, 625, 1600, 375, "#5BC0C8", stroke=INK, sw=4)
    for rx, ry, rw in [(260, 745, 220), (880, 795, 280), (1320, 715, 190), (540, 885, 240)]:
        a.ellipse(rx, ry, rw, 12, "#B3F0EA", opacity=0.72)

    # Charming arched wooden footbridge on left bank
    a.path("M 0 685 Q 315 445 720 685 L 720 745 Q 315 515 0 745 Z", fill="#C68E62", stroke=INK, sw=5)
    a.path("M 0 625 Q 315 395 720 625", stroke="#A56F49", sw=14)
    for px, py in [(120, 610), (260, 545), (415, 545), (565, 610)]:
        a.path(f"M {px} {py - 45} V {py + 45}", stroke="#8E5B3E", sw=12)

    # Lily pads & pink water lilies floating on river
    for lx, ly in [(1135, 845), (1315, 895), (345, 865)]:
        a.ellipse(lx, ly, 92, 34, "#5BB572", stroke=INK, sw=4)
        draw_flower(a, lx + 8, ly - 18, r=24, petal="#F58EA4", inner="#FFD9E2", center="#FFE066", leaves=False)

    # Sweeping willow branch from right edge
    a.path("M 1600 340 C 1340 415, 1085 520, 715 585 C 625 600, 560 580, 565 550 "
           "C 785 510, 1145 385, 1600 280 Z",
           fill="#8D6147", stroke=INK, sw=5)
    # Willow leaves draping softly
    for wx, wy in [(1380, 290), (1490, 240), (1240, 355), (1530, 380)]:
        a.ellipse(wx, wy, 72, 24, "#6CB86B", stroke=INK, sw=3.5, rot=-25)

    # BIG HERO: VIBRANT SAPPHIRE & TANGERINE KINGFISHER PERCHED ON THE BRANCH!
    kx, ky = 985, 415
    # Tail feathers
    a.poly([(kx - 165, ky + 65), (kx - 285, ky + 165), (kx - 215, ky + 178), (kx - 115, ky + 108)],
           fill="#2473A3", stroke=INK, sw=5)
    # Plump warm tangerine chest
    a.ellipse(kx + 18, ky + 58, 138, 108, "#F28A42", stroke=INK, sw=5.5)
    a.ellipse(kx + 42, ky + 82, 85, 62, "#FBB268", opacity=0.65)
    # Vibrant sapphire-turquoise back & folded wing
    a.path(
        f"M {kx - 148} {ky + 52} C {kx - 165} {ky - 78}, {kx - 25} {ky - 165}, {kx + 118} {ky - 125} "
        f"C {kx + 165} {ky - 108}, {kx + 188} {ky - 42}, {kx + 142} {ky - 8} "
        f"C {kx + 65} {ky + 12}, {kx - 25} {ky + 95}, {kx - 148} {ky + 52} Z",
        fill="#2C95BA", stroke=INK, sw=5.5
    )
    a.ellipse(kx - 45, ky + 8, 92, 54, "#5ECBE0", stroke=INK, sw=4, rot=-18)
    # Warm cream cheek patch & long crisp kingfisher beak
    a.ellipse(kx + 82, ky - 22, 42, 26, "#FFF4DB")
    a.poly([(kx + 158, ky - 72), (kx + 332, ky - 36), (kx + 160, ky - 24)], fill="#3E5875", stroke=INK, sw=5)
    # Sparkling eye
    a.circle(kx + 115, ky - 68, 16, INK)
    a.circle(kx + 110, ky - 73, 6, CREAM)
    # Cute little orange feet gripping the willow branch
    for fx_ in (kx - 10, kx + 42):
        a.ellipse(fx_, ky + 162, 22, 12, "#E87A3F", stroke=INK, sw=3.5)


# ---------------------------------------------------------------------------
# Build pipeline
# ---------------------------------------------------------------------------

WATER_SCENES = {
    "castle-garden": scene_wp_castle_garden,
    "reef-parade": scene_wp_reef_parade,
    "princess": scene_wp_princess,
    "unicorn": scene_wp_unicorn,
    "fairy": scene_wp_fairy,
    "mermaid": scene_wp_mermaid,
    "forest": scene_wp_forest,
    "bakery": scene_wp_bakery,
    "aquarium": scene_wp_aquarium,
    "kingfisher": scene_wp_kingfisher,
}

FOG_SCENES = {
    "lantern": scene_wf_lantern,
    "garden": scene_wf_garden,
    "seaside": scene_wf_seaside,
}


def rasterize_svg(svg_text: str, out_png: Path, width: int, height: int):
    out_png.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        svg_file = Path(tmp) / "plate.svg"
        raw_png = Path(tmp) / "raw.png"
        svg_file.write_text(svg_text, encoding="utf-8")
        subprocess.run(
            ["rsvg-convert", "-w", str(width), "-h", str(height), "-o", str(raw_png), str(svg_file)],
            check=True,
        )
        with Image.open(raw_png) as img:
            rgb = img.convert("RGB")
            rgb.save(out_png, format="PNG", optimize=True)


def main():
    WP_OUT.mkdir(parents=True, exist_ok=True)
    WF_OUT.mkdir(parents=True, exist_ok=True)

    for sid, fn in WATER_SCENES.items():
        for dry in (False, True):
            art = Art(1600, 1000, dry=dry)
            fn(art)
            art.dry_paper_texture()
            suffix = "dry" if dry else "wet"
            out = WP_OUT / f"wp-{sid}-{suffix}.png"
            rasterize_svg(art.to_svg(), out, 1920, 1200)
            print(f"  wrote {out.relative_to(ROOT)} ({out.stat().st_size // 1024} KB)")

    for sid, fn in FOG_SCENES.items():
        art = Art(1800, 1000, dry=False)
        fn(art)
        out = WF_OUT / f"wf-{sid}.png"
        rasterize_svg(art.to_svg(), out, 2160, 1200)
        print(f"  wrote {out.relative_to(ROOT)} ({out.stat().st_size // 1024} KB)")


if __name__ == "__main__":
    main()
