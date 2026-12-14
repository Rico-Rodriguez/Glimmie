#!/usr/bin/env python3
"""Generate all 10 flat Bluey picture-book Sunlit Storybook Unpacking room plates.

Outputs:
  - App/Resources/Games/Tidy/unpacking-room-<id>.png (all 10 rooms, 2048x1668 Retina)
  - App/Resources/Games/Storybook/tidy-room-<id>.png (syncs the 6 legacy manifest rooms)
  - docs/art/proof/native-aaa-overhaul-unpacking-gemini/checkpoint1-rooms-showcase.jpg

Design coordinate space: 1024 x 834 (rendered at 2x = 2048 x 1668 via rsvg-convert).
Strict Sunlit Storybook palette: zero near-black ink, two-plane tonal shading,
grounded furniture with contact shadows, flat perspective rugs on floorboards,
and exact 1:1 pixel alignment to every SurfaceZone rect/restY in UnpackingRooms.swift.
"""
import math
import os
import shutil
import subprocess
import tempfile
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
TIDY_RES = ROOT / "App/Resources/Games/Tidy"
STORYBOOK_RES = ROOT / "App/Resources/Games/Storybook"
PROOF_DIR = ROOT / "docs/art/proof/native-aaa-overhaul-unpacking-gemini"

W, H = 1024, 834
RENDER_W, RENDER_H = 2048, 1668

# Strict Sunlit Storybook palette tokens (ZERO near-black!)
C = {
    "ink": "#2E4057",
    "cocoa": "#5B534C",
    "warm_line": "#7C604C",
    "soft_line": "#9A7D65",
    "cream": "#FDF8EE",
    "oat": "#F4EBD9",
    "sand": "#E6D7BC",
    "ledge": "#D8C5A3",
    "timber_hi": "#DFBA8E",
    "timber": "#C9A47A",
    "timber_sh": "#A8825A",
    "timber_dk": "#8B6847",
    "sky": "#74B3E0",
    "sky_sh": "#4E8EC0",
    "sky_wash": "#DCEEFB",
    "apricot": "#F2A45A",
    "apricot_sh": "#D6833A",
    "apricot_wash": "#FCE8D2",
    "butter": "#F4CF65",
    "butter_sh": "#D9AE3B",
    "butter_wash": "#FDF2CC",
    "sage": "#8CB88E",
    "sage_sh": "#67946A",
    "sage_wash": "#DDF0DE",
    "mint": "#8EC7BA",
    "mint_sh": "#66A395",
    "mint_wash": "#DCF2EC",
    "peach": "#F3B397",
    "peach_sh": "#D78F71",
    "peach_wash": "#FCE5DA",
    "rose": "#E2857E",
    "rose_sh": "#C2655E",
    "rose_wash": "#F9DCD9",
    "peri": "#8E9ED6",
    "peri_sh": "#6B7BB5",
    "peri_wash": "#E3E8F8",
    "berry": "#D4829C",
    "berry_sh": "#B2607A",
    "berry_wash": "#F6DEE6",
    "white": "#FFFFFF",
}


def rrect(x, y, w, h, r=0, fill="none", stroke="none", sw=0, op=1.0, extra=""):
    st = f' stroke="{stroke}" stroke-width="{sw}"' if stroke != "none" and sw > 0 else ""
    op_s = f' opacity="{op:.3f}"' if op < 0.999 else ""
    rx = f' rx="{r}" ry="{r}"' if r > 0 else ""
    return f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}"{rx} fill="{fill}"{st}{op_s} {extra}/>'


def ell(cx, cy, rx, ry, fill="none", stroke="none", sw=0, op=1.0, extra=""):
    st = f' stroke="{stroke}" stroke-width="{sw}"' if stroke != "none" and sw > 0 else ""
    op_s = f' opacity="{op:.3f}"' if op < 0.999 else ""
    return f'<ellipse cx="{cx:.1f}" cy="{cy:.1f}" rx="{rx:.1f}" ry="{ry:.1f}" fill="{fill}"{st}{op_s} {extra}/>'


def circ(cx, cy, r, fill="none", stroke="none", sw=0, op=1.0):
    return ell(cx, cy, r, r, fill, stroke, sw, op)


def poly(pts, fill="none", stroke="none", sw=0, op=1.0, join="round"):
    p = " ".join(f"{x:.1f},{y:.1f}" for x, y in pts)
    st = f' stroke="{stroke}" stroke-width="{sw}" stroke-linejoin="{join}"' if stroke != "none" and sw > 0 else ""
    op_s = f' opacity="{op:.3f}"' if op < 0.999 else ""
    return f'<polygon points="{p}" fill="{fill}"{st}{op_s}/>'


def line(x1, y1, x2, y2, stroke, sw=2, op=1.0, cap="round", dash=""):
    op_s = f' opacity="{op:.3f}"' if op < 0.999 else ""
    ds = f' stroke-dasharray="{dash}"' if dash else ""
    return f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" stroke="{stroke}" stroke-width="{sw}" stroke-linecap="{cap}"{op_s}{ds}/>'


def path(d, fill="none", stroke="none", sw=0, op=1.0, cap="round", join="round"):
    st = f' stroke="{stroke}" stroke-width="{sw}" stroke-linecap="{cap}" stroke-linejoin="{join}"' if stroke != "none" and sw > 0 else ""
    op_s = f' opacity="{op:.3f}"' if op < 0.999 else ""
    return f'<path d="{d}" fill="{fill}"{st}{op_s}/>'


def floor_shadow(cx, y, w, h=14, op=0.16):
    """Grounded soft flat storybook contact shadow under furniture."""
    return ell(cx, y, w / 2, h / 2, fill="#6C4E3A", op=op)


def wood_floor(floor_y=616, plank_a="#E8BE8D", plank_b="#E1B480", plank_c="#ECC698", seam="#B58657"):
    """Warm honey-oak floorboards in crisp Bluey perspective strips."""
    out = [rrect(0, floor_y, W, H - floor_y, fill=plank_a)]
    row_ys = [floor_y, floor_y + 34, floor_y + 72, floor_y + 116, floor_y + 164, H]
    colors = [plank_b, plank_a, plank_c, plank_b, plank_a]
    for i in range(len(row_ys) - 1):
        y0, y1 = row_ys[i], row_ys[i + 1]
        out.append(rrect(0, y0, W, y1 - y0, fill=colors[i % len(colors)]))
        out.append(line(0, y0, W, y0, seam, 2.0, op=0.42))
        # Staggered vertical plank joints with subtle perspective slant
        step = 186 + (i % 2) * 18
        offset = (i * 79) % step
        x = offset
        while x < W:
            slant = (x - W / 2) * 0.06
            out.append(line(x, y0, x + slant, y1, seam, 1.8, op=0.36))
            # Subtle wood grain accent
            gx = x + 34
            if gx + 54 < W:
                gy = (y0 + y1) * 0.5 + ((i * 7) % 5 - 2) * 2
                out.append(line(gx, gy, gx + 48, gy, seam, 1.3, op=0.16))
            x += step
    # Baseboard lip & crisp floor contact line
    out.append(rrect(0, floor_y - 18, W, 18, fill=C["cream"]))
    out.append(rrect(0, floor_y - 21, W, 4, fill=C["sand"]))
    out.append(line(0, floor_y, W, floor_y, C["timber_sh"], 2.4, op=0.65))
    return "".join(out)


def tile_floor(floor_y=616, col_a="#EEF6F2", col_b="#D6EAE2", grout="#A8C7BC"):
    """Charming sage-and-cream checkerboard tile floor for Bathroom."""
    out = [rrect(0, floor_y, W, H - floor_y, fill=col_a)]
    rows = [floor_y, floor_y + 36, floor_y + 78, floor_y + 126, floor_y + 178, H]
    for r in range(len(rows) - 1):
        y0, y1 = rows[r], rows[r + 1]
        cols = 12
        for c in range(cols):
            # Mild trapezoid perspective
            t0 = (y0 - floor_y) / (H - floor_y)
            t1 = (y1 - floor_y) / (H - floor_y)
            spread0 = 1.0 + t0 * 0.14
            spread1 = 1.0 + t1 * 0.14
            u0 = (c / cols) - 0.5
            u1 = ((c + 1) / cols) - 0.5
            pts = [
                (W / 2 + u0 * W * spread0, y0),
                (W / 2 + u1 * W * spread0, y0),
                (W / 2 + u1 * W * spread1, y1),
                (W / 2 + u0 * W * spread1, y1),
            ]
            col = col_a if (r + c) % 2 == 0 else col_b
            out.append(poly(pts, fill=col, stroke=grout, sw=1.5, op=0.98))
    out.append(rrect(0, floor_y - 18, W, 18, fill=C["cream"]))
    out.append(rrect(0, floor_y - 21, W, 4, fill="#C5DDD5"))
    out.append(line(0, floor_y, W, floor_y, "#84A99E", 2.4, op=0.7))
    return "".join(out)


def wall_beadboard(top_col, wainscot_col=None, wainscot_y=450, stripe_col="#FFFFFF", stripe_op=0.18, floor_y=616, motif=None):
    """Flat sunlit storybook wall with vertical tongue-and-groove + optional dado wainscoting."""
    out = [rrect(0, 0, W, floor_y, fill=top_col)]
    # Subtle vertical plank lines (Bluey Queenslander interior hallmark!)
    for x in range(28, W, 42):
        out.append(line(x, 0, x, floor_y, stripe_col, 2.0, op=stripe_op))
        out.append(line(x + 2, 0, x + 2, floor_y, C["cocoa"], 1.0, op=0.045))

    if motif == "stars":
        for row, y in enumerate(range(54, wainscot_y - 20, 68)):
            for x in range(44 + (row % 2) * 42, W - 20, 84):
                out.append(tiny_star(x, y, 5.5, "#FFFFFF", op=0.38))
    elif motif == "dots":
        for row, y in enumerate(range(48, wainscot_y - 20, 56)):
            for x in range(36 + (row % 2) * 36, W - 20, 72):
                out.append(circ(x, y, 3.6, "#FFFFFF", op=0.38))
    elif motif == "leaves":
        for row, y in enumerate(range(62, wainscot_y - 20, 78)):
            for x in range(48 + (row % 2) * 48, W - 20, 96):
                out.append(f'<g transform="translate({x} {y}) rotate({-22 if row % 2 else 22})">'
                           + ell(0, 0, 8, 4, fill="#67946A", op=0.12)
                           + ell(7, -4, 6, 3.2, fill="#67946A", op=0.10) + "</g>")
    elif motif == "tiles":
        for y in range(260, floor_y - 16, 36):
            out.append(line(0, y, W, y, "#D6BFA9", 1.5, op=0.36))
            offset = 28 if ((y // 36) % 2) else 0
            for x in range(offset, W, 56):
                out.append(line(x, y, x, min(floor_y - 16, y + 36), "#D6BFA9", 1.5, op=0.32))
    elif motif == "shiplap":
        for y in range(46, floor_y - 16, 46):
            out.append(line(0, y, W, y, "#B99368", 2.0, op=0.28))
            out.append(line(0, y + 2, W, y + 2, "#FFFFFF", 1.5, op=0.22))

    if wainscot_col is not None:
        out.append(rrect(0, wainscot_y, W, floor_y - wainscot_y, fill=wainscot_col))
        for x in range(22, W, 38):
            out.append(line(x, wainscot_y, x, floor_y - 18, C["cocoa"], 1.3, op=0.08))
            out.append(line(x + 2, wainscot_y, x + 2, floor_y - 18, "#FFFFFF", 1.5, op=0.25))
        # Chair rail molding
        out.append(rrect(0, wainscot_y - 8, W, 11, fill=C["cream"], stroke=C["sand"], sw=1.5))
        out.append(rrect(0, wainscot_y + 3, W, 5, fill=C["cocoa"], op=0.07))
    return "".join(out)


def tiny_star(cx, cy, r, fill, op=1.0):
    pts = []
    for k in range(8):
        a = -math.pi / 2 + k * math.pi / 4
        rad = r if k % 2 == 0 else r * 0.42
        pts.append((cx + math.cos(a) * rad, cy + math.sin(a) * rad))
    return poly(pts, fill=fill, op=op)


def sunbeam(x1=180, x2=470, x3=890, x4=520, color="#FFF6D6", op=0.24):
    """Signature Bluey diagonal warm afternoon sunbeam."""
    return poly([(x1, 0), (x2, 0), (x3, H), (x4, H)], fill=color, op=op)


def flat_oval_rug(cx, cy, rx, ry, fill, trim, stripe_col=None):
    """Flat perspective braided oval rug seated cleanly ON the floorboards."""
    out = [
        ell(cx, cy + 4, rx + 3, ry + 2, fill="#7A5A3E", op=0.14),
        ell(cx, cy, rx, ry, fill=fill, stroke=C["warm_line"], sw=2.2),
        ell(cx, cy, rx - 14, ry - 8, fill="none", stroke=trim, sw=4.0),
        ell(cx, cy, rx - 28, ry - 16, fill="none", stroke=stripe_col or C["cream"], sw=2.4, extra='stroke-dasharray="10 7"'),
    ]
    return "".join(out)


def flat_runner_rug(x, y, w, h, fill, band, accent):
    """Flat perspective woven rectangular runner rug with tiny cream tassels."""
    slant = 18
    pts = [(x + slant, y), (x + w - slant, y), (x + w, y + h), (x, y + h)]
    shadow = [(px, py + 4) for px, py in pts]
    out = [poly(shadow, fill="#7A5A3E", op=0.14)]
    out.append(poly(pts, fill=fill, stroke=C["warm_line"], sw=2.2))
    # Woven stripes on left/right ends
    for dx in (24, 42):
        out.append(line(x + slant + dx, y + 4, x + dx, y + h - 4, band, 5, op=0.85))
        out.append(line(x + w - slant - dx, y + 4, x + w - dx, y + h - 4, band, 5, op=0.85))
    # Inner cream stitch border
    inner = [(x + slant + 56, y + 10), (x + w - slant - 56, y + 10), (x + w - 52, y + h - 10), (x + 52, y + h - 10)]
    out.append(poly(inner, fill="none", stroke=accent, sw=2.5, op=0.85))
    # Little tassels along sides
    for i in range(5):
        t = (i + 0.5) / 5
        lx = x + slant * (1 - t)
        rx = x + w - slant * (1 - t)
        ty = y + h * t
        out.append(line(lx - 11, ty, lx - 1, ty, C["cream"], 3.0))
        out.append(line(rx + 1, ty, rx + 11, ty, C["cream"], 3.0))
    return "".join(out)


def wall_shelf(x, rest_y, w, h=15, top_col=None, face_col=None, brackets=2):
    """Clean two-plane honey-oak shelf whose TOP surface sits at exact `rest_y`."""
    top_col = top_col or C["timber_hi"]
    face_col = face_col or C["timber"]
    out = [
        # Soft cast shadow below shelf
        rrect(x + 6, rest_y + h, w - 12, 16, r=6, fill="#6C4E3A", op=0.11),
    ]
    # Rounded wooden corbel brackets
    if brackets == 2:
        bxs = [x + 34, x + w - 48]
    elif brackets == 3:
        bxs = [x + 36, x + w / 2 - 7, x + w - 50]
    else:
        bxs = []
    for bx in bxs:
        out.append(rrect(bx, rest_y + h - 2, 14, 24, r=5, fill=C["timber_sh"], stroke=C["warm_line"], sw=1.8))
        out.append(rrect(bx + 3, rest_y + h + 2, 5, 16, r=2, fill=C["timber"], op=0.6))
    # Main shelf plank: top at rest_y!
    out.append(rrect(x, rest_y, w, h, r=6, fill=face_col, stroke=C["warm_line"], sw=2.2))
    out.append(rrect(x + 2, rest_y + 1.5, w - 4, 5.5, r=3, fill=top_col, op=0.85))
    return "".join(out)


def gum_tree_window(x, y, w, h, arched=True, curtains=None, sill_rest_y=None):
    """Iconic Bluey window looking out at eucalyptus hills, gum trees, and fluffy clouds."""
    clip_id = f"win_{int(x)}_{int(y)}"
    r = w / 2 if arched else 18
    out = [f'<defs><clipPath id="{clip_id}">']
    if arched:
        out.append(f'<path d="M{x} {y+r} A{r} {r} 0 0 1 {x+w} {y+r} L{x+w} {y+h} L{x} {y+h} Z"/>')
    else:
        out.append(rrect(x, y, w, h, r=16, fill="#fff"))
    out.append("</clipPath></defs>")

    # Exterior sky + Bluey eucalyptus hills + trees + clouds inside clip
    scene = [
        rrect(x, y, w, h, fill="#B9E1FA"),
        rrect(x, y + h * 0.42, w, h * 0.58, fill="#DCF1FD"),
        # Puffy clouds
        ell(x + w * 0.30, y + h * 0.28, 28, 12, fill="#FFFFFF", op=0.92),
        ell(x + w * 0.38, y + h * 0.25, 20, 11, fill="#FFFFFF", op=0.92),
        ell(x + w * 0.72, y + h * 0.36, 24, 10, fill="#FFFFFF", op=0.86),
        # Soft sunlit sun
        circ(x + w * 0.74, y + h * 0.22, 16, fill=C["butter_wash"], op=0.9),
        # Layered sage hills
        ell(x + w * 0.25, y + h * 0.96, w * 0.65, h * 0.38, fill="#B2D4B4"),
        ell(x + w * 0.78, y + h * 1.02, w * 0.68, h * 0.40, fill="#8CB88E"),
        # Cute storybook eucalyptus gum tree
        line(x + w * 0.26, y + h * 0.95, x + w * 0.26, y + h * 0.68, "#C9A47A", 5),
        ell(x + w * 0.26, y + h * 0.64, 24, 15, fill="#77A67B"),
        ell(x + w * 0.19, y + h * 0.68, 16, 11, fill="#8CB88E"),
        line(x + w * 0.76, y + h * 0.98, x + w * 0.76, y + h * 0.74, "#B89068", 4.5),
        ell(x + w * 0.76, y + h * 0.71, 22, 14, fill="#67946A"),
        # Subtle glass diagonal sheen
        poly([(x + 16, y), (x + 56, y), (x + 12, y + h), (x - 10, y + h)], fill="#FFFFFF", op=0.16),
    ]
    out.append(f'<g clip-path="url(#{clip_id})">{"".join(scene)}</g>')

    # Muntin bars & crisp cream frame
    out.append(line(x + w / 2, y + 6, x + w / 2, y + h, C["cream"], 7))
    out.append(line(x + 4, y + h * 0.56, x + w - 4, y + h * 0.56, C["cream"], 7))
    if arched:
        frame_d = f"M{x} {y+r} A{r} {r} 0 0 1 {x+w} {y+r} L{x+w} {y+h} L{x} {y+h} Z"
        out.append(path(frame_d, fill="none", stroke=C["cream"], sw=12))
        out.append(path(frame_d, fill="none", stroke=C["soft_line"], sw=2.4))
    else:
        out.append(rrect(x, y, w, h, r=16, fill="none", stroke=C["cream"], sw=12))
        out.append(rrect(x, y, w, h, r=16, fill="none", stroke=C["soft_line"], sw=2.4))

    # Optional tied storybook curtains flanking window
    if curtains:
        cur_main, cur_sh = curtains
        # Curtain rod above window
        out.append(line(x - 24, y - 6, x + w + 24, y - 6, C["timber_sh"], 6))
        out.append(circ(x - 26, y - 6, 6, C["butter"], C["warm_line"], 1.8))
        out.append(circ(x + w + 26, y - 6, 6, C["butter"], C["warm_line"], 1.8))
        # Left drape
        ld = f"M{x-16} {y-4} L{x+24} {y-4} Q{x+18} {y+h*0.48} {x-4} {y+h*0.62} Q{x+8} {y+h*0.82} {x+6} {y+h+2} L{x-20} {y+h+2} Z"
        out.append(path(ld, fill=cur_main, stroke=C["warm_line"], sw=2.0))
        out.append(rrect(x - 18, y + h * 0.58, 22, 8, r=4, fill=cur_sh))
        # Right drape
        rd = f"M{x+w+16} {y-4} L{x+w-24} {y-4} Q{x+w-18} {y+h*0.48} {x+w+4} {y+h*0.62} Q{x+w-8} {y+h*0.82} {x+w-6} {y+h+2} L{x+w+20} {y+h+2} Z"
        out.append(path(rd, fill=cur_main, stroke=C["warm_line"], sw=2.0))
        out.append(rrect(x + w - 4, y + h * 0.58, 22, 8, r=4, fill=cur_sh))

    if sill_rest_y is not None:
        out.append(wall_shelf(x - 16, sill_rest_y, w + 32, h=16, top_col=C["cream"], face_col=C["oat"], brackets=2))
    return "".join(out)


def study_desk(x, rest_y, w, floor_y=626, top_col=None, body_col=None, drawer_col=None, pedestal_right=True):
    """Grounded storybook study desk reaching ALL the way down to `floor_y` with drawer pedestal."""
    top_col = top_col or C["timber_hi"]
    body_col = body_col or C["timber"]
    drawer_col = drawer_col or C["cream"]
    ped_w = 148
    leg_h = floor_y - (rest_y + 16)
    ped_x = (x + w - ped_w - 14) if pedestal_right else (x + 14)
    leg_x = (x + 20) if pedestal_right else (x + w - 38)

    out = [
        floor_shadow(x + w / 2, floor_y + 2, w * 0.96, 16, op=0.17),
        # Back modesty panel (adds solid grounded depth)
        rrect(x + 24, rest_y + 16, w - 48, 34, r=4, fill=C["timber_sh"], op=0.55),
        # Tapered leg on open side
        poly([
            (leg_x, rest_y + 14), (leg_x + 20, rest_y + 14),
            (leg_x + 16, floor_y), (leg_x + 4, floor_y),
        ], fill=C["timber_sh"], stroke=C["warm_line"], sw=2.0),
        # Pedestal cabinet grounded solidly to floor_y
        rrect(ped_x, rest_y + 14, ped_w, leg_h, r=10, fill=body_col, stroke=C["warm_line"], sw=2.2),
        # Pedestal recessed toe-kick at floor
        rrect(ped_x + 8, floor_y - 10, ped_w - 16, 10, r=3, fill=C["timber_dk"]),
    ]
    # Two cozy drawers with buttercup wooden knobs
    d_h = (leg_h - 32) / 2
    for row in range(2):
        dy = rest_y + 24 + row * (d_h + 8)
        out.append(rrect(ped_x + 12, dy, ped_w - 24, d_h - 4, r=7, fill=drawer_col, stroke=C["soft_line"], sw=1.8))
        out.append(circ(ped_x + ped_w / 2, dy + (d_h - 4) / 2, 5.5, C["butter"], C["warm_line"], 1.8))
    # Desk under-shadow & thick rounded tabletop at exact rest_y!
    out.append(rrect(x + 8, rest_y + 16, w - 16, 8, r=4, fill="#6C4E3A", op=0.14))
    out.append(rrect(x, rest_y, w, 18, r=7, fill=body_col, stroke=C["warm_line"], sw=2.4))
    out.append(rrect(x + 3, rest_y + 2, w - 6, 6, r=3, fill=top_col, op=0.9))
    return "".join(out)


# =====================================================================
# 10 COZY SUNLIT STORYBOOK ROOMS
# =====================================================================

def room_bedroom():
    """1. Storybook Bedroom — exact match to bedroom SurfaceZones."""
    floor_y = 626
    parts = [
        wall_beadboard("#FDF2F4", wainscot_col="#FCE5EA", wainscot_y=456, stripe_col="#FFFFFF", stripe_op=0.25, floor_y=floor_y, motif="stars"),
        wood_floor(floor_y=floor_y),
        sunbeam(220, 480, 880, 520, "#FFF6D6", 0.22),
        flat_oval_rug(512, 706, 360, 56, fill="#F6DEE6", trim="#FFFFFF", stripe_col=C["rose"]),
        # Arched sunlit window + blush curtains + sill at restY = 364
        gum_tree_window(252, 134, 196, 226, arched=True, curtains=(C["rose_wash"], C["rose"]), sill_rest_y=364),
        # Floating oak wall shelf on right at restY = 308
        wall_shelf(516, 308, 424, h=16, brackets=2),
    ]
    # Cozy Storybook Quilted Bed on left (bed restY = 532, grounded solidly at floor_y = 626)
    parts.append(floor_shadow(270, floor_y + 3, 434, 18, op=0.18))
    # Wooden headboard with vertical slats & rounded posts
    parts.append(rrect(62, 412, 416, 138, r=24, fill=C["timber"], stroke=C["warm_line"], sw=2.6))
    parts.append(rrect(76, 426, 388, 102, r=16, fill=C["cream"], stroke=C["soft_line"], sw=1.8))
    for sx in range(114, 444, 38):
        parts.append(line(sx, 432, sx, 518, C["sand"], 3.0))
    # Two plump scalloped pillows
    for px in (96, 282):
        parts.append(rrect(px, 464, 162, 68, r=24, fill=C["cream"], stroke=C["soft_line"], sw=2.2))
        parts.append(rrect(px + 10, 472, 142, 50, r=18, fill="none", stroke=C["berry_wash"], sw=3.0))
    # Bed frame legs grounded on floor_y
    for lx in (82, 438):
        parts.append(rrect(lx, 598, 22, floor_y - 596, r=5, fill=C["timber_sh"], stroke=C["warm_line"], sw=2.2))
    # Mattress + folded cream sheet top at restY = 532 + rosy quilted bedspread!
    parts.append(rrect(58, 532, 424, 78, r=18, fill=C["berry"], stroke=C["warm_line"], sw=2.6))
    # Quilted vertical stitch panels on bedspread
    for qx in range(114, 444, 62):
        parts.append(line(qx, 558, qx, 606, C["berry_sh"], 2.0, op=0.45))
    parts.append(rrect(58, 526, 424, 26, r=12, fill=C["cream"], stroke=C["soft_line"], sw=2.2))
    parts.append(rrect(64, 530, 412, 7, r=3, fill=C["berry_wash"], op=0.7))
    # Wooden bed rail under mattress
    parts.append(rrect(64, 594, 412, 16, r=6, fill=C["timber"], stroke=C["warm_line"], sw=2.0))

    # Study desk on right at restY = 486 grounded to floor_y = 626
    parts.append(study_desk(514, 486, 442, floor_y=floor_y, drawer_col=C["cream"], pedestal_right=True))
    return "".join(parts)


def room_art_nook():
    """2. Sunny Art Nook — exact match to artNook SurfaceZones."""
    floor_y = 626
    parts = [
        wall_beadboard("#FDF5E2", wainscot_col="#F6E7CA", wainscot_y=462, stripe_col="#FFFFFF", stripe_op=0.25, floor_y=floor_y, motif="dots"),
        wood_floor(floor_y=floor_y, plank_a="#E5BA88", plank_b="#DDA974", plank_c="#EBC394"),
        sunbeam(120, 420, 820, 460, "#FFF6CC", 0.25),
        flat_oval_rug(512, 706, 372, 56, fill=C["apricot_wash"], trim=C["cream"], stripe_col=C["apricot"]),
    ]
    # Wooden-framed cork pinboard (wall zone: x:106, y:142, w:402, h:196)
    parts.append(rrect(100, 140, 414, 206, r=16, fill="#6C4E3A", op=0.10))
    parts.append(rrect(96, 134, 422, 212, r=14, fill=C["timber"], stroke=C["warm_line"], sw=2.6))
    parts.append(rrect(110, 148, 394, 184, r=8, fill="#E3BC8B", stroke=C["timber_sh"], sw=1.8))
    # Subtle cork texture speckles
    for i in range(28):
        cx = 126 + (i * 59) % 362
        cy = 162 + (i * 41) % 156
        parts.append(circ(cx, cy, 2.2, C["timber_dk"], op=0.25))
    # Cute pinned postcard & color swatch corners (leaving center clear for posters!)
    parts.append(circ(124, 162, 5.5, C["rose"], C["warm_line"], 1.5))
    parts.append(circ(490, 162, 5.5, C["sky"], C["warm_line"], 1.5))
    parts.append(circ(124, 318, 5.5, C["butter"], C["warm_line"], 1.5))
    parts.append(circ(490, 318, 5.5, C["mint"], C["warm_line"], 1.5))

    # Festive fabric bunting across upper right wall
    parts.append(path("M548 112 Q756 146 964 112", fill="none", stroke=C["warm_line"], sw=2.4))
    flags = [C["rose"], C["butter"], C["mint"], C["sky"], C["peri"], C["apricot"], C["sage"], C["berry"]]
    for i in range(8):
        t = (i + 0.5) / 8
        fx = 556 + t * 398
        fy = 112 + math.sin(t * math.pi) * 18
        parts.append(poly([(fx - 18, fy), (fx + 18, fy), (fx, fy + 28)], fill=flags[i], stroke=C["cream"], sw=1.8))

    # Twin floating craft shelves (restY = 298, 404)
    parts.append(wall_shelf(558, 298, 394, h=15, top_col=C["cream"], face_col=C["oat"], brackets=2))
    parts.append(wall_shelf(558, 404, 394, h=15, top_col=C["cream"], face_col=C["oat"], brackets=2))

    # Wide craft desk on left (restY = 488, grounded to floor_y = 626)
    parts.append(study_desk(78, 488, 464, floor_y=floor_y, drawer_col=C["butter_wash"], pedestal_right=False))

    # Cushioned mint studio reading bench on right (restY = 544, grounded to floor_y = 626)
    parts.append(floor_shadow(759, floor_y + 2, 366, 16, op=0.17))
    parts.append(rrect(584, 554, 350, floor_y - 554, r=12, fill=C["cream"], stroke=C["warm_line"], sw=2.4))
    # Two wooden storage cubbies inside bench
    for cx in (602, 770):
        parts.append(rrect(cx, 568, 146, 46, r=8, fill=C["oat"], stroke=C["sand"], sw=1.8))
        parts.append(rrect(cx + 46, 584, 54, 10, r=5, fill=C["timber"]))
    # Tufted veranda-mint cushion at exact restY = 544
    parts.append(rrect(574, 536, 370, 26, r=13, fill=C["mint"], stroke=C["warm_line"], sw=2.4))
    parts.append(rrect(582, 540, 354, 7, r=4, fill=C["mint_wash"], op=0.7))
    for bx in (648, 759, 870):
        parts.append(circ(bx, 549, 3.5, C["mint_sh"]))
    return "".join(parts)


def room_korean_kitchen():
    """3. Warm Korean Home Kitchen — ZERO floating fridge or cabinets!"""
    floor_y = 626
    parts = [
        wall_beadboard("#FDF2E6", wainscot_col=None, floor_y=floor_y, stripe_col="#FFFFFF", stripe_op=0.14, motif="tiles"),
        wood_floor(floor_y=floor_y, plank_a="#EED1AC", plank_b="#E6C399", plank_c="#F2D9B8"),
        sunbeam(240, 520, 880, 540, "#FFF7D6", 0.22),
        flat_runner_rug(138, 668, 748, 86, fill=C["peach_wash"], band=C["rose"], accent=C["cream"]),
    ]
    # Retro rounded pastel veranda-mint refrigerator — GROUNDED SOLIDLY ON FLOOR_Y!
    parts.append(floor_shadow(155, floor_y + 3, 210, 16, op=0.18))
    # Short retro feet on floor_y
    for fx in (76, 212):
        parts.append(rrect(fx, floor_y - 12, 22, 14, r=5, fill=C["cocoa"]))
    # Fridge body reaching y=162..618
    parts.append(rrect(56, 162, 198, floor_y - 170, r=28, fill=C["mint"], stroke=C["warm_line"], sw=2.8))
    # Lit highlight band on left side of retro fridge
    parts.append(rrect(68, 178, 22, floor_y - 208, r=11, fill=C["mint_wash"], op=0.65))
    # Subtle door panel inside wall zone (x:72..238, y:184..408)
    parts.append(rrect(70, 180, 168, 228, r=16, fill="#A5D6CA", op=0.45))
    # Freezer divider seam
    parts.append(line(60, 424, 250, 424, C["mint_sh"], 3.2))
    # Curved cream/brass retro handles
    parts.append(rrect(228, 258, 12, 78, r=6, fill=C["cream"], stroke=C["warm_line"], sw=2.0))
    parts.append(rrect(228, 448, 12, 58, r=6, fill=C["cream"], stroke=C["warm_line"], sw=2.0))

    # Open honey-oak dish shelf (restY = 286)
    parts.append(wall_shelf(288, 286, 662, h=16, brackets=3))

    # Kitchen cabinetry + butcher-block countertop (restY = 452) GROUNDED TO FLOOR_Y!
    parts.append(floor_shadow(509, floor_y + 3, 464, 16, op=0.18))
    parts.append(rrect(282, 464, 454, floor_y - 464, r=10, fill=C["cream"], stroke=C["warm_line"], sw=2.4))
    # Recessed sage toe-kick at very bottom
    parts.append(rrect(290, floor_y - 14, 438, 14, r=4, fill=C["mint_sh"], op=0.75))
    # Three shaker cabinet doors
    for i in range(3):
        dx = 296 + i * 144
        parts.append(rrect(dx, 480, 134, 124, r=8, fill=C["oat"], stroke=C["sand"], sw=2.0))
        parts.append(rrect(dx + 12, 492, 110, 100, r=5, fill=C["cream"], stroke=C["ledge"], sw=1.5))
        parts.append(circ(dx + 67, 508, 5.5, C["timber"], C["warm_line"], 1.8))
    # Thick butcher-block oak countertop at exact restY = 452!
    parts.append(rrect(274, 452, 470, 18, r=7, fill=C["timber"], stroke=C["warm_line"], sw=2.4))
    parts.append(rrect(278, 454, 462, 6, r=3, fill=C["timber_hi"], op=0.9))

    # Cozy Korean breakfast banquette on right (restY = 540, grounded to floor_y = 626)
    parts.append(floor_shadow(863, floor_y + 3, 222, 16, op=0.17))
    # Wooden wainscot backrest
    parts.append(rrect(760, 444, 206, 98, r=18, fill=C["apricot_wash"], stroke=C["warm_line"], sw=2.4))
    for bx in range(788, 954, 34):
        parts.append(line(bx, 454, bx, 532, C["apricot"], 2.0, op=0.4))
    # Solid paneled base down to floor_y
    parts.append(rrect(762, 554, 202, floor_y - 554, r=8, fill=C["cream"], stroke=C["warm_line"], sw=2.2))
    parts.append(rrect(778, 568, 170, 42, r=6, fill=C["oat"], stroke=C["sand"], sw=1.6))
    # Plump peach-terracotta cushion top at exact restY = 540!
    parts.append(rrect(754, 534, 218, 28, r=13, fill=C["peach"], stroke=C["warm_line"], sw=2.4))
    parts.append(rrect(762, 538, 202, 7, r=4, fill=C["peach_wash"], op=0.7))
    return "".join(parts)


def room_fairy_playroom():
    """4. Whimsical Fairy Playroom — real grounded twin bookcases, windowseat & cloud table!"""
    floor_y = 626
    parts = [
        wall_beadboard("#F2EEFB", wainscot_col="#EAE3F7", wainscot_y=468, stripe_col="#FFFFFF", stripe_op=0.28, floor_y=floor_y, motif="stars"),
        wood_floor(floor_y=floor_y),
        sunbeam(280, 560, 860, 520, "#FFF6D6", 0.20),
        flat_oval_rug(512, 708, 376, 56, fill=C["peri_wash"], trim=C["cream"], stripe_col=C["butter"]),
    ]
    # Center fairytale garland across play-wall-center (x:334..690, y:122..308)
    parts.append(path("M324 114 Q512 152 700 114", fill="none", stroke=C["peri_sh"], sw=2.5))
    bunting = [C["rose"], C["butter"], C["mint"], C["sky"], C["apricot"], C["berry"], C["sage"]]
    for i in range(7):
        t = (i + 0.5) / 7
        fx = 336 + t * 352
        fy = 116 + math.sin(t * math.pi) * 18
        parts.append(poly([(fx - 16, fy), (fx + 16, fy), (fx, fy + 26)], fill=bunting[i], stroke=C["cream"], sw=1.8))

    # Twin full-height storybook cubby bookcases (shelves at restY = 264, 392; grounded to floor_y!)
    for bx in (54, 716):
        parts.append(floor_shadow(bx + 127, floor_y + 3, 260, 16, op=0.18))
        # Outer arched-crown cream bookcase frame
        parts.append(rrect(bx, 152, 254, floor_y - 152, r=16, fill=C["cream"], stroke=C["warm_line"], sw=2.6))
        # Cute pastel recessed cubby interior
        parts.append(rrect(bx + 14, 168, 226, floor_y - 196, r=10, fill="#ECE4F9", stroke=C["peri_wash"], sw=1.8))
        # Grounded plinth base
        parts.append(rrect(bx + 8, floor_y - 24, 238, 24, r=6, fill=C["oat"], stroke=C["warm_line"], sw=2.0))
        # Shelf planks at EXACT restY = 264 and 392, plus lower cubby divider at 518
        for sy in (264, 392, 518):
            parts.append(rrect(bx + 14, sy + 14, 226, 10, r=4, fill="#6C4E3A", op=0.10))
            parts.append(rrect(bx + 10, sy, 234, 15, r=5, fill=C["timber_hi"], stroke=C["warm_line"], sw=2.0))
        # Cute star cutouts in bookcase crown
        parts.append(tiny_star(bx + 127, 160, 6.5, C["butter"]))

    # Center scalloped fairy alcove window seat (restY = 474, grounded to floor_y = 626)
    parts.append(floor_shadow(512, floor_y + 2, 376, 16, op=0.15))
    parts.append(rrect(326, 482, 372, floor_y - 482, r=12, fill=C["cream"], stroke=C["warm_line"], sw=2.4))
    for dx in (346, 522):
        parts.append(rrect(dx, 500, 156, 52, r=8, fill=C["berry_wash"], stroke=C["sand"], sw=1.8))
        parts.append(circ(dx + 78, 526, 5.5, C["butter"], C["warm_line"], 1.8))
    # Quilted berry-pink cushion top at exact restY = 474!
    parts.append(rrect(322, 466, 380, 26, r=13, fill=C["berry"], stroke=C["warm_line"], sw=2.4))
    parts.append(rrect(330, 470, 364, 7, r=4, fill=C["berry_wash"], op=0.7))

    # Cute low toddler cloud play-table in foreground (restY = 588, grounded to floor_y + 30 on rug!)
    table_floor = 656
    parts.append(floor_shadow(512, table_floor + 2, 336, 16, op=0.16))
    for lx, tilt in ((378, -6), (628, 6)):
        parts.append(poly([
            (lx, 600), (lx + 18, 600), (lx + 16 + tilt, table_floor), (lx + 2 + tilt, table_floor)
        ], fill=C["timber"], stroke=C["warm_line"], sw=2.2))
    parts.append(rrect(342, 588, 340, 20, r=10, fill=C["cream"], stroke=C["warm_line"], sw=2.6))
    parts.append(rrect(350, 591, 324, 6, r=3, fill="#FFFFFF", op=0.9))
    return "".join(parts)


def room_living_room():
    """5. Cozy Pastel Living Room — real Bluey sofa, mid-century coffee table & tall oak bookcase!"""
    floor_y = 626
    parts = [
        wall_beadboard("#EDF6EE", wainscot_col="#DFEEE0", wainscot_y=456, stripe_col="#FFFFFF", stripe_op=0.22, floor_y=floor_y, motif="leaves"),
        wood_floor(floor_y=floor_y),
        sunbeam(180, 460, 820, 480, "#FFF6D6", 0.22),
        flat_oval_rug(440, 706, 340, 56, fill=C["oat"], trim=C["sage"], stripe_col=C["cream"]),
    ]
    # Gallery wall picture-rail molding around liv-wall (x:100..572, y:120..316)
    parts.append(rrect(94, 114, 484, 206, r=14, fill="none", stroke=C["cream"], sw=4.0, op=0.75))

    # Plush rounded apricot-peach Bluey sofa (restY = 472, grounded to floor_y = 626!)
    parts.append(floor_shadow(336, floor_y + 3, 504, 18, op=0.18))
    # Wooden bun feet on floor_y
    for fx in (110, 538):
        parts.append(rrect(fx, floor_y - 24, 22, 26, r=7, fill=C["timber_dk"], stroke=C["warm_line"], sw=2.0))
    # Sofa cushioned backrest (two plump back cushions)
    for cx in (110, 336):
        parts.append(rrect(cx, 356, 226, 128, r=30, fill=C["peach"], stroke=C["warm_line"], sw=2.6))
        parts.append(rrect(cx + 12, 366, 202, 16, r=8, fill=C["peach_wash"], op=0.55))
    # Sofa base apron
    parts.append(rrect(98, 518, 476, 88, r=16, fill=C["peach_sh"], stroke=C["warm_line"], sw=2.6))
    # Two plump seat cushions with top surface at exact restY = 472!
    for cx in (112, 336):
        parts.append(rrect(cx, 466, 224, 58, r=20, fill=C["peach"], stroke=C["warm_line"], sw=2.4))
        parts.append(rrect(cx + 10, 471, 204, 10, r=5, fill=C["peach_wash"], op=0.65))
    # Rolled armrests
    for ax in (80, 542):
        parts.append(rrect(ax, 428, 50, 148, r=24, fill=C["peach_sh"], stroke=C["warm_line"], sw=2.6))
        parts.append(rrect(ax + 6, 434, 38, 22, r=11, fill=C["peach"], op=0.8))

    # Mid-century honey-oak coffee table in foreground (restY = 584, grounded at y = 666 on rug!)
    table_floor = 666
    parts.append(floor_shadow(336, table_floor + 2, 372, 16, op=0.17))
    for lx, tilt in ((184, -8), (470, 8)):
        parts.append(poly([
            (lx, 598), (lx + 18, 598), (lx + 16 + tilt, table_floor), (lx + 2 + tilt, table_floor)
        ], fill=C["timber_sh"], stroke=C["warm_line"], sw=2.2))
    # Lower magazine slat shelf
    parts.append(rrect(192, 636, 288, 10, r=4, fill=C["timber"], stroke=C["warm_line"], sw=1.8))
    parts.append(rrect(146, 584, 380, 20, r=10, fill=C["timber"], stroke=C["warm_line"], sw=2.6))
    parts.append(rrect(152, 587, 368, 6, r=3, fill=C["timber_hi"], op=0.9))

    # Tall arched honey-oak bookcase on right (restY = 248, 382, 516; grounded to floor_y = 626!)
    parts.append(floor_shadow(797, floor_y + 3, 344, 18, op=0.18))
    parts.append(rrect(628, 126, 338, floor_y - 126, r=18, fill=C["timber"], stroke=C["warm_line"], sw=2.8))
    parts.append(rrect(646, 144, 302, floor_y - 172, r=10, fill=C["oat"], stroke=C["timber_sh"], sw=1.8))
    parts.append(rrect(636, floor_y - 24, 322, 24, r=6, fill=C["timber_sh"], stroke=C["warm_line"], sw=2.0))
    for sy in (248, 382, 516):
        parts.append(rrect(646, sy + 14, 302, 12, r=4, fill="#6C4E3A", op=0.11))
        parts.append(rrect(640, sy, 314, 16, r=5, fill=C["timber_hi"], stroke=C["warm_line"], sw=2.2))
    return "".join(parts)


def room_starlight_balcony():
    """6. Dreamy Starlight Balcony — SERENE TWILIGHT SKY, moon, stars, conservatory posts & grounded shelves!"""
    floor_y = 626
    parts = [
        # Smooth serene storybook twilight gradient (ZERO near-black, zero harsh banding!)
        '<defs><linearGradient id="twilight_sky" x1="0" y1="0" x2="0" y2="1">'
        '<stop offset="0%" stop-color="#4F5A8E"/>'
        '<stop offset="38%" stop-color="#767EB5"/>'
        '<stop offset="72%" stop-color="#B9A6D1"/>'
        '<stop offset="100%" stop-color="#F2C8C6"/>'
        '</linearGradient></defs>',
        rrect(0, 0, W, floor_y, fill="url(#twilight_sky)"),
        # Layered twilight hills in distance
        ell(280, 565, 390, 128, fill="#6B74A6", op=0.88),
        ell(740, 578, 420, 138, fill="#5B6594", op=0.94),
        # Silhouette gum trees on twilight ridge
        ell(354, 474, 42, 23, fill="#505B86"),
        line(354, 488, 354, 524, "#505B86", 6),
        ell(676, 478, 46, 25, fill="#505B86"),
        line(676, 492, 676, 530, "#505B86", 6),
        # True glowing buttercup crescent moon (zero cutout artifact!)
        circ(698, 178, 36, fill="#FDF2CC", op=0.22),
        path("M706 153 A25 25 0 1 0 718 197 A20 20 0 1 1 706 153 Z", fill=C["butter_wash"]),
    ]
    # Twinkling storybook twilight stars
    for sx, sy, sr in [(306, 162, 7), (382, 140, 9), (468, 184, 6), (558, 146, 8), (626, 204, 6.5), (344, 232, 5.5), (512, 234, 6)]:
        parts.append(tiny_star(sx, sy, sr, "#FDF2CC", op=0.92))

    # Cream wooden veranda balustrade across lower balcony opening
    parts.append(rrect(252, 472, 520, 16, r=5, fill=C["cream"], stroke=C["soft_line"], sw=2.2))
    for bx in range(276, 764, 44):
        parts.append(rrect(bx, 486, 14, floor_y - 486, r=4, fill=C["oat"], stroke=C["soft_line"], sw=1.8))

    # Left & right conservatory paneled columns wide enough to hold the botanical shelves cleanly!
    for px in (0, 744):
        col_w = 280
        parts.append(rrect(px, 0, col_w, floor_y, fill="#E3E6F5"))
        for vx in range(px + 22, px + col_w - 14, 34):
            parts.append(line(vx, 0, vx, floor_y, "#FFFFFF", 1.8, op=0.45))
        trim_x = (col_w - 18) if px == 0 else px
        parts.append(rrect(trim_x, 0, 18, floor_y, fill=C["cream"], stroke=C["soft_line"], sw=2.2))

    # Arched veranda header valence across top (frames bal-wall x:245..779, y:120..258 cleanly!)
    parts.append(rrect(262, 0, 500, 114, fill="#E3E6F5"))
    parts.append(rrect(262, 104, 500, 18, r=5, fill=C["cream"], stroke=C["soft_line"], sw=2.2))
    # Subtle glass mullions on veranda arch
    parts.append(line(432, 122, 432, 472, C["cream"], 7, op=0.68))
    parts.append(line(592, 122, 592, 472, C["cream"], 7, op=0.68))

    # Warm honey-cedar veranda deck floor + twilight moonlit rug
    parts.append(wood_floor(floor_y=floor_y, plank_a="#CFA074", plank_b="#C49367", plank_c="#D6A97E", seam="#8F6746"))
    parts.append(sunbeam(320, 620, 860, 480, "#FDF2CC", 0.13))
    parts.append(flat_oval_rug(512, 706, 356, 54, fill=C["peri_wash"], trim=C["butter"], stripe_col=C["cream"]))

    # Left & right botanical shelves mounted solidly to conservatory columns (restY = 286)
    parts.append(wall_shelf(52, 286, 232, h=16, brackets=2))
    parts.append(wall_shelf(740, 286, 232, h=16, brackets=2))

    # Sunroom timber daybed on left (restY = 512, grounded solidly to floor_y = 626)
    parts.append(floor_shadow(292, floor_y + 3, 456, 18, op=0.20))
    # Timber daybed frame & armrests
    parts.append(rrect(68, 446, 448, 166, r=20, fill=C["timber"], stroke=C["warm_line"], sw=2.6))
    parts.append(rrect(82, 460, 420, 68, r=12, fill=C["cream"], stroke=C["soft_line"], sw=1.8))
    # Cushioned mattress top at exact restY = 512 + knitted periwinkle throw blanket
    parts.append(rrect(76, 506, 432, 44, r=16, fill=C["cream"], stroke=C["soft_line"], sw=2.2))
    parts.append(rrect(76, 534, 432, 54, r=14, fill=C["peri"], stroke=C["warm_line"], sw=2.2))
    for tx in range(114, 484, 52):
        parts.append(line(tx, 542, tx, 582, C["peri_wash"], 2.4, op=0.65))
    for lx in (88, 474):
        parts.append(rrect(lx, 600, 22, floor_y - 598, r=5, fill=C["timber_dk"], stroke=C["warm_line"], sw=2.0))

    # Pastel cream veranda bistro table on right (restY = 502, grounded to floor_y = 626)
    parts.append(floor_shadow(759, floor_y + 3, 186, 16, op=0.20))
    parts.append(rrect(748, 518, 22, floor_y - 524, r=6, fill=C["oat"], stroke=C["warm_line"], sw=2.2))
    parts.append(ell(759, floor_y - 4, 74, 14, fill=C["cream"], stroke=C["warm_line"], sw=2.2))
    parts.append(rrect(586, 502, 346, 20, r=10, fill=C["cream"], stroke=C["warm_line"], sw=2.6))
    parts.append(rrect(594, 505, 330, 6, r=3, fill="#FFFFFF", op=0.9))
    return "".join(parts)


def room_bathroom():
    """7. Sunlit Storybook Bathroom — completely rebuilt flat Bluey picture-book bathroom!"""
    floor_y = 626
    parts = [
        wall_beadboard("#F2FAF7", wainscot_col="#DCF2EC", wainscot_y=446, stripe_col="#FFFFFF", stripe_op=0.35, floor_y=floor_y, motif="dots"),
        tile_floor(floor_y=floor_y),
        sunbeam(160, 440, 820, 460, "#FFF9DE", 0.22),
        flat_oval_rug(512, 706, 232, 48, fill=C["butter_wash"], trim=C["mint"], stripe_col=C["cream"]),
    ]
    # Arched cream-framed frosted vanity mirror / window on left (above bath-worktop)
    parts.append(rrect(126, 134, 344, 198, r=32, fill=C["cream"], stroke=C["warm_line"], sw=2.6))
    parts.append(rrect(142, 150, 312, 166, r=22, fill="#C4E6E2", stroke=C["mint_sh"], sw=1.8))
    # Soft sunlit reflection bands on mirror glass
    parts.append(poly([(176, 150), (236, 150), (186, 316), (144, 316)], fill="#E9F8F5", op=0.72))
    parts.append(poly([(256, 150), (282, 150), (232, 316), (206, 316)], fill="#E9F8F5", op=0.55))
    # Cute wall sconce dots flanking mirror
    for sx in (110, 486):
        parts.append(circ(sx, 214, 11, C["butter_wash"], C["warm_line"], 2.0))
        parts.append(circ(sx, 214, 5, C["butter"]))

    # Arched linen wall cabinet on right (bath-upper restY = 280, bath-lower restY = 404)
    parts.append(rrect(562, 146, 353, 294, r=18, fill=C["cream"], stroke=C["warm_line"], sw=2.6))
    parts.append(rrect(578, 162, 321, 262, r=10, fill="#E9F6F2", stroke=C["mint_wash"], sw=1.8))
    parts.append(wall_shelf(580, 280, 317, h=14, top_col=C["mint_wash"], face_col=C["mint"], brackets=0))
    parts.append(wall_shelf(580, 404, 317, h=14, top_col=C["mint_wash"], face_col=C["mint"], brackets=0))

    # Grounded veranda-mint bathroom vanity cabinet on left (bath-worktop restY = 472, down to floor_y = 626!)
    parts.append(floor_shadow(298, floor_y + 3, 392, 16, op=0.16))
    parts.append(rrect(116, 486, 364, floor_y - 486, r=12, fill=C["mint"], stroke=C["warm_line"], sw=2.6))
    parts.append(rrect(128, floor_y - 14, 340, 14, r=4, fill=C["mint_sh"]))
    for dx in (138, 308):
        parts.append(rrect(dx, 502, 148, 98, r=10, fill=C["cream"], stroke=C["mint_sh"], sw=2.0))
        parts.append(circ(dx + 74, 526, 5.5, C["butter"], C["warm_line"], 1.8))
    # Crisp marble-cream vanity counter top at EXACT restY = 472!
    parts.append(rrect(102, 472, 392, 18, r=8, fill=C["cream"], stroke=C["warm_line"], sw=2.4))
    parts.append(rrect(110, 475, 376, 5, r=3, fill="#FFFFFF"))

    # Adorable Bluey clawfoot soaking tub on right (grounded solidly at floor_y = 626!)
    parts.append(floor_shadow(748, floor_y + 3, 326, 16, op=0.17))
    # Brass swan faucet
    parts.append(path("M876 522 L876 492 Q876 480 858 480 L848 480", fill="none", stroke=C["butter_sh"], sw=8.0))
    parts.append(path("M876 522 L876 492 Q876 480 858 480 L848 480", fill="none", stroke=C["butter"], sw=4.0))
    # Little bubbly foam peeks above tub rim
    for bx, by, br in [(642, 514, 14), (664, 510, 17), (690, 514, 13), (714, 516, 11)]:
        parts.append(circ(bx, by, br, "#FFFFFF", C["sky_wash"], 2.0))
    # Claw feet touching floor_y
    for fx in (614, 864):
        parts.append(rrect(fx, floor_y - 24, 22, 26, r=8, fill=C["butter_sh"], stroke=C["warm_line"], sw=2.0))
    # Rounded porcelain tub shell
    parts.append(rrect(584, 518, 328, 92, r=36, fill=C["cream"], stroke=C["warm_line"], sw=2.8))
    parts.append(rrect(598, 524, 300, 22, r=11, fill=C["sky_wash"], stroke=C["mint"], sw=1.8))
    parts.append(rrect(576, 514, 344, 16, r=8, fill="#FFFFFF", stroke=C["warm_line"], sw=2.4))
    return "".join(parts)


def room_garden_shed():
    """8. Cozy Garden Shed — completely rebuilt sunlit honey-timber potting shed!"""
    floor_y = 626
    parts = [
        wall_beadboard("#F8EBD2", wainscot_col=None, floor_y=floor_y, stripe_col="#FFFFFF", stripe_op=0.14, motif="shiplap"),
        wood_floor(floor_y=floor_y, plank_a="#D9AE7E", plank_b="#CFA070", plank_c="#E0B889", seam="#9B7249"),
        sunbeam(140, 440, 840, 440, "#FFF6CC", 0.24),
        flat_runner_rug(284, 670, 456, 82, fill=C["sand"], band=C["sage"], accent=C["cream"]),
    ]
    # Charming sunlit greenhouse window on left looking out at backyard garden & hills!
    parts.append(gum_tree_window(124, 136, 336, 192, arched=False, curtains=None))

    # Timber potting pegboard & shelves on right (shed-upper restY = 280, shed-lower restY = 404)
    parts.append(rrect(560, 146, 356, 294, r=14, fill=C["oat"], stroke=C["warm_line"], sw=2.6))
    # Cute pegboard grid dots
    for py in range(170, 422, 28):
        for px in range(586, 900, 32):
            parts.append(circ(px, py, 2.2, C["timber_sh"], op=0.4))
    parts.append(wall_shelf(578, 280, 320, h=14, brackets=2))
    parts.append(wall_shelf(578, 404, 320, h=14, brackets=2))

    # Sturdy gardener's timber potting bench on left (shed-worktop restY = 472, grounded to floor_y = 626!)
    parts.append(floor_shadow(298, floor_y + 3, 396, 16, op=0.18))
    for lx in (122, 452):
        parts.append(rrect(lx, 486, 22, floor_y - 484, r=5, fill=C["timber_sh"], stroke=C["warm_line"], sw=2.2))
    # Lower slatted tool shelf + cute terracotta pot resting on it
    parts.append(rrect(128, 578, 340, 14, r=5, fill=C["timber"], stroke=C["warm_line"], sw=2.0))
    # Bench drawers under worktop
    parts.append(rrect(126, 486, 344, 62, r=8, fill=C["timber"], stroke=C["warm_line"], sw=2.2))
    for dx in (142, 306):
        parts.append(rrect(dx, 496, 148, 42, r=6, fill=C["oat"], stroke=C["timber_sh"], sw=1.8))
        parts.append(circ(dx + 74, 517, 5.0, C["sage_sh"], C["warm_line"], 1.8))
    # Thick timber potting bench top at EXACT restY = 472!
    parts.append(rrect(102, 472, 392, 18, r=7, fill=C["timber_hi"], stroke=C["warm_line"], sw=2.4))
    parts.append(rrect(108, 475, 380, 6, r=3, fill=C["cream"], op=0.55))

    # Raised wooden seedling planter box on right (grounded solidly on floor_y = 626!)
    parts.append(floor_shadow(744, floor_y + 3, 294, 16, op=0.18))
    # Cute flat Bluey seedlings sprouting out of rich cocoa soil!
    for sx in (664, 744, 824):
        parts.append(line(sx, 548, sx, 498, C["sage_sh"], 4.5))
        parts.append(f'<g transform="translate({sx-14} 508) rotate(-28)">' + ell(0, 0, 15, 8, fill=C["sage"], stroke=C["sage_sh"], sw=1.8) + "</g>")
        parts.append(f'<g transform="translate({sx+14} 496) rotate(26)">' + ell(0, 0, 15, 8, fill="#A5CD9F", stroke=C["sage_sh"], sw=1.8) + "</g>")
        parts.append(circ(sx, 492, 6, C["butter"], C["apricot_sh"], 1.5))
    parts.append(rrect(606, 540, 276, 20, r=8, fill="#7D5C43"))
    parts.append(rrect(600, 550, 288, floor_y - 550, r=10, fill=C["timber"], stroke=C["warm_line"], sw=2.6))
    parts.append(line(604, 588, 884, 588, C["timber_sh"], 2.2))
    parts.append(rrect(592, 546, 304, 15, r=6, fill=C["timber_hi"], stroke=C["warm_line"], sw=2.2))
    return "".join(parts)


def room_cozy_wardrobe():
    """9. BRAND-NEW Cozy Wardrobe — open timber armoire with brass hanging rail, shelves, mirror & ottoman!"""
    floor_y = 626
    parts = [
        wall_beadboard("#FDF1EB", wainscot_col="#FCE5DA", wainscot_y=456, stripe_col="#FFFFFF", stripe_op=0.25, floor_y=floor_y, motif="dots"),
        wood_floor(floor_y=floor_y),
        sunbeam(200, 500, 880, 520, "#FFF6D6", 0.22),
        flat_oval_rug(512, 706, 344, 54, fill=C["berry_wash"], trim=C["cream"], stripe_col=C["peach"]),
    ]
    # Open Queenslander Timber Wardrobe Armoire (left-center, x:96..610, y:118..floor_y)
    parts.append(floor_shadow(353, floor_y + 3, 526, 18, op=0.18))
    # Crown molding top
    parts.append(rrect(86, 118, 534, 22, r=10, fill=C["timber_hi"], stroke=C["warm_line"], sw=2.6))
    # Main wardrobe body grounded to floor_y
    parts.append(rrect(96, 136, 514, floor_y - 136, r=14, fill=C["timber"], stroke=C["warm_line"], sw=2.6))
    # Warm sunlit oat-linen interior
    parts.append(rrect(116, 150, 474, floor_y - 180, r=10, fill=C["cream"], stroke=C["timber_sh"], sw=1.8))
    # Subtle interior vertical lining stripes
    for vx in range(148, 578, 36):
        parts.append(line(vx, 154, vx, floor_y - 34, C["oat"], 2.0))
    # Grounded plinth base
    parts.append(rrect(104, floor_y - 28, 498, 28, r=6, fill=C["timber_sh"], stroke=C["warm_line"], sw=2.0))

    # Top hat/sweater shelf (ward-top-shelf restY = 234)
    parts.append(wall_shelf(116, 234, 474, h=14, brackets=0))

    # Brass Wardrobe Hanging Rail (ward-rail restY = 428, rod at y = 278!)
    parts.append(rrect(120, 274, 466, 9, r=4.5, fill=C["butter"], stroke=C["warm_line"], sw=2.0))
    parts.append(rrect(126, 276, 454, 3, r=1.5, fill=C["butter_wash"], op=0.85))
    # Wooden rod sockets on left & right walls
    parts.append(rrect(116, 268, 12, 22, r=4, fill=C["timber_sh"], stroke=C["warm_line"], sw=1.8))
    parts.append(rrect(578, 268, 12, 22, r=4, fill=C["timber_sh"], stroke=C["warm_line"], sw=1.8))

    # Lower shoe & basket cubby shelf (ward-shoe-shelf restY = 560)
    parts.append(wall_shelf(116, 560, 474, h=14, brackets=0))

    # Arched vanity wall mirror + dressing ottoman on right
    # Subtle framed wall panel above mirror/bench (ward-wall: x:650..950, y:124..270)
    parts.append(rrect(646, 120, 308, 154, r=16, fill="none", stroke=C["cream"], sw=4.0, op=0.8))
    # Arched brass dressing mirror behind ottoman (reflection clipped cleanly inside circle!)
    parts.append('<defs><clipPath id="ward_mirror">' + circ(803, 376, 78, fill="#fff") + '</clipPath></defs>')
    parts.append(circ(803, 376, 90, fill=C["butter"], stroke=C["warm_line"], sw=2.6))
    parts.append(circ(803, 376, 78, fill=C["sky_wash"], stroke=C["butter_sh"], sw=1.8))
    parts.append('<g clip-path="url(#ward_mirror)">'
                 + poly([(756, 294), (794, 294), (748, 458), (724, 458)], fill="#FFFFFF", op=0.68)
                 + poly([(814, 294), (830, 294), (784, 458), (768, 458)], fill="#FFFFFF", op=0.45)
                 + '</g>')
    parts.append(circ(803, 376, 78, fill="none", stroke=C["butter_sh"], sw=2.0))
    parts.append(circ(803, 286, 10, fill=C["butter_wash"], stroke=C["warm_line"], sw=2.0))

    # Cozy tufted dressing bench / ottoman (ward-bench restY = 536, grounded to floor_y = 626!)
    parts.append(floor_shadow(803, floor_y + 3, 298, 16, op=0.17))
    for lx in (682, 902):
        parts.append(rrect(lx, 568, 22, floor_y - 566, r=6, fill=C["timber"], stroke=C["warm_line"], sw=2.2))
    parts.append(rrect(666, 558, 274, 26, r=8, fill=C["timber_hi"], stroke=C["warm_line"], sw=2.2))
    # Tufted rose-blush seat top at exact restY = 536!
    parts.append(rrect(656, 530, 294, 34, r=16, fill=C["rose"], stroke=C["warm_line"], sw=2.4))
    parts.append(rrect(664, 534, 278, 8, r=4, fill=C["rose_wash"], op=0.65))
    for bx in (720, 803, 886):
        parts.append(circ(bx, 548, 4.0, C["rose_sh"]))
    return "".join(parts)


def room_reading_loft():
    """10. BRAND-NEW Sunlit Reading Loft — cozy attic library, porthole window, built-in bookshelves & tea nook!"""
    floor_y = 626
    parts = [
        wall_beadboard("#FDF7E8", wainscot_col="#F4E8CF", wainscot_y=456, stripe_col="#FFFFFF", stripe_op=0.22, floor_y=floor_y, motif="stars"),
        wood_floor(floor_y=floor_y, plank_a="#E4B784", plank_b="#DCA974", plank_c="#EBC293"),
        # Cozy attic sloped ceiling beam hints in upper corners
        poly([(0, 0), (140, 0), (0, 128)], fill=C["oat"], stroke=C["timber"], sw=4.0),
        poly([(W, 0), (W - 140, 0), (W, 128)], fill=C["oat"], stroke=C["timber"], sw=4.0),
        sunbeam(460, 740, 960, 560, "#FFF6D6", 0.22),
        flat_oval_rug(512, 706, 366, 56, fill=C["butter_wash"], trim=C["apricot"], stripe_col=C["sage"]),
    ]
    # Charming circular storybook porthole window above reading seat!
    cx, cy, rad = 696, 304, 104
    clip_id = "loft_port"
    parts.append(f'<defs><clipPath id="{clip_id}">{circ(cx, cy, rad - 8, fill="#fff")}</clipPath></defs>')
    port_scene = [
        rrect(cx - rad, cy - rad, rad * 2, rad * 2, fill="#AEDAF7"),
        ell(cx - 28, cy - 28, 36, 15, fill="#FFFFFF", op=0.9),
        ell(cx + 38, cy - 12, 28, 12, fill="#FFFFFF", op=0.85),
        ell(cx - 32, cy + 74, 110, 52, fill="#A4C9A5"),
        ell(cx + 46, cy + 84, 108, 54, fill="#8CB88E"),
        circ(cx + 42, cy - 42, 18, fill=C["butter_wash"]),
    ]
    parts.append(circ(cx, cy, rad, fill=C["cream"], stroke=C["warm_line"], sw=2.8))
    parts.append(f'<g clip-path="url(#{clip_id})">{"".join(port_scene)}</g>')
    parts.append(line(cx - rad + 8, cy, cx + rad - 8, cy, C["cream"], 7))
    parts.append(line(cx, cy - rad + 8, cx, cy + rad - 8, C["cream"], 7))
    parts.append(circ(cx, cy, rad - 8, fill="none", stroke=C["soft_line"], sw=2.2))

    # Tall built-in timber library bookcase on left (loft-shelf-1/2/3 restY = 266, 394, 522; grounded!)
    parts.append(floor_shadow(235, floor_y + 3, 362, 18, op=0.18))
    parts.append(rrect(58, 148, 354, floor_y - 148, r=16, fill=C["timber"], stroke=C["warm_line"], sw=2.8))
    parts.append(rrect(74, 164, 322, floor_y - 190, r=10, fill=C["oat"], stroke=C["timber_sh"], sw=1.8))
    parts.append(rrect(66, floor_y - 24, 338, 24, r=6, fill=C["timber_sh"], stroke=C["warm_line"], sw=2.0))
    for sy in (266, 394, 522):
        parts.append(rrect(74, sy + 14, 322, 12, r=4, fill="#6C4E3A", op=0.11))
        parts.append(rrect(70, sy, 330, 16, r=5, fill=C["timber_hi"], stroke=C["warm_line"], sw=2.2))

    # Cozy tufted window-seat reading nook on right (loft-seat restY = 514, grounded to floor_y = 626!)
    parts.append(floor_shadow(695, floor_y + 3, 504, 18, op=0.17))
    parts.append(rrect(448, 524, 494, floor_y - 524, r=12, fill=C["cream"], stroke=C["warm_line"], sw=2.4))
    for dx in (468, 628, 788):
        parts.append(rrect(dx, 542, 134, 66, r=8, fill=C["oat"], stroke=C["sand"], sw=1.8))
        parts.append(circ(dx + 67, 560, 5.0, C["timber"], C["warm_line"], 1.8))
    # Plush reading pillows tucked on right corner
    parts.append(rrect(846, 444, 78, 70, r=20, fill=C["butter"], stroke=C["warm_line"], sw=2.2))
    parts.append(rrect(794, 456, 72, 58, r=18, fill=C["sage"], stroke=C["warm_line"], sw=2.2))
    # Window seat cushion top at exact restY = 514!
    parts.append(rrect(442, 508, 506, 26, r=13, fill=C["apricot"], stroke=C["warm_line"], sw=2.4))
    parts.append(rrect(450, 512, 490, 7, r=4, fill=C["apricot_wash"], op=0.65))

    # Cute round honey-oak tea side-table in foreground (loft-table restY = 592, grounded at y = 668!)
    table_floor = 668
    parts.append(floor_shadow(554, table_floor + 2, 240, 14, op=0.16))
    for lx, tilt in ((464, -6), (626, 6)):
        parts.append(poly([
            (lx, 606), (lx + 16, 606), (lx + 14 + tilt, table_floor), (lx + 2 + tilt, table_floor)
        ], fill=C["timber_sh"], stroke=C["warm_line"], sw=2.0))
    parts.append(rrect(432, 592, 244, 18, r=9, fill=C["timber_hi"], stroke=C["warm_line"], sw=2.4))
    parts.append(rrect(440, 595, 228, 5, r=3, fill=C["cream"], op=0.6))
    return "".join(parts)


ROOMS = [
    ("bedroom", "Storybook Bedroom", room_bedroom, True),
    ("cozyWardrobe", "Cozy Wardrobe", room_cozy_wardrobe, False),
    ("bathroom", "Sunlit Bathroom", room_bathroom, False),
    ("koreanKitchen", "Korean Kitchen", room_korean_kitchen, True),
    ("livingRoom", "Pastel Living Room", room_living_room, True),
    ("artNook", "Sunny Art Nook", room_art_nook, True),
    ("fairyPlayroom", "Fairy Playroom", room_fairy_playroom, True),
    ("starlightBalcony", "Starlight Balcony", room_starlight_balcony, True),
    ("gardenShed", "Garden Shed", room_garden_shed, False),
    ("readingLoft", "Reading Loft", room_reading_loft, False),
]


def render_svg_to_png(svg_body, out_png, w=RENDER_W, h=RENDER_H):
    svg = (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" '
        f'viewBox="0 0 {W} {H}">{svg_body}</svg>'
    )
    with tempfile.TemporaryDirectory() as tmp:
        svg_path = Path(tmp) / "room.svg"
        svg_path.write_text(svg, encoding="utf-8")
        subprocess.run(
            ["rsvg-convert", "-w", str(w), "-h", str(h), str(svg_path), "-o", str(out_png)],
            check=True,
        )


def build_contact_sheet(rendered_paths):
    """Build a crisp showcase proof sheet of all 10 rebuilt Sunlit Storybook rooms."""
    PROOF_DIR.mkdir(parents=True, exist_ok=True)
    cols, rows = 5, 2
    thumb_w, thumb_h = 400, 326
    pad = 20
    header = 86
    footer = 46
    canvas_w = pad + cols * (thumb_w + pad)
    canvas_h = header + rows * (thumb_h + 36 + pad) + footer
    sheet = Image.new("RGB", (canvas_w, canvas_h), (253, 248, 238))
    draw = ImageDraw.Draw(sheet)

    try:
        font_title = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 30)
        font_sub = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 17)
        font_lbl = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 17)
    except Exception:
        font_title = font_sub = font_lbl = ImageFont.load_default()

    draw.text((pad, 18), "Glimmie Unpacking Overhaul — All 10 Sunlit Storybook Rooms (2x Retina Plates)", fill=(46, 64, 87), font=font_title)
    draw.text((pad, 56), "Flat Bluey picture-book craft • Zero floating furniture • Zero black ink • Exact 1:1 SurfaceZone alignment", fill=(91, 83, 76), font=font_sub)

    for idx, (rid, label, png_path) in enumerate(rendered_paths):
        c = idx % cols
        r = idx // cols
        x = pad + c * (thumb_w + pad)
        y = header + r * (thumb_h + 36 + pad)
        # Paper ledge behind card
        draw.rounded_rectangle([x, y + 4, x + thumb_w, y + thumb_h + 4], radius=16, fill=(216, 197, 163))
        im = Image.open(png_path).convert("RGB").resize((thumb_w, thumb_h), Image.Resampling.LANCZOS)
        sheet.paste(im, (x, y))
        draw.rounded_rectangle([x, y, x + thumb_w, y + thumb_h], radius=14, outline=(230, 215, 188), width=3)
        draw.text((x + 6, y + thumb_h + 8), f"{idx + 1}. {label} ({rid})", fill=(46, 64, 87), font=font_lbl)

    draw.text((pad, canvas_h - 32), "Generated by tools/unpacking/build_assets.py -> App/Resources/Games/Tidy/unpacking-room-*.png", fill=(91, 83, 76), font=font_sub)
    out = PROOF_DIR / "checkpoint1-rooms-showcase.jpg"
    sheet.save(out, quality=92)
    print(f"wrote showcase: {out.relative_to(ROOT)} ({canvas_w}x{canvas_h}, {out.stat().st_size} bytes)")
    return out


def main():
    TIDY_RES.mkdir(parents=True, exist_ok=True)
    rendered = []
    for rid, label, fn, sync_storybook in ROOMS:
        out_tidy = TIDY_RES / f"unpacking-room-{rid}.png"
        render_svg_to_png(fn(), out_tidy)
        if sync_storybook:
            out_sb = STORYBOOK_RES / f"tidy-room-{rid}.png"
            shutil.copyfile(out_tidy, out_sb)
        rendered.append((rid, label, out_tidy))
        print(f"rendered {rid:18s} -> {out_tidy.relative_to(ROOT)} ({out_tidy.stat().st_size} bytes)")
    build_contact_sheet(rendered)


if __name__ == "__main__":
    main()
