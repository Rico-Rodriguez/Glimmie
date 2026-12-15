"""Razor-sharp flat storybook SVG2 neighborhood tab emblems (512x512 -> 256x256 RGBA)."""
from __future__ import annotations

INK = "#5B463B"
CREAM = "#FDF8EE"


def wrap_tab_svg(inner: str) -> str:
    return f"""<!DOCTYPE html>
<html><head><meta charset="utf-8"><style>
html, body {{ margin:0; padding:0; width:512px; height:512px; overflow:hidden; background:transparent; }}
svg {{ display:block; width:512px; height:512px; shape-rendering:geometricPrecision; }}
</style></head><body>
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512">
  {inner}
</svg>
</body></html>"""


def tab_meadow_svg() -> str:
    """Craft Meadow: Buttercup golden star + puffy rose sticker heart + rainbow soap bubble."""
    return wrap_tab_svg(f"""
    <g transform="translate(256,262)">
      <!-- Sunlit Star Craft Cutout -->
      <polygon points="-46,-174 -14,-104 64,-94 8,-40 22,38 -46,2 -114,38 -100,-40 -156,-94 -78,-104"
               fill="#F4CF65" stroke="{INK}" stroke-width="14" stroke-linejoin="round"/>
      <polygon points="-46,-142 -22,-92 34,-84 -6,-46 4,10 -46,-16 -96,10 -86,-46 -126,-84 -70,-92"
               fill="#FBE28E"/>
      <!-- Puffy Terracotta-Rose Heart Badge -->
      <path d="M58 26 C58 -24 -12 -26 -12 22 C-12 72 58 122 58 122 C58 122 128 72 128 22 C128 -26 58 -24 58 26 Z"
            fill="{CREAM}" stroke="{INK}" stroke-width="18" stroke-linejoin="round"/>
      <path d="M58 28 C58 -16 -4 -18 -4 24 C-4 68 58 112 58 112 C58 112 120 68 120 24 C120 -18 58 -16 58 28 Z"
            fill="#E27D89" stroke="{INK}" stroke-width="10" stroke-linejoin="round"/>
      <ellipse cx="32" cy="14" rx="14" ry="9" transform="rotate(-24 32 14)" fill="#FBD6DC"/>
      <!-- Mint Bubble Sparkle -->
      <circle cx="-106" cy="96" r="56" fill="#9FDCD6" stroke="{INK}" stroke-width="12"/>
      <path d="M-136 78 A36 36 0 0 1 -102 54" fill="none" stroke="#FFFFFF" stroke-width="11" stroke-linecap="round"/>
    </g>""")


def tab_terrace_svg() -> str:
    """Boutique & Fairy Terrace: Sunlit peach party dress + buttercup fairy crown."""
    return wrap_tab_svg(f"""
    <g transform="translate(256,268)">
      <!-- Fairy Crown floating nicely above dress collar -->
      <path d="M-86 -108 L-100 -184 L-44 -144 L0 -202 L44 -144 L100 -184 L86 -108 Z"
            fill="#F4CF65" stroke="{INK}" stroke-width="13" stroke-linejoin="round"/>
      <circle cx="0" cy="-140" r="14" fill="#E2857E" stroke="{INK}" stroke-width="7"/>
      <circle cx="-100" cy="-192" r="12" fill="#FDF8EE" stroke="{INK}" stroke-width="7"/>
      <circle cx="0" cy="-210" r="14" fill="#FDF8EE" stroke="{INK}" stroke-width="7"/>
      <circle cx="100" cy="-192" r="12" fill="#FDF8EE" stroke="{INK}" stroke-width="7"/>
      <!-- Peach-Blossom Party Dress -->
      <path d="M-64 -76 L-28 -76 L-12 -52 L12 -52 L28 -76 L64 -76 L86 -20 L48 6 L124 140 Q0 176 -124 140 L-48 6 L-86 -20 Z"
            fill="#F3A29E" stroke="{INK}" stroke-width="14" stroke-linejoin="round"/>
      <path d="M-48 6 L48 6 L106 132 Q0 162 -106 132 Z" fill="#EA868B"/>
      <rect x="-54" y="-8" width="108" height="24" rx="12" fill="#F4CF65" stroke="{INK}" stroke-width="10"/>
      <circle cx="0" cy="4" r="16" fill="#FDF8EE" stroke="{INK}" stroke-width="8"/>
    </g>""")


def tab_market_svg() -> str:
    """Treats Market: Honey-apricot pink-frosted cupcake with bright red cherry on top."""
    return wrap_tab_svg(f"""
    <g transform="translate(256,272)">
      <!-- Cupcake Liner -->
      <polygon points="-118,22 118,22 86,158 -86,158"
               fill="#F2A45A" stroke="{INK}" stroke-width="14" stroke-linejoin="round"/>
      <line x1="-58" y1="26" x2="-42" y2="154" stroke="{INK}" stroke-width="10" stroke-linecap="round"/>
      <line x1="0" y1="26" x2="0" y2="154" stroke="{INK}" stroke-width="10" stroke-linecap="round"/>
      <line x1="58" y1="26" x2="42" y2="154" stroke="{INK}" stroke-width="10" stroke-linecap="round"/>
      <!-- Fluffy Swirled Strawberry Frosting -->
      <path d="M-136 22 C-146 -32 -102 -68 -66 -66 C-76 -112 -22 -142 0 -138 C32 -142 78 -110 68 -66 C106 -68 148 -32 136 22 Q68 48 0 28 Q-68 48 -136 22 Z"
            fill="#F3A7B7" stroke="{INK}" stroke-width="14" stroke-linejoin="round"/>
      <path d="M-92 -28 C-56 -64 44 -64 84 -24" fill="none" stroke="#FCDCE4" stroke-width="16" stroke-linecap="round"/>
      <!-- Sprinkles -->
      <rect x="-64" y="-12" width="22" height="10" rx="5" transform="rotate(-20 -64 -12)" fill="#F4CF65"/>
      <rect x="42" y="-18" width="22" height="10" rx="5" transform="rotate(24 42 -18)" fill="#8ACBC4"/>
      <rect x="-8" y="-44" width="22" height="10" rx="5" transform="rotate(8 -8 -44)" fill="#FFFDF4"/>
      <!-- Cherry on Top -->
      <path d="M8 -166 Q32 -214 66 -208" fill="none" stroke="#6E9A69" stroke-width="11" stroke-linecap="round"/>
      <circle cx="0" cy="-148" r="36" fill="#D85C68" stroke="{INK}" stroke-width="13"/>
      <ellipse cx="-12" cy="-160" rx="10" ry="6" transform="rotate(-26 -12 -160)" fill="#F9CDD2"/>
    </g>""")


def tab_creek_svg() -> str:
    """Critter Creek: Friendly biscuit puppy face with floppy caramel ears + coral heart."""
    return wrap_tab_svg(f"""
    <g transform="translate(256,266)">
      <!-- Floppy Ears -->
      <ellipse cx="-126" cy="26" rx="46" ry="86" transform="rotate(14 -126 26)" fill="#C78A5B" stroke="{INK}" stroke-width="14"/>
      <ellipse cx="126" cy="26" rx="46" ry="86" transform="rotate(-14 126 26)" fill="#C78A5B" stroke="{INK}" stroke-width="14"/>
      <!-- Puppy Head -->
      <ellipse cx="0" cy="-4" rx="134" ry="116" fill="#E8B986" stroke="{INK}" stroke-width="14"/>
      <ellipse cx="0" cy="40" rx="76" ry="48" fill="#FDF2D8"/>
      <!-- Eyes & Nose -->
      <ellipse cx="-48" cy="-12" rx="16" ry="20" fill="#2E4057"/>
      <ellipse cx="48" cy="-12" rx="16" ry="20" fill="#2E4057"/>
      <circle cx="-54" cy="-20" r="6" fill="{CREAM}"/>
      <circle cx="42" cy="-20" r="6" fill="{CREAM}"/>
      <ellipse cx="0" cy="22" rx="18" ry="12" fill="{INK}"/>
      <path d="M-24 44 Q0 68 24 44" fill="none" stroke="{INK}" stroke-width="10" stroke-linecap="round"/>
      <!-- Coral Heart Charm at bottom -->
      <path d="M0 116 C0 86 -44 86 -44 114 C-44 142 0 172 0 172 C0 172 44 142 44 114 C44 86 0 86 0 116 Z"
            fill="#E27D84" stroke="{INK}" stroke-width="12" stroke-linejoin="round"/>
    </g>""")


TABS_SVG = {
    "meadow": tab_meadow_svg,
    "terrace": tab_terrace_svg,
    "market": tab_market_svg,
    "creek": tab_creek_svg,
}
