#!/usr/bin/env python3
"""Batch-upgrade Puffy Stickers assets (single-pass, deterministic, catalog-safe):
1. Redraw unicorn-cloud/sunbeam-unicorn.png & sleepy-unicorn.png in adorable Bluey storybook style via Chrome SVG2.
2. Render 5 lush dense Bluey picture-book boards (1800x1350 RGB) via Chrome SVG2 + warm paper grain:
   - unicorn-cloud/scene.png
   - princess-garden/scene.png
   - unicorn/scene.png
   - princess/scene.png
   - bakery/scene.png
3. Apply unified 3D glossy puffy vinyl finish across all 15 non-dense boards' 180 stickers +
   gentle specular & near-black polish across the 4 dense boards' 80 stickers + 18 wardrobe pieces,
   strictly preserving outer alpha masks & mannequin face clearance.
4. Lift near-black pixels (RGB < 36) on dense boards and stage backgrounds.
"""
from __future__ import annotations

import io
import json
import math
import random
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter
from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parents[2]
PUFFY_RES = ROOT / "App/Resources/Games/PuffyContent"

INK = "#3D4F68"
CREAM = "#FFF9EC"


def make_paper_grain_tile(size: int = 512, seed: int = 583) -> Image.Image:
    rng = random.Random(seed)
    base = Image.new("L", (size, size), 128)
    draw = ImageDraw.Draw(base)
    for _ in range(320):
        x = rng.randint(0, size - 1)
        y = rng.randint(0, size - 1)
        r = rng.randint(12, 34)
        v = rng.randint(118, 138)
        for dx in (-size, 0, size):
            for dy in (-size, 0, size):
                if -r <= x + dx <= size + r and -r <= y + dy <= size + r:
                    draw.ellipse((x + dx - r, y + dy - r, x + dx + r, y + dy + r), fill=v)
    base = base.filter(ImageFilter.GaussianBlur(radius=6.0))
    draw = ImageDraw.Draw(base)
    for _ in range(3200):
        x = rng.randint(0, size - 1)
        y = rng.randint(0, size - 1)
        v = rng.choice((114, 120, 136, 142))
        draw.point((x, y), fill=v)
    return base.filter(ImageFilter.GaussianBlur(radius=0.5))


def tile_greyscale(tile: Image.Image, w: int, h: int) -> Image.Image:
    tw, th = tile.size
    out = Image.new("L", (w, h))
    for y in range(0, h, th):
        for x in range(0, w, tw):
            out.paste(tile, (x, y))
    return out


_SAFE_LUT = ([36] * 36 + list(range(36, 256))) * 3


def lift_near_black_rgb(img: Image.Image) -> Image.Image:
    return img.convert("RGB").point(_SAFE_LUT)


def apply_paper_grain_rgb(img: Image.Image, tile: Image.Image, strength: float = 0.12) -> Image.Image:
    rgb = img.convert("RGB")
    w, h = rgb.size
    g = tile_greyscale(tile, w, h)
    g_rgb = Image.merge("RGB", (g, g, g))
    soft = ImageChops.soft_light(rgb, g_rgb)
    blended = Image.blend(rgb, soft, strength)
    return lift_near_black_rgb(blended)


def lift_near_black_rgba(img: Image.Image) -> Image.Image:
    rgba = img.convert("RGBA")
    r, g, b, a = rgba.split()
    rgb = Image.merge("RGB", (r, g, b)).point(_SAFE_LUT)
    r2, g2, b2 = rgb.split()
    return Image.merge("RGBA", (r2, g2, b2, a))


def html_wrap(w: int, h: int, body: str) -> str:
    return (
        "<!doctype html><html><body style='margin:0;padding:0;overflow:hidden;background:transparent;'>"
        f"<svg xmlns='http://www.w3.org/2000/svg' width='{w}' height='{h}' viewBox='0 0 {w} {h}'>"
        f"{body}</svg></body></html>"
    )


def cloud_svg(cx: float, cy: float, s: float = 1.0, fill: str = "#FFFDF8", shade: str = "#ECE4F4") -> str:
    return (
        f"<g transform='translate({cx},{cy}) scale({s})'>"
        f"<ellipse cx='0' cy='16' rx='95' ry='28' fill='{shade}' opacity='0.55'/>"
        f"<ellipse cx='-52' cy='4' rx='46' ry='32' fill='{fill}'/>"
        f"<ellipse cx='50' cy='6' rx='48' ry='30' fill='{fill}'/>"
        f"<ellipse cx='-8' cy='-12' rx='60' ry='42' fill='{fill}'/>"
        f"<rect x='-86' y='2' width='172' height='26' rx='13' fill='{fill}'/>"
        f"<ellipse cx='-18' cy='-28' rx='36' ry='14' fill='#FFFFFF' opacity='0.7'/>"
        f"</g>"
    )


def tree_svg(cx: float, cy: float, s: float = 1.0, canopy: str = "#6CC088", light: str = "#93D999") -> str:
    return (
        f"<g transform='translate({cx},{cy}) scale({s})'>"
        f"<ellipse cx='0' cy='102' rx='46' ry='12' fill='#4B7F58' opacity='0.28'/>"
        f"<path d='M-14,100 L-10,20 L10,20 L14,100 Z' fill='#A67458' stroke='#754F3B' stroke-width='3'/>"
        f"<path d='M0,38 L-28,16 M0,28 L26,10' stroke='#8E5F47' stroke-width='6' stroke-linecap='round'/>"
        f"<ellipse cx='-34' cy='-8' rx='46' ry='40' fill='{canopy}'/>"
        f"<ellipse cx='34' cy='-4' rx='44' ry='38' fill='{canopy}'/>"
        f"<ellipse cx='0' cy='-42' rx='54' ry='46' fill='{canopy}'/>"
        f"<ellipse cx='-18' cy='-54' rx='34' ry='22' fill='{light}' opacity='0.85'/>"
        f"<ellipse cx='24' cy='-22' rx='22' ry='14' fill='{light}' opacity='0.65'/>"
        f"<circle cx='-24' cy='-16' r='6' fill='#F5889A'/><circle cx='22' cy='-36' r='6' fill='#FFD76A'/>"
        f"<circle cx='8' cy='4' r='5.5' fill='#FFF6DE'/>"
        f"</g>"
    )


def flower_cluster_svg(cx: float, cy: float, petal: str = "#F78AA2", s: float = 1.0) -> str:
    petals = "".join(
        f"<circle cx='{math.cos(i*math.pi/2.5)*11:.1f}' cy='{math.sin(i*math.pi/2.5)*11:.1f}' r='7.5' fill='{petal}'/>"
        for i in range(5)
    )
    return (
        f"<g transform='translate({cx},{cy}) scale({s})'>"
        f"<ellipse cx='0' cy='10' rx='18' ry='6' fill='#4B7F58' opacity='0.25'/>"
        f"<path d='M-12,8 Q-18,-6 -4,-4 M12,8 Q18,-6 4,-4' fill='none' stroke='#4B9D72' stroke-width='5' stroke-linecap='round'/>"
        f"{petals}<circle cx='0' cy='0' r='5.5' fill='#FFCE54'/></g>"
    )


def butterfly_svg(cx: float, cy: float, col: str = "#FFA7C4", s: float = 1.0, rot: float = -12) -> str:
    return (
        f"<g transform='translate({cx},{cy}) rotate({rot}) scale({s})'>"
        f"<ellipse cx='-8' cy='-5' rx='9' ry='6' fill='{col}' stroke='#78557E' stroke-width='1.5'/>"
        f"<ellipse cx='8' cy='-5' rx='9' ry='6' fill='{col}' stroke='#78557E' stroke-width='1.5'/>"
        f"<ellipse cx='-6' cy='5' rx='6' ry='5' fill='#FFE17D'/>"
        f"<ellipse cx='6' cy='5' rx='6' ry='5' fill='#FFE17D'/>"
        f"<rect x='-2' y='-8' width='4' height='16' rx='2' fill='#5A4463'/></g>"
    )


def sparkle_svg(cx: float, cy: float, r: float = 12, col: str = "#FFF7D1") -> str:
    return (
        f"<path d='M{cx},{cy-r} Q{cx},{cy} {cx+r},{cy} Q{cx},{cy} {cx},{cy+r} "
        f"Q{cx},{cy} {cx-r},{cy} Q{cx},{cy} {cx},{cy-r} Z' fill='{col}'/>"
    )


def scene_unicorn_cloud() -> str:
    # 1800x1350 Sunlit Unicorn Cloud Pasture — lush layered pastel storybook sky, rainbow arch, cloud hills & castle
    sunbeams = "".join(
        f"<polygon points='1420,210 {x1},1350 {x2},1350' fill='#FFF8D6' opacity='0.18'/>"
        for x1, x2 in [(-200, 120), (260, 560), (740, 1020), (1180, 1460), (1560, 1820)]
    )
    rainbow_cols = ["#F28BA8", "#FFB97D", "#FFE37A", "#8BE0B8", "#8DC8F5", "#B6A6EE"]
    rainbow = "".join(
        f"<path d='M {290+i*22} 845 A {610-i*22} {535-i*22} 0 0 1 {1510-i*22} 845' "
        f"fill='none' stroke='{c}' stroke-width='23' opacity='0.88'/>"
        for i, c in enumerate(rainbow_cols)
    )
    fences_l = "".join(f"<rect x='{70+i*58}' y='838' width='22' height='118' rx='10' fill='#FFF4DC' stroke='#D7BD98' stroke-width='3'/>" for i in range(7))
    fences_r = "".join(f"<rect x='{1310+i*58}' y='838' width='22' height='118' rx='10' fill='#FFF4DC' stroke='#D7BD98' stroke-width='3'/>" for i in range(7))
    flowers = "".join(
        flower_cluster_svg(x, y, col, sc)
        for x, y, col, sc in [
            (150, 1030, "#F991AE", 1.15), (340, 1140, "#FFF6DE", 1.05), (530, 1020, "#FFD46B", 1.0),
            (1260, 1010, "#F991AE", 1.1), (1470, 1130, "#B7A4EC", 1.15), (1650, 1025, "#FFF6DE", 1.05),
            (220, 1245, "#FFD46B", 1.3), (1570, 1240, "#F991AE", 1.3),
        ]
    )
    return html_wrap(1800, 1350, f"""
    <defs>
      <linearGradient id='sky' x1='0' y1='0' x2='0' y2='1'>
        <stop offset='0%' stop-color='#9CD7F7'/>
        <stop offset='55%' stop-color='#DDF1FC'/>
        <stop offset='100%' stop-color='#FFF2E8'/>
      </linearGradient>
      <linearGradient id='meadow1' x1='0' y1='0' x2='0' y2='1'>
        <stop offset='0%' stop-color='#BBE89B'/><stop offset='100%' stop-color='#87CE8C'/>
      </linearGradient>
    </defs>
    <rect width='1800' height='1350' fill='url(#sky)'/>
    {sunbeams}
    <circle cx='1440' cy='210' r='132' fill='#FFEFA8' opacity='0.45'/>
    <circle cx='1440' cy='210' r='96' fill='#FFE174'/>
    <circle cx='1415' cy='186' r='26' fill='#FFF8D2' opacity='0.65'/>
    {cloud_svg(260, 190, 1.35)} {cloud_svg(1060, 155, 1.1)} {cloud_svg(1630, 290, 1.0)}
    {rainbow}
    <!-- Distant pastel cloud castle -->
    <g transform='translate(900, 560)'>
      <rect x='-150' y='30' width='300' height='175' rx='12' fill='#F9E8EE' stroke='#D7B8C8' stroke-width='4'/>
      <rect x='-185' y='-10' width='68' height='215' rx='10' fill='#FDF1F4' stroke='#D7B8C8' stroke-width='4'/>
      <rect x='117' y='-10' width='68' height='215' rx='10' fill='#FDF1F4' stroke='#D7B8C8' stroke-width='4'/>
      <rect x='-48' y='-55' width='96' height='260' rx='12' fill='#FFF7F9' stroke='#D7B8C8' stroke-width='4'/>
      <polygon points='-195,-10 -151,-92 -107,-10' fill='#B59CE2'/>
      <polygon points='107,-10 151,-92 195,-10' fill='#B59CE2'/>
      <polygon points='-60,-55 0,-158 60,-55' fill='#F08BAE'/>
      <path d='M-36,205 L-36,115 A36,36 0 0 1 36,115 L36,205 Z' fill='#C692B0'/>
      <circle cx='0' cy='-168' r='10' fill='#FFE070'/>
      <rect x='-18' y='0' width='36' height='54' rx='18' fill='#98D2F2' stroke='#E0B8C9' stroke-width='3'/>
    </g>
    <!-- Fluffy cloud banks anchoring the rainbow -->
    {cloud_svg(330, 825, 1.65)} {cloud_svg(1470, 825, 1.65)}
    {cloud_svg(110, 770, 1.15)} {cloud_svg(1690, 770, 1.15)}
    <!-- Rolling sunlit pasture hills -->
    <ellipse cx='420' cy='1010' rx='680' ry='220' fill='#A6DE93'/>
    <ellipse cx='1420' cy='1025' rx='670' ry='225' fill='#95D48E'/>
    <rect x='0' y='920' width='1800' height='430' fill='url(#meadow1)'/>
    <ellipse cx='900' cy='965' rx='980' ry='115' fill='#C7ECA2'/>
    <!-- White pasture fences -->
    <rect x='50' y='864' width='405' height='14' rx='7' fill='#EED6B5'/>
    <rect x='50' y='906' width='405' height='14' rx='7' fill='#EED6B5'/>
    {fences_l}
    <rect x='1290' y='864' width='455' height='14' rx='7' fill='#EED6B5'/>
    <rect x='1290' y='906' width='455' height='14' rx='7' fill='#EED6B5'/>
    {fences_r}
    <!-- Winding cloud-cream cobblestone path -->
    <path d='M 820 765 C 790 870 1050 960 980 1120 C 930 1230 780 1280 740 1350 L 1160 1350 C 1185 1230 1105 1120 1070 1010 C 1030 890 960 820 965 765 Z' fill='#FFF0D4' stroke='#E6CBA0' stroke-width='5'/>
    <!-- Shimmering star pond -->
    <ellipse cx='360' cy='1165' rx='220' ry='82' fill='#E5F4CD'/>
    <ellipse cx='360' cy='1165' rx='196' ry='66' fill='#85D4E8' stroke='#FFF6DC' stroke-width='5'/>
    <ellipse cx='320' cy='1148' rx='72' ry='16' fill='#B7E9F5' opacity='0.75'/>
    <rect x='390' y='1178' width='84' height='7' rx='3.5' fill='#DFF9FF'/>
    <!-- Foreground framing cloud puffs & daisies -->
    {cloud_svg(100, 1300, 1.4, "#FFFDF9", "#E5DDF0")}
    {cloud_svg(1700, 1300, 1.4, "#FFFDF9", "#E5DDF0")}
    {flowers}
    {sparkle_svg(660, 420, 16)} {sparkle_svg(1120, 390, 18)} {sparkle_svg(895, 290, 14)}
    {butterfly_svg(560, 740, "#FFA8C7", 1.3, -15)} {butterfly_svg(1235, 725, "#FFE074", 1.25, 16)}
    """)


def scene_princess_garden() -> str:
    # 1800x1350 Sunlit Princess Rose Court — scalloped pavilion, stone fountain, rose trellises, sandstone walk
    roses = "".join(
        flower_cluster_svg(x, y, col, sc)
        for x, y, col, sc in [
            (220, 620, "#F57D99", 1.25), (305, 705, "#FFCE67", 1.15), (155, 745, "#F57D99", 1.1),
            (1580, 620, "#F57D99", 1.25), (1495, 705, "#FFCE67", 1.15), (1645, 745, "#F57D99", 1.1),
            (190, 1080, "#F57D99", 1.3), (380, 1185, "#FFF4DB", 1.15),
            (1610, 1080, "#F57D99", 1.3), (1420, 1185, "#FFF4DB", 1.15),
        ]
    )
    lanterns = "".join(
        f"<g transform='translate({x},{y})'>"
        f"<line x1='0' y1='-70' x2='0' y2='0' stroke='#8D5D5C' stroke-width='4'/>"
        f"<ellipse cx='0' cy='22' rx='26' ry='30' fill='#FFB772' stroke='#C9774A' stroke-width='3'/>"
        f"<ellipse cx='0' cy='22' rx='15' ry='20' fill='#FFF2AE'/></g>"
        for x, y in [(475, 435), (1325, 435)]
    )
    return html_wrap(1800, 1350, f"""
    <defs>
      <linearGradient id='pg_sky' x1='0' y1='0' x2='0' y2='1'>
        <stop offset='0%' stop-color='#BFE6F7'/><stop offset='65%' stop-color='#FDF0DA'/><stop offset='100%' stop-color='#FFE3D3'/>
      </linearGradient>
    </defs>
    <rect width='1800' height='1350' fill='url(#pg_sky)'/>
    <circle cx='1445' cy='215' r='116' fill='#FFEFA8' opacity='0.45'/>
    <circle cx='1445' cy='215' r='82' fill='#FFE174'/>
    {cloud_svg(310, 185, 1.2)} {cloud_svg(1020, 145, 1.0)}
    <!-- Distant rolling hedges & orchard hills -->
    <ellipse cx='420' cy='770' rx='660' ry='210' fill='#85CA92'/>
    <ellipse cx='1380' cy='770' rx='660' ry='210' fill='#75BD87'/>
    {tree_svg(130, 560, 1.25)} {tree_svg(1670, 560, 1.25)}
    <!-- Garden lawn & terraced wall -->
    <rect x='0' y='730' width='1800' height='620' fill='#B4DF8F'/>
    <rect x='0' y='690' width='1800' height='55' fill='#F4D7B7' stroke='#CFA88A' stroke-width='3'/>
    <!-- Sandstone garden terrace promenade -->
    <polygon points='620,745 1180,745 1480,1350 320,1350' fill='#FBE3BE' stroke='#D7B48A' stroke-width='5'/>
    <line x1='545' y1='890' x2='1255' y2='890' stroke='#E4C198' stroke-width='4'/>
    <line x1='465' y1='1040' x2='1335' y2='1040' stroke='#E4C198' stroke-width='4'/>
    <line x1='390' y1='1190' x2='1410' y2='1190' stroke='#E4C198' stroke-width='4'/>
    <polygon points='770,745 1030,745 1110,1350 690,1350' fill='#DF6E94' opacity='0.9'/>
    <polygon points='790,745 1010,745 1085,1350 715,1350' fill='none' stroke='#FFD46E' stroke-width='6'/>
    <!-- Scalloped Princess Rose Gazebo Pavilion -->
    <g transform='translate(900, 480)'>
      <ellipse cx='0' cy='265' rx='310' ry='36' fill='#C69C79' opacity='0.35'/>
      <rect x='-240' y='-70' width='42' height='335' rx='10' fill='#FFF2D8' stroke='#D6AF8E' stroke-width='4'/>
      <rect x='198' y='-70' width='42' height='335' rx='10' fill='#FFF2D8' stroke='#D6AF8E' stroke-width='4'/>
      <rect x='-254' y='245' width='70' height='28' rx='8' fill='#EBC5A3'/>
      <rect x='184' y='245' width='70' height='28' rx='8' fill='#EBC5A3'/>
      <!-- Curved storybook pavilion dome -->
      <path d='M -290 -70 Q 0 -270 290 -70 Z' fill='#E788A8' stroke='#B9587B' stroke-width='5'/>
      <path d='M -150 -70 Q 0 -235 150 -70 Z' fill='#F4A5BE'/>
      <rect x='-298' y='-82' width='596' height='34' rx='14' fill='#FFF4DD' stroke='#D6AF8E' stroke-width='4'/>
      <circle cx='0' cy='-198' r='22' fill='#FFE070' stroke='#D29A45' stroke-width='4'/>
      <!-- Rose arch garland -->
      {flower_cluster_svg(-180, -68, '#F67C9B', 0.95)}
      {flower_cluster_svg(-60, -76, '#FFCE67', 0.95)}
      {flower_cluster_svg(60, -76, '#F67C9B', 0.95)}
      {flower_cluster_svg(180, -68, '#FFCE67', 0.95)}
    </g>
    {lanterns}
    <!-- Rose trellises flanking the courtyard -->
    <g>
      <rect x='135' y='520' width='225' height='260' rx='22' fill='#FFF1D6' stroke='#CFA888' stroke-width='5'/>
      <rect x='155' y='540' width='185' height='220' rx='16' fill='#8FD09B'/>
      <rect x='1440' y='520' width='225' height='260' rx='22' fill='#FFF1D6' stroke='#CFA888' stroke-width='5'/>
      <rect x='1460' y='540' width='185' height='220' rx='16' fill='#8FD09B'/>
    </g>
    <!-- Tiered stone birdbath fountain on right lawn -->
    <g transform='translate(1520, 965)'>
      <ellipse cx='0' cy='108' rx='148' ry='34' fill='#70A76C' opacity='0.45'/>
      <ellipse cx='0' cy='82' rx='140' ry='48' fill='#FFF2D8' stroke='#C9A383' stroke-width='4'/>
      <ellipse cx='0' cy='78' rx='118' ry='36' fill='#7FD4E8'/>
      <rect x='-24' y='-10' width='48' height='88' rx='10' fill='#F2DEC2'/>
      <ellipse cx='0' cy='-14' rx='82' ry='26' fill='#FFF2D8' stroke='#C9A383' stroke-width='4'/>
      <ellipse cx='0' cy='-18' rx='66' ry='18' fill='#8BE0F2'/>
      <path d='M-8,-22 Q-52,-85 -78,62 M8,-22 Q52,-85 78,62' fill='none' stroke='#DBF7FF' stroke-width='5' stroke-linecap='round'/>
      <circle cx='0' cy='-34' r='10' fill='#CBF4FF'/>
    </g>
    <!-- Manicured garden shrubs & flower beds -->
    <ellipse cx='240' cy='985' rx='185' ry='85' fill='#64B67D'/>
    <ellipse cx='215' cy='960' rx='125' ry='55' fill='#7ECE8B'/>
    <ellipse cx='160' cy='1255' rx='230' ry='100' fill='#5AA872'/>
    <ellipse cx='1640' cy='1255' rx='230' ry='100' fill='#5AA872'/>
    {roses}
    {sparkle_svg(900, 220, 15)} {sparkle_svg(1520, 880, 13)}
    """)


def scene_unicorn() -> str:
    # 1800x1350 Sunlit Unicorn Rainbow Meadow — rolling sage hills, vivid pastel rainbow, lily pond, bridge & castle
    rainbow_cols = ["#F28BA8", "#FFB577", "#FFE278", "#88DFB8", "#8AC8F6", "#B6A4EF"]
    rainbow = "".join(
        f"<path d='M {250+i*24} 785 A {650-i*24} {540-i*24} 0 0 1 {1550-i*24} 785' "
        f"fill='none' stroke='{c}' stroke-width='25' opacity='0.9'/>"
        for i, c in enumerate(rainbow_cols)
    )
    flowers = "".join(
        flower_cluster_svg(x, y, col, sc)
        for x, y, col, sc in [
            (130, 1020, "#F989A5", 1.2), (295, 1180, "#FFF6DC", 1.15), (490, 990, "#FFD466", 1.1),
            (1320, 995, "#F989A5", 1.15), (1515, 1170, "#B8A5EE", 1.2), (1675, 1030, "#FFF6DC", 1.15),
            (190, 1265, "#FFD466", 1.35), (1615, 1265, "#F989A5", 1.35),
        ]
    )
    return html_wrap(1800, 1350, f"""
    <defs>
      <linearGradient id='u_sky' x1='0' y1='0' x2='0' y2='1'>
        <stop offset='0%' stop-color='#9AD7F7'/><stop offset='75%' stop-color='#DDF3FC'/><stop offset='100%' stop-color='#EFF9EC'/>
      </linearGradient>
    </defs>
    <rect width='1800' height='1350' fill='url(#u_sky)'/>
    <circle cx='1495' cy='215' r='105' fill='#FFEFA6' opacity='0.5'/>
    <circle cx='1495' cy='215' r='74' fill='#FFE170'/>
    {cloud_svg(260, 180, 1.3)} {cloud_svg(890, 135, 1.05)} {cloud_svg(1635, 315, 0.95)}
    {rainbow}
    <!-- Rolling sage meadow hills -->
    <ellipse cx='420' cy='810' rx='720' ry='220' fill='#7CC796'/>
    <ellipse cx='1420' cy='820' rx='700' ry='220' fill='#94D594'/>
    <!-- Distant fairy castle spires on right hill -->
    <g transform='translate(1480, 505) scale(0.88)'>
      <rect x='-95' y='25' width='190' height='145' rx='10' fill='#FFF1DE' stroke='#D7B49B' stroke-width='4'/>
      <rect x='-115' y='-10' width='48' height='180' rx='8' fill='#FFF6E6' stroke='#D7B49B' stroke-width='4'/>
      <rect x='67' y='-10' width='48' height='180' rx='8' fill='#FFF6E6' stroke='#D7B49B' stroke-width='4'/>
      <rect x='-28' y='-45' width='56' height='215' rx='8' fill='#FFF9EE' stroke='#D7B49B' stroke-width='4'/>
      <polygon points='-124,-10 -91,-75 -58,-10' fill='#E0789F'/>
      <polygon points='58,-10 91,-75 124,-10' fill='#E0789F'/>
      <polygon points='-38,-45 0,-122 38,-45' fill='#9D8BE2'/>
      <path d='M-24,170 L-24,112 A24,24 0 0 1 24,112 L24,170 Z' fill='#A66886'/>
    </g>
    {cloud_svg(325, 765, 1.4)} {cloud_svg(1450, 765, 1.35)}
    <!-- Dappled storybook trees -->
    {tree_svg(120, 625, 1.38)} {tree_svg(280, 675, 1.05)} {tree_svg(1660, 645, 1.35)}
    <!-- Foreground sunlit meadow -->
    <rect x='0' y='835' width='1800' height='515' fill='#BCE792'/>
    <ellipse cx='900' cy='875' rx='1040' ry='95' fill='#CAEBA1'/>
    <!-- Shimmering turquoise lily pond with pebble rim & stepping stones -->
    <ellipse cx='900' cy='1075' rx='430' ry='165' fill='#8FD293'/>
    <ellipse cx='900' cy='1070' rx='395' ry='145' fill='#F4E1B2' stroke='#D8C18E' stroke-width='5'/>
    <ellipse cx='900' cy='1070' rx='365' ry='126' fill='#7DD6EA'/>
    <ellipse cx='820' cy='1035' rx='145' ry='36' fill='#B3ECFA' opacity='0.78'/>
    <rect x='740' y='1110' width='112' height='10' rx='5' fill='#DDF8FF'/>
    <rect x='980' y='1082' width='95' height='9' rx='4.5' fill='#DDF8FF'/>
    <!-- Cozy rounded lily pads -->
    <ellipse cx='675' cy='1078' rx='36' ry='18' fill='#5EB880'/>
    <ellipse cx='1120' cy='1052' rx='42' ry='20' fill='#5EB880'/>
    <circle cx='1120' cy='1044' r='10' fill='#FFA6C4'/>
    <!-- Rounded timber footbridge arching across left meadow edge -->
    <g transform='translate(545, 920)'>
      <path d='M-75,38 Q0,-12 75,38 L75,65 Q0,18 -75,65 Z' fill='#C68D64' stroke='#8E5E3E' stroke-width='4'/>
      <path d='M-68,6 Q0,-34 68,6' fill='none' stroke='#A5714E' stroke-width='10' stroke-linecap='round'/>
    </g>
    <!-- Foreground framing flower hedges -->
    <ellipse cx='155' cy='1280' rx='245' ry='105' fill='#64B67D'/>
    <ellipse cx='1645' cy='1280' rx='245' ry='105' fill='#64B67D'/>
    {flowers}
    {sparkle_svg(720, 420, 16)} {sparkle_svg(940, 350, 19)} {sparkle_svg(1140, 430, 15)}
    {butterfly_svg(485, 815, "#FFA4C5", 1.25, -18)} {butterfly_svg(1310, 815, "#FFE074", 1.25, 16)}
    """)


def scene_princess() -> str:
    # 1800x1350 Sunlit Princess Castle Lawn — rich multi-tower storybook palace, cobblestone drive, orchard & bunting
    flags = "".join(
        f"<g transform='translate({x},{y})'>"
        f"<rect x='-3' y='-48' width='6' height='52' fill='#96656C'/>"
        f"<polygon points='3,-48 48,-34 3,-20' fill='{c}'/></g>"
        for x, y, c in [(605, 390, "#EA7A8E"), (730, 265, "#9A8BE2"), (900, 190, "#FFB74B"), (1070, 265, "#9A8BE2"), (1195, 390, "#EA7A8E")]
    )
    flowers = "".join(
        flower_cluster_svg(x, y, col, sc)
        for x, y, col, sc in [
            (140, 1140, "#F6879D", 1.25), (340, 1215, "#FFD46A", 1.25), (550, 1265, "#FFF7DE", 1.15),
            (1260, 1265, "#FFF7DE", 1.15), (1460, 1215, "#F6879D", 1.25), (1660, 1140, "#FFD46A", 1.25),
        ]
    )
    return html_wrap(1800, 1350, f"""
    <defs>
      <linearGradient id='pr_sky' x1='0' y1='0' x2='0' y2='1'>
        <stop offset='0%' stop-color='#9AD7F7'/><stop offset='78%' stop-color='#DCF1FC'/><stop offset='100%' stop-color='#F2F7DE'/>
      </linearGradient>
    </defs>
    <rect width='1800' height='1350' fill='url(#pr_sky)'/>
    <circle cx='1460' cy='215' r='115' fill='#FFEDA0' opacity='0.45'/>
    <circle cx='1460' cy='215' r='82' fill='#FFE170'/>
    {cloud_svg(280, 185, 1.3)} {cloud_svg(1080, 155, 0.95)} {cloud_svg(1620, 315, 0.9)}
    <!-- Layered distant green hills -->
    <ellipse cx='420' cy='785' rx='720' ry='220' fill='#7DC796'/>
    <ellipse cx='1410' cy='795' rx='700' ry='220' fill='#94D594'/>
    <!-- Sunlit castle lawn -->
    <rect x='0' y='790' width='1800' height='560' fill='#BCE792'/>
    <ellipse cx='900' cy='830' rx='1020' ry='95' fill='#CAEBA1'/>
    <!-- Winding cobblestone carriage path -->
    <path d='M 845 785 C 845 890 1075 970 985 1125 C 925 1230 680 1280 560 1350 L 1060 1350 C 1130 1230 1185 1090 1110 955 C 1045 845 965 810 965 785 Z' fill='#FCE1B3' stroke='#DEC08D' stroke-width='5'/>
    <!-- Storybook Princess Castle -->
    <g>
      <ellipse cx='900' cy='795' rx='395' ry='36' fill='#70AA6B' opacity='0.35'/>
      <!-- Side towers -->
      <rect x='558' y='495' width='96' height='290' rx='10' fill='#FFF3DC' stroke='#D7B493' stroke-width='4'/>
      <rect x='1146' y='495' width='96' height='290' rx='10' fill='#FFF3DC' stroke='#D7B493' stroke-width='4'/>
      <!-- Inner lavender towers -->
      <rect x='676' y='370' width='108' height='415' rx='10' fill='#FFF0D4' stroke='#D7B493' stroke-width='4'/>
      <rect x='1016' y='370' width='108' height='415' rx='10' fill='#FFF0D4' stroke='#D7B493' stroke-width='4'/>
      <!-- Main curtain wall with crenellations -->
      <rect x='635' y='545' width='530' height='240' rx='12' fill='#FFE7C7' stroke='#D7B493' stroke-width='4'/>
      <rect x='832' y='295' width='136' height='490' rx='12' fill='#FFF5E1' stroke='#D7B493' stroke-width='4'/>
      <!-- Roof cones -->
      <polygon points='540,495 606,385 672,495' fill='#E57B92' stroke='#B85670' stroke-width='4'/>
      <polygon points='1128,495 1194,385 1260,495' fill='#E57B92' stroke='#B85670' stroke-width='4'/>
      <polygon points='658,370 730,260 802,370' fill='#9887DC' stroke='#6E5FB3' stroke-width='4'/>
      <polygon points='998,370 1070,260 1142,370' fill='#9887DC' stroke='#6E5FB3' stroke-width='4'/>
      <polygon points='810,295 900,185 990,295' fill='#E57B92' stroke='#B85670' stroke-width='4'/>
      {flags}
      <!-- Arched windows & heart castle door -->
      <path d='M816,785 L816,650 A84,84 0 0 1 984,650 L984,785 Z' fill='#9D6383' stroke='#FFF2DA' stroke-width='7'/>
      <path d='M900,722 C875,695 858,668 880,655 C892,648 900,662 900,662 C900,662 908,648 920,655 C942,668 925,695 900,722 Z' fill='#FFE170'/>
      <path d='M876,475 L876,415 A24,24 0 0 1 924,415 L924,475 Z' fill='#84BAE8' stroke='#FFD16F' stroke-width='5'/>
      <path d='M588,630 L588,585 A18,18 0 0 1 624,585 L624,630 Z' fill='#84BAE8' stroke='#FFD16F' stroke-width='4'/>
      <path d='M1176,630 L1176,585 A18,18 0 0 1 1212,585 L1212,630 Z' fill='#84BAE8' stroke='#FFD16F' stroke-width='4'/>
    </g>
    <!-- Dappled orchard trees framing the castle lawn -->
    {tree_svg(125, 620, 1.38)} {tree_svg(335, 685, 1.12)} {tree_svg(1465, 685, 1.12)} {tree_svg(1675, 620, 1.38)}
    <!-- Foreground flower hedges -->
    <ellipse cx='195' cy='1255' rx='290' ry='115' fill='#64B67D'/>
    <ellipse cx='1605' cy='1255' rx='290' ry='115' fill='#64B67D'/>
    {flowers}
    {butterfly_svg(445, 865, "#FFA5C6", 1.25, -14)} {butterfly_svg(1365, 855, "#FFE174", 1.25, 15)}
    """)


def scene_bakery() -> str:
    # 1800x1350 Sunlit Storybook Patisserie — striped awning, arched garden window, display counter, jar shelves
    stripes = "".join(
        f"<g>"
        f"<rect x='{i*150}' y='0' width='150' height='128' fill='{'#EB808C' if i%2==0 else '#FFF6E1'}'/>"
        f"<circle cx='{i*150+75}' cy='128' r='75' fill='{'#EB808C' if i%2==0 else '#FFF6E1'}'/>"
        f"</g>"
        for i in range(12)
    )
    counter_scallops = "".join(
        f"<circle cx='{i*150+75}' cy='840' r='75' fill='#EF8899'/>"
        for i in range(12)
    )
    jars = "".join(
        f"<g transform='translate({1070+col*132},{335+row*162})'>"
        f"<rect x='-44' y='-52' width='88' height='98' rx='18' fill='#FFFDF7' stroke='#B78366' stroke-width='4'/>"
        f"<rect x='-40' y='-64' width='80' height='22' rx='8' fill='#9E6852'/>"
        f"<rect x='-34' y='-32' width='68' height='64' rx='12' fill='{col_fill}'/>"
        f"<circle cx='0' cy='0' r='11' fill='#FFF8EE'/></g>"
        for row, row_cols in enumerate([("#8ED8CD", "#F6A9BB", "#FFE074", "#F28B8C"), ("#F6A9BB", "#FFE074", "#8ED8CD", "#B8A5EE")])
        for col, col_fill in enumerate(row_cols)
    )
    return html_wrap(1800, 1350, f"""
    <!-- Warm cream bakery wall with subtle vertical paneling -->
    <rect width='1800' height='780' fill='#FFF1D4'/>
    {''.join(f"<line x1='{x}' y1='0' x2='{x}' y2='780' stroke='#F3DFBA' stroke-width='4'/>" for x in range(120, 1800, 140))}
    <!-- Arched sunlit window looking out at garden -->
    <g transform='translate(430, 440)'>
      <path d='M-220,240 L-220,-65 A220,220 0 0 1 220,-65 L220,240 Z' fill='#AA725C' stroke='#855444' stroke-width='5'/>
      <path d='M-194,220 L-194,-60 A194,194 0 0 1 194,-60 L194,220 Z' fill='#A6E0F4'/>
      <circle cx='105' cy='-105' r='44' fill='#FFE174'/>
      <ellipse cx='-65' cy='-75' rx='66' ry='28' fill='#FFFDF8'/>
      <ellipse cx='-80' cy='-92' rx='40' ry='28' fill='#FFFDF8'/>
      <ellipse cx='0' cy='165' rx='215' ry='95' fill='#8FD093'/>
      <rect x='-8' y='-255' width='16' height='480' fill='#FFF2D8'/>
      <rect x='-198' y='36' width='396' height='16' fill='#FFF2D8'/>
      <rect x='-245' y='220' width='490' height='26' rx='10' fill='#C68A6B'/>
    </g>
    <!-- Honey-wood wall shelf with cookie & candy jars -->
    <rect x='975' y='245' width='590' height='415' rx='24' fill='#D79E75' stroke='#A87150' stroke-width='5'/>
    <rect x='998' y='268' width='544' height='370' rx='18' fill='#F3D5A8'/>
    {jars}
    <rect x='955' y='390' width='630' height='24' rx='10' fill='#AE7455'/>
    <rect x='955' y='552' width='630' height='24' rx='10' fill='#AE7455'/>
    <!-- Striped awning -->
    {stripes}
    <!-- Pastel wall clock -->
    <g transform='translate(815, 340)'>
      <circle cx='0' cy='0' r='74' fill='#C77F5E' stroke='#995C44' stroke-width='4'/>
      <circle cx='0' cy='0' r='60' fill='#FFF7E2'/>
      <line x1='0' y1='0' x2='0' y2='-34' stroke='#5D4858' stroke-width='7' stroke-linecap='round'/>
      <line x1='0' y1='0' x2='28' y2='10' stroke='#5D4858' stroke-width='7' stroke-linecap='round'/>
      <circle cx='0' cy='0' r='7' fill='#E57B92'/>
    </g>
    <!-- Mint wainscot & warm wooden bakery counter -->
    <rect x='0' y='770' width='1800' height='580' fill='#88CCC2'/>
    <rect x='0' y='715' width='1800' height='95' rx='12' fill='#F4BB7B' stroke='#BE7E56' stroke-width='5'/>
    <rect x='0' y='715' width='1800' height='26' fill='#FFE1A6'/>
    {counter_scallops}
    <!-- Pastry display case on front counter -->
    <g transform='translate(900, 1070)'>
      <rect x='-495' y='-135' width='990' height='265' rx='36' fill='#A66D5B' stroke='#7F4E42' stroke-width='5'/>
      <rect x='-472' y='-115' width='944' height='225' rx='26' fill='#98D2DF'/>
      <polygon points='-420,-105 -250,-105 -390,95 -460,95' fill='#FFFFFF' opacity='0.24'/>
      <polygon points='120,-105 260,-105 140,95 0,95' fill='#FFFFFF' opacity='0.20'/>
      <rect x='-465' y='64' width='930' height='22' rx='10' fill='#FFF3DC'/>
      <rect x='-155' y='-115' width='14' height='225' fill='#BD8369'/>
      <rect x='145' y='-115' width='14' height='225' fill='#BD8369'/>
    </g>
    <!-- Checkerboard warm floor trim -->
    <rect x='0' y='1255' width='1800' height='95' fill='#EBB682'/>
    """)


def unicorn_sunbeam_svg() -> str:
    return html_wrap(384, 384, f"""
    <!-- Adorable rounded Bluey-style Sunbeam Unicorn inside safe centered margin -->
    <g transform='translate(192, 206)'>
      <!-- Pastel flowing tail -->
      <path d='M 64 36 C 118 14, 146 62, 114 96 C 95 112, 72 95, 68 70 Z' fill='#C59CE8' stroke='#9C74C6' stroke-width='4'/>
      <path d='M 76 48 C 112 36, 128 66, 102 88' fill='none' stroke='#FFE070' stroke-width='10' stroke-linecap='round'/>
      <!-- Chubby cream pony body -->
      <ellipse cx='22' cy='46' rx='72' ry='54' fill='#FFF4DF' stroke='#DFC7A8' stroke-width='4'/>
      <!-- Rounded legs & lavender hooves -->
      <rect x='-28' y='72' width='26' height='44' rx='13' fill='#FFF4DF' stroke='#DFC7A8' stroke-width='3'/>
      <rect x='46' y='72' width='26' height='44' rx='13' fill='#FFF4DF' stroke='#DFC7A8' stroke-width='3'/>
      <rect x='-28' y='98' width='26' height='18' rx='9' fill='#B592D9'/>
      <rect x='46' y='98' width='26' height='18' rx='9' fill='#B592D9'/>
      <!-- Star cutie mark -->
      <path d='M 36 22 L 42 36 L 56 42 L 42 48 L 36 62 L 30 48 L 16 42 L 30 36 Z' fill='#FFD55A'/>
      <!-- Big round unicorn head -->
      <ellipse cx='-46' cy='-22' rx='66' ry='58' fill='#FFF4DF' stroke='#DFC7A8' stroke-width='4'/>
      <!-- Cute ear -->
      <path d='M -20 -68 L -4 -108 L 16 -64 Z' fill='#FFF4DF' stroke='#DFC7A8' stroke-width='4'/>
      <path d='M -12 -72 L -2 -96 L 8 -70 Z' fill='#F7B2C8'/>
      <!-- Golden spiral horn -->
      <path d='M -56 -72 L -36 -138 L -18 -72 Z' fill='#FFD866' stroke='#D9A13B' stroke-width='4' stroke-linejoin='round'/>
      <line x1='-49' y1='-92' x2='-25' y2='-96' stroke='#D9A13B' stroke-width='4' stroke-linecap='round'/>
      <line x1='-44' y1='-110' x2='-29' y2='-114' stroke='#D9A13B' stroke-width='4' stroke-linecap='round'/>
      <!-- Swirling lavender & buttercup mane -->
      <path d='M -82 -58 C -45 -98, 22 -86, 36 -22 C 42 12, 18 32, 0 18 C -10 -12, -26 -38, -82 -58 Z' fill='#B88EE0'/>
      <path d='M -78 -56 C -48 -78, -14 -72, 2 -48 C -22 -42, -48 -36, -78 -56 Z' fill='#F996B8'/>
      <path d='M -52 -56 C -30 -68, -6 -60, 4 -42' fill='none' stroke='#FFE070' stroke-width='8' stroke-linecap='round'/>
      <!-- Blush muzzle & adorable face -->
      <ellipse cx='-82' cy='-6' rx='34' ry='26' fill='#FAD2DC'/>
      <circle cx='-96' cy='-10' r='4.5' fill='#AD6D7E'/>
      <path d='M -86 4 Q -76 14 -64 4' fill='none' stroke='#6B4E5C' stroke-width='4.5' stroke-linecap='round'/>
      <circle cx='-46' cy='-28' r='11.5' fill='{INK}'/>
      <circle cx='-49' cy='-32' r='4.2' fill='#FFFFFF'/>
      <circle cx='-41' cy='-24' r='2.0' fill='#FFFFFF'/>
      <ellipse cx='-30' cy='-12' rx='11' ry='6.5' fill='#F28B9E' opacity='0.75'/>
    </g>
    """)


def unicorn_sleepy_svg() -> str:
    return html_wrap(384, 384, f"""
    <!-- Adorable curled-up Sleepy Unicorn inside safe centered margin -->
    <g transform='translate(192, 214)'>
      <!-- Lavender cloud cushion bed -->
      <ellipse cx='8' cy='46' rx='114' ry='48' fill='#CDBBE8' stroke='#A792CE' stroke-width='4'/>
      <!-- Curled sleeping pony body -->
      <ellipse cx='16' cy='26' rx='84' ry='50' fill='#FFF4DF' stroke='#DFC7A8' stroke-width='4'/>
      <!-- Tucked front hoof -->
      <ellipse cx='-18' cy='58' rx='36' ry='18' fill='#FFF0D4' stroke='#DFC7A8' stroke-width='4'/>
      <ellipse cx='10' cy='58' rx='14' ry='12' fill='#B592D9'/>
      <!-- Cozy pastel tail curled around -->
      <path d='M 80 10 C 122 10, 126 60, 72 64 C 46 66, 52 38, 76 32 Z' fill='#B88EE0' stroke='#9268BC' stroke-width='4'/>
      <!-- Head resting on hoof -->
      <ellipse cx='-52' cy='4' rx='60' ry='50' fill='#FFF4DF' stroke='#DFC7A8' stroke-width='4'/>
      <path d='M -38 -42 L -26 -84 L -6 -40 Z' fill='#FFF4DF' stroke='#DFC7A8' stroke-width='4'/>
      <path d='M -64 -38 L -52 -96 L -34 -40 Z' fill='#FFD866' stroke='#D9A13B' stroke-width='4' stroke-linejoin='round'/>
      <!-- Mane sweep -->
      <path d='M -82 -26 C -48 -62, 16 -52, 26 2 C 28 24, 8 34, -6 22 C -14 0, -32 -18, -82 -26 Z' fill='#B88EE0'/>
      <path d='M -78 -24 C -50 -46, -16 -42, -2 -22' fill='none' stroke='#F996B8' stroke-width='9' stroke-linecap='round'/>
      <!-- Closed peaceful sleepy eye & rose blush -->
      <ellipse cx='-84' cy='18' rx='30' ry='22' fill='#FAD2DC'/>
      <path d='M -60 -2 Q -46 12 -32 -2' fill='none' stroke='{INK}' stroke-width='5.5' stroke-linecap='round'/>
      <ellipse cx='-30' cy='14' rx='10' ry='6' fill='#F28B9E' opacity='0.75'/>
    </g>
    """)


def add_white_rim_and_render_cutout(raw_rgba: Image.Image) -> Image.Image:
    """Create crisp 384x384 die-cut sticker scaled cleanly into [346..366] inside 384x384."""
    bbox = raw_rgba.getbbox()
    assert bbox is not None
    cropped = raw_rgba.crop(bbox)
    cw, ch = cropped.size
    scale = 346.0 / max(1, max(cw, ch))
    nw, nh = max(1, int(round(cw * scale))), max(1, int(round(ch * scale)))
    resized = cropped.resize((nw, nh), Image.Resampling.LANCZOS)
    centered = Image.new("RGBA", (384, 384), (0, 0, 0, 0))
    centered.alpha_composite(resized, ((384 - nw) // 2, (384 - nh) // 2))
    alpha = centered.getchannel("A")
    # Circular dilation 8px strictly inside 384x384 safe frame
    out = Image.new("L", (384, 384), 0)
    steps = 24
    for i in range(steps):
        a = 2 * math.pi * i / steps
        dx, dy = int(round(math.cos(a) * 8)), int(round(math.sin(a) * 8))
        sh = ImageChops.offset(alpha, dx, dy)
        out = ImageChops.lighter(out, sh)
    mask = out.filter(ImageFilter.GaussianBlur(0.9)).point(lambda p: 255 if p > 68 else int(p * 3.0))
    rim = Image.new("RGBA", (384, 384), (255, 255, 255, 255))
    rim.putalpha(mask)
    rim.alpha_composite(centered)
    return rim


def apply_puffy_vinyl_in_place(rgba: Image.Image, preserve_alpha: bool = True, dense_light: bool = False) -> Image.Image:
    """Upgrade a 384x384 sticker with crisp 3D glossy puffy vinyl thickness & dome sheen,
    strictly inside its existing silhouette (preserving exact alpha if preserve_alpha=True).
    """
    src = lift_near_black_rgba(rgba.convert("RGBA"))
    w, h = src.size
    a = src.getchannel("A")
    bbox = a.getbbox()
    if bbox is None:
        return src
    x0, y0, x1, y1 = bbox
    bw, bh = max(1, x1 - x0), max(1, y1 - y0)

    # 1. Crisp white vinyl outer rim brightening + subtle bottom-right 3D foam bevel inside the silhouette
    # Inner artwork mask ~9px inside cut border
    inner_art = a.filter(ImageFilter.MinFilter(17))
    border_band = ImageChops.subtract(a, inner_art)
    # Only brighten near-white paper border pixels so artworks without wide white rims aren't washed out
    r_ch, g_ch, b_ch, _ = src.split()
    min_rgb = ImageChops.darker(ImageChops.darker(r_ch, g_ch), b_ch)
    light_mask = min_rgb.point(lambda v: 255 if v >= 212 else 0)
    white_rim_mask = ImageChops.multiply(border_band, light_mask)

    white_layer = Image.new("RGBA", (w, h), (255, 255, 255, 255))
    white_layer.putalpha(white_rim_mask)
    out = Image.alpha_composite(src, white_layer)

    # Subtle 3D foam edge bevel tucked strictly inside the bottom-right 2.5px of the existing alpha
    sh_a = ImageChops.offset(a, -3, -4)
    ImageDraw.Draw(sh_a).rectangle((w - 3, 0, w - 1, h - 1), fill=0)
    ImageDraw.Draw(sh_a).rectangle((0, h - 4, w - 1, h - 1), fill=0)
    lip_band = ImageChops.multiply(ImageChops.subtract(a, sh_a), light_mask)
    lip_band = lip_band.point(lambda v: int(v * (0.45 if dense_light else 0.72)))
    lip_layer = Image.new("RGBA", (w, h), (196, 178, 214, 255))
    lip_layer.putalpha(lip_band)
    out = Image.alpha_composite(out, lip_layer)

    # 2. Inner 3D Pillow-Dome Bevel + Warm Bounce + Specular Sheen strictly inside artwork ink
    dome_clip = a.filter(ImageFilter.MinFilter(7))
    sh_in = ImageChops.offset(dome_clip, -5, -6)
    ImageDraw.Draw(sh_in).rectangle((w - 5, 0, w - 1, h - 1), fill=0)
    ImageDraw.Draw(sh_in).rectangle((0, h - 6, w - 1, h - 1), fill=0)
    lower_bevel = ImageChops.subtract(dome_clip, sh_in).filter(ImageFilter.GaussianBlur(4.0))
    lower_bevel = ImageChops.multiply(lower_bevel, dome_clip)
    bevel_strength = 0.12 if dense_light else 0.20
    lower_bevel = lower_bevel.point(lambda p: int(p * bevel_strength))
    shade_layer = Image.new("RGBA", (w, h), (76, 46, 94, 255))
    shade_layer.putalpha(lower_bevel)
    out = Image.alpha_composite(out, shade_layer)

    # Broad upper-left glossy vinyl pillow dome glow
    dome = Image.new("L", (w, h), 0)
    dpen = ImageDraw.Draw(dome)
    dpen.ellipse((x0 + bw * 0.10, y0 + bh * 0.06, x0 + bw * 0.80, y0 + bh * 0.46),
                 fill=(44 if dense_light else 88))
    dome = ImageChops.multiply(dome.filter(ImageFilter.GaussianBlur(max(4, min(14, bw * 0.06)))), dome_clip)
    dome_layer = Image.new("RGBA", (w, h), (255, 253, 249, 255))
    dome_layer.putalpha(dome)
    out = Image.alpha_composite(out, dome_layer)

    # Crisp curved glossy vinyl specular streak + catchlight dot
    if bw > 24 and bh > 24:
        spec = Image.new("L", (w, h), 0)
        spen = ImageDraw.Draw(spec)
        arc_w = max(3, int(round(min(bw, bh) * 0.028)))
        spen.arc((x0 + bw * 0.12, y0 + bh * 0.09, x0 + bw * 0.86, y0 + bh * 0.72),
                 202, 254, fill=(105 if dense_light else 210), width=arc_w)
        spen.arc((x0 + bw * 0.16, y0 + bh * 0.12, x0 + bw * 0.82, y0 + bh * 0.68),
                 264, 275, fill=(120 if dense_light else 232), width=arc_w)
        spec_clip = a.filter(ImageFilter.MinFilter(13))
        spec = ImageChops.multiply(spec.filter(ImageFilter.GaussianBlur(0.9)), spec_clip)
        spec_layer = Image.new("RGBA", (w, h), (255, 255, 255, 255))
        spec_layer.putalpha(spec)
        out = Image.alpha_composite(out, spec_layer)

    if preserve_alpha:
        r2, g2, b2, _ = out.split()
        out = Image.merge("RGBA", (r2, g2, b2, a))
    return lift_near_black_rgba(out)


def main() -> None:
    import sys
    only_unicorns = "--only-unicorns" in sys.argv
    grain = make_paper_grain_tile()
    catalog = json.loads((PUFFY_RES / "catalog.json").read_text(encoding="utf8"))

    # 1. Render 5 upgraded dense Bluey scenes + 2 unicorn stickers via Chrome SVG2
    with sync_playwright() as pw:
        browser = pw.chromium.launch(
            executable_path="/usr/bin/google-chrome",
            args=["--no-sandbox", "--disable-gpu", "--disable-dev-shm-usage"],
        )
        if not only_unicorns:
            spage = browser.new_page(viewport={"width": 1800, "height": 1350}, device_scale_factor=1)
            scene_builders = {
                "unicorn-cloud": scene_unicorn_cloud,
                "princess-garden": scene_princess_garden,
                "unicorn": scene_unicorn,
                "princess": scene_princess,
                "bakery": scene_bakery,
            }
            for bid, fn in scene_builders.items():
                spage.set_content(fn(), wait_until="load")
                png = spage.screenshot(type="png")
                im = Image.open(io.BytesIO(png)).convert("RGB")
                im = apply_paper_grain_rgb(im, grain, strength=0.11)
                dst = PUFFY_RES / bid / "scene.png"
                im.save(dst, "PNG", optimize=True)
                print(f"Upgraded scene {dst.relative_to(ROOT)} -> {im.size}, {dst.stat().st_size // 1024} KB")

        upage = browser.new_page(viewport={"width": 384, "height": 384}, device_scale_factor=1)
        for fname, fn in (("sunbeam-unicorn.png", unicorn_sunbeam_svg), ("sleepy-unicorn.png", unicorn_sleepy_svg)):
            upage.set_content(fn(), wait_until="load")
            png = upage.screenshot(type="png", omit_background=True)
            raw = Image.open(io.BytesIO(png)).convert("RGBA")
            cut = add_white_rim_and_render_cutout(raw)
            if only_unicorns:
                cut = apply_puffy_vinyl_in_place(cut, preserve_alpha=True, dense_light=False)
            dst = PUFFY_RES / "unicorn-cloud" / fname
            cut.save(dst, "PNG", optimize=True)
            print(f"Redrew unicorn {dst.relative_to(ROOT)} -> {cut.size}, bbox={cut.getbbox()}, {dst.stat().st_size // 1024} KB")

        browser.close()

    if only_unicorns:
        return

    # 2. Polish dense scenes and studio stage plates for zero near-black
    for bid in ("fern-brook", "bonbon-salon", "sun-court", "moon-court"):
        p = PUFFY_RES / bid / "scene.png"
        im = lift_near_black_rgb(Image.open(p))
        im.save(p, "PNG", optimize=True)
    for court in ("sun-court", "moon-court", "rose-court"):
        cdir = PUFFY_RES / "stages" / court
        for name in ("dressing.png", "stage.png"):
            p = cdir / name
            if p.exists():
                im = lift_near_black_rgb(Image.open(p))
                im.save(p, "PNG", optimize=True)
        bp = cdir / "base.png"
        if bp.exists():
            lift_near_black_rgba(Image.open(bp)).save(bp, "PNG", optimize=True)

    # 3. Apply unified 3D glossy puffy vinyl finish to ALL stickers (preserving exact alpha masks)
    dense_ids = {"fern-brook", "bonbon-salon", "sun-court", "moon-court"}
    upgraded_count = 0
    for board in catalog["boards"]:
        is_dense = board["id"] in dense_ids
        for st in board["stickers"]:
            p = PUFFY_RES / st["image"]
            im = Image.open(p).convert("RGBA")
            out = apply_puffy_vinyl_in_place(im, preserve_alpha=True, dense_light=is_dense)
            out.save(p, "PNG", optimize=True)
            upgraded_count += 1

    # Studio wardrobe pieces
    for court in ("sun-court", "moon-court", "rose-court"):
        for slot in range(12, 18):
            p = PUFFY_RES / "stages" / court / "wardrobe" / f"{slot}.png"
            if p.exists():
                im = Image.open(p).convert("RGBA")
                out = apply_puffy_vinyl_in_place(im, preserve_alpha=True, dense_light=True)
                out.save(p, "PNG", optimize=True)
                upgraded_count += 1

    print(f"Upgraded {upgraded_count} stickers with unified 3D glossy puffy vinyl finish.")


if __name__ == "__main__":
    main()
