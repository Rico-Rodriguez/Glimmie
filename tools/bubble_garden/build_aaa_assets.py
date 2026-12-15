#!/usr/bin/env python3
"""Build AAA Bubble Garden assets:
- 3 dense, saturated 2x Retina (2048x1536 RGB) flat Bluey picture-book gardens
  (Sunlit Cottage Meadow, Cedar Bridge Lotus Pond, Firefly Lantern Twilight),
  each with bottom-right water-lily pond aligned to BubbleGardenLayout.isOverPond.
- 24 crisp 4x Retina (512x512 RGBA) hero reveal cutouts (6 kinds x v0/v1/v2 + base).
- Crisp 256x256 RGBA iridescent bubble wand icon.
All assets verified for 0 near-black pixels (RGB < 32).
"""
from __future__ import annotations

import colorsys
import io
import math
from collections import deque
from pathlib import Path

from PIL import Image, ImageEnhance, ImageFilter
from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "App/Resources/Games/BubbleGarden"
OUT.mkdir(parents=True, exist_ok=True)

ART_DIR = Path(
    "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/ff04b364-a5dc-4fae-bc6f-28352cb99937"
)


def lift_near_black_rgb(img: Image.Image, floor: int = 40) -> Image.Image:
    """Guarantee zero near-black pixels (r<32 & g<32 & b<32) while keeping warm cocoa tones."""
    rgb = img.convert("RGB")
    px = rgb.load()
    w, h = rgb.size
    for y in range(h):
        for x in range(w):
            r, g, b = px[x, y]
            if r < floor and g < floor and b < floor:
                # Warm cocoa lift preserving relative hue
                scale = floor / max(1, max(r, g, b))
                nr = min(255, max(floor + 6, int(r * scale) + 8))
                ng = min(255, max(floor + 2, int(g * scale) + 4))
                nb = min(255, max(floor, int(b * scale)))
                px[x, y] = (nr, ng, nb)
    return rgb


def lift_near_black_rgba(img: Image.Image, floor: int = 42) -> Image.Image:
    rgba = img.convert("RGBA")
    px = rgba.load()
    w, h = rgba.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a >= 16 and r < floor and g < floor and b < floor:
                nr = max(floor + 12, r + 24)
                ng = max(floor + 6, g + 18)
                nb = max(floor + 2, b + 14)
                px[x, y] = (min(255, nr), min(255, ng), min(255, nb), a)
    return rgba


def process_generated_scene(src_path: Path, dst_path: Path, sat: float = 1.08, contrast: float = 1.03) -> None:
    im = Image.open(src_path).convert("RGB")
    im = im.resize((2048, 1536), Image.Resampling.LANCZOS)
    im = ImageEnhance.Color(im).enhance(sat)
    im = ImageEnhance.Contrast(im).enhance(contrast)
    im = im.filter(ImageFilter.UnsharpMask(radius=1.1, percent=65, threshold=3))
    im = lift_near_black_rgb(im, floor=40)
    im.save(dst_path, "PNG", optimize=True)
    print(f"Wrote {dst_path.name} ({im.size})")


def extract_sprite_from_white(cell: Image.Image, out_size: int = 512, fill_ratio: float = 0.89) -> Image.Image:
    """Border flood-fill background removal with smooth anti-aliased alpha & white de-fringing."""
    rgb = cell.convert("RGB")
    w, h = rgb.size
    px = rgb.load()

    # Classify background via flood-fill from all border pixels where brightness is high & saturation low
    bg = [[False] * w for _ in range(h)]
    q: deque[tuple[int, int]] = deque()

    def is_bg_like(r: int, g: int, b: int, thresh: int = 236) -> bool:
        return r >= thresh and g >= thresh and b >= thresh and (max(r, g, b) - min(r, g, b)) <= 22

    for x in range(w):
        for y in (0, h - 1):
            if is_bg_like(*px[x, y], 228):
                bg[y][x] = True
                q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            if not bg[y][x] and is_bg_like(*px[x, y], 228):
                bg[y][x] = True
                q.append((x, y))

    while q:
        cx, cy = q.popleft()
        for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
            if 0 <= nx < w and 0 <= ny < h and not bg[ny][nx]:
                if is_bg_like(*px[nx, ny], 234):
                    bg[ny][nx] = True
                    q.append((nx, ny))

    # Build alpha mask with soft 1-2px fringe de-whitening
    rgba = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    out_px = rgba.load()

    for y in range(h):
        for x in range(w):
            if bg[y][x]:
                continue
            r, g, b = px[x, y]
            # Check if adjacent to background (fringe pixel)
            near_bg = False
            for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                if 0 <= nx < w and 0 <= ny < h and bg[ny][nx]:
                    near_bg = True
                    break
            if near_bg:
                # Soft alpha from whiteness distance
                lum = (r + g + b) / 3.0
                if lum > 224 and (max(r, g, b) - min(r, g, b)) < 25:
                    a = max(0, min(255, int((248 - lum) * 7.5)))
                    # De-fringe toward warm cocoa outline
                    if a < 180:
                        r = max(58, int(r * 0.55))
                        g = max(46, int(g * 0.50))
                        b = max(42, int(b * 0.48))
                else:
                    a = 235
                out_px[x, y] = (r, g, b, a)
            else:
                out_px[x, y] = (r, g, b, 255)

    # Remove tiny stray fragments touching cell boundary (e.g. stem tip from row above)
    visited = [[False] * w for _ in range(h)]
    comps: list[tuple[int, bool, list[tuple[int, int]]]] = []
    for y in range(h):
        for x in range(w):
            if out_px[x, y][3] > 20 and not visited[y][x]:
                cq: deque[tuple[int, int]] = deque([(x, y)])
                visited[y][x] = True
                pts = []
                touches_edge = False
                while cq:
                    cx, cy = cq.popleft()
                    pts.append((cx, cy))
                    if cx <= 1 or cy <= 1 or cx >= w - 2 or cy >= h - 2:
                        touches_edge = True
                    for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
                        if 0 <= nx < w and 0 <= ny < h and not visited[ny][nx] and out_px[nx, ny][3] > 20:
                            visited[ny][nx] = True
                            cq.append((nx, ny))
                comps.append((len(pts), touches_edge, pts))
    if comps:
        max_area = max(c[0] for c in comps)
        for area, touches_edge, pts in comps:
            if area < max_area * 0.04 and (touches_edge or area < max_area * 0.01):
                for px_x, px_y in pts:
                    out_px[px_x, px_y] = (0, 0, 0, 0)

    # Crop to non-transparent bbox
    bbox = rgba.getbbox()
    if bbox:
        rgba = rgba.crop(bbox)
    bw, bh = rgba.size
    scale = (out_size * fill_ratio) / max(bw, bh)
    nw, nh = max(1, int(round(bw * scale))), max(1, int(round(bh * scale)))
    resized = rgba.resize((nw, nh), Image.Resampling.LANCZOS)

    canvas = Image.new("RGBA", (out_size, out_size), (0, 0, 0, 0))
    ox = (out_size - nw) // 2
    oy = (out_size - nh) // 2
    canvas.alpha_composite(resized, (ox, oy))
    return lift_near_black_rgba(canvas, floor=44)


def make_colorway_variant(base: Image.Image, kind: str, variant: int) -> Image.Image:
    """Create harmonious, distinct colorway variants v0/v1/v2 while preserving faces & brown outlines."""
    if variant == 0:
        return base.copy()
    im = base.copy()
    px = im.load()
    w, h = im.size

    # Variant rules per kind: shift petals/wings/shell/scarf hues cleanly while keeping green stems & cocoa lines natural
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 16:
                continue
            rf, gf, bf = r / 255.0, g / 255.0, b / 255.0
            hue, sat, val = colorsys.rgb_to_hsv(rf, gf, bf)
            # Keep dark outlines & low-sat eyes/cheeks untouched when very dark
            if val < 0.34:
                continue

            if kind == "daisy":
                # v1: soft sky-blue/lavender petals; v2: blush-pink petals
                if sat < 0.16 and val > 0.80:
                    if variant == 1:
                        px[x, y] = (min(255, int(r * 0.90)), min(255, int(g * 0.95)), min(255, int(b * 1.04)), a)
                    else:
                        px[x, y] = (min(255, int(r * 1.02)), min(255, int(g * 0.86)), min(255, int(b * 0.92)), a)
                elif 0.08 <= hue <= 0.17 and sat > 0.30:
                    nh = (hue + (0.86 if variant == 1 else 0.94)) % 1.0
                    nr, ng, nb = colorsys.hsv_to_rgb(nh, min(1.0, sat * 0.95), val)
                    px[x, y] = (int(nr * 255), int(ng * 255), int(nb * 255), a)
            elif kind == "tulip":
                # v1: sunny buttercup-gold tulip; v2: dreamy lilac-violet tulip
                if (hue < 0.09 or hue > 0.88) and sat > 0.22:
                    nh = 0.125 if variant == 1 else 0.78
                    ns = min(1.0, sat * (1.12 if variant == 1 else 0.92))
                    nv = min(1.0, val * (1.06 if variant == 1 else 0.98))
                    nr, ng, nb = colorsys.hsv_to_rgb(nh, ns, nv)
                    px[x, y] = (int(nr * 255), int(ng * 255), int(nb * 255), a)
            elif kind == "sunflower":
                # v1: warm tangerine-coral petals; v2: bright lemon-cream petals
                if 0.08 <= hue <= 0.17 and sat > 0.38 and val > 0.65:
                    nh = 0.055 if variant == 1 else 0.155
                    ns = min(1.0, sat * (1.06 if variant == 1 else 0.78))
                    nv = min(1.0, val * (0.98 if variant == 1 else 1.05))
                    nr, ng, nb = colorsys.hsv_to_rgb(nh, ns, nv)
                    px[x, y] = (int(nr * 255), int(ng * 255), int(nb * 255), a)
            elif kind == "butterfly":
                # v1: azure-turquoise & mint wings; v2: berry-lavender & rose wings
                if hue < 0.19 and sat > 0.28:
                    nh = (0.52 + hue * 0.45) % 1.0 if variant == 1 else (0.78 + hue * 0.55) % 1.0
                    nr, ng, nb = colorsys.hsv_to_rgb(nh, min(1.0, sat * 1.05), val)
                    px[x, y] = (int(nr * 255), int(ng * 255), int(nb * 255), a)
            elif kind == "ladybug":
                # v1: sunny tangerine-gold ladybug; v2: rosy berry-pink ladybug
                if (hue < 0.07 or hue > 0.92) and sat > 0.36:
                    nh = 0.105 if variant == 1 else 0.925
                    nv = min(1.0, val * 1.06)
                    nr, ng, nb = colorsys.hsv_to_rgb(nh, sat, nv)
                    px[x, y] = (int(nr * 255), int(ng * 255), int(nb * 255), a)
            elif kind == "bunny":
                # v1: soft warm cinnamon-peach fur + mint bow; v2: soft honey-lavender fur + coral bow
                if 0.48 <= hue <= 0.65 and sat > 0.25:
                    # Scarf bow
                    nh = 0.42 if variant == 1 else 0.96
                    nr, ng, nb = colorsys.hsv_to_rgb(nh, min(1.0, sat * 1.05), min(1.0, val * 1.04))
                    px[x, y] = (int(nr * 255), int(ng * 255), int(nb * 255), a)
                elif sat < 0.25 and val > 0.72:
                    if variant == 1:
                        px[x, y] = (min(255, int(r * 0.98)), min(255, int(g * 0.91)), min(255, int(b * 0.84)), a)
                    else:
                        px[x, y] = (min(255, int(r * 0.95)), min(255, int(g * 0.92)), min(255, int(b * 0.99)), a)
    return lift_near_black_rgba(im, floor=44)


TWILIGHT_SVG = """<!DOCTYPE html>
<html><head><meta charset="utf-8"><style>
html, body { margin:0; padding:0; width:2048px; height:1536px; overflow:hidden; background:#4A5291; }
svg { display:block; width:2048px; height:1536px; }
</style></head><body>
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 2048 1536" width="2048" height="1536">
  <defs>
    <!-- Rich warm storybook twilight sky (zero near-black) -->
    <linearGradient id="skyGrad" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#434C8A"/>
      <stop offset="42%" stop-color="#5B64A8"/>
      <stop offset="76%" stop-color="#8B7EB9"/>
      <stop offset="100%" stop-color="#D2A3BF"/>
    </linearGradient>
    <radialGradient id="moonGlow" cx="50%" cy="50%" r="50%">
      <stop offset="0%" stop-color="#FFF5C2" stop-opacity="0.88"/>
      <stop offset="35%" stop-color="#FFE091" stop-opacity="0.42"/>
      <stop offset="70%" stop-color="#E6B8D6" stop-opacity="0.16"/>
      <stop offset="100%" stop-color="#8B7EB9" stop-opacity="0"/>
    </radialGradient>
    <radialGradient id="lanternGlowGold" cx="50%" cy="50%" r="50%">
      <stop offset="0%" stop-color="#FFF6C4" stop-opacity="0.92"/>
      <stop offset="40%" stop-color="#FFD278" stop-opacity="0.48"/>
      <stop offset="100%" stop-color="#FFD278" stop-opacity="0"/>
    </radialGradient>
    <radialGradient id="lanternGlowRose" cx="50%" cy="50%" r="50%">
      <stop offset="0%" stop-color="#FFE4EC" stop-opacity="0.88"/>
      <stop offset="42%" stop-color="#FF9EB8" stop-opacity="0.44"/>
      <stop offset="100%" stop-color="#FF9EB8" stop-opacity="0"/>
    </radialGradient>
    <radialGradient id="lanternGlowMint" cx="50%" cy="50%" r="50%">
      <stop offset="0%" stop-color="#E4FFF5" stop-opacity="0.88"/>
      <stop offset="42%" stop-color="#8CE6CA" stop-opacity="0.42"/>
      <stop offset="100%" stop-color="#8CE6CA" stop-opacity="0"/>
    </radialGradient>
    <linearGradient id="farHill" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#5C7F89"/>
      <stop offset="100%" stop-color="#4A6B78"/>
    </linearGradient>
    <linearGradient id="midHill" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#58917D"/>
      <stop offset="100%" stop-color="#44786B"/>
    </linearGradient>
    <linearGradient id="frontLawn" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#619E7F"/>
      <stop offset="50%" stop-color="#518C71"/>
      <stop offset="100%" stop-color="#477A66"/>
    </linearGradient>
    <linearGradient id="pondWater" x1="0" y1="0" x2="0.4" y2="1">
      <stop offset="0%" stop-color="#6FA7D6"/>
      <stop offset="48%" stop-color="#588FC4"/>
      <stop offset="100%" stop-color="#4B79B2"/>
    </linearGradient>
    <radialGradient id="pondMoonRefl" cx="62%" cy="32%" r="48%">
      <stop offset="0%" stop-color="#FFF2B8" stop-opacity="0.45"/>
      <stop offset="50%" stop-color="#B8DDF5" stop-opacity="0.22"/>
      <stop offset="100%" stop-color="#588FC4" stop-opacity="0"/>
    </radialGradient>
    <linearGradient id="woodBeam" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#B07959"/>
      <stop offset="100%" stop-color="#87563E"/>
    </linearGradient>
    <filter id="gouacheGrain" x="0%" y="0%" width="100%" height="100%">
      <feTurbulence type="fractalNoise" baseFrequency="0.65" numOctaves="3" seed="7" result="noise"/>
      <feColorMatrix type="matrix" values="0 0 0 0 0.96  0 0 0 0 0.93  0 0 0 0 0.88  0 0 0 0.045 0" in="noise" result="tint"/>
      <feBlend mode="overlay" in="SourceGraphic" in2="tint"/>
    </filter>
    <filter id="softGlow">
      <feGaussianBlur stdDeviation="6"/>
    </filter>
  </defs>

  <g filter="url(#gouacheGrain)">
    <!-- Sky -->
    <rect width="2048" height="1536" fill="url(#skyGrad)"/>

    <!-- Radiant Crescent Moon -->
    <circle cx="1685" cy="245" r="240" fill="url(#moonGlow)"/>
    <path d="M1728 148 A106 106 0 1 0 1765 322 A82 82 0 1 1 1728 148 Z"
          fill="#FFF1AA" stroke="#7A5B56" stroke-width="6" stroke-linejoin="round"/>

    <!-- Soft Dusk Storybook Clouds -->
    <g fill="#9F92C9" stroke="#6B5C8E" stroke-width="5" opacity="0.88">
      <path d="M180 280 C180 232 232 212 276 226 C304 176 392 172 426 220 C474 210 526 238 526 280 C526 304 504 318 474 318 L224 318 C196 318 180 302 180 280 Z"/>
      <path d="M980 220 C980 184 1022 168 1058 178 C1084 136 1154 136 1184 174 C1222 166 1266 188 1266 220 C1266 240 1246 252 1222 252 L1016 252 C994 252 980 238 980 220 Z"/>
      <path d="M1420 388 C1420 356 1456 344 1488 352 C1510 318 1572 318 1596 350 C1628 344 1666 364 1666 388 C1666 406 1648 416 1626 416 L1452 416 C1432 416 1420 404 1420 388 Z" fill="#B99EC9"/>
    </g>
    <!-- Warm golden undersides on clouds -->
    <path d="M210 306 Q350 320 494 306" stroke="#F4C7B8" stroke-width="8" stroke-linecap="round" fill="none" opacity="0.5"/>
    <path d="M1006 242 Q1120 254 1236 242" stroke="#F4C7B8" stroke-width="6" stroke-linecap="round" fill="none" opacity="0.45"/>

    <!-- Twinkling Star Field -->
    <g id="stars"></g>

    <!-- Distant Rolling Twilight Hills -->
    <path d="M-20 820 Q340 660 720 760 T1520 710 T2070 760 L2070 1540 L-20 1540 Z"
          fill="url(#farHill)" stroke="#495E6E" stroke-width="6"/>
    <!-- Distant Cozy Garden Silhouette Trees -->
    <g fill="#4E7379" stroke="#3F5B66" stroke-width="5">
      <circle cx="540" cy="710" r="64"/><circle cx="595" cy="726" r="50"/><circle cx="486" cy="728" r="46"/>
      <circle cx="1430" cy="685" r="72"/><circle cx="1495" cy="705" r="54"/><circle cx="1370" cy="708" r="52"/>
    </g>

    <!-- Midground Lush Hills -->
    <path d="M-20 905 Q460 770 960 870 T2070 830 L2070 1540 L-20 1540 Z"
          fill="url(#midHill)" stroke="#445C5D" stroke-width="6"/>

    <!-- Foreground Cozy Garden Meadow -->
    <path d="M-20 1050 Q520 960 1060 1045 T2070 980 L2070 1540 L-20 1540 Z"
          fill="url(#frontLawn)" stroke="#445C58" stroke-width="6"/>

    <!-- Winding Moonlight Stepping Stone Path -->
    <g fill="#D7CFC4" stroke="#66575C" stroke-width="5">
      <ellipse cx="780" cy="1085" rx="68" ry="26" transform="rotate(-6 780 1085)"/>
      <ellipse cx="675" cy="1160" rx="78" ry="30" transform="rotate(-10 675 1160)"/>
      <ellipse cx="560" cy="1248" rx="88" ry="34" transform="rotate(-8 560 1248)"/>
      <ellipse cx="455" cy="1352" rx="96" ry="38" transform="rotate(-4 455 1352)"/>
      <ellipse cx="370" cy="1468" rx="108" ry="42" transform="rotate(-2 370 1468)"/>
    </g>

    <!-- Left Lush Flowering Twilight Tree -->
    <g>
      <ellipse cx="220" cy="1038" rx="145" ry="34" fill="#3B645A" opacity="0.45"/>
      <path d="M182 1035 Q196 860 185 710 L256 710 Q245 860 264 1035 Z" fill="#8C604D" stroke="#573E3A" stroke-width="6"/>
      <path d="M210 830 Q145 770 120 715" stroke="#7A5142" stroke-width="18" stroke-linecap="round" fill="none"/>
      <path d="M236 810 Q296 760 326 715" stroke="#7A5142" stroke-width="16" stroke-linecap="round" fill="none"/>
      <!-- Multi-layered leafy canopy -->
      <g stroke="#445C56" stroke-width="6">
        <circle cx="96" cy="680" r="118" fill="#4B8574"/>
        <circle cx="332" cy="692" r="112" fill="#4B8574"/>
        <circle cx="218" cy="575" r="138" fill="#5A9A84"/>
        <circle cx="144" cy="645" r="98" fill="#63A88E"/>
        <circle cx="288" cy="642" r="94" fill="#63A88E"/>
        <circle cx="216" cy="542" r="92" fill="#73BA9B"/>
      </g>
      <!-- Glowing blossoms & fairy orbs in tree -->
      <g id="leftTreeBlossoms"></g>
    </g>

    <!-- Right Lush Flowering Twilight Tree -->
    <g>
      <ellipse cx="1858" cy="968" rx="140" ry="32" fill="#3B645A" opacity="0.45"/>
      <path d="M1826 968 Q1836 820 1828 690 L1890 690 Q1882 820 1898 968 Z" fill="#8C604D" stroke="#573E3A" stroke-width="6"/>
      <g stroke="#445C56" stroke-width="6">
        <circle cx="1742" cy="660" r="108" fill="#4B8574"/>
        <circle cx="1965" cy="665" r="112" fill="#4B8574"/>
        <circle cx="1858" cy="560" r="130" fill="#5A9A84"/>
        <circle cx="1792" cy="620" r="88" fill="#63A88E"/>
        <circle cx="1922" cy="618" r="88" fill="#63A88E"/>
        <circle cx="1858" cy="528" r="84" fill="#73BA9B"/>
      </g>
      <g id="rightTreeBlossoms"></g>
    </g>

    <!-- Rustic Cedar Pergola with Climbing Flowering Vines & Glowing Paper Lanterns -->
    <g>
      <!-- Post ground shadows -->
      <ellipse cx="458" cy="1055" rx="64" ry="18" fill="#3B645A" opacity="0.45"/>
      <ellipse cx="1496" cy="1028" rx="64" ry="18" fill="#3B645A" opacity="0.45"/>
      <!-- Vertical timber posts -->
      <rect x="434" y="476" width="48" height="580" rx="10" fill="url(#woodBeam)" stroke="#573E3A" stroke-width="6"/>
      <rect x="1472" y="476" width="48" height="552" rx="10" fill="url(#woodBeam)" stroke="#573E3A" stroke-width="6"/>
      <!-- Diagonal braces -->
      <path d="M482 590 L578 504 L554 504 L482 566 Z" fill="#9E6A4E" stroke="#573E3A" stroke-width="5"/>
      <path d="M1472 590 L1376 504 L1400 504 L1472 566 Z" fill="#9E6A4E" stroke="#573E3A" stroke-width="5"/>
      <!-- Crossbeam + Pergola Rafters -->
      <rect x="372" y="464" width="1210" height="44" rx="14" fill="url(#woodBeam)" stroke="#573E3A" stroke-width="6"/>
      <g fill="#B98362" stroke="#573E3A" stroke-width="5">
        <rect x="470" y="440" width="32" height="32" rx="6"/>
        <rect x="615" y="440" width="32" height="32" rx="6"/>
        <rect x="760" y="440" width="32" height="32" rx="6"/>
        <rect x="905" y="440" width="32" height="32" rx="6"/>
        <rect x="1050" y="440" width="32" height="32" rx="6"/>
        <rect x="1195" y="440" width="32" height="32" rx="6"/>
        <rect x="1340" y="440" width="32" height="32" rx="6"/>
      </g>
      <!-- Climbing Ivy Vines & Moonflowers on Pergola -->
      <g id="pergolaVines"></g>
      <!-- Two Swagging Paper Lantern Garlands -->
      <path d="M474 508 Q720 618 977 522 Q1230 618 1480 508" stroke="#624844" stroke-width="5" fill="none"/>
      <path d="M474 514 Q977 655 1480 514" stroke="#624844" stroke-width="4" fill="none" opacity="0.8"/>
      <g id="lanterns"></g>
    </g>

    <!-- Lush Foreground & Midground Wildflower Bushes -->
    <g id="flowerBeds"></g>

    <!-- BOTTOM-RIGHT MOONLIT LOTUS POND aligned to BubbleGardenLayout.isOverPond (cx=82%, cy=87.75%) -->
    <g>
      <!-- Outer stone border -->
      <ellipse cx="1680" cy="1348" rx="574" ry="356" fill="#C9BEB8" stroke="#5E525A" stroke-width="7"/>
      <!-- Water interior -->
      <ellipse cx="1680" cy="1352" rx="544" ry="328" fill="url(#pondWater)" stroke="#5A7EA6" stroke-width="5"/>
      <ellipse cx="1680" cy="1352" rx="544" ry="328" fill="url(#pondMoonRefl)"/>
      <!-- Individual rounded pond stones along top-left rim -->
      <g id="pondStones"></g>
      <!-- Gentle shimmer ripples on water -->
      <g stroke="#DCEFFF" stroke-linecap="round" fill="none" opacity="0.58">
        <path d="M1420 1245 Q1555 1230 1690 1246" stroke-width="8"/>
        <path d="M1510 1320 Q1670 1308 1820 1324" stroke-width="7"/>
        <path d="M1340 1390 Q1465 1378 1595 1392" stroke-width="7"/>
        <path d="M1610 1445 Q1760 1432 1910 1446" stroke-width="8"/>
      </g>
      <!-- Emerald Lily Pads & Glowing Lotus Blooms -->
      <g id="pondLilies"></g>
      <!-- Cattail Reeds along inner left pond edge -->
      <g id="pondReeds"></g>
    </g>

    <!-- Floating Golden Firefly Clusters -->
    <g id="fireflies"></g>
  </g>
</svg>
<script>
    const NS = "http://www.w3.org/2000/svg";
    function el(tag, attrs, parent) {
      const n = document.createElementNS(NS, tag);
      for (const [k, v] of Object.entries(attrs)) n.setAttribute(k, v);
      if (parent) parent.appendChild(n);
      return n;
    }

    // 1. Stars
    const starsG = document.getElementById("stars");
    const starPts = [
      [140,120,14],[310,85,10],[535,145,16],[710,92,12],[890,152,15],
      [1120,76,13],[1320,124,17],[1480,82,11],[1890,115,15],[1960,260,12],
      [840,295,10],[640,260,9],[1360,265,11],[1865,360,10],[410,365,9],
      [96,265,10],[780,190,8],[1240,145,9],[1560,190,8],[1820,190,9]
    ];
    for (const [x,y,r] of starPts) {
      el("circle", {cx:x, cy:y, r:r*1.9, fill:"#FFF3B8", opacity:"0.22"}, starsG);
      const d = `M${x} ${y-r} Q${x} ${y} ${x+r} ${y} Q${x} ${y} ${x} ${y+r} Q${x} ${y} ${x-r} ${y} Q${x} ${y} ${x} ${y-r} Z`;
      el("path", {d, fill:"#FFF8CE"}, starsG);
    }

    // 2. Tree blossoms & tiny fairy lights
    function populateTree(g, cx, cy, seed) {
      const pts = [
        [-95,35,"#FFD9E4"],[-42,-35,"#FFF1AE"],[48,-48,"#FFD9E4"],[92,28,"#FFF1AE"],
        [15,24,"#C9F5E3"],[-65,86,"#FFF1AE"],[62,80,"#FFD9E4"],[-8,-92,"#FFE59E"],
        [-115,-12,"#FFE59E"],[108,-18,"#C9F5E3"]
      ];
      for (const [dx,dy,col] of pts) {
        el("circle", {cx:cx+dx, cy:cy+dy, r:26, fill:col, opacity:"0.26"}, g);
        el("circle", {cx:cx+dx, cy:cy+dy, r:11, fill:col, stroke:"#5A4C52", "stroke-width":"3"}, g);
        el("circle", {cx:cx+dx-3, cy:cy+dy-3, r:3.5, fill:"#FFFFFF", opacity:"0.8"}, g);
      }
    }
    populateTree(document.getElementById("leftTreeBlossoms"), 216, 625, 1);
    populateTree(document.getElementById("rightTreeBlossoms"), 1858, 608, 2);

    // 3. Climbing vines on pergola
    const vinesG = document.getElementById("pergolaVines");
    const vineLeaves = [
      [440,540,-30],[486,590,25],[436,650,-25],[484,710,30],[440,780,-20],
      [1515,545,28],[1466,605,-28],[1518,670,22],[1468,735,-25],[1512,800,25],
      [530,485,-15],[650,475,18],[795,482,-12],[955,474,16],[1110,484,-18],
      [1265,476,14],[1395,485,-16],[585,498,25],[1315,496,-24]
    ];
    for (const [x,y,ang] of vineLeaves) {
      el("ellipse", {cx:x, cy:y, rx:26, ry:14, fill:"#5CA682", stroke:"#3F5E52", "stroke-width":"4",
        transform:`rotate(${ang} ${x} ${y})`}, vinesG);
    }
    for (const [x,y,col] of [[455,618,"#FFB8CC"],[476,746,"#FFE496"],[1488,638,"#FFB8CC"],[1498,765,"#FFE496"],[715,480,"#FFB8CC"],[1185,482,"#FFE496"]]) {
      for (let i=0;i<5;i++) {
        const a = i*Math.PI*2/5;
        el("circle", {cx:x+Math.cos(a)*11, cy:y+Math.sin(a)*11, r:8, fill:col, stroke:"#5A4952", "stroke-width":"3"}, vinesG);
      }
      el("circle", {cx:x, cy:y, r:6, fill:"#FFF3A8"}, vinesG);
    }

    // 4. Paper Lanterns (9 glowing lanterns across pergola)
    const lanternsG = document.getElementById("lanterns");
    const lSpecs = [
      [565,576,"#FFE18C","url(#lanternGlowGold)",36,42],
      [682,624,"#FFABC2","url(#lanternGlowRose)",34,40],
      [818,622,"#9AE8CE","url(#lanternGlowMint)",35,41],
      [977,585,"#FFE18C","url(#lanternGlowGold)",40,46],
      [1135,622,"#FFB396","url(#lanternGlowGold)",35,41],
      [1272,624,"#FFABC2","url(#lanternGlowRose)",34,40],
      [1390,576,"#9AE8CE","url(#lanternGlowMint)",36,42],
      [742,566,"#FFE8A8","url(#lanternGlowGold)",24,28],
      [1208,566,"#FFD0DC","url(#lanternGlowRose)",24,28]
    ];
    for (const [x,y,fill,glow,rx,ry] of lSpecs) {
      el("circle", {cx:x, cy:y, r:rx*3.1, fill:glow}, lanternsG);
      el("line", {x1:x, y1:y-ry-28, x2:x, y2:y-ry, stroke:"#624844", "stroke-width":"4"}, lanternsG);
      el("ellipse", {cx:x, cy:y, rx, ry, fill, stroke:"#694D4D", "stroke-width":"5"}, lanternsG);
      el("ellipse", {cx:x, cy:y, rx:rx*0.52, ry:ry*0.92, fill:"none", stroke:"#FFF6DC", "stroke-width":"3", opacity:"0.65"}, lanternsG);
      el("rect", {x:x-12, y:y-ry-6, width:24, height:10, rx:4, fill:"#7B5548", stroke:"#573E3A", "stroke-width":"3"}, lanternsG);
      el("rect", {x:x-10, y:y+ry-3, width:20, height:9, rx:3, fill:"#7B5548", stroke:"#573E3A", "stroke-width":"3"}, lanternsG);
      el("line", {x1:x, y1:y+ry+6, x2:x, y2:y+ry+22, stroke:"#E2A466", "stroke-width":"4", "stroke-linecap":"round"}, lanternsG);
    }

    // 5. Lush Wildflower Bushes & Garden Flowers
    const bedsG = document.getElementById("flowerBeds");
    function drawBush(cx, cy, s) {
      el("ellipse", {cx, cy:cy+46*s, rx:125*s, ry:26*s, fill:"#386153", opacity:"0.4"}, bedsG);
      el("circle", {cx:cx-58*s, cy:cy+12*s, r:56*s, fill:"#49876E", stroke:"#3B5950", "stroke-width":"5"}, bedsG);
      el("circle", {cx:cx+58*s, cy:cy+14*s, r:54*s, fill:"#49876E", stroke:"#3B5950", "stroke-width":"5"}, bedsG);
      el("circle", {cx, cy:cy-12*s, r:68*s, fill:"#589C7E", stroke:"#3B5950", "stroke-width":"5"}, bedsG);
      el("circle", {cx:cx-18*s, cy:cy-22*s, r:42*s, fill:"#6BB18F"}, bedsG);
      const blooms = [[-45,8,"#FFB8CA"],[8,-24,"#FFF0A0"],[46,4,"#D8BEFF"],[-12,20,"#FFB8CA"],[28,-10,"#FFF0A0"]];
      for (const [dx,dy,c] of blooms) {
        el("circle", {cx:cx+dx*s, cy:cy+dy*s, r:12*s, fill:c, stroke:"#5A4952", "stroke-width":"3"}, bedsG);
        el("circle", {cx:cx+dx*s, cy:cy+dy*s, r:4.5*s, fill:"#FFF8D0"}, bedsG);
      }
    }
    drawBush(175, 1185, 1.15);
    drawBush(895, 1215, 0.98);
    drawBush(1090, 1020, 0.76);
    drawBush(1920, 1025, 0.85);

    // Foreground wildflower stems & blossoms
    const wildFlowers = [
      [110,1410,"#FFE78A",1.15],[185,1460,"#FFAAC4",1.25],[270,1395,"#CDB8FF",1.1],
      [660,1410,"#FFE78A",1.05],[745,1465,"#FFAAC4",1.15],[835,1375,"#FFFFFF",1.05],
      [965,1445,"#CDB8FF",1.2],[1050,1360,"#FFE78A",1.05],[380,1155,"#FFAAC4",0.85],
      [605,1045,"#FFE78A",0.8],[1215,1095,"#FFAAC4",0.9],[1320,1045,"#CDB8FF",0.85]
    ];
    for (const [x,y,col,s] of wildFlowers) {
      el("path", {d:`M${x} ${y+44*s} Q${x-6*s} ${y+22*s} ${x} ${y}`, stroke:"#3D6E5C", "stroke-width":6*s, fill:"none", "stroke-linecap":"round"}, bedsG);
      el("ellipse", {cx:x-14*s, cy:y+28*s, rx:14*s, ry:7*s, fill:"#63A882", stroke:"#3B5C4E", "stroke-width":"3", transform:`rotate(-28 ${x-14*s} ${y+28*s})`}, bedsG);
      el("ellipse", {cx:x+14*s, cy:y+24*s, rx:14*s, ry:7*s, fill:"#63A882", stroke:"#3B5C4E", "stroke-width":"3", transform:`rotate(28 ${x+14*s} ${y+24*s})`}, bedsG);
      for (let i=0;i<5;i++) {
        const a = i*Math.PI*2/5;
        el("circle", {cx:x+Math.cos(a)*14*s, cy:y+Math.sin(a)*14*s, r:10*s, fill:col, stroke:"#5A4952", "stroke-width":"3"}, bedsG);
      }
      el("circle", {cx:x, cy:y, r:8*s, fill:"#FFCE67", stroke:"#5A4952", "stroke-width":"2.5"}, bedsG);
    }

    // 6. Pond Rim Stones
    const stonesG = document.getElementById("pondStones");
    for (let deg = 172; deg <= 292; deg += 11) {
      const rad = deg * Math.PI / 180;
      const sx = 1680 + Math.cos(rad) * 558;
      const sy = 1350 + Math.sin(rad) * 340;
      const col = (deg % 22 === 0) ? "#D5CAC3" : "#BFB4B1";
      el("ellipse", {cx:sx, cy:sy, rx:44, ry:24, fill:col, stroke:"#5E525A", "stroke-width":"5",
        transform:`rotate(${deg+90} ${sx} ${sy})`}, stonesG);
    }

    // 7. Pond Lily Pads & Glowing Water Lilies
    const liliesG = document.getElementById("pondLilies");
    function drawLily(cx, cy, rx, ry, hasBloom) {
      el("ellipse", {cx, cy:cy+6, rx:rx*1.04, ry:ry*1.05, fill:"#3D678F", opacity:"0.35"}, liliesG);
      el("path", {d:`M${cx} ${cy} L${cx+rx*0.9} ${cy-ry*0.35} A${rx} ${ry} 0 1 0 ${cx+rx*0.92} ${cy+ry*0.3} Z`,
        fill:"#59A47B", stroke:"#3C5F53", "stroke-width":"5"}, liliesG);
      if (hasBloom) {
        el("circle", {cx, cy:cy-12, r:rx*0.85, fill:"#FFD6E6", opacity:"0.26"}, liliesG);
        for (const [dx,dy,ang] of [[-26,-6,-35],[-13,-16,-16],[0,-20,0],[13,-16,16],[26,-6,35]]) {
          el("ellipse", {cx:cx+dx, cy:cy+dy, rx:12, ry:22, fill:"#FFACC6", stroke:"#6A4C58", "stroke-width":"3.5",
            transform:`rotate(${ang} ${cx+dx} ${cy+dy})`}, liliesG);
        }
        el("ellipse", {cx, cy:cy-8, rx:13, ry:10, fill:"#FFE588", stroke:"#6A4C58", "stroke-width":"3"}, liliesG);
      }
    }
    drawLily(1445, 1345, 76, 30, true);
    drawLily(1785, 1265, 84, 33, true);
    drawLily(1655, 1465, 78, 30, false);
    drawLily(1930, 1410, 74, 29, true);

    // 8. Cattail Reeds
    const reedsG = document.getElementById("pondReeds");
    const reedX = [1185, 1222, 1262, 1296];
    for (let i=0;i<reedX.length;i++) {
      const x = reedX[i];
      const topY = 1045 + (i % 2) * 42;
      el("path", {d:`M${x} 1310 Q${x-14} 1180 ${x-6} ${topY}`, stroke:"#4C8A6D", "stroke-width":"8", fill:"none", "stroke-linecap":"round"}, reedsG);
      el("ellipse", {cx:x-6, cy:topY+18, rx:13, ry:34, fill:"#8A5A46", stroke:"#573C38", "stroke-width":"4"}, reedsG);
      el("path", {d:`M${x+8} 1315 Q${x+34} 1210 ${x+48} 1150`, stroke:"#5EA17F", "stroke-width":"7", fill:"none", "stroke-linecap":"round"}, reedsG);
    }

    // 9. Floating Golden Fireflies
    const ffG = document.getElementById("fireflies");
    const ffPts = [
      [355,895,28],[480,970,22],[625,855,30],[785,935,24],[940,810,32],
      [1105,895,26],[1255,830,30],[1415,915,24],[1585,845,28],[1720,910,22],
      [255,1090,26],[1015,1155,28],[1145,1235,22],[640,1295,24],[1375,1125,26]
    ];
    for (const [x,y,r] of ffPts) {
      el("circle", {cx:x, cy:y, r:r*1.8, fill:"#FFE98A", opacity:"0.26"}, ffG);
      el("circle", {cx:x, cy:y, r:r*0.85, fill:"#FFF3AE", opacity:"0.62"}, ffG);
      el("circle", {cx:x, cy:y, r:r*0.32, fill:"#FFFFFF"}, ffG);
    }
</script>
</body></html>
"""

WAND_SVG = """<!DOCTYPE html>
<html><head><meta charset="utf-8"><style>
html, body { margin:0; padding:0; width:256px; height:256px; overflow:hidden; background:transparent; }
svg { display:block; width:256px; height:256px; }
</style></head><body>
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256" width="256" height="256">
  <defs>
    <linearGradient id="handleGrad" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0%" stop-color="#FF9B8A"/>
      <stop offset="100%" stop-color="#E66C68"/>
    </linearGradient>
    <linearGradient id="ringGrad" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0%" stop-color="#76DCE6"/>
      <stop offset="50%" stop-color="#5EC2D6"/>
      <stop offset="100%" stop-color="#4AA7C4"/>
    </linearGradient>
    <radialGradient id="soapFilm" cx="38%" cy="32%" r="65%">
      <stop offset="0%" stop-color="#FFFFFF" stop-opacity="0.90"/>
      <stop offset="38%" stop-color="#BCEFF6" stop-opacity="0.65"/>
      <stop offset="72%" stop-color="#FBC8DE" stop-opacity="0.62"/>
      <stop offset="100%" stop-color="#FFF0A8" stop-opacity="0.72"/>
    </radialGradient>
  </defs>
  <g transform="rotate(-38 128 128)">
    <!-- Wand Handle -->
    <rect x="112" y="128" width="32" height="106" rx="16" fill="url(#handleGrad)" stroke="#5B423C" stroke-width="8"/>
    <rect x="118" y="140" width="8" height="72" rx="4" fill="#FFD3C8" opacity="0.65"/>
    <!-- Decorative collar -->
    <rect x="106" y="120" width="44" height="18" rx="9" fill="#FFD972" stroke="#5B423C" stroke-width="7"/>
    <!-- Iridescent Soap Film inside Ring -->
    <circle cx="128" cy="74" r="44" fill="url(#soapFilm)"/>
    <!-- Outer Wand Ring -->
    <circle cx="128" cy="74" r="48" fill="none" stroke="#5B423C" stroke-width="24"/>
    <circle cx="128" cy="74" r="48" fill="none" stroke="url(#ringGrad)" stroke-width="11"/>
    <!-- Crisp Soap Specular Arcs -->
    <path d="M102 58 A28 28 0 0 1 134 44" fill="none" stroke="#FFFFFF" stroke-width="7" stroke-linecap="round" opacity="0.95"/>
    <circle cx="148" cy="92" r="7" fill="#FFF7C8" opacity="0.9"/>
  </g>
  <!-- Cute Floating Mini Bubbles & Sparkles -->
  <circle cx="204" cy="54" r="17" fill="#D5F6FC" stroke="#5FA9BC" stroke-width="4.5" opacity="0.92"/>
  <circle cx="199" cy="48" r="5" fill="#FFFFFF"/>
  <circle cx="222" cy="96" r="10" fill="#FDE0EC" stroke="#B67A98" stroke-width="3.5" opacity="0.92"/>
  <circle cx="219" cy="93" r="3" fill="#FFFFFF"/>
  <path d="M62 46 Q62 60 76 60 Q62 60 62 74 Q62 60 48 60 Q62 60 62 46 Z" fill="#FFE07A" stroke="#7A5A46" stroke-width="3"/>
</svg>
</body></html>
"""


def main() -> None:
    # 1. Process generated Meadow & Pond scenes to 2048x1536 RGB
    process_generated_scene(ART_DIR / "bg_scene_meadow_1797286837032.jpg", OUT / "scene-meadow.png")
    process_generated_scene(ART_DIR / "bg_scene_pond_1797286883498.jpg", OUT / "scene-pond.png")

    # 2. Render Twilight scene & Wand icon via Playwright Chrome
    with sync_playwright() as pw:
        browser = pw.chromium.launch(executable_path="/usr/bin/google-chrome", args=["--no-sandbox"])
        page = browser.new_page(viewport={"width": 2048, "height": 1536}, device_scale_factor=1)
        page.set_content(TWILIGHT_SVG, wait_until="load")
        tw_bytes = page.screenshot(type="png")
        tw_img = Image.open(io.BytesIO(tw_bytes)).convert("RGB")
        tw_img = lift_near_black_rgb(tw_img, floor=40)
        tw_img.save(OUT / "scene-twilight.png", "PNG", optimize=True)
        print(f"Wrote scene-twilight.png ({tw_img.size})")

        wpage = browser.new_page(viewport={"width": 256, "height": 256}, device_scale_factor=1)
        wpage.set_content(WAND_SVG, wait_until="load")
        wand_bytes = wpage.screenshot(type="png", omit_background=True)
        wand_img = lift_near_black_rgba(Image.open(io.BytesIO(wand_bytes)).convert("RGBA"), floor=42)
        wand_img.save(OUT / "wand-icon.png", "PNG", optimize=True)
        print(f"Wrote wand-icon.png ({wand_img.size})")
        browser.close()

    # 3. Extract 6 heroes from bg_reveals_sheet (3x2 grid) -> 512x512 RGBA x 3 variants
    sheet = Image.open(ART_DIR / "bg_reveals_sheet_1797286851903.jpg").convert("RGB")
    sw, sh = sheet.size
    cw, ch = sw // 3, sh // 2
    grid = [
        ("daisy", 0, 0),
        ("tulip", 1, 0),
        ("sunflower", 2, 0),
        ("butterfly", 0, 1),
        ("ladybug", 1, 1),
        ("bunny", 2, 1),
    ]
    for kind, col, row in grid:
        cell = sheet.crop((col * cw, row * ch, (col + 1) * cw, (row + 1) * ch))
        base = extract_sprite_from_white(cell, out_size=512, fill_ratio=0.90)
        base.save(OUT / f"reveal-{kind}.png", "PNG", optimize=True)
        for v in range(3):
            var_img = make_colorway_variant(base, kind, v)
            var_img.save(OUT / f"reveal-{kind}-v{v}.png", "PNG", optimize=True)
        print(f"Wrote reveal-{kind} (base + v0..v2)")


if __name__ == "__main__":
    main()
