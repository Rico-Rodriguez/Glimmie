#!/usr/bin/env python3
"""Build AAA Felt Board tactile matte wool-felt assets via Chrome SVG2 + PIL wool-fiber engine.

Outputs to App/Resources/Games/FeltBoard/:
- 6 dense, saturated 2x Retina (2048x1536 RGB) layered wool-felt diorama boards
  (princess, unicorn, mermaid, fairy, bakery, aquarium)
- 24 crisp 4x Retina (512x512 RGBA) hand-stitched matte wool-felt appliqué cutouts
- 1 oatmeal heathered wool-felt swatch tray backing (512x1536 RGB)

Strictly matte wool-felt craft (visible heathered wool fibers, blanket/running embroidery stitches,
soft 2mm cloth-ply shadows, zero glossy shine, zero sticker-peel look, zero near-black pixels).
"""
from __future__ import annotations

import io
import math
import random
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter
from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "App/Resources/Games/FeltBoard"
OUT.mkdir(parents=True, exist_ok=True)


def make_wool_fiber_tile(size: int = 256, seed: int = 42) -> tuple[Image.Image, Image.Image]:
    """Generate a seamless tileable heathered wool-felt fiber texture (light & dark filament maps)."""
    rng = random.Random(seed)
    light = Image.new("L", (size, size), 128)
    draw = ImageDraw.Draw(light)

    # Soft mottled wool heather blotches
    for _ in range(280):
        x = rng.randint(0, size - 1)
        y = rng.randint(0, size - 1)
        r = rng.randint(6, 22)
        v = rng.randint(114, 144)
        for dx in (-size, 0, size):
            for dy in (-size, 0, size):
                draw.ellipse((x + dx - r, y + dy - r, x + dx + r, y + dy + r), fill=v)
    light = light.filter(ImageFilter.GaussianBlur(radius=4))
    draw = ImageDraw.Draw(light)

    # Fine multi-directional wool filaments (short curved-looking hair-fibers)
    for _ in range(3600):
        x = rng.uniform(0, size)
        y = rng.uniform(0, size)
        ang = rng.uniform(0, math.pi * 2)
        length = rng.uniform(4.5, 13.5)
        x2 = x + math.cos(ang) * length
        y2 = y + math.sin(ang) * length
        v = rng.choice([94, 102, 108, 148, 156, 166])
        for dx in (-size, 0, size):
            for dy in (-size, 0, size):
                if -20 <= x + dx <= size + 20 and -20 <= y + dy <= size + 20:
                    draw.line((x + dx, y + dy, x2 + dx, y2 + dy), fill=v, width=1)

    # Subtle woven cross-felt grain
    weave = light.filter(ImageFilter.GaussianBlur(radius=0.55))
    return weave, light


WOOL_TILE, _ = make_wool_fiber_tile(256, seed=108)


def apply_wool_felt_texture_rgb(img: Image.Image, strength: float = 0.24) -> Image.Image:
    """Blend authentic matte wool-felt fibers across an RGB board and guarantee 0 near-black."""
    rgb = img.convert("RGB")
    w, h = rgb.size
    tile_w, tile_h = WOOL_TILE.size
    tiled = Image.new("L", (w, h))
    for ty in range(0, h, tile_h):
        for tx in range(0, w, tile_w):
            tiled.paste(WOOL_TILE, (tx, ty))

    # Overlay wool fiber brightness delta cleanly onto RGB
    px = rgb.load()
    tpx = tiled.load()
    for y in range(h):
        for x in range(w):
            r, g, b = px[x, y]
            d = int((tpx[x, y] - 128) * strength * 1.45)
            nr = max(42, min(252, r + d))
            ng = max(38, min(250, g + d))
            nb = max(36, min(248, b + int(d * 0.92)))
            px[x, y] = (nr, ng, nb)
    return rgb


def apply_wool_felt_texture_rgba(img: Image.Image, strength: float = 0.28) -> Image.Image:
    """Apply rich matte wool-felt fibers inside the cutout alpha and guarantee 0 near-black."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
    tile_w, tile_h = WOOL_TILE.size
    tiled = Image.new("L", (w, h))
    for ty in range(0, h, tile_h):
        for tx in range(0, w, tile_w):
            tiled.paste(WOOL_TILE, (tx, ty))

    px = rgba.load()
    tpx = tiled.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 12:
                continue
            d = int((tpx[x, y] - 128) * strength * 1.55)
            nr = max(46, min(252, r + d))
            ng = max(40, min(250, g + d))
            nb = max(38, min(248, b + int(d * 0.92)))
            px[x, y] = (nr, ng, nb, a)
    return rgba


COMMON_DEFS = """
  <defs>
    <!-- Soft matte 2mm wool-felt ply drop shadow (zero gloss) -->
    <filter id="feltPly" x="-12%" y="-12%" width="128%" height="128%">
      <feDropShadow dx="0" dy="5" stdDeviation="4.5" flood-color="#584139" flood-opacity="0.24"/>
    </filter>
    <filter id="feltPlyBig" x="-12%" y="-12%" width="128%" height="128%">
      <feDropShadow dx="0" dy="8" stdDeviation="7" flood-color="#553F38" flood-opacity="0.26"/>
    </filter>
    <filter id="feltEdge" x="-8%" y="-8%" width="116%" height="116%">
      <feTurbulence type="fractalNoise" baseFrequency="0.18" numOctaves="2" seed="3" result="f"/>
      <feDisplacementMap in="SourceGraphic" in2="f" scale="2.2" xChannelSelector="R" yChannelSelector="G"/>
    </filter>
    <filter id="cutoutWool" x="-15%" y="-15%" width="130%" height="130%">
      <feTurbulence type="fractalNoise" baseFrequency="0.14" numOctaves="2" seed="5" result="fuzz"/>
      <feDisplacementMap in="SourceGraphic" in2="fuzz" scale="2.4" xChannelSelector="R" yChannelSelector="G" result="fuzzy"/>
      <feDropShadow in="fuzzy" dx="0" dy="7" stdDeviation="5.5" flood-color="#523C34" flood-opacity="0.28"/>
    </filter>
  </defs>
"""

STITCH_CREAM = 'fill="none" stroke="#FAF2E1" stroke-width="5.5" stroke-dasharray="16 12" stroke-linecap="round"'
STITCH_GOLD = 'fill="none" stroke="#F6D57A" stroke-width="5" stroke-dasharray="14 11" stroke-linecap="round"'
STITCH_ROSE = 'fill="none" stroke="#E08B9F" stroke-width="5" stroke-dasharray="14 11" stroke-linecap="round"'
STITCH_FINE = 'fill="none" stroke="#FAF2E1" stroke-width="4.5" stroke-dasharray="11 9" stroke-linecap="round"'
OUTLINE = 'stroke="#6A4E45" stroke-width="5.5" stroke-linejoin="round" stroke-linecap="round"'


def wrap_board_svg(body: str, bg: str = "#F2D5DD", script: str = "") -> str:
    return f"""<!DOCTYPE html>
<html><head><meta charset="utf-8"><style>
html, body {{ margin:0; padding:0; width:2048px; height:1536px; overflow:hidden; background:{bg}; }}
svg {{ display:block; width:2048px; height:1536px; }}
</style></head><body>
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 2048 1536" width="2048" height="1536">
{COMMON_DEFS}
{body}
<!-- Outer handcrafted blanket-stitch board border -->
<rect x="26" y="26" width="1996" height="1484" rx="34" fill="none" stroke="#FAF2E1" stroke-width="6" stroke-dasharray="22 15" stroke-linecap="round" opacity="0.88"/>
</svg>
<script>
(() => {{
const NS = "http://www.w3.org/2000/svg";
function el(tag, attrs, parent) {{
  const n = document.createElementNS(NS, tag);
  for (const [k, v] of Object.entries(attrs)) n.setAttribute(k, v);
  if (parent) parent.appendChild(n);
  return n;
}}
{script}
}})();
</script>
</body></html>"""


def board_princess_svg() -> str:
    body = f"""
    <!-- Rich Dusty Rose Felt Wall with Diamond Quilted Stitching -->
    <rect width="2048" height="1536" fill="#E8B9C7"/>
    <g id="quilt" opacity="0.34"></g>

    <!-- Twin Arched Castle Windows looking out to Sunny Kingdom Hills -->
    <g filter="url(#feltPlyBig)">
      <!-- Left Arch Frame -->
      <path d="M108 1090 L108 420 A250 250 0 0 1 608 420 L608 1090 Z" fill="#C98A9E" {OUTLINE}/>
      <path d="M148 1090 L148 430 A210 210 0 0 1 568 430 L568 1090 Z" fill="#9ED7E6" {OUTLINE}/>
      <!-- Window sky clouds & distant green hills & tiny turret -->
      <clipPath id="winL"><path d="M150 1088 L150 432 A208 208 0 0 1 566 432 L566 1088 Z"/></clipPath>
      <g clip-path="url(#winL)">
        <path d="M140 850 Q280 760 410 830 T600 800 L600 1095 L140 1095 Z" fill="#8CC48A" {OUTLINE}/>
        <path d="M140 940 Q320 875 580 940 L580 1095 L140 1095 Z" fill="#73B277" {OUTLINE}/>
        <path d="M150 946 Q320 890 570 948" {STITCH_CREAM}/>
        <!-- Fluffy felt cloud -->
        <path d="M220 495 C220 462 252 448 282 456 C302 420 364 420 386 454 C418 446 452 466 452 495 C452 514 436 524 414 524 L254 524 C232 524 220 512 220 495 Z" fill="#FAF2E4" {OUTLINE}/>
        <path d="M238 498 L434 498" {STITCH_FINE}/>
        <!-- Window Mullions -->
        <rect x="348" y="210" width="20" height="880" fill="#F2DEC6" {OUTLINE}/>
        <rect x="148" y="655" width="420" height="20" fill="#F2DEC6" {OUTLINE}/>
      </g>
      <!-- Left Velvet-Matte Draped Felt Curtains -->
      <path d="M126 1088 Q232 820 198 370 L118 370 L118 1088 Z" fill="#B86684" {OUTLINE}/>
      <path d="M136 1070 Q212 820 182 390" {STITCH_GOLD}/>
      <rect x="116" y="745" width="90" height="24" rx="12" fill="#F2C864" {OUTLINE}/>

      <!-- Right Arch Frame -->
      <path d="M1440 1090 L1440 420 A250 250 0 0 1 1940 420 L1940 1090 Z" fill="#C98A9E" {OUTLINE}/>
      <path d="M1480 1090 L1480 430 A210 210 0 0 1 1900 430 L1900 1090 Z" fill="#9ED7E6" {OUTLINE}/>
      <clipPath id="winR"><path d="M1482 1088 L1482 432 A208 208 0 0 1 1898 432 L1898 1088 Z"/></clipPath>
      <g clip-path="url(#winR)">
        <path d="M1470 845 Q1630 765 1775 825 T1920 800 L1920 1095 L1470 1095 Z" fill="#8CC48A" {OUTLINE}/>
        <path d="M1470 945 Q1690 880 1910 945 L1910 1095 L1470 1095 Z" fill="#73B277" {OUTLINE}/>
        <path d="M1480 950 Q1690 894 1905 952" {STITCH_CREAM}/>
        <circle cx="1790" cy="360" r="56" fill="#F9D56E" {OUTLINE}/>
        <path d="M1535 510 C1535 480 1564 466 1592 474 C1610 442 1666 442 1686 472 C1714 466 1744 484 1744 510 C1744 528 1728 536 1708 536 L1566 536 C1546 536 1535 526 1535 510 Z" fill="#FAF2E4" {OUTLINE}/>
        <rect x="1680" y="210" width="20" height="880" fill="#F2DEC6" {OUTLINE}/>
        <rect x="1480" y="655" width="420" height="20" fill="#F2DEC6" {OUTLINE}/>
      </g>
      <path d="M1922 1088 Q1816 820 1850 370 L1930 370 L1930 1088 Z" fill="#B86684" {OUTLINE}/>
      <path d="M1912 1070 Q1836 820 1866 390" {STITCH_GOLD}/>
      <rect x="1842" y="745" width="90" height="24" rx="12" fill="#F2C864" {OUTLINE}/>
    </g>

    <!-- Central Royal Tapestry Alcove with Pillars, Swag Canopy & Embroidered Crest -->
    <g filter="url(#feltPlyBig)">
      <!-- Tapestry Backing -->
      <rect x="708" y="185" width="632" height="905" rx="22" fill="#D98CA8" {OUTLINE}/>
      <rect x="734" y="210" width="580" height="855" rx="14" {STITCH_GOLD}/>
      <!-- Hanging Royal Banner Shield -->
      <path d="M894 420 L1154 420 L1154 715 L1024 815 L894 715 Z" fill="#FAF0DF" {OUTLINE}/>
      <path d="M916 442 L1132 442 L1132 702 L1024 786 L916 702 Z" {STITCH_ROSE}/>
      <circle cx="1024" cy="590" r="88" fill="#F4C765" {OUTLINE}/>
      <circle cx="1024" cy="590" r="72" {STITCH_CREAM}/>
      <!-- Stitched Crown Star inside Medallion -->
      <path d="M1024 530 L1042 572 L1088 576 L1052 605 L1063 649 L1024 625 L985 649 L996 605 L960 576 L1006 572 Z" fill="#E87D9A" {OUTLINE}/>

      <!-- Warm Honey-Stone Stitched Castle Columns -->
      <rect x="646" y="148" width="112" height="942" rx="18" fill="#E8BE96" {OUTLINE}/>
      <line x1="702" y1="185" x2="702" y2="1065" {STITCH_CREAM}/>
      <rect x="628" y="132" width="148" height="44" rx="14" fill="#F2CFA8" {OUTLINE}/>
      <rect x="1290" y="148" width="112" height="942" rx="18" fill="#E8BE96" {OUTLINE}/>
      <line x1="1346" y1="185" x2="1346" y2="1065" {STITCH_CREAM}/>
      <rect x="1272" y="132" width="148" height="44" rx="14" fill="#F2CFA8" {OUTLINE}/>

      <!-- Draped Canopy Swag & Colorful Wool Bunting -->
      <path d="M652 215 Q1024 395 1396 215 L1396 150 L652 150 Z" fill="#C46B8E" {OUTLINE}/>
      <path d="M684 226 Q1024 365 1364 226" {STITCH_GOLD}/>
      <g id="bunting"></g>
    </g>

    <!-- Warm Terracotta-Blush Felt Castle Floor -->
    <g filter="url(#feltPlyBig)">
      <rect x="0" y="1084" width="2048" height="452" fill="#D9A49A" {OUTLINE}/>
      <line x1="20" y1="1108" x2="2028" y2="1108" {STITCH_CREAM}/>
      <!-- Plush Braided Golden Hearth Rug -->
      <ellipse cx="1024" cy="1318" rx="685" ry="172" fill="#F0C76E" {OUTLINE}/>
      <ellipse cx="1024" cy="1318" rx="642" ry="148" {STITCH_CREAM}/>
      <ellipse cx="1024" cy="1318" rx="575" ry="122" fill="#F8DF9D" {OUTLINE}/>
      <ellipse cx="1024" cy="1318" rx="535" ry="102" {STITCH_ROSE}/>
      <ellipse cx="1024" cy="1318" rx="445" ry="74" fill="#FCECC2"/>
    </g>

    <!-- Potted Stitched Rose Bushes & Floor Blossoms -->
    <g id="roses" filter="url(#feltPly)"></g>
    """
    script = """
    // Quilted wall diamond embroidery
    const qg = document.getElementById("quilt");
    for (let x = -1536; x < 2400; x += 140) {
      el("line", {x1:x, y1:0, x2:x+1100, y2:1100, stroke:"#FAF0E0", "stroke-width":"3", "stroke-dasharray":"10 12"}, qg);
      el("line", {x1:x+1100, y1:0, x2:x, y2:1100, stroke:"#FAF0E0", "stroke-width":"3", "stroke-dasharray":"10 12"}, qg);
    }
    // Bunting pennants
    const bg = document.getElementById("bunting");
    const bCols = ["#F5CE62","#E67C96","#7BC7CF","#B58FD6","#F2A56B","#E67C96","#F5CE62","#7BC7CF"];
    for (let i = 0; i < 8; i++) {
      const t = (i + 0.5) / 8;
      const x = 678 + t * 692;
      const y = 220 + Math.sin(t * Math.PI) * 115;
      el("polygon", {points:`${x-40},${y-8} ${x+40},${y-8} ${x},${y+84}`, fill:bCols[i], stroke:"#6A4E45", "stroke-width":"5", "stroke-linejoin":"round"}, bg);
      el("line", {x1:x-22, y1:y+12, x2:x, y2:y+62, stroke:"#FAF2E1", "stroke-width":"3.5", "stroke-dasharray":"8 7"}, bg);
    }
    // Potted rose topiaries on left and right
    const rg = document.getElementById("roses");
    for (const px of [215, 1833]) {
      el("polygon", {points:`${px-65},1055 ${px+65},1055 ${px+48},1195 ${px-48},1195`, fill:"#D9886A", stroke:"#6A4E45", "stroke-width":"5.5", "stroke-linejoin":"round"}, rg);
      el("rect", {x:px-76, y:1032, width:152, height:34, rx:12, fill:"#E69D7F", stroke:"#6A4E45", "stroke-width":"5.5"}, rg);
      el("circle", {cx:px, cy:940, r:108, fill:"#73B47C", stroke:"#6A4E45", "stroke-width":"5.5"}, rg);
      el("circle", {cx:px, cy:940, r:92, fill:"none", stroke:"#FAF2E1", "stroke-width":"4", "stroke-dasharray":"12 10"}, rg);
      for (const [dx,dy,c] of [[-42,-30,"#E67692"],[38,-22,"#F4A2B6"],[0,25,"#E67692"],[-32,42,"#F5CE62"],[44,34,"#E67692"]]) {
        el("circle", {cx:px+dx, cy:940+dy, r:26, fill:c, stroke:"#6A4E45", "stroke-width":"4.5"}, rg);
        el("path", {d:`M${px+dx-10} ${940+dy} A10 10 0 1 1 ${px+dx+10} ${940+dy}`, fill:"none", stroke:"#FAF2E1", "stroke-width":"3.5"}, rg);
      }
    }
    """
    return wrap_board_svg(body, "#E8B9C7", script)


def board_unicorn_svg() -> str:
    body = f"""
    <!-- Saturated Sky-Blue Heathered Wool Sky -->
    <rect width="2048" height="1536" fill="#A9D8EE"/>
    <g id="skyStars" filter="url(#feltPly)"></g>

    <!-- Giant 6-Band Hand-Stitched Wool Rainbow -->
    <g filter="url(#feltPlyBig)">
      <path d="M230 1040 A794 794 0 0 1 1818 1040" fill="none" stroke="#E9757D" stroke-width="76" stroke-linecap="round"/>
      <path d="M294 1040 A730 730 0 0 1 1754 1040" fill="none" stroke="#F4A564" stroke-width="74" stroke-linecap="round"/>
      <path d="M358 1040 A666 666 0 0 1 1690 1040" fill="none" stroke="#F7D563" stroke-width="74" stroke-linecap="round"/>
      <path d="M422 1040 A602 602 0 0 1 1626 1040" fill="none" stroke="#7CC88F" stroke-width="74" stroke-linecap="round"/>
      <path d="M486 1040 A538 538 0 0 1 1562 1040" fill="none" stroke="#6FB6E3" stroke-width="74" stroke-linecap="round"/>
      <path d="M550 1040 A474 474 0 0 1 1498 1040" fill="none" stroke="#B68FD9" stroke-width="74" stroke-linecap="round"/>
      <!-- Running stitches along every rainbow seam -->
      <path d="M262 1040 A762 762 0 0 1 1786 1040" {STITCH_CREAM}/>
      <path d="M390 1040 A634 634 0 0 1 1658 1040" {STITCH_CREAM}/>
      <path d="M518 1040 A506 506 0 0 1 1530 1040" {STITCH_CREAM}/>
    </g>

    <!-- Fluffy Layered Stitched Wool Clouds -->
    <g filter="url(#feltPlyBig)" fill="#FAF3E6" {OUTLINE}>
      <path d="M110 920 C110 835 182 795 256 818 C295 732 428 730 475 812 C552 795 628 842 628 920 C628 972 586 995 530 995 L195 995 C144 995 110 966 110 920 Z"/>
      <path d="M1420 920 C1420 835 1492 795 1566 818 C1605 732 1738 730 1785 812 C1862 795 1938 842 1938 920 C1938 972 1896 995 1840 995 L1505 995 C1454 995 1420 966 1420 920 Z"/>
      <path d="M150 320 C150 262 204 238 256 254 C290 194 388 194 422 250 C474 238 528 272 528 320 C528 354 498 370 462 370 L212 370 C174 370 150 350 150 320 Z"/>
      <path d="M1530 285 C1530 232 1578 212 1624 224 C1656 172 1742 172 1774 222 C1820 212 1868 242 1868 285 C1868 316 1842 330 1808 330 L1586 330 C1552 330 1530 312 1530 285 Z"/>
    </g>
    <g {STITCH_ROSE} opacity="0.65">
      <path d="M152 935 L588 935"/>
      <path d="M1462 935 L1898 935"/>
    </g>

    <!-- Cozy Stitched Pasture Fence in Midground -->
    <g id="fence" filter="url(#feltPly)"></g>

    <!-- Three Lush Layered Wool-Felt Rolling Hills -->
    <g filter="url(#feltPlyBig)">
      <path d="M-30 985 Q460 825 1040 950 T2080 885 L2080 1560 L-30 1560 Z" fill="#92CC86" {OUTLINE}/>
      <path d="M-20 1012 Q460 855 1040 976 T2070 912" {STITCH_CREAM}/>
      <path d="M-30 1125 Q540 995 1120 1110 T2080 1065 L2080 1560 L-30 1560 Z" fill="#77B977" {OUTLINE}/>
      <path d="M-20 1152 Q540 1024 1120 1138 T2070 1094" {STITCH_CREAM}/>
      <path d="M-30 1310 Q660 1210 1340 1315 T2080 1275 L2080 1560 L-30 1560 Z" fill="#63A86C" {OUTLINE}/>
      <path d="M-20 1336 Q660 1236 1340 1342 T2070 1302" {STITCH_CREAM}/>
    </g>

    <!-- Embroidered Meadow Wildflowers & Clover Patches -->
    <g id="meadowFlowers" filter="url(#feltPly)"></g>
    """
    script = """
    const sg = document.getElementById("skyStars");
    const stars = [[145,155,34],[660,150,28],[1024,115,38],[1390,148,30],[1915,155,32],[845,250,22],[1215,245,24],[118,525,24],[1925,525,26]];
    for (const [x,y,r] of stars) {
      let pts = [];
      for (let i=0;i<10;i++) {
        const a = -Math.PI/2 + i*Math.PI/5;
        const rad = (i%2===0) ? r : r*0.46;
        pts.push(`${(x+Math.cos(a)*rad).toFixed(1)},${(y+Math.sin(a)*rad).toFixed(1)}`);
      }
      el("polygon", {points:pts.join(" "), fill:"#F9D86B", stroke:"#6A4E45", "stroke-width":"4.5", "stroke-linejoin":"round"}, sg);
      el("circle", {cx:x, cy:y, r:r*0.2, fill:"#FAF2E1"}, sg);
    }
    const fg = document.getElementById("fence");
    el("rect", {x:620, y:885, width:808, height:22, rx:8, fill:"#F3E5CE", stroke:"#6A4E45", "stroke-width":"4.5"}, fg);
    el("rect", {x:620, y:935, width:808, height:22, rx:8, fill:"#F3E5CE", stroke:"#6A4E45", "stroke-width":"4.5"}, fg);
    for (let x=645; x<=1405; x+=84) {
      el("path", {d:`M${x} 995 L${x} 855 L${x+18} 832 L${x+36} 855 L${x+36} 995 Z`, fill:"#FAF0DF", stroke:"#6A4E45", "stroke-width":"4.5", "stroke-linejoin":"round"}, fg);
    }
    const mfg = document.getElementById("meadowFlowers");
    const flowers = [
      [185,1180,"#F496B0",1.15],[360,1275,"#F8D96B",1.2],[545,1165,"#C69CE3",1.05],
      [785,1355,"#FAF0DF",1.25],[1045,1235,"#F496B0",1.1],[1295,1375,"#F8D96B",1.2],
      [1520,1215,"#C69CE3",1.1],[1735,1330,"#F496B0",1.25],[1885,1190,"#FAF0DF",1.1],
      [255,1425,"#F6A472",1.2],[1015,1435,"#C69CE3",1.15],[1615,1445,"#F8D96B",1.15]
    ];
    for (const [x,y,col,s] of flowers) {
      el("ellipse", {cx:x-22*s, cy:y+24*s, rx:20*s, ry:10*s, fill:"#4D925D", stroke:"#6A4E45", "stroke-width":"3.5", transform:`rotate(-25 ${x-22*s} ${y+24*s})`}, mfg);
      el("ellipse", {cx:x+22*s, cy:y+24*s, rx:20*s, ry:10*s, fill:"#4D925D", stroke:"#6A4E45", "stroke-width":"3.5", transform:`rotate(25 ${x+22*s} ${y+24*s})`}, mfg);
      for (let i=0;i<5;i++) {
        const a = i*Math.PI*2/5;
        el("circle", {cx:x+Math.cos(a)*19*s, cy:y+Math.sin(a)*19*s, r:14*s, fill:col, stroke:"#6A4E45", "stroke-width":"4"}, mfg);
      }
      el("circle", {cx:x, cy:y, r:13*s, fill:"#F5C954", stroke:"#6A4E45", "stroke-width":"4"}, mfg);
      el("circle", {cx:x-4*s, cy:y, r:2.5*s, fill:"#6A4E45"}, mfg);
      el("circle", {cx:x+4*s, cy:y, r:2.5*s, fill:"#6A4E45"}, mfg);
    }
    """
    return wrap_board_svg(body, "#A9D8EE", script)


def board_mermaid_svg() -> str:
    body = f"""
    <!-- Sunlit Aqua Upper Lagoon Water -->
    <rect width="2048" height="1536" fill="#A6DCE5"/>
    <!-- Gentle Stitched Sunbeams from Surface -->
    <g opacity="0.26" fill="#FAF2E1">
      <polygon points="320,0 560,0 780,1200 480,1200"/>
      <polygon points="940,0 1160,0 1320,1200 1040,1200"/>
      <polygon points="1500,0 1720,0 1820,1200 1560,1200"/>
    </g>

    <!-- 4 Scalloped Layered Wool-Felt Ocean Wave Tiers -->
    <g id="waves" filter="url(#feltPlyBig)"></g>

    <!-- Warm Golden-Sand Wool Seabed -->
    <g filter="url(#feltPlyBig)">
      <path d="M-30 1165 Q520 1075 1040 1150 T2080 1115 L2080 1560 L-30 1560 Z" fill="#E8CA9B" {OUTLINE}/>
      <path d="M-20 1192 Q520 1102 1040 1178 T2070 1142" {STITCH_CREAM}/>
      <path d="M-30 1345 Q640 1280 1340 1360 T2080 1325 L2080 1560 L-30 1560 Z" fill="#DDB885" {OUTLINE}/>
      <path d="M-20 1372 Q640 1308 1340 1388 T2070 1352" {STITCH_CREAM}/>
    </g>

    <!-- Lush Multi-Layered Coral Reefs, Swaying Kelp & Giant Pearl Clam Grotto -->
    <g id="reef" filter="url(#feltPlyBig)"></g>
    <g id="bubbles" filter="url(#feltPly)"></g>
    """
    script = """
    const wg = document.getElementById("waves");
    const tiers = [
      [255, "#87CEDB"],
      [530, "#6EBCC9"],
      [815, "#57A6B8"],
    ];
    for (const [y0, col] of tiers) {
      let d = `M -20 ${y0}`;
      let ds = `M -20 ${y0+26}`;
      for (let x = -20; x < 2100; x += 260) {
        d += ` Q ${x+65} ${y0-52} ${x+130} ${y0} Q ${x+195} ${y0+32} ${x+260} ${y0}`;
        ds += ` Q ${x+65} ${y0-26} ${x+130} ${y0+26} Q ${x+195} ${y0+58} ${x+260} ${y0+26}`;
      }
      d += " L 2100 1560 L -20 1560 Z";
      el("path", {d, fill:col, stroke:"#6A4E45", "stroke-width":"5.5", "stroke-linejoin":"round"}, wg);
      el("path", {d:ds, fill:"none", stroke:"#FAF2E1", "stroke-width":"5.5", "stroke-dasharray":"18 14", "stroke-linecap":"round"}, wg);
    }

    const rg = document.getElementById("reef");
    // Swaying stitched kelp on far left & right
    for (const [kx, col, h] of [[115,"#58A67D",540],[185,"#74BD8E",440],[1875,"#58A67D",520],[1945,"#74BD8E",420]]) {
      const topY = 1220 - h;
      const d = `M${kx} 1240 C${kx-42} ${topY+h*0.65} ${kx+48} ${topY+h*0.32} ${kx+6} ${topY} C${kx+48} ${topY+h*0.3} ${kx+86} ${topY+h*0.68} ${kx+46} 1240 Z`;
      el("path", {d, fill:col, stroke:"#6A4E45", "stroke-width":"5.5", "stroke-linejoin":"round"}, rg);
      el("path", {d:`M${kx+22} 1225 Q${kx+4} ${topY+h*0.5} ${kx+12} ${topY+45}`, fill:"none", stroke:"#FAF2E1", "stroke-width":"4.5", "stroke-dasharray":"12 10"}, rg);
    }
    // Left branching coral cluster
    el("path", {d:"M210 1245 C185 1130 140 1045 178 970 C208 912 260 955 256 1040 C272 935 335 885 372 955 C402 1012 352 1085 344 1140 C384 1065 445 1030 468 1090 C490 1145 430 1210 406 1245 Z",
      fill:"#EB8189", stroke:"#6A4E45", "stroke-width":"5.5", "stroke-linejoin":"round"}, rg);
    el("path", {d:"M225 1210 Q218 1090 212 995 M310 1210 Q325 1080 342 975 M368 1215 Q404 1150 434 1108",
      fill:"none", stroke:"#FAF2E1", "stroke-width":"4.5", "stroke-dasharray":"12 10", "stroke-linecap":"round"}, rg);
    // Right lavender & peach coral cluster
    el("path", {d:"M1580 1245 C1555 1155 1590 1075 1638 1095 C1656 995 1720 935 1756 995 C1782 1040 1752 1105 1750 1135 C1790 1035 1860 990 1888 1055 C1914 1118 1855 1190 1836 1245 Z",
      fill:"#BC93DB", stroke:"#6A4E45", "stroke-width":"5.5", "stroke-linejoin":"round"}, rg);
    el("path", {d:"M1648 1215 Q1670 1135 1696 1015 M1756 1215 Q1800 1135 1848 1065",
      fill:"none", stroke:"#FAF2E1", "stroke-width":"4.5", "stroke-dasharray":"12 10", "stroke-linecap":"round"}, rg);

    // Centerpiece Giant Scalloped Pink Pearl Clam Shell Grotto
    el("path", {d:"M752 1345 C730 1110 855 970 1024 970 C1193 970 1318 1110 1296 1345 Z",
      fill:"#F2A5B8", stroke:"#6A4E45", "stroke-width":"6", "stroke-linejoin":"round"}, rg);
    for (const dx of [-175, -88, 0, 88, 175]) {
      el("line", {x1:1024+dx*0.42, y1:1330, x2:1024+dx, y2:1005+Math.abs(dx)*0.4, stroke:"#FAF2E1", "stroke-width":"5", "stroke-dasharray":"14 10", "stroke-linecap":"round"}, rg);
    }
    el("ellipse", {cx:1024, cy:1335, rx:278, ry:42, fill:"#E0899F", stroke:"#6A4E45", "stroke-width":"5.5"}, rg);
    // Luminous Stitched Cream Pearl inside shell
    el("circle", {cx:1024, cy:1220, r:76, fill:"#FAF3E6", stroke:"#6A4E45", "stroke-width":"5.5"}, rg);
    el("circle", {cx:1024, cy:1220, r:60, fill:"none", stroke:"#E9C4CE", "stroke-width":"4", "stroke-dasharray":"10 9"}, rg);

    // Cute Starfish & Pebbles on Sand
    for (const [sx,sy,col,r] of [[585,1375,"#F4A26E",52],[1465,1385,"#F6CF69",48]]) {
      let pts = [];
      for (let i=0;i<10;i++) {
        const a = -Math.PI/2 + i*Math.PI/5;
        const rad = (i%2===0) ? r : r*0.46;
        pts.push(`${(sx+Math.cos(a)*rad).toFixed(1)},${(sy+Math.sin(a)*rad).toFixed(1)}`);
      }
      el("polygon", {points:pts.join(" "), fill:col, stroke:"#6A4E45", "stroke-width":"5", "stroke-linejoin":"round"}, rg);
      el("circle", {cx:sx, cy:sy, r:9, fill:"#FAF2E1"}, rg);
    }
    for (const [px,py,rx,ry,c] of [[310,1415,54,24,"#C9B3A1"],[1740,1425,58,26,"#BFA99B"],[820,1455,44,20,"#C9B3A1"],[1245,1460,48,22,"#BFA99B"]]) {
      el("ellipse", {cx:px, cy:py, rx, ry, fill:c, stroke:"#6A4E45", "stroke-width":"4.5"}, rg);
    }

    // Embroidered Rising Sea Bubbles
    const bg = document.getElementById("bubbles");
    for (const [bx,by,r] of [[300,380,30],[365,245,20],[720,420,26],[1024,315,34],[1370,460,24],[1680,340,32],[1755,220,19],[580,680,22],[1480,695,24]]) {
      el("circle", {cx:bx, cy:by, r, fill:"#E5F7FA", stroke:"#6A4E45", "stroke-width":"4.5", opacity:"0.92"}, bg);
      el("circle", {cx:bx, cy:by, r:r*0.72, fill:"none", stroke:"#7BC4D4", "stroke-width":"3", "stroke-dasharray":"7 6"}, bg);
    }
    """
    return wrap_board_svg(body, "#A6DCE5", script)


def board_fairy_svg() -> str:
    body = f"""
    <!-- Warm Magical Lavender-Peach Morning Sky -->
    <rect width="2048" height="1536" fill="#D5CBEF"/>
    <!-- Soft Stitched Clouds & Fairy Sparkles -->
    <g filter="url(#feltPly)" fill="#FAF2E4" {OUTLINE}>
      <path d="M560 275 C560 230 602 212 642 222 C668 175 748 175 776 220 C818 210 862 238 862 275 C862 302 838 314 808 314 L608 314 C578 314 560 298 560 275 Z"/>
      <path d="M1260 245 C1260 198 1306 180 1350 192 C1382 142 1470 142 1502 190 C1548 180 1596 210 1596 245 C1596 276 1570 288 1536 288 L1312 288 C1280 288 1260 270 1260 245 Z"/>
    </g>
    <g id="fairyStars" filter="url(#feltPly)"></g>

    <!-- Distant Soft Woodland Hills -->
    <g filter="url(#feltPlyBig)">
      <path d="M-30 935 Q480 790 1040 900 T2080 845 L2080 1560 L-30 1560 Z" fill="#92C78B" {OUTLINE}/>
      <path d="M-20 962 Q480 818 1040 928 T2070 872" {STITCH_CREAM}/>
      <path d="M-30 1105 Q580 980 1160 1095 T2080 1055 L2080 1560 L-30 1560 Z" fill="#74B476" {OUTLINE}/>
      <path d="M-20 1132 Q580 1008 1160 1122 T2070 1082" {STITCH_CREAM}/>
    </g>

    <!-- Winding Cozy Pebble Path -->
    <g filter="url(#feltPly)" fill="#EDE0C9" {OUTLINE}>
      <ellipse cx="1410" cy="1185" rx="74" ry="26"/>
      <ellipse cx="1275" cy="1265" rx="86" ry="30"/>
      <ellipse cx="1115" cy="1355" rx="96" ry="34"/>
      <ellipse cx="950" cy="1450" rx="108" ry="38"/>
    </g>

    <!-- Grand Ancient Stitched Woodland Oak Tree (Left) -->
    <g filter="url(#feltPlyBig)">
      <path d="M128 1255 Q155 960 140 620 L310 620 Q295 960 340 1255 Z" fill="#A9795C" {OUTLINE}/>
      <line x1="224" y1="670" x2="224" y2="1225" {STITCH_CREAM}/>
      <!-- Cozy Hollow Nook with Glowing Warm Inside -->
      <ellipse cx="228" cy="1005" rx="52" ry="68" fill="#6D4B3E" {OUTLINE}/>
      <ellipse cx="228" cy="1012" rx="34" ry="48" fill="#F6D57E"/>
      <!-- Hanging Golden Acorn Lantern -->
      <line x1="455" y1="620" x2="455" y2="755" stroke="#6A4E45" stroke-width="5"/>
      <ellipse cx="455" cy="805" rx="36" ry="44" fill="#F8D872" {OUTLINE}/>
      <path d="M412 778 Q455 738 498 778 Z" fill="#A9795C" {OUTLINE}/>
      <!-- Lush Multi-Layer Scalloped Felt Canopy -->
      <circle cx="96" cy="540" r="195" fill="#5D9E6C" {OUTLINE}/>
      <circle cx="435" cy="545" r="172" fill="#5D9E6C" {OUTLINE}/>
      <circle cx="268" cy="365" r="228" fill="#6FB37A" {OUTLINE}/>
      <circle cx="155" cy="468" r="145" fill="#82C487" {OUTLINE}/>
      <circle cx="380" cy="465" r="138" fill="#82C487" {OUTLINE}/>
      <circle cx="268" cy="350" r="185" {STITCH_CREAM}/>
    </g>

    <!-- Adorable Giant Crimson-and-Cream Stitched Toadstool Cottage (Right) -->
    <g filter="url(#feltPlyBig)">
      <!-- Chimney with stitched wool puff -->
      <rect x="1715" y="555" width="76" height="125" rx="12" fill="#C97E6B" {OUTLINE}/>
      <circle cx="1765" cy="490" r="36" fill="#FAF2E4" {OUTLINE}/>
      <circle cx="1812" cy="435" r="46" fill="#FAF2E4" {OUTLINE}/>
      <!-- Plump Cream Stem House -->
      <path d="M1355 1135 C1355 960 1385 845 1415 805 L1765 805 C1795 845 1825 960 1825 1135 Z" fill="#F6E9D3" {OUTLINE}/>
      <path d="M1382 1115 L1382 845 M1798 1115 L1798 845" {STITCH_ROSE}/>
      <!-- Arched Wooden Felt Door -->
      <path d="M1525 1135 L1525 970 A68 68 0 0 1 1661 970 L1661 1135 Z" fill="#B8825E" {OUTLINE}/>
      <path d="M1544 1122 L1544 975 A49 49 0 0 1 1642 975 L1642 1122" {STITCH_CREAM}/>
      <circle cx="1632" cy="1038" r="11" fill="#F7D56B" {OUTLINE}/>
      <!-- Round Glowing Cottage Windows -->
      <circle cx="1445" cy="960" r="44" fill="#FBE192" {OUTLINE}/>
      <line x1="1445" y1="916" x2="1445" y2="1004" stroke="#6A4E45" stroke-width="4.5"/>
      <line x1="1401" y1="960" x2="1489" y2="960" stroke="#6A4E45" stroke-width="4.5"/>
      <circle cx="1735" cy="960" r="44" fill="#FBE192" {OUTLINE}/>
      <line x1="1735" y1="916" x2="1735" y2="1004" stroke="#6A4E45" stroke-width="4.5"/>
      <line x1="1691" y1="960" x2="1779" y2="960" stroke="#6A4E45" stroke-width="4.5"/>
      <!-- Giant Spotted Crimson Toadstool Cap Roof -->
      <path d="M1235 845 C1245 615 1410 535 1590 535 C1770 535 1935 615 1945 845 Q1590 888 1235 845 Z" fill="#DE6E72" {OUTLINE}/>
      <path d="M1268 825 C1285 635 1430 562 1590 562 C1750 562 1895 635 1912 825" {STITCH_CREAM}/>
      <!-- Stitched Cream Polka Dots on Cap -->
      <circle cx="1405" cy="705" r="56" fill="#FAF2E4" {OUTLINE}/>
      <circle cx="1595" cy="645" r="64" fill="#FAF2E4" {OUTLINE}/>
      <circle cx="1785" cy="725" r="52" fill="#FAF2E4" {OUTLINE}/>
      <circle cx="1510" cy="785" r="34" fill="#FAF2E4" {OUTLINE}/>
      <circle cx="1690" cy="790" r="36" fill="#FAF2E4" {OUTLINE}/>
    </g>

    <!-- Woodland Ferns, Mini Toadstools & Wildflowers -->
    <g id="woodlandDecor" filter="url(#feltPly)"></g>
    """
    script = """
    const sg = document.getElementById("fairyStars");
    for (const [x,y,r] of [[960,180,22],[1110,270,18],[1745,165,24],[1890,320,18],[650,470,18],[990,410,22],[1175,495,18]]) {
      const d = `M${x} ${y-r} Q${x} ${y} ${x+r} ${y} Q${x} ${y} ${x} ${y+r} Q${x} ${y} ${x-r} ${y} Q${x} ${y} ${x} ${y-r} Z`;
      el("path", {d, fill:"#FCE282", stroke:"#6A4E45", "stroke-width":"3"}, sg);
    }
    const wg = document.getElementById("woodlandDecor");
    // Mini toadstools
    for (const [mx,my,s] of [[440,1265,0.95],[615,1350,0.75],[1885,1270,0.92]]) {
      el("rect", {x:mx-24*s, y:my-10*s, width:48*s, height:72*s, rx:14*s, fill:"#F6E9D3", stroke:"#6A4E45", "stroke-width":"4.5"}, wg);
      el("path", {d:`M${mx-62*s} ${my+5*s} C${mx-58*s} ${my-65*s} ${mx+58*s} ${my-65*s} ${mx+62*s} ${my+5*s} Z`, fill:"#E4767B", stroke:"#6A4E45", "stroke-width":"4.5"}, wg);
      el("circle", {cx:mx-22*s, cy:my-26*s, r:13*s, fill:"#FAF2E4"}, wg);
      el("circle", {cx:mx+20*s, cy:my-22*s, r:11*s, fill:"#FAF2E4"}, wg);
    }
    // Ferns & flowers
    for (const [fx,fy,col] of [[180,1375,"#F4A2B8"],[340,1435,"#F8D76A"],[785,1275,"#CDB2F2"],[985,1215,"#F4A2B8"],[1650,1395,"#F8D76A"],[1810,1430,"#CDB2F2"]]) {
      for (let i=0;i<5;i++) {
        const a = i*Math.PI*2/5;
        el("circle", {cx:fx+Math.cos(a)*18, cy:fy+Math.sin(a)*18, r:13, fill:col, stroke:"#6A4E45", "stroke-width":"4"}, wg);
      }
      el("circle", {cx:fx, cy:fy, r:11, fill:"#F8D76A", stroke:"#6A4E45", "stroke-width":"3.5"}, wg);
    }
    """
    return wrap_board_svg(body, "#D5CBEF", script)


def board_bakery_svg() -> str:
    body = f"""
    <!-- Warm Cream & Apricot Striped Patisserie Felt Wallpaper -->
    <rect width="2048" height="1536" fill="#F8E9D5"/>
    <g id="stripes" opacity="0.55"></g>

    <!-- Cozy Stitched Bakery Window (Left) with Tied Gingham Curtains & Sunny View -->
    <g filter="url(#feltPlyBig)">
      <rect x="118" y="340" width="760" height="535" rx="34" fill="#9BC9B8" {OUTLINE}/>
      <rect x="150" y="372" width="696" height="471" rx="22" fill="#A9DCEB" {OUTLINE}/>
      <clipPath id="bakeWin"><rect x="152" y="374" width="692" height="467" rx="20"/></clipPath>
      <g clip-path="url(#bakeWin)">
        <path d="M140 705 Q380 615 620 685 T870 650 L870 860 L140 860 Z" fill="#88C582" {OUTLINE}/>
        <path d="M140 770 Q460 710 860 775 L860 860 L140 860 Z" fill="#6EB270" {OUTLINE}/>
        <circle cx="715" cy="465" r="52" fill="#F8D86B" {OUTLINE}/>
        <path d="M235 495 C235 462 272 448 304 456 C328 418 394 418 418 454 C452 446 488 466 488 495 C488 514 470 524 446 524 L272 524 C248 524 235 512 235 495 Z" fill="#FAF2E4" {OUTLINE}/>
        <rect x="488" y="370" width="20" height="475" fill="#FAF2E4" {OUTLINE}/>
        <rect x="150" y="596" width="696" height="20" fill="#FAF2E4" {OUTLINE}/>
      </g>
      <!-- Cozy Tied Pink-Striped Felt Curtains -->
      <path d="M142 365 L322 365 Q245 590 198 848 L142 848 Z" fill="#EB95A7" {OUTLINE}/>
      <path d="M162 385 L292 385 Q225 585 182 825" {STITCH_CREAM}/>
      <path d="M854 365 L674 365 Q751 590 798 848 L854 848 Z" fill="#EB95A7" {OUTLINE}/>
      <path d="M834 385 L704 385 Q771 585 814 825" {STITCH_CREAM}/>
      <!-- Window Sill with Potted Herb & Flower -->
      <rect x="98" y="852" width="800" height="44" rx="16" fill="#E6B98E" {OUTLINE}/>
      <line x1="126" y1="874" x2="872" y2="874" {STITCH_CREAM}/>
    </g>

    <!-- Double Honey-Wood Patisserie Shelves Packed with Stitched Jars, Tins & Chalkboard Menu (Right) -->
    <g filter="url(#feltPlyBig)">
      <!-- Charming Stitched Menu Chalkboard -->
      <rect x="1485" y="340" width="430" height="250" rx="22" fill="#B5805C" {OUTLINE}/>
      <rect x="1512" y="366" width="376" height="198" rx="14" fill="#5D6F6B" {OUTLINE}/>
      <rect x="1526" y="380" width="348" height="170" rx="10" {STITCH_CREAM}/>
      <!-- Embroidered Mini Cupcake Icon on Chalkboard -->
      <polygon points="1660,478 1740,478 1726,528 1674,528" fill="#E8A97C" stroke="#FAF2E1" stroke-width="4"/>
      <path d="M1648 478 C1648 438 1752 438 1752 478 Z" fill="#F29EB2" stroke="#FAF2E1" stroke-width="4"/>
      <circle cx="1700" cy="434" r="14" fill="#E66E76" stroke="#FAF2E1" stroke-width="3.5"/>
      <line x1="1560" y1="418" x2="1635" y2="418" stroke="#FAF2E1" stroke-width="5" stroke-linecap="round"/>
      <line x1="1765" y1="418" x2="1840" y2="418" stroke="#FAF2E1" stroke-width="5" stroke-linecap="round"/>

      <!-- Upper Shelf (Left of Menu) -->
      <rect x="965" y="545" width="465" height="36" rx="12" fill="#C99065" {OUTLINE}/>
      <g id="topJars"></g>

      <!-- Lower Wide Patisserie Shelf -->
      <rect x="965" y="810" width="955" height="38" rx="12" fill="#C99065" {OUTLINE}/>
      <g id="midJars"></g>
    </g>

    <!-- Plush Scalloped Raspberry & Cream Felt Awning across Top -->
    <g id="awning" filter="url(#feltPlyBig)"></g>

    <!-- Rich Honey-Oak Quilted Patisserie Counter & Glass Cake Dome Display -->
    <g filter="url(#feltPlyBig)">
      <rect x="0" y="990" width="2048" height="546" fill="#D9A77C" {OUTLINE}/>
      <!-- Creamy Countertop Slab -->
      <rect x="0" y="975" width="2048" height="72" fill="#FAF0DF" {OUTLINE}/>
      <line x1="20" y1="1012" x2="2028" y2="1012" {STITCH_ROSE}/>
      <!-- Quilted Wooden Counter Panels -->
      <rect x="92" y="1102" width="560" height="348" rx="28" fill="#EBC59F" {OUTLINE}/>
      <rect x="118" y="1128" width="508" height="296" rx="18" {STITCH_CREAM}/>
      <rect x="744" y="1102" width="560" height="348" rx="28" fill="#EBC59F" {OUTLINE}/>
      <rect x="770" y="1128" width="508" height="296" rx="18" {STITCH_CREAM}/>
      <rect x="1396" y="1102" width="560" height="348" rx="28" fill="#EBC59F" {OUTLINE}/>
      <rect x="1422" y="1128" width="508" height="296" rx="18" {STITCH_CREAM}/>
      <!-- Scalloped Lace Doily & Cake Pedestal on Counter -->
      <ellipse cx="1685" cy="998" rx="165" ry="22" fill="#FAF4E8" {OUTLINE}/>
      <rect x="1655" y="948" width="60" height="52" rx="10" fill="#F2C8D4" {OUTLINE}/>
      <ellipse cx="1685" cy="948" rx="122" ry="20" fill="#F2C8D4" {OUTLINE}/>
      <!-- Stitched Pink Ribbon Heart Medallions on Counter Panels -->
      <g id="counterHearts"></g>
    </g>
    """
    script = """
    const st = document.getElementById("stripes");
    for (let x = 0; x < 2048; x += 128) {
      el("rect", {x, y:0, width:64, height:1000, fill:"#F2D9BE"}, st);
    }
    const aw = document.getElementById("awning");
    const w = 256;
    for (let i = 0; i < 8; i++) {
      const x = i * w;
      const col = (i % 2 === 0) ? "#E8879D" : "#FAF2E3";
      el("path", {d:`M${x} 0 L${x+w} 0 L${x+w} 210 A128 96 0 0 1 ${x} 210 Z`, fill:col, stroke:"#6A4E45", "stroke-width":"5.5"}, aw);
      el("path", {d:`M${x+22} 205 A106 76 0 0 0 ${x+w-22} 205`, fill:"none", stroke:(i%2===0?"#FAF2E1":"#E8879D"), "stroke-width":"4.5", "stroke-dasharray":"12 10"}, aw);
      el("circle", {cx:x+w/2, cy:306, r:16, fill:"#F7D56B", stroke:"#6A4E45", "stroke-width":"4"}, aw);
    }
    const tj = document.getElementById("topJars");
    const jars1 = [[1010,400,98,145,"#F2A0B5","BERRY"],[1140,425,94,120,"#F8D56E","HONEY"],[1265,388,108,157,"#88D0C4","MINT"]];
    for (const [x,y,jw,jh,c] of jars1) {
      el("rect", {x, y, width:jw, height:jh, rx:24, fill:c, stroke:"#6A4E45", "stroke-width":"5"}, tj);
      el("rect", {x:x+10, y:y-18, width:jw-20, height:24, rx:8, fill:"#D99B72", stroke:"#6A4E45", "stroke-width":"4.5"}, tj);
      el("rect", {x:x+16, y:y+jh*0.36, width:jw-32, height:jh*0.34, rx:10, fill:"#FAF2E4", stroke:"#6A4E45", "stroke-width":"3.5"}, tj);
      el("circle", {cx:x+jw/2, cy:y+jh*0.53, r:11, fill:c}, tj);
    }
    const mj = document.getElementById("midJars");
    const jars2 = [[1005,660,115,150,"#C4A2E6"],[1155,685,105,125,"#F4A978"],[1295,655,110,155,"#F29EB2"],[1445,675,115,135,"#9BD294"],[1600,665,120,145,"#F8D66E"],[1760,680,118,130,"#8ACBD9"]];
    for (const [x,y,jw,jh,c] of jars2) {
      el("rect", {x, y, width:jw, height:jh, rx:24, fill:c, stroke:"#6A4E45", "stroke-width":"5"}, mj);
      el("rect", {x:x+12, y:y-16, width:jw-24, height:22, rx:8, fill:"#FAF0DF", stroke:"#6A4E45", "stroke-width":"4.5"}, mj);
      el("circle", {cx:x+jw/2, cy:y+jh*0.52, r:26, fill:"#FAF2E4", stroke:"#6A4E45", "stroke-width":"3.5"}, mj);
      el("circle", {cx:x+jw/2, cy:y+jh*0.52, r:12, fill:c}, mj);
    }
    const ch = document.getElementById("counterHearts");
    for (const cx of [372, 1024, 1676]) {
      el("path", {d:`M${cx} 1318 C${cx-62} 1265 ${cx-62} 1205 ${cx-18} 1205 C${cx-4} 1205 ${cx} 1222 ${cx} 1222 C${cx} 1222 ${cx+4} 1205 ${cx+18} 1205 C${cx+62} 1205 ${cx+62} 1265 ${cx} 1318 Z`,
        fill:"#EB92A5", stroke:"#6A4E45", "stroke-width":"5", "stroke-linejoin":"round"}, ch);
    }
    """
    return wrap_board_svg(body, "#F8E9D5", script)


def board_aquarium_svg() -> str:
    body = f"""
    <!-- Luminous Ocean-Teal Layered Wool-Felt Aquarium -->
    <rect width="2048" height="1536" fill="#9BD7E4"/>
    <g opacity="0.24" fill="#FAF2E1">
      <polygon points="280,0 520,0 740,1220 440,1220"/>
      <polygon points="1080,0 1320,0 1480,1220 1180,1220"/>
    </g>

    <!-- Layered Current Water Bands with Running-Stitch Ripples -->
    <g filter="url(#feltPlyBig)">
      <path d="M-30 330 Q512 260 1024 335 T2080 310 L2080 1560 L-30 1560 Z" fill="#77C3D4" {OUTLINE}/>
      <path d="M-20 356 Q512 288 1024 362 T2070 338" {STITCH_CREAM}/>
      <path d="M-30 695 Q560 625 1100 705 T2080 675 L2080 1560 L-30 1560 Z" fill="#5BAEC2" {OUTLINE}/>
      <path d="M-20 722 Q560 652 1100 732 T2070 702" {STITCH_CREAM}/>
      <path d="M-30 1025 Q520 965 1060 1030 T2080 995 L2080 1560 L-30 1560 Z" fill="#4C9BB2" {OUTLINE}/>
    </g>

    <!-- Stitched Reef Rock Arch & Coral Outcrops -->
    <g filter="url(#feltPlyBig)">
      <path d="M260 1245 C290 920 530 785 770 845 C960 892 1030 1070 1020 1245 L830 1245 C825 1105 745 1010 620 1010 C495 1010 435 1105 430 1245 Z" fill="#8C99A8" {OUTLINE}/>
      <path d="M312 1215 C342 965 540 840 745 885 C895 920 965 1070 965 1215" {STITCH_CREAM}/>
      <!-- Warm Golden Sand Seabed -->
      <path d="M-30 1195 Q540 1110 1080 1185 T2080 1145 L2080 1560 L-30 1560 Z" fill="#E8CA98" {OUTLINE}/>
      <path d="M-20 1222 Q540 1138 1080 1212 T2070 1172" {STITCH_CREAM}/>
    </g>

    <!-- Lush Tall Kelp Forests, Vibrant Coral Bushes & Sunken Treasure Chest -->
    <g id="aquaDecor" filter="url(#feltPlyBig)"></g>
    <g id="aquaBubbles" filter="url(#feltPly)"></g>
    """
    script = """
    const ag = document.getElementById("aquaDecor");
    // Lush tall kelp fronds left & right
    for (const [kx, col, topY, sway] of [
      [115,"#529E72",220,42],[205,"#6BB884",340,-38],[285,"#529E72",480,32],
      [1765,"#6BB884",360,36],[1845,"#529E72",220,-42],[1935,"#6BB884",390,30]
    ]) {
      const h = 1260 - topY;
      const d = `M${kx} 1265 C${kx-sway} ${topY+h*0.66} ${kx+sway} ${topY+h*0.34} ${kx} ${topY} C${kx+sway+44} ${topY+h*0.34} ${kx-sway+52} ${topY+h*0.66} ${kx+48} 1265 Z`;
      el("path", {d, fill:col, stroke:"#6A4E45", "stroke-width":"5.5", "stroke-linejoin":"round"}, ag);
      el("path", {d:`M${kx+24} 1245 C${kx+24-sway*0.5} ${topY+h*0.6} ${kx+24+sway*0.5} ${topY+h*0.35} ${kx+16} ${topY+45}`,
        fill:"none", stroke:"#FAF2E1", "stroke-width":"4.5", "stroke-dasharray":"14 11"}, ag);
    }
    // Vibrant reef corals on arch and floor
    el("path", {d:"M445 1235 C415 1140 445 1075 488 1095 C508 1015 568 985 594 1045 C618 1098 585 1165 572 1235 Z",
      fill:"#EE857D", stroke:"#6A4E45", "stroke-width":"5"}, ag);
    el("path", {d:"M1065 1235 C1045 1130 1090 1055 1138 1090 C1165 1005 1228 975 1255 1042 C1278 1098 1248 1170 1232 1235 Z",
      fill:"#C395DF", stroke:"#6A4E45", "stroke-width":"5"}, ag);

    // Cozy Sunken Stitched Wooden Treasure Chest overflowing with Stitched Gold Coins
    const cx = 1485, cy = 1205;
    // Open lid
    el("path", {d:`M${cx-145} ${cy-78} C${cx-145} ${cy-175} ${cx+145} ${cy-175} ${cx+145} ${cy-78} Z`, fill:"#A8714C", stroke:"#6A4E45", "stroke-width":"6"}, ag);
    el("path", {d:`M${cx-120} ${cy-92} C${cx-120} ${cy-150} ${cx+120} ${cy-150} ${cx+120} ${cy-92}`, fill:"none", stroke:"#FAF2E1", "stroke-width":"4.5", "stroke-dasharray":"12 10"}, ag);
    // Gold coin pile
    for (const [dx,dy] of [[-78,-78],[-36,-92],[12,-96],[58,-86],[94,-74],[-54,-62],[0,-68],[48,-62]]) {
      el("circle", {cx:cx+dx, cy:cy+dy, r:28, fill:"#F8D563", stroke:"#6A4E45", "stroke-width":"4.5"}, ag);
      el("circle", {cx:cx+dx, cy:cy+dy, r:14, fill:"none", stroke:"#FAF2E1", "stroke-width":"3"}, ag);
    }
    // Chest body
    el("rect", {x:cx-152, y:cy-76, width:304, height:172, rx:22, fill:"#BD8359", stroke:"#6A4E45", "stroke-width":"6"}, ag);
    el("rect", {x:cx-152, y:cy-16, width:304, height:28, fill:"#EFC862", stroke:"#6A4E45", "stroke-width":"5"}, ag);
    el("rect", {x:cx-30, y:cy-42, width:60, height:72, rx:14, fill:"#F6D66E", stroke:"#6A4E45", "stroke-width":"5"}, ag);
    el("circle", {cx:cx, cy:cy-6, r:11, fill:"#6A4E45"}, ag);

    // Smooth felt pebbles & purple starfish
    for (const [px,py,rx,ry,c] of [[240,1385,68,28,"#C7B09C"],[650,1415,74,30,"#A6B2BE"],[1020,1395,58,24,"#C7B09C"],[1830,1410,66,28,"#A6B2BE"]]) {
      el("ellipse", {cx:px, cy:py, rx, ry, fill:c, stroke:"#6A4E45", "stroke-width":"5"}, ag);
    }
    let spts = [];
    for (let i=0;i<10;i++) {
      const a = -Math.PI/2 + i*Math.PI/5;
      const rad = (i%2===0) ? 54 : 25;
      spts.push(`${(865+Math.cos(a)*rad).toFixed(1)},${(1365+Math.sin(a)*rad).toFixed(1)}`);
    }
    el("polygon", {points:spts.join(" "), fill:"#DF8CA6", stroke:"#6A4E45", "stroke-width":"5", "stroke-linejoin":"round"}, ag);

    // Rising Embroidered Bubble Streams
    const bg = document.getElementById("aquaBubbles");
    for (const [bx,by,r] of [[345,580,26],[375,455,20],[340,340,16],[1470,960,28],[1510,835,22],[1465,710,30],[1525,575,20],[1485,445,26],[1024,495,24],[810,590,18]]) {
      el("circle", {cx:bx, cy:by, r, fill:"#E8F8FC", stroke:"#6A4E45", "stroke-width":"4.5", opacity:"0.92"}, bg);
      el("circle", {cx:bx, cy:by, r:r*0.68, fill:"none", stroke:"#7BC4D4", "stroke-width":"3", "stroke-dasharray":"7 6"}, bg);
    }
    """
    return wrap_board_svg(body, "#9BD7E4", script)


# ---------------------------------------------------------------------------
# 24 Hand-Stitched Wool-Felt Appliqué Cutouts (512x512 RGBA)
# ---------------------------------------------------------------------------

def wrap_piece_svg(inner: str) -> str:
    return f"""<!DOCTYPE html>
<html><head><meta charset="utf-8"><style>
html, body {{ margin:0; padding:0; width:512px; height:512px; overflow:hidden; background:transparent; }}
svg {{ display:block; width:512px; height:512px; }}
</style></head><body>
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512">
{COMMON_DEFS}
<g filter="url(#cutoutWool)">
{inner}
</g>
</svg></body></html>"""


P_ST = 'stroke="#664A42" stroke-width="11" stroke-linejoin="round" stroke-linecap="round"'
P_ST_SM = 'stroke="#664A42" stroke-width="8" stroke-linejoin="round" stroke-linecap="round"'
P_DASH = 'fill="none" stroke="#FAF2E1" stroke-width="6.5" stroke-dasharray="14 11" stroke-linecap="round"'
P_DASH_GOLD = 'fill="none" stroke="#F8D872" stroke-width="6" stroke-dasharray="12 10" stroke-linecap="round"'
P_DASH_PINK = 'fill="none" stroke="#F4A8BD" stroke-width="6" stroke-dasharray="12 10" stroke-linecap="round"'


def cute_face(cx: float, cy: float, eye_dx: float = 28, eye_r: float = 10, smile_w: float = 20) -> str:
    return f"""
      <ellipse cx="{cx - eye_dx - 12}" cy="{cy + 15}" rx="17" ry="10" fill="#F09BA8" opacity="0.72"/>
      <ellipse cx="{cx + eye_dx + 12}" cy="{cy + 15}" rx="17" ry="10" fill="#F09BA8" opacity="0.72"/>
      <circle cx="{cx - eye_dx}" cy="{cy}" r="{eye_r}" fill="#593F39"/>
      <circle cx="{cx + eye_dx}" cy="{cy}" r="{eye_r}" fill="#593F39"/>
      <circle cx="{cx - eye_dx - 3}" cy="{cy - 3}" r="3.2" fill="#FAF2E1"/>
      <circle cx="{cx + eye_dx - 3}" cy="{cy - 3}" r="3.2" fill="#FAF2E1"/>
      <path d="M{cx - smile_w} {cy + 16} Q{cx} {cy + 34} {cx + smile_w} {cy + 16}" fill="none" stroke="#593F39" stroke-width="7.5" stroke-linecap="round"/>
    """


PIECES_SVG: dict[str, str] = {
    # 1. Princess set
    "princess": f"""
      <!-- Wavy Chestnut Hair Back & Buns -->
      <circle cx="152" cy="176" r="56" fill="#8C5D49" {P_ST}/>
      <circle cx="360" cy="176" r="56" fill="#8C5D49" {P_ST}/>
      <path d="M138 205 C120 315 142 360 175 375 L337 375 C370 360 392 315 374 205 Z" fill="#8C5D49" {P_ST}/>
      <!-- Puff Sleeves & Layered Royal Gown -->
      <circle cx="152" cy="322" r="44" fill="#D59CE0" {P_ST}/>
      <circle cx="360" cy="322" r="44" fill="#D59CE0" {P_ST}/>
      <path d="M178 282 L334 282 L398 460 Q256 485 114 460 Z" fill="#C482D4" {P_ST}/>
      <path d="M196 300 L316 300 L370 442 Q256 462 142 442 Z" {P_DASH}/>
      <!-- Pink Satin-Felt Apron Panel & Embroidered Heart -->
      <path d="M210 282 L302 282 L322 456 Q256 468 190 456 Z" fill="#F2AFC2" {P_ST_SM}/>
      <path d="M256 364 C236 346 236 322 250 322 C255 322 256 330 256 330 C256 330 257 322 262 322 C276 322 276 346 256 364 Z" fill="#F6D568" {P_ST_SM}/>
      <!-- Golden Tiara -->
      <path d="M196 118 L210 62 L242 96 L256 48 L270 96 L302 62 L316 118 Z" fill="#F6CF62" {P_ST}/>
      <circle cx="256" cy="96" r="10" fill="#E97592" stroke="#664A42" stroke-width="5"/>
      <!-- Warm Face & Bangs -->
      <circle cx="256" cy="196" r="88" fill="#FBE0C9" {P_ST}/>
      <path d="M168 184 C178 112 240 100 256 104 C272 100 334 112 344 184 Q295 152 256 168 Q217 152 168 184 Z" fill="#8C5D49" {P_ST}/>
      {cute_face(256, 204, 30, 10, 18)}
    """,
    "crown": f"""
      <!-- Velvet-Matte Cushion Inside Crown -->
      <ellipse cx="256" cy="240" rx="140" ry="92" fill="#DE7692" {P_ST}/>
      <!-- Plush 5-Point Golden Wool Crown -->
      <path d="M78 390 L64 162 L162 246 L256 106 L350 246 L448 162 L434 390 Q256 426 78 390 Z" fill="#F7D164" {P_ST}/>
      <path d="M98 372 L88 198 L166 268 L256 138 L346 268 L424 198 L414 372 Q256 402 98 372 Z" {P_DASH}/>
      <!-- Top Pearl Tips -->
      <circle cx="64" cy="154" r="20" fill="#FAF2E1" {P_ST_SM}/>
      <circle cx="256" cy="96" r="24" fill="#FAF2E1" {P_ST_SM}/>
      <circle cx="448" cy="154" r="20" fill="#FAF2E1" {P_ST_SM}/>
      <!-- Embroidered Band & Stitched Felt Jewels -->
      <path d="M84 332 Q256 364 428 332 L434 390 Q256 424 78 390 Z" fill="#EAB748" {P_ST_SM}/>
      <circle cx="164" cy="316" r="26" fill="#77C6CE" {P_ST_SM}/>
      <circle cx="256" cy="300" r="34" fill="#EB7B96" {P_ST_SM}/>
      <circle cx="348" cy="316" r="26" fill="#89C98A" {P_ST_SM}/>
      <circle cx="256" cy="300" r="14" fill="#FAF2E1" opacity="0.65"/>
    """,
    "carriage": f"""
      <!-- Golden Roof Crown Topper -->
      <path d="M214 112 L224 68 L256 92 L288 68 L298 112 Z" fill="#F7D164" {P_ST}/>
      <!-- Pumpkin Coach Body -->
      <path d="M92 260 C92 135 168 106 256 106 C344 106 420 135 420 260 C420 342 368 386 256 386 C144 386 92 342 92 260 Z" fill="#CE92DC" {P_ST}/>
      <path d="M114 260 C114 156 180 128 256 128 C332 128 398 156 398 260 C398 326 352 364 256 364 C160 364 114 326 114 260 Z" {P_DASH}/>
      <!-- Scalloped Side Ribs & Arched Window -->
      <path d="M188 118 Q166 246 196 376 M324 118 Q346 246 316 376" fill="none" stroke="#B272C4" stroke-width="8"/>
      <rect x="196" y="168" width="120" height="128" rx="54" fill="#B2E2EE" {P_ST}/>
      <path d="M202 192 Q256 226 310 192" fill="none" stroke="#F49DB4" stroke-width="14" stroke-linecap="round"/>
      <!-- Stitched Gold Carriage Chassis & Big Spoked Wheels -->
      <rect x="82" y="346" width="348" height="36" rx="18" fill="#F6CF62" {P_ST}/>
      <circle cx="152" cy="402" r="64" fill="#F6CF62" {P_ST}/>
      <circle cx="152" cy="402" r="36" fill="#FAF2E4" {P_ST_SM}/>
      <circle cx="152" cy="402" r="14" fill="#E87D9A"/>
      <circle cx="360" cy="402" r="64" fill="#F6CF62" {P_ST}/>
      <circle cx="360" cy="402" r="36" fill="#FAF2E4" {P_ST_SM}/>
      <circle cx="360" cy="402" r="14" fill="#E87D9A"/>
    """,
    "rose": f"""
      <!-- Lush Stitched Stem & Twin Leaves -->
      <path d="M256 260 Q248 368 256 462" fill="none" stroke="#664A42" stroke-width="26" stroke-linecap="round"/>
      <path d="M256 260 Q248 368 256 462" fill="none" stroke="#6BB178" stroke-width="14" stroke-linecap="round"/>
      <path d="M252 385 C172 390 120 350 132 308 C178 298 232 332 252 385 Z" fill="#77BE81" {P_ST}/>
      <path d="M156 328 Q202 346 238 374" {P_DASH}/>
      <path d="M260 365 C340 370 392 330 380 288 C334 278 280 312 260 365 Z" fill="#77BE81" {P_ST}/>
      <path d="M356 308 Q310 326 274 354" {P_DASH}/>
      <!-- Layered Spiraled Crimson-Rose Wool Bloom -->
      <circle cx="256" cy="186" r="134" fill="#E26D85" {P_ST}/>
      <circle cx="256" cy="186" r="112" {P_DASH}/>
      <circle cx="256" cy="186" r="92" fill="#EE879E" {P_ST_SM}/>
      <circle cx="256" cy="186" r="56" fill="#F6A8BA" {P_ST_SM}/>
      <path d="M256 186 C256 164 282 164 284 184 C286 212 238 220 226 192 C214 160 254 134 290 152" fill="none" stroke="#FAF2E1" stroke-width="8" stroke-linecap="round"/>
    """,

    # 2. Unicorn set
    "unicorn": f"""
      <!-- Flowing Rainbow-Wool Tail & Mane -->
      <path d="M362 292 C438 272 468 352 428 410 C395 440 362 406 376 368 C392 342 365 326 346 325 Z" fill="#C492E0" {P_ST}/>
      <path d="M376 310 C420 310 432 360 402 392" {P_DASH_PINK}/>
      <path d="M214 132 C278 122 332 168 326 248 C295 245 272 230 260 202 Z" fill="#F293B0" {P_ST}/>
      <path d="M242 152 C288 158 310 194 304 236" {P_DASH_GOLD}/>
      <!-- Plump Cream-Wool Body & Cute Legs with Pastel Hooves -->
      <rect x="172" y="346" width="54" height="108" rx="26" fill="#FAF2E6" {P_ST}/>
      <rect x="172" y="418" width="54" height="36" rx="16" fill="#C79CE3" {P_ST_SM}/>
      <rect x="304" y="346" width="54" height="108" rx="26" fill="#FAF2E6" {P_ST}/>
      <rect x="304" y="418" width="54" height="36" rx="16" fill="#C79CE3" {P_ST_SM}/>
      <ellipse cx="272" cy="322" rx="116" ry="86" fill="#FAF2E6" {P_ST}/>
      <ellipse cx="272" cy="322" rx="96" ry="66" {P_DASH_PINK}/>
      <!-- Golden Star Cutie Patch on Flank -->
      <path d="M312 294 L320 314 L342 316 L325 330 L330 350 L312 339 L294 350 L299 330 L282 316 L304 314 Z" fill="#F7D262" stroke="#664A42" stroke-width="5"/>
      <!-- Golden Spiral Horn & Cute Ear -->
      <path d="M174 128 L138 42 L212 108 Z" fill="#F7D262" {P_ST}/>
      <line x1="158" y1="84" x2="188" y2="96" stroke="#FAF2E1" stroke-width="5"/>
      <ellipse cx="232" cy="116" rx="26" ry="44" transform="rotate(24 232 116)" fill="#FAF2E6" {P_ST}/>
      <ellipse cx="232" cy="118" rx="12" ry="24" transform="rotate(24 232 118)" fill="#F4A5B8"/>
      <!-- Adorable Unicorn Head & Soft Pink Muzzle -->
      <ellipse cx="182" cy="204" rx="88" ry="80" fill="#FAF2E6" {P_ST}/>
      <ellipse cx="116" cy="222" rx="46" ry="38" fill="#F8C6D2" {P_ST}/>
      <circle cx="104" cy="216" r="5.5" fill="#664A42"/>
      <circle cx="126" cy="216" r="5.5" fill="#664A42"/>
      <circle cx="174" cy="188" r="11" fill="#593F39"/>
      <circle cx="170" cy="184" r="3.5" fill="#FAF2E1"/>
      <ellipse cx="198" cy="212" rx="18" ry="11" fill="#F29EB0" opacity="0.72"/>
      <path d="M126 238 Q144 252 162 238" fill="none" stroke="#593F39" stroke-width="6.5" stroke-linecap="round"/>
      <!-- Forelock Tuft -->
      <path d="M150 132 Q188 106 218 148 Q182 152 150 132 Z" fill="#89D0E2" {P_ST_SM}/>
    """,
    "rainbow": f"""
      <!-- 5-Band Plush Stitched Wool Rainbow -->
      <path d="M88 338 A168 168 0 0 1 424 338" fill="none" stroke="#664A42" stroke-width="118" stroke-linecap="round"/>
      <path d="M88 338 A168 168 0 0 1 424 338" fill="none" stroke="#EB7B85" stroke-width="96" stroke-linecap="round"/>
      <path d="M114 338 A142 142 0 0 1 398 338" fill="none" stroke="#F7CE62" stroke-width="70" stroke-linecap="round"/>
      <path d="M140 338 A116 116 0 0 1 372 338" fill="none" stroke="#7CC88F" stroke-width="50" stroke-linecap="round"/>
      <path d="M164 338 A92 92 0 0 1 348 338" fill="none" stroke="#75BEE3" stroke-width="34" stroke-linecap="round"/>
      <path d="M100 338 A156 156 0 0 1 412 338" {P_DASH}/>
      <path d="M148 338 A108 108 0 0 1 364 338" {P_DASH}/>
      <!-- Fluffy Stitched Twin Clouds -->
      <path d="M44 366 C44 322 80 302 114 312 C132 274 190 274 208 312 C238 304 268 326 268 366 C268 394 248 408 220 408 L86 408 C58 408 44 392 44 366 Z" fill="#FAF2E4" {P_ST}/>
      <path d="M244 366 C244 322 280 302 314 312 C332 274 390 274 408 312 C438 304 468 326 468 366 C468 394 448 408 420 408 L286 408 C258 408 244 392 244 366 Z" fill="#FAF2E4" {P_ST}/>
      {cute_face(156, 358, 22, 7.5, 14)}
      {cute_face(356, 358, 22, 7.5, 14)}
    """,
    "star": f"""
      <!-- Plump Golden Wool Star -->
      <path d="M256 54 L314 176 L448 194 L350 288 L374 422 L256 356 L138 422 L162 288 L64 194 L198 176 Z" fill="#F8D264" {P_ST}/>
      <path d="M256 88 L302 186 L408 200 L330 276 L350 384 L256 332 L162 384 L182 276 L104 200 L210 186 Z" {P_DASH}/>
      {cute_face(256, 252, 34, 11, 20)}
    """,
    "foal": f"""
      <!-- Chestnut Fluffy Tail & Mane -->
      <path d="M365 295 C436 280 462 352 422 404 C392 426 364 396 378 362 Z" fill="#B57554" {P_ST}/>
      <path d="M214 142 C276 135 322 178 318 248 L254 218 Z" fill="#B57554" {P_ST}/>
      <!-- Warm Caramel-Wool Pony Foal -->
      <rect x="174" y="344" width="52" height="106" rx="24" fill="#E3BC94" {P_ST}/>
      <rect x="174" y="416" width="52" height="34" rx="14" fill="#8C5D49" {P_ST_SM}/>
      <rect x="302" y="344" width="52" height="106" rx="24" fill="#E3BC94" {P_ST}/>
      <rect x="302" y="416" width="52" height="34" rx="14" fill="#8C5D49" {P_ST_SM}/>
      <ellipse cx="272" cy="322" rx="112" ry="82" fill="#E3BC94" {P_ST}/>
      <!-- Stitched Felt Saddle Blanket -->
      <path d="M226 244 L322 244 L334 328 Q274 352 214 328 Z" fill="#77C2CE" {P_ST_SM}/>
      <path d="M236 258 L312 258 L320 318 Q274 336 228 318 Z" {P_DASH}/>
      <!-- Cute Ears & Head -->
      <ellipse cx="164" cy="116" rx="22" ry="40" transform="rotate(-18 164 116)" fill="#E3BC94" {P_ST}/>
      <ellipse cx="228" cy="116" rx="22" ry="40" transform="rotate(20 228 116)" fill="#E3BC94" {P_ST}/>
      <ellipse cx="184" cy="206" rx="84" ry="76" fill="#E3BC94" {P_ST}/>
      <ellipse cx="124" cy="224" rx="44" ry="34" fill="#F7E5CE" {P_ST}/>
      <circle cx="112" cy="218" r="5" fill="#664A42"/>
      <circle cx="132" cy="218" r="5" fill="#664A42"/>
      <circle cx="176" cy="188" r="10.5" fill="#593F39"/>
      <circle cx="172" cy="184" r="3.2" fill="#FAF2E1"/>
      <ellipse cx="198" cy="212" rx="16" ry="10" fill="#ED93A2" opacity="0.72"/>
      <path d="M132 238 Q148 250 164 238" fill="none" stroke="#593F39" stroke-width="6.5" stroke-linecap="round"/>
      <path d="M168 134 Q198 114 222 150 Q190 156 168 134 Z" fill="#B57554" {P_ST_SM}/>
    """,

    # 3. Mermaid set
    "mermaid": f"""
      <!-- Flowing Coral-Auburn Hair -->
      <path d="M138 188 C118 288 138 345 190 358 L322 358 C374 345 394 288 374 188 C362 96 150 96 138 188 Z" fill="#E67D6E" {P_ST}/>
      <path d="M158 192 C144 268 160 318 196 336" {P_DASH_GOLD}/>
      <!-- Shimmering Turquoise Scalloped Wool Tail & Fluke Fin -->
      <path d="M196 302 L316 302 C320 385 352 426 410 426 C392 468 332 474 280 450 C208 426 182 372 196 302 Z" fill="#5EC0B9" {P_ST}/>
      <path d="M214 324 C210 382 246 420 314 436" {P_DASH}/>
      <path d="M388 418 C432 372 464 388 446 432 C464 468 424 484 382 448 Z" fill="#7AD4CC" {P_ST}/>
      <!-- Arms & Shell Bodice -->
      <ellipse cx="164" cy="296" rx="34" ry="22" transform="rotate(-24 164 296)" fill="#FBE0C9" {P_ST_SM}/>
      <ellipse cx="348" cy="296" rx="34" ry="22" transform="rotate(24 348 296)" fill="#FBE0C9" {P_ST_SM}/>
      <rect x="200" y="256" width="112" height="58" rx="22" fill="#FBE0C9" {P_ST_SM}/>
      <circle cx="232" cy="290" r="24" fill="#C695DE" {P_ST_SM}/>
      <circle cx="280" cy="290" r="24" fill="#C695DE" {P_ST_SM}/>
      <!-- Face & Cute Starfish Hairclip -->
      <circle cx="256" cy="186" r="82" fill="#FBE0C9" {P_ST}/>
      <path d="M174 174 C188 106 246 98 256 106 C268 98 324 106 338 174 Q290 144 256 158 Q222 144 174 174 Z" fill="#E67D6E" {P_ST}/>
      <circle cx="318" cy="134" r="22" fill="#F7D262" {P_ST_SM}/>
      {cute_face(256, 194, 28, 9.5, 17)}
    """,
    "seahorse": f"""
      <!-- Scalloped Dorsal Fin -->
      <path d="M312 204 C378 188 394 282 324 304 Z" fill="#F7CF65" {P_ST}/>
      <path d="M326 224 Q356 244 330 282" {P_DASH}/>
      <!-- Curled Tangerine-Coral Wool Seahorse Body -->
      <path d="M196 152 C196 86 296 78 322 144 C344 202 336 276 300 326 C272 364 276 402 308 408 C338 412 344 380 322 368 C362 344 396 392 366 436 C332 480 236 468 214 402 C196 348 228 298 220 248 C216 226 196 218 168 216 L120 212 C100 210 98 176 122 174 L178 170 C190 168 196 162 196 152 Z" fill="#F29963" {P_ST}/>
      <path d="M242 128 C294 128 310 214 278 298 C250 364 246 426 304 434" {P_DASH}/>
      <!-- Cream Stitched Belly Stripes -->
      <path d="M236 238 Q266 242 280 258 M232 276 Q262 280 274 296 M228 314 Q256 318 266 332" fill="none" stroke="#FAF2E1" stroke-width="8" stroke-linecap="round"/>
      <!-- Crown Ridges & Cute Eye -->
      <circle cx="244" cy="156" r="11" fill="#593F39"/>
      <circle cx="240" cy="152" r="3.5" fill="#FAF2E1"/>
      <ellipse cx="228" cy="178" rx="15" ry="9" fill="#E8778C" opacity="0.72"/>
    """,
    "shell": f"""
      <!-- Plush Fluted Rose-Pink Scallop Shell -->
      <path d="M140 404 L74 248 C68 134 156 76 256 76 C356 76 444 134 438 248 L372 404 Z" fill="#F29EB4" {P_ST}/>
      <path d="M158 386 L100 246 C96 152 172 102 256 102 C340 102 416 152 412 246 L354 386 Z" {P_DASH}/>
      <!-- Radial Stitched Flutes -->
      <path d="M256 382 L256 102 M232 382 L162 122 M280 382 L350 122" fill="none" stroke="#FAF2E1" stroke-width="7" stroke-dasharray="14 11" stroke-linecap="round"/>
      <!-- Scallop Hinge Base & Luminous Cream Felt Pearl -->
      <rect x="132" y="378" width="248" height="46" rx="22" fill="#E27F9A" {P_ST}/>
      <circle cx="256" cy="306" r="64" fill="#FAF3E6" {P_ST}/>
      <circle cx="256" cy="306" r="46" {P_DASH_PINK}/>
    """,
    "kelp": f"""
      <!-- Twin Swaying Emerald & Seafoam Stitched Kelp Fronds -->
      <path d="M168 452 C110 356 218 264 152 152 C136 114 156 68 186 72 C228 118 272 216 212 316 C258 368 232 428 214 452 Z" fill="#5CA87B" {P_ST}/>
      <path d="M188 432 C164 352 220 264 176 112" {P_DASH}/>
      <path d="M306 452 C264 366 364 274 304 166 C288 128 310 82 340 86 C384 132 416 232 356 326 C392 376 368 430 348 452 Z" fill="#79C491" {P_ST}/>
      <path d="M326 432 C308 354 362 268 326 128" {P_DASH}/>
      <!-- Tiny Embroidered Bubbles -->
      <circle cx="104" cy="212" r="22" fill="#D5F2F8" {P_ST_SM}/>
      <circle cx="408" cy="146" r="18" fill="#D5F2F8" {P_ST_SM}/>
    """,

    # 4. Fairy set
    "fairy": f"""
      <!-- Soft Sky-Blue Stitched Fairy Wings -->
      <path d="M242 260 C120 156 44 218 68 294 C88 352 178 346 242 308 Z" fill="#B2E2F0" {P_ST}/>
      <path d="M270 260 C392 156 468 218 444 294 C424 352 334 346 270 308 Z" fill="#B2E2F0" {P_ST}/>
      <path d="M220 278 C134 214 96 248 110 290 C122 322 174 320 220 296" {P_DASH}/>
      <path d="M292 278 C378 214 416 248 402 290 C390 322 338 320 292 296" {P_DASH}/>
      <!-- Layered Sage Petal Dress -->
      <path d="M188 268 L324 268 L374 446 Q315 470 256 442 Q197 470 138 446 Z" fill="#7BC28A" {P_ST}/>
      <path d="M204 288 L308 288 L348 428 Q256 442 164 428 Z" {P_DASH}/>
      <!-- Golden Bob Hair & Flower Crown -->
      <circle cx="256" cy="182" r="88" fill="#F2C864" {P_ST}/>
      <circle cx="256" cy="196" r="76" fill="#FBE0C9" {P_ST}/>
      <path d="M180 184 C190 120 244 114 256 122 C268 114 322 120 332 184 Q288 156 256 168 Q224 156 180 184 Z" fill="#F2C864" {P_ST}/>
      <!-- Flower Crown Blossoms -->
      <circle cx="204" cy="122" r="22" fill="#F295AE" {P_ST_SM}/>
      <circle cx="256" cy="108" r="24" fill="#FAF2E4" {P_ST_SM}/>
      <circle cx="308" cy="122" r="22" fill="#C49CE3" {P_ST_SM}/>
      <circle cx="256" cy="108" r="9" fill="#F7D262"/>
      {cute_face(256, 202, 26, 9, 16)}
    """,
    "bunny": f"""
      <!-- Fluffy Tail & Tall Stitched Bunny Ears -->
      <circle cx="366" cy="396" r="44" fill="#FAF2E6" {P_ST}/>
      <ellipse cx="204" cy="134" rx="44" ry="102" transform="rotate(-10 204 134)" fill="#FAF2E6" {P_ST}/>
      <ellipse cx="204" cy="140" rx="22" ry="68" transform="rotate(-10 204 140)" fill="#F5B2C2"/>
      <ellipse cx="308" cy="134" rx="44" ry="102" transform="rotate(10 308 134)" fill="#FAF2E6" {P_ST}/>
      <ellipse cx="308" cy="140" rx="22" ry="68" transform="rotate(10 308 140)" fill="#F5B2C2"/>
      <!-- Plump Wool Body & Belly Patch -->
      <ellipse cx="256" cy="368" rx="108" ry="96" fill="#FAF2E6" {P_ST}/>
      <ellipse cx="256" cy="382" rx="68" ry="58" fill="#FBE0E6" {P_DASH_PINK}/>
      <!-- Paws -->
      <ellipse cx="184" cy="436" rx="46" ry="30" fill="#FAF2E6" {P_ST}/>
      <ellipse cx="328" cy="436" rx="46" ry="30" fill="#FAF2E6" {P_ST}/>
      <!-- Head & Cute Ribbon Bow -->
      <circle cx="256" cy="242" r="88" fill="#FAF2E6" {P_ST}/>
      <path d="M256 324 L208 298 L208 346 Z M256 324 L304 298 L304 346 Z" fill="#EB879B" {P_ST_SM}/>
      <circle cx="256" cy="324" r="14" fill="#F7D262" {P_ST_SM}/>
      <ellipse cx="256" cy="244" rx="14" ry="10" fill="#EC8C9E"/>
      {cute_face(256, 232, 32, 10, 18)}
    """,
    "mushroom": f"""
      <!-- Chunky Cream-Wool Stem -->
      <path d="M186 258 L326 258 L348 438 Q256 462 164 438 Z" fill="#F6E9D3" {P_ST}/>
      <path d="M204 282 L188 424 M308 282 L324 424" {P_DASH_PINK}/>
      <!-- Cheerful Berry-Red Stitched Toadstool Cap -->
      <path d="M62 278 C66 106 160 66 256 66 C352 66 446 106 450 278 Q256 318 62 278 Z" fill="#DE6C72" {P_ST}/>
      <path d="M90 260 C98 124 176 92 256 92 C336 92 414 124 422 260" {P_DASH}/>
      <!-- Stitched Cream Polka Dots -->
      <circle cx="158" cy="186" r="38" fill="#FAF2E4" {P_ST_SM}/>
      <circle cx="264" cy="144" r="44" fill="#FAF2E4" {P_ST_SM}/>
      <circle cx="364" cy="198" r="34" fill="#FAF2E4" {P_ST_SM}/>
      <circle cx="242" cy="238" r="24" fill="#FAF2E4" {P_ST_SM}/>
      <!-- Mossy Green Grass Base Tufts -->
      <ellipse cx="176" cy="442" rx="44" ry="22" fill="#76BA7F" {P_ST_SM}/>
      <ellipse cx="336" cy="442" rx="44" ry="22" fill="#76BA7F" {P_ST_SM}/>
      {cute_face(256, 356, 28, 9, 16)}
    """,
    "butterfly": f"""
      <!-- Upper Lush Monarch-Coral & Gold Wool Wings -->
      <path d="M244 254 C144 96 42 126 62 238 C76 306 164 316 244 294 Z" fill="#F29472" {P_ST}/>
      <path d="M268 254 C368 96 470 126 450 238 C436 306 348 316 268 294 Z" fill="#F29472" {P_ST}/>
      <!-- Lower Sunny Butter-Gold Wings -->
      <path d="M244 294 C156 298 92 356 126 416 C158 466 232 424 248 348 Z" fill="#F8D264" {P_ST}/>
      <path d="M268 294 C356 298 420 356 386 416 C354 466 280 424 264 348 Z" fill="#F8D264" {P_ST}/>
      <!-- Wing Embroidery & Heart Spots -->
      <circle cx="136" cy="212" r="34" fill="#FCE588" {P_ST_SM}/>
      <circle cx="376" cy="212" r="34" fill="#FCE588" {P_ST_SM}/>
      <circle cx="172" cy="378" r="22" fill="#F4A0B6" {P_ST_SM}/>
      <circle cx="340" cy="378" r="22" fill="#F4A0B6" {P_ST_SM}/>
      <path d="M98 186 Q142 152 198 198 M414 186 Q370 152 314 198" {P_DASH}/>
      <!-- Curly Antennae & Cute Body -->
      <path d="M238 144 Q208 86 176 96 M274 144 Q304 86 336 96" fill="none" stroke="#664A42" stroke-width="9" stroke-linecap="round"/>
      <circle cx="176" cy="96" r="12" fill="#F8D264" stroke="#664A42" stroke-width="6"/>
      <circle cx="336" cy="96" r="12" fill="#F8D264" stroke="#664A42" stroke-width="6"/>
      <rect x="224" y="182" width="64" height="218" rx="32" fill="#A6725B" {P_ST}/>
      <circle cx="256" cy="182" r="46" fill="#B88268" {P_ST}/>
      {cute_face(256, 182, 18, 7, 12)}
    """,

    # 5. Bakery set
    "bear": f"""
      <!-- Honey-Brown Felt Baker Bear -->
      <circle cx="164" cy="168" r="44" fill="#B9855D" {P_ST}/>
      <circle cx="164" cy="168" r="22" fill="#E9C39F"/>
      <circle cx="348" cy="168" r="44" fill="#B9855D" {P_ST}/>
      <circle cx="348" cy="168" r="22" fill="#E9C39F"/>
      <!-- Puffed Stitched White Chef Toque Hat -->
      <path d="M188 144 C154 96 196 52 232 76 C248 44 294 56 296 82 C332 68 358 112 324 144 Z" fill="#FAF3E6" {P_ST}/>
      <rect x="190" y="130" width="132" height="32" rx="10" fill="#FAF3E6" {P_ST_SM}/>
      <!-- Arms & Plump Body with Stitched Apron -->
      <ellipse cx="144" cy="348" rx="44" ry="34" transform="rotate(-24 144 348)" fill="#B9855D" {P_ST}/>
      <ellipse cx="368" cy="348" rx="44" ry="34" transform="rotate(24 368 348)" fill="#B9855D" {P_ST}/>
      <ellipse cx="256" cy="368" rx="108" ry="94" fill="#B9855D" {P_ST}/>
      <path d="M192 318 L320 318 L336 446 Q256 464 176 446 Z" fill="#FAF2E4" {P_ST_SM}/>
      <path d="M206 334 L306 334 L318 432 Q256 446 194 432 Z" {P_DASH_PINK}/>
      <path d="M256 404 C236 386 236 362 250 362 C255 362 256 370 256 370 C256 370 257 362 262 362 C276 362 276 386 256 404 Z" fill="#EB8296"/>
      <!-- Head & Snout -->
      <circle cx="256" cy="236" r="88" fill="#B9855D" {P_ST}/>
      <ellipse cx="256" cy="260" rx="46" ry="34" fill="#F2D7B9" {P_ST_SM}/>
      <ellipse cx="256" cy="248" rx="16" ry="11" fill="#593F39"/>
      {cute_face(256, 232, 34, 10, 16)}
    """,
    "cupcake": f"""
      <!-- Pleated Caramel Felt Wrapper -->
      <path d="M114 276 L398 276 L364 448 Q256 470 148 448 Z" fill="#E3A474" {P_ST}/>
      <path d="M174 286 L192 444 M256 286 L256 452 M338 286 L320 444" {P_DASH}/>
      <!-- Swirled Strawberry-Pink Wool Frosting -->
      <path d="M90 278 C84 206 142 178 166 178 C166 124 224 98 256 98 C288 98 346 124 346 178 C370 178 428 206 422 278 Q386 308 346 286 Q300 314 256 286 Q212 314 166 286 Q126 308 90 278 Z" fill="#F49EB5" {P_ST}/>
      <path d="M126 254 Q256 286 386 254" {P_DASH}/>
      <!-- Stitched Colorful Sprinkles -->
      <line x1="176" y1="216" x2="200" y2="200" stroke="#F8D764" stroke-width="11" stroke-linecap="round"/>
      <line x1="296" y1="196" x2="320" y2="212" stroke="#85D2C6" stroke-width="11" stroke-linecap="round"/>
      <line x1="234" y1="168" x2="262" y2="174" stroke="#FAF2E1" stroke-width="11" stroke-linecap="round"/>
      <line x1="336" y1="242" x2="358" y2="228" stroke="#C79CE3" stroke-width="11" stroke-linecap="round"/>
      <!-- Cherry on Top -->
      <path d="M256 76 Q278 44 304 54" fill="none" stroke="#664A42" stroke-width="8" stroke-linecap="round"/>
      <circle cx="256" cy="100" r="36" fill="#DE626E" {P_ST}/>
      <circle cx="242" cy="88" r="9" fill="#FAF2E1" opacity="0.75"/>
    """,
    "cake": f"""
      <!-- Bottom Vanilla-Cream Felt Tier -->
      <rect x="86" y="284" width="340" height="164" rx="26" fill="#F7E7CC" {P_ST}/>
      <path d="M86 322 Q132 360 172 322 Q214 360 256 322 Q298 360 340 322 Q380 360 426 322 L426 288 Q256 276 86 288 Z" fill="#F29EB4" {P_ST_SM}/>
      <rect x="108" y="368" width="296" height="58" rx="14" {P_DASH_PINK}/>
      <!-- Top Berry-Pink Tier -->
      <rect x="148" y="164" width="216" height="126" rx="24" fill="#F4A5BA" {P_ST}/>
      <path d="M148 198 Q186 232 220 198 Q256 232 292 198 Q326 232 364 198 L364 168 Q256 156 148 168 Z" fill="#FAF2E4" {P_ST_SM}/>
      <!-- Stitched Birthday Candle & Warm Felt Flame -->
      <rect x="236" y="88" width="40" height="80" rx="10" fill="#82CAD8" {P_ST_SM}/>
      <line x1="242" y1="112" x2="270" y2="128" stroke="#FAF2E1" stroke-width="6"/>
      <line x1="242" y1="138" x2="270" y2="154" stroke="#FAF2E1" stroke-width="6"/>
      <path d="M256 34 C282 62 280 88 256 92 C232 88 230 62 256 34 Z" fill="#F8D260" {P_ST_SM}/>
      <!-- Tiny Strawberries on Rim -->
      <circle cx="122" cy="276" r="18" fill="#DE6672" {P_ST_SM}/>
      <circle cx="390" cy="276" r="18" fill="#DE6672" {P_ST_SM}/>
    """,
    "whisk": f"""
      <!-- Chunky Honey-Wood Felt Handle -->
      <rect x="218" y="56" width="76" height="178" rx="34" fill="#D59868" {P_ST}/>
      <line x1="256" y1="84" x2="256" y2="210" {P_DASH}/>
      <!-- Cute Pink Tied Ribbon Bow -->
      <path d="M256 228 L192 204 L192 252 Z M256 228 L320 204 L320 252 Z" fill="#F092A8" {P_ST_SM}/>
      <circle cx="256" cy="228" r="16" fill="#F7D264" {P_ST_SM}/>
      <!-- Plush Stitched Whisk Balloon Wires -->
      <path d="M228 242 C132 310 132 454 256 454 C380 454 380 310 284 242 Z" fill="#D6E4EE" {P_ST}/>
      <ellipse cx="256" cy="350" rx="68" ry="102" fill="none" stroke="#664A42" stroke-width="10"/>
      <ellipse cx="256" cy="350" rx="30" ry="102" fill="none" stroke="#664A42" stroke-width="9"/>
      <line x1="256" y1="248" x2="256" y2="452" stroke="#FAF2E1" stroke-width="6" stroke-dasharray="14 10"/>
    """,

    # 6. Aquarium set
    "clownfish": f"""
      <!-- Scalloped Fins -->
      <path d="M356 256 L456 176 Q470 256 456 336 Z" fill="#EE834E" {P_ST}/>
      <path d="M196 154 C230 98 308 106 322 162 Z" fill="#EE834E" {P_ST}/>
      <path d="M214 348 C246 396 306 396 322 346 Z" fill="#EE834E" {P_ST}/>
      <!-- Plump Tangerine Clownfish Body -->
      <ellipse cx="228" cy="256" rx="164" ry="118" fill="#F29456" {P_ST}/>
      <!-- Stitched Cream Bands -->
      <path d="M188 144 Q168 256 188 368 L234 372 Q214 256 234 140 Z" fill="#FAF2E4" {P_ST_SM}/>
      <path d="M294 152 Q278 256 294 360 L334 348 Q318 256 334 164 Z" fill="#FAF2E4" {P_ST_SM}/>
      <path d="M210 162 Q192 256 210 352" {P_DASH_GOLD}/>
      <!-- Side Fin & Cute Face -->
      <ellipse cx="220" cy="284" rx="34" ry="22" transform="rotate(18 220 284)" fill="#F7C26B" {P_ST_SM}/>
      <circle cx="132" cy="236" r="13" fill="#593F39"/>
      <circle cx="128" cy="232" r="4" fill="#FAF2E1"/>
      <ellipse cx="144" cy="264" rx="17" ry="10" fill="#E8758A" opacity="0.72"/>
      <path d="M92 268 Q112 288 134 274" fill="none" stroke="#593F39" stroke-width="7.5" stroke-linecap="round"/>
    """,
    "octopus": f"""
      <!-- 6 Curling Stitched Tentacles -->
      <path d="M132 308 C88 356 84 434 128 446 C158 452 172 414 160 384" fill="#C48DD9" {P_ST}/>
      <path d="M182 326 C162 392 178 456 218 456 C246 454 248 414 234 384" fill="#C48DD9" {P_ST}/>
      <path d="M330 326 C350 392 334 456 294 456 C266 454 264 414 278 384" fill="#C48DD9" {P_ST}/>
      <path d="M380 308 C424 356 428 434 384 446 C354 452 340 414 352 384" fill="#C48DD9" {P_ST}/>
      <!-- Plump Lilac-Berry Dome Head -->
      <path d="M112 246 C112 112 182 68 256 68 C330 68 400 112 400 246 C400 322 344 362 256 362 C168 362 112 322 112 246 Z" fill="#C48DD9" {P_ST}/>
      <path d="M136 244 C136 134 194 94 256 94 C318 94 376 134 376 244" {P_DASH}/>
      <!-- Stitched Head Spots -->
      <circle cx="192" cy="144" r="22" fill="#E3B9F0"/>
      <circle cx="298" cy="132" r="28" fill="#E3B9F0"/>
      <circle cx="340" cy="184" r="16" fill="#E3B9F0"/>
      {cute_face(256, 250, 36, 11, 22)}
    """,
    "turtle": f"""
      <!-- Gentle Stitched Flippers & Cute Head -->
      <ellipse cx="148" cy="368" rx="48" ry="26" transform="rotate(-18 148 368)" fill="#85C78E" {P_ST}/>
      <ellipse cx="308" cy="368" rx="52" ry="26" transform="rotate(18 308 368)" fill="#85C78E" {P_ST}/>
      <circle cx="402" cy="242" r="62" fill="#85C78E" {P_ST}/>
      <circle cx="420" cy="230" r="11" fill="#593F39"/>
      <circle cx="416" cy="226" r="3.5" fill="#FAF2E1"/>
      <ellipse cx="416" cy="256" rx="16" ry="9" fill="#ED93A2" opacity="0.72"/>
      <path d="M412 270 Q432 282 448 266" fill="none" stroke="#593F39" stroke-width="6.5" stroke-linecap="round"/>
      <!-- Patchwork Stitched Emerald Wool Shell -->
      <path d="M62 324 C66 172 146 126 226 126 C306 126 376 172 380 324 Q222 354 62 324 Z" fill="#5DA372" {P_ST}/>
      <path d="M88 304 C94 188 156 150 226 150 C296 150 352 188 358 304" {P_DASH}/>
      <polygon points="224,174 282,216 260,282 188,282 166,216" fill="#7CC087" {P_ST_SM}/>
      <polygon points="224,194 264,224 248,268 200,268 184,224" {P_DASH_GOLD}/>
      <path d="M68 318 Q222 348 376 318 L368 350 Q222 378 76 350 Z" fill="#F2D79A" {P_ST_SM}/>
    """,
    "coral": f"""
      <!-- Vibrant Branching Coral-Pink & Apricot Wool Reef -->
      <path d="M162 448 C136 336 74 250 106 172 C130 116 190 132 192 222 C202 122 252 68 292 104 C330 138 292 226 286 276 C322 178 394 134 422 196 C446 250 382 342 352 448 Z" fill="#EB7E86" {P_ST}/>
      <path d="M192 426 Q172 308 144 186 M256 426 Q258 262 272 126 M314 426 Q352 308 394 214" {P_DASH}/>
      <!-- Cute Embroidered Polyp Dots -->
      <circle cx="136" cy="236" r="14" fill="#FAD2A8"/>
      <circle cx="272" cy="186" r="16" fill="#FAD2A8"/>
      <circle cx="384" cy="264" r="14" fill="#FAD2A8"/>
      <circle cx="222" cy="348" r="15" fill="#FAD2A8"/>
      <circle cx="304" cy="368" r="13" fill="#FAD2A8"/>
    """,
}


TRAY_SVG = """<!DOCTYPE html>
<html><head><meta charset="utf-8"><style>
html, body { margin:0; padding:0; width:512px; height:1536px; overflow:hidden; background:#DFC2A8; }
svg { display:block; width:512px; height:1536px; }
</style></head><body>
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 1536" width="512" height="1536">
  <rect width="512" height="1536" fill="#DFC2A8"/>
  <!-- Soft warm quilted oatmeal wool tray backing -->
  <rect x="26" y="26" width="460" height="1484" rx="34" fill="#E7CEB6" stroke="#C4A084" stroke-width="5"/>
  <rect x="44" y="44" width="424" height="1448" rx="26" fill="none" stroke="#FAF2E1" stroke-width="5.5" stroke-dasharray="18 14" stroke-linecap="round"/>
  <!-- Subtle horizontal stitched slot dividers (reusable wool swatch stock, ZERO empty sticker silhouettes) -->
  <line x1="68" y1="384" x2="444" y2="384" stroke="#C4A084" stroke-width="4" stroke-dasharray="12 12" stroke-linecap="round" opacity="0.65"/>
  <line x1="68" y1="768" x2="444" y2="768" stroke="#C4A084" stroke-width="4" stroke-dasharray="12 12" stroke-linecap="round" opacity="0.65"/>
  <line x1="68" y1="1152" x2="444" y2="1152" stroke="#C4A084" stroke-width="4" stroke-dasharray="12 12" stroke-linecap="round" opacity="0.65"/>
</svg></body></html>"""


def main() -> None:
    boards = {
        "princess": board_princess_svg(),
        "unicorn": board_unicorn_svg(),
        "mermaid": board_mermaid_svg(),
        "fairy": board_fairy_svg(),
        "bakery": board_bakery_svg(),
        "aquarium": board_aquarium_svg(),
    }
    with sync_playwright() as pw:
        browser = pw.chromium.launch(executable_path="/usr/bin/google-chrome", args=["--no-sandbox"])

        # 1. Render 6 dense wool-felt boards (2048x1536 RGB)
        bpage = browser.new_page(viewport={"width": 2048, "height": 1536}, device_scale_factor=1)
        for sid, html in boards.items():
            bpage.set_content(html, wait_until="load")
            png = bpage.screenshot(type="png")
            im = Image.open(io.BytesIO(png)).convert("RGB")
            im = apply_wool_felt_texture_rgb(im, strength=0.30)
            im.save(OUT / f"board-{sid}.png", "PNG", optimize=True)
            print(f"Wrote board-{sid}.png ({im.size})")

        # 2. Render oatmeal wool tray (512x1536 RGB)
        tpage = browser.new_page(viewport={"width": 512, "height": 1536}, device_scale_factor=1)
        tpage.set_content(TRAY_SVG, wait_until="load")
        timg = apply_wool_felt_texture_rgb(Image.open(io.BytesIO(tpage.screenshot(type="png"))).convert("RGB"), strength=0.34)
        timg.save(OUT / "tray-felt.png", "PNG", optimize=True)
        print(f"Wrote tray-felt.png ({timg.size})")

        # 3. Render 24 hand-stitched wool-felt appliqué cutouts (512x512 RGBA)
        ppage = browser.new_page(viewport={"width": 512, "height": 512}, device_scale_factor=1)
        for key, inner in PIECES_SVG.items():
            ppage.set_content(wrap_piece_svg(inner), wait_until="load")
            png = ppage.screenshot(type="png", omit_background=True)
            pim = Image.open(io.BytesIO(png)).convert("RGBA")
            pim = apply_wool_felt_texture_rgba(pim, strength=0.34)
            pim.save(OUT / f"piece-{key}.png", "PNG", optimize=True)
            print(f"Wrote piece-{key}.png ({pim.size})")

        browser.close()


if __name__ == "__main__":
    main()
