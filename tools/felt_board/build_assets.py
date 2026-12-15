#!/usr/bin/env python3
"""Handcrafted matte woven wool-felt asset pipeline for Glimmie Felt Board.

Strictly matte wool-felt fabric craft — ZERO glossy/plastic shine, ZERO sticker
peel clone silhouettes! Combines crisp layered appliqué SVGs (rasterized via
headless Chromium) with procedural multi-scale heathered wool-fiber weave texture
and soft matte felt-ply shadows in Pillow.

Generates under App/Resources/Games/FeltBoard/:
- 6 dense 2x Retina (2048x1536 RGB) stitched wool-felt diorama backdrops:
  board-{princess,unicorn,mermaid,fairy,bakery,aquarium}.png
- 24 crisp 4x Retina (512x512 RGBA) hand-stitched appliqué wool-felt cutouts:
  piece-{key}.png for all 24 canonical keys across the 6 scenes
- 1 warm oatmeal woven wool-felt tray texture: tray-felt.png (512x1536 RGB)
- Dense press-and-smooth host proof under docs/art/proof/native-aaa-bubble-felt-crisp/
"""

from __future__ import annotations

import io
import math
import random
from pathlib import Path
from typing import Dict, List, Tuple

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont
from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / "App/Resources/Games/FeltBoard"
PROOF_DIR = ROOT / "docs/art/proof/native-aaa-bubble-felt-crisp"
CHROME_PATH = "/usr/bin/google-chrome"

THREAD = "#FFF7EA"
THREAD_WARM = "#F2E2C8"
THREAD_DARK = "#78574C"
FELT_EDGE = "#7B5B51"
BUTTON_INK = "#5A423B"
BLUSH = "#EE9EA8"

INVENTORY: Dict[str, List[str]] = {
    "princess": ["princess", "crown", "carriage", "rose"],
    "unicorn": ["unicorn", "rainbow", "star", "foal"],
    "mermaid": ["mermaid", "seahorse", "shell", "kelp"],
    "fairy": ["fairy", "bunny", "mushroom", "butterfly"],
    "bakery": ["bear", "cupcake", "cake", "whisk"],
    "aquarium": ["clownfish", "octopus", "turtle", "coral"],
}


def count_near_black(img: Image.Image, threshold: int = 32) -> int:
    if img.mode == "RGBA":
        return sum(1 for r, g, b, a in img.getdata() if a >= 24 and r < threshold and g < threshold and b < threshold)
    return sum(1 for r, g, b in img.convert("RGB").getdata() if r < threshold and g < threshold and b < threshold)


def make_wool_tile(size: int = 256, seed: int = 42, strength: int = 12) -> Image.Image:
    """Create a seamless matte heathered wool-felt micro-texture tile (grayscale centered at 128)."""
    rng = random.Random(seed)
    base = Image.new("L", (size, size), 128)
    px = base.load()
    for y in range(size):
        for x in range(size):
            # Fine cross-weave + organic fiber speckle (strictly matte, subtle!)
            weave = ((x + y) % 4 == 0) * 3 - ((x - y) % 4 == 0) * 2
            px[x, y] = max(96, min(160, 128 + weave + rng.randint(-strength, strength)))
    d = ImageDraw.Draw(base)
    # Tiny curved wool micro-fibers (subtle, organic)
    for _ in range(420):
        x0 = rng.randint(0, size - 1)
        y0 = rng.randint(0, size - 1)
        ang = rng.uniform(0, math.tau)
        ln = rng.uniform(3.5, 9.0)
        x1 = x0 + math.cos(ang) * ln
        y1 = y0 + math.sin(ang) * ln
        val = 144 if rng.random() > 0.45 else 112
        d.line((x0, y0, x1, y1), fill=val, width=1)
    return base.filter(ImageFilter.GaussianBlur(radius=0.45))


def apply_wool_felt_texture(img: Image.Image, tile: Image.Image, amount: float = 0.72) -> Image.Image:
    """Apply subtle matte heathered wool-felt weave strictly inside opaque pixels."""
    w, h = img.size
    tiled = Image.new("L", (w, h))
    tw, th = tile.size
    for y in range(0, h, th):
        for x in range(0, w, tw):
            tiled.paste(tile, (x, y))
    # Build subtle signed-delta overlay around neutral gray using soft-light / multiply-screen blend
    has_alpha = img.mode == "RGBA"
    rgb = img.convert("RGB")
    alpha = img.getchannel("A") if has_alpha else None
    t_rgb = Image.merge("RGB", (tiled, tiled, tiled))
    # Shift tile contrast softly
    neutral = Image.new("RGB", (w, h), (128, 128, 128))
    soft_tile = Image.blend(neutral, t_rgb, amount)
    # Soft-light approximation: blend multiply with screen via 50/50 around 128 -> keeps brightness exact!
    darker = ImageChops.multiply(rgb, soft_tile)
    lighter = ImageChops.screen(rgb, ImageChops.invert(ImageChops.invert(soft_tile)))
    # Actually simplest exact zero-drift texture: rgb + (tile - 128) * 0.42 via fast point/blend!
    # ImageChops.overlay blends neutral 128 cleanly without color shift!
    textured = ImageChops.overlay(rgb, soft_tile)
    out = Image.blend(rgb, textured, 0.55)
    if has_alpha:
        out = out.convert("RGBA")
        out.putalpha(alpha)
    return out


def add_felt_ply_edge(rgba: Image.Image) -> Image.Image:
    """Add soft 2mm matte felt-ply thickness shadow under stitched cutout without any gloss."""
    w, h = rgba.size
    alpha = rgba.getchannel("A")
    # Slight warm cocoa-mauve matte fabric shadow offset (3, 5)
    shadow = Image.new("RGBA", (w, h), (88, 64, 58, 0))
    sh_a = alpha.filter(ImageFilter.GaussianBlur(radius=2.2)).point(lambda v: int(v * 0.34))
    shadow.putalpha(sh_a)
    canvas = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    canvas.alpha_composite(shadow, (3, 5))
    canvas.alpha_composite(rgba, (0, 0))
    return canvas


class SVGBatchRenderer:
    def __init__(self):
        self._pw = None
        self._browser = None
        self._page = None
        self._vp = None

    def __enter__(self):
        self._pw = sync_playwright().start()
        self._browser = self._pw.chromium.launch(
            executable_path=CHROME_PATH,
            args=["--no-sandbox", "--disable-gpu", "--disable-dev-shm-usage"],
        )
        return self

    def __exit__(self, *args):
        if self._page:
            self._page.close()
        if self._browser:
            self._browser.close()
        if self._pw:
            self._pw.stop()

    def render(self, svg: str, w: int, h: int, scale: float, transparent: bool = False) -> Image.Image:
        key = (w, h, scale)
        if self._page is None or self._vp != key:
            if self._page:
                self._page.close()
            self._page = self._browser.new_page(viewport={"width": w, "height": h}, device_scale_factor=scale)
            self._vp = key
        bg = "transparent" if transparent else "#F5E5D6"
        html = (
            f"<!doctype html><html><head><style>"
            f"html,body{{margin:0;padding:0;width:{w}px;height:{h}px;overflow:hidden;background:{bg};}}"
            f"svg{{display:block;shape-rendering:geometricPrecision;}}</style></head>"
            f"<body>{svg}</body></html>"
        )
        self._page.set_content(html, wait_until="load")
        raw = self._page.screenshot(omit_background=transparent, type="png", clip={"x": 0, "y": 0, "width": w, "height": h})
        return Image.open(io.BytesIO(raw)).convert("RGBA" if transparent else "RGB")


def wrap(w: int, h: int, body: str) -> str:
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}" '
        f'stroke-linecap="round" stroke-linejoin="round">{body}</svg>'
    )


def star_poly(cx: float, cy: float, ro: float, ri: float, n: int = 5) -> str:
    pts = []
    for i in range(n * 2):
        a = -math.pi / 2 + i * math.pi / n
        r = ro if i % 2 == 0 else ri
        pts.append(f"{cx + math.cos(a)*r:.1f},{cy + math.sin(a)*r:.1f}")
    return " ".join(pts)


def stitched_border_frame(col: str = THREAD) -> str:
    return (
        f'<rect x="18" y="18" width="988" height="732" rx="22" fill="none" '
        f'stroke="{col}" stroke-width="4" stroke-dasharray="14 11" opacity="0.78"/>'
    )


def felt_cloud(cx: float, cy: float, scale: float = 1.0, fill: str = "#FDF7EE") -> str:
    return f"""
    <g transform="translate({cx},{cy}) scale({scale:.2f})">
      <path d="M-54 14 C-66 14 -70 -6 -52 -10 C-48 -32 -16 -38 -2 -22 C14 -38 48 -30 50 -8 C68 -4 68 16 50 16 Z"
            fill="{fill}" stroke="{FELT_EDGE}" stroke-width="2.4"/>
      <path d="M-46 8 C-54 8 -56 -2 -44 -5 C-40 -22 -16 -26 -4 -14 C10 -26 38 -20 40 -3 C52 0 52 10 42 10 Z"
            fill="none" stroke="{THREAD_WARM}" stroke-width="2.2" stroke-dasharray="6 5"/>
    </g>
    """


def felt_flower(cx: float, cy: float, petal: str, center: str = "#F5CC5F", scale: float = 1.0) -> str:
    petals = "".join(
        f'<circle cx="{math.cos(i*math.tau/5)*10:.1f}" cy="{math.sin(i*math.tau/5)*10:.1f}" r="8" fill="{petal}" stroke="{FELT_EDGE}" stroke-width="1.6"/>'
        for i in range(5)
    )
    return f"""
    <g transform="translate({cx},{cy}) scale({scale:.2f})">
      {petals}
      <circle cx="0" cy="0" r="6" fill="{center}" stroke="{FELT_EDGE}" stroke-width="1.6"/>
      <circle cx="-1.5" cy="0" r="1.2" fill="{THREAD_DARK}"/><circle cx="1.5" cy="0" r="1.2" fill="{THREAD_DARK}"/>
    </g>
    """


# ---------------------------------------------------------------------------
# 6 Dense Handcrafted Woven Wool-Felt Backdrop Dioramas (1024x768 -> 2048x1536)
# ---------------------------------------------------------------------------

def render_board_princess() -> str:
    bunting = "".join(
        f'<polygon points="{318+i*56},116 {368+i*56},116 {343+i*56},162" fill="{["#F4CF65","#F2A8AE","#98CBD1","#C9B4E6"][i%4]}" stroke="{FELT_EDGE}" stroke-width="2.2"/>'
        for i in range(7)
    )
    body = f"""
    <rect width="1024" height="768" fill="#F2D8DF"/>
    <!-- Quilted castle wall arched alcoves -->
    <path d="M68 552 L68 206 A126 126 0 0 1 320 206 L320 552 Z" fill="#C2E2E6" stroke="{FELT_EDGE}" stroke-width="3"/>
    <path d="M84 544 L84 212 A110 110 0 0 1 304 212 L304 544 Z" fill="none" stroke="{THREAD}" stroke-width="3" stroke-dasharray="10 8"/>
    <path d="M704 552 L704 206 A126 126 0 0 1 956 206 L956 552 Z" fill="#C2E2E6" stroke="{FELT_EDGE}" stroke-width="3"/>
    <path d="M720 544 L720 212 A110 110 0 0 1 940 212 L940 544 Z" fill="none" stroke="{THREAD}" stroke-width="3" stroke-dasharray="10 8"/>
    <!-- Stitched clouds & rose towers visible through castle arches -->
    {felt_cloud(194, 244, 0.88)}
    {felt_cloud(830, 234, 0.85)}
    <path d="M76 544 Q194 454 312 544 Z" fill="#A6CB93" stroke="{FELT_EDGE}" stroke-width="2.2"/>
    <path d="M712 544 Q830 454 948 544 Z" fill="#A6CB93" stroke="{FELT_EDGE}" stroke-width="2.2"/>
    <!-- Twin embroidered castle pillars & scalloped velvet drape -->
    <rect x="336" y="76" width="52" height="480" rx="8" fill="#E8C3A4" stroke="{FELT_EDGE}" stroke-width="2.6"/>
    <line x1="362" y1="92" x2="362" y2="540" stroke="{THREAD}" stroke-width="2.4" stroke-dasharray="9 8"/>
    <rect x="636" y="76" width="52" height="480" rx="8" fill="#E8C3A4" stroke="{FELT_EDGE}" stroke-width="2.6"/>
    <line x1="662" y1="92" x2="662" y2="540" stroke="{THREAD}" stroke-width="2.4" stroke-dasharray="9 8"/>
    <path d="M312 114 Q512 152 712 114" fill="none" stroke="{FELT_EDGE}" stroke-width="3"/>
    {bunting}
    <!-- Appliquéd royal medallion tapestry in center -->
    <circle cx="512" cy="306" r="68" fill="#FAE9EE" stroke="{FELT_EDGE}" stroke-width="2.6"/>
    <circle cx="512" cy="306" r="56" fill="none" stroke="#E5A2B4" stroke-width="3" stroke-dasharray="8 7"/>
    <polygon points="{star_poly(512, 306, 26, 12, 5)}" fill="#F4CF65" stroke="{FELT_EDGE}" stroke-width="2.2"/>
    <!-- Stitched stone floor + royal buttercup braided felt rug -->
    <rect x="0" y="546" width="1024" height="222" fill="#E4B9AE" stroke="{FELT_EDGE}" stroke-width="2.8"/>
    <line x1="0" y1="560" x2="1024" y2="560" stroke="{THREAD}" stroke-width="3" stroke-dasharray="12 10"/>
    <ellipse cx="512" cy="662" rx="314" ry="74" fill="#F4D793" stroke="{FELT_EDGE}" stroke-width="2.8"/>
    <ellipse cx="512" cy="662" rx="284" ry="58" fill="#FBE9BC" stroke="{THREAD}" stroke-width="3" stroke-dasharray="10 8"/>
    <!-- Appliquéd rose bushes flanking archway bases -->
    {felt_flower(122, 578, "#E893A4", "#F4CF65", 1.1)}
    {felt_flower(168, 594, "#F7C5CE", "#F4CF65", 0.9)}
    {felt_flower(858, 594, "#F7C5CE", "#F4CF65", 0.9)}
    {felt_flower(904, 578, "#E893A4", "#F4CF65", 1.1)}
    {stitched_border_frame()}
    """
    return wrap(1024, 768, body)


def render_board_unicorn() -> str:
    stars = [(146, 118, 16), (264, 174, 12), (766, 128, 18), (878, 186, 14), (512, 92, 15)]
    star_svg = "".join(f'<polygon points="{star_poly(x,y,r,r*0.46,5)}" fill="#F6D574" stroke="{FELT_EDGE}" stroke-width="2"/>' for x, y, r in stars)
    body = f"""
    <rect width="1024" height="768" fill="#DCE9F6"/>
    <!-- Stitched pastel rainbow arch across sky -->
    <path d="M188 476 A324 324 0 0 1 836 476" fill="none" stroke="#E8939B" stroke-width="32"/>
    <path d="M220 476 A292 292 0 0 1 804 476" fill="none" stroke="#F4CF74" stroke-width="32"/>
    <path d="M252 476 A260 260 0 0 1 772 476" fill="none" stroke="#9CCAA0" stroke-width="32"/>
    <path d="M284 476 A228 228 0 0 1 740 476" fill="none" stroke="#9AC6E6" stroke-width="32"/>
    <path d="M316 476 A196 196 0 0 1 708 476" fill="none" stroke="#C5B3E3" stroke-width="32"/>
    <path d="M204 476 A308 308 0 0 1 820 476" fill="none" stroke="{THREAD}" stroke-width="2.6" stroke-dasharray="10 9"/>
    <path d="M268 476 A244 244 0 0 1 756 476" fill="none" stroke="{THREAD}" stroke-width="2.6" stroke-dasharray="10 9"/>
    {star_svg}
    {felt_cloud(184, 444, 1.25)}
    {felt_cloud(842, 438, 1.25)}
    {felt_cloud(394, 174, 0.85)}
    <!-- Layered stitched pastel-felt rolling meadow hills -->
    <path d="M0 508 Q256 416 534 484 Q784 416 1024 478 L1024 768 L0 768 Z" fill="#B5D69E" stroke="{FELT_EDGE}" stroke-width="2.8"/>
    <path d="M0 520 Q256 428 534 496 Q784 428 1024 490" fill="none" stroke="{THREAD}" stroke-width="3" stroke-dasharray="12 10"/>
    <path d="M0 598 Q318 524 646 588 Q842 624 1024 562 L1024 768 L0 768 Z" fill="#9BC387" stroke="{FELT_EDGE}" stroke-width="2.8"/>
    <path d="M0 610 Q318 536 646 600 Q842 636 1024 574" fill="none" stroke="{THREAD}" stroke-width="3" stroke-dasharray="12 10"/>
    {felt_flower(122, 654, "#F6C2CC", "#F6D574", 1.1)}
    {felt_flower(238, 694, "#FDF7EE", "#F6D574", 0.95)}
    {felt_flower(776, 686, "#D6C4EE", "#F6D574", 1.05)}
    {felt_flower(896, 646, "#F6C2CC", "#F6D574", 1.1)}
    {felt_flower(516, 706, "#FDF7EE", "#F6D574", 0.95)}
    {stitched_border_frame()}
    """
    return wrap(1024, 768, body)


def render_board_mermaid() -> str:
    waves = []
    for wy, col in [(164, "#A7DADF"), (292, "#92CDD6"), (428, "#7EBEC9")]:
        d = f"M0 {wy} " + " ".join(f"Q{x+64} {wy-28} {x+128} {wy}" for x in range(0, 1024, 128)) + " L1024 768 L0 768 Z"
        s = f"M0 {wy+12} " + " ".join(f"Q{x+64} {wy-16} {x+128} {wy+12}" for x in range(0, 1024, 128))
        waves.append(f'<path d="{d}" fill="{col}" stroke="{FELT_EDGE}" stroke-width="2.4"/>')
        waves.append(f'<path d="{s}" fill="none" stroke="{THREAD}" stroke-width="2.6" stroke-dasharray="11 9" opacity="0.82"/>')
    bubbles = [(154, 212, 16), (204, 152, 11), (824, 194, 18), (878, 138, 12), (512, 138, 14)]
    bub_svg = "".join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#E6F7F8" stroke="{FELT_EDGE}" stroke-width="2"/>' for x, y, r in bubbles)
    body = f"""
    <rect width="1024" height="768" fill="#BDE4E8"/>
    {''.join(waves)}
    {bub_svg}
    <!-- Stitched sandy seabed -->
    <path d="M0 584 Q280 538 564 584 Q800 622 1024 562 L1024 768 L0 768 Z" fill="#EDD6B2" stroke="{FELT_EDGE}" stroke-width="2.8"/>
    <path d="M0 598 Q280 552 564 598 Q800 636 1024 576" fill="none" stroke="{THREAD}" stroke-width="3" stroke-dasharray="12 10"/>
    <!-- Appliquéd coral reefs & giant pearl scallop shell -->
    <path d="M84 624 C74 544 102 496 126 534 C142 478 184 494 176 558 C206 534 232 574 206 624 Z" fill="#EA9792" stroke="{FELT_EDGE}" stroke-width="2.6"/>
    <path d="M812 618 C796 544 826 492 854 532 C874 474 918 492 908 556 C940 534 962 574 934 618 Z" fill="#C9A8DD" stroke="{FELT_EDGE}" stroke-width="2.6"/>
    <path d="M412 678 C392 612 436 566 512 566 C588 566 632 612 612 678 Z" fill="#F5C3CE" stroke="{FELT_EDGE}" stroke-width="2.6"/>
    <circle cx="512" cy="634" r="22" fill="#FDF8EE" stroke="{FELT_EDGE}" stroke-width="2.2"/>
    {stitched_border_frame()}
    """
    return wrap(1024, 768, body)


def render_board_fairy() -> str:
    body = f"""
    <rect width="1024" height="768" fill="#E8E1F4"/>
    {felt_cloud(214, 118, 0.96)}
    {felt_cloud(796, 126, 0.92)}
    <!-- Stitched woodland backdrop hills -->
    <path d="M0 436 Q268 352 544 422 Q794 348 1024 414 L1024 768 L0 768 Z" fill="#B2D19E" stroke="{FELT_EDGE}" stroke-width="2.8"/>
    <path d="M0 546 Q294 486 588 548 Q824 590 1024 528 L1024 768 L0 768 Z" fill="#95BC84" stroke="{FELT_EDGE}" stroke-width="2.8"/>
    <path d="M0 560 Q294 500 588 562 Q824 604 1024 542" fill="none" stroke="{THREAD}" stroke-width="3" stroke-dasharray="12 10"/>
    <!-- Appliquéd storybook woodland tree on left -->
    <path d="M88 584 C98 468 96 348 84 226 L168 226 C158 348 166 468 184 584 Z" fill="#B68B66" stroke="{FELT_EDGE}" stroke-width="2.8"/>
    <circle cx="96" cy="204" r="102" fill="#7FAF7A" stroke="{FELT_EDGE}" stroke-width="2.8"/>
    <circle cx="192" cy="222" r="82" fill="#94C08A" stroke="{FELT_EDGE}" stroke-width="2.8"/>
    <!-- Dangling embroidered acorn lantern -->
    <line x1="252" y1="292" x2="252" y2="348" stroke="{FELT_EDGE}" stroke-width="2.4"/>
    <ellipse cx="252" cy="368" rx="18" ry="22" fill="#F8DB84" stroke="{FELT_EDGE}" stroke-width="2.4"/>
    <path d="M232 356 Q252 338 272 356 Z" fill="#A67A56" stroke="{FELT_EDGE}" stroke-width="2.2"/>
    <!-- Appliquéd Spotted Toadstool Fairy Cottage on right -->
    <path d="M746 586 L758 432 L898 432 L910 586 Z" fill="#F7ECD8" stroke="{FELT_EDGE}" stroke-width="2.8"/>
    <path d="M798 586 L798 504 A30 30 0 0 1 858 504 L858 586 Z" fill="#C99A6E" stroke="{FELT_EDGE}" stroke-width="2.6"/>
    <circle cx="844" cy="542" r="4.5" fill="#F4CF65" stroke="{FELT_EDGE}" stroke-width="1.6"/>
    <path d="M686 446 C696 312 960 312 970 446 Z" fill="#E37E7A" stroke="{FELT_EDGE}" stroke-width="3"/>
    <path d="M704 434 C716 328 940 328 952 434" fill="none" stroke="{THREAD}" stroke-width="3" stroke-dasharray="10 9"/>
    <circle cx="758" cy="396" r="18" fill="#FDF7EE"/><circle cx="834" cy="364" r="22" fill="#FDF7EE"/><circle cx="904" cy="402" r="16" fill="#FDF7EE"/>
    {felt_flower(318, 668, "#F5B8C8", "#F6D574", 1.15)}
    {felt_flower(488, 694, "#FDF7EE", "#F6D574", 1.0)}
    {felt_flower(656, 654, "#D6C4EE", "#F6D574", 1.1)}
    {stitched_border_frame()}
    """
    return wrap(1024, 768, body)


def render_board_bakery() -> str:
    stripes = "".join(
        f'<path d="M{i*128} 0 L{(i+1)*128} 0 L{(i+1)*128} 124 A64 46 0 0 1 {i*128} 124 Z" '
        f'fill="{"#EB99A4" if i%2==0 else "#FDF7EE"}" stroke="{FELT_EDGE}" stroke-width="2.4"/>'
        for i in range(8)
    )
    body = f"""
    <rect width="1024" height="768" fill="#F9EEDF"/>
    <!-- Stitched bakery wall paneling & shelf -->
    <rect x="64" y="216" width="388" height="196" rx="14" fill="#D5ECEB" stroke="{FELT_EDGE}" stroke-width="2.6"/>
    <line x1="258" y1="218" x2="258" y2="410" stroke="{THREAD}" stroke-width="6"/>
    <line x1="66" y1="314" x2="450" y2="314" stroke="{THREAD}" stroke-width="6"/>
    <rect x="524" y="264" width="432" height="22" rx="7" fill="#D3A476" stroke="{FELT_EDGE}" stroke-width="2.6"/>
    <!-- Appliquéd pastry jars on upper shelf -->
    <rect x="566" y="198" width="52" height="66" rx="12" fill="#F7C5CE" stroke="{FELT_EDGE}" stroke-width="2.2"/>
    <rect x="642" y="206" width="48" height="58" rx="12" fill="#F6D574" stroke="{FELT_EDGE}" stroke-width="2.2"/>
    <rect x="716" y="196" width="54" height="68" rx="12" fill="#A9D6CC" stroke="{FELT_EDGE}" stroke-width="2.2"/>
    <rect x="796" y="208" width="50" height="56" rx="12" fill="#C9B4E6" stroke="{FELT_EDGE}" stroke-width="2.2"/>
    <!-- Scalloped pink & cream felt patisserie awning -->
    {stripes}
    <!-- Quilted patisserie display counter -->
    <rect x="0" y="514" width="1024" height="254" fill="#E8C6A2" stroke="{FELT_EDGE}" stroke-width="2.8"/>
    <rect x="0" y="502" width="1024" height="28" fill="#FDF7EE" stroke="{FELT_EDGE}" stroke-width="2.6"/>
    <line x1="0" y1="544" x2="1024" y2="544" stroke="{THREAD}" stroke-width="3" stroke-dasharray="12 10"/>
    <rect x="92" y="566" width="256" height="162" rx="14" fill="#F5E2CB" stroke="{FELT_EDGE}" stroke-width="2.4"/>
    <rect x="384" y="566" width="256" height="162" rx="14" fill="#F5E2CB" stroke="{FELT_EDGE}" stroke-width="2.4"/>
    <rect x="676" y="566" width="256" height="162" rx="14" fill="#F5E2CB" stroke="{FELT_EDGE}" stroke-width="2.4"/>
    {stitched_border_frame()}
    """
    return wrap(1024, 768, body)


def render_board_aquarium() -> str:
    pebbles = "".join(
        f'<ellipse cx="{px}" cy="{py}" rx="{rx}" ry="{ry}" fill="{col}" stroke="{FELT_EDGE}" stroke-width="2"/>'
        for px, py, rx, ry, col in [
            (134, 686, 36, 18, "#D4C2AF"), (224, 712, 42, 20, "#B8C7BE"), (378, 694, 34, 16, "#E3C7AE"),
            (548, 708, 46, 20, "#C7BEB4"), (712, 690, 38, 18, "#D9C3AF"), (864, 712, 44, 20, "#B6C9C0"),
        ]
    )
    body = f"""
    <rect width="1024" height="768" fill="#B5E0E6"/>
    <path d="M0 194 Q256 154 512 194 Q768 234 1024 194 L1024 768 L0 768 Z" fill="#9BD2DC" stroke="{FELT_EDGE}" stroke-width="2.2"/>
    <path d="M0 374 Q256 334 512 374 Q768 414 1024 374 L1024 768 L0 768 Z" fill="#82C2CF" stroke="{FELT_EDGE}" stroke-width="2.2"/>
    <path d="M0 206 Q256 166 512 206 Q768 246 1024 206" fill="none" stroke="{THREAD}" stroke-width="2.8" stroke-dasharray="12 10" opacity="0.8"/>
    <path d="M0 386 Q256 346 512 386 Q768 426 1024 386" fill="none" stroke="{THREAD}" stroke-width="2.8" stroke-dasharray="12 10" opacity="0.8"/>
    <!-- Stitched felt kelp fronds rising left & right -->
    <path d="M96 634 Q56 490 108 354 Q146 254 96 156" fill="none" stroke="#6DA878" stroke-width="26"/>
    <path d="M96 634 Q56 490 108 354 Q146 254 96 156" fill="none" stroke="{THREAD}" stroke-width="2.6" stroke-dasharray="10 9"/>
    <path d="M916 634 Q956 490 904 354 Q866 254 916 156" fill="none" stroke="#6DA878" stroke-width="26"/>
    <path d="M916 634 Q956 490 904 354 Q866 254 916 156" fill="none" stroke="{THREAD}" stroke-width="2.6" stroke-dasharray="10 9"/>
    <!-- Stitched sandy ocean floor + treasure chest -->
    <path d="M0 604 Q290 562 580 604 Q820 636 1024 584 L1024 768 L0 768 Z" fill="#ECD4AE" stroke="{FELT_EDGE}" stroke-width="2.8"/>
    <path d="M0 618 Q290 576 580 618 Q820 650 1024 598" fill="none" stroke="{THREAD}" stroke-width="3" stroke-dasharray="12 10"/>
    <!-- Appliquéd felt treasure chest -->
    <rect x="698" y="556" width="134" height="86" rx="12" fill="#B6855E" stroke="{FELT_EDGE}" stroke-width="2.8"/>
    <path d="M694 562 C694 522 836 522 836 562 Z" fill="#C9986E" stroke="{FELT_EDGE}" stroke-width="2.8"/>
    <rect x="752" y="552" width="26" height="28" rx="6" fill="#F4CF65" stroke="{FELT_EDGE}" stroke-width="2.2"/>
    {pebbles}
    {stitched_border_frame()}
    """
    return wrap(1024, 768, body)


# ---------------------------------------------------------------------------
# 24 Hand-Stitched Wool-Felt Appliqué Cutouts (128x128 -> 512x512 RGBA)
# ---------------------------------------------------------------------------

def stitch_face(cx: float, cy: float, sp: float = 10.0) -> str:
    return f"""
    <ellipse cx="{cx-sp-5}" cy="{cy+5}" rx="5.5" ry="3.2" fill="{BLUSH}" opacity="0.8"/>
    <ellipse cx="{cx+sp+5}" cy="{cy+5}" rx="5.5" ry="3.2" fill="{BLUSH}" opacity="0.8"/>
    <circle cx="{cx-sp}" cy="{cy}" r="3.4" fill="{BUTTON_INK}"/>
    <circle cx="{cx+sp}" cy="{cy}" r="3.4" fill="{BUTTON_INK}"/>
    <path d="M{cx-5} {cy+6} Q{cx} {cy+11} {cx+5} {cy+6}" fill="none" stroke="{BUTTON_INK}" stroke-width="2.3"/>
    """


def render_piece_svg(key: str) -> str:
    st = f'stroke="{THREAD}" stroke-width="2.3" stroke-dasharray="5 4" fill="none"'
    ed = f'stroke="{FELT_EDGE}" stroke-width="3"'

    if key == "princess":
        return wrap(128, 128, f"""
        <circle cx="44" cy="40" r="14" fill="#6F5146" {ed}/><circle cx="84" cy="40" r="14" fill="#6F5146" {ed}/>
        <path d="M36 68 L92 68 L104 116 Q64 122 24 116 Z" fill="#CE9BD8" {ed}/>
        <path d="M40 74 L88 74 L98 111 Q64 116 30 111 Z" {st}/>
        <path d="M48 68 L64 82 L80 68 Z" fill="#F5C3CE" {ed}/>
        <circle cx="64" cy="48" r="22" fill="#F9DFC8" {ed}/>
        <path d="M42 44 C44 24 84 24 86 44 C76 34 52 34 42 44 Z" fill="#6F5146" {ed}/>
        <polygon points="48,28 54,14 64,22 74,14 80,28" fill="#F4CF65" {ed}/>
        {stitch_face(64, 49, 8)}
        """)

    if key == "crown":
        return wrap(128, 128, f"""
        <path d="M18 96 L12 36 L44 62 L64 24 L84 62 L116 36 L110 96 Z" fill="#F4CF65" {ed}/>
        <path d="M24 90 L20 48 L44 68 L64 34 L84 68 L108 48 L104 90 Z" {st}/>
        <circle cx="64" cy="70" r="9" fill="#E8899C" {ed}/>
        <circle cx="38" cy="74" r="6.5" fill="#8EC7BA" {ed}/>
        <circle cx="90" cy="74" r="6.5" fill="#8EC7BA" {ed}/>
        """)

    if key == "carriage":
        return wrap(128, 128, f"""
        <circle cx="38" cy="96" r="18" fill="#F4CF65" {ed}/><circle cx="38" cy="96" r="9" fill="#FDF7EE" {ed}/>
        <circle cx="90" cy="96" r="18" fill="#F4CF65" {ed}/><circle cx="90" cy="96" r="9" fill="#FDF7EE" {ed}/>
        <path d="M22 86 C16 42 36 22 64 22 C92 22 112 42 106 86 Z" fill="#D59AC9" {ed}/>
        <path d="M28 80 C24 46 40 28 64 28 C88 28 104 46 100 80 Z" {st}/>
        <circle cx="64" cy="54" r="18" fill="#D4ECF0" {ed}/>
        <polygon points="52,24 58,12 64,18 70,12 76,24" fill="#F4CF65" {ed}/>
        """)

    if key == "rose":
        return wrap(128, 128, f"""
        <path d="M64 74 L64 116" stroke="#6B9E6D" stroke-width="8"/>
        <ellipse cx="42" cy="96" rx="18" ry="10" transform="rotate(-24 42 96)" fill="#88BC7E" {ed}/>
        <ellipse cx="86" cy="94" rx="18" ry="10" transform="rotate(24 86 94)" fill="#78AE72" {ed}/>
        <circle cx="64" cy="48" r="32" fill="#E58094" {ed}/>
        <circle cx="64" cy="48" r="24" {st}/>
        <path d="M48 48 C48 36 76 34 78 48 C80 62 52 66 48 52 C46 42 68 40 68 50" fill="none" stroke="#F9D5DF" stroke-width="5"/>
        """)

    if key == "unicorn":
        return wrap(128, 128, f"""
        <polygon points="54,32 42,8 66,24" fill="#F4CF65" {ed}/>
        <path d="M74 34 C94 34 106 54 96 74 C106 82 102 98 88 98" fill="#E89BB8" {ed}/>
        <ellipse cx="68" cy="86" rx="34" ry="24" fill="#FDF7EE" {ed}/>
        <rect x="44" y="96" width="12" height="22" rx="5" fill="#FDF7EE" {ed}/>
        <rect x="78" y="96" width="12" height="22" rx="5" fill="#FDF7EE" {ed}/>
        <circle cx="52" cy="50" r="24" fill="#FDF7EE" {ed}/>
        <path d="M36 52 A18 18 0 0 1 68 38" {st}/>
        <ellipse cx="32" cy="56" rx="12" ry="9" fill="#F8D8E0" {ed}/>
        {stitch_face(52, 48, 7)}
        """)

    if key == "rainbow":
        return wrap(128, 128, f"""
        <path d="M22 90 A42 42 0 0 1 106 90" fill="none" stroke="#E88D8E" stroke-width="14"/>
        <path d="M34 90 A30 30 0 0 1 94 90" fill="none" stroke="#F4CF65" stroke-width="14"/>
        <path d="M46 90 A18 18 0 0 1 82 90" fill="none" stroke="#8EC7BA" stroke-width="14"/>
        <path d="M28 90 A36 36 0 0 1 100 90" {st}/>
        <circle cx="26" cy="92" r="16" fill="#FDF7EE" {ed}/><circle cx="42" cy="94" r="13" fill="#FDF7EE" {ed}/>
        <circle cx="102" cy="92" r="16" fill="#FDF7EE" {ed}/><circle cx="86" cy="94" r="13" fill="#FDF7EE" {ed}/>
        """)

    if key == "star":
        return wrap(128, 128, f"""
        <polygon points="{star_poly(64,64,52,25,5)}" fill="#F4CF65" {ed}/>
        <polygon points="{star_poly(64,64,42,20,5)}" {st}/>
        {stitch_face(64, 62, 9)}
        """)

    if key == "foal":
        return wrap(128, 128, f"""
        <path d="M84 44 C100 48 104 68 94 82" fill="#F4CF65" {ed}/>
        <ellipse cx="66" cy="84" rx="28" ry="20" fill="#E8C7A6" {ed}/>
        <rect x="46" y="94" width="11" height="22" rx="5" fill="#E8C7A6" {ed}/>
        <rect x="76" y="94" width="11" height="22" rx="5" fill="#E8C7A6" {ed}/>
        <circle cx="50" cy="52" r="20" fill="#E8C7A6" {ed}/>
        <polygon points="40,34 36,18 50,30" fill="#E8C7A6" {ed}/>
        <ellipse cx="32" cy="58" rx="10" ry="8" fill="#F9E8D6" {ed}/>
        {stitch_face(52, 50, 6)}
        """)

    if key == "mermaid":
        return wrap(128, 128, f"""
        <path d="M36 44 C26 68 32 94 46 102 L82 102 C96 94 102 68 92 44 Z" fill="#E3907D" {ed}/>
        <path d="M44 74 C44 98 62 108 86 112 L106 102 L98 118 L74 118 C48 118 34 102 44 74 Z" fill="#7AC3B8" {ed}/>
        <path d="M48 78 C50 94 64 104 82 108" {st}/>
        <rect x="46" y="64" width="36" height="18" rx="8" fill="#C9A8DD" {ed}/>
        <circle cx="64" cy="46" r="21" fill="#F9DFC8" {ed}/>
        <path d="M43 42 C46 22 82 22 85 42 C76 32 52 32 43 42 Z" fill="#E3907D" {ed}/>
        {stitch_face(64, 47, 7)}
        """)

    if key == "seahorse":
        return wrap(128, 128, f"""
        <path d="M62 24 C86 24 94 44 82 62 C92 74 88 94 74 104 C62 114 48 110 52 96 C56 88 68 92 66 100 C64 104 72 104 74 96 C78 82 62 76 58 64 C54 52 44 50 32 48 L32 40 C44 40 48 24 62 24 Z" fill="#F2AE72" {ed}/>
        <path d="M62 32 C78 32 84 48 74 62 C82 74 78 88 68 96" {st}/>
        <circle cx="58" cy="38" r="3.4" fill="{BUTTON_INK}"/>
        """)

    if key == "shell":
        return wrap(128, 128, f"""
        <path d="M20 88 C12 46 36 22 64 22 C92 22 116 46 108 88 L88 106 L40 106 Z" fill="#F4BDC9" {ed}/>
        <path d="M64 104 L36 38 M64 104 L52 28 M64 104 L76 28 M64 104 L92 38" stroke="{THREAD}" stroke-width="2.6" stroke-dasharray="6 5"/>
        <circle cx="64" cy="76" r="12" fill="#FDF7EE" {ed}/>
        """)

    if key == "kelp":
        return wrap(128, 128, f"""
        <path d="M44 114 Q28 74 48 42 Q64 20 52 12 Q78 26 66 56 Q54 84 62 114 Z" fill="#77B07B" {ed}/>
        <path d="M74 114 Q94 78 78 48 Q66 26 84 16 Q102 36 92 68 Q84 94 90 114 Z" fill="#92C48D" {ed}/>
        <path d="M52 104 Q44 74 56 32" {st}/><path d="M82 104 Q88 76 80 34" {st}/>
        """)

    if key == "fairy":
        return wrap(128, 128, f"""
        <ellipse cx="32" cy="64" rx="22" ry="15" transform="rotate(-18 32 64)" fill="#DCEEFB" {ed}/>
        <ellipse cx="96" cy="64" rx="22" ry="15" transform="rotate(18 96 64)" fill="#DCEEFB" {ed}/>
        <path d="M42 66 L86 66 L96 112 L32 112 Z" fill="#9CCAA0" {ed}/>
        <path d="M46 72 L82 72 L90 106 L38 106 Z" {st}/>
        <circle cx="64" cy="46" r="20" fill="#F9DFC8" {ed}/>
        <path d="M44 42 C46 22 82 22 84 42 Z" fill="#E8B968" {ed}/>
        {stitch_face(64, 47, 7)}
        """)

    if key == "bunny":
        return wrap(128, 128, f"""
        <ellipse cx="46" cy="28" rx="11" ry="22" transform="rotate(-10 46 28)" fill="#FDF7EE" {ed}/>
        <ellipse cx="82" cy="28" rx="11" ry="22" transform="rotate(10 82 28)" fill="#FDF7EE" {ed}/>
        <ellipse cx="64" cy="90" rx="28" ry="26" fill="#FDF7EE" {ed}/>
        <ellipse cx="64" cy="92" rx="18" ry="16" fill="#F8D8E0" {st}/>
        <circle cx="64" cy="58" r="23" fill="#FDF7EE" {ed}/>
        {stitch_face(64, 58, 8)}
        """)

    if key == "mushroom":
        return wrap(128, 128, f"""
        <path d="M44 68 L84 68 L90 114 Q64 120 38 114 Z" fill="#F6E8D0" {ed}/>
        <path d="M16 74 C18 22 110 22 112 74 Z" fill="#E37E7A" {ed}/>
        <path d="M24 66 C28 32 100 32 104 66" {st}/>
        <circle cx="44" cy="52" r="9" fill="#FDF7EE"/><circle cx="72" cy="42" r="10" fill="#FDF7EE"/><circle cx="88" cy="58" r="7" fill="#FDF7EE"/>
        """)

    if key == "butterfly":
        return wrap(128, 128, f"""
        <ellipse cx="36" cy="54" rx="28" ry="24" transform="rotate(-16 36 54)" fill="#F29E86" {ed}/>
        <ellipse cx="92" cy="54" rx="28" ry="24" transform="rotate(16 92 54)" fill="#F29E86" {ed}/>
        <ellipse cx="42" cy="86" rx="20" ry="18" fill="#F4CF65" {ed}/>
        <ellipse cx="86" cy="86" rx="20" ry="18" fill="#F4CF65" {ed}/>
        <ellipse cx="36" cy="54" rx="18" ry="14" transform="rotate(-16 36 54)" {st}/>
        <ellipse cx="92" cy="54" rx="18" ry="14" transform="rotate(16 92 54)" {st}/>
        <ellipse cx="64" cy="68" rx="9" ry="28" fill="#7D5C4B" {ed}/>
        """)

    if key == "bear":
        return wrap(128, 128, f"""
        <circle cx="38" cy="36" r="13" fill="#C99A6E" {ed}/><circle cx="90" cy="36" r="13" fill="#C99A6E" {ed}/>
        <ellipse cx="64" cy="90" rx="30" ry="26" fill="#C99A6E" {ed}/>
        <rect x="46" y="76" width="36" height="34" rx="10" fill="#FDF7EE" {ed}/>
        <circle cx="64" cy="52" r="24" fill="#C99A6E" {ed}/>
        <ellipse cx="64" cy="58" rx="11" ry="8" fill="#F6E8D0"/>
        <path d="M46 28 C44 12 84 12 82 28 Z" fill="#FDF7EE" {ed}/>
        {stitch_face(64, 51, 8)}
        """)

    if key == "cupcake":
        return wrap(128, 128, f"""
        <path d="M30 70 L98 70 L90 114 L38 114 Z" fill="#E8A488" {ed}/>
        <line x1="48" y1="74" x2="50" y2="110" stroke="{THREAD}" stroke-width="2.4" stroke-dasharray="5 4"/>
        <line x1="80" y1="74" x2="78" y2="110" stroke="{THREAD}" stroke-width="2.4" stroke-dasharray="5 4"/>
        <path d="M22 72 C18 46 38 36 48 40 C54 24 74 24 80 40 C90 36 110 46 106 72 Z" fill="#F4B8CA" {ed}/>
        <path d="M30 66 C28 48 44 42 64 42 C84 42 100 48 98 66" {st}/>
        <circle cx="64" cy="24" r="10" fill="#E36D6A" {ed}/>
        """)

    if key == "cake":
        return wrap(128, 128, f"""
        <rect x="20" y="64" width="88" height="48" rx="10" fill="#F6E6CE" {ed}/>
        <path d="M20 74 Q36 86 52 74 Q64 86 76 74 Q92 86 108 74 L108 62 L20 62 Z" fill="#F4B8CA" {ed}/>
        <rect x="34" y="34" width="60" height="32" rx="8" fill="#F4B8CA" {ed}/>
        <rect x="38" y="38" width="52" height="24" rx="6" {st}/>
        <rect x="60" y="16" width="8" height="18" rx="3" fill="#8EC7BA" {ed}/>
        <circle cx="64" cy="12" r="6" fill="#F4CF65" {ed}/>
        """)

    if key == "whisk":
        return wrap(128, 128, f"""
        <rect x="55" y="14" width="18" height="44" rx="9" fill="#C99A6E" {ed}/>
        <line x1="64" y1="22" x2="64" y2="50" {st}/>
        <ellipse cx="64" cy="86" rx="26" ry="30" fill="#DCE4E8" {ed}/>
        <ellipse cx="64" cy="86" rx="14" ry="26" fill="none" stroke="{FELT_EDGE}" stroke-width="2.6"/>
        <line x1="64" y1="58" x2="64" y2="114" stroke="{FELT_EDGE}" stroke-width="2.6"/>
        """)

    if key == "clownfish":
        return wrap(128, 128, f"""
        <polygon points="88,64 114,42 114,86" fill="#F29559" {ed}/>
        <ellipse cx="58" cy="64" rx="38" ry="26" fill="#F29559" {ed}/>
        <rect x="44" y="40" width="14" height="48" rx="6" fill="#FDF7EE" {ed}/>
        <rect x="70" y="44" width="12" height="40" rx="5" fill="#FDF7EE" {ed}/>
        <ellipse cx="58" cy="64" rx="30" ry="18" {st}/>
        <circle cx="34" cy="58" r="4" fill="{BUTTON_INK}"/>
        """)

    if key == "octopus":
        tentacles = "".join(
            f'<ellipse cx="{32+i*16}" cy="96" rx="9" ry="18" fill="#D59AC9" {ed}/>'
            for i in range(5)
        )
        return wrap(128, 128, f"""
        {tentacles}
        <circle cx="64" cy="58" r="34" fill="#D59AC9" {ed}/>
        <circle cx="64" cy="58" r="26" {st}/>
        {stitch_face(64, 58, 10)}
        """)

    if key == "turtle":
        return wrap(128, 128, f"""
        <ellipse cx="38" cy="96" rx="14" ry="9" fill="#9BC387" {ed}/>
        <ellipse cx="86" cy="96" rx="14" ry="9" fill="#9BC387" {ed}/>
        <circle cx="102" cy="66" r="16" fill="#9BC387" {ed}/>
        <circle cx="106" cy="62" r="3" fill="{BUTTON_INK}"/>
        <path d="M22 86 C22 36 96 36 96 86 Z" fill="#6AA072" {ed}/>
        <path d="M30 80 C30 44 88 44 88 80" {st}/>
        <polygon points="59,48 74,60 68,76 50,76 44,60" fill="#89BC84" {ed}/>
        """)

    if key == "coral":
        return wrap(128, 128, f"""
        <path d="M48 114 C46 82 22 68 24 44 C26 28 42 30 44 48 C48 64 56 68 58 54 C58 32 70 18 80 30 C88 42 78 62 84 68 C94 52 110 58 104 76 C98 94 84 96 82 114 Z" fill="#EA8E89" {ed}/>
        <path d="M56 106 L58 64 M72 106 L74 42" {st}/>
        """)

    raise ValueError(key)


def load_font(size: int, bold: bool = False):
    path = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf" if bold else "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
    return ImageFont.truetype(path, size) if Path(path).exists() else ImageFont.load_default()


def draw_rub_nap_preview(canvas: Image.Image, cx: float, cy: float, side: float):
    """Visualize the live directional combed wool-nap rub stroke strictly on a placed felt cutout."""
    ov = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    r = side * 0.25
    d.ellipse((cx - r, cy - r * 0.55, cx + r, cy + r * 0.55), fill=(83, 60, 71, 62))
    for row in range(-2, 3):
        yy = cy + row * (r * 0.24)
        d.line((cx - r * 0.65, yy, cx + r * 0.65, yy - 3), fill=(253, 248, 238, 210), width=3)
    canvas.alpha_composite(ov)


def build_all() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    PROOF_DIR.mkdir(parents=True, exist_ok=True)
    wool_board = make_wool_tile(256, seed=101, strength=11)
    wool_piece = make_wool_tile(256, seed=202, strength=14)

    board_fns = {
        "princess": render_board_princess,
        "unicorn": render_board_unicorn,
        "mermaid": render_board_mermaid,
        "fairy": render_board_fairy,
        "bakery": render_board_bakery,
        "aquarium": render_board_aquarium,
    }

    board_imgs: Dict[str, Image.Image] = {}
    piece_imgs: Dict[str, Image.Image] = {}

    with SVGBatchRenderer() as r:
        for sid, fn in board_fns.items():
            raw = r.render(fn(), 1024, 768, scale=2.0, transparent=False)
            textured = apply_wool_felt_texture(raw, wool_board, amount=0.68)
            assert textured.size == (2048, 1536) and count_near_black(textured) == 0
            out = OUT_DIR / f"board-{sid}.png"
            textured.save(out, "PNG", optimize=True)
            board_imgs[sid] = textured
            print(f"  [felt board] {sid:10s} -> 2048x1536 ({out.stat().st_size//1024} KB, near-black=0)")

        all_keys = [k for keys in INVENTORY.values() for k in keys]
        for key in all_keys:
            raw = r.render(render_piece_svg(key), 128, 128, scale=4.0, transparent=True)
            textured = apply_wool_felt_texture(raw, wool_piece, amount=0.76)
            ply = add_felt_ply_edge(textured)
            assert ply.size == (512, 512) and count_near_black(ply) == 0
            out = OUT_DIR / f"piece-{key}.png"
            ply.save(out, "PNG", optimize=True)
            piece_imgs[key] = ply
        print(f"  [felt pieces] {len(all_keys)} stitched wool-felt cutouts (512x512 RGBA), near-black=0")

    # Warm oatmeal wool-felt pocket tray backing
    tray_base = Image.new("RGB", (512, 1536), (221, 195, 173))
    tray = apply_wool_felt_texture(tray_base, wool_board, amount=0.80)
    td = ImageDraw.Draw(tray)
    for y in range(24, 1512, 24):
        td.line((22, y, 22, y + 12), fill=(253, 248, 238), width=3)
    assert count_near_black(tray) == 0
    tray.save(OUT_DIR / "tray-felt.png", "PNG", optimize=True)

    # Render Dense Felt Board Showcase Proof (all 6 boards + reusable swatch tray + combed wool rub + 1:1 wool crops)
    pad = 26
    bw, bh = 720, 540
    tw = 132
    panel_w = bw + tw
    W_s = pad * 4 + panel_w * 3
    H_s = 104 + (bh + 42) * 2 + 250 + pad
    sheet = Image.new("RGB", (W_s, H_s), (253, 248, 238))
    d = ImageDraw.Draw(sheet)
    d.text((pad, 20), "Glimmie FELT BOARD — Crisp Matte Wool-Felt Rebuild (Distinct Press-Rub Craft • Zero Peel Clone)", fill=(62, 45, 36), font=load_font(32, True))
    d.text((pad, 62), "6 woven wool-felt 2x boards • 24 stitched 4x appliqué cutouts • Reusable swatch stock (no empty peel silhouettes) • Combed nap rub • Host proof", fill=(116, 94, 78), font=load_font(19))

    placed_coords = [(0.26, 0.56), (0.48, 0.42), (0.64, 0.72), (0.80, 0.56), (0.34, 0.76), (0.56, 0.58)]
    composed: Dict[str, Image.Image] = {}
    for idx, (sid, title) in enumerate([
        ("princess", "1. Royal Rose Castle"), ("unicorn", "2. Rainbow Star Meadow"), ("mermaid", "3. Pearl Coral Lagoon"),
        ("fairy", "4. Toadstool Glade"), ("bakery", "5. Patisserie Counter"), ("aquarium", "6. Kelp Reef Aquarium"),
    ]):
        base = board_imgs[sid].convert("RGBA")
        keys = INVENTORY[sid]
        for pi, (px, py) in enumerate(placed_coords):
            k = keys[pi % len(keys)]
            side = 276
            sp = piece_imgs[k].resize((side, side), Image.Resampling.LANCZOS)
            cx, cy = int(px * 2048), int(py * 1536)
            base.alpha_composite(sp, (cx - side // 2, cy - side // 2))
            if pi == 1:
                draw_rub_nap_preview(base, cx, cy, side)
        rgb = base.convert("RGB")
        composed[sid] = rgb

        col_i, row_i = idx % 3, idx // 3
        ox = pad + col_i * (panel_w + pad)
        oy = 104 + row_i * (bh + 42 + pad)
        sheet.paste(rgb.resize((bw, bh), Image.Resampling.LANCZOS), (ox, oy))
        # Reusable felt swatch tray (NO peel silhouettes!)
        sheet.paste(tray.resize((tw, bh), Image.Resampling.LANCZOS), (ox + bw, oy))
        d.line((ox + bw, oy, ox + bw, oy + bh), fill=(92, 69, 58), width=3)
        for si, k in enumerate(keys):
            sy_slot = oy + int((si * 2 + 1) / 8 * bh)
            box_r = (ox + bw + 14, sy_slot - 52, ox + bw + tw - 14, sy_slot + 52)
            fill_c = (253, 248, 238) if si == 1 else (233, 210, 190)
            d.rounded_rectangle(box_r, radius=14, fill=fill_c, outline=(92, 69, 58) if si == 1 else (188, 160, 138), width=3 if si == 1 else 2)
            sp = piece_imgs[k].resize((88, 88), Image.Resampling.LANCZOS)
            sheet.paste(sp, (ox + bw + (tw - 88) // 2, sy_slot - 44), sp)
        d.rectangle((ox, oy, ox + panel_w - 1, oy + bh - 1), outline=(146, 118, 98), width=3)
        d.text((ox + 6, oy + bh + 6), f"{title} — 6 pressed felt cutouts + combed nap rub", fill=(68, 49, 38), font=load_font(20, True))

    # 1:1 Wool-Weave & Stitch Crispness Inspection Strip
    sy = 104 + 2 * (bh + 42 + pad)
    d.text((pad, sy), "1:1 Native Wool-Felt Weave, Blanket-Stitch & Combed Nap Crops (Zero Gloss / Zero Pixelation):", fill=(68, 49, 38), font=load_font(20, True))
    crop_w = (W_s - pad * 5) // 4
    crops = [
        ("Princess Stitched Cutout + Rub (1:1)", composed["princess"].crop((820, 480, 1440, 680))),
        ("Unicorn Rainbow & Wool Weave (1:1)", composed["unicorn"].crop((400, 740, 1020, 940))),
        ("Bakery Patisserie Cupcake (1:1)", composed["bakery"].crop((820, 500, 1440, 700))),
        ("Fairy Toadstool Cottage (1:1)", composed["fairy"].crop((1160, 740, 1780, 940))),
    ]
    for i, (clab, cim) in enumerate(crops):
        cx = pad + i * (crop_w + pad)
        cy = sy + 28
        fit = cim.crop((0, 0, min(cim.size[0], crop_w), min(cim.size[1], 190)))
        sheet.paste(fit, (cx, cy))
        d.rectangle((cx, cy, cx + fit.size[0] - 1, cy + fit.size[1] - 1), outline=(146, 118, 98), width=2)
        d.text((cx + 4, cy + 194), clab, fill=(92, 70, 56), font=load_font(16))

    out_proof = PROOF_DIR / "felt-board-dense-showcase.jpg"
    sheet.save(out_proof, "JPEG", quality=93, optimize=True)
    print(f"Saved Felt Board dense proof: {out_proof} ({sheet.size[0]}x{sheet.size[1]}, {out_proof.stat().st_size//1024} KB)")

    # 24 Felt Cutouts Contact Sheet
    cols, rows = 8, 3
    cw_i, ch_i = 180, 190
    gs = Image.new("RGB", (pad * 2 + cols * cw_i, 100 + rows * ch_i + pad), (253, 248, 238))
    gd = ImageDraw.Draw(gs)
    gd.text((pad, 18), "Glimmie FELT BOARD — All 24 Hand-Stitched 4x Wool-Felt Appliqué Cutouts", fill=(62, 45, 36), font=load_font(30, True))
    gd.text((pad, 58), "Matte heathered wool weave • Blanket/running embroidery stitches • 512x512 RGBA • Zero gloss • Zero near-black", fill=(116, 94, 78), font=load_font(18))
    for i, k in enumerate([k for keys in INVENTORY.values() for k in keys]):
        c, rr = i % cols, i // cols
        bx, by = pad + c * cw_i, 100 + rr * ch_i
        gd.rounded_rectangle((bx + 6, by + 6, bx + cw_i - 8, by + ch_i - 8), radius=14, fill=(244, 234, 219), outline=(206, 184, 162), width=2)
        sp = piece_imgs[k].resize((132, 132), Image.Resampling.LANCZOS)
        gs.paste(sp, (bx + (cw_i - 132) // 2, by + 16), sp)
        gd.text((bx + 16, by + ch_i - 34), k, fill=(84, 62, 48), font=load_font(16, True))
    gpath = PROOF_DIR / "felt-24-stitched-cutouts-sheet.jpg"
    gs.save(gpath, "JPEG", quality=92, optimize=True)
    print(f"Saved 24 Felt cutouts gallery: {gpath} ({gs.size[0]}x{gs.size[1]}, {gpath.stat().st_size//1024} KB)")


if __name__ == "__main__":
    build_all()
