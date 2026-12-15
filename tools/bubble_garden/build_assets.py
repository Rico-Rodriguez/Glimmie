#!/usr/bin/env python3
"""Crisp flat Bluey picture-book asset pipeline for Glimmie Bubble Garden.

Generates:
- 3 dense 2x Retina (2048x1536 RGB) storybook garden scene plates under
  App/Resources/Games/BubbleGarden/scene-{meadow,pond,twilight}.png
  (with integrated pond pool aligned to BubbleGardenLayout.isOverPond!)
- 6 base + 18 colorway/pose variant 4x Retina (512x512 RGBA) reveal cutouts
  (daisy, tulip, sunflower, butterfly, ladybug, bunny x v0/v1/v2)
- 1 crisp 4x Retina (256x256 RGBA) bubble wand icon (wand-icon.png)
- Dense high-res showcase proof under docs/art/proof/native-aaa-bubble-felt-crisp/
"""

from __future__ import annotations

import io
import math
from pathlib import Path
from typing import Dict, List, Tuple

from PIL import Image, ImageDraw, ImageFont
from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / "App/Resources/Games/BubbleGarden"
PROOF_DIR = ROOT / "docs/art/proof/native-aaa-bubble-felt-crisp"
CHROME_PATH = "/usr/bin/google-chrome"

INK = "#5C4337"
INK_SOFT = "#816250"
CREAM = "#FDF8EE"
BRASS = "#E9C05B"
WOOD_LIGHT = "#E6C191"
WOOD_MID = "#C99A67"
WOOD_DARK = "#9E7047"
BLUSH = "#F2A8AE"


def count_near_black(img: Image.Image, threshold: int = 32) -> int:
    if img.mode == "RGBA":
        return sum(1 for r, g, b, a in img.getdata() if a >= 24 and r < threshold and g < threshold and b < threshold)
    return sum(1 for r, g, b in img.convert("RGB").getdata() if r < threshold and g < threshold and b < threshold)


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
        bg = "transparent" if transparent else "#FDF8EE"
        html = (
            f"<!doctype html><html><head><style>"
            f"html,body{{margin:0;padding:0;width:{w}px;height:{h}px;overflow:hidden;background:{bg};}}"
            f"svg{{display:block;shape-rendering:geometricPrecision;}}</style></head>"
            f"<body>{svg}</body></html>"
        )
        self._page.set_content(html, wait_until="load")
        raw = self._page.screenshot(omit_background=transparent, type="png", clip={"x": 0, "y": 0, "width": w, "height": h})
        return Image.open(io.BytesIO(raw)).convert("RGBA" if transparent else "RGB")


def wrap(w: int, h: int, defs: str, body: str) -> str:
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}" '
        f'stroke-linecap="round" stroke-linejoin="round"><defs>{defs}</defs>{body}</svg>'
    )


def star_poly(cx: float, cy: float, ro: float, ri: float, n: int = 5) -> str:
    pts = []
    for i in range(n * 2):
        a = -math.pi / 2 + i * math.pi / n
        r = ro if i % 2 == 0 else ri
        pts.append(f"{cx + math.cos(a)*r:.1f},{cy + math.sin(a)*r:.1f}")
    return " ".join(pts)


def bush_cluster(cx: float, cy: float, scale: float, c_dark: str, c_mid: str, c_light: str, flower_col: str = "#FFF6D1") -> str:
    s = scale
    return f"""
    <g transform="translate({cx},{cy}) scale({s:.2f})">
      <ellipse cx="0" cy="18" rx="76" ry="20" fill="{INK}" opacity="0.12"/>
      <circle cx="-46" cy="-4" r="32" fill="{c_dark}" stroke="{INK}" stroke-width="2.2"/>
      <circle cx="46" cy="-2" r="30" fill="{c_dark}" stroke="{INK}" stroke-width="2.2"/>
      <circle cx="0" cy="-16" r="40" fill="{c_mid}" stroke="{INK}" stroke-width="2.2"/>
      <circle cx="-26" cy="-14" r="24" fill="{c_light}" opacity="0.72"/>
      <circle cx="24" cy="-10" r="22" fill="{c_light}" opacity="0.65"/>
      <circle cx="-30" cy="-14" r="5" fill="{flower_col}" stroke="{INK}" stroke-width="1.3"/>
      <circle cx="8" cy="-24" r="5.5" fill="#F9C5CE" stroke="{INK}" stroke-width="1.3"/>
      <circle cx="32" cy="-6" r="5" fill="{flower_col}" stroke="{INK}" stroke-width="1.3"/>
    </g>
    """


def storybook_tree(cx: float, base_y: float, scale: float, c_dark: str, c_mid: str, c_light: str, blossom: str = "") -> str:
    s = scale
    blossoms = ""
    if blossom:
        for bx, by in [(-46, -152), (-14, -182), (32, -166), (48, -124), (-22, -118), (12, -138)]:
            blossoms += f'<circle cx="{bx}" cy="{by}" r="7.5" fill="{blossom}" stroke="{INK}" stroke-width="1.4"/>'
            blossoms += f'<circle cx="{bx}" cy="{by}" r="2.8" fill="#FFF3B8"/>'
    return f"""
    <g transform="translate({cx},{base_y}) scale({s:.2f})">
      <ellipse cx="0" cy="4" rx="58" ry="14" fill="{INK}" opacity="0.14"/>
      <path d="M-22 4 C-18 -40 -14 -88 -12 -118 L12 -118 C14 -88 18 -40 24 4 Z" fill="{WOOD_DARK}" stroke="{INK}" stroke-width="2.6"/>
      <path d="M-6 -108 L-34 -138 M6 -102 L34 -132" stroke="{WOOD_DARK}" stroke-width="8"/>
      <path d="M-10 -20 L-7 -92" stroke="{WOOD_MID}" stroke-width="4" opacity="0.65"/>
      <circle cx="-54" cy="-136" r="48" fill="{c_dark}" stroke="{INK}" stroke-width="2.6"/>
      <circle cx="52" cy="-134" r="46" fill="{c_dark}" stroke="{INK}" stroke-width="2.6"/>
      <circle cx="0" cy="-174" r="56" fill="{c_mid}" stroke="{INK}" stroke-width="2.6"/>
      <circle cx="-30" cy="-152" r="40" fill="{c_mid}"/>
      <circle cx="32" cy="-148" r="38" fill="{c_mid}"/>
      <ellipse cx="-16" cy="-196" rx="34" ry="20" fill="{c_light}" opacity="0.72"/>
      <ellipse cx="36" cy="-154" rx="22" ry="16" fill="{c_light}" opacity="0.58"/>
      {blossoms}
    </g>
    """


def pond_pool_overlay(water_top: str, water_bot: str, rim: str, pad_c: str, lotus_c: str, moonlit: bool = False) -> str:
    """Integrated garden pond matching BubbleGardenLayout.isOverPond (cx=82%, cy=87.75% of stage)."""
    # Stage design space 1024x768 -> bottom-right pond ellipse centered at (838, 672), rx=268, ry=162
    shimmer = "#FFF6C8" if moonlit else "#FFFFFF"
    return f"""
    <ellipse cx="838" cy="672" rx="284" ry="174" fill="{rim}" stroke="{INK}" stroke-width="2.6"/>
    <ellipse cx="838" cy="674" rx="268" ry="158" fill="url(#pondWater)" stroke="{INK_SOFT}" stroke-width="2"/>
    <path d="M648 638 Q718 626 786 638 M740 704 Q822 692 908 706 M688 674 Q748 666 808 674" fill="none" stroke="{shimmer}" stroke-width="3.5" opacity="0.58"/>
    <ellipse cx="678" cy="662" rx="36" ry="16" fill="{pad_c}" stroke="{INK}" stroke-width="2.2"/>
    <path d="M678 662 L714 658" stroke="{water_top}" stroke-width="5"/>
    <ellipse cx="924" cy="628" rx="42" ry="18" fill="{pad_c}" stroke="{INK}" stroke-width="2.2"/>
    <path d="M924 628 L884 624" stroke="{water_top}" stroke-width="5"/>
    <ellipse cx="792" cy="724" rx="38" ry="16" fill="{pad_c}" stroke="{INK}" stroke-width="2.2"/>
    <g transform="translate(920,618)">
      <ellipse cx="-12" cy="0" rx="10" ry="6" transform="rotate(-24 -12 0)" fill="{lotus_c}" stroke="{INK}" stroke-width="1.6"/>
      <ellipse cx="12" cy="0" rx="10" ry="6" transform="rotate(24 12 0)" fill="{lotus_c}" stroke="{INK}" stroke-width="1.6"/>
      <ellipse cx="0" cy="-5" rx="9" ry="12" fill="#FFF7EE" stroke="{INK}" stroke-width="1.6"/>
      <circle cx="0" cy="-2" r="4.2" fill="#F8DB7B"/>
    </g>
    <g transform="translate(674,654) scale(0.8)">
      <ellipse cx="-12" cy="0" rx="10" ry="6" transform="rotate(-24 -12 0)" fill="{lotus_c}" stroke="{INK}" stroke-width="1.6"/>
      <ellipse cx="12" cy="0" rx="10" ry="6" transform="rotate(24 12 0)" fill="{lotus_c}" stroke="{INK}" stroke-width="1.6"/>
      <ellipse cx="0" cy="-5" rx="9" ry="12" fill="#FFF7EE" stroke="{INK}" stroke-width="1.6"/>
      <circle cx="0" cy="-2" r="4.2" fill="#F8DB7B"/>
    </g>
    <g transform="translate(604,610)">
      <path d="M0 16 Q-8 -18 -14 -48 M8 16 Q6 -20 10 -54 M16 18 Q24 -12 30 -38" fill="none" stroke="#5E8B5C" stroke-width="3.2"/>
      <ellipse cx="-14" cy="-42" rx="4.5" ry="11" fill="{WOOD_DARK}" stroke="{INK}" stroke-width="1.4"/>
      <ellipse cx="10" cy="-48" rx="4.5" ry="12" fill="{WOOD_DARK}" stroke="{INK}" stroke-width="1.4"/>
    </g>
    """


def render_scene_meadow() -> str:
    defs = """
    <linearGradient id="sky" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#CBEBFA"/><stop offset="58%" stop-color="#EBF7E8"/><stop offset="100%" stop-color="#FDF4D8"/>
    </linearGradient>
    <linearGradient id="pondWater" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#9BD9E2"/><stop offset="100%" stop-color="#6CB8C7"/>
    </linearGradient>
    """
    fence = []
    for fx in range(42, 330, 36):
        fence.append(f'<path d="M{fx} 446 L{fx+10} 432 L{fx+20} 446 L{fx+20} 512 L{fx} 512 Z" fill="{CREAM}" stroke="{INK}" stroke-width="2"/>')
    for fx in range(730, 995, 36):
        fence.append(f'<path d="M{fx} 442 L{fx+10} 428 L{fx+20} 442 L{fx+20} 508 L{fx} 508 Z" fill="{CREAM}" stroke="{INK}" stroke-width="2"/>')
    stones = [(492, 540, 36, 13), (456, 586, 44, 15), (412, 638, 52, 18), (366, 696, 60, 20), (318, 748, 64, 21)]
    stone_svg = "".join(
        f'<ellipse cx="{sx}" cy="{sy}" rx="{rx}" ry="{ry}" fill="#EFE1C9" stroke="{INK}" stroke-width="2.1"/>'
        for sx, sy, rx, ry in stones
    )
    flowers = [
        (114, 650, "#F9C5CE"), (152, 682, "#FFF2A8"), (218, 616, "#FFFFFF"), (264, 668, "#F9C5CE"),
        (488, 646, "#FFF2A8"), (528, 692, "#FFFFFF"), (78, 578, "#FFF2A8"), (552, 566, "#F9C5CE"),
        (194, 728, "#FFFFFF"), (436, 726, "#F9C5CE"), (292, 594, "#FFF2A8"),
    ]
    flower_svg = "".join(
        f'<circle cx="{fx}" cy="{fy}" r="6.5" fill="{fc}" stroke="{INK}" stroke-width="1.4"/>'
        f'<circle cx="{fx}" cy="{fy}" r="2.6" fill="#F4B94F"/>'
        for fx, fy, fc in flowers
    )
    body = f"""
    <rect width="1024" height="768" fill="url(#sky)"/>
    <circle cx="824" cy="116" r="56" fill="#FFF1A8" opacity="0.45"/>
    <circle cx="824" cy="116" r="38" fill="#FFE787" stroke="{BRASS}" stroke-width="2.4"/>
    <g fill="#FFFFFF" opacity="0.92" stroke="{INK_SOFT}" stroke-width="1.6">
      <path d="M126 112 C126 92 156 84 176 96 C192 78 232 82 242 104 C264 104 272 126 250 132 L134 132 C116 132 114 114 126 112 Z"/>
      <path d="M548 86 C548 70 572 64 588 74 C602 58 634 62 642 80 C660 80 666 98 648 104 L556 104 C542 104 538 88 548 86 Z"/>
    </g>
    <path d="M0 378 Q210 264 468 342 Q740 248 1024 334 L1024 540 L0 540 Z" fill="#B6DB9C" stroke="{INK_SOFT}" stroke-width="2"/>
    <path d="M0 434 Q310 342 644 406 Q846 446 1024 388 L1024 768 L0 768 Z" fill="#9ECA84" stroke="{INK_SOFT}" stroke-width="2"/>
    <!-- Cozy Storybook Cottage on far sunlit hill -->
    <g transform="translate(524,258)">
      <rect x="64" y="-8" width="22" height="44" rx="4" fill="#D89D86" stroke="{INK}" stroke-width="2.2"/>
      <circle cx="76" cy="-24" r="10" fill="#FFFFFF" opacity="0.72"/>
      <circle cx="86" cy="-42" r="13" fill="#FFFFFF" opacity="0.55"/>
      <rect x="-54" y="34" width="152" height="86" rx="8" fill="{CREAM}" stroke="{INK}" stroke-width="2.4"/>
      <path d="M-70 42 L22 -18 L114 42 Z" fill="#E3907D" stroke="{INK}" stroke-width="2.6"/>
      <path d="M-54 32 L22 -10 L98 32" fill="none" stroke="#F6C4B7" stroke-width="4" opacity="0.7"/>
      <path d="M8 120 L8 78 A18 18 0 0 1 44 78 L44 120 Z" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.2"/>
      <circle cx="36" cy="96" r="3" fill="{BRASS}"/>
      <rect x="-38" y="64" width="32" height="32" rx="6" fill="#CBEAF8" stroke="{INK}" stroke-width="2"/>
      <line x1="-22" y1="64" x2="-22" y2="96" stroke="{CREAM}" stroke-width="3"/>
      <line x1="-38" y1="80" x2="-6" y2="80" stroke="{CREAM}" stroke-width="3"/>
      <rect x="56" y="64" width="32" height="32" rx="6" fill="#CBEAF8" stroke="{INK}" stroke-width="2"/>
      <line x1="72" y1="64" x2="72" y2="96" stroke="{CREAM}" stroke-width="3"/>
      <line x1="56" y1="80" x2="88" y2="80" stroke="{CREAM}" stroke-width="3"/>
    </g>
    <!-- Winding sunny garden path -->
    <path d="M518 396 C504 468 424 558 250 768 L452 768 C524 612 560 478 564 396 Z" fill="#F1D6AA" stroke="{INK_SOFT}" stroke-width="2"/>
    <!-- Wooden picket fence + rails -->
    <rect x="34" y="458" width="302" height="11" rx="4" fill="{CREAM}" stroke="{INK}" stroke-width="1.9"/>
    <rect x="34" y="488" width="302" height="11" rx="4" fill="{CREAM}" stroke="{INK}" stroke-width="1.9"/>
    <rect x="722" y="454" width="286" height="11" rx="4" fill="{CREAM}" stroke="{INK}" stroke-width="1.9"/>
    <rect x="722" y="484" width="286" height="11" rx="4" fill="{CREAM}" stroke="{INK}" stroke-width="1.9"/>
    {''.join(fence)}
    <!-- Lush blossom & oak trees framing the meadow -->
    {storybook_tree(128, 496, 1.05, "#6DA66E", "#8AC07F", "#B5DD9B", "#F9C5CE")}
    {storybook_tree(912, 474, 0.96, "#659C68", "#83B97A", "#AED896", "#FFF2A8")}
    <!-- Foreground meadow hill + stepping stones + bushes -->
    <path d="M0 524 Q246 476 520 528 Q780 572 1024 510 L1024 768 L0 768 Z" fill="#A9D386" stroke="{INK_SOFT}" stroke-width="2"/>
    {bush_cluster(76, 530, 0.92, "#659E68", "#83BA7D", "#B2DC9B", "#F9C5CE")}
    {bush_cluster(342, 502, 0.72, "#6AA26C", "#88BE80", "#B5DD9E", "#FFF2A8")}
    {bush_cluster(956, 504, 0.85, "#659E68", "#83BA7D", "#B2DC9B", "#F9C5CE")}
    {stone_svg}
    {flower_svg}
    {pond_pool_overlay("#9BD9E2", "#6CB8C7", "#E6D2AE", "#78B372", "#F4A9B8")}
    """
    return wrap(1024, 768, defs, body)


def render_scene_pond() -> str:
    defs = """
    <linearGradient id="sky" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#D2EEF2"/><stop offset="62%" stop-color="#EEF8EC"/><stop offset="100%" stop-color="#FDF4DC"/>
    </linearGradient>
    <linearGradient id="pondWater" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#8FD4DE"/><stop offset="100%" stop-color="#5AA9BA"/>
    </linearGradient>
    """
    posts = "".join(f'<rect x="{px}" y="{py}" width="11" height="44" rx="4" fill="#D98B68" stroke="{INK}" stroke-width="2"/>' for px, py in [(342, 370), (416, 344), (496, 336), (576, 344), (650, 370)])
    willow_fronds = "".join(
        f'<path d="M{wx} 138 Q{wx-12} 240 {wx+8} 348" fill="none" stroke="#75AE72" stroke-width="4.5" opacity="0.82"/>'
        f'<ellipse cx="{wx-4}" cy="240" rx="6" ry="12" fill="#9ECE88" stroke="{INK}" stroke-width="1.2"/>'
        f'<ellipse cx="{wx+4}" cy="306" rx="6" ry="12" fill="#82B879" stroke="{INK}" stroke-width="1.2"/>'
        for wx in (44, 78, 114, 148, 184)
    )
    body = f"""
    <rect width="1024" height="768" fill="url(#sky)"/>
    <circle cx="776" cy="112" r="40" fill="#FFE990" stroke="{BRASS}" stroke-width="2.2"/>
    <path d="M222 104 C222 86 250 80 268 92 C284 74 320 78 328 98 C348 98 354 118 334 124 L230 124 C214 124 212 106 222 104 Z" fill="#FFFFFF" stroke="{INK_SOFT}" stroke-width="1.5"/>
    <!-- Distant lotus hills -->
    <path d="M0 364 Q264 268 548 338 Q788 260 1024 328 L1024 540 L0 540 Z" fill="#A9D29C" stroke="{INK_SOFT}" stroke-width="2"/>
    <!-- Upper turquoise lagoon winding beneath cedar footbridge -->
    <path d="M0 448 Q260 402 520 434 Q784 464 1024 410 L1024 768 L0 768 Z" fill="#8CCFD9" stroke="{INK_SOFT}" stroke-width="2"/>
    <!-- Curved red-cedar arched storybook footbridge -->
    <path d="M312 436 Q496 352 680 436 L680 474 Q496 392 312 474 Z" fill="#DF9674" stroke="{INK}" stroke-width="2.6"/>
    <path d="M326 382 Q496 312 666 382" fill="none" stroke="#D98B68" stroke-width="10"/>
    <path d="M326 382 Q496 312 666 382" fill="none" stroke="{INK}" stroke-width="2.2"/>
    {posts}
    <!-- Left mossy garden bank + lantern + weeping willow -->
    <path d="M0 456 Q220 442 390 540 Q462 590 486 768 L0 768 Z" fill="#9BC880" stroke="{INK}" stroke-width="2.4"/>
    <ellipse cx="294" cy="542" rx="46" ry="24" fill="#CBD5CC" stroke="{INK}" stroke-width="2.2"/>
    <ellipse cx="348" cy="574" rx="34" ry="18" fill="#DCE3DC" stroke="{INK}" stroke-width="2"/>
    <!-- Cute garden stone lantern -->
    <g transform="translate(212,482)">
      <rect x="-12" y="16" width="24" height="44" rx="4" fill="#DFD8CB" stroke="{INK}" stroke-width="2.1"/>
      <rect x="-18" y="-12" width="36" height="30" rx="5" fill="#FFF3B8" stroke="{INK}" stroke-width="2.1"/>
      <path d="M-28 -10 Q0 -34 28 -10 Z" fill="#CBC3B6" stroke="{INK}" stroke-width="2.2"/>
      <circle cx="0" cy="-26" r="6" fill="#CBC3B6" stroke="{INK}" stroke-width="1.8"/>
    </g>
    {storybook_tree(910, 446, 0.94, "#5E9666", "#7CB47A", "#ABD696", "#F9C5CE")}
    {bush_cluster(112, 650, 1.0, "#629A67", "#7FB77A", "#AAD594", "#F4A9B8")}
    {bush_cluster(348, 694, 0.82, "#629A67", "#7FB77A", "#AAD594", "#FFF2A8")}
    <!-- Foreground weeping willow canopy top-left -->
    <circle cx="64" cy="94" r="96" fill="#6AA16B" stroke="{INK}" stroke-width="2.4"/>
    <circle cx="156" cy="86" r="76" fill="#84BA7D" stroke="{INK}" stroke-width="2.4"/>
    {willow_fronds}
    {pond_pool_overlay("#8FD4DE", "#5AA9BA", "#CBE0C4", "#6DAE6E", "#F6AFC0")}
    """
    return wrap(1024, 768, defs, body)


def render_scene_twilight() -> str:
    defs = """
    <linearGradient id="sky" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#4A548A"/><stop offset="52%" stop-color="#7676AE"/><stop offset="100%" stop-color="#C89EC2"/>
    </linearGradient>
    <linearGradient id="pondWater" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#6B82B6"/><stop offset="100%" stop-color="#4E6598"/>
    </linearGradient>
    """
    stars = [(118, 88, 3.2), (186, 134, 2.2), (264, 74, 2.8), (344, 128, 2.0), (442, 82, 3.0), (546, 118, 2.4), (624, 72, 2.6), (712, 138, 2.1), (924, 96, 2.8)]
    star_svg = "".join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#FFF5C4"/>' for x, y, r in stars)
    lanterns = []
    for lx, ly, col in [(222, 294, "#FFE78E"), (342, 316, "#F9C5CE"), (466, 322, "#FFE78E"), (590, 314, "#BFE7D8"), (712, 294, "#FFE78E")]:
        lanterns.append(f'<circle cx="{lx}" cy="{ly+16}" r="30" fill="{col}" opacity="0.28"/>')
        lanterns.append(f'<line x1="{lx}" y1="{ly-12}" x2="{lx}" y2="{ly+2}" stroke="{INK}" stroke-width="1.8"/>')
        lanterns.append(f'<ellipse cx="{lx}" cy="{ly+16}" rx="13" ry="16" fill="{col}" stroke="{INK}" stroke-width="1.9"/>')
    fireflies = [(146, 514), (274, 466), (412, 542), (518, 454), (664, 496), (222, 628), (474, 654)]
    ff_svg = "".join(
        f'<circle cx="{x}" cy="{y}" r="14" fill="#FFF3A8" opacity="0.26"/>'
        f'<circle cx="{x}" cy="{y}" r="4" fill="#FFF8CE"/>'
        for x, y in fireflies
    )
    body = f"""
    <rect width="1024" height="768" fill="url(#sky)"/>
    {star_svg}
    <!-- Glowing storybook crescent moon -->
    <circle cx="826" cy="118" r="56" fill="#FFF3B8" opacity="0.22"/>
    <path d="M842 74 C806 80 790 120 812 146 C832 168 866 160 878 136 C854 142 830 126 828 102 C827 89 833 80 842 74 Z" fill="#FFF4B4" stroke="#E5C86B" stroke-width="2"/>
    <!-- Soft twilight lavender clouds -->
    <ellipse cx="290" cy="176" rx="88" ry="22" fill="#9E90C4" opacity="0.58"/>
    <ellipse cx="672" cy="186" rx="94" ry="24" fill="#AE9AC9" opacity="0.52"/>
    <!-- Rolling moonlit hills -->
    <path d="M0 398 Q260 314 540 384 Q790 308 1024 374 L1024 560 L0 560 Z" fill="#6F867D" stroke="{INK}" stroke-width="2"/>
    <path d="M0 472 Q284 416 588 476 Q812 518 1024 446 L1024 768 L0 768 Z" fill="#5D7E72" stroke="{INK}" stroke-width="2.2"/>
    <!-- Wooden Garden Pergola with Glowing Lantern String -->
    <rect x="176" y="264" width="18" height="264" rx="4" fill="#7D5C4B" stroke="{INK}" stroke-width="2.2"/>
    <rect x="742" y="264" width="18" height="264" rx="4" fill="#7D5C4B" stroke="{INK}" stroke-width="2.2"/>
    <rect x="152" y="254" width="632" height="18" rx="6" fill="#8C6854" stroke="{INK}" stroke-width="2.2"/>
    <path d="M188 272 Q468 334 748 272" fill="none" stroke="{INK}" stroke-width="2.2"/>
    {''.join(lanterns)}
    {storybook_tree(96, 514, 1.0, "#4B6F65", "#5F887A", "#7DA592", "#FFF4B4")}
    {storybook_tree(922, 488, 0.94, "#4B6F65", "#5F887A", "#7DA592", "#F9D0DC")}
    {bush_cluster(172, 650, 0.96, "#4C6E66", "#60887C", "#83AA9B", "#FFF4B4")}
    {bush_cluster(422, 672, 0.82, "#4C6E66", "#60887C", "#83AA9B", "#E8D2F8")}
    {pond_pool_overlay("#6B82B6", "#4E6598", "#8B95B4", "#5C897C", "#F6D5E4", moonlit=True)}
    {ff_svg}
    """
    return wrap(1024, 768, defs, body)


# ---------------------------------------------------------------------------
# 6 Reveal Kinds x 3 Colorway Variants (512x512 RGBA) + Bubble Wand
# ---------------------------------------------------------------------------

def render_reveal_svg(kind: str, variant: int = 0) -> str:
    v = variant % 3
    if kind == "daisy":
        petal = ["#FFFDF7", "#FAD8E2", "#DCEEFB"][v]
        center = ["#F6CC58", "#F2A45A", "#F8DB7B"][v]
        petals = []
        for i in range(10):
            ang = i * 36
            petals.append(
                f'<ellipse cx="64" cy="24" rx="10" ry="20" transform="rotate({ang} 64 46)" '
                f'fill="{petal}" stroke="{INK}" stroke-width="2.6"/>'
            )
        body = f"""
        <path d="M64 62 Q62 90 64 118" fill="none" stroke="#689E68" stroke-width="6.5"/>
        <path d="M64 62 Q62 90 64 118" fill="none" stroke="{INK}" stroke-width="2.2"/>
        <ellipse cx="44" cy="96" rx="18" ry="9" transform="rotate(-24 44 96)" fill="#88BE7E" stroke="{INK}" stroke-width="2.4"/>
        <ellipse cx="84" cy="94" rx="18" ry="9" transform="rotate(24 84 94)" fill="#78AE72" stroke="{INK}" stroke-width="2.4"/>
        {''.join(petals)}
        <circle cx="64" cy="46" r="15" fill="{center}" stroke="{INK}" stroke-width="2.6"/>
        <circle cx="59" cy="44" r="2.2" fill="{INK}"/><circle cx="69" cy="44" r="2.2" fill="{INK}"/>
        <path d="M60 49 Q64 53 68 49" fill="none" stroke="{INK}" stroke-width="2"/>
        """
        return wrap(128, 128, "", body)

    if kind == "tulip":
        main, shade, light = [
            ("#EB8A8E", "#CC6B70", "#FBD0D3"),
            ("#F5C85B", "#D8A435", "#FDF0BC"),
            ("#B19CD9", "#8E77BA", "#E5DCFA"),
        ][v]
        body = f"""
        <path d="M64 66 Q66 94 64 118" fill="none" stroke="#649B65" stroke-width="6.5"/>
        <path d="M64 116 C36 108 26 84 36 66 C48 80 56 96 64 114 Z" fill="#89BF7F" stroke="{INK}" stroke-width="2.5"/>
        <path d="M64 116 C92 108 102 84 92 66 C80 80 72 96 64 114 Z" fill="#74AB6E" stroke="{INK}" stroke-width="2.5"/>
        <path d="M36 46 C34 24 48 16 58 28 L64 16 L70 28 C80 16 94 24 92 46 C92 66 79 74 64 74 C49 74 36 66 36 46 Z" fill="{main}" stroke="{INK}" stroke-width="2.8"/>
        <path d="M46 46 C46 30 56 22 64 22 C72 22 82 30 82 46 C82 62 74 72 64 72 C54 72 46 62 46 46 Z" fill="{light}" opacity="0.45"/>
        <path d="M44 36 C42 48 45 58 50 64" fill="none" stroke="#FFFFFF" stroke-width="3.2" opacity="0.72"/>
        <line x1="64" y1="22" x2="64" y2="70" stroke="{shade}" stroke-width="2.2" opacity="0.5"/>
        """
        return wrap(128, 128, "", body)

    if kind == "sunflower":
        petal = ["#F7CC50", "#F3A959", "#FBE07A"][v]
        disk = ["#8B5E42", "#9D6B4B", "#7E563E"][v]
        petals = "".join(
            f'<ellipse cx="64" cy="18" rx="8.5" ry="18" transform="rotate({i*25.7:.1f} 64 46)" fill="{petal}" stroke="{INK}" stroke-width="2.3"/>'
            for i in range(14)
        )
        body = f"""
        <path d="M64 66 L64 118" stroke="#629863" stroke-width="7"/>
        <ellipse cx="42" cy="96" rx="20" ry="10" transform="rotate(-28 42 96)" fill="#85BC7B" stroke="{INK}" stroke-width="2.4"/>
        <ellipse cx="86" cy="92" rx="20" ry="10" transform="rotate(28 86 92)" fill="#74AA6E" stroke="{INK}" stroke-width="2.4"/>
        {petals}
        <circle cx="64" cy="46" r="19" fill="{disk}" stroke="{INK}" stroke-width="2.6"/>
        <circle cx="57" cy="43" r="2.4" fill="{CREAM}"/><circle cx="71" cy="43" r="2.4" fill="{CREAM}"/>
        <ellipse cx="52" cy="48" rx="3.4" ry="2" fill="{BLUSH}" opacity="0.75"/>
        <ellipse cx="76" cy="48" rx="3.4" ry="2" fill="{BLUSH}" opacity="0.75"/>
        <path d="M59 50 Q64 55 69 50" fill="none" stroke="{CREAM}" stroke-width="2.2"/>
        """
        return wrap(128, 128, "", body)

    if kind == "butterfly":
        w1, w2, dot = [
            ("#F29B7E", "#F8DB7B", "#FFF8E4"),
            ("#7EC2E8", "#BBE3F8", "#FFF3B8"),
            ("#C0A4E3", "#F4B8CA", "#FFF8E4"),
        ][v]
        body = f"""
        <path d="M58 46 C50 28 42 22 36 26 M70 46 C78 28 86 22 92 26" fill="none" stroke="{INK}" stroke-width="2.5"/>
        <circle cx="36" cy="26" r="3.5" fill="{w2}" stroke="{INK}" stroke-width="1.6"/>
        <circle cx="92" cy="26" r="3.5" fill="{w2}" stroke="{INK}" stroke-width="1.6"/>
        <ellipse cx="36" cy="54" rx="28" ry="24" transform="rotate(-18 36 54)" fill="{w1}" stroke="{INK}" stroke-width="2.8"/>
        <ellipse cx="92" cy="54" rx="28" ry="24" transform="rotate(18 92 54)" fill="{w1}" stroke="{INK}" stroke-width="2.8"/>
        <ellipse cx="42" cy="86" rx="20" ry="18" transform="rotate(14 42 86)" fill="{w2}" stroke="{INK}" stroke-width="2.8"/>
        <ellipse cx="86" cy="86" rx="20" ry="18" transform="rotate(-14 86 86)" fill="{w2}" stroke="{INK}" stroke-width="2.8"/>
        <circle cx="32" cy="50" r="9" fill="{dot}"/><circle cx="96" cy="50" r="9" fill="{dot}"/>
        <circle cx="42" cy="86" r="6" fill="{w1}" opacity="0.7"/><circle cx="86" cy="86" r="6" fill="{w1}" opacity="0.7"/>
        <ellipse cx="64" cy="70" rx="8.5" ry="26" fill="{WOOD_DARK}" stroke="{INK}" stroke-width="2.6"/>
        <circle cx="64" cy="44" r="10.5" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.5"/>
        <circle cx="60" cy="43" r="1.9" fill="{INK}"/><circle cx="68" cy="43" r="1.9" fill="{INK}"/>
        <path d="M61 47 Q64 50 67 47" fill="none" stroke="{INK}" stroke-width="1.7"/>
        """
        return wrap(128, 128, "", body)

    if kind == "ladybug":
        shell, shine = [("#E36D6A", "#F6B4B1"), ("#F29A5C", "#FCD2AE"), ("#E584A4", "#F8C8D8")][v]
        body = f"""
        <ellipse cx="64" cy="96" rx="44" ry="16" fill="#89BF7F" stroke="{INK}" stroke-width="2.5"/>
        <path d="M24 96 Q64 90 104 96" fill="none" stroke="#629863" stroke-width="2"/>
        <path d="M52 38 C46 24 38 22 36 26 M76 38 C82 24 90 22 92 26" fill="none" stroke="{INK}" stroke-width="2.5"/>
        <circle cx="64" cy="44" r="18" fill="{INK}" stroke="{INK}" stroke-width="2.5"/>
        <ellipse cx="64" cy="74" rx="32" ry="28" fill="{shell}" stroke="{INK}" stroke-width="2.8"/>
        <line x1="64" y1="48" x2="64" y2="102" stroke="{INK}" stroke-width="2.6"/>
        <circle cx="48" cy="66" r="6" fill="{INK}"/><circle cx="80" cy="66" r="6" fill="{INK}"/>
        <circle cx="46" cy="84" r="5.2" fill="{INK}"/><circle cx="82" cy="84" r="5.2" fill="{INK}"/>
        <path d="M42 56 A22 22 0 0 1 56 50" fill="none" stroke="{shine}" stroke-width="4" opacity="0.82"/>
        <circle cx="57" cy="42" r="2.8" fill="{CREAM}"/><circle cx="71" cy="42" r="2.8" fill="{CREAM}"/>
        <circle cx="57" cy="42" r="1.4" fill="{INK}"/><circle cx="71" cy="42" r="1.4" fill="{INK}"/>
        <ellipse cx="52" cy="47" rx="3.4" ry="2" fill="{BLUSH}"/><ellipse cx="76" cy="47" rx="3.4" ry="2" fill="{BLUSH}"/>
        """
        return wrap(128, 128, "", body)

    if kind == "bunny":
        fur, inner, bow = [
            ("#FDF6EC", "#F6C2CC", "#F2A45A"),
            ("#E7C5A5", "#F6C2CC", "#8EC7BA"),
            ("#E4DDF4", "#F6C2CC", "#F4CF65"),
        ][v]
        body = f"""
        <ellipse cx="46" cy="28" rx="11" ry="24" transform="rotate(-10 46 28)" fill="{fur}" stroke="{INK}" stroke-width="2.8"/>
        <ellipse cx="47" cy="30" rx="5.5" ry="16" transform="rotate(-10 47 30)" fill="{inner}"/>
        <ellipse cx="82" cy="28" rx="11" ry="24" transform="rotate(10 82 28)" fill="{fur}" stroke="{INK}" stroke-width="2.8"/>
        <ellipse cx="81" cy="30" rx="5.5" ry="16" transform="rotate(10 81 30)" fill="{inner}"/>
        <circle cx="94" cy="96" r="11" fill="#FFFFFF" stroke="{INK}" stroke-width="2.4"/>
        <ellipse cx="64" cy="92" rx="27" ry="25" fill="{fur}" stroke="{INK}" stroke-width="2.8"/>
        <ellipse cx="64" cy="96" rx="16" ry="15" fill="#FFFFFF" opacity="0.8"/>
        <ellipse cx="46" cy="112" rx="13" ry="7.5" fill="{fur}" stroke="{INK}" stroke-width="2.6"/>
        <ellipse cx="82" cy="112" rx="13" ry="7.5" fill="{fur}" stroke="{INK}" stroke-width="2.6"/>
        <circle cx="64" cy="60" r="24" fill="{fur}" stroke="{INK}" stroke-width="2.8"/>
        <circle cx="54" cy="58" r="2.8" fill="{INK}"/><circle cx="74" cy="58" r="2.8" fill="{INK}"/>
        <circle cx="53" cy="57" r="1" fill="#FFFFFF"/><circle cx="73" cy="57" r="1" fill="#FFFFFF"/>
        <ellipse cx="47" cy="64" rx="4.5" ry="2.6" fill="{BLUSH}" opacity="0.8"/>
        <ellipse cx="81" cy="64" rx="4.5" ry="2.6" fill="{BLUSH}" opacity="0.8"/>
        <ellipse cx="64" cy="62" rx="3.4" ry="2.3" fill="{BLUSH}" stroke="{INK}" stroke-width="1.5"/>
        <path d="M59 66 Q64 70 69 66" fill="none" stroke="{INK}" stroke-width="2"/>
        <path d="M51 80 L64 86 L77 80 L73 89 L64 86 L55 89 Z" fill="{bow}" stroke="{INK}" stroke-width="2"/>
        <circle cx="64" cy="84" r="3.6" fill="{BRASS}" stroke="{INK}" stroke-width="1.5"/>
        """
        return wrap(128, 128, "", body)

    raise ValueError(kind)


def render_wand_svg() -> str:
    body = f"""
    <line x1="22" y1="106" x2="62" y2="66" stroke="{WOOD_MID}" stroke-width="11"/>
    <line x1="22" y1="106" x2="62" y2="66" stroke="{INK}" stroke-width="2.8"/>
    <circle cx="78" cy="48" r="28" fill="#D5F3F6" opacity="0.65"/>
    <circle cx="78" cy="48" r="28" fill="none" stroke="#F4CF65" stroke-width="8"/>
    <circle cx="78" cy="48" r="28" fill="none" stroke="{INK}" stroke-width="2.6"/>
    <path d="M62 36 A18 18 0 0 1 82 28" fill="none" stroke="#FFFFFF" stroke-width="4.5" opacity="0.9"/>
    <polygon points="{star_poly(104, 24, 11, 4.8, 5)}" fill="#FFF1A8" stroke="{INK}" stroke-width="1.8"/>
    <circle cx="34" cy="36" r="10" fill="#E3F7FA" stroke="#78BCC8" stroke-width="2.2"/>
    <circle cx="31" cy="33" r="3" fill="#FFFFFF"/>
    <circle cx="48" cy="18" r="6" fill="#FCE4EC" stroke="#B68EC4" stroke-width="1.8"/>
    """
    return wrap(128, 128, "", body)


def draw_iridescent_bubble(canvas: Image.Image, cx: float, cy: float, r: float):
    ov = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(214, 245, 248, 86))
    d.ellipse((cx - r, cy - r, cx + r, cy + r), outline=(128, 198, 214, 225), width=max(2, int(r * 0.08)))
    d.arc((cx - r + 4, cy - r + 4, cx + r - 4, cy + r - 4), 200, 320, fill=(248, 196, 224, 190), width=max(2, int(r * 0.08)))
    d.arc((cx - r + 4, cy - r + 4, cx + r - 4, cy + r - 4), 20, 140, fill=(252, 232, 166, 185), width=max(2, int(r * 0.07)))
    # Dual curved specular gleams
    d.ellipse((cx - r * 0.56, cy - r * 0.58, cx - r * 0.14, cy - r * 0.30), fill=(255, 255, 255, 235))
    d.ellipse((cx + r * 0.28, cy + r * 0.28, cx + r * 0.50, cy + r * 0.50), fill=(255, 246, 198, 200))
    canvas.alpha_composite(ov)


def load_font(size: int, bold: bool = False):
    path = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf" if bold else "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
    return ImageFont.truetype(path, size) if Path(path).exists() else ImageFont.load_default()


def build_all() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    PROOF_DIR.mkdir(parents=True, exist_ok=True)
    scenes_fn = {"meadow": render_scene_meadow, "pond": render_scene_pond, "twilight": render_scene_twilight}
    reveal_kinds = ["daisy", "tulip", "sunflower", "butterfly", "ladybug", "bunny"]

    scene_imgs: Dict[str, Image.Image] = {}
    reveal_imgs: Dict[str, Image.Image] = {}

    with SVGBatchRenderer() as r:
        for sid, fn in scenes_fn.items():
            img = r.render(fn(), 1024, 768, scale=2.0, transparent=False)
            assert img.size == (2048, 1536)
            nb = count_near_black(img)
            assert nb == 0, f"Near-black px in scene-{sid}: {nb}"
            out = OUT_DIR / f"scene-{sid}.png"
            img.save(out, "PNG", optimize=True)
            scene_imgs[sid] = img
            print(f"  [bubble scene] {sid:10s} -> 2048x1536 ({out.stat().st_size//1024} KB, near-black=0)")

        for kind in reveal_kinds:
            for v in range(3):
                img = r.render(render_reveal_svg(kind, v), 128, 128, scale=4.0, transparent=True)
                assert img.size == (512, 512)
                nb = count_near_black(img)
                assert nb == 0, f"Near-black px in reveal-{kind}-v{v}: {nb}"
                vpath = OUT_DIR / f"reveal-{kind}-v{v}.png"
                img.save(vpath, "PNG", optimize=True)
                reveal_imgs[f"{kind}-v{v}"] = img
                if v == 0:
                    img.save(OUT_DIR / f"reveal-{kind}.png", "PNG", optimize=True)
                    reveal_imgs[kind] = img

        wand = r.render(render_wand_svg(), 128, 128, scale=2.0, transparent=True)
        assert wand.size == (256, 256) and count_near_black(wand) == 0
        wand.save(OUT_DIR / "wand-icon.png", "PNG", optimize=True)
        print("  [bubble reveals] 6 base + 18 variants (512x512 RGBA) + wand-icon (256x256 RGBA), near-black=0")

    # Compose dense packed Bubble Garden showcase proof (all 3 gardens + live iridescent bubbles + 1:1 crops)
    pad = 28
    cw, ch = 800, 600
    W_s = pad * 4 + cw * 3
    H_s = 104 + ch + 46 + 260 + pad
    sheet = Image.new("RGB", (W_s, H_s), (253, 248, 238))
    d = ImageDraw.Draw(sheet)
    d.text((pad, 20), "Glimmie BUBBLE GARDEN — Crisp-Asset Complete Rebuild (2x Dense Gardens + 4x Reveals + Iridescent Bubbles)", fill=(62, 45, 36), font=load_font(32, True))
    d.text((pad, 62), "Flat Bluey picture-book gardens • 18 varied flower/critter reveals • Integrated pond ripple pool • Zero near-black • Host proof (not iOS device)", fill=(116, 94, 78), font=load_font(19))

    demos = {
        "meadow": [
            ("daisy-v0", 0.16, 0.78), ("tulip-v1", 0.28, 0.72), ("sunflower-v0", 0.42, 0.68),
            ("bunny-v0", 0.22, 0.86), ("butterfly-v0", 0.36, 0.44), ("ladybug-v0", 0.56, 0.76),
            ("daisy-v1", 0.50, 0.86), ("tulip-v2", 0.12, 0.68), ("butterfly-v1", 0.66, 0.40),
        ],
        "pond": [
            ("tulip-v0", 0.16, 0.78), ("bunny-v1", 0.28, 0.82), ("daisy-v2", 0.38, 0.86),
            ("butterfly-v1", 0.50, 0.44), ("sunflower-v1", 0.12, 0.68), ("ladybug-v1", 0.34, 0.72),
            ("butterfly-v2", 0.72, 0.46), ("daisy-v0", 0.22, 0.90),
        ],
        "twilight": [
            ("sunflower-v2", 0.16, 0.78), ("bunny-v2", 0.30, 0.84), ("tulip-v2", 0.44, 0.76),
            ("butterfly-v2", 0.40, 0.44), ("daisy-v1", 0.22, 0.70), ("ladybug-v2", 0.54, 0.84),
            ("butterfly-v0", 0.64, 0.40), ("tulip-v1", 0.10, 0.86),
        ],
    }
    bubbles_pos = [(0.26, 0.40, 56), (0.56, 0.32, 62), (0.80, 0.72, 60), (0.46, 0.54, 50)]
    composed: Dict[str, Image.Image] = {}
    for idx, (sid, title) in enumerate([("meadow", "1. Sunlit Cottage Meadow"), ("pond", "2. Cedar Bridge Lotus Pond"), ("twilight", "3. Firefly Lantern Twilight")]):
        base = scene_imgs[sid].convert("RGBA")
        # Ground shadows + crisp reveals
        for rkey, rx, ry in demos[sid]:
            cx, cy = rx * 2048, ry * 1536
            side = 216
            sh = Image.new("RGBA", base.size, (0, 0, 0, 0))
            sd = ImageDraw.Draw(sh)
            sd.ellipse((cx - side * 0.32, cy + side * 0.08, cx + side * 0.32, cy + side * 0.24), fill=(71, 99, 74, 56))
            base.alpha_composite(sh)
            spr = reveal_imgs[rkey].resize((side, side), Image.Resampling.LANCZOS)
            base.alpha_composite(spr, (int(cx - side / 2), int(cy - side * 0.80)))
        for bx, by, br in bubbles_pos:
            draw_iridescent_bubble(base, bx * 2048, by * 1536, br * 2.1)
        rgb = base.convert("RGB")
        composed[sid] = rgb
        px = pad + idx * (cw + pad)
        py = 104
        sheet.paste(rgb.resize((cw, ch), Image.Resampling.LANCZOS), (px, py))
        d.rectangle((px, py, px + cw - 1, py + ch - 1), outline=(176, 146, 118), width=3)
        d.text((px + 6, py + ch + 8), title, fill=(68, 49, 38), font=load_font(22, True))

    # 1:1 native-resolution crispness strip
    sy = 104 + ch + 48
    d.text((pad, sy), "1:1 Native 2048x1536 Crispness Crops (Zero Pixelation):", fill=(68, 49, 38), font=load_font(20, True))
    crops = [
        ("Meadow Cottage & Reveals (1:1)", composed["meadow"].crop((260, 1020, 860, 1230))),
        ("Pond Footbridge & Lotus (1:1)", composed["pond"].crop((1160, 1040, 1760, 1250))),
        ("Twilight Lanterns & Bunny (1:1)", composed["twilight"].crop((400, 1040, 1000, 1250))),
        ("6 Reveal Kinds x 3 Variants", None),
    ]
    cw_c = (W_s - pad * 5) // 4
    for i, (clab, cim) in enumerate(crops):
        cx = pad + i * (cw_c + pad)
        cy = sy + 30
        if cim is not None:
            fit = cim.crop((0, 0, min(cim.size[0], cw_c), min(cim.size[1], 195)))
            sheet.paste(fit, (cx, cy))
            d.rectangle((cx, cy, cx + fit.size[0] - 1, cy + fit.size[1] - 1), outline=(176, 146, 118), width=2)
        else:
            d.rounded_rectangle((cx, cy, cx + cw_c - 1, cy + 194), radius=10, fill=(247, 240, 226), outline=(176, 146, 118), width=2)
            for k_i, k in enumerate(reveal_kinds):
                sp = reveal_imgs[f"{k}-v{k_i%3}"].resize((88, 88), Image.Resampling.LANCZOS)
                sheet.paste(sp, (cx + 12 + (k_i % 6) * 94, cy + 54), sp)
        d.text((cx + 4, cy + 199), clab, fill=(92, 70, 56), font=load_font(16))

    out_proof = PROOF_DIR / "bubble-garden-dense-showcase.jpg"
    sheet.save(out_proof, "JPEG", quality=93, optimize=True)
    print(f"Saved Bubble Garden dense proof: {out_proof} ({sheet.size[0]}x{sheet.size[1]}, {out_proof.stat().st_size//1024} KB)")


if __name__ == "__main__":
    build_all()
