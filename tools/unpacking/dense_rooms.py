#!/usr/bin/env python3
"""Dense, cozy flat Bluey picture-book SVG room plate generator for all 10 Unpacking rooms.

Every room renders in the exact 1024x834 logical stage (rasterized at 2x Retina
-> 2048x1668 RGB) with:
- Exact 1:1 alignment to every `SurfaceZone` rect, `restY`, and `floorY=748`
- Warm storybook cocoa ink (#6E4E39 / #8C6A52), ZERO near-black ink
- Rich layered wallpaper motifs, wainscoting, crown molding, woodgrain planks,
  fringed braided rugs, curtains with tiebacks, architectural storytelling props,
  potted greenery, trailing vines, tufted cushions, quilted throws, and warm
  sunbeams so rooms feel cozy and lived-in even before the first box is tapped!
"""

from __future__ import annotations

import math
from typing import Dict, List

W, H = 1024, 834
FLOOR_Y = 632  # Visual baseboard / floor seam (walkable floor extends to y=748..834)
INK = "#6E4E39"
INK_SOFT = "#8D6B53"
CREAM = "#FDF8EE"
CREAM_WARM = "#F7ECD8"
WOOD_LIGHT = "#EAC38F"
WOOD_MID = "#C99259"
WOOD_DARK = "#9E6A3C"
BRASS = "#ECC052"
BRASS_SHADE = "#C7952D"
LEAF_LIGHT = "#9BD17E"
LEAF_MID = "#6AA966"
LEAF_DARK = "#4A7F4C"


def wrap_room(defs: str, body: str) -> str:
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" '
        f'viewBox="0 0 {W} {H}" stroke-linecap="round" stroke-linejoin="round">'
        f"<defs>{defs}</defs>{body}</svg>"
    )


def wall_shell(
    top_col: str,
    bot_col: str,
    wainscot_col: str = "#FBF3E4",
    wainscot_line: str = "#DFC8AC",
    wainscot_y: int = 446,
    pattern_id: str = "",
    crown_col: str = "#F9EFE0",
) -> str:
    pat_rect = (
        f'<rect x="0" y="0" width="{W}" height="{wainscot_y}" fill="url(#{pattern_id})" opacity="0.88"/>'
        if pattern_id
        else ""
    )
    slats = "".join(
        f'<line x1="{x}" y1="{wainscot_y+12}" x2="{x}" y2="{FLOOR_Y-18}" stroke="{wainscot_line}" stroke-width="1.8"/>'
        for x in range(28, W, 38)
    )
    return f"""
    <rect x="0" y="0" width="{W}" height="{FLOOR_Y}" fill="url(#wallGrad)"/>
    {pat_rect}
    <rect x="0" y="0" width="{W}" height="24" fill="{crown_col}"/>
    <line x1="0" y1="24" x2="{W}" y2="24" stroke="{INK_SOFT}" stroke-width="2.1" opacity="0.62"/>
    <line x1="0" y1="16" x2="{W}" y2="16" stroke="{wainscot_line}" stroke-width="1.7"/>
    <rect x="0" y="{wainscot_y}" width="{W}" height="{FLOOR_Y - wainscot_y}" fill="{wainscot_col}"/>
    {slats}
    <rect x="0" y="{wainscot_y-4}" width="{W}" height="15" fill="{crown_col}" stroke="{INK_SOFT}" stroke-width="1.9"/>
    <rect x="0" y="{FLOOR_Y-22}" width="{W}" height="22" fill="{crown_col}"/>
    <line x1="0" y1="{FLOOR_Y-22}" x2="{W}" y2="{FLOOR_Y-22}" stroke="{INK_SOFT}" stroke-width="1.9"/>
    <line x1="0" y1="{FLOOR_Y}" x2="{W}" y2="{FLOOR_Y}" stroke="{INK}" stroke-width="2.5"/>
    """


def wood_floor(c1: str = "#D9A46B", c2: str = "#E6B781", line: str = "#AF7E4D") -> str:
    planks = []
    ys = [632, 666, 704, 746, 790, 834]
    for i in range(len(ys) - 1):
        y0, y1 = ys[i], ys[i + 1]
        col = c1 if i % 2 == 0 else c2
        planks.append(f'<rect x="0" y="{y0}" width="{W}" height="{y1-y0}" fill="{col}"/>')
        planks.append(f'<line x1="0" y1="{y1}" x2="{W}" y2="{y1}" stroke="{line}" stroke-width="1.7" opacity="0.72"/>')
        offset = (i * 137) % 210
        for x in range(offset, W, 210):
            planks.append(f'<line x1="{x}" y1="{y0}" x2="{x}" y2="{y1}" stroke="{line}" stroke-width="1.6" opacity="0.62"/>')
        # subtle warm woodgrain arcs
        for gx in range(55 + (i * 73) % 140, W, 240):
            planks.append(
                f'<path d="M{gx} {(y0+y1)/2:.1f} Q{gx+42} {(y0+y1)/2-5:.1f} {gx+84} {(y0+y1)/2:.1f}" '
                f'fill="none" stroke="{line}" stroke-width="1.2" opacity="0.38"/>'
            )
    # Soft ambient floor shadow along baseboard
    planks.append(f'<rect x="0" y="{FLOOR_Y}" width="{W}" height="14" fill="{INK}" opacity="0.10"/>')
    return "".join(planks)


def braided_oval_rug(
    cx: float, cy: float, rx: float, ry: float,
    outer: str, mid: str, inner: str, stitch: str = "#FDF8EE"
) -> str:
    tassels = []
    for deg in range(0, 360, 12):
        rad = math.radians(deg)
        x1 = cx + math.cos(rad) * (rx + 1)
        y1 = cy + math.sin(rad) * (ry + 1)
        x2 = cx + math.cos(rad) * (rx + 8)
        y2 = cy + math.sin(rad) * (ry + 4.5)
        tassels.append(f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" stroke="{INK_SOFT}" stroke-width="1.7" opacity="0.65"/>')
    return f"""
    <ellipse cx="{cx}" cy="{cy+6}" rx="{rx+8}" ry="{ry+4}" fill="{INK}" opacity="0.11"/>
    {''.join(tassels)}
    <ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="{outer}" stroke="{INK}" stroke-width="2.3"/>
    <ellipse cx="{cx}" cy="{cy}" rx="{rx*0.85:.1f}" ry="{ry*0.80:.1f}" fill="{mid}" stroke="{stitch}" stroke-width="2.4" stroke-dasharray="9 6"/>
    <ellipse cx="{cx}" cy="{cy}" rx="{rx*0.64:.1f}" ry="{ry*0.58:.1f}" fill="{inner}" stroke="{INK_SOFT}" stroke-width="1.4" opacity="0.88"/>
    <ellipse cx="{cx}" cy="{cy}" rx="{rx*0.42:.1f}" ry="{ry*0.36:.1f}" fill="none" stroke="{stitch}" stroke-width="1.8" stroke-dasharray="5 5"/>
    """


def fringed_rect_rug(x: float, y: float, w: float, h: float, base: str, stripe: str, accent: str) -> str:
    fringe = []
    for fy in range(int(y + 5), int(y + h - 3), 7):
        fringe.append(f'<line x1="{x-12}" y1="{fy}" x2="{x}" y2="{fy}" stroke="{CREAM_WARM}" stroke-width="2.4"/>')
        fringe.append(f'<line x1="{x-12}" y1="{fy}" x2="{x}" y2="{fy}" stroke="{INK_SOFT}" stroke-width="1.1"/>')
        fringe.append(f'<line x1="{x+w}" y1="{fy}" x2="{x+w+12}" y2="{fy}" stroke="{CREAM_WARM}" stroke-width="2.4"/>')
        fringe.append(f'<line x1="{x+w}" y1="{fy}" x2="{x+w+12}" y2="{fy}" stroke="{INK_SOFT}" stroke-width="1.1"/>')
    return f"""
    <rect x="{x-6}" y="{y+5}" width="{w+12}" height="{h}" rx="8" fill="{INK}" opacity="0.10"/>
    {''.join(fringe)}
    <rect x="{x}" y="{y}" width="{w}" height="{h}" rx="7" fill="{base}" stroke="{INK}" stroke-width="2.3"/>
    <rect x="{x+18}" y="{y+2}" width="12" height="{h-4}" fill="{stripe}"/>
    <rect x="{x+36}" y="{y+2}" width="6" height="{h-4}" fill="{accent}"/>
    <rect x="{x+w-30}" y="{y+2}" width="12" height="{h-4}" fill="{stripe}"/>
    <rect x="{x+w-42}" y="{y+2}" width="6" height="{h-4}" fill="{accent}"/>
    <rect x="{x+10}" y="{y+10}" width="{w-20}" height="{h-20}" rx="4" fill="none" stroke="{CREAM}" stroke-width="2" stroke-dasharray="7 5" opacity="0.85"/>
    """


def potted_floor_plant(cx: float, base_y: float, pot_col: str = "#DA8963", scale: float = 1.0) -> str:
    s = scale
    return f"""
    <g transform="translate({cx},{base_y}) scale({s:.2f})">
      <ellipse cx="0" cy="2" rx="34" ry="8" fill="{INK}" opacity="0.16"/>
      <path d="M0 -52 C-12 -88 -26 -110 -34 -128" fill="none" stroke="{LEAF_DARK}" stroke-width="3.2"/>
      <path d="M0 -52 C14 -92 26 -112 34 -130" fill="none" stroke="{LEAF_DARK}" stroke-width="3.2"/>
      <path d="M0 -54 L0 -144" fill="none" stroke="{LEAF_DARK}" stroke-width="3.4"/>
      <path d="M0 -52 C-24 -76 -40 -82 -52 -90" fill="none" stroke="{LEAF_DARK}" stroke-width="2.8"/>
      <path d="M0 -52 C24 -76 40 -82 52 -90" fill="none" stroke="{LEAF_DARK}" stroke-width="2.8"/>
      <ellipse cx="-38" cy="-124" rx="15" ry="22" transform="rotate(-36 -38 -124)" fill="{LEAF_MID}" stroke="{INK}" stroke-width="2"/>
      <ellipse cx="38" cy="-126" rx="15" ry="22" transform="rotate(36 38 -126)" fill="{LEAF_MID}" stroke="{INK}" stroke-width="2"/>
      <ellipse cx="0" cy="-146" rx="16" ry="24" fill="{LEAF_LIGHT}" stroke="{INK}" stroke-width="2"/>
      <ellipse cx="-48" cy="-88" rx="14" ry="20" transform="rotate(-58 -48 -88)" fill="{LEAF_DARK}" stroke="{INK}" stroke-width="2"/>
      <ellipse cx="48" cy="-88" rx="14" ry="20" transform="rotate(58 48 -88)" fill="{LEAF_DARK}" stroke="{INK}" stroke-width="2"/>
      <ellipse cx="-20" cy="-98" rx="13" ry="19" transform="rotate(-18 -20 -98)" fill="{LEAF_LIGHT}" stroke="{INK}" stroke-width="1.9"/>
      <ellipse cx="20" cy="-98" rx="13" ry="19" transform="rotate(18 20 -98)" fill="{LEAF_LIGHT}" stroke="{INK}" stroke-width="1.9"/>
      <path d="M-26 -54 L26 -54 L21 0 L-21 0 Z" fill="{pot_col}" stroke="{INK}" stroke-width="2.3"/>
      <path d="M-23 -28 L23 -28" stroke="{CREAM}" stroke-width="5"/>
      <path d="M-22 -20 L22 -20" stroke="{INK_SOFT}" stroke-width="1.6" stroke-dasharray="4 4"/>
      <rect x="-30" y="-62" width="60" height="12" rx="6" fill="{pot_col}" stroke="{INK}" stroke-width="2.3"/>
      <line x1="-22" y1="-57" x2="12" y2="-57" stroke="#F8D8C2" stroke-width="2.5" opacity="0.7"/>
    </g>
    """


def trailing_vine(x: float, y: float, length: float = 88, side: int = 1) -> str:
    leaves = []
    pts = [f"M{x} {y}"]
    for i in range(1, 6):
        t = i / 5.0
        lx = x + math.sin(i * 1.3) * 8 * side
        ly = y + length * t
        pts.append(f"L{lx:.1f} {ly:.1f}")
        ang = 32 * side if i % 2 == 0 else -32 * side
        col = LEAF_LIGHT if i % 2 == 0 else LEAF_MID
        leaves.append(
            f'<ellipse cx="{lx + (7 if i%2==0 else -7)*side:.1f}" cy="{ly:.1f}" '
            f'rx="8.5" ry="5" transform="rotate({ang} {lx:.1f} {ly:.1f})" '
            f'fill="{col}" stroke="{INK}" stroke-width="1.5"/>'
        )
    return f'<path d="{" ".join(pts)}" fill="none" stroke="{LEAF_DARK}" stroke-width="2"/>' + "".join(leaves)


def bunting(x1: float, y1: float, x2: float, y2: float, sag: float, colors: List[str], count: int = 9) -> str:
    mx = (x1 + x2) / 2
    my = (y1 + y2) / 2 + sag
    flags = []
    for i in range(count):
        t0 = (i + 0.12) / count
        t1 = (i + 0.88) / count
        tm = (t0 + t1) / 2
        def qpt(t: float):
            px = (1 - t) ** 2 * x1 + 2 * (1 - t) * t * mx + t ** 2 * x2
            py = (1 - t) ** 2 * y1 + 2 * (1 - t) * t * my + t ** 2 * y2
            return px, py
        ax, ay = qpt(t0)
        bx, by = qpt(t1)
        cx, cy = qpt(tm)
        col = colors[i % len(colors)]
        flags.append(
            f'<polygon points="{ax:.1f},{ay:.1f} {bx:.1f},{by:.1f} {cx:.1f},{cy+24:.1f}" '
            f'fill="{col}" stroke="{INK}" stroke-width="1.6"/>'
        )
    return f'<path d="M{x1} {y1} Q{mx} {my} {x2} {y2}" fill="none" stroke="{INK_SOFT}" stroke-width="2.1"/>' + "".join(flags)


def built_in_book_cluster(x: float, rest_y: float, books: List[tuple]) -> str:
    """Small subtle decorative book cluster tucked flush against a bookcase corner (out of item center)."""
    out = []
    cx = x
    for bw, bh, col, tilt in books:
        if tilt == 0:
            out.append(
                f'<rect x="{cx}" y="{rest_y - bh}" width="{bw}" height="{bh}" rx="2.5" '
                f'fill="{col}" stroke="{INK}" stroke-width="1.7"/>'
                f'<line x1="{cx+3}" y1="{rest_y-bh+9}" x2="{cx+bw-3}" y2="{rest_y-bh+9}" stroke="{CREAM}" stroke-width="2"/>'
                f'<line x1="{cx+3}" y1="{rest_y-10}" x2="{cx+bw-3}" y2="{rest_y-10}" stroke="{BRASS}" stroke-width="2"/>'
            )
            cx += bw + 1
        else:
            out.append(
                f'<g transform="translate({cx+bw/2},{rest_y}) rotate({tilt})">'
                f'<rect x="{-bw/2}" y="{-bh}" width="{bw}" height="{bh}" rx="2.5" '
                f'fill="{col}" stroke="{INK}" stroke-width="1.7"/>'
                f'<line x1="{-bw/2+3}" y1="{-bh+9}" x2="{bw/2-3}" y2="{-bh+9}" stroke="{CREAM}" stroke-width="2"/>'
                f"</g>"
            )
            cx += bw + 5
    return "".join(out)


def shelf_plank(x: float, rest_y: float, w: float, thick: float = 16) -> str:
    return f"""
    <path d="M{x+24} {rest_y+thick} L{x+24} {rest_y+thick+22} Q{x+42} {rest_y+thick+18} {x+46} {rest_y+thick} Z" fill="{WOOD_DARK}" stroke="{INK}" stroke-width="1.8"/>
    <path d="M{x+w-24} {rest_y+thick} L{x+w-24} {rest_y+thick+22} Q{x+w-42} {rest_y+thick+18} {x+w-46} {rest_y+thick} Z" fill="{WOOD_DARK}" stroke="{INK}" stroke-width="1.8"/>
    <rect x="{x}" y="{rest_y+thick}" width="{w}" height="8" rx="4" fill="{INK}" opacity="0.10"/>
    <rect x="{x}" y="{rest_y}" width="{w}" height="{thick}" rx="5" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.2"/>
    <line x1="{x+8}" y1="{rest_y+4}" x2="{x+w-8}" y2="{rest_y+4}" stroke="{WOOD_LIGHT}" stroke-width="2.6" opacity="0.8"/>
    """


def shadow_oval(cx: float, cy: float, rx: float, ry: float, op: float = 0.16) -> str:
    return f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="{INK}" opacity="{op}"/>'


# ---------------------------------------------------------------------------
# All 10 Dense, Lush Sunlit Storybook Room Plates
# ---------------------------------------------------------------------------

def render_bedroom() -> str:
    defs = """
    <linearGradient id="wallGrad" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#FAD4DE"/><stop offset="100%" stop-color="#F5B8C8"/>
    </linearGradient>
    <pattern id="patBed" width="44" height="44" patternUnits="userSpaceOnUse">
      <circle cx="11" cy="11" r="3.2" fill="#E991A8" opacity="0.62"/>
      <circle cx="33" cy="33" r="3.2" fill="#E991A8" opacity="0.62"/>
      <path d="M30 11 L36 11 M33 8 L33 14" stroke="#E2829B" stroke-width="1.6" opacity="0.58"/>
      <circle cx="11" cy="33" r="1.8" fill="#FFF2C6" opacity="0.72"/>
    </pattern>
    <linearGradient id="bedSky" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#78C6F2"/><stop offset="100%" stop-color="#C8EEFF"/>
    </linearGradient>
    <linearGradient id="sunBeam" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0%" stop-color="#FFF2AE" stop-opacity="0.40"/>
      <stop offset="100%" stop-color="#FFF2AE" stop-opacity="0"/>
    </linearGradient>
    """
    body = [
        wall_shell("#FAD4DE", "#F5B8C8", "#FBF1E3", "#E3CBB5", 448, "patBed"),
        wood_floor("#DA9F64", "#E7B47C", "#AD7B48"),
        # Warm window sunbeam across desk & floor
        '<polygon points="245,360 455,360 650,748 340,748" fill="url(#sunBeam)"/>',
        # Braided coral-rose pastel rug
        braided_oval_rug(512, 712, 276, 65, "#EB9EB2", "#F9D6DF", "#FDF5EC", "#FFFFFF"),
        # Decorative pastel bunting across right wall above shelf
        bunting(514, 118, 944, 118, 22, ["#EA7F8A", "#F4C952", "#88C47B", "#6EC0AE", "#A48FD8"], 9),
        # Cute framed mini moon-and-cloud print on far left wall margin (doesn't block wall-left center)
        f'<rect x="18" y="378" width="40" height="48" rx="4" fill="{WOOD_MID}" stroke="{INK}" stroke-width="1.8"/>',
        f'<rect x="23" y="383" width="30" height="38" rx="2" fill="#9ED8F6"/>',
        '<circle cx="38" cy="398" r="7.5" fill="#F8DB7B"/>',
        # Arched sunlit cottage window centered at x=350, sill restY=364
        f'<path d="M248 360 L248 206 A102 102 0 0 1 452 206 L452 360 Z" fill="url(#bedSky)" stroke="{INK}" stroke-width="2.5"/>',
        '<circle cx="402" cy="186" r="24" fill="#FFE885"/>',
        '<ellipse cx="305" cy="182" rx="27" ry="13" fill="#FFFFFF" opacity="0.95"/>',
        '<ellipse cx="326" cy="178" rx="19" ry="11" fill="#FFFFFF" opacity="0.95"/>',
        '<path d="M250 326 Q306 276 364 316 Q410 342 450 304 L450 358 L250 358 Z" fill="#8ECA77"/>',
        '<path d="M250 340 Q320 310 392 338 Q424 348 450 332 L450 358 L250 358 Z" fill="#63A35F"/>',
        # Garden tree & blossom outside window
        f'<rect x="292" y="294" width="10" height="36" fill="{WOOD_DARK}"/>',
        '<circle cx="297" cy="278" r="25" fill="#73B568" stroke="#4D8247" stroke-width="1.7"/>',
        '<circle cx="288" cy="272" r="5.5" fill="#F9B0BE"/><circle cx="307" cy="278" r="5" fill="#F9B0BE"/>',
        # Window mullions & inner trim
        f'<line x1="350" y1="106" x2="350" y2="360" stroke="{CREAM}" stroke-width="7"/>',
        f'<line x1="250" y1="254" x2="450" y2="254" stroke="{CREAM}" stroke-width="7"/>',
        f'<path d="M248 360 L248 206 A102 102 0 0 1 452 206 L452 360 Z" fill="none" stroke="{CREAM}" stroke-width="9"/>',
        f'<path d="M244 360 L244 206 A106 106 0 0 1 456 206 L456 360 Z" fill="none" stroke="{INK}" stroke-width="2.4"/>',
        # Ruffled coral-blush curtains with tiebacks & brass rod
        f'<line x1="214" y1="118" x2="486" y2="118" stroke="{BRASS}" stroke-width="6.5"/>',
        f'<line x1="214" y1="118" x2="486" y2="118" stroke="{INK}" stroke-width="1.8"/>',
        f'<circle cx="212" cy="118" r="7.5" fill="{BRASS}" stroke="{INK}" stroke-width="1.8"/>',
        f'<circle cx="488" cy="118" r="7.5" fill="{BRASS}" stroke="{INK}" stroke-width="1.8"/>',
        f'<path d="M224 122 L284 122 C272 190 258 242 234 276 L266 364 L218 364 C222 284 220 202 224 122 Z" fill="#EC98AA" stroke="{INK}" stroke-width="2.2"/>',
        f'<path d="M240 124 C236 184 234 240 228 272" fill="none" stroke="#FAD0DA" stroke-width="3.2"/>',
        f'<rect x="220" y="268" width="24" height="8" rx="4" fill="{BRASS}" stroke="{INK}" stroke-width="1.6"/>',
        f'<path d="M476 122 L416 122 C428 190 442 242 466 276 L434 364 L482 364 C478 284 480 202 476 122 Z" fill="#EC98AA" stroke="{INK}" stroke-width="2.2"/>',
        f'<path d="M460 124 C464 184 466 240 472 272" fill="none" stroke="#FAD0DA" stroke-width="3.2"/>',
        f'<rect x="456" y="268" width="24" height="8" rx="4" fill="{BRASS}" stroke="{INK}" stroke-width="1.6"/>',
        # Windowsill restY=364
        shelf_plank(226, 364, 248, 15),
        # Right floating wall shelf restY=308
        shelf_plank(512, 308, 430, 16),
        trailing_vine(922, 322, 82, -1),
        # Cozy corner floor plant on far right
        potted_floor_plant(974, 636, "#DB7B56", 0.94),
        # ---- Cozy Storybook Bed (bed-bed surface x:68..473, restY=532) ----
        shadow_oval(270, 634, 212, 14, 0.17),
        # Panelled oak headboard
        f'<rect x="64" y="424" width="412" height="114" rx="18" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.5"/>',
        f'<rect x="78" y="438" width="384" height="88" rx="12" fill="{WOOD_LIGHT}" stroke="{INK_SOFT}" stroke-width="1.7"/>',
        "".join(f'<line x1="{x}" y1="440" x2="{x}" y2="524" stroke="{WOOD_MID}" stroke-width="1.7" opacity="0.7"/>' for x in range(114, 444, 36)),
        # Plump piped pillows + cute star cushion
        f'<rect x="92" y="460" width="154" height="68" rx="22" fill="{CREAM}" stroke="{INK}" stroke-width="2.2"/>',
        f'<rect x="102" y="470" width="134" height="48" rx="16" fill="none" stroke="#EC9EB2" stroke-width="2.2" stroke-dasharray="6 4"/>',
        f'<rect x="292" y="460" width="154" height="68" rx="22" fill="{CREAM}" stroke="{INK}" stroke-width="2.2"/>',
        f'<rect x="302" y="470" width="134" height="48" rx="16" fill="none" stroke="#EC9EB2" stroke-width="2.2" stroke-dasharray="6 4"/>',
        f'<rect x="228" y="476" width="84" height="54" rx="18" fill="#F6CE59" stroke="{INK}" stroke-width="2.1"/>',
        f'<circle cx="270" cy="503" r="8" fill="{CREAM}" stroke="{INK_SOFT}" stroke-width="1.4"/>',
        # Quilted duvet mattress (top flush at y=532!)
        f'<rect x="58" y="532" width="424" height="72" rx="16" fill="#DE7E9A" stroke="{INK}" stroke-width="2.4"/>',
        f'<rect x="58" y="532" width="424" height="24" rx="12" fill="{CREAM}" stroke="{INK}" stroke-width="2.1"/>',
        # Patchwork quilt stitching + folded knitted throw on right end
        "".join(f'<line x1="{x}" y1="558" x2="{x}" y2="602" stroke="#BC5C78" stroke-width="1.7" stroke-dasharray="5 5"/>' for x in range(118, 440, 56)),
        f'<rect x="346" y="544" width="124" height="64" rx="10" fill="#F3C754" stroke="{INK}" stroke-width="2.1"/>',
        f'<line x1="358" y1="564" x2="458" y2="564" stroke="{CREAM}" stroke-width="3.2" stroke-dasharray="7 5"/>',
        f'<line x1="358" y1="584" x2="458" y2="584" stroke="#D1932C" stroke-width="3.2" stroke-dasharray="7 5"/>',
        # Wood bed frame & grounded legs at y=632
        f'<rect x="64" y="600" width="412" height="16" rx="5" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.2"/>',
        f'<rect x="84" y="616" width="18" height="17" rx="4" fill="{WOOD_DARK}" stroke="{INK}" stroke-width="2"/>',
        f'<rect x="438" y="616" width="18" height="17" rx="4" fill="{WOOD_DARK}" stroke="{INK}" stroke-width="2"/>',
        # ---- Cozy Wooden Study Desk (bed-desk x:518..952, restY=486) ----
        shadow_oval(735, 634, 218, 13, 0.17),
        # Tucked wooden chair peeking under desk
        f'<rect x="588" y="504" width="114" height="58" rx="10" fill="{WOOD_LIGHT}" stroke="{INK}" stroke-width="2.1"/>',
        f'<rect x="598" y="514" width="94" height="36" rx="6" fill="#F7C9D6" stroke="{INK_SOFT}" stroke-width="1.6"/>',
        f'<rect x="582" y="556" width="126" height="16" rx="6" fill="#DE7E9A" stroke="{INK}" stroke-width="2"/>',
        f'<rect x="596" y="572" width="12" height="60" rx="4" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2"/>',
        f'<rect x="682" y="572" width="12" height="60" rx="4" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2"/>',
        # Desk legs & right drawer cabinet grounded at y=632
        f'<rect x="530" y="502" width="18" height="130" rx="4" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.2"/>',
        f'<rect x="752" y="502" width="186" height="130" rx="8" fill="{WOOD_LIGHT}" stroke="{INK}" stroke-width="2.2"/>',
        f'<rect x="766" y="514" width="158" height="48" rx="6" fill="{CREAM}" stroke="{INK}" stroke-width="1.9"/>',
        f'<circle cx="845" cy="538" r="5" fill="{BRASS}" stroke="{INK}" stroke-width="1.6"/>',
        f'<rect x="766" y="572" width="158" height="48" rx="6" fill="{CREAM}" stroke="{INK}" stroke-width="1.9"/>',
        f'<circle cx="845" cy="596" r="5" fill="{BRASS}" stroke="{INK}" stroke-width="1.6"/>',
        # Desk top flush at y=486
        f'<rect x="510" y="486" width="448" height="18" rx="6" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.3"/>',
        f'<line x1="520" y1="491" x2="948" y2="491" stroke="{WOOD_LIGHT}" stroke-width="2.6" opacity="0.8"/>',
    ]
    return wrap_room(defs, "".join(body))


def render_cozy_wardrobe() -> str:
    defs = """
    <linearGradient id="wallGrad" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#FCDAC7"/><stop offset="100%" stop-color="#F6BFA2"/>
    </linearGradient>
    <pattern id="patWard" width="48" height="48" patternUnits="userSpaceOnUse">
      <circle cx="24" cy="24" r="3.6" fill="#E89D7C" opacity="0.62"/>
      <circle cx="24" cy="17" r="2.2" fill="#FCE9C4" opacity="0.72"/>
      <circle cx="24" cy="31" r="2.2" fill="#FCE9C4" opacity="0.72"/>
      <circle cx="17" cy="24" r="2.2" fill="#FCE9C4" opacity="0.72"/>
      <circle cx="31" cy="24" r="2.2" fill="#FCE9C4" opacity="0.72"/>
    </pattern>
    """
    slats = "".join(
        f'<line x1="{x}" y1="152" x2="{x}" y2="606" stroke="#E5D1B6" stroke-width="2"/>'
        for x in range(134, 588, 28)
    )
    body = [
        wall_shell("#FCDAC7", "#F6BFA2", "#FBF1E3", "#E2C9B0", 456, "patWard"),
        wood_floor("#D8A066", "#E5B47D", "#AC7B48"),
        braided_oval_rug(512, 712, 272, 64, "#EE9FA9", "#FBD8DD", "#FDF5EC"),
        # Corner potted monstera peeking left
        potted_floor_plant(48, 636, "#DB7B56", 0.92),
        # ---- Grand Cottage Open Wardrobe Armoire (top shelf 234, rail rod 278, shoe shelf 560) ----
        shadow_oval(353, 634, 268, 15, 0.18),
        f'<rect x="96" y="138" width="514" height="494" rx="14" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.6"/>',
        # Carved crown pediment
        f'<rect x="86" y="126" width="534" height="22" rx="8" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.4"/>',
        f'<line x1="98" y1="133" x2="608" y2="133" stroke="{WOOD_LIGHT}" stroke-width="3" opacity="0.8"/>',
        # Slatted warm cream interior recess
        f'<rect x="116" y="152" width="474" height="456" rx="6" fill="#FCF5E8" stroke="{INK}" stroke-width="2.1"/>',
        slats,
        # Top shelf flush at restY=234 (100% unobstructed for unpacked hats, sweaters & compacts)
        f'<rect x="116" y="234" width="474" height="16" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.2"/>',
        f'<line x1="120" y1="238" x2="586" y2="238" stroke="{WOOD_LIGHT}" stroke-width="2.6"/>',
        # Decorative vintage stacked hatboxes resting on top of the wardrobe cornice!
        f'<rect x="132" y="92" width="84" height="34" rx="6" fill="#EE9AA8" stroke="{INK}" stroke-width="1.9"/>',
        f'<rect x="128" y="86" width="92" height="10" rx="4" fill="#DC7688" stroke="{INK}" stroke-width="1.9"/>',
        f'<rect x="148" y="64" width="54" height="22" rx="5" fill="#F5CB59" stroke="{INK}" stroke-width="1.8"/>',
        f'<rect x="498" y="98" width="76" height="28" rx="6" fill="#8CCDC0" stroke="{INK}" stroke-width="1.9"/>',
        f'<rect x="494" y="92" width="84" height="9" rx="4" fill="#62AE9E" stroke="{INK}" stroke-width="1.9"/>',
        # Brass hanging rail at y=278 (zone.minY=248 + 30)
        f'<rect x="118" y="271" width="12" height="14" rx="3" fill="{BRASS_SHADE}" stroke="{INK}" stroke-width="1.6"/>',
        f'<rect x="576" y="271" width="12" height="14" rx="3" fill="{BRASS_SHADE}" stroke="{INK}" stroke-width="1.6"/>',
        f'<rect x="124" y="274" width="458" height="8" rx="4" fill="{BRASS}" stroke="{INK}" stroke-width="1.9"/>',
        '<line x1="132" y1="276.5" x2="574" y2="276.5" stroke="#FFF8D6" stroke-width="2" opacity="0.85"/>',
        # Bottom shoe shelf flush at restY=560
        f'<rect x="116" y="560" width="474" height="16" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.2"/>',
        f'<line x1="120" y1="564" x2="586" y2="564" stroke="{WOOD_LIGHT}" stroke-width="2.6"/>',
        # Decorative lower plinth drawers below shoe shelf
        f'<rect x="116" y="576" width="474" height="44" fill="{WOOD_LIGHT}" stroke="{INK}" stroke-width="2"/>',
        f'<rect x="132" y="584" width="212" height="28" rx="5" fill="{CREAM}" stroke="{INK_SOFT}" stroke-width="1.6"/>',
        f'<circle cx="238" cy="598" r="4.5" fill="{BRASS}" stroke="{INK}" stroke-width="1.5"/>',
        f'<rect x="362" y="584" width="212" height="28" rx="5" fill="{CREAM}" stroke="{INK_SOFT}" stroke-width="1.6"/>',
        f'<circle cx="468" cy="598" r="4.5" fill="{BRASS}" stroke="{INK}" stroke-width="1.5"/>',
        f'<rect x="92" y="616" width="522" height="17" rx="5" fill="{WOOD_DARK}" stroke="{INK}" stroke-width="2.2"/>',
        # ---- Ornate Oval Brass Vanity Mirror (centered at x=803, y=360, below ward-wall y:124..272) ----
        f'<ellipse cx="803" cy="364" rx="76" ry="86" fill="{INK}" opacity="0.12"/>',
        f'<ellipse cx="803" cy="360" rx="74" ry="84" fill="{BRASS}" stroke="{INK}" stroke-width="2.5"/>',
        f'<ellipse cx="803" cy="360" rx="64" ry="74" fill="#BFE7F2" stroke="{INK}" stroke-width="2"/>',
        '<path d="M764 318 L792 294 M758 348 L826 302 M772 394 L842 344" stroke="#FFFFFF" stroke-width="5.5" opacity="0.68"/>',
        f'<circle cx="803" cy="276" r="7" fill="{BRASS}" stroke="{INK}" stroke-width="1.8"/>',
        # Cute bow & framed mini fashion sketches flanking mirror
        f'<rect x="652" y="316" width="54" height="68" rx="5" fill="{WOOD_MID}" stroke="{INK}" stroke-width="1.9"/>',
        f'<rect x="658" y="322" width="42" height="56" rx="2.5" fill="{CREAM}"/>',
        f'<path d="M679 334 L670 366 L688 366 Z" fill="#EB8B96" stroke="{INK}" stroke-width="1.5"/>',
        f'<rect x="900" y="316" width="54" height="68" rx="5" fill="{WOOD_MID}" stroke="{INK}" stroke-width="1.9"/>',
        f'<rect x="906" y="322" width="42" height="56" rx="2.5" fill="{CREAM}"/>',
        f'<ellipse cx="927" cy="354" rx="14" ry="6" fill="#F4C952" stroke="{INK}" stroke-width="1.5"/>',
        f'<path d="M918 352 C918 340 936 340 936 352 Z" fill="#F7DA80" stroke="{INK}" stroke-width="1.5"/>',
        # ---- Tufted Velvet Vanity Bench (ward-bench x:656..950, restY=536) ----
        shadow_oval(803, 634, 152, 12, 0.17),
        f'<rect x="678" y="574" width="16" height="58" rx="5" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.1"/>',
        f'<rect x="912" y="574" width="16" height="58" rx="5" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.1"/>',
        f'<rect x="664" y="564" width="278" height="16" rx="5" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.2"/>',
        f'<rect x="654" y="536" width="298" height="32" rx="14" fill="#E37C87" stroke="{INK}" stroke-width="2.4"/>',
        f'<line x1="668" y1="544" x2="938" y2="544" stroke="#F8BCC2" stroke-width="3" opacity="0.8"/>',
        "".join(f'<circle cx="{bx}" cy="552" r="4" fill="#BA5863" stroke="{INK}" stroke-width="1.3"/>' for bx in (706, 770, 836, 900)),
    ]
    return wrap_room(defs, "".join(body))


def render_bathroom() -> str:
    defs = """
    <linearGradient id="wallGrad" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#C8EFE6"/><stop offset="100%" stop-color="#A6DFD4"/>
    </linearGradient>
    <pattern id="patBathTile" width="52" height="28" patternUnits="userSpaceOnUse">
      <rect width="52" height="28" fill="#E2F6F1" stroke="#A6D5C9" stroke-width="1.5"/>
      <line x1="26" y1="0" x2="26" y2="14" stroke="#A6D5C9" stroke-width="1.5"/>
      <line x1="0" y1="14" x2="52" y2="14" stroke="#A6D5C9" stroke-width="1.5"/>
    </pattern>
    <pattern id="patBathWall" width="44" height="44" patternUnits="userSpaceOnUse">
      <path d="M22 10 Q27 17 22 24 Q17 17 22 10 Z" fill="#82C9BA" opacity="0.58"/>
      <circle cx="8" cy="34" r="2.2" fill="#FFFFFF" opacity="0.55"/>
    </pattern>
    """
    # Checkered saturated mint & cream floor tiles
    tiles = []
    tw, th = 56, 36
    for row, y in enumerate(range(FLOOR_Y, H, th)):
        for col_i, x in enumerate(range(0, W, tw)):
            c = "#B2DFD4" if (row + col_i) % 2 == 0 else "#F2FAF7"
            tiles.append(f'<rect x="{x}" y="{y}" width="{tw}" height="{th}" fill="{c}" stroke="#95C9BC" stroke-width="1.4"/>')
    body = [
        '<rect x="0" y="0" width="1024" height="632" fill="url(#wallGrad)"/>',
        '<rect x="0" y="0" width="1024" height="430" fill="url(#patBathWall)"/>',
        '<rect x="0" y="424" width="1024" height="208" fill="url(#patBathTile)"/>',
        f'<rect x="0" y="416" width="1024" height="13" fill="{CREAM}" stroke="{INK_SOFT}" stroke-width="1.9"/>',
        f'<rect x="0" y="0" width="1024" height="22" fill="{CREAM}" stroke="{INK_SOFT}" stroke-width="1.7"/>',
        f'<line x1="0" y1="632" x2="1024" y2="632" stroke="{INK}" stroke-width="2.5"/>',
        "".join(tiles),
        f'<rect x="0" y="632" width="1024" height="12" fill="{INK}" opacity="0.09"/>',
        # Plush sunny buttercup bath mat with fringe
        braided_oval_rug(512, 712, 228, 56, "#F3C854", "#FCE59D", "#FFF8DF"),
        # Potted bathroom fern on far left
        potted_floor_plant(48, 636, "#6BB4A3", 0.90),
        # ---- Arched Brass Vanity Mirror + Glowing Wall Sconces ----
        f'<rect x="132" y="138" width="328" height="196" rx="34" fill="{BRASS}" stroke="{INK}" stroke-width="2.5"/>',
        f'<rect x="144" y="150" width="304" height="172" rx="26" fill="#B9E7F2" stroke="{INK}" stroke-width="2"/>',
        '<path d="M180 176 L236 154 M172 232 L292 162 M242 308 L382 206" stroke="#FFFFFF" stroke-width="7.5" opacity="0.68"/>',
        # Twin glowing sconces
        '<circle cx="102" cy="226" r="28" fill="#FFF2A8" opacity="0.58"/>',
        f'<circle cx="102" cy="226" r="12" fill="#FFF6C4" stroke="{INK}" stroke-width="2"/>',
        f'<rect x="114" y="222" width="18" height="8" rx="3" fill="{BRASS}" stroke="{INK}" stroke-width="1.6"/>',
        '<circle cx="490" cy="226" r="28" fill="#FFF2A8" opacity="0.58"/>',
        f'<circle cx="490" cy="226" r="12" fill="#FFF6C4" stroke="{INK}" stroke-width="2"/>',
        f'<rect x="460" y="222" width="18" height="8" rx="3" fill="{BRASS}" stroke="{INK}" stroke-width="1.6"/>',
        # ---- Mint Vanity Cabinet (bath-worktop x:104..492, restY=472) ----
        shadow_oval(298, 635, 198, 12, 0.16),
        # Brass gooseneck faucet centered behind counter
        f'<path d="M298 472 L298 424 C298 408 320 408 320 424 L320 434" fill="none" stroke="{BRASS}" stroke-width="8"/>',
        f'<path d="M298 472 L298 424 C298 408 320 408 320 424 L320 434" fill="none" stroke="{INK}" stroke-width="2"/>',
        f'<circle cx="278" cy="466" r="6" fill="{BRASS}" stroke="{INK}" stroke-width="1.6"/>',
        f'<circle cx="318" cy="466" r="6" fill="{BRASS}" stroke="{INK}" stroke-width="1.6"/>',
        f'<rect x="112" y="486" width="372" height="146" rx="8" fill="#5EAFA0" stroke="{INK}" stroke-width="2.4"/>',
        f'<rect x="130" y="502" width="158" height="114" rx="8" fill="{CREAM}" stroke="{INK}" stroke-width="2"/>',
        f'<rect x="308" y="502" width="158" height="114" rx="8" fill="{CREAM}" stroke="{INK}" stroke-width="2"/>',
        f'<circle cx="209" cy="528" r="6" fill="{BRASS}" stroke="{INK}" stroke-width="1.7"/>',
        f'<circle cx="387" cy="528" r="6" fill="{BRASS}" stroke="{INK}" stroke-width="1.7"/>',
        # Marble counter slab flush at y=472
        f'<rect x="96" y="472" width="404" height="18" rx="7" fill="{CREAM}" stroke="{INK}" stroke-width="2.4"/>',
        '<line x1="110" y1="477" x2="486" y2="477" stroke="#FFFFFF" stroke-width="2.5"/>',
        # Hanging striped linen hand towel on vanity side
        f'<circle cx="510" cy="522" r="10" fill="none" stroke="{BRASS}" stroke-width="3.2"/>',
        f'<rect x="498" y="528" width="24" height="54" rx="5" fill="#EC96A8" stroke="{INK}" stroke-width="1.8"/>',
        f'<line x1="500" y1="566" x2="520" y2="566" stroke="{CREAM}" stroke-width="3"/>',
        # ---- Recessed Glass-Shelved Medicine Cabinet (bath-upper restY=280, bath-lower restY=404) ----
        f'<rect x="568" y="138" width="342" height="292" rx="22" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.5"/>',
        f'<rect x="580" y="150" width="318" height="268" rx="14" fill="#EAF8F5" stroke="{INK}" stroke-width="2"/>',
        # Upper shelf flush at restY=280
        f'<rect x="580" y="280" width="318" height="13" rx="4" fill="#92D1C4" stroke="{INK}" stroke-width="2"/>',
        '<line x1="588" y1="284" x2="890" y2="284" stroke="#FFFFFF" stroke-width="2.2" opacity="0.8"/>',
        # Lower shelf flush at restY=404
        f'<rect x="580" y="404" width="318" height="13" rx="4" fill="#92D1C4" stroke="{INK}" stroke-width="2"/>',
        '<line x1="588" y1="408" x2="890" y2="408" stroke="#FFFFFF" stroke-width="2.2" opacity="0.8"/>',
        trailing_vine(906, 152, 86, 1),
        # ---- Freestanding Clawfoot Bubble Bathtub (right lower area, grounded at y=634) ----
        shadow_oval(742, 635, 168, 12, 0.17),
        # Gathered striped coral-rose shower curtain on far right edge
        f'<path d="M944 134 L1016 134 L1016 630 L942 630 C954 520 960 440 946 392 C958 310 952 210 944 134 Z" fill="#F8CBD7" stroke="{INK}" stroke-width="2.1"/>',
        '<line x1="968" y1="136" x2="968" y2="628" stroke="#E88EA4" stroke-width="6"/>',
        '<line x1="992" y1="136" x2="992" y2="628" stroke="#E88EA4" stroke-width="6"/>',
        f'<rect x="942" y="388" width="74" height="12" rx="5" fill="{BRASS}" stroke="{INK}" stroke-width="1.8"/>',
        # Frothy bubble bath cloud mound!
        '<circle cx="634" cy="512" r="22" fill="#FFFFFF" stroke="#9BD3E2" stroke-width="1.9"/>',
        '<circle cx="672" cy="500" r="26" fill="#FFFFFF" stroke="#9BD3E2" stroke-width="1.9"/>',
        '<circle cx="716" cy="496" r="28" fill="#FFFFFF" stroke="#9BD3E2" stroke-width="1.9"/>',
        '<circle cx="762" cy="502" r="25" fill="#FFFFFF" stroke="#9BD3E2" stroke-width="1.9"/>',
        '<circle cx="804" cy="510" r="22" fill="#FFFFFF" stroke="#9BD3E2" stroke-width="1.9"/>',
        '<circle cx="844" cy="516" r="18" fill="#FFFFFF" stroke="#9BD3E2" stroke-width="1.9"/>',
        '<circle cx="696" cy="466" r="9" fill="#D5F3FC" stroke="#7CC0D3" stroke-width="1.5"/>',
        '<circle cx="748" cy="458" r="7" fill="#D5F3FC" stroke="#7CC0D3" stroke-width="1.5"/>',
        '<circle cx="788" cy="472" r="10.5" fill="#D5F3FC" stroke="#7CC0D3" stroke-width="1.5"/>',
        # Brass tub filler faucet
        f'<path d="M876 520 L876 474 C876 460 854 460 854 474 L854 486" fill="none" stroke="{BRASS}" stroke-width="7"/>',
        f'<path d="M876 520 L876 474 C876 460 854 460 854 474 L854 486" fill="none" stroke="{INK}" stroke-width="2"/>',
        # Clawfoot brass feet
        f'<path d="M622 612 C614 624 612 634 628 634 L642 634 L644 612 Z" fill="{BRASS}" stroke="{INK}" stroke-width="2"/>',
        f'<path d="M862 612 C870 624 872 634 856 634 L842 634 L840 612 Z" fill="{BRASS}" stroke="{INK}" stroke-width="2"/>',
        # Porcelain tub body
        f'<path d="M582 522 L900 522 C898 588 864 618 741 618 C618 618 584 588 582 522 Z" fill="{CREAM}" stroke="{INK}" stroke-width="2.5"/>',
        f'<path d="M602 560 Q741 574 880 560" fill="none" stroke="#BFE2D9" stroke-width="5"/>',
        f'<rect x="572" y="514" width="338" height="15" rx="7.5" fill="#FFFFFF" stroke="{INK}" stroke-width="2.4"/>',
    ]
    return wrap_room(defs, "".join(body))


def render_korean_kitchen() -> str:
    defs = """
    <linearGradient id="wallGrad" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#FCE3B8"/><stop offset="100%" stop-color="#F6CC8E"/>
    </linearGradient>
    <pattern id="patKitWall" width="48" height="48" patternUnits="userSpaceOnUse">
      <path d="M24 14 L29 24 L24 34 L19 24 Z" fill="#F0B572" opacity="0.34"/>
      <circle cx="8" cy="8" r="2" fill="#FFF2D2" opacity="0.65"/>
    </pattern>
    <pattern id="patKitTile" width="48" height="24" patternUnits="userSpaceOnUse">
      <rect width="48" height="24" fill="#FAF0DE" stroke="#DFC7A9" stroke-width="1.4"/>
      <line x1="24" y1="0" x2="24" y2="12" stroke="#DFC7A9" stroke-width="1.4"/>
      <line x1="0" y1="12" x2="48" y2="12" stroke="#DFC7A9" stroke-width="1.4"/>
    </pattern>
    """
    # Decorative ceramic frieze tiles along top of backsplash
    frieze = "".join(
        f'<rect x="{260 + i * 32}" y="294" width="32" height="14" fill="{"#7AC2B3" if i % 3 == 0 else ("#F4C858" if i % 3 == 1 else "#EC9684")}" stroke="{INK_SOFT}" stroke-width="1.1"/>'
        for i in range(24)
    )
    body = [
        '<rect x="0" y="0" width="1024" height="632" fill="url(#wallGrad)"/>',
        '<rect x="0" y="0" width="1024" height="294" fill="url(#patKitWall)"/>',
        '<rect x="260" y="294" width="764" height="338" fill="url(#patKitTile)"/>',
        frieze,
        f'<rect x="0" y="0" width="1024" height="22" fill="{CREAM}" stroke="{INK_SOFT}" stroke-width="1.7"/>',
        f'<line x1="0" y1="632" x2="1024" y2="632" stroke="{INK}" stroke-width="2.5"/>',
        wood_floor("#DCA86E", "#E9BC87", "#AF804F"),
        # Korean striped woven cotton kitchen runner rug
        fringed_rect_rug(196, 682, 632, 72, "#F4D1B4", "#DC766E", "#6AB8A8"),
        # ---- Retro Mint SMEG Refrigerator (kit-fridge-door x:72..238, y:184..408) ----
        shadow_oval(154, 634, 98, 12, 0.17),
        f'<rect x="64" y="148" width="182" height="482" rx="28" fill="#6EC2B2" stroke="{INK}" stroke-width="2.6"/>',
        f'<path d="M84 166 L84 608" stroke="#AEE2D7" stroke-width="6.5" opacity="0.78"/>',
        f'<line x1="66" y1="422" x2="244" y2="422" stroke="{INK}" stroke-width="2.3"/>',
        # Chrome handles
        f'<rect x="218" y="330" width="11" height="64" rx="5.5" fill="{CREAM}" stroke="{INK}" stroke-width="2"/>',
        f'<rect x="218" y="446" width="11" height="58" rx="5.5" fill="{CREAM}" stroke="{INK}" stroke-width="2"/>',
        # Cute fridge magnets & child's crayon note on lower door
        f'<rect x="96" y="456" width="66" height="78" rx="4" fill="{CREAM}" stroke="{INK_SOFT}" stroke-width="1.6" transform="rotate(-3 129 495)"/>',
        '<circle cx="128" cy="458" r="6" fill="#E0756D" stroke="#6E4E39" stroke-width="1.4"/>',
        '<path d="M108 508 Q129 486 150 508" fill="none" stroke="#6AA966" stroke-width="3.2"/>',
        '<circle cx="142" cy="480" r="7.5" fill="#F4C952"/>',
        f'<circle cx="182" cy="472" r="7" fill="#F4C952" stroke="{INK}" stroke-width="1.5"/>',
        f'<circle cx="184" cy="500" r="6.5" fill="#EC90A2" stroke="{INK}" stroke-width="1.5"/>',
        # Fridge feet
        f'<rect x="86" y="624" width="22" height="10" rx="3" fill="{INK_SOFT}"/>',
        f'<rect x="200" y="624" width="22" height="10" rx="3" fill="{INK_SOFT}"/>',
        # ---- Long Open Kitchen Wall Shelf (kit-shelf x:294..942, restY=286) + Hanging Brass Utensil Rail ----
        shelf_plank(286, 286, 662, 16),
        # Brass utensil bar under shelf with hanging wooden spoon, copper ladle, oven mitt & herb bundle
        f'<line x1="336" y1="322" x2="696" y2="322" stroke="{BRASS}" stroke-width="5.5"/>',
        f'<line x1="336" y1="322" x2="696" y2="322" stroke="{INK}" stroke-width="1.5"/>',
        # Hanging wooden spoon
        f'<line x1="380" y1="322" x2="380" y2="366" stroke="{WOOD_MID}" stroke-width="4.5"/>',
        f'<ellipse cx="380" cy="374" rx="8" ry="12" fill="{WOOD_MID}" stroke="{INK}" stroke-width="1.7"/>',
        # Hanging copper ladle
        f'<line x1="436" y1="322" x2="436" y2="368" stroke="#D17B50" stroke-width="4"/>',
        f'<path d="M424 368 A12 12 0 0 0 448 368 Z" fill="#DE8C62" stroke="{INK}" stroke-width="1.8"/>',
        # Hanging oven mitt
        f'<path d="M510 326 L532 326 L536 364 C536 376 508 378 506 364 L498 356 C495 352 498 346 504 348 L508 348 Z" fill="#EA8D9B" stroke="{INK}" stroke-width="1.9"/>',
        f'<line x1="510" y1="336" x2="532" y2="336" stroke="{CREAM}" stroke-width="3"/>',
        # Hanging garlic/herb bundle
        f'<path d="M622 322 L614 364 M622 322 L622 368 M622 322 L630 364" stroke="{LEAF_DARK}" stroke-width="2.2"/>',
        f'<ellipse cx="614" cy="358" rx="6.5" ry="9.5" fill="{LEAF_MID}" stroke="{INK}" stroke-width="1.4"/>',
        f'<ellipse cx="628" cy="356" rx="6.5" ry="9.5" fill="{LEAF_LIGHT}" stroke="{INK}" stroke-width="1.4"/>',
        # Sunlit kitchen backsplash window with cute scalloped coral cafe valance!
        f'<rect x="764" y="322" width="184" height="92" rx="10" fill="#8CD2F5" stroke="{INK}" stroke-width="2.1"/>',
        '<circle cx="910" cy="350" r="15" fill="#FFE885"/>',
        '<path d="M766 394 Q830 374 888 392 Q926 402 946 386 L946 412 L766 412 Z" fill="#77B96E"/>',
        f'<line x1="856" y1="322" x2="856" y2="414" stroke="{CREAM}" stroke-width="6"/>',
        # Scalloped coral cafe curtain valance across top of kitchen window
        f'<path d="M764 322 L948 322 L948 342 Q932 350 916 342 Q900 350 884 342 Q868 350 852 342 Q836 350 820 342 Q804 350 788 342 Q776 349 764 342 Z" fill="#EE9789" stroke="{INK}" stroke-width="1.7"/>',
        f'<rect x="764" y="322" width="184" height="92" rx="10" fill="none" stroke="{CREAM}" stroke-width="7"/>',
        f'<rect x="764" y="322" width="184" height="92" rx="10" fill="none" stroke="{INK}" stroke-width="2.1"/>',
        # ---- Cozy Kitchen Countertop & Cabinets (kit-counter x:282..736, restY=452) ----
        shadow_oval(509, 634, 232, 12, 0.17),
        f'<rect x="282" y="468" width="454" height="164" rx="6" fill="#F2DEC4" stroke="{INK}" stroke-width="2.4"/>',
        f'<rect x="298" y="482" width="132" height="134" rx="8" fill="{CREAM}" stroke="{INK}" stroke-width="1.9"/>',
        f'<rect x="444" y="482" width="132" height="134" rx="8" fill="{CREAM}" stroke="{INK}" stroke-width="1.9"/>',
        f'<rect x="590" y="482" width="130" height="134" rx="8" fill="{CREAM}" stroke="{INK}" stroke-width="1.9"/>',
        f'<circle cx="364" cy="510" r="6" fill="{WOOD_MID}" stroke="{INK}" stroke-width="1.6"/>',
        f'<circle cx="510" cy="510" r="6" fill="{WOOD_MID}" stroke="{INK}" stroke-width="1.6"/>',
        f'<circle cx="655" cy="510" r="6" fill="{WOOD_MID}" stroke="{INK}" stroke-width="1.6"/>',
        f'<rect x="282" y="618" width="454" height="14" fill="#6EC2B2" stroke="{INK}" stroke-width="1.9"/>',
        # Butcher-block counter flush at restY=452
        f'<rect x="272" y="452" width="472" height="18" rx="6" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.4"/>',
        f'<line x1="282" y1="457" x2="734" y2="457" stroke="{WOOD_LIGHT}" stroke-width="2.8"/>',
        # ---- Cozy Breakfast Banquette Bench (kit-banquette x:758..968, restY=540) ----
        shadow_oval(864, 634, 112, 11, 0.16),
        f'<rect x="758" y="432" width="210" height="114" rx="14" fill="#F0D1B0" stroke="{INK}" stroke-width="2.3"/>',
        "".join(f'<line x1="{x}" y1="436" x2="{x}" y2="540" stroke="#DFBA93" stroke-width="3"/>' for x in range(784, 960, 26)),
        # Cute coral-rose throw pillow on banquette
        f'<rect x="898" y="476" width="54" height="58" rx="12" fill="#EA8D9B" stroke="{INK}" stroke-width="1.9" transform="rotate(8 925 505)"/>',
        # Seat cushion flush at restY=540
        f'<rect x="754" y="540" width="218" height="28" rx="11" fill="#E3886A" stroke="{INK}" stroke-width="2.3"/>',
        f'<line x1="766" y1="548" x2="960" y2="548" stroke="#F8C0AB" stroke-width="2.6"/>',
        f'<rect x="760" y="568" width="206" height="64" rx="6" fill="{CREAM}" stroke="{INK}" stroke-width="2.2"/>',
        f'<rect x="776" y="580" width="174" height="38" rx="6" fill="#F7E8D4" stroke="{INK_SOFT}" stroke-width="1.5"/>',
    ]
    return wrap_room(defs, "".join(body))


def render_living_room() -> str:
    defs = """
    <linearGradient id="wallGrad" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#CCE7CD"/><stop offset="100%" stop-color="#AED8B3"/>
    </linearGradient>
    <pattern id="patLiv" width="52" height="52" patternUnits="userSpaceOnUse">
      <path d="M26 15 Q33 22 26 31 Q19 22 26 15 Z" fill="#88BE8E" opacity="0.58"/>
      <circle cx="10" cy="40" r="2.6" fill="#F9F2D4" opacity="0.65"/>
    </pattern>
    """
    body = [
        wall_shell("#CCE7CD", "#AED8B3", "#FBF2E4", "#DFCCB4", 448, "patLiv"),
        wood_floor("#D69E64", "#E3B27B", "#AA7946"),
        braided_oval_rug(470, 712, 312, 67, "#9FD1B3", "#D2ECD9", "#FDF6EC"),
        # Standing leafy monstera floor planter far left
        potted_floor_plant(54, 634, "#DB7B56", 1.04),
        # Warm brass standing reading lamp peeking beside bookcase
        f'<line x1="596" y1="364" x2="596" y2="624" stroke="{BRASS}" stroke-width="5.5"/>',
        f'<ellipse cx="596" cy="626" rx="18" ry="6" fill="{BRASS}" stroke="{INK}" stroke-width="1.8"/>',
        '<circle cx="596" cy="356" r="42" fill="#FFF0A6" opacity="0.46"/>',
        f'<path d="M570 368 L580 330 L612 330 L622 368 Z" fill="#FCE9A6" stroke="{INK}" stroke-width="2"/>',
        # ---- Plush Coral-Terracotta Rolled-Arm Sofa (liv-sofa x:104..568, restY=472) ----
        shadow_oval(336, 608, 240, 14, 0.17),
        # Sofa wood legs
        f'<rect x="116" y="576" width="16" height="32" rx="4" fill="{WOOD_DARK}" stroke="{INK}" stroke-width="2"/>',
        f'<rect x="540" y="576" width="16" height="32" rx="4" fill="{WOOD_DARK}" stroke="{INK}" stroke-width="2"/>',
        # Back cushions
        f'<rect x="118" y="362" width="218" height="118" rx="26" fill="#E68672" stroke="{INK}" stroke-width="2.4"/>',
        f'<rect x="336" y="362" width="218" height="118" rx="26" fill="#E68672" stroke="{INK}" stroke-width="2.4"/>',
        f'<path d="M136 378 L314 378" stroke="#F8BAAC" stroke-width="3.4" opacity="0.8"/>',
        f'<path d="M354 378 L532 378" stroke="#F8BAAC" stroke-width="3.4" opacity="0.8"/>',
        # Decorative throw cushions tucked at sofa corners
        f'<rect x="128" y="406" width="62" height="62" rx="16" fill="#F4C952" stroke="{INK}" stroke-width="2" transform="rotate(-10 159 437)"/>',
        f'<rect x="482" y="406" width="62" height="62" rx="16" fill="#6EC0AE" stroke="{INK}" stroke-width="2" transform="rotate(10 513 437)"/>',
        # Seat cushions flush at restY=472!
        f'<rect x="114" y="472" width="222" height="58" rx="18" fill="#EE9985" stroke="{INK}" stroke-width="2.3"/>',
        f'<rect x="336" y="472" width="222" height="58" rx="18" fill="#EE9985" stroke="{INK}" stroke-width="2.3"/>',
        # Sofa lower apron & rolled arms
        f'<rect x="108" y="524" width="456" height="56" rx="12" fill="#D2725F" stroke="{INK}" stroke-width="2.3"/>',
        f'<rect x="86" y="438" width="44" height="142" rx="20" fill="#E68672" stroke="{INK}" stroke-width="2.4"/>',
        f'<rect x="542" y="438" width="44" height="142" rx="20" fill="#E68672" stroke="{INK}" stroke-width="2.4"/>',
        # Draped chunky knit throw blanket over left sofa arm
        f'<path d="M84 446 C94 434 124 434 132 452 L132 544 Q108 552 84 544 Z" fill="{CREAM}" stroke="{INK}" stroke-width="2"/>',
        f'<line x1="90" y1="472" x2="126" y2="472" stroke="#F4C952" stroke-width="4.5"/>',
        f'<line x1="90" y1="504" x2="126" y2="504" stroke="#6EC0AE" stroke-width="4.5"/>',
        # ---- Mid-Century Oak Coffee Table (liv-coffee x:152..520, restY=584) ----
        shadow_oval(336, 650, 186, 12, 0.17),
        f'<line x1="186" y1="600" x2="174" y2="648" stroke="{WOOD_DARK}" stroke-width="11"/>',
        f'<line x1="186" y1="600" x2="174" y2="648" stroke="{INK}" stroke-width="2.1"/>',
        f'<line x1="486" y1="600" x2="498" y2="648" stroke="{WOOD_DARK}" stroke-width="11"/>',
        f'<line x1="486" y1="600" x2="498" y2="648" stroke="{INK}" stroke-width="2.1"/>',
        f'<rect x="144" y="584" width="384" height="17" rx="7" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.4"/>',
        f'<line x1="156" y1="589" x2="516" y2="589" stroke="{WOOD_LIGHT}" stroke-width="2.8"/>',
        # ---- Tall Cottage Oak Bookcase (liv-shelf-1/2/3 x:642..952, restY=248, 382, 516) ----
        shadow_oval(797, 634, 182, 13, 0.18),
        f'<rect x="622" y="138" width="350" height="494" rx="16" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.6"/>',
        f'<rect x="614" y="128" width="366" height="20" rx="8" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.4"/>',
        f'<rect x="640" y="152" width="314" height="456" rx="8" fill="#FCF5E8" stroke="{INK}" stroke-width="2"/>',
        "".join(f'<line x1="{x}" y1="154" x2="{x}" y2="606" stroke="#EAD9BF" stroke-width="1.8"/>' for x in range(668, 948, 28)),
        # Shelf 1 flush at restY=248
        f'<rect x="640" y="248" width="314" height="15" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.2"/>',
        # Shelf 2 flush at restY=382
        f'<rect x="640" y="382" width="314" height="15" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.2"/>',
        # Shelf 3 flush at restY=516
        f'<rect x="640" y="516" width="314" height="15" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.2"/>',
        # Tucked built-in books on bookcase bottom bay (below shelf 3, non-interactive decorative depth!)
        built_in_book_cluster(656, 608, [(18, 60, "#E0756D", 0), (16, 52, "#F4C952", 0), (20, 64, "#67ACE0", 0), (16, 54, "#74B578", 10)]),
        f'<rect x="816" y="556" width="120" height="52" rx="8" fill="#D5A670" stroke="{INK}" stroke-width="2"/>',
        f'<line x1="826" y1="572" x2="926" y2="572" stroke="{WOOD_DARK}" stroke-width="2.4" stroke-dasharray="6 4"/>',
        f'<line x1="826" y1="590" x2="926" y2="590" stroke="{WOOD_DARK}" stroke-width="2.4" stroke-dasharray="6 4"/>',
        # Cascading pothos vine from top of bookcase
        trailing_vine(952, 146, 118, 1),
        f'<rect x="618" y="616" width="358" height="17" rx="5" fill="{WOOD_DARK}" stroke="{INK}" stroke-width="2.2"/>',
    ]
    return wrap_room(defs, "".join(body))


def render_art_nook() -> str:
    defs = """
    <linearGradient id="wallGrad" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#FCE5A2"/><stop offset="100%" stop-color="#F7D27B"/>
    </linearGradient>
    <pattern id="patArt" width="48" height="48" patternUnits="userSpaceOnUse">
      <circle cx="14" cy="14" r="2.8" fill="#E8A94E" opacity="0.56"/>
      <circle cx="38" cy="36" r="3.2" fill="#EC8B82" opacity="0.55"/>
      <circle cx="38" cy="12" r="2.2" fill="#70BFA9" opacity="0.52"/>
    </pattern>
    <pattern id="patCork" width="24" height="24" patternUnits="userSpaceOnUse">
      <rect width="24" height="24" fill="#D49E66"/>
      <circle cx="6" cy="8" r="1.5" fill="#B57E48" opacity="0.72"/>
      <circle cx="17" cy="15" r="1.7" fill="#E6BE8E" opacity="0.75"/>
      <circle cx="19" cy="5" r="1.2" fill="#A6703E" opacity="0.55"/>
    </pattern>
    """
    body = [
        wall_shell("#FCE5A2", "#F7D27B", "#FBF2E2", "#E2C9A8", 456, "patArt"),
        wood_floor("#D8A166", "#E6B57E", "#AD7B48"),
        braided_oval_rug(512, 712, 278, 65, "#ECAA74", "#FAD6B4", "#FDF6EC"),
        # Colorful studio bunting over shelves
        bunting(552, 118, 956, 118, 22, ["#E0756D", "#F4C952", "#6EC0AE", "#67ACE0", "#D07594"], 9),
        # ---- Large Framed Natural Cork Pinboard (art-pinboard x:106..508, y:142..338) ----
        f'<rect x="92" y="130" width="430" height="220" rx="12" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.5"/>',
        f'<rect x="106" y="142" width="402" height="196" rx="6" fill="url(#patCork)" stroke="{INK}" stroke-width="2"/>',
        # Mini color swatches & pinned art cards around pinboard corners
        f'<rect x="118" y="154" width="52" height="62" rx="3" fill="{CREAM}" stroke="{INK_SOFT}" stroke-width="1.5" transform="rotate(-4 144 185)"/>',
        '<rect x="124" y="162" width="40" height="12" rx="2" fill="#E0756D"/>',
        '<rect x="124" y="178" width="40" height="12" rx="2" fill="#F4C952"/>',
        '<rect x="124" y="194" width="40" height="12" rx="2" fill="#6EC0AE"/>',
        f'<circle cx="144" cy="156" r="4.5" fill="#E0756D" stroke="{INK}" stroke-width="1.3"/>',
        f'<rect x="444" y="266" width="52" height="56" rx="3" fill="{CREAM}" stroke="{INK_SOFT}" stroke-width="1.5" transform="rotate(5 470 294)"/>',
        '<circle cx="470" cy="296" r="14" fill="#F4C952" opacity="0.9"/>',
        f'<circle cx="470" cy="268" r="4.5" fill="#67ACE0" stroke="{INK}" stroke-width="1.3"/>',
        # ---- Twin Floating Studio Shelves (art-shelf-1 restY=298, art-shelf-2 restY=404) ----
        shelf_plank(556, 298, 396, 15),
        shelf_plank(556, 404, 396, 15),
        trailing_vine(942, 418, 76, -1),
        # ---- Wide Artist Drafting Desk (art-desk x:84..536, restY=488) ----
        shadow_oval(310, 634, 232, 13, 0.17),
        # Woven basket of rolled art paper peeking under right side of desk
        f'<rect x="424" y="556" width="76" height="74" rx="12" fill="#D1A16D" stroke="{INK}" stroke-width="2.1"/>',
        f'<rect x="434" y="514" width="15" height="46" rx="5" fill="{CREAM}" stroke="{INK}" stroke-width="1.7" transform="rotate(-8 441 537)"/>',
        f'<rect x="454" y="510" width="15" height="50" rx="5" fill="#B5DFF7" stroke="{INK}" stroke-width="1.7"/>',
        f'<rect x="474" y="516" width="15" height="44" rx="5" fill="#F8BEC7" stroke="{INK}" stroke-width="1.7" transform="rotate(9 481 538)"/>',
        # Tucked studio stool
        f'<rect x="304" y="554" width="84" height="14" rx="6" fill="#EE964B" stroke="{INK}" stroke-width="2"/>',
        f'<line x1="322" y1="568" x2="312" y2="632" stroke="{WOOD_MID}" stroke-width="9"/>',
        f'<line x1="370" y1="568" x2="380" y2="632" stroke="{WOOD_MID}" stroke-width="9"/>',
        # Desk left drawers (playful coral & buttercup!) & right leg
        f'<rect x="94" y="504" width="166" height="128" rx="8" fill="{WOOD_LIGHT}" stroke="{INK}" stroke-width="2.2"/>',
        f'<rect x="108" y="516" width="138" height="48" rx="6" fill="#FCE7A8" stroke="{INK}" stroke-width="1.9"/>',
        f'<circle cx="177" cy="540" r="5" fill="{BRASS}" stroke="{INK}" stroke-width="1.6"/>',
        f'<rect x="108" y="572" width="138" height="48" rx="6" fill="#F8C8CE" stroke="{INK}" stroke-width="1.9"/>',
        f'<circle cx="177" cy="596" r="5" fill="{BRASS}" stroke="{INK}" stroke-width="1.6"/>',
        f'<rect x="512" y="504" width="18" height="128" rx="4" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.2"/>',
        # Desk top flush at restY=488
        f'<rect x="76" y="488" width="468" height="18" rx="6" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.4"/>',
        f'<line x1="88" y1="493" x2="532" y2="493" stroke="{WOOD_LIGHT}" stroke-width="2.8"/>',
        # ---- Cushioned Window Storage Bench (art-bench x:582..936, restY=544) ----
        shadow_oval(759, 634, 186, 12, 0.17),
        f'<rect x="582" y="566" width="354" height="66" rx="8" fill="{CREAM}" stroke="{INK}" stroke-width="2.3"/>',
        f'<rect x="598" y="576" width="154" height="46" rx="8" fill="#B5DFF7" stroke="{INK}" stroke-width="1.9"/>',
        f'<rect x="652" y="592" width="46" height="9" rx="4.5" fill="{WOOD_MID}" stroke="{INK}" stroke-width="1.5"/>',
        f'<rect x="766" y="576" width="154" height="46" rx="8" fill="#F8C5CC" stroke="{INK}" stroke-width="1.9"/>',
        f'<rect x="820" y="592" width="46" height="9" rx="4.5" fill="{WOOD_MID}" stroke="{INK}" stroke-width="1.5"/>',
        # Cushion flush at restY=544
        f'<rect x="574" y="544" width="370" height="26" rx="12" fill="#6BBAA8" stroke="{INK}" stroke-width="2.3"/>',
        f'<line x1="588" y1="551" x2="930" y2="551" stroke="#B6E5DA" stroke-width="2.6"/>',
        potted_floor_plant(976, 636, "#DB7B56", 0.88),
    ]
    return wrap_room(defs, "".join(body))


def render_fairy_playroom() -> str:
    defs = """
    <linearGradient id="wallGrad" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#DDD0F8"/><stop offset="100%" stop-color="#C7B4ED"/>
    </linearGradient>
    <pattern id="patFairy" width="56" height="56" patternUnits="userSpaceOnUse">
      <circle cx="14" cy="14" r="2.6" fill="#A992DC" opacity="0.65"/>
      <path d="M42 34 L44.5 40.5 L51 43 L44.5 45.5 L42 52 L39.5 45.5 L33 43 L39.5 40.5 Z" fill="#F8DA74" opacity="0.82"/>
    </pattern>
    """
    def fairy_bookcase(x: float) -> str:
        return f"""
        {shadow_oval(x + 134, 634, 140, 12, 0.17)}
        <path d="M{x} 166 Q{x+134} 118 {x+268} 166 L{x+268} 632 L{x} 632 Z" fill="#E6D9F7" stroke="{INK}" stroke-width="2.5"/>
        <path d="M{x+16} 174 Q{x+134} 136 {x+252} 174 L{x+252} 614 L{x+16} 614 Z" fill="{CREAM}" stroke="{INK}" stroke-width="2"/>
        <rect x="{x+16}" y="264" width="236" height="15" rx="4" fill="{WOOD_LIGHT}" stroke="{INK}" stroke-width="2.1"/>
        <rect x="{x+16}" y="392" width="236" height="15" rx="4" fill="{WOOD_LIGHT}" stroke="{INK}" stroke-width="2.1"/>
        <rect x="{x+16}" y="514" width="236" height="15" rx="4" fill="{WOOD_LIGHT}" stroke="{INK}" stroke-width="2.1"/>
        <rect x="{x+32}" y="544" width="96" height="62" rx="10" fill="#F4B7C9" stroke="{INK}" stroke-width="1.9"/>
        <rect x="{x+140}" y="544" width="96" height="62" rx="10" fill="#B5DFF7" stroke="{INK}" stroke-width="1.9"/>
        <circle cx="{x+80}" cy="575" r="5" fill="{BRASS}" stroke="{INK}" stroke-width="1.4"/>
        <circle cx="{x+188}" cy="575" r="5" fill="{BRASS}" stroke="{INK}" stroke-width="1.4"/>
        """
    body = [
        wall_shell("#DDD0F8", "#C7B4ED", "#FAF3F7", "#D4C2E6", 456, "patFairy"),
        wood_floor("#D8A166", "#E6B57E", "#AD7B48"),
        braided_oval_rug(512, 712, 278, 64, "#A7BDEE", "#D6E2FA", "#FDF7EE"),
        # Fairy canopy scalloped bunting across center wall
        bunting(326, 118, 698, 118, 28, ["#EA8598", "#F4C952", "#6EC0AE", "#67ACE0", "#A58EDB"], 9),
        # Twin arched fairy bookcases (shelves at restY=264 & 392)
        fairy_bookcase(46),
        fairy_bookcase(710),
        trailing_vine(306, 174, 86, 1),
        trailing_vine(718, 174, 86, -1),
        # ---- Plush Window-Seat Bench (play-windowseat x:326..698, restY=474) ----
        shadow_oval(512, 616, 186, 12, 0.15),
        f'<rect x="330" y="498" width="364" height="114" rx="10" fill="{CREAM}" stroke="{INK}" stroke-width="2.3"/>',
        f'<rect x="348" y="512" width="156" height="84" rx="8" fill="#F4D7E4" stroke="{INK}" stroke-width="1.9"/>',
        f'<rect x="520" y="512" width="156" height="84" rx="8" fill="#F4D7E4" stroke="{INK}" stroke-width="1.9"/>',
        f'<circle cx="426" cy="548" r="6" fill="{BRASS}" stroke="{INK}" stroke-width="1.6"/>',
        f'<circle cx="598" cy="548" r="6" fill="{BRASS}" stroke="{INK}" stroke-width="1.6"/>',
        # Soft pastel bolster cushions at bench ends
        f'<ellipse cx="348" cy="462" rx="22" ry="18" fill="#F4C952" stroke="{INK}" stroke-width="2"/>',
        f'<ellipse cx="676" cy="462" rx="22" ry="18" fill="#6EC0AE" stroke="{INK}" stroke-width="2"/>',
        # Cushion flush at restY=474
        f'<rect x="320" y="474" width="384" height="28" rx="14" fill="#DC7B98" stroke="{INK}" stroke-width="2.4"/>',
        f'<line x1="336" y1="482" x2="688" y2="482" stroke="#F8BDD0" stroke-width="2.8"/>',
        # ---- Low Play Table (play-table x:348..676, restY=588) ----
        shadow_oval(512, 654, 168, 11, 0.17),
        f'<line x1="378" y1="604" x2="366" y2="654" stroke="{WOOD_MID}" stroke-width="11"/>',
        f'<line x1="378" y1="604" x2="366" y2="654" stroke="{INK}" stroke-width="2.1"/>',
        f'<line x1="646" y1="604" x2="658" y2="654" stroke="{WOOD_MID}" stroke-width="11"/>',
        f'<line x1="646" y1="604" x2="658" y2="654" stroke="{INK}" stroke-width="2.1"/>',
        f'<rect x="340" y="588" width="344" height="17" rx="8" fill="{CREAM}" stroke="{INK}" stroke-width="2.3"/>',
        f'<line x1="354" y1="593" x2="670" y2="593" stroke="#FFFFFF" stroke-width="2.5"/>',
    ]
    return wrap_room(defs, "".join(body))


def render_starlight_balcony() -> str:
    defs = """
    <linearGradient id="wallGrad" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#BCC5EB"/><stop offset="100%" stop-color="#9EACE0"/>
    </linearGradient>
    <linearGradient id="nightSky" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#32437E"/><stop offset="56%" stop-color="#4F61A4"/><stop offset="100%" stop-color="#9A7EB6"/>
    </linearGradient>
    <pattern id="patBal" width="36" height="36" patternUnits="userSpaceOnUse">
      <rect width="18" height="36" fill="#AEB9E6" opacity="0.48"/>
    </pattern>
    """
    stars = [
        (304, 168, 2.8), (348, 212, 2.0), (412, 158, 3.0), (468, 198, 2.2),
        (536, 166, 2.8), (588, 232, 2.2), (642, 178, 2.6), (712, 224, 2.0),
        (378, 268, 2.0), (512, 254, 2.6), (618, 294, 2.0), (324, 304, 2.2),
    ]
    star_svg = "".join(f'<circle cx="{sx}" cy="{sy}" r="{sr}" fill="#FFF5C2"/>' for sx, sy, sr in stars)
    balusters = "".join(
        f'<rect x="{bx}" y="470" width="9" height="148" fill="#4C5686" stroke="{INK}" stroke-width="1.3"/>'
        for bx in range(282, 748, 28)
    )
    body = [
        wall_shell("#BCC5EB", "#9EACE0", "#E4E8F6", "#B7C0E0", 456, "patBal"),
        wood_floor("#B67F4E", "#C99565", "#8E603A"),
        braided_oval_rug(512, 712, 274, 63, "#9BAEE0", "#CFD9F6", "#FDF7EE"),
        # ---- Grand Panoramic Starlight French Balcony Doors ----
        f'<rect x="262" y="122" width="500" height="506" rx="10" fill="url(#nightSky)" stroke="{INK}" stroke-width="2.6"/>',
        star_svg,
        # Glowing crescent moon
        '<circle cx="678" cy="184" r="38" fill="#FFF2A6" opacity="0.28"/>',
        '<path d="M686 158 C664 162 654 186 668 202 C680 215 702 210 708 196 C694 200 680 190 679 175 C678 167 681 162 686 158 Z" fill="#FFF2A2"/>',
        # Soft twilight clouds & distant cozy storybook village silhouette
        '<ellipse cx="364" cy="364" rx="68" ry="18" fill="#8D7CB2" opacity="0.7"/>',
        '<ellipse cx="634" cy="346" rx="74" ry="20" fill="#8D7CB2" opacity="0.68"/>',
        '<path d="M266 472 L266 426 L306 404 L346 426 L346 444 L408 418 L466 444 L518 412 L572 444 L644 416 L706 436 L758 424 L758 472 Z" fill="#464E7E"/>',
        # Warm glowing village cottage window lights
        '<rect x="300" y="438" width="9" height="11" rx="2" fill="#FFE885"/>',
        '<rect x="320" y="440" width="8" height="10" rx="2" fill="#FFE885"/>',
        '<rect x="424" y="446" width="9" height="11" rx="2" fill="#FFE885"/>',
        '<rect x="528" y="434" width="9" height="11" rx="2" fill="#FFE885"/>',
        '<rect x="658" y="438" width="9" height="11" rx="2" fill="#FFE885"/>',
        '<rect x="708" y="446" width="8" height="10" rx="2" fill="#FFE885"/>',
        # Balcony balustrade railing
        balusters,
        f'<rect x="268" y="466" width="488" height="12" rx="4" fill="#5D689B" stroke="{INK}" stroke-width="1.8"/>',
        # French door white mullions & frame
        f'<line x1="512" y1="126" x2="512" y2="624" stroke="{CREAM}" stroke-width="10"/>',
        f'<line x1="388" y1="126" x2="388" y2="624" stroke="{CREAM}" stroke-width="6"/>',
        f'<line x1="636" y1="126" x2="636" y2="624" stroke="{CREAM}" stroke-width="6"/>',
        f'<line x1="266" y1="286" x2="758" y2="286" stroke="{CREAM}" stroke-width="6"/>',
        f'<rect x="262" y="122" width="500" height="506" rx="10" fill="none" stroke="{CREAM}" stroke-width="10"/>',
        f'<rect x="257" y="118" width="510" height="514" rx="12" fill="none" stroke="{INK}" stroke-width="2.5"/>',
        # ---- Twin Side Wall Shelves (bal-shelf-l/r restY=286) + Glowing Hanging Paper Lanterns ----
        shelf_plank(48, 286, 236, 15),
        shelf_plank(740, 286, 236, 15),
        # Hanging lanterns below shelves
        f'<line x1="124" y1="301" x2="124" y2="334" stroke="{INK_SOFT}" stroke-width="1.8"/>',
        '<circle cx="124" cy="354" r="34" fill="#FFEFA0" opacity="0.44"/>',
        f'<ellipse cx="124" cy="352" rx="17" ry="20" fill="#FCE89D" stroke="{INK}" stroke-width="1.9"/>',
        f'<line x1="900" y1="301" x2="900" y2="334" stroke="{INK_SOFT}" stroke-width="1.8"/>',
        '<circle cx="900" cy="354" r="34" fill="#FFEFA0" opacity="0.44"/>',
        f'<ellipse cx="900" cy="352" rx="17" ry="20" fill="#F7C5D6" stroke="{INK}" stroke-width="1.9"/>',
        # ---- Cozy Striped Balcony Daybed (bal-daybed x:76..508, restY=512) ----
        shadow_oval(292, 634, 222, 13, 0.18),
        f'<rect x="76" y="454" width="432" height="62" rx="14" fill="#7D8EC9" stroke="{INK}" stroke-width="2.3"/>',
        f'<rect x="96" y="468" width="96" height="44" rx="14" fill="{CREAM}" stroke="{INK}" stroke-width="1.9"/>',
        f'<rect x="202" y="468" width="96" height="44" rx="14" fill="#F6CE59" stroke="{INK}" stroke-width="1.9"/>',
        f'<rect x="308" y="468" width="96" height="44" rx="14" fill="#EC96A8" stroke="{INK}" stroke-width="1.9"/>',
        # Mattress top flush at restY=512
        f'<rect x="68" y="512" width="448" height="62" rx="14" fill="#6375BB" stroke="{INK}" stroke-width="2.4"/>',
        "".join(f'<line x1="{x}" y1="516" x2="{x}" y2="570" stroke="#8596D4" stroke-width="6"/>' for x in range(104, 496, 36)),
        f'<rect x="74" y="572" width="436" height="24" rx="6" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.2"/>',
        f'<rect x="94" y="596" width="18" height="36" rx="4" fill="{WOOD_DARK}" stroke="{INK}" stroke-width="2"/>',
        f'<rect x="472" y="596" width="18" height="36" rx="4" fill="{WOOD_DARK}" stroke="{INK}" stroke-width="2"/>',
        # ---- White Café Bistro Table (bal-bistro x:590..928, restY=502) ----
        shadow_oval(759, 634, 152, 12, 0.17),
        f'<rect x="750" y="518" width="18" height="106" rx="4" fill="{CREAM}" stroke="{INK}" stroke-width="2.1"/>',
        f'<path d="M750 562 C718 574 714 612 742 622" fill="none" stroke="{CREAM}" stroke-width="6"/>',
        f'<path d="M750 562 C718 574 714 612 742 622" fill="none" stroke="{INK}" stroke-width="1.8"/>',
        f'<path d="M768 562 C800 574 804 612 776 622" fill="none" stroke="{CREAM}" stroke-width="6"/>',
        f'<path d="M768 562 C800 574 804 612 776 622" fill="none" stroke="{INK}" stroke-width="1.8"/>',
        f'<ellipse cx="759" cy="628" rx="74" ry="11" fill="{CREAM}" stroke="{INK}" stroke-width="2.2"/>',
        # Tabletop flush at restY=502
        f'<rect x="582" y="502" width="354" height="17" rx="8.5" fill="{CREAM}" stroke="{INK}" stroke-width="2.4"/>',
        f'<line x1="598" y1="507" x2="920" y2="507" stroke="#FFFFFF" stroke-width="2.6"/>',
        potted_floor_plant(970, 634, "#7486C6", 0.90),
    ]
    return wrap_room(defs, "".join(body))


def render_garden_shed() -> str:
    defs = """
    <linearGradient id="wallGrad" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#F2D49E"/><stop offset="100%" stop-color="#E5BA7C"/>
    </linearGradient>
    <linearGradient id="shedSky" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#76C5F2"/><stop offset="100%" stop-color="#C6ECFF"/>
    </linearGradient>
    <pattern id="patShiplap" width="1024" height="36" patternUnits="userSpaceOnUse">
      <line x1="0" y1="35" x2="1024" y2="35" stroke="#C79960" stroke-width="1.8"/>
    </pattern>
    <pattern id="patPeg" width="22" height="22" patternUnits="userSpaceOnUse">
      <circle cx="11" cy="11" r="2.3" fill="#8DAE87"/>
    </pattern>
    """
    picket_fence = "".join(
        f'<rect x="{fx}" y="294" width="14" height="44" rx="2" fill="{CREAM}" stroke="{INK_SOFT}" stroke-width="1.1"/>'
        for fx in range(240, 456, 22)
    )
    body = [
        '<rect x="0" y="0" width="1024" height="632" fill="url(#wallGrad)"/>',
        '<rect x="0" y="0" width="1024" height="632" fill="url(#patShiplap)"/>',
        f'<rect x="0" y="0" width="1024" height="22" fill="{WOOD_MID}" stroke="{INK}" stroke-width="1.9"/>',
        f'<line x1="0" y1="632" x2="1024" y2="632" stroke="{INK}" stroke-width="2.5"/>',
        wood_floor("#C9955E", "#D9A972", "#9A6A3B"),
        # Woven jute & sage garden mat
        fringed_rect_rug(270, 686, 484, 68, "#E3C99F", "#6BA966", "#DC7B58"),
        # ---- Sunny Double-Pane Shed Window (left upper) ----
        f'<rect x="104" y="144" width="360" height="196" rx="12" fill="url(#shedSky)" stroke="{INK}" stroke-width="2.5"/>',
        '<circle cx="388" cy="186" r="24" fill="#FFE885"/>',
        '<ellipse cx="186" cy="182" rx="34" ry="13" fill="#FFFFFF" opacity="0.95"/>',
        '<path d="M106 286 Q196 246 292 276 Q378 302 462 264 L462 338 L106 338 Z" fill="#82C273"/>',
        picket_fence,
        '<path d="M106 314 Q220 288 340 314 Q406 326 462 304 L462 338 L106 338 Z" fill="#5A9A58"/>',
        # Bright sunflowers peeking outside window
        '<circle cx="164" cy="278" r="15" fill="#F4C952" stroke="#6E4E39" stroke-width="1.6"/>',
        '<circle cx="164" cy="278" r="6.5" fill="#8C5E3C"/>',
        '<circle cx="206" cy="286" r="13" fill="#F4C952" stroke="#6E4E39" stroke-width="1.6"/>',
        '<circle cx="206" cy="286" r="5.5" fill="#8C5E3C"/>',
        f'<line x1="284" y1="146" x2="284" y2="338" stroke="{CREAM}" stroke-width="8"/>',
        f'<line x1="106" y1="242" x2="462" y2="242" stroke="{CREAM}" stroke-width="7"/>',
        f'<rect x="104" y="144" width="360" height="196" rx="12" fill="none" stroke="{CREAM}" stroke-width="10"/>',
        f'<rect x="99" y="139" width="370" height="206" rx="14" fill="none" stroke="{INK}" stroke-width="2.5"/>',
        trailing_vine(454, 152, 114, 1),
        # Potted blooming greenery peeking far left
        potted_floor_plant(48, 636, "#DA7852", 0.90),
        # ---- Saturated Sage Pegboard Tool Wall (shed-upper restY=280, shed-lower restY=404) ----
        f'<rect x="556" y="142" width="366" height="314" rx="14" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.5"/>',
        f'<rect x="568" y="154" width="342" height="290" rx="8" fill="#D5E7CE" stroke="{INK}" stroke-width="1.9"/>',
        '<rect x="572" y="158" width="334" height="282" fill="url(#patPeg)"/>',
        # Decorative hanging garden twine & dried lavender bundle on pegboard edges
        f'<circle cx="602" cy="188" r="14" fill="#D4A66E" stroke="{INK}" stroke-width="1.8"/>',
        f'<circle cx="602" cy="188" r="5" fill="{CREAM}" stroke="{INK}" stroke-width="1.4"/>',
        f'<path d="M878 168 L868 214 M878 168 L878 218 M878 168 L888 214" stroke="{LEAF_DARK}" stroke-width="2"/>',
        '<circle cx="868" cy="212" r="5.5" fill="#A588DC"/><circle cx="878" cy="216" r="5.5" fill="#A588DC"/><circle cx="888" cy="212" r="5.5" fill="#A588DC"/>',
        # Twin cedar shelves flush at restY=280 and restY=404
        shelf_plank(574, 280, 328, 15),
        shelf_plank(574, 404, 328, 15),
        # ---- Rustic Potting Workbench (shed-worktop x:104..492, restY=472) ----
        shadow_oval(298, 634, 206, 12, 0.17),
        # Lower shelf & stacked clay terracotta pots + burlap soil sack
        f'<rect x="114" y="488" width="18" height="144" rx="4" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.2"/>',
        f'<rect x="464" y="488" width="18" height="144" rx="4" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.2"/>',
        f'<rect x="114" y="592" width="368" height="14" rx="4" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.1"/>',
        # Stacked terracotta pots under bench
        f'<path d="M156 546 L200 546 L194 592 L162 592 Z" fill="#DB7A54" stroke="{INK}" stroke-width="1.9"/>',
        f'<rect x="151" y="538" width="54" height="10" rx="4" fill="#E88E6B" stroke="{INK}" stroke-width="1.9"/>',
        f'<path d="M214 556 L252 556 L246 592 L220 592 Z" fill="#CE6D48" stroke="{INK}" stroke-width="1.9"/>',
        f'<rect x="210" y="549" width="46" height="9" rx="4" fill="#E88E6B" stroke="{INK}" stroke-width="1.9"/>',
        # Burlap soil bag
        f'<path d="M366 534 C354 550 352 590 368 592 L438 592 C450 590 448 550 436 534 Z" fill="#CFAF82" stroke="{INK}" stroke-width="2"/>',
        f'<rect x="378" y="528" width="46" height="10" rx="4" fill="#B68E5C" stroke="{INK}" stroke-width="1.8"/>',
        # Drawer apron & galvanized worktop flush at restY=472
        f'<rect x="114" y="488" width="368" height="44" rx="5" fill="{WOOD_LIGHT}" stroke="{INK}" stroke-width="2.1"/>',
        f'<rect x="130" y="496" width="160" height="28" rx="5" fill="{CREAM}" stroke="{INK}" stroke-width="1.8"/>',
        f'<circle cx="210" cy="510" r="4.5" fill="{BRASS}" stroke="{INK}" stroke-width="1.5"/>',
        f'<rect x="306" y="496" width="160" height="28" rx="5" fill="{CREAM}" stroke="{INK}" stroke-width="1.8"/>',
        f'<circle cx="386" cy="510" r="4.5" fill="{BRASS}" stroke="{INK}" stroke-width="1.5"/>',
        f'<rect x="92" y="472" width="412" height="18" rx="6" fill="#AAC5C9" stroke="{INK}" stroke-width="2.4"/>',
        '<line x1="104" y1="477" x2="492" y2="477" stroke="#E8F3F5" stroke-width="2.6"/>',
        # ---- Lush Built-In Cedar Herb & Berry Planter Trough (right lower) ----
        shadow_oval(740, 634, 166, 12, 0.17),
        # Blooming herbs, daisies & coral tulips
        "".join(
            f'<path d="M{px} 548 L{px} 494 M{px} 528 L{px-18} 508 M{px} 524 L{px+18} 506" stroke="{LEAF_DARK}" stroke-width="2.8"/>'
            f'<ellipse cx="{px-18}" cy="508" rx="13" ry="7.5" transform="rotate(-24 {px-18} 508)" fill="{LEAF_MID}" stroke="{INK}" stroke-width="1.6"/>'
            f'<ellipse cx="{px+18}" cy="506" rx="13" ry="7.5" transform="rotate(24 {px+18} 506)" fill="{LEAF_LIGHT}" stroke="{INK}" stroke-width="1.6"/>'
            f'<circle cx="{px}" cy="492" r="11" fill="{CREAM if i%3==0 else ("#EE8A9B" if i%3==1 else "#F4C952")}" stroke="{INK}" stroke-width="1.6"/>'
            f'<circle cx="{px}" cy="492" r="4.2" fill="{BRASS if i%3!=2 else "#DF7B56"}"/>'
            for i, px in enumerate((624, 682, 740, 798, 856))
        ),
        f'<rect x="578" y="544" width="324" height="88" rx="10" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.4"/>',
        f'<line x1="582" y1="574" x2="898" y2="574" stroke="{WOOD_DARK}" stroke-width="2"/>',
        f'<line x1="582" y1="604" x2="898" y2="604" stroke="{WOOD_DARK}" stroke-width="2"/>',
        f'<rect x="570" y="536" width="340" height="14" rx="5" fill="{WOOD_LIGHT}" stroke="{INK}" stroke-width="2.2"/>',
    ]
    return wrap_room(defs, "".join(body))


def render_reading_loft() -> str:
    defs = """
    <linearGradient id="wallGrad" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#FCE4B2"/><stop offset="100%" stop-color="#F4CD8C"/>
    </linearGradient>
    <linearGradient id="loftSky" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#76C5F2"/><stop offset="100%" stop-color="#C8EEFF"/>
    </linearGradient>
    <linearGradient id="loftSun" x1="1" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#FFF2AE" stop-opacity="0.40"/>
      <stop offset="100%" stop-color="#FFF2AE" stop-opacity="0"/>
    </linearGradient>
    <pattern id="patLoft" width="52" height="52" patternUnits="userSpaceOnUse">
      <circle cx="14" cy="14" r="2.6" fill="#E0AF6B" opacity="0.58"/>
      <path d="M40 32 L42 37 L47 39 L42 41 L40 46 L38 41 L33 39 L38 37 Z" fill="#FFF3C8" opacity="0.72"/>
    </pattern>
    """
    body = [
        wall_shell("#FCE4B2", "#F4CD8C", "#FAF0DC", "#DEC49E", 448, "patLoft"),
        wood_floor("#D69E64", "#E4B37B", "#AA7946"),
        # Warm sunlit shaft from round porthole window across reading bench & rug
        '<polygon points="736,368 836,368 620,745 360,745" fill="url(#loftSun)"/>',
        braided_oval_rug(526, 712, 288, 65, "#EFC250", "#FCE39B", "#FDF7EC"),
        # ---- Sloped Cozy Attic Timber Rafters & Collar Beam ----
        f'<polygon points="0,0 184,0 0,184" fill="#E3C394" stroke="{INK}" stroke-width="2.2"/>',
        f'<line x1="0" y1="184" x2="184" y2="0" stroke="{WOOD_MID}" stroke-width="20"/>',
        f'<line x1="0" y1="184" x2="184" y2="0" stroke="{INK}" stroke-width="2.5"/>',
        f'<polygon points="1024,0 840,0 1024,184" fill="#E3C394" stroke="{INK}" stroke-width="2.2"/>',
        f'<line x1="1024" y1="184" x2="840" y2="0" stroke="{WOOD_MID}" stroke-width="20"/>',
        f'<line x1="1024" y1="184" x2="840" y2="0" stroke="{INK}" stroke-width="2.5"/>',
        # ---- Round Attic Porthole Window (centered at x=786, y=314, clearing loft-wall y:122..270) ----
        f'<circle cx="786" cy="314" r="82" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.6"/>',
        f'<circle cx="786" cy="314" r="71" fill="url(#loftSky)" stroke="{INK}" stroke-width="2.1"/>',
        '<circle cx="820" cy="286" r="16" fill="#FFE885"/>',
        '<ellipse cx="754" cy="290" rx="22" ry="9" fill="#FFFFFF" opacity="0.95"/>',
        '<path d="M718 342 Q768 318 814 338 Q836 346 854 334 A71 71 0 0 1 718 342 Z" fill="#82C273"/>',
        '<path d="M730 356 Q786 338 844 356 A71 71 0 0 1 730 356 Z" fill="#5A9A58"/>',
        f'<line x1="786" y1="243" x2="786" y2="385" stroke="{CREAM}" stroke-width="6"/>',
        f'<line x1="715" y1="314" x2="857" y2="314" stroke="{CREAM}" stroke-width="6"/>',
        f'<circle cx="786" cy="314" r="71" fill="none" stroke="{CREAM}" stroke-width="6"/>',
        f'<circle cx="786" cy="314" r="71" fill="none" stroke="{INK}" stroke-width="2"/>',
        # Cozy wall-mounted brass reading sconce to left of porthole
        '<circle cx="640" cy="318" r="30" fill="#FFF0A6" opacity="0.46"/>',
        f'<path d="M622 332 L630 302 L650 302 L658 332 Z" fill="#FDF2CC" stroke="{INK}" stroke-width="2"/>',
        f'<rect x="636" y="332" width="8" height="16" rx="3" fill="{BRASS}" stroke="{INK}" stroke-width="1.6"/>',
        # ---- Tall Oak Library Bookcase (loft-shelf-1/2/3 x:72..398, restY=266, 394, 522) ----
        shadow_oval(235, 634, 190, 13, 0.18),
        f'<rect x="52" y="152" width="366" height="480" rx="14" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.6"/>',
        f'<rect x="44" y="142" width="382" height="20" rx="8" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.4"/>',
        f'<rect x="70" y="166" width="330" height="446" rx="8" fill="#FCF5E8" stroke="{INK}" stroke-width="2"/>',
        "".join(f'<line x1="{x}" y1="168" x2="{x}" y2="610" stroke="#EAD9BE" stroke-width="1.8"/>' for x in range(100, 392, 28)),
        # Shelf 1 flush at restY=266
        f'<rect x="70" y="266" width="330" height="15" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.2"/>',
        # Shelf 2 flush at restY=394
        f'<rect x="70" y="394" width="330" height="15" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.2"/>',
        # Shelf 3 flush at restY=522
        f'<rect x="70" y="522" width="330" height="15" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.2"/>',
        # Decorative built-in cozy books & woven basket in bottom bay (below shelf 3!)
        built_in_book_cluster(86, 610, [(18, 58, "#7D8ED0", 0), (16, 52, "#E0756D", 0), (20, 62, "#59A896", 0), (16, 54, "#EE964B", 8)]),
        f'<rect x="242" y="558" width="140" height="52" rx="9" fill="#D4A46D" stroke="{INK}" stroke-width="2"/>',
        f'<line x1="254" y1="576" x2="370" y2="576" stroke="{WOOD_DARK}" stroke-width="2.4" stroke-dasharray="6 4"/>',
        f'<line x1="254" y1="594" x2="370" y2="594" stroke="{WOOD_DARK}" stroke-width="2.4" stroke-dasharray="6 4"/>',
        trailing_vine(404, 160, 108, 1),
        f'<rect x="48" y="616" width="374" height="17" rx="5" fill="{WOOD_DARK}" stroke="{INK}" stroke-width="2.2"/>',
        # ---- Long Sunlit Window-Seat Bench (loft-seat x:446..944, restY=514) ----
        shadow_oval(695, 634, 256, 13, 0.17),
        # Plump cozy reading pillows tucked on right end of window seat
        f'<rect x="814" y="454" width="66" height="62" rx="16" fill="#6AA966" stroke="{INK}" stroke-width="2.1" transform="rotate(-6 847 485)"/>',
        f'<rect x="870" y="446" width="68" height="68" rx="16" fill="#F4C952" stroke="{INK}" stroke-width="2.1" transform="rotate(6 904 480)"/>',
        # Storage bench cabinetry
        f'<rect x="450" y="538" width="490" height="94" rx="8" fill="{CREAM}" stroke="{INK}" stroke-width="2.3"/>',
        f'<rect x="468" y="552" width="144" height="66" rx="7" fill="#F7E8D2" stroke="{INK}" stroke-width="1.9"/>',
        f'<rect x="624" y="552" width="144" height="66" rx="7" fill="#F7E8D2" stroke="{INK}" stroke-width="1.9"/>',
        f'<rect x="780" y="552" width="144" height="66" rx="7" fill="#F7E8D2" stroke="{INK}" stroke-width="1.9"/>',
        f'<circle cx="540" cy="585" r="5" fill="{BRASS}" stroke="{INK}" stroke-width="1.5"/>',
        f'<circle cx="696" cy="585" r="5" fill="{BRASS}" stroke="{INK}" stroke-width="1.5"/>',
        f'<circle cx="852" cy="585" r="5" fill="{BRASS}" stroke="{INK}" stroke-width="1.5"/>',
        # Bench cushion flush at restY=514
        f'<rect x="442" y="514" width="508" height="28" rx="13" fill="#E39054" stroke="{INK}" stroke-width="2.4"/>',
        f'<line x1="458" y1="522" x2="934" y2="522" stroke="#F8C49A" stroke-width="2.8"/>',
        # ---- Low Wooden Tea Table (loft-table x:432..676, restY=592) ----
        shadow_oval(554, 656, 130, 10, 0.17),
        f'<line x1="464" y1="608" x2="452" y2="656" stroke="{WOOD_DARK}" stroke-width="10"/>',
        f'<line x1="464" y1="608" x2="452" y2="656" stroke="{INK}" stroke-width="2"/>',
        f'<line x1="644" y1="608" x2="656" y2="656" stroke="{WOOD_DARK}" stroke-width="10"/>',
        f'<line x1="644" y1="608" x2="656" y2="656" stroke="{INK}" stroke-width="2"/>',
        f'<rect x="426" y="592" width="256" height="17" rx="7" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.3"/>',
        f'<line x1="438" y1="597" x2="670" y2="597" stroke="{WOOD_LIGHT}" stroke-width="2.6"/>',
        potted_floor_plant(976, 636, "#DB7B56", 0.92),
    ]
    return wrap_room(defs, "".join(body))


ROOM_RENDERERS = {
    "bedroom": render_bedroom,
    "cozyWardrobe": render_cozy_wardrobe,
    "bathroom": render_bathroom,
    "koreanKitchen": render_korean_kitchen,
    "livingRoom": render_living_room,
    "artNook": render_art_nook,
    "fairyPlayroom": render_fairy_playroom,
    "starlightBalcony": render_starlight_balcony,
    "gardenShed": render_garden_shed,
    "readingLoft": render_reading_loft,
}

LEGACY_SIX_ROOMS = {
    "bedroom",
    "koreanKitchen",
    "livingRoom",
    "artNook",
    "fairyPlayroom",
    "starlightBalcony",
}
