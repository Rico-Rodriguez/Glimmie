#!/usr/bin/env python3
"""High-resolution flat Bluey picture-book SVG generator for all 52 Unpacking item kinds.

Every item renders in its exact `UnpackingItemKind.size` aspect ratio with warm
storybook cocoa ink (#6E4E39, zero black ink), flat sunlit highlight planes,
soft warm shadows, cute faces/stitching/glaze details, and flush bottom seating
so props rest solidly on every shelf, desk, bed, rail, and rug.
"""

from __future__ import annotations

import math
from typing import Dict, List, Tuple

INK = "#6E4E39"
INK_SOFT = "#8D6B53"
CREAM = "#FDF8EE"
CREAM_SHADE = "#EFE3CC"
WOOD_LIGHT = "#E6C191"
WOOD_MID = "#C99A67"
WOOD_DARK = "#A37548"
BRASS = "#E9C05B"
BRASS_SHADE = "#C79733"
BLUSH = "#F2A8AE"
LEAF_LIGHT = "#A2CE8E"
LEAF_MID = "#76AE73"
LEAF_DARK = "#568857"

# Mirrors App/Sources/Games/Tidy/TidyItems.swift TidyPalette.families 1:1.
FAMILIES: List[Tuple[str, str, str]] = [
    ("#E2857E", "#C2655E", "#F9DCD9"),  # 0 red/coral
    ("#F2A45A", "#D6833A", "#FCE8D2"),  # 1 orange/apricot
    ("#F4CF65", "#D9AE3B", "#FDF2CC"),  # 2 yellow/buttercup
    ("#8CB88E", "#67946A", "#DDF0DE"),  # 3 green/sage
    ("#66A395", "#4D7D72", "#BFE2DA"),  # 4 deep teal
    ("#74B3E0", "#4E8EC0", "#DCEEFB"),  # 5 sky blue
    ("#8E9ED6", "#6B7BB5", "#E3E8F8"),  # 6 periwinkle/lilac
    ("#D4829C", "#B2607A", "#F6DEE6"),  # 7 rose pink
    ("#C9A47A", "#A8825A", "#E6D7BC"),  # 8 warm wood/tan
    ("#F4EBD9", "#D8C5A3", "#FDF8EE"),  # 9 cream
    ("#8EC7BA", "#66A395", "#DCF2EC"),  # 10 mint
    ("#E3E8F8", "#8E9ED6", "#FDF8EE"),  # 11 silver/cloud
]

ITEM_SIZES: Dict[str, Tuple[int, int]] = {
    "deskLamp": (66, 92),
    "hanbokDoll": (64, 92),
    "jewelCompact": (56, 50),
    "familyPhoto": (78, 68),
    "piggyBank": (72, 56),
    "succulentPot": (56, 64),
    "alarmClock": (60, 64),
    "diaryBook": (58, 70),
    "plushBunny": (66, 90),
    "fairyLights": (176, 42),
    "riceCooker": (82, 72),
    "kettle": (72, 66),
    "teapot": (76, 60),
    "slippers": (86, 42),
    "artPoster": (86, 102),
    "flowerVase": (58, 88),
    "plushCat": (74, 66),
    "musicBox": (64, 74),
    "foldedTowel": (78, 34),
    "soapPump": (48, 76),
    "bathSponge": (56, 49),
    "wateringCan": (88, 65),
    "seedPacket": (55, 69),
    "handTrowel": (39, 86),
    "dressHanger": (74, 112),
    "coatHanger": (78, 114),
    "foldedSweater": (82, 44),
    "sunHat": (84, 48),
    "rainBoots": (74, 64),
    "storyGlobe": (64, 78),
    "nightLight": (62, 68),
    "teaCaddy": (52, 66),
    "wallClock": (72, 72),
    "paintCup": (54, 76),
    "book": (24, 84),
    "teddy": (68, 76),
    "plant": (60, 80),
    "crayon": (20, 72),
    "mug": (48, 44),
    "bowl": (68, 32),
    "plate": (82, 18),
    "shoe": (68, 38),
    "hat": (72, 44),
    "ball": (54, 54),
    "car": (72, 42),
    "star": (58, 58),
    "lunchbox": (80, 56),
    "jar": (44, 58),
    "jam": (44, 50),
    "frame": (64, 78),
    "block": (46, 46),
    "duck": (52, 46),
}


def fam(ci: int) -> Tuple[str, str, str]:
    return FAMILIES[ci % len(FAMILIES)]


def wrap_svg(w: int, h: int, body: str) -> str:
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" '
        f'viewBox="0 0 {w} {h}" stroke-linecap="round" stroke-linejoin="round">'
        f"{body}</svg>"
    )


def cute_face(cx: float, cy: float, spread: float = 8.0, scale: float = 1.0, sleeping: bool = False) -> str:
    r = 1.9 * scale
    cheek_r = 2.6 * scale
    if sleeping:
        eyes = (
            f'<path d="M{cx-spread-2.5*scale:.1f} {cy:.1f} Q{cx-spread:.1f} {cy+2.6*scale:.1f} {cx-spread+2.5*scale:.1f} {cy:.1f}" '
            f'fill="none" stroke="{INK}" stroke-width="{1.6*scale:.2f}"/>'
            f'<path d="M{cx+spread-2.5*scale:.1f} {cy:.1f} Q{cx+spread:.1f} {cy+2.6*scale:.1f} {cx+spread+2.5*scale:.1f} {cy:.1f}" '
            f'fill="none" stroke="{INK}" stroke-width="{1.6*scale:.2f}"/>'
        )
    else:
        eyes = (
            f'<circle cx="{cx-spread:.1f}" cy="{cy:.1f}" r="{r:.2f}" fill="{INK}"/>'
            f'<circle cx="{cx-spread-0.6*scale:.1f}" cy="{cy-0.6*scale:.1f}" r="{r*0.38:.2f}" fill="#FFFDF9"/>'
            f'<circle cx="{cx+spread:.1f}" cy="{cy:.1f}" r="{r:.2f}" fill="{INK}"/>'
            f'<circle cx="{cx+spread-0.6*scale:.1f}" cy="{cy-0.6*scale:.1f}" r="{r*0.38:.2f}" fill="#FFFDF9"/>'
        )
    cheeks = (
        f'<ellipse cx="{cx-spread-3.2*scale:.1f}" cy="{cy+2.6*scale:.1f}" rx="{cheek_r*1.2:.2f}" ry="{cheek_r*0.75:.2f}" fill="{BLUSH}" opacity="0.72"/>'
        f'<ellipse cx="{cx+spread+3.2*scale:.1f}" cy="{cy+2.6*scale:.1f}" rx="{cheek_r*1.2:.2f}" ry="{cheek_r*0.75:.2f}" fill="{BLUSH}" opacity="0.72"/>'
    )
    smile = (
        f'<path d="M{cx-2.6*scale:.1f} {cy+2.5*scale:.1f} Q{cx:.1f} {cy+5.2*scale:.1f} {cx+2.6*scale:.1f} {cy+2.5*scale:.1f}" '
        f'fill="none" stroke="{INK}" stroke-width="{1.45*scale:.2f}"/>'
    )
    return cheeks + eyes + smile


def star_poly(cx: float, cy: float, r_out: float, r_in: float, pts: int = 5) -> str:
    coords = []
    for i in range(pts * 2):
        a = -math.pi / 2 + i * math.pi / pts
        r = r_out if i % 2 == 0 else r_in
        coords.append(f"{cx + math.cos(a)*r:.2f},{cy + math.sin(a)*r:.2f}")
    return " ".join(coords)


# ---------------------------------------------------------------------------
# All 52 Crisp Flat Bluey Picture-Book Item Illustrators
# ---------------------------------------------------------------------------

def render_item_svg(kind: str, ci: int = 0) -> str:
    w, h = ITEM_SIZES[kind]
    m, s, l = fam(ci)
    a_m, a_s, a_l = fam(ci + 3)

    if kind == "deskLamp":
        body = f"""
        <path d="M35 83 L48 53 L30 29" fill="none" stroke="{BRASS}" stroke-width="5.5"/>
        <path d="M35 83 L48 53 L30 29" fill="none" stroke="{INK}" stroke-width="2.1"/>
        <circle cx="48" cy="53" r="4.5" fill="{BRASS}" stroke="{INK}" stroke-width="1.9"/>
        <circle cx="48" cy="53" r="1.7" fill="{CREAM}"/>
        <path d="M13 89 C13 80 22 76 34 76 C46 76 55 80 55 89 Z" fill="{m}" stroke="{INK}" stroke-width="2.1"/>
        <path d="M18 83 C23 79 34 79 44 82" fill="none" stroke="{l}" stroke-width="2.6" opacity="0.8"/>
        <rect x="28" y="72" width="12" height="5" rx="2.5" fill="{BRASS}" stroke="{INK}" stroke-width="1.8"/>
        <ellipse cx="22" cy="40" rx="14" ry="7" transform="rotate(-22 22 40)" fill="#FFF4BF" stroke="{INK}" stroke-width="1.8"/>
        <circle cx="24" cy="41" r="5" fill="#FFFBE2"/>
        <path d="M7 39 C10 15 26 8 41 18 L45 27 C34 36 17 42 7 39 Z" fill="{m}" stroke="{INK}" stroke-width="2.2"/>
        <path d="M13 33 C16 20 26 14 35 18" fill="none" stroke="{l}" stroke-width="3.2" opacity="0.82"/>
        <path d="M29 12 C31 8 36 8 38 12" fill="{BRASS}" stroke="{INK}" stroke-width="1.9"/>
        """
        return wrap_svg(w, h, body)

    if kind == "hanbokDoll":
        body = f"""
        <circle cx="17" cy="24" r="7" fill="#5A453B" stroke="{INK}" stroke-width="2"/>
        <circle cx="47" cy="24" r="7" fill="#5A453B" stroke="{INK}" stroke-width="2"/>
        <path d="M13 21 Q9 27 12 31" fill="none" stroke="{m}" stroke-width="3"/>
        <path d="M51 21 Q55 27 52 31" fill="none" stroke="{m}" stroke-width="3"/>
        <path d="M14 55 C8 70 8 83 11 89 L53 89 C56 83 56 70 50 55 Z" fill="{m}" stroke="{INK}" stroke-width="2.2"/>
        <path d="M16 58 C12 70 12 80 14 86 L25 86 C23 74 24 64 25 56 Z" fill="{l}" opacity="0.45"/>
        <path d="M40 56 C43 66 44 76 43 87 L51 87 C53 80 52 69 48 56 Z" fill="{s}" opacity="0.42"/>
        <path d="M11 82 Q32 85 53 82" fill="none" stroke="{BRASS}" stroke-width="2.4"/>
        <circle cx="20" cy="77" r="2.2" fill="{CREAM}"/><circle cx="32" cy="78" r="2.2" fill="{CREAM}"/><circle cx="44" cy="77" r="2.2" fill="{CREAM}"/>
        <path d="M19 42 C12 45 10 53 14 57 L22 55 L42 55 L50 57 C54 53 52 45 45 42 Z" fill="{CREAM}" stroke="{INK}" stroke-width="2.1"/>
        <path d="M19 43 L32 52 L45 43" fill="none" stroke="{s}" stroke-width="2.2"/>
        <path d="M32 51 L26 63" fill="none" stroke="{a_m}" stroke-width="3.2"/>
        <path d="M32 51 L38 66" fill="none" stroke="{a_m}" stroke-width="3.2"/>
        <circle cx="32" cy="50" r="3" fill="{a_m}" stroke="{INK}" stroke-width="1.5"/>
        <circle cx="32" cy="27" r="14.5" fill="#FDE4CE" stroke="{INK}" stroke-width="2.1"/>
        <path d="M17.5 25 C18 11 46 11 46.5 25 C41 18 36 17 32 20 C28 17 23 18 17.5 25 Z" fill="#5A453B" stroke="{INK}" stroke-width="2"/>
        <circle cx="32" cy="12" r="3.4" fill="{BRASS}" stroke="{INK}" stroke-width="1.5"/>
        {cute_face(32, 29, spread=5.5, scale=0.82)}
        """
        return wrap_svg(w, h, body)

    if kind == "jewelCompact":
        body = f"""
        <ellipse cx="28" cy="40" rx="22" ry="7.5" fill="{s}" stroke="{INK}" stroke-width="2.1"/>
        <ellipse cx="28" cy="37" rx="22" ry="7.5" fill="{m}" stroke="{INK}" stroke-width="2.1"/>
        <ellipse cx="28" cy="36.5" rx="16" ry="4.8" fill="{l}" stroke="{BRASS}" stroke-width="1.6"/>
        <ellipse cx="28" cy="20" rx="20" ry="15" fill="{m}" stroke="{INK}" stroke-width="2.2"/>
        <ellipse cx="28" cy="20" rx="15.5" ry="11.5" fill="#DDF0F5" stroke="{BRASS}" stroke-width="2.1"/>
        <path d="M18 15 L25 11 M19 23 L33 13" stroke="#FFFFFF" stroke-width="2.4" opacity="0.88"/>
        <polygon points="{star_poly(35, 18, 3.8, 1.5, 4)}" fill="#FFF9DC"/>
        <rect x="24" y="42" width="8" height="4.5" rx="2" fill="{BRASS}" stroke="{INK}" stroke-width="1.5"/>
        <circle cx="28" cy="7.5" r="3.2" fill="{BRASS}" stroke="{INK}" stroke-width="1.5"/>
        """
        return wrap_svg(w, h, body)

    if kind == "familyPhoto":
        body = f"""
        <rect x="4" y="5" width="70" height="60" rx="7" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.3"/>
        <rect x="8.5" y="9.5" width="61" height="51" rx="4" fill="{CREAM}" stroke="{INK_SOFT}" stroke-width="1.4"/>
        <rect x="13.5" y="14.5" width="51" height="41" rx="2.5" fill="#DCEEFB" stroke="{INK_SOFT}" stroke-width="1.2"/>
        <path d="M13.5 44 Q28 38 42 43 Q55 47 64.5 41 L64.5 55.5 L13.5 55.5 Z" fill="{LEAF_LIGHT}"/>
        <circle cx="55" cy="22" r="5.5" fill="#F8DB7B"/>
        <circle cx="26" cy="36" r="5" fill="#FDE4CE" stroke="{INK}" stroke-width="1.4"/>
        <path d="M19 52 C19 43 33 43 33 52 Z" fill="{m}" stroke="{INK}" stroke-width="1.4"/>
        <circle cx="49" cy="35" r="5.3" fill="#FDE4CE" stroke="{INK}" stroke-width="1.4"/>
        <path d="M41.5 52 C41.5 42 56.5 42 56.5 52 Z" fill="{a_m}" stroke="{INK}" stroke-width="1.4"/>
        <circle cx="38" cy="40" r="4.2" fill="#FDE4CE" stroke="{INK}" stroke-width="1.4"/>
        <path d="M32.5 53 C32.5 45.5 43.5 45.5 43.5 53 Z" fill="#F4CF65" stroke="{INK}" stroke-width="1.4"/>
        <circle cx="9" cy="9.5" r="1.7" fill="{BRASS}"/><circle cx="69" cy="9.5" r="1.7" fill="{BRASS}"/>
        <circle cx="9" cy="60.5" r="1.7" fill="{BRASS}"/><circle cx="69" cy="60.5" r="1.7" fill="{BRASS}"/>
        """
        return wrap_svg(w, h, body)

    if kind == "piggyBank":
        body = f"""
        <path d="M60 28 C67 23 68 31 63 32" fill="none" stroke="{INK}" stroke-width="2.2"/>
        <rect x="20" y="42" width="9" height="11" rx="4" fill="{s}" stroke="{INK}" stroke-width="2.1"/>
        <rect x="44" y="42" width="9" height="11" rx="4" fill="{s}" stroke="{INK}" stroke-width="2.1"/>
        <ellipse cx="38" cy="30" rx="24" ry="18" fill="{m}" stroke="{INK}" stroke-width="2.2"/>
        <path d="M24 18 C32 14 45 14 53 19" fill="none" stroke="{l}" stroke-width="3.6" opacity="0.85"/>
        <path d="M22 15 C18 7 28 7 29 14 Z" fill="{m}" stroke="{INK}" stroke-width="2"/>
        <path d="M24 13 C22 10 26 10 27 13 Z" fill="{l}"/>
        <ellipse cx="13" cy="31" rx="6.5" ry="7.5" fill="{l}" stroke="{INK}" stroke-width="2.1"/>
        <ellipse cx="11.5" cy="30.5" rx="1.4" ry="2.2" fill="{INK}"/>
        <ellipse cx="15" cy="30.5" rx="1.4" ry="2.2" fill="{INK}"/>
        <rect x="33" y="13" width="12" height="3.2" rx="1.5" fill="{INK}"/>
        <circle cx="39" cy="9" r="5" fill="{BRASS}" stroke="{INK}" stroke-width="1.8"/>
        <circle cx="39" cy="9" r="2.2" fill="#FDF2CC"/>
        <circle cx="24" cy="26" r="2.2" fill="{INK}"/>
        <circle cx="23.4" cy="25.3" r="0.8" fill="#FFFFFF"/>
        <ellipse cx="26" cy="31" rx="3.4" ry="2" fill="{BLUSH}" opacity="0.75"/>
        """
        return wrap_svg(w, h, body)

    if kind == "succulentPot":
        body = f"""
        <ellipse cx="28" cy="24" rx="16" ry="11" fill="{LEAF_DARK}" stroke="{INK}" stroke-width="1.9"/>
        <ellipse cx="16" cy="27" rx="8" ry="11" transform="rotate(-30 16 27)" fill="{LEAF_MID}" stroke="{INK}" stroke-width="1.9"/>
        <ellipse cx="40" cy="27" rx="8" ry="11" transform="rotate(30 40 27)" fill="{LEAF_MID}" stroke="{INK}" stroke-width="1.9"/>
        <ellipse cx="22" cy="21" rx="7" ry="11" transform="rotate(-14 22 21)" fill="{LEAF_LIGHT}" stroke="{INK}" stroke-width="1.8"/>
        <ellipse cx="34" cy="21" rx="7" ry="11" transform="rotate(14 34 21)" fill="{LEAF_LIGHT}" stroke="{INK}" stroke-width="1.8"/>
        <ellipse cx="28" cy="18" rx="6" ry="9.5" fill="#C4E1AE" stroke="{INK}" stroke-width="1.8"/>
        <circle cx="28" cy="12" r="2.2" fill="{BLUSH}"/>
        <path d="M12 36 L44 36 L40 61 L16 61 Z" fill="{m}" stroke="{INK}" stroke-width="2.2"/>
        <path d="M14 48 L42 48" stroke="{CREAM}" stroke-width="4"/>
        <path d="M15 54 L41 54" stroke="{s}" stroke-width="2.5"/>
        <rect x="9" y="31" width="38" height="8" rx="4" fill="{m}" stroke="{INK}" stroke-width="2.2"/>
        <line x1="14" y1="34" x2="36" y2="34" stroke="{l}" stroke-width="2.2" opacity="0.8"/>
        """
        return wrap_svg(w, h, body)

    if kind == "alarmClock":
        body = f"""
        <path d="M15 16 Q30 4 45 16" fill="none" stroke="{BRASS}" stroke-width="3.2"/>
        <path d="M15 16 Q30 4 45 16" fill="none" stroke="{INK}" stroke-width="1.5"/>
        <circle cx="14" cy="16" r="8.5" fill="{BRASS}" stroke="{INK}" stroke-width="2.1"/>
        <circle cx="46" cy="16" r="8.5" fill="{BRASS}" stroke="{INK}" stroke-width="2.1"/>
        <rect x="28" y="8" width="4" height="8" rx="2" fill="{BRASS_SHADE}" stroke="{INK}" stroke-width="1.5"/>
        <path d="M16 53 L12 61 M44 53 L48 61" stroke="{BRASS_SHADE}" stroke-width="4.5"/>
        <path d="M16 53 L12 61 M44 53 L48 61" stroke="{INK}" stroke-width="1.8"/>
        <circle cx="30" cy="36" r="21" fill="{m}" stroke="{INK}" stroke-width="2.3"/>
        <circle cx="30" cy="36" r="15.5" fill="{CREAM}" stroke="{INK}" stroke-width="1.8"/>
        <circle cx="30" cy="24" r="1.4" fill="{INK_SOFT}"/><circle cx="42" cy="36" r="1.4" fill="{INK_SOFT}"/>
        <circle cx="30" cy="48" r="1.4" fill="{INK_SOFT}"/><circle cx="18" cy="36" r="1.4" fill="{INK_SOFT}"/>
        <line x1="30" y1="36" x2="30" y2="27" stroke="{INK}" stroke-width="2.5"/>
        <line x1="30" y1="36" x2="38" y2="39" stroke="{s}" stroke-width="2.2"/>
        <circle cx="30" cy="36" r="2.6" fill="{BRASS}" stroke="{INK}" stroke-width="1.4"/>
        """
        return wrap_svg(w, h, body)

    if kind == "diaryBook":
        body = f"""
        <rect x="10" y="6" width="41" height="58" rx="6" fill="{s}" stroke="{INK}" stroke-width="2.2"/>
        <rect x="8" y="5" width="39" height="56" rx="5.5" fill="{m}" stroke="{INK}" stroke-width="2.2"/>
        <rect x="8" y="5" width="9" height="56" rx="4" fill="{s}" stroke="{INK}" stroke-width="2"/>
        <line x1="17" y1="10" x2="17" y2="56" stroke="{l}" stroke-width="1.8" stroke-dasharray="3 3"/>
        <rect x="22" y="16" width="19" height="15" rx="3.5" fill="{CREAM}" stroke="{INK}" stroke-width="1.6"/>
        <polygon points="{star_poly(31.5, 23.5, 5, 2.2, 5)}" fill="{BRASS}" stroke="{INK}" stroke-width="1.2"/>
        <path d="M40 61 L40 68 L43.5 65.5 L47 68 L47 61 Z" fill="{BRASS}" stroke="{INK}" stroke-width="1.5"/>
        <rect x="42" y="29" width="10" height="9" rx="3" fill="{BRASS}" stroke="{INK}" stroke-width="1.8"/>
        <circle cx="46.5" cy="33.5" r="1.6" fill="{CREAM}"/>
        """
        return wrap_svg(w, h, body)

    if kind == "plushBunny":
        body = f"""
        <ellipse cx="22" cy="18" rx="7.5" ry="16" transform="rotate(-10 22 18)" fill="{m}" stroke="{INK}" stroke-width="2.2"/>
        <ellipse cx="22.5" cy="19" rx="3.8" ry="11" transform="rotate(-10 22.5 19)" fill="{l}"/>
        <ellipse cx="44" cy="18" rx="7.5" ry="16" transform="rotate(10 44 18)" fill="{m}" stroke="{INK}" stroke-width="2.2"/>
        <ellipse cx="43.5" cy="19" rx="3.8" ry="11" transform="rotate(10 43.5 19)" fill="{l}"/>
        <ellipse cx="33" cy="68" rx="18" ry="19" fill="{m}" stroke="{INK}" stroke-width="2.2"/>
        <ellipse cx="33" cy="70" rx="11" ry="12" fill="{CREAM}"/>
        <ellipse cx="14" cy="64" rx="6.5" ry="9" transform="rotate(24 14 64)" fill="{m}" stroke="{INK}" stroke-width="2.1"/>
        <ellipse cx="52" cy="64" rx="6.5" ry="9" transform="rotate(-24 52 64)" fill="{m}" stroke="{INK}" stroke-width="2.1"/>
        <ellipse cx="21" cy="83" rx="8.5" ry="5.2" fill="{l}" stroke="{INK}" stroke-width="2.1"/>
        <ellipse cx="45" cy="83" rx="8.5" ry="5.2" fill="{l}" stroke="{INK}" stroke-width="2.1"/>
        <circle cx="33" cy="40" r="16" fill="{m}" stroke="{INK}" stroke-width="2.2"/>
        <path d="M24 53 L33 57 L42 53 L39 59 L33 57 L27 59 Z" fill="{a_m}" stroke="{INK}" stroke-width="1.6"/>
        <circle cx="33" cy="56" r="2.6" fill="{BRASS}" stroke="{INK}" stroke-width="1.4"/>
        {cute_face(33, 40, spread=6.2, scale=0.88)}
        <ellipse cx="33" cy="41.2" rx="2.3" ry="1.6" fill="{BLUSH}" stroke="{INK}" stroke-width="1.2"/>
        """
        return wrap_svg(w, h, body)

    if kind == "fairyLights":
        bulbs = [
            (20, 21, "#FFF1A8"),
            (45, 27, "#F9C5B8"),
            (72, 31, "#FFF1A8"),
            (99, 29, "#BFE7D8"),
            (126, 25, "#F9D0DC"),
            (153, 20, "#FFF1A8"),
        ]
        bulb_svg = []
        for idx, (bx, by, col) in enumerate(bulbs):
            bulb_svg.append(f'<circle cx="{bx}" cy="{by+5}" r="10.5" fill="{col}" opacity="0.34"/>')
            bulb_svg.append(f'<rect x="{bx-2.8}" y="{by-2}" width="5.6" height="4.5" rx="1.2" fill="{BRASS}" stroke="{INK}" stroke-width="1.4"/>')
            if idx % 2 == 1:
                bulb_svg.append(f'<polygon points="{star_poly(bx, by+7.5, 6.2, 3.0, 5)}" fill="{col}" stroke="{INK}" stroke-width="1.5"/>')
            else:
                bulb_svg.append(f'<ellipse cx="{bx}" cy="{by+7}" rx="5" ry="6.2" fill="{col}" stroke="{INK}" stroke-width="1.5"/>')
                bulb_svg.append(f'<circle cx="{bx-1.6}" cy="{by+5}" r="1.4" fill="#FFFFFF" opacity="0.85"/>')
        body = (
            f'<path d="M6 12 Q48 26 88 28 Q130 28 170 12" fill="none" stroke="{INK}" stroke-width="2.4"/>'
            + "".join(bulb_svg)
        )
        return wrap_svg(w, h, body)

    if kind == "riceCooker":
        body = f"""
        <path d="M22 25 C22 10 60 10 60 25" fill="none" stroke="{INK_SOFT}" stroke-width="4.5"/>
        <path d="M22 25 C22 10 60 10 60 25" fill="none" stroke="{INK}" stroke-width="1.8"/>
        <rect x="19" y="62" width="11" height="7" rx="3" fill="{s}" stroke="{INK}" stroke-width="1.9"/>
        <rect x="52" y="62" width="11" height="7" rx="3" fill="{s}" stroke="{INK}" stroke-width="1.9"/>
        <rect x="11" y="24" width="60" height="42" rx="16" fill="{m}" stroke="{INK}" stroke-width="2.3"/>
        <path d="M13 33 L69 33" stroke="{INK}" stroke-width="2"/>
        <path d="M18 24 C23 16 59 16 64 24 Z" fill="{l}" stroke="{INK}" stroke-width="2.1"/>
        <rect x="35" y="14" width="12" height="5" rx="2.5" fill="{CREAM}" stroke="{INK}" stroke-width="1.7"/>
        <rect x="22" y="40" width="38" height="17" rx="7" fill="{CREAM}" stroke="{INK}" stroke-width="1.8"/>
        <circle cx="31" cy="48.5" r="3.4" fill="{a_m}" stroke="{INK}" stroke-width="1.4"/>
        <rect x="39" y="45.5" width="15" height="6" rx="3" fill="#DCF2EC" stroke="{INK_SOFT}" stroke-width="1.3"/>
        <path d="M19 30 Q41 27 63 30" fill="none" stroke="#FFFFFF" stroke-width="2.4" opacity="0.7"/>
        """
        return wrap_svg(w, h, body)

    if kind == "kettle":
        body = f"""
        <path d="M18 33 C14 10 54 10 50 33" fill="none" stroke="{WOOD_DARK}" stroke-width="5.5"/>
        <path d="M18 33 C14 10 54 10 50 33" fill="none" stroke="{INK}" stroke-width="1.8"/>
        <path d="M51 45 C60 42 64 31 67 25 L62 23 C58 31 53 35 48 37 Z" fill="{m}" stroke="{INK}" stroke-width="2.1"/>
        <rect x="61" y="19" width="8" height="5" rx="2" transform="rotate(24 65 21.5)" fill="{BRASS}" stroke="{INK}" stroke-width="1.6"/>
        <path d="M10 55 C10 34 20 28 34 28 C48 28 58 34 58 55 C58 61 52 63 34 63 C16 63 10 61 10 55 Z" fill="{m}" stroke="{INK}" stroke-width="2.3"/>
        <path d="M17 50 C18 38 25 34 32 34" fill="none" stroke="{l}" stroke-width="3.4" opacity="0.82"/>
        <ellipse cx="34" cy="29" rx="13" ry="5" fill="{l}" stroke="{INK}" stroke-width="2"/>
        <circle cx="34" cy="23" r="4" fill="{WOOD_MID}" stroke="{INK}" stroke-width="1.8"/>
        <line x1="12" y1="57" x2="56" y2="57" stroke="{s}" stroke-width="3"/>
        """
        return wrap_svg(w, h, body)

    if kind == "teapot":
        body = f"""
        <path d="M18 26 C6 24 5 46 19 46" fill="none" stroke="{m}" stroke-width="5.5"/>
        <path d="M18 26 C6 24 5 46 19 46" fill="none" stroke="{INK}" stroke-width="2"/>
        <path d="M54 37 C63 34 66 25 71 21 L67 17 C62 22 58 28 52 30 Z" fill="{m}" stroke="{INK}" stroke-width="2.1"/>
        <ellipse cx="37" cy="39" rx="21" ry="17" fill="{m}" stroke="{INK}" stroke-width="2.3"/>
        <rect x="24" y="52" width="26" height="5.5" rx="2.5" fill="{s}" stroke="{INK}" stroke-width="1.9"/>
        <path d="M17 39 Q37 44 57 39" fill="none" stroke="{CREAM}" stroke-width="5.5"/>
        <circle cx="28" cy="40" r="2.2" fill="{a_m}"/><circle cx="37" cy="41" r="2.2" fill="{BRASS}"/><circle cx="46" cy="40" r="2.2" fill="{a_m}"/>
        <path d="M23 23 C26 15 48 15 51 23 Z" fill="{l}" stroke="{INK}" stroke-width="2.1"/>
        <circle cx="37" cy="13" r="4.2" fill="{BRASS}" stroke="{INK}" stroke-width="1.8"/>
        """
        return wrap_svg(w, h, body)

    if kind == "slippers":
        def one_slipper(ox: float) -> str:
            return f"""
            <ellipse cx="{ox+19}" cy="35" rx="17" ry="5" fill="{WOOD_MID}" stroke="{INK}" stroke-width="1.9"/>
            <path d="M{ox+4} 33 C{ox+3} 17 {ox+14} 13 {ox+24} 15 C{ox+34} 17 {ox+36} 27 {ox+34} 33 Z" fill="{m}" stroke="{INK}" stroke-width="2.1"/>
            <ellipse cx="{ox+13}" cy="24" rx="7" ry="5" fill="{CREAM}" stroke="{INK}" stroke-width="1.7"/>
            <ellipse cx="{ox+22}" cy="11" rx="3.4" ry="6.5" transform="rotate(-14 {ox+22} 11)" fill="{m}" stroke="{INK}" stroke-width="1.8"/>
            <ellipse cx="{ox+29}" cy="12" rx="3.4" ry="6.5" transform="rotate(14 {ox+29} 12)" fill="{m}" stroke="{INK}" stroke-width="1.8"/>
            <circle cx="{ox+23}" cy="22" r="1.4" fill="{INK}"/><circle cx="{ox+29}" cy="22" r="1.4" fill="{INK}"/>
            <ellipse cx="{ox+26}" cy="24.5" rx="2.2" ry="1.4" fill="{BLUSH}"/>
            """
        return wrap_svg(w, h, one_slipper(4) + one_slipper(44))

    if kind == "artPoster":
        if ci % 3 == 0:
            art = f"""
            <rect x="11" y="13" width="64" height="76" rx="2" fill="#DCEEFB"/>
            <circle cx="56" cy="29" r="9.5" fill="#F8DB7B"/>
            <path d="M11 64 Q30 46 50 61 Q63 70 75 56 L75 89 L11 89 Z" fill="{LEAF_LIGHT}"/>
            <path d="M11 73 Q34 62 56 76 Q68 82 75 74 L75 89 L11 89 Z" fill="{LEAF_MID}"/>
            <path d="M22 50 Q28 43 34 50 Q40 43 46 50" fill="none" stroke="{CREAM}" stroke-width="3.2"/>
            """
        elif ci % 3 == 1:
            art = f"""
            <rect x="11" y="13" width="64" height="76" rx="2" fill="#FDF2E6"/>
            <path d="M22 68 A21 21 0 0 1 64 68" fill="none" stroke="#E2857E" stroke-width="6"/>
            <path d="M28 68 A15 15 0 0 1 58 68" fill="none" stroke="#F4CF65" stroke-width="6"/>
            <path d="M34 68 A9 9 0 0 1 52 68" fill="none" stroke="#8EC7BA" stroke-width="6"/>
            <ellipse cx="25" cy="70" rx="9" ry="5.5" fill="{CREAM}" stroke="{INK_SOFT}" stroke-width="1.3"/>
            <ellipse cx="61" cy="70" rx="9" ry="5.5" fill="{CREAM}" stroke="{INK_SOFT}" stroke-width="1.3"/>
            <polygon points="{star_poly(43, 27, 6.5, 2.8, 5)}" fill="{BRASS}"/>
            """
        else:
            art = f"""
            <rect x="11" y="13" width="64" height="76" rx="2" fill="#F5EEF9"/>
            <path d="M43 79 L43 44 M43 65 L30 52 M43 60 L56 48" stroke="{LEAF_DARK}" stroke-width="2.6"/>
            <circle cx="43" cy="37" r="9" fill="{m}" stroke="{INK}" stroke-width="1.5"/>
            <circle cx="43" cy="37" r="3.6" fill="#F8DB7B"/>
            <circle cx="28" cy="49" r="6.5" fill="{a_m}" stroke="{INK}" stroke-width="1.5"/>
            <circle cx="58" cy="46" r="6.5" fill="#F4CF65" stroke="{INK}" stroke-width="1.5"/>
            """
        body = f"""
        <rect x="6" y="8" width="74" height="88" rx="4" fill="{CREAM}" stroke="{INK}" stroke-width="2.2"/>
        {art}
        <rect x="11" y="13" width="64" height="76" rx="2" fill="none" stroke="{INK_SOFT}" stroke-width="1.3"/>
        <rect x="2" y="9" width="18" height="7" rx="1.5" transform="rotate(-32 11 12.5)" fill="{l}" stroke="{INK_SOFT}" stroke-width="1.2" opacity="0.9"/>
        <rect x="66" y="9" width="18" height="7" rx="1.5" transform="rotate(32 75 12.5)" fill="{l}" stroke="{INK_SOFT}" stroke-width="1.2" opacity="0.9"/>
        """
        return wrap_svg(w, h, body)

    if kind == "flowerVase":
        body = f"""
        <path d="M29 48 L22 22 M29 48 L36 20 M29 48 L15 32 M29 48 L43 32" stroke="{LEAF_DARK}" stroke-width="2.4"/>
        <ellipse cx="14" cy="34" rx="5.5" ry="3.2" transform="rotate(-25 14 34)" fill="{LEAF_MID}" stroke="{INK}" stroke-width="1.3"/>
        <ellipse cx="44" cy="34" rx="5.5" ry="3.2" transform="rotate(25 44 34)" fill="{LEAF_MID}" stroke="{INK}" stroke-width="1.3"/>
        <circle cx="21" cy="20" r="8" fill="{m}" stroke="{INK}" stroke-width="1.7"/>
        <circle cx="21" cy="20" r="3.2" fill="#F8DB7B"/>
        <circle cx="37" cy="18" r="8.5" fill="{CREAM}" stroke="{INK}" stroke-width="1.7"/>
        <circle cx="37" cy="18" r="3.4" fill="#F2A45A"/>
        <circle cx="29" cy="29" r="7" fill="{a_m}" stroke="{INK}" stroke-width="1.7"/>
        <circle cx="29" cy="29" r="2.8" fill="#FDF2CC"/>
        <path d="M21 44 L37 44 L36 53 C45 58 47 73 41 85 L17 85 C11 73 13 58 22 53 Z" fill="{l}" stroke="{INK}" stroke-width="2.2"/>
        <path d="M18 65 Q29 70 40 65" fill="none" stroke="{m}" stroke-width="3.5"/>
        <path d="M20 57 C17 65 18 75 21 81" fill="none" stroke="#FFFFFF" stroke-width="2.6" opacity="0.78"/>
        <rect x="19" y="42" width="20" height="5" rx="2.5" fill="{CREAM}" stroke="{INK}" stroke-width="1.9"/>
        """
        return wrap_svg(w, h, body)

    if kind == "plushCat":
        body = f"""
        <path d="M56 54 C69 52 70 36 60 35" fill="none" stroke="{m}" stroke-width="7.5"/>
        <path d="M56 54 C69 52 70 36 60 35" fill="none" stroke="{INK}" stroke-width="2.1"/>
        <ellipse cx="38" cy="46" rx="23" ry="17" fill="{m}" stroke="{INK}" stroke-width="2.2"/>
        <ellipse cx="38" cy="52" rx="13" ry="9" fill="{CREAM}"/>
        <path d="M19 22 L15 8 L28 15 Z" fill="{m}" stroke="{INK}" stroke-width="2.1"/>
        <path d="M19.5 19 L17.5 12 L24.5 16 Z" fill="{BLUSH}"/>
        <path d="M49 22 L53 8 L40 15 Z" fill="{m}" stroke="{INK}" stroke-width="2.1"/>
        <path d="M48.5 19 L50.5 12 L43.5 16 Z" fill="{BLUSH}"/>
        <ellipse cx="34" cy="27" rx="18" ry="15" fill="{m}" stroke="{INK}" stroke-width="2.2"/>
        <path d="M30 13 L30 18 M34 12 L34 19 M38 13 L38 18" stroke="{s}" stroke-width="2.2"/>
        <path d="M12 27 L19 28 M12 31 L19 31 M49 28 L56 27 M49 31 L56 31" stroke="{INK_SOFT}" stroke-width="1.4"/>
        {cute_face(34, 27, spread=6.5, scale=0.88)}
        <path d="M22 41 Q34 45 46 41" fill="none" stroke="{a_m}" stroke-width="3.2"/>
        <circle cx="34" cy="44" r="3.4" fill="{BRASS}" stroke="{INK}" stroke-width="1.5"/>
        <ellipse cx="25" cy="60" rx="6.5" ry="4" fill="{l}" stroke="{INK}" stroke-width="1.9"/>
        <ellipse cx="47" cy="60" rx="6.5" ry="4" fill="{l}" stroke="{INK}" stroke-width="1.9"/>
        """
        return wrap_svg(w, h, body)

    if kind == "musicBox":
        body = f"""
        <rect x="8" y="39" width="48" height="31" rx="6" fill="{m}" stroke="{INK}" stroke-width="2.2"/>
        <rect x="13" y="45" width="38" height="19" rx="4" fill="{l}" stroke="{INK_SOFT}" stroke-width="1.5"/>
        <path d="M10 39 L16 14 L48 14 L54 39 Z" fill="{s}" stroke="{INK}" stroke-width="2.2"/>
        <path d="M15 36 L19 18 L45 18 L49 36 Z" fill="{CREAM}" stroke="{BRASS}" stroke-width="1.6"/>
        <line x1="32" y1="39" x2="32" y2="27" stroke="{BRASS}" stroke-width="2.6"/>
        <polygon points="{star_poly(32, 24, 7.5, 3.4, 5)}" fill="{BRASS}" stroke="{INK}" stroke-width="1.6"/>
        <rect x="56" y="51" width="5" height="6" rx="1.5" fill="{BRASS}" stroke="{INK}" stroke-width="1.5"/>
        <circle cx="59" cy="49" r="3" fill="{BRASS}" stroke="{INK}" stroke-width="1.5"/>
        <circle cx="32" cy="54.5" r="3.2" fill="{BRASS}" stroke="{INK}" stroke-width="1.4"/>
        """
        return wrap_svg(w, h, body)

    if kind == "foldedTowel":
        body = f"""
        <rect x="6" y="18" width="66" height="13.5" rx="6" fill="{s}" stroke="{INK}" stroke-width="2.1"/>
        <line x1="12" y1="25" x2="66" y2="25" stroke="{CREAM}" stroke-width="2" stroke-dasharray="4 3"/>
        <rect x="9" y="6" width="60" height="14" rx="6" fill="{m}" stroke="{INK}" stroke-width="2.1"/>
        <path d="M16 10 L62 10" stroke="{l}" stroke-width="2.8" opacity="0.8"/>
        <line x1="15" y1="15" x2="63" y2="15" stroke="{CREAM}" stroke-width="1.8" stroke-dasharray="3 3"/>
        <path d="M51 6 Q57 1 63 5" fill="none" stroke="{LEAF_MID}" stroke-width="2"/>
        <circle cx="62" cy="4.5" r="2.2" fill="#B59BE0"/>
        """
        return wrap_svg(w, h, body)

    if kind == "soapPump":
        body = f"""
        <path d="M24 23 L24 10 L37 10 C40 10 41 13 40 15" fill="none" stroke="{BRASS}" stroke-width="4.2"/>
        <path d="M24 23 L24 10 L37 10 C40 10 41 13 40 15" fill="none" stroke="{INK}" stroke-width="1.7"/>
        <rect x="18" y="19" width="12" height="7" rx="2.5" fill="{BRASS}" stroke="{INK}" stroke-width="1.8"/>
        <path d="M12 31 C12 26 17 25 24 25 C31 25 36 26 36 31 L39 66 C39 71 35 73 24 73 C13 73 9 71 9 66 Z" fill="{m}" stroke="{INK}" stroke-width="2.2"/>
        <rect x="14" y="40" width="20" height="20" rx="4" fill="{CREAM}" stroke="{INK_SOFT}" stroke-width="1.4"/>
        <path d="M24 55 L24 45 M24 51 L19 47 M24 49 L29 46" stroke="{LEAF_MID}" stroke-width="1.8"/>
        <path d="M14 33 L13 62" stroke="#FFFFFF" stroke-width="2.4" opacity="0.65"/>
        """
        return wrap_svg(w, h, body)

    if kind == "bathSponge":
        body = f"""
        <path d="M40 12 C47 4 53 9 47 17" fill="none" stroke="{CREAM_SHADE}" stroke-width="2.6"/>
        <path d="M12 24 C8 16 16 9 24 12 C28 6 38 7 41 13 C49 14 51 23 46 29 C50 36 44 44 35 42 C30 47 20 46 17 40 C8 41 6 31 12 24 Z" fill="{m}" stroke="{INK}" stroke-width="2.2"/>
        <circle cx="21" cy="21" r="2.6" fill="{s}" opacity="0.55"/>
        <circle cx="34" cy="19" r="3.1" fill="{s}" opacity="0.5"/>
        <circle cx="28" cy="31" r="2.8" fill="{s}" opacity="0.52"/>
        <circle cx="39" cy="32" r="2.2" fill="{s}" opacity="0.5"/>
        <circle cx="17" cy="32" r="2.1" fill="{l}" opacity="0.8"/>
        <circle cx="11" cy="11" r="4" fill="#E3F5FA" stroke="{INK_SOFT}" stroke-width="1.2"/>
        <circle cx="17" cy="7" r="2.3" fill="#FFFFFF" stroke="{INK_SOFT}" stroke-width="1.1"/>
        """
        return wrap_svg(w, h, body)

    if kind == "wateringCan":
        body = f"""
        <path d="M20 27 C8 25 7 51 22 50" fill="none" stroke="{s}" stroke-width="5"/>
        <path d="M20 27 C8 25 7 51 22 50" fill="none" stroke="{INK}" stroke-width="1.9"/>
        <path d="M22 25 C22 10 50 10 50 25" fill="none" stroke="{s}" stroke-width="4.5"/>
        <path d="M22 25 C22 10 50 10 50 25" fill="none" stroke="{INK}" stroke-width="1.8"/>
        <path d="M51 44 L74 22 L77 26 L54 52 Z" fill="{m}" stroke="{INK}" stroke-width="2.1"/>
        <ellipse cx="78" cy="22" rx="5.5" ry="8.5" transform="rotate(-42 78 22)" fill="{BRASS}" stroke="{INK}" stroke-width="1.9"/>
        <path d="M20 26 L54 26 L57 61 L17 61 Z" fill="{m}" stroke="{INK}" stroke-width="2.3"/>
        <path d="M21 26 L53 26 L50 32 L24 32 Z" fill="{l}" stroke="{INK}" stroke-width="1.8"/>
        <circle cx="37" cy="45" r="7.5" fill="{CREAM}" stroke="{INK_SOFT}" stroke-width="1.3"/>
        <circle cx="37" cy="45" r="3" fill="{BRASS}"/>
        <line x1="21" y1="56" x2="53" y2="56" stroke="{s}" stroke-width="2.8"/>
        """
        return wrap_svg(w, h, body)

    if kind == "seedPacket":
        body = f"""
        <rect x="6" y="6" width="43" height="59" rx="4" fill="{CREAM}" stroke="{INK}" stroke-width="2.2"/>
        <rect x="6" y="6" width="43" height="10" rx="3" fill="{m}" stroke="{INK}" stroke-width="2"/>
        <rect x="11" y="21" width="33" height="31" rx="4" fill="{l}" stroke="{INK_SOFT}" stroke-width="1.4"/>
        <path d="M27.5 48 L27.5 34 M27.5 43 L21 39 M27.5 41 L34 37" stroke="{LEAF_DARK}" stroke-width="2.2"/>
        <circle cx="27.5" cy="31" r="7.5" fill="{m}" stroke="{INK}" stroke-width="1.6"/>
        <circle cx="27.5" cy="31" r="3.2" fill="{BRASS}"/>
        <line x1="15" y1="58" x2="40" y2="58" stroke="{INK_SOFT}" stroke-width="2.2"/>
        """
        return wrap_svg(w, h, body)

    if kind == "handTrowel":
        body = f"""
        <path d="M19.5 11 C15 4 24 4 19.5 11" fill="none" stroke="{WOOD_DARK}" stroke-width="2"/>
        <rect x="13.5" y="10" width="12" height="28" rx="6" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.1"/>
        <line x1="17" y1="15" x2="17" y2="33" stroke="{WOOD_LIGHT}" stroke-width="2.4" opacity="0.8"/>
        <rect x="15" y="36" width="9" height="7" rx="2" fill="{BRASS}" stroke="{INK}" stroke-width="1.8"/>
        <path d="M19.5 43 L19.5 50" stroke="{INK}" stroke-width="4"/>
        <path d="M8 50 L31 50 L28 73 C27 80 23 83 19.5 83 C16 83 12 80 11 73 Z" fill="#C4D1D6" stroke="{INK}" stroke-width="2.2"/>
        <path d="M19.5 52 L19.5 78" stroke="#9AA9B0" stroke-width="2"/>
        <path d="M12 54 L14 73" stroke="#FFFFFF" stroke-width="2.2" opacity="0.75"/>
        """
        return wrap_svg(w, h, body)

    if kind == "dressHanger":
        body = f"""
        <path d="M37 15 C37 9 43 7 43 12 C43 15 37 16 37 21" fill="none" stroke="{BRASS_SHADE}" stroke-width="2.8"/>
        <path d="M13 32 L37 21 L61 32" fill="none" stroke="{WOOD_MID}" stroke-width="4.2"/>
        <path d="M13 32 L37 21 L61 32" fill="none" stroke="{INK}" stroke-width="1.8"/>
        <path d="M23 32 L51 32 L59 50 L49 52 L58 103 Q37 109 16 103 L25 52 L15 50 Z" fill="{m}" stroke="{INK}" stroke-width="2.2"/>
        <path d="M24 55 L19 100 L31 102 L32 55 Z" fill="{l}" opacity="0.38"/>
        <path d="M27 32 L37 42 L47 32 Z" fill="{CREAM}" stroke="{INK}" stroke-width="1.7"/>
        <rect x="23.5" y="51" width="27" height="5.5" rx="2.5" fill="{a_m}" stroke="{INK}" stroke-width="1.6"/>
        <circle cx="37" cy="54" r="3" fill="{BRASS}" stroke="{INK}" stroke-width="1.4"/>
        <circle cx="27" cy="72" r="2.6" fill="{CREAM}"/><circle cx="46" cy="74" r="2.6" fill="{CREAM}"/>
        <circle cx="36" cy="86" r="2.6" fill="{CREAM}"/><circle cx="25" cy="94" r="2.6" fill="{CREAM}"/><circle cx="48" cy="94" r="2.6" fill="{CREAM}"/>
        """
        return wrap_svg(w, h, body)

    if kind == "coatHanger":
        body = f"""
        <path d="M39 15 C39 9 45 7 45 12 C45 15 39 16 39 21" fill="none" stroke="{BRASS_SHADE}" stroke-width="2.8"/>
        <path d="M13 32 L39 21 L65 32" fill="none" stroke="{WOOD_MID}" stroke-width="4.2"/>
        <path d="M13 32 L39 21 L65 32" fill="none" stroke="{INK}" stroke-width="1.8"/>
        <path d="M21 31 L57 31 L69 78 L58 81 L55 57 L57 105 L21 105 L23 57 L20 81 L9 78 Z" fill="{m}" stroke="{INK}" stroke-width="2.2"/>
        <path d="M25 30 Q39 42 53 30 Q49 23 39 25 Q29 23 25 30 Z" fill="{CREAM}" stroke="{INK}" stroke-width="1.9"/>
        <line x1="39" y1="39" x2="39" y2="104" stroke="{INK}" stroke-width="1.9"/>
        <rect x="33" y="48" width="12" height="3.6" rx="1.8" fill="{WOOD_DARK}" stroke="{INK}" stroke-width="1.2"/>
        <rect x="33" y="60" width="12" height="3.6" rx="1.8" fill="{WOOD_DARK}" stroke="{INK}" stroke-width="1.2"/>
        <rect x="33" y="72" width="12" height="3.6" rx="1.8" fill="{WOOD_DARK}" stroke="{INK}" stroke-width="1.2"/>
        <rect x="25" y="81" width="11" height="12" rx="3" fill="{s}" stroke="{INK}" stroke-width="1.6"/>
        <rect x="42" y="81" width="11" height="12" rx="3" fill="{s}" stroke="{INK}" stroke-width="1.6"/>
        """
        return wrap_svg(w, h, body)

    if kind == "foldedSweater":
        body = f"""
        <rect x="6" y="22" width="70" height="19" rx="8" fill="{s}" stroke="{INK}" stroke-width="2.2"/>
        <rect x="9" y="8" width="64" height="18" rx="8" fill="{m}" stroke="{INK}" stroke-width="2.2"/>
        <path d="M29 8 Q41 17 53 8" fill="{CREAM}" stroke="{INK}" stroke-width="1.9"/>
        <path d="M18 14 L24 22 M30 14 L36 22 M46 14 L52 22 M58 14 L64 22" stroke="{l}" stroke-width="2.2" opacity="0.8"/>
        <path d="M14 29 L68 29" stroke="{l}" stroke-width="2.4" stroke-dasharray="5 4"/>
        <circle cx="58" cy="17" r="3.4" fill="{a_m}" stroke="{INK}" stroke-width="1.3"/>
        """
        return wrap_svg(w, h, body)

    if kind == "sunHat":
        body = f"""
        <ellipse cx="42" cy="35" rx="38" ry="10.5" fill="#F2D492" stroke="{INK}" stroke-width="2.2"/>
        <ellipse cx="42" cy="35" rx="30" ry="6.5" fill="none" stroke="#CFA963" stroke-width="1.5" stroke-dasharray="5 4"/>
        <path d="M19 32 C19 10 65 10 65 32 Z" fill="#F6DD9F" stroke="{INK}" stroke-width="2.2"/>
        <path d="M24 20 Q42 15 60 20" fill="none" stroke="#DFBD76" stroke-width="1.8"/>
        <path d="M19 28 Q42 34 65 28 L65 33 Q42 39 19 33 Z" fill="{m}" stroke="{INK}" stroke-width="1.9"/>
        <path d="M56 32 L68 38 L64 43 L54 35 Z" fill="{s}" stroke="{INK}" stroke-width="1.6"/>
        <circle cx="57" cy="30" r="4.5" fill="{CREAM}" stroke="{INK}" stroke-width="1.5"/>
        <circle cx="57" cy="30" r="1.9" fill="{BRASS}"/>
        """
        return wrap_svg(w, h, body)

    if kind == "rainBoots":
        def boot(ox: float) -> str:
            return f"""
            <path d="M{ox+8} 10 L{ox+24} 10 L{ox+24} 42 L{ox+33} 46 C{ox+36} 48 {ox+36} 56 {ox+31} 57 L{ox+6} 57 L{ox+6} 12 Z" fill="{m}" stroke="{INK}" stroke-width="2.2"/>
            <rect x="{ox+5}" y="53" width="29" height="7" rx="3" fill="{CREAM_SHADE}" stroke="{INK}" stroke-width="2"/>
            <rect x="{ox+6.5}" y="8" width="19" height="6" rx="2.5" fill="{s}" stroke="{INK}" stroke-width="1.9"/>
            <line x1="{ox+12}" y1="18" x2="{ox+12}" y2="44" stroke="{l}" stroke-width="3" opacity="0.8"/>
            <rect x="{ox+19}" y="20" width="7" height="4" rx="1.5" fill="{BRASS}" stroke="{INK}" stroke-width="1.3"/>
            """
        return wrap_svg(w, h, boot(3) + boot(34))

    if kind == "storyGlobe":
        body = f"""
        <circle cx="32" cy="31" r="24" fill="#DDF1F8" stroke="{INK}" stroke-width="2.2"/>
        <path d="M11 40 Q32 34 53 40 A24 24 0 0 1 11 40 Z" fill="{CREAM}"/>
        <polygon points="18,41 23,28 28,41" fill="{LEAF_MID}" stroke="{INK}" stroke-width="1.4"/>
        <polygon points="39,41 44,29 49,41" fill="{LEAF_DARK}" stroke="{INK}" stroke-width="1.4"/>
        <rect x="26" y="30" width="13" height="11" rx="1.5" fill="{CREAM}" stroke="{INK}" stroke-width="1.5"/>
        <polygon points="24,31 32.5,22 41,31" fill="{m}" stroke="{INK}" stroke-width="1.5"/>
        <rect x="30.5" y="35" width="4" height="6" rx="1" fill="{WOOD_MID}"/>
        <circle cx="21" cy="18" r="1.8" fill="#FFFFFF"/><circle cx="36" cy="16" r="1.5" fill="#FFFFFF"/><circle cx="44" cy="23" r="1.8" fill="#FFFFFF"/>
        <path d="M16 20 A18 18 0 0 1 28 11" fill="none" stroke="#FFFFFF" stroke-width="3.2" opacity="0.82"/>
        <path d="M16 52 L48 52 L53 71 C53 74 49 75 32 75 C15 75 11 74 11 71 Z" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.2"/>
        <rect x="23" y="59" width="18" height="7" rx="3" fill="{BRASS}" stroke="{INK}" stroke-width="1.5"/>
        """
        return wrap_svg(w, h, body)

    if kind == "nightLight":
        body = f"""
        <path d="M36 9 C21 10 12 22 15 36 C18 49 32 56 46 50 C34 49 27 39 28 27 C29 19 32 13 36 9 Z" fill="#FFF2A8" stroke="{INK}" stroke-width="2.2"/>
        <path d="M23 19 C20 26 20 35 24 41" fill="none" stroke="#FFFFFF" stroke-width="2.6" opacity="0.8"/>
        <line x1="41" y1="22" x2="41" y2="33" stroke="{BRASS_SHADE}" stroke-width="1.6"/>
        <polygon points="{star_poly(41, 36, 5.5, 2.5, 5)}" fill="{BRASS}" stroke="{INK}" stroke-width="1.4"/>
        <path d="M12 54 C9 47 16 42 22 46 C26 40 37 40 41 46 C48 43 54 49 50 56 C52 62 46 65 31 65 C16 65 9 62 12 54 Z" fill="{CREAM}" stroke="{INK}" stroke-width="2.2"/>
        {cute_face(31, 55, spread=6.5, scale=0.82, sleeping=True)}
        """
        return wrap_svg(w, h, body)

    if kind == "teaCaddy":
        body = f"""
        <rect x="10" y="18" width="32" height="44" rx="5" fill="{m}" stroke="{INK}" stroke-width="2.2"/>
        <rect x="8" y="13" width="36" height="8" rx="4" fill="{s}" stroke="{INK}" stroke-width="2.1"/>
        <circle cx="26" cy="9" r="4.5" fill="{BRASS}" stroke="{INK}" stroke-width="1.9"/>
        <rect x="14" y="27" width="24" height="24" rx="4" fill="{CREAM}" stroke="{BRASS}" stroke-width="1.6"/>
        <path d="M26 46 L26 34 M26 42 C21 40 20 35 24 34 M26 39 C31 37 32 33 28 32" fill="none" stroke="{LEAF_MID}" stroke-width="2.1"/>
        <line x1="14" y1="22" x2="38" y2="22" stroke="{l}" stroke-width="2.2" opacity="0.75"/>
        """
        return wrap_svg(w, h, body)

    if kind == "wallClock":
        ticks = []
        for i in range(12):
            ang = i * math.pi / 6
            r1 = 20.5 if i % 3 == 0 else 22
            x1 = 36 + math.cos(ang) * r1
            y1 = 36 + math.sin(ang) * r1
            ticks.append(f'<circle cx="{x1:.1f}" cy="{y1:.1f}" r="{2.1 if i%3==0 else 1.2}" fill="{INK if i%3==0 else INK_SOFT}"/>')
        body = f"""
        <circle cx="36" cy="36" r="31" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.3"/>
        <circle cx="36" cy="36" r="27" fill="{m}" stroke="{INK}" stroke-width="1.8"/>
        <circle cx="36" cy="36" r="23.5" fill="{CREAM}" stroke="{INK_SOFT}" stroke-width="1.4"/>
        {''.join(ticks)}
        <line x1="36" y1="36" x2="36" y2="21" stroke="{INK}" stroke-width="2.8"/>
        <line x1="36" y1="36" x2="48" y2="40" stroke="{s}" stroke-width="2.4"/>
        <circle cx="36" cy="36" r="3.4" fill="{BRASS}" stroke="{INK}" stroke-width="1.5"/>
        """
        return wrap_svg(w, h, body)

    if kind == "paintCup":
        body = f"""
        <line x1="16" y1="40" x2="11" y2="12" stroke="{WOOD_MID}" stroke-width="4.2"/>
        <line x1="16" y1="40" x2="11" y2="12" stroke="{INK}" stroke-width="1.5"/>
        <ellipse cx="10.5" cy="9" rx="3.2" ry="5" transform="rotate(-10 10.5 9)" fill="#E2857E" stroke="{INK}" stroke-width="1.4"/>
        <line x1="25" y1="40" x2="23" y2="8" stroke="{WOOD_LIGHT}" stroke-width="4.5"/>
        <line x1="25" y1="40" x2="23" y2="8" stroke="{INK}" stroke-width="1.5"/>
        <ellipse cx="22.8" cy="6" rx="3.8" ry="4.8" fill="#F4CF65" stroke="{INK}" stroke-width="1.4"/>
        <line x1="33" y1="40" x2="35" y2="11" stroke="{WOOD_MID}" stroke-width="4"/>
        <line x1="33" y1="40" x2="35" y2="11" stroke="{INK}" stroke-width="1.5"/>
        <ellipse cx="35.5" cy="8.5" rx="3.2" ry="5" transform="rotate(8 35.5 8.5)" fill="#74B3E0" stroke="{INK}" stroke-width="1.4"/>
        <line x1="40" y1="40" x2="45" y2="16" stroke="#8E9ED6" stroke-width="4.2"/>
        <line x1="40" y1="40" x2="45" y2="16" stroke="{INK}" stroke-width="1.5"/>
        <path d="M11 36 L43 36 L40 71 C40 73 35 74 27 74 C19 74 14 73 14 71 Z" fill="{CREAM}" stroke="{INK}" stroke-width="2.2"/>
        <path d="M13 50 Q27 54 41 50" fill="none" stroke="{m}" stroke-width="7"/>
        <circle cx="20" cy="62" r="2.2" fill="#E2857E"/><circle cx="30" cy="64" r="2.2" fill="#F4CF65"/><circle cx="36" cy="59" r="2" fill="#8EC7BA"/>
        <rect x="9.5" y="33" width="35" height="6" rx="3" fill="{m}" stroke="{INK}" stroke-width="2"/>
        """
        return wrap_svg(w, h, body)

    # ---- 18 Classic Tidy Items Elevated to Crisp 4x Bluey Picture-Book Art ----

    if kind == "book":
        body = f"""
        <rect x="3" y="4" width="18" height="77" rx="3.5" fill="{m}" stroke="{INK}" stroke-width="2.1"/>
        <rect x="3" y="4" width="5.5" height="77" rx="2.5" fill="{s}" opacity="0.5"/>
        <rect x="5" y="13" width="14" height="5" rx="1.5" fill="{BRASS}" stroke="{INK}" stroke-width="1.2"/>
        <rect x="5" y="64" width="14" height="5" rx="1.5" fill="{BRASS}" stroke="{INK}" stroke-width="1.2"/>
        <rect x="6.5" y="25" width="11" height="24" rx="2" fill="{CREAM}" stroke="{INK_SOFT}" stroke-width="1.1"/>
        <polygon points="{star_poly(12, 37, 3.6, 1.6, 5)}" fill="{m}"/>
        """
        return wrap_svg(w, h, body)

    if kind == "teddy":
        body = f"""
        <circle cx="19" cy="17" r="7.5" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.1"/>
        <circle cx="19" cy="17" r="3.8" fill="{WOOD_LIGHT}"/>
        <circle cx="49" cy="17" r="7.5" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.1"/>
        <circle cx="49" cy="17" r="3.8" fill="{WOOD_LIGHT}"/>
        <ellipse cx="34" cy="54" rx="18" ry="18" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.2"/>
        <ellipse cx="34" cy="56" rx="11" ry="11.5" fill="{WOOD_LIGHT}"/>
        <ellipse cx="14" cy="50" rx="6.5" ry="9" transform="rotate(26 14 50)" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.1"/>
        <ellipse cx="54" cy="50" rx="6.5" ry="9" transform="rotate(-26 54 50)" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.1"/>
        <ellipse cx="21" cy="69" rx="8.5" ry="5.5" fill="{WOOD_LIGHT}" stroke="{INK}" stroke-width="2.1"/>
        <ellipse cx="47" cy="69" rx="8.5" ry="5.5" fill="{WOOD_LIGHT}" stroke="{INK}" stroke-width="2.1"/>
        <circle cx="34" cy="29" r="15.5" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.2"/>
        <ellipse cx="34" cy="34" rx="7" ry="5.5" fill="{CREAM}"/>
        <ellipse cx="34" cy="32" rx="2.6" ry="1.8" fill="{INK}"/>
        {cute_face(34, 28, spread=6.0, scale=0.85)}
        <path d="M25 42 L34 46 L43 42 L40 48 L34 46 L28 48 Z" fill="{m}" stroke="{INK}" stroke-width="1.6"/>
        """
        return wrap_svg(w, h, body)

    if kind == "plant":
        body = f"""
        <path d="M30 49 L30 17 M30 45 L17 24 M30 45 L43 24 M30 47 L13 38 M30 47 L47 38" stroke="{LEAF_DARK}" stroke-width="2.4"/>
        <ellipse cx="30" cy="16" rx="8" ry="11" fill="{LEAF_LIGHT}" stroke="{INK}" stroke-width="1.8"/>
        <ellipse cx="16" cy="24" rx="7.5" ry="10.5" transform="rotate(-32 16 24)" fill="{LEAF_MID}" stroke="{INK}" stroke-width="1.8"/>
        <ellipse cx="44" cy="24" rx="7.5" ry="10.5" transform="rotate(32 44 24)" fill="{LEAF_MID}" stroke="{INK}" stroke-width="1.8"/>
        <ellipse cx="13" cy="39" rx="7" ry="9.5" transform="rotate(-55 13 39)" fill="{LEAF_DARK}" stroke="{INK}" stroke-width="1.8"/>
        <ellipse cx="47" cy="39" rx="7" ry="9.5" transform="rotate(55 47 39)" fill="{LEAF_DARK}" stroke="{INK}" stroke-width="1.8"/>
        <path d="M14 50 L46 50 L42 77 L18 77 Z" fill="#DA8963" stroke="{INK}" stroke-width="2.2"/>
        <rect x="11" y="45" width="38" height="8" rx="4" fill="#E39A74" stroke="{INK}" stroke-width="2.2"/>
        <line x1="16" y1="62" x2="44" y2="62" stroke="{CREAM}" stroke-width="3"/>
        """
        return wrap_svg(w, h, body)

    if kind == "crayon":
        body = f"""
        <polygon points="10,4 16,18 4,18" fill="{m}" stroke="{INK}" stroke-width="1.8"/>
        <rect x="4" y="18" width="12" height="51" rx="2.5" fill="{m}" stroke="{INK}" stroke-width="2"/>
        <rect x="4" y="28" width="12" height="28" fill="{l}" stroke="{INK}" stroke-width="1.5"/>
        <path d="M4 33 Q10 36 16 33 M4 51 Q10 48 16 51" fill="none" stroke="{s}" stroke-width="2.2"/>
        <ellipse cx="10" cy="42" rx="3.4" ry="5.5" fill="{m}"/>
        """
        return wrap_svg(w, h, body)

    if kind == "mug":
        body = f"""
        <path d="M34 15 C44 15 44 33 34 33" fill="none" stroke="{m}" stroke-width="5"/>
        <path d="M34 15 C44 15 44 33 34 33" fill="none" stroke="{INK}" stroke-width="2"/>
        <path d="M8 10 L35 10 L34 36 C34 40 29 41 21.5 41 C14 41 9 40 9 36 Z" fill="{m}" stroke="{INK}" stroke-width="2.2"/>
        <ellipse cx="21.5" cy="10.5" rx="13.5" ry="3.5" fill="{CREAM}" stroke="{INK}" stroke-width="1.9"/>
        <path d="M21.5 28 C18 25 16 22 18.5 20 C20 19 21.5 21 21.5 21 C21.5 21 23 19 24.5 20 C27 22 25 25 21.5 28 Z" fill="{CREAM}"/>
        <line x1="12" y1="16" x2="12" y2="34" stroke="{l}" stroke-width="2.4" opacity="0.78"/>
        """
        return wrap_svg(w, h, body)

    if kind == "bowl":
        body = f"""
        <path d="M6 10 L62 10 C61 24 50 29 34 29 C18 29 7 24 6 10 Z" fill="{m}" stroke="{INK}" stroke-width="2.2"/>
        <ellipse cx="34" cy="10" rx="28" ry="5" fill="{CREAM}" stroke="{INK}" stroke-width="2"/>
        <path d="M13 19 Q34 24 55 19" fill="none" stroke="{l}" stroke-width="3.2"/>
        <rect x="24" y="27" width="20" height="3.5" rx="1.5" fill="{s}" stroke="{INK}" stroke-width="1.6"/>
        """
        return wrap_svg(w, h, body)

    if kind == "plate":
        body = f"""
        <ellipse cx="41" cy="11" rx="37" ry="5.5" fill="{m}" stroke="{INK}" stroke-width="2.1"/>
        <ellipse cx="41" cy="9.5" rx="35" ry="4.5" fill="{CREAM}" stroke="{INK}" stroke-width="1.8"/>
        <ellipse cx="41" cy="9.5" rx="24" ry="2.6" fill="none" stroke="{m}" stroke-width="1.8"/>
        """
        return wrap_svg(w, h, body)

    if kind == "shoe":
        body = f"""
        <path d="M10 12 L28 12 L34 21 L54 22 C61 23 63 29 61 33 L8 33 Z" fill="{m}" stroke="{INK}" stroke-width="2.2"/>
        <rect x="7" y="30" width="55" height="6" rx="3" fill="{CREAM}" stroke="{INK}" stroke-width="2"/>
        <path d="M51 22 C58 22 62 27 61 30 L50 30 Z" fill="{CREAM}" stroke="{INK}" stroke-width="1.7"/>
        <line x1="29" y1="16" x2="36" y2="16" stroke="{CREAM}" stroke-width="2.2"/>
        <line x1="32" y1="20" x2="39" y2="20" stroke="{CREAM}" stroke-width="2.2"/>
        <circle cx="20" cy="23" r="3" fill="{l}"/>
        """
        return wrap_svg(w, h, body)

    if kind == "hat":
        body = f"""
        <circle cx="36" cy="8" r="5.5" fill="{CREAM}" stroke="{INK}" stroke-width="2"/>
        <path d="M12 32 C12 12 60 12 60 32 Z" fill="{m}" stroke="{INK}" stroke-width="2.2"/>
        <path d="M23 15 L21 31 M36 13 L36 31 M49 15 L51 31" stroke="{s}" stroke-width="2"/>
        <rect x="8" y="30" width="56" height="11" rx="5.5" fill="{l}" stroke="{INK}" stroke-width="2.2"/>
        <path d="M18 32 L18 39 M28 32 L28 39 M38 32 L38 39 M48 32 L48 39 M56 32 L56 39" stroke="{m}" stroke-width="1.8"/>
        """
        return wrap_svg(w, h, body)

    if kind == "ball":
        body = f"""
        <circle cx="27" cy="27" r="23" fill="{m}" stroke="{INK}" stroke-width="2.2"/>
        <path d="M27 4 C16 14 16 40 27 50 C38 40 38 14 27 4 Z" fill="{CREAM}" stroke="{INK}" stroke-width="1.9"/>
        <path d="M4 27 Q27 20 50 27" fill="none" stroke="{a_m}" stroke-width="4.5"/>
        <circle cx="27" cy="27" r="5" fill="{BRASS}" stroke="{INK}" stroke-width="1.7"/>
        <path d="M14 14 A17 17 0 0 1 22 9" fill="none" stroke="#FFFFFF" stroke-width="2.8" opacity="0.8"/>
        """
        return wrap_svg(w, h, body)

    if kind == "car":
        body = f"""
        <path d="M15 21 L23 8 L49 8 L58 21 Z" fill="{l}" stroke="{INK}" stroke-width="2.1"/>
        <rect x="24" y="11" width="10" height="9" rx="2" fill="#DCEEFB" stroke="{INK}" stroke-width="1.4"/>
        <rect x="38" y="11" width="11" height="9" rx="2" fill="#DCEEFB" stroke="{INK}" stroke-width="1.4"/>
        <rect x="5" y="19" width="62" height="15" rx="7" fill="{m}" stroke="{INK}" stroke-width="2.2"/>
        <line x1="9" y1="26" x2="63" y2="26" stroke="{CREAM}" stroke-width="2.5"/>
        <circle cx="19" cy="34" r="6.5" fill="{INK_SOFT}" stroke="{INK}" stroke-width="2"/>
        <circle cx="19" cy="34" r="2.8" fill="{CREAM}"/>
        <circle cx="53" cy="34" r="6.5" fill="{INK_SOFT}" stroke="{INK}" stroke-width="2"/>
        <circle cx="53" cy="34" r="2.8" fill="{CREAM}"/>
        <circle cx="63" cy="23" r="2.4" fill="#FFF1A8" stroke="{INK}" stroke-width="1.2"/>
        """
        return wrap_svg(w, h, body)

    if kind == "star":
        body = f"""
        <polygon points="{star_poly(29, 30, 24, 11.5, 5)}" fill="{m}" stroke="{INK}" stroke-width="2.3"/>
        <polygon points="{star_poly(29, 30, 17, 8, 5)}" fill="{l}" opacity="0.55"/>
        {cute_face(29, 30, spread=5.0, scale=0.78)}
        """
        return wrap_svg(w, h, body)

    if kind == "lunchbox":
        body = f"""
        <path d="M29 14 C29 5 51 5 51 14" fill="none" stroke="{BRASS}" stroke-width="4"/>
        <path d="M29 14 C29 5 51 5 51 14" fill="none" stroke="{INK}" stroke-width="1.8"/>
        <rect x="6" y="13" width="68" height="39" rx="9" fill="{m}" stroke="{INK}" stroke-width="2.3"/>
        <rect x="6" y="13" width="68" height="13" rx="7" fill="{l}" stroke="{INK}" stroke-width="2.1"/>
        <rect x="34" y="22" width="12" height="9" rx="3" fill="{BRASS}" stroke="{INK}" stroke-width="1.7"/>
        <circle cx="20" cy="39" r="3.5" fill="{CREAM}"/><circle cx="60" cy="39" r="3.5" fill="{CREAM}"/>
        <polygon points="{star_poly(40, 40, 5.5, 2.5, 5)}" fill="{CREAM}"/>
        """
        return wrap_svg(w, h, body)

    if kind == "jar":
        body = f"""
        <rect x="11" y="7" width="22" height="7" rx="3" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2"/>
        <rect x="7" y="14" width="30" height="41" rx="8" fill="#E6F4F5" stroke="{INK}" stroke-width="2.2"/>
        <rect x="10" y="25" width="24" height="26" rx="5" fill="{m}" opacity="0.72"/>
        <rect x="12" y="29" width="20" height="14" rx="3" fill="{CREAM}" stroke="{INK_SOFT}" stroke-width="1.3"/>
        <line x1="16" y1="34" x2="28" y2="34" stroke="{s}" stroke-width="2"/>
        <line x1="16" y1="39" x2="26" y2="39" stroke="{INK_SOFT}" stroke-width="1.6"/>
        <line x1="12" y1="19" x2="12" y2="48" stroke="#FFFFFF" stroke-width="2.4" opacity="0.75"/>
        """
        return wrap_svg(w, h, body)

    if kind == "jam":
        body = f"""
        <path d="M9 13 Q22 7 35 13 L38 20 Q22 23 6 20 Z" fill="{l}" stroke="{INK}" stroke-width="1.9"/>
        <path d="M9 18 L35 18" stroke="{m}" stroke-width="2.6"/>
        <rect x="8" y="19" width="28" height="28" rx="7" fill="{m}" stroke="{INK}" stroke-width="2.2"/>
        <rect x="13" y="26" width="18" height="14" rx="3" fill="{CREAM}" stroke="{INK_SOFT}" stroke-width="1.3"/>
        <circle cx="22" cy="33" r="4" fill="{s}"/>
        <path d="M22 29 L24 26" stroke="{LEAF_MID}" stroke-width="1.6"/>
        """
        return wrap_svg(w, h, body)

    if kind == "frame":
        body = f"""
        <rect x="5" y="5" width="54" height="68" rx="6" fill="{WOOD_MID}" stroke="{INK}" stroke-width="2.3"/>
        <rect x="10" y="10" width="44" height="58" rx="3.5" fill="{CREAM}" stroke="{INK_SOFT}" stroke-width="1.4"/>
        <rect x="15" y="15" width="34" height="48" rx="2" fill="{l}" stroke="{INK_SOFT}" stroke-width="1.2"/>
        <circle cx="32" cy="33" r="10" fill="{m}" stroke="{INK}" stroke-width="1.6"/>
        <circle cx="32" cy="33" r="4" fill="#F8DB7B"/>
        <path d="M32 43 L32 57 M32 51 L24 47 M32 49 L40 46" stroke="{LEAF_MID}" stroke-width="2.2"/>
        """
        return wrap_svg(w, h, body)

    if kind == "block":
        body = f"""
        <rect x="4" y="4" width="38" height="38" rx="7" fill="{m}" stroke="{INK}" stroke-width="2.3"/>
        <rect x="9" y="9" width="28" height="28" rx="4" fill="{CREAM}" stroke="{INK_SOFT}" stroke-width="1.5"/>
        <polygon points="{star_poly(23, 23, 9.5, 4.4, 5)}" fill="{m}" stroke="{INK}" stroke-width="1.5"/>
        <line x1="9" y1="7" x2="35" y2="7" stroke="{l}" stroke-width="2.2" opacity="0.8"/>
        """
        return wrap_svg(w, h, body)

    if kind == "duck":
        body = f"""
        <path d="M11 28 C11 19 20 18 29 22 C39 22 44 19 46 24 C47 34 41 42 26 42 C14 42 10 36 11 28 Z" fill="#F6D562" stroke="{INK}" stroke-width="2.2"/>
        <path d="M22 30 C27 27 34 29 36 34 C31 37 24 36 22 30 Z" fill="#E8BE42" stroke="{INK}" stroke-width="1.6"/>
        <circle cx="19" cy="17" r="11" fill="#F6D562" stroke="{INK}" stroke-width="2.2"/>
        <path d="M10 18 L3 20 L10 23 Z" fill="#F09451" stroke="{INK}" stroke-width="1.8"/>
        <circle cx="16.5" cy="15.5" r="2" fill="{INK}"/>
        <circle cx="16" cy="14.9" r="0.7" fill="#FFFFFF"/>
        <ellipse cx="21" cy="19.5" rx="2.8" ry="1.6" fill="{BLUSH}" opacity="0.75"/>
        """
        return wrap_svg(w, h, body)

    raise ValueError(f"Unknown UnpackingItemKind: {kind}")
