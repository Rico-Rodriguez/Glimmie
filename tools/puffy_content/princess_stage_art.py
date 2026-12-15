"""Build rich Bluey picture-book stage & dressing assets for Sun Court and Moon Court."""
from art import at, box, dot, flower, heart, line, oval, shape, star
from mannequin import court_interior, mannequin, unicorn


def garden(moon):
    """Lush full-bleed Royal Castle Courtyard & Rose Garden (Sun Day / Moon Twilight)."""
    if moon:
        sky_top, sky_mid, sky_bot = "242B62", "49438B", "9E6CA8"
        hill_far, hill_mid, grass_top, grass_bot = "3E567E", "336E7A", "3A8B7A", "2B6F68"
        castle_wall, castle_shade, roof, roof_hi, trim = "E2D8F2", "B7A8D4", "6E46A6", "966AD1", "FBD77C"
        stone_hi, stone_mid, stone_line = "DDD5EB", "B6ABD0", "8E82AD"
        carpet, carpet_hi, flower1, flower2, bush_dark, bush_hi = "7E3C9E", "B463D4", "FF85C2", "FFE082", "295F68", "449B8B"
        water, water_hi = "4EC9E6", "B8F6FF"
    else:
        sky_top, sky_mid, sky_bot = "4DB5EC", "8EDBF9", "FFF1C2"
        hill_far, hill_mid, grass_top, grass_bot = "65BE8B", "4CA873", "74C965", "4E9E59"
        castle_wall, castle_shade, roof, roof_hi, trim = "FFF3E2", "E7C8B5", "E14D8E", "FF7EB6", "FFC94D"
        stone_hi, stone_mid, stone_line = "FCE6C7", "E4BA94", "C29273"
        carpet, carpet_hi, flower1, flower2, bush_dark, bush_hi = "D93B7D", "FF6DA8", "FF5C93", "FFD44D", "2F885A", "56B86D"
        water, water_hi = "49C6E5", "CCF7FF"

    defs = f"""
    <defs>
      <linearGradient id="sky" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0%" stop-color="#{sky_top}"/>
        <stop offset="56%" stop-color="#{sky_mid}"/>
        <stop offset="100%" stop-color="#{sky_bot}"/>
      </linearGradient>
      <radialGradient id="glow" cx="76%" cy="20%" r="32%">
        <stop offset="0%" stop-color="#FFF9D6" stop-opacity="0.88"/>
        <stop offset="50%" stop-color="#FFE699" stop-opacity="0.28"/>
        <stop offset="100%" stop-color="#FFE699" stop-opacity="0"/>
      </radialGradient>
      <linearGradient id="lawn" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0%" stop-color="#{grass_top}"/>
        <stop offset="100%" stop-color="#{grass_bot}"/>
      </linearGradient>
      <linearGradient id="terrace" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0%" stop-color="#{stone_hi}"/>
        <stop offset="100%" stop-color="#{stone_mid}"/>
      </linearGradient>
    </defs>
    """
    d = defs
    d += '<rect x="0" y="0" width="1200" height="900" fill="url(#sky)"/>'
    d += '<rect x="0" y="0" width="1200" height="600" fill="url(#glow)"/>'

    # Sun or Crescent Moon + fluffy storybook clouds / twilight stars
    if moon:
        d += shape("M934 88 A68 68 0 1 0 980 198 A54 54 0 1 1 934 88 Z", "FFF0A6")
        for x, y, r in [(112, 74, 15), (242, 132, 10), (398, 66, 13), (528, 146, 9),
                        (748, 86, 14), (824, 210, 9), (1084, 96, 16), (1142, 216, 11)]:
            d += star(x, y, r, "FFF3B8", 4, .34)
        for x, y, s in [(170, 175, 1.0), (1055, 198, .9)]:
            d += at(oval(0, 0, 88, 22, "7666B0") + oval(-34, -12, 42, 24, "8A78C4") + oval(18, -16, 52, 28, "8A78C4"), x, y, s)
    else:
        # Warm golden sunbeams
        for pts in ["910,145 480,580 570,580", "910,145 700,580 795,580", "910,145 1010,580 1120,580"]:
            d += f'<polygon points="{pts}" fill="#FFF9D2" opacity="0.16"/>'
        d += dot(915, 146, 66, "FFE26A") + dot(915, 146, 50, "FFF4A8")
        for x, y, s in [(165, 118, 1.15), (415, 86, .88), (1075, 148, 1.0)]:
            d += at(
                oval(0, 4, 86, 20, "E8F4FA")
                + oval(0, 0, 82, 19, "FFFFFF")
                + oval(-34, -12, 36, 24, "FFFFFF")
                + oval(8, -18, 44, 30, "FFFFFF")
                + oval(44, -8, 28, 20, "FFFFFF"),
                x, y, s,
            )

    # Distant lush rolling storybook hills
    d += shape("M0 445 Q175 295 360 390 Q580 280 810 385 Q1010 295 1200 375 V900 H0 Z", hill_far)
    d += shape("M0 492 Q210 395 430 455 Q650 370 890 445 Q1060 390 1200 440 V900 H0 Z", hill_mid)

    # Grand Storybook Fairy-Tale Castle centered on the hill!
    def spire(x, y, w, h, tall=False):
        s = ""
        # Tower shadow + body
        s += box(x - w / 2 - 4, y, w + 8, h, castle_shade, 8)
        s += box(x - w / 2, y, w, h, castle_wall, 6)
        # Stone courses
        for yy in range(int(y + 34), int(y + h - 18), 32):
            s += line(f"M{x - w / 2 + 8} {yy} H{x + w / 2 - 8}", castle_shade, 3)
        # Gold balcony collar
        s += box(x - w / 2 - 8, y - 6, w + 16, 15, trim, 6)
        # Conical fairy-tale roof with highlight facet
        rh = 115 if tall else 86
        s += shape(f"M{x - w / 2 - 14} {y - 2} L{x} {y - rh} L{x + w / 2 + 14} {y - 2} Z", roof)
        s += shape(f"M{x - w / 2 - 2} {y - 2} L{x} {y - rh + 8} L{x + 8} {y - 2} Z", roof_hi)
        # Gold finial + fluttering pennant
        s += line(f"M{x} {y - rh} v-36", trim, 5)
        s += shape(f"M{x + 2} {y - rh - 34} Q{x + 26} {y - rh - 44} {x + 52} {y - rh - 28} Q{x + 26} {y - rh - 18} {x + 2} {y - rh - 16} Z",
                   "FF5E97" if not moon else "F8D26A")
        s += dot(x, y - rh - 36, 5, trim)
        # Glowing arched windows
        for wy in (y + 34, y + 98) if h > 160 else (y + 36,):
            s += shape(f"M{x - 13} {wy + 34} V{wy + 12} A13 13 0 0 1 {x + 13} {wy + 12} V{wy + 34} Z", trim)
            s += shape(f"M{x - 9} {wy + 31} V{wy + 13} A9 9 0 0 1 {x + 9} {wy + 13} V{wy + 31} Z",
                       "FFE99B" if moon else "8BD9F7")
            s += line(f"M{x} {wy + 5} v25 M{x - 9} {wy + 18} h18", trim, 2.5)
        return s

    # Castle curtain walls + 5 fairy-tale spires
    d += box(350, 345, 500, 175, castle_shade, 10)
    d += box(362, 353, 476, 165, castle_wall, 8)
    for bx in range(365, 835, 34):
        d += box(bx, 333, 20, 22, castle_wall, 4)
    d += spire(355, 290, 74, 225)
    d += spire(845, 290, 74, 225)
    d += spire(472, 232, 84, 282)
    d += spire(728, 232, 84, 282)
    d += spire(600, 172, 106, 340, tall=True)
    # Grand arched castle portal with rose garland
    d += shape("M538 518 V418 A62 62 0 0 1 662 418 V518 Z", trim)
    d += shape("M548 518 V422 A52 52 0 0 1 652 422 V518 Z", "5E3B6B" if moon else "9E4A6D")
    d += line("M600 370 V518", trim, 4)
    for gx, gy in [(550, 396), (576, 374), (600, 366), (624, 374), (650, 396)]:
        d += dot(gx, gy, 12, bush_hi) + flower(gx, gy - 2, 10, flower1, flower2)

    # Storybook cypress & pink blossom trees framing the castle
    for tx, ty, sc in [(112, 368, 1.15), (225, 392, .95), (968, 386, .95), (1088, 360, 1.18)]:
        d += box(tx - 10 * sc, ty + 45 * sc, 20 * sc, 92 * sc, "855342", 8)
        d += oval(tx, ty + 20 * sc, 64 * sc, 54 * sc, bush_dark)
        d += oval(tx - 24 * sc, ty - 4 * sc, 46 * sc, 40 * sc, bush_hi)
        d += oval(tx + 24 * sc, ty + 4 * sc, 46 * sc, 38 * sc, bush_hi)
        for fx, fy in [(-24, -10), (14, -18), (30, 8), (-8, 18), (4, 0)]:
            d += flower(tx + fx * sc, ty + fy * sc, 13 * sc, flower1, flower2)

    # Lush foreground meadow
    d += '<path d="M0 515 Q190 480 390 508 Q600 472 820 506 Q1020 478 1200 508 V900 H0 Z" fill="url(#lawn)"/>'

    # Broad sunlit stone royal terrace & grand carpet apron (wide open for 2-4 princesses!)
    d += shape("M335 524 Q600 492 865 524 L1115 900 H85 Z", stone_line)
    d += '<path d="M352 526 Q600 498 848 526 L1085 900 H115 Z" fill="url(#terrace)"/>'
    # Cobblestone curved arcs
    for y, lx, rx in [(564, 326, 874), (618, 286, 914), (682, 240, 960), (758, 186, 1014), (842, 132, 1068)]:
        d += line(f"M{lx} {y} Q600 {y + 18} {rx} {y}", stone_line, 4)
    # Royal red/violet runner leading from castle portal into the courtyard
    d += shape("M508 518 H692 L826 900 H374 Z", trim)
    d += shape("M522 520 H678 L804 900 H396 Z", carpet)
    d += line("M542 525 L430 896 M658 525 L770 896", trim, 5)
    for ry in (588, 666, 756, 846):
        d += star(600, ry, 16, trim, 4, .42)

    # Left wing: Sparkling Tiered Royal Stone Fountain
    d += oval(170, 666, 128, 34, bush_dark)
    d += oval(170, 650, 122, 34, stone_line) + oval(170, 642, 114, 29, stone_hi)
    d += oval(170, 642, 98, 21, water) + oval(162, 639, 64, 11, water_hi)
    d += box(154, 548, 32, 94, stone_line, 10) + box(158, 548, 24, 90, stone_hi, 8)
    d += oval(170, 560, 56, 17, stone_line) + oval(170, 554, 52, 14, stone_hi) + oval(170, 554, 42, 9, water)
    # Splashing water arcs
    d += line("M170 508 Q138 514 134 550 M170 508 Q202 514 206 550 M130 562 Q105 588 106 636 M210 562 Q235 588 234 636",
              water_hi, 5)
    d += dot(170, 504, 11, water_hi) + star(148, 522, 9, "FFFFFF", 4, .35) + star(196, 594, 8, "FFFFFF", 4, .35)

    # Right wing: Ornate Flowering Rose Pergola & Storybook Unicorn Companion!
    d += box(948, 468, 18, 174, stone_line, 6) + box(1094, 468, 18, 174, stone_line, 6)
    d += box(952, 468, 12, 170, stone_hi, 4) + box(1098, 468, 12, 170, stone_hi, 4)
    d += shape("M932 478 Q1030 412 1128 478 L1116 496 Q1030 442 944 496 Z", trim)
    # Trailing climbing roses on the arch
    for rx, ry in [(948, 520), (958, 476), (990, 448), (1030, 438), (1070, 448), (1102, 476), (1110, 522)]:
        d += dot(rx, ry, 20, bush_hi) + flower(rx - 4, ry - 2, 13, flower1, flower2) + flower(rx + 10, ry + 8, 9, "FFF3C4", trim)
    # Royal garden bench + charming storybook unicorn standing happily by the rose pergola!
    d += oval(1030, 650, 74, 14, bush_dark)
    d += box(966, 608, 128, 16, stone_hi, 6) + box(976, 622, 16, 26, stone_line, 4) + box(1068, 622, 16, 26, stone_line, 4)
    d += at(unicorn(moon), 908, 488, 2.02, -1 if moon else 0)

    # Golden Fairy-Lantern Posts flanking the courtyard with warm translucent halo
    for lx in (348, 852):
        d += box(lx - 8, 438, 16, 136, stone_line, 6)
        if moon:
            d += f'<circle cx="{lx}" cy="431" r="46" fill="#FFF4A6" opacity="0.24"/>'
            d += f'<circle cx="{lx}" cy="431" r="28" fill="#FFF7C2" opacity="0.40"/>'
        d += box(lx - 18, 412, 36, 40, trim, 10)
        d += box(lx - 11, 418, 22, 26, "FFF7B2", 6)
        d += shape(f"M{lx - 22} 414 L{lx} 392 L{lx + 22} 414 Z", roof)
        d += dot(lx, 390, 6, trim)

    # Foreground lush flowering rose hedges framing left & right edges
    for hx, hy, rx, ry in [(58, 765, 118, 68), (146, 845, 124, 62), (1142, 765, 118, 68), (1054, 845, 124, 62)]:
        d += oval(hx, hy, rx, ry, bush_dark)
        d += oval(hx - 10, hy - 14, rx * .88, ry * .76, bush_hi)
        for dx, dy, fc in [(-46, -16, flower1), (0, -28, flower2), (44, -10, flower1), (-18, 12, "FFFFFF"), (26, 18, flower2)]:
            d += flower(hx + dx, hy + dy, 16, fc, trim)

    # Cute fluttering storybook butterflies + twilight fireflies near the roses
    for bx, by, bc in [(286, 514, "FF7EB6"), (912, 510, "FFD44D")]:
        d += oval(bx - 9, by - 4, 11, 9, bc, -24) + oval(bx + 9, by - 4, 11, 9, bc, 24)
        d += oval(bx - 7, by + 6, 8, 6, "FFF3B8", 18) + oval(bx + 7, by + 6, 8, 6, "FFF3B8", -18)
        d += box(bx - 2, by - 8, 4, 17, "4E3354", 2)
    if moon:
        for fx, fy in [(230, 560), (288, 622), (885, 588), (976, 540)]:
            d += f'<circle cx="{fx}" cy="{fy}" r="11" fill="#FFF39E" opacity="0.32"/>' + dot(fx, fy, 3.5, "FFFCE0")

    return d


def build_stage_assets(out, render):
    from PIL import Image
    for name, moon in (("sun-court", False), ("moon-court", True)):
        folder = out / "stages" / name
        folder.mkdir(parents=True, exist_ok=True)
        for asset, vector, mode in (
            ("base", mannequin(moon, shadow=False), "RGBA"),
            ("dressing", court_interior(moon) + at(unicorn(moon), 795, 464, 3.06, -2 if moon else 0), "RGB"),
            ("stage", garden(moon), "RGB"),
        ):
            image = render(vector, 1200, 900, 2)
            image.convert(mode).resize((1800, 1350), Image.Resampling.LANCZOS).save(folder / (asset + ".png"))


if __name__ == "__main__":
    from build import OUT, render
    build_stage_assets(OUT, render)
