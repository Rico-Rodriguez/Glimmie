"""Rich Rico-IRL-bar Enchanted Forest & Royal Beauty Salon boards and 20+ glossy stickers."""
from art import at, box, dot, face, flower, heart, line, oval, shape, star
from math import sin
import random
from vinyl import apply_puffy_vinyl


def forest():
    """Lush sunlit Enchanted Woodland Glade inspired by Rico IRL Ref Photo 2."""
    r = random.Random(71)
    defs = """
    <defs>
      <linearGradient id="fsky" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0%" stop-color="#FFF5B5"/>
        <stop offset="48%" stop-color="#BCE88F"/>
        <stop offset="100%" stop-color="#58A866"/>
      </linearGradient>
      <radialGradient id="fglade" cx="52%" cy="22%" r="55%">
        <stop offset="0%" stop-color="#FFFCE0" stop-opacity="0.92"/>
        <stop offset="45%" stop-color="#E7F6A4" stop-opacity="0.38"/>
        <stop offset="100%" stop-color="#6CB366" stop-opacity="0"/>
      </radialGradient>
      <linearGradient id="fmeadow" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0%" stop-color="#64B859"/>
        <stop offset="55%" stop-color="#4A9B4C"/>
        <stop offset="100%" stop-color="#337E44"/>
      </linearGradient>
      <linearGradient id="fbrook" x1="0" y1="0" x2="1" y2="1">
        <stop offset="0%" stop-color="#45C5D6"/>
        <stop offset="55%" stop-color="#2AA2BE"/>
        <stop offset="100%" stop-color="#2285A6"/>
      </linearGradient>
      <linearGradient id="fpath" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0%" stop-color="#F6DC9D"/>
        <stop offset="100%" stop-color="#DCAC70"/>
      </linearGradient>
    </defs>
    """
    d = defs
    d += '<rect x="0" y="0" width="1200" height="900" fill="url(#fsky)"/>'
    d += '<rect x="0" y="0" width="1200" height="640" fill="url(#fglade)"/>'

    # Layered sunlit misty woodland ridges
    d += shape("M0 475 Q170 295 360 405 Q585 245 815 390 Q1035 250 1200 365 V900 H0 Z", "6FB06E")
    d += shape("M0 510 Q180 385 370 465 Q610 325 795 450 Q1010 345 1200 445 V900 H0 Z", "4E975A")

    def mid_tree(x, y, w, h, branch, trunk_c, leaf_dark, leaf_hi):
        a = "".join(oval(x + k * w * .44, y + abs(k) * h * .05, w * .82, h * .24, leaf_dark) for k in range(-2, 3))
        a += oval(x - w * .22, y - h * .07, w * .80, h * .18, leaf_hi)
        a += shape(f"M{x - w * .18} {y} Q{x - w * .06} {y + h * .52} {x - w * .44} {y + h} Q{x} {y + h * .93} {x + w * .34} {y + h} Q{x + w * .08} {y + h * .50} {x + w * .19} {y} Z", trunk_c)
        a += line(f"M{x} {y + h * .60} Q{x + branch * .55} {y + h * .37} {x + branch} {y + h * .22}", trunk_c, w * .18)
        a += line(f"M{x - w * .05} {y + h * .22} Q{x + w * .02} {y + h * .55} {x - w * .12} {y + h * .85}", "A78058", w * .04)
        return a

    # Rich distant & midground storybook oak groves
    for x in (68, 168, 265, 362, 462, 745, 845, 945, 1045, 1142):
        y = r.randint(98, 225)
        d += mid_tree(x, y, 48 + r.randint(0, 22), 490 - y, r.choice((-34, 34)), "6E5643", "418852", "74BF64")

    # Warm diagonal golden sunbeams slanting into the enchanted clearing!
    for pts, op in [
        ("520,0 645,0 385,720 210,720", "0.20"),
        ("665,0 785,0 595,740 435,740", "0.18"),
        ("805,0 895,0 790,680 680,680", "0.14"),
    ]:
        d += f'<polygon points="{pts}" fill="#FFFBE0" opacity="{op}"/>'

    # Lush emerald meadow floor
    d += '<path d="M0 538 Q190 482 390 518 Q610 462 840 508 Q1035 458 1200 502 V900 H0 Z" fill="url(#fmeadow)"/>'
    d += shape("M0 618 Q210 562 435 595 Q665 545 890 582 Q1065 538 1200 572 V900 H0 Z", "59AB52")

    # Sparkling turquoise woodland brook with mossy rocks & stepping stones
    d += shape("M818 486 Q896 518 815 556 C672 632 868 666 1002 688 Q1112 720 924 900 H1200 V720 Q1200 632 1034 614 C862 595 848 568 912 536 Q962 502 895 468 Z", "226C7D")
    d += '<path d="M838 484 Q910 512 830 558 C705 626 870 650 1008 674 Q1145 724 960 900 H1200 V746 Q1205 654 1026 634 C856 604 820 570 894 532 Q942 502 878 472 Z" fill="url(#fbrook)"/>'
    for rx, ry, rw in [(864, 526, 28), (792, 594, 34), (915, 650, 42), (1054, 718, 36), (1022, 814, 48)]:
        d += line(f"M{rx - rw / 2} {ry} Q{rx} {ry - 6} {rx + rw / 2} {ry}", "C7FAFF", 4)
    for sx, sy, sa, sb in [(834, 568, 28, 9), (866, 588, 31, 10), (910, 606, 35, 11), (958, 622, 30, 10)]:
        d += oval(sx, sy + 5, sa, sb, "236773") + oval(sx, sy, sa, sb, "C9D1B4") + oval(sx - 5, sy - 2, sa * .55, sb * .45, "E5ECCF")

    # Warm sunlit mossy glade path (wide clear foreground for big puffy princesses!)
    d += '<path d="M555 488 Q585 530 562 580 C538 632 454 636 458 708 C462 768 548 825 622 900 H348 C270 828 228 756 298 678 C348 620 486 588 504 548 Q516 518 520 488 Z" fill="url(#fpath)"/>'
    for px, py, pw in [(420, 718, 34), (476, 764, 28), (392, 804, 38), (496, 848, 30)]:
        d += oval(px, py, pw, 9, "C99A5E") + oval(px - 2, py - 3, pw * .86, 5.5, "F4DBA1")

    # Massive ancient gnarled framing storybook oak trees on left & right (Rico IRL Photo 2!)
    def ancient_oak(x, flip=False):
        s = ""
        # Massive trunk with flaring gnarled roots
        s += shape("M-95 -40 L105 -40 Q76 190 92 430 Q125 565 210 665 Q128 655 58 618 Q2 652 -78 668 L-95 668 Z", "6B412C")
        s += shape("M-75 -40 L76 -40 Q52 190 66 430 Q95 548 168 638 Q105 626 42 590 Q-5 620 -65 634 L-75 634 Z", "935A3B")
        # Warm bark highlights & knot hole
        s += line("M-26 30 Q-4 195 -24 375 Q-36 485 -14 585 M22 25 Q46 185 28 360 Q48 485 112 588 M-2 230 Q18 320 6 445", "BC7E52", 9)
        s += oval(16, 330, 22, 34, "543120") + oval(13, 326, 13, 21, "7B4A31")
        # Thick gnarled boughs sweeping across top canopy
        s += shape("M54 90 Q190 48 310 112 L292 146 Q184 102 58 148 Z", "7D4C32")
        # Lush layered storybook foliage clusters (deep emerald -> bright leaf -> sunlit lime)
        for cx, cy, rx, ry, col in [
            (-10, 42, 165, 118, "24683E"), (155, 22, 175, 108, "2B7944"), (320, -10, 155, 92, "328848"),
            (55, 10, 140, 88, "429D4D"), (225, -8, 135, 76, "56B554"), (125, -24, 110, 58, "81CF61"),
        ]:
            s += oval(cx, cy, rx, ry, col)
        return at(s, x, 0, 1, flip=flip)

    d += ancient_oak(58, flip=False)
    d += ancient_oak(1142, flip=True)

    # Cozy mossy fairy tree-hollow door on the left bank
    d += oval(194, 634, 104, 46, "3D8346")
    d += shape("M114 636 Q124 550 184 544 Q242 540 274 638 Z", "8F593D")
    d += shape("M152 636 Q152 578 186 576 Q220 580 224 636 Z", "FFE588")
    d += line("M188 578 V636 M156 608 H220", "9C623D", 4)
    d += dot(208, 616, 4.5, "6D3E29")
    d += shape("M108 606 Q126 544 178 532 Q238 524 278 614 Q244 596 220 590 Q186 554 162 588 Q134 584 108 606 Z", "56AE52")

    # Charming curved timber footbridge across the turquoise brook
    d += shape("M812 666 Q918 650 1058 574 L1094 614 Q944 690 828 708 Z", "1F5D6B")
    d += shape("M810 656 Q935 638 1060 570 L1088 604 Q935 686 826 696 Z", "8B5439")
    d += shape("M814 648 Q931 630 1060 564 L1084 594 Q939 670 824 684 Z", "CE8D55")
    for j in range(11):
        t = j / 10
        x = 826 + 226 * t
        y = 650 - 80 * t * t
        d += line(f"M{x} {y} l16 28", "8B5439", 3.5)
    for x, y in [(822, 648), (888, 634), (978, 602), (1058, 566)]:
        d += box(x - 6, y - 36, 12, 42, "7D4932", 4) + dot(x, y - 36, 7, "E5A866")
    d += line("M822 615 Q855 624 888 600 Q935 602 978 568 Q1020 562 1058 532", "E5A866", 6)

    # Lush blooming rose bush (like Rico IRL Photo 2's iconic pink rose bush on the right!)
    d += oval(1038, 512, 118, 72, "2B7B43") + oval(1022, 496, 98, 58, "429B4E") + oval(1048, 484, 72, 42, "62BE59")
    for fx, fy, fr, fc in [
        (968, 498, 17, "FF6CA3"), (1008, 470, 20, "FF8BB9"), (1054, 464, 18, "FF5C96"),
        (1096, 484, 17, "FFB0CE"), (992, 522, 16, "FF5C96"), (1042, 514, 19, "FF8BB9"),
        (1088, 522, 15, "FF6CA3"), (1026, 490, 14, "FFF0B8"),
    ]:
        d += flower(fx, fy, fr, fc, "FFD754")

    # Cheerful bluebird & red cardinal perched/fluttering in the canopy (echoing Rico IRL Photo 2!)
    # Bluebird
    d += at(oval(0, 0, 22, 15, "3A9CE8") + dot(18, -8, 12, "3A9CE8") + shape("M-18 -2 L-38 -14 L-30 6 Z", "287AC2")
            + shape("M-6 -6 Q8 -34 22 -14 Q8 -4 -6 -6 Z", "6BC2FF")
            + shape("M28 -10 L38 -6 L28 -2 Z", "FFC43D") + dot(22, -10, 3, "2E2A42"), 452, 134, 1.05)
    # Redbird
    d += at(oval(0, 0, 21, 14, "EE4C66") + dot(-16, -8, 11, "EE4C66") + shape("M18 -2 L36 -14 L28 6 Z", "C6324E")
            + shape("M4 -6 Q-10 -32 -22 -12 Q-6 -2 4 -6 Z", "FF7E94")
            + shape("M-26 -10 L-36 -6 L-26 -2 Z", "FFD04D") + dot(-20, -10, 3, "2E2A42"), 726, 158, 1.0)

    # Adorable peeking woodland bunny by the path (echoing Rico IRL Photo 2!)
    d += at(oval(0, 14, 24, 18, "D9915C") + dot(-22, 22, 10, "FFF5E6")
            + oval(14, -4, 16, 15, "E59F6B") + oval(10, -24, 6, 16, "D9915C", -12) + oval(20, -24, 6, 16, "E59F6B", 10)
            + oval(10, -24, 3, 10, "FFB3C6", -12) + dot(20, -6, 3, "2E2A42") + dot(27, -2, 2.5, "FF7A99"),
            658, 566, 1.05)

    # Foreground mossy mounds, sword ferns, spotted red toadstools, wildflowers framing the clearing
    for x, y, w, h in [(38, 765, 148, 58), (186, 822, 104, 42), (1125, 720, 128, 52), (1055, 848, 138, 56)]:
        d += oval(x, y, w, h, "2C7541") + oval(x - 8, y - 10, w * .88, h * .76, "4BA64F")

    def fern(x, y, s, flip=False):
        a = line("M0 0 Q12 -38 44 -78", "266E3E", 5)
        for i in range(7):
            xx, yy = 3 + 4.8 * i, -12 - 8.5 * i
            a += oval(xx - 11, yy - 8, 12 - i * .7, 3.8, "429F4C", 25) + oval(xx + 12, yy + 1, 13 - i * .72, 4.0, "6BC75A", -31)
        return at(a, x, y, s, flip=flip)

    for x, y, s in [(28, 738, 1.55), (154, 768, 1.2), (82, 845, 1.45), (1116, 826, 1.65), (1182, 886, 1.5)]:
        d += fern(x, y, s, x > 900) + fern(x + 20, y + 6, s * .82, x <= 900)

    # Bright storybook spotted red toadstools
    for x, y, s in [(68, 704, 1.25), (218, 766, .95), (1134, 678, 1.25), (118, 822, 1.05), (1094, 838, .98)]:
        d += at(
            oval(0, 34, 24, 7, "256638")
            + box(-8, -4, 16, 38, "FFF2D6", 7)
            + shape("M-38 2 Q-36 -32 0 -36 Q32 -36 38 2 Q2 14 -38 2 Z", "EB4259")
            + dot(-14, -14, 6.5, "FFF8EB") + dot(15, -16, 5.5, "FFF8EB") + dot(0, -24, 4.5, "FFF8EB"),
            x, y, s,
        )

    # Bright meadow wildflower tufts around the perimeter
    for fx, fy, fc in [
        (264, 608, "FF6CA3"), (324, 622, "FFD64D"), (166, 686, "B785FF"),
        (718, 696, "FF6CA3"), (684, 768, "FFF3B8"), (266, 848, "FF7EB6"),
        (952, 836, "FFD64D"), (1012, 774, "FF6CA3"),
    ]:
        d += oval(fx, fy + 6, 22, 6, "368646") + flower(fx - 8, fy - 10, 14, fc, "FFD754") + flower(fx + 11, fy - 4, 10, "FFFFFF", "FFB938")

    return d


def salon():
    """Vibrant Royal Bonbon Beauty Salon inspired directly by Rico IRL Ref Photo 1!"""
    defs = """
    <defs>
      <linearGradient id="swall" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0%" stop-color="#8B63CE"/>
        <stop offset="62%" stop-color="#A682E2"/>
        <stop offset="100%" stop-color="#B996EC"/>
      </linearGradient>
      <linearGradient id="sfloor" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0%" stop-color="#E79B50"/>
        <stop offset="100%" stop-color="#D47E3A"/>
      </linearGradient>
      <linearGradient id="sglass" x1="0" y1="0" x2="1" y2="1">
        <stop offset="0%" stop-color="#B8F0FF"/>
        <stop offset="55%" stop-color="#76D0F2"/>
        <stop offset="100%" stop-color="#9BE2FA"/>
      </linearGradient>
      <radialGradient id="slamp" cx="50%" cy="15%" r="55%">
        <stop offset="0%" stop-color="#FFF5B5" stop-opacity="0.72"/>
        <stop offset="100%" stop-color="#FFF5B5" stop-opacity="0"/>
      </radialGradient>
    </defs>
    """
    d = defs
    # Royal purple patterned wallpaper (exact joyful color family of Rico IRL Photo 1!)
    d += '<rect x="0" y="0" width="1200" height="552" fill="url(#swall)"/>'
    for x in range(30, 1200, 74):
        d += box(x, 0, 16, 535, "9670D8")
        for y in (68, 178, 288, 398):
            d += star(x + 8, y, 9, "BD9CF2", 4, .36)
    # Crisp white crown molding & chair rail
    d += box(0, 0, 1200, 18, "6D46AD") + box(0, 18, 1200, 10, "FFF7F0")
    d += box(0, 526, 1200, 26, "FFF7F0") + box(0, 524, 1200, 6, "E85D9E")

    # Warm honey-amber wood plank floor (exact warm contrast against royal purple walls!)
    d += '<rect x="0" y="552" width="1200" height="348" fill="url(#sfloor)"/>'
    for x in range(-120, 1440, 118):
        d += shape(f"M{x * .58 + 230} 552 h5 L{x - 90} 900 h-6 Z", "BD6C30")
    for y in (604, 676, 766, 858):
        d += box(0, y, 1200, 4, "C97434")

    # Upper-left chic royal salon staircase with wrought-iron handrail (Rico IRL Photo 1!)
    for i in range(6):
        sx, sy = 0, 224 + i * 38
        sw = 185 - i * 18
        d += box(sx, sy, sw, 26, "E79A4F", 4) + box(sx, sy + 24, sw, 14, "6E43A6")
    d += line("M12 152 L176 346 M12 152 V226 M52 199 V266 M92 246 V306 M132 293 V346 M172 340 V415", "3B2854", 6)
    d += line("M10 148 L178 342", "5A3D78", 10)

    # Grand center arched window with bright sky & cherry blossom branches (Rico IRL Photo 1!)
    wx = 600
    d += shape(f"M{wx - 114} 446 V236 A114 114 0 0 1 {wx + 114} 236 V446 Z", "7348B5")
    d += shape(f"M{wx - 102} 436 V236 A102 102 0 0 1 {wx + 102} 236 V436 Z", "FFFFFF")
    d += shape(f"M{wx - 88} 424 V236 A88 88 0 0 1 {wx + 88} 236 V424 Z", "5BC2F0")
    # Fluffy clouds & blooming pink cherry blossom branch outside window
    d += oval(wx - 28, 290, 42, 16, "FFFFFF") + oval(wx + 32, 236, 38, 15, "FFFFFF")
    d += line(f"M{wx - 88} 388 Q{wx - 20} 338 {wx + 64} 290 M{wx - 22} 348 Q{wx + 12} 312 {wx + 34} 266", "734840", 7)
    for bx, by in [(wx - 48, 358), (wx - 12, 336), (wx + 24, 314), (wx + 52, 290), (wx + 16, 282), (wx + 34, 260)]:
        d += flower(bx, by, 14, "FF7EB6", "FFE27A")
    # Crisp white French window mullions
    d += line(f"M{wx} 148 V424 M{wx - 88} 268 H{wx + 88} M{wx - 88} 346 H{wx + 88}", "FFFFFF", 8)
    d += box(wx - 122, 434, 244, 18, "FFFFFF", 8) + box(wx - 114, 448, 228, 8, "7348B5", 4)

    # Two ornate gilded oval salon mirrors flanking the window (Rico IRL Photo 1!)
    for mx in (306, 894):
        d += oval(mx, 288, 114, 142, "7643B2")
        d += oval(mx, 284, 108, 136, "FF5CA2")
        d += oval(mx, 284, 96, 124, "FFD25A")
        d += f'<ellipse cx="{mx}" cy="284" rx="84" ry="112" fill="url(#sglass)"/>'
        # Sparkling mirror reflection bands
        d += shape(f"M{mx - 58} 344 L{mx + 34} 198 H{mx + 56} L{mx - 36} 344 Z", "FFFFFF")
        d += shape(f"M{mx - 14} 364 L{mx + 62} 248 H{mx + 72} L{mx - 2} 364 Z", "E4FAFF")
        # Glowing vanity bulbs around oval
        for ang_x, ang_y in [(-86, -54), (-96, 0), (-86, 54), (86, -54), (96, 0), (86, 54), (0, -124)]:
            d += dot(mx + ang_x, 284 + ang_y, 8, "FFF6B8")
        # Stylish pink & cream vanity counter below each mirror
        d += box(mx - 126, 446, 252, 84, "7344AD", 14)
        d += box(mx - 120, 452, 240, 72, "FF7EB6", 10)
        d += box(mx - 132, 442, 264, 18, "FFFFFF", 8)
        for dx in (mx - 98, mx + 8):
            d += box(dx, 470, 90, 42, "FFC4DE", 8) + dot(dx + 45, 491, 6, "FFD25A")
        # Vanity bottles & flower cup
        for px, ph, pc in [(mx - 92, 34, "42D4C6"), (mx - 64, 42, "FF5C96"), (mx + 64, 38, "A56BFF"), (mx + 92, 30, "FFD25A")]:
            d += box(px - 10, 442 - ph, 20, ph, pc, 6) + box(px - 6, 442 - ph - 9, 12, 10, "FFD25A", 3)

    # Colorful wall nail-polish display rack on far right wall (straight from Rico IRL Photo 1!)
    d += box(1038, 224, 134, 218, "7348B5", 14) + box(1048, 234, 114, 198, "FFF7FB", 10)
    polish_colors = [
        ("FF4B8B", "FFB740", "45C8E8", "A162F7"),
        ("FF7BB5", "56D48A", "FF5C5C", "5894FF"),
        ("FFD24D", "E94F9A", "44D1B8", "B66BFF"),
    ]
    for row_i, row_cols in enumerate(polish_colors):
        sy = 292 + row_i * 58
        d += box(1048, sy, 114, 8, "DFC7F7", 3)
        for col_i, col in enumerate(row_cols):
            bx = 1062 + col_i * 25
            d += box(bx - 4, sy - 34, 8, 12, "3C2854", 2) + box(bx - 8, sy - 24, 16, 24, col, 5) + box(bx - 5, sy - 18, 4, 10, "FFFFFF", 2)

    # Glamorous tiered purple & gold pendant chandelier lamps with warm glow halos!
    for lx in (152, 462, 738, 1048):
        d += f'<ellipse cx="{lx}" cy="118" rx="88" ry="56" fill="url(#slamp)"/>'
        d += line(f"M{lx} 0 V58", "FFD25A", 5)
        d += shape(f"M{lx - 32} 58 H{lx + 32} L{lx + 52} 106 H{lx - 52} Z", "D93B8E")
        d += box(lx - 48, 80, 96, 10, "FFD25A", 4)
        d += oval(lx, 106, 52, 12, "FFF3A6")

    # Plush saturated magenta-pink tufted salon chairs on left & right (Rico IRL Photo 1!)
    for cx in (225, 975):
        d += oval(cx, 668, 72, 16, "B5652E")
        d += box(cx - 12, 608, 24, 58, "C9C4DC", 6) + oval(cx, 662, 54, 12, "E2DEEE")
        d += box(cx - 56, 514, 112, 92, "C62C78", 24)
        d += box(cx - 48, 522, 96, 78, "FF5CA2", 20)
        d += box(cx - 64, 586, 128, 34, "E03888", 16) + box(cx - 58, 582, 116, 22, "FF8EC2", 11)
        d += box(cx - 68, 558, 20, 44, "E03888", 10) + box(cx + 48, 558, 20, 44, "E03888", 10)

    # Grand magenta & cream scalloped oval rug in the foreground play area!
    d += oval(600, 766, 376, 98, "B86531")
    d += oval(600, 756, 368, 94, "E4438E")
    d += oval(600, 754, 336, 76, "FF83BC")
    d += oval(600, 754, 298, 60, "FFE3F1")
    for sx, sy in [(380, 754), (470, 796), (600, 810), (730, 796), (820, 754), (600, 700)]:
        d += star(sx, sy, 12, "FFD25A", 4, .4)

    # Chic potted blooming plants framing bottom corners
    for px in (54, 1146):
        d += oval(px, 842, 66, 18, "B5652E")
        d += shape(f"M{px - 46} 752 H{px + 46} L{px + 34} 836 Q{px} 850 {px - 34} 836 Z", "FF6DA8")
        d += box(px - 50, 742, 100, 16, "FFD25A", 7)
        for j in range(5):
            x2 = px + (j - 2) * 20
            d += line(f"M{px} 742 Q{x2} 702 {x2} {668 - (j % 3) * 22}", "3A9956", 6)
            d += oval(x2, 676 - (j % 3) * 22, 13, 24, "56BF62", (-1) ** j * 26)
        d += flower(px - 18, 686, 15, "FF5CA2", "FFD25A") + flower(px + 20, 676, 14, "FFF0A6", "FF5CA2")

    return d


FOREST = ["Bramble fox", "Cloud bunny", "Honey bear", "Fern fawn", "Hazel mouse", "Acorn owl", "Brook otter", "Dapple badger", "Mint frog", "Lantern moth", "Rose snail", "Golden beetle", "Fly agaric", "Pine sprig", "Wild strawberry", "Moss stone", "Acorn", "Pear basket", "Fern frond", "Camp lantern"]
SALON = ["Button stylist", "Peach guest", "Cinnamon kitten", "Peppermint puppy", "Bow hair dryer", "Ribbon brush", "Pink comb", "Mint hand mirror", "Jelly polish", "Peach polish", "Lavender cream", "Apricot shampoo", "Ribbon perfume", "Star perfume", "Rose hair bow", "Lilac hair bow", "Powder puff", "Makeup compact", "Tea mug", "Vanity flowers"]
PALETTE = [("D95D48", "F58D64"), ("9458C9", "C58AF0"), ("2F9E84", "5BC9A8"), ("C97A3C", "F2AE63"), ("D64C8F", "FF82BC")]


def critter(i):
    dark, ink = PALETTE[i % 5]
    d = oval(50, 76, 33, 21, dark)
    if i in (0, 3, 7):
        d += shape("M17 51 L16 15 L38 31 Q50 27 61 31 L85 14 L84 53Z", dark)
    elif i == 1:
        d += oval(36, 25, 11, 24, dark, -10) + oval(62, 24, 11, 24, ink, 11)
    elif i == 8:
        d += dot(28, 37, 16, dark) + dot(72, 37, 16, dark)
    else:
        d += dot(28, 36, 14, dark) + dot(72, 36, 14, dark)
    if i in (0, 6, 7):
        d += shape("M68 72 Q89 48 96 61 Q99 89 74 93 Z", dark)
    if i == 3:
        d += line("M35 29 L32 8 M65 28 L69 8 M31 18 L24 12 M68 19 L75 12", "9E6A44", 4)
    d += oval(50, 54, 35 if i != 8 else 41, 25, ink)
    if i in (0, 7):
        d += shape("M18 51 L50 67 L82 50 Q80 77 50 81 Q20 76 18 51Z", "FFF1DA")
    if i == 5:
        d += dot(37, 49, 13, "FFF0C9") + dot(63, 49, 13, "FFF0C9")
    if i == 7:
        d += line("M29 39 L39 57 M70 39 L61 57", "554566", 9)
    d += face(50, 54, .95, i in (3, 6))
    if i == 5:
        d += shape("M46 60 H54 L50 68Z", "FFB940")
    d += oval(34, 83, 13, 9, ink) + oval(66, 83, 13, 9, ink)
    return d + line("M27 48 Q32 40 38 39", "FFF5E6", 3)


def forest_item(i):
    if i < 9:
        return critter(i)
    if i == 9:
        return oval(33, 44, 24, 21, "C956B5", -25) + oval(68, 44, 24, 21, "FF7EC9", 25) + oval(48, 55, 11, 24, "684082") + oval(32, 56, 19, 15, "FFB2DE") + oval(65, 57, 18, 15, "FFB2DE") + star(33, 45, 9, "FFE066", 4, .4) + star(66, 45, 9, "FFE066", 4, .4)
    if i == 10:
        return oval(50, 71, 44, 16, "56BC7B") + dot(42, 55, 30, "EC5E9E") + line("M43 55 q-8 -13 5 -13 q18 12 -1 24 q-26 5 -27 -14", "FFD5E6", 5) + line("M70 62 l-3 -25 M80 62 l5 -24", "56BC7B", 4) + dot(67, 37, 3.5, "2E7D5B") + dot(85, 38, 3.5, "2E7D5B")
    if i == 11:
        return oval(51, 55, 26, 36, "E84A5F") + dot(51, 28, 15, "3B2F4A") + line("M51 39 V83", "8A2338", 4) + dot(41, 58, 5, "FFE47A") + dot(62, 67, 6, "FFE47A") + dot(60, 48, 4, "FFE47A")
    if i == 12:
        return box(38, 46, 24, 43, "FFF0CE", 10) + shape("M9 47 Q15 12 50 12 Q86 12 92 46 Q81 62 50 55 Q21 63 9 47Z", "EA435B") + dot(28, 38, 6.5, "FFF8EB") + dot(51, 26, 7.5, "FFF8EB") + dot(72, 39, 5.5, "FFF8EB")
    if i in (13, 18):
        d = line("M28 87 Q45 72 65 15", "2E874B", 7)
        for k in range(5):
            x, y = 36 + k * 5, 76 - k * 12
            d += oval(x - 9, y - 6, 14, 5, "53B55B", 30) + oval(x + 10, y, 15, 5, "42A354", -32)
        return d + (oval(68, 38, 11, 18, "B57347", 25) if i == 13 else oval(67, 17, 6, 13, "73CF63", 31))
    if i == 14:
        return shape("M13 44 Q17 22 47 31 Q77 18 87 44 Q82 78 50 94 Q19 80 13 44Z", "F04464") + shape("M50 38 L25 23 L43 21 L53 10 L59 22 L77 26Z", "4BB561") + "".join(dot(x, y, 2.8, "FFE47A") for x, y in ((36, 52), (51, 57), (67, 51), (42, 70), (60, 71)))
    if i == 15:
        return shape("M9 75 Q11 50 29 44 Q32 23 56 24 Q82 26 90 53 Q99 77 81 85 H25 Z", "8B9EA8") + oval(45, 49, 26, 16, "56B55D", -8) + oval(65, 41, 13, 10, "87D66E")
    if i == 16:
        return oval(52, 60, 25, 30, "D98A4E") + oval(50, 41, 30, 17, "9C5B3B") + line("M48 31 Q54 15 62 16", "78442C", 8) + oval(60, 63, 7, 13, "F7BE7C", -15)
    if i == 17:
        return line("M29 56 Q31 16 51 20 Q71 19 73 56", "9E623C", 8) + oval(44, 49, 13, 16, "FFD454") + oval(64, 47, 12, 15, "6DC468") + shape("M17 53 H86 L74 84 Q51 92 28 84Z", "C9834C") + line("M29 66 H74 M36 75 H66", "F0BA7A", 5)
    return box(23, 34, 54, 54, "8F5642", 10) + box(30, 42, 40, 34, "FFD859", 8) + line("M35 39 V27 Q49 11 66 27 V39", "8F5642", 8) + star(50, 59, 14, "FFFBE0", 4, .38)


def salon_item(i):
    dark, ink = PALETTE[(i + 1) % 5]
    if i in (2, 3):
        return critter(i + 1) + at(shape("M-15 0 L-6 -7 L0 -2 L6 -7 L15 0 L6 7 L0 2 L-6 7Z", "E84A90"), 50, 79)
    if i in (0, 1):
        return oval(50, 41, 33, 31, dark) + box(26, 65, 48, 28, ink, 12) + oval(50, 48, 26, 23, "FFCAA8" if i == 0 else "C38368") + shape("M22 49 Q18 18 50 17 Q76 18 78 49 Q56 45 49 34 Q40 48 22 49Z", dark) + face(50, 50, .95) + flower(71, 31, 10, "FF6CA3", "FFD754")
    if i == 4:
        return shape("M13 29 H73 Q90 33 87 51 Q83 63 65 63 H57 L66 91 H46 L37 61 H20 Q11 57 13 29Z", dark) + box(19, 34, 57, 19, ink, 8) + dot(73, 44, 6, "FFE07A")
    if i in (5, 6):
        d = box(43, 46, 13, 43, dark, 7)
        for k in range(6):
            d += box(23 + 9 * k, 15 + k % 2 * 4, 6, 29, ink, 3)
        return d + box(18, 31, 62, 23, dark, 8) + line("M26 39 H73", "FFE3D1", 4)
    if i in (7, 16, 17):
        d = oval(50, 43, 34, 28, dark) + oval(50, 43, 27, 22, "8CE3F7" if i == 7 else ink) + line("M36 43 L52 30", "FFFFFF", 5)
        return d + (box(44, 65, 13, 25, dark, 6) if i == 7 else oval(50, 68, 33, 15, "FFB8D2"))
    if i in (12, 13):
        d = box(38, 17, 24, 27, "FFD04D", 6) + oval(50, 62, 35, 29, ink)
        d += oval(44, 53, 16, 8, "FFFFFF", -25)
        return d + (star(51, 64, 16, "FFE066", 5, .52) if i == 13 else at(shape("M-24 -13 L0 -7 L24 -13 L19 13 L0 7 L-19 13Z", "E84A90"), 50, 64))
    if i in (8, 9, 10, 11):
        d = box(34, 14, 32, 26, dark, 6) + shape("M27 35 H73 L84 56 V81 Q81 91 70 92 H30 Q17 88 17 78 V56 Z", ink)
        return d + box(32, 52, 36, 25, "FFF4E0", 4) + star(50, 65, 9, dark, 4, .36) + line("M23 64 V76", "FFFFFF", 4)
    if i in (14, 15):
        return shape("M9 27 Q30 24 48 43 Q69 25 91 27 L85 66 Q65 69 57 55 L76 85 L57 87 L50 68 L42 88 L25 84 L39 55 Q28 66 15 65Z", ink) + box(41, 39, 18, 22, dark, 7)
    if i == 18:
        return line("M72 42 Q98 40 89 63 Q83 78 69 70", dark, 7) + shape("M16 40 H75 L69 75 Q65 87 46 87 Q28 87 22 75Z", ink) + oval(45, 40, 28, 8, "FFE4BA") + oval(45, 40, 22, 5, dark) + star(49, 65, 10, "FFE066", 4, .4)
    return box(26, 51, 48, 39, ink, 9) + line("M47 59 L39 18 M55 57 L65 23", dark, 6) + flower(38, 22, 19, "FF5CA2", "FFD754") + flower(67, 25, 15, "B370FF", "FFD754")


def build_dense(out, render):
    from PIL import Image
    entries = []
    for key, title, tint, plate, labels, sprite in (
        ("fern-brook", "Fern Brook Forest", "6F46A8", forest, FOREST, forest_item),
        ("bonbon-salon", "Bonbon Salon", "D9468F", salon, SALON, salon_item),
    ):
        folder = out / key
        folder.mkdir(parents=True, exist_ok=True)
        render(plate(), 1200, 900, 2).convert("RGB").resize((1800, 1350), Image.Resampling.LANCZOS).save(folder / "scene.png")
        stock = []
        for i, label in enumerate(labels):
            name = label.lower().replace(" ", "-") + ".png"
            a = render(at(sprite(i), 13, 13), 126, 126, 5)
            a = a.crop(a.getbbox())
            a.thumbnail((342, 342), Image.Resampling.LANCZOS)
            center = Image.new("RGBA", (384, 384))
            center.alpha_composite(a, ((384 - a.width) // 2, (384 - a.height) // 2))
            cut = apply_puffy_vinyl(center, border_radius=12, lip_dx=3, lip_dy=5,
                                    lip_color="#9D7FA8", rim_color="#FFFFFF", sheen_strength=1.0)
            cut.save(folder / name)
            stock.append(dict(id=i, label=label, image=f"{key}/{name}",
                              x=round(.11 + (i % 5) * .195, 3), y=round(.16 + (i // 5) * .225, 3), side=.16))
        entries.append(dict(id=key, title=title, sheetColor=tint, columns=4, scene=f"{key}/scene.png", stickers=stock))
    return entries


if __name__ == "__main__":
    import json
    from build import OUT, render
    print(json.dumps(build_dense(OUT, render), indent=2))
