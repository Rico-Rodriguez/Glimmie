"""Full-bleed scenery. Keep landmarks inside the center crop of a 1200 by 900 plate."""
from math import cos, sin, tau

from art import (
    at, box, cloud, dot, flower, heart, line, oval, shape, star,
    berry, blue, brown, gold, grass, honey, iris, leaf, mint, oat, ochre, paper,
    peach, pink, plum, red, rose, sky, teal, toast, wood,
)


def tower(x, y, s, roof):
    d = box(-55, 0, 110, 255, "FFE9D0", 8) + box(28, 0, 27, 255, "F7C6AA")
    d += box(-61, 0, 122, 16, peach, 7)
    d += line("M0 -100 v-58", toast, 5) + shape("M2 -157 Q22 -170 53 -145 Q30 -147 2 -133", rose)
    d += shape("M-70 0 Q-26 -50 -5 -119 Q0 -130 5 -119 Q26 -50 70 0Z", roof)
    d += line("M-65 0 H65", berry_roof(roof), 14) + dot(0, -120, 9, gold)
    d += box(-16, 34, 32, 60, plum, 16) + box(-22, 87, 44, 9, rose, 4)
    d += line("M0 39 V85 M-14 61 H14", gold, 4)
    return at(d, x, y, s)


def berry_roof(roof):
    return plum if roof == iris else red


def palace():
    d = tower(600, 260, .94, rose)
    for x in (475, 725):
        d += tower(x, 317, .75, iris)
    d += box(451, 370, 298, 157, "FFDAAF")
    for x in range(456, 750, 45):
        d += box(x, 347, 26, 42, "FFDAAF", 6)
    d += box(451, 382, 298, 10, peach, 5)
    d += box(544, 397, 112, 130, paper, 56) + box(544, 458, 112, 69, paper)
    d += box(555, 408, 90, 117, berry, 45) + box(555, 459, 90, 68, berry)
    d += line("M600 410 V525", red, 5) + heart(600, 465, 1.6, gold)
    for x in (424, 776):
        d += tower(x, 372, .68, rose)
    return d


def tree(x, y, s, color=grass, fruit=False):
    d = box(-12, -160, 24, 163, wood, 10)
    d += oval(0, -171, 83, 107, color) + dot(-46, -144, 58, color) + dot(44, -139, 53, color)
    d += line("M0 -75 v-125 M0 -103 l-44 -42 M0 -124 l36 -35", wood, 10)
    for i, j in [(-57,-182), (-23,-228), (30,-210), (59,-147), (25,-114), (-72,-127)]:
        d += oval(i, j, 8, 17, "B3D594", -50)
        if fruit:
            d += dot(i+9, j+17, 14, rose)
    return at(d, x, y, s)


def meadow():
    d = box(0, 0, 1200, 900, "B5E1F2") + dot(913, 160, 79, "FFE29E") + dot(913, 160, 63, gold)
    for x, y, s in [(155, 187, 1.6), (396, 100, .87), (1008, 215, 1.1), (746, 248, .76)]:
        d += cloud(x, y, s)
    d += shape("M0 355 Q185 325 520 493 Q990 265 1200 373 V900 H0", "9FCEC0")
    d += shape("M0 493 Q410 319 734 507 Q990 413 1200 461 V900 H0", grass)
    d += shape("M0 540 Q525 478 1200 541 V900 H0", "C7DE9E")
    for x, y, s in [(47,530,1.1), (315,498,.54), (977,510,.65), (1154,538,1.28)]:
        d += tree(x, y, s, "75B195")
    return d


def border():
    d = ""
    for i in range(15):
        x = 87*i
        y = 844 - max(0, abs(x-600)-275)*.37
        d += oval(x, y+120, 100, 185, grass)
        d += oval(x-27, y-15, 14, 30, leaf, -32) + oval(x+10, y-8, 15, 36, teal, 37)
        d += flower(x-16, y-36, 14+i%3*4, (paper, rose, gold)[i%3], ochre)
        d += flower(x+33, y, 11, paper)
    return d


def rainbow():
    d = ""
    for i, c in enumerate([rose, honey, gold, mint, sky, iris]):
        r = 340 - i*27
        d += line(f"M{-r} 0 C{-r} {-1.33*r} {r} {-1.33*r} {r} 0", c, 29)
    return d + cloud(-275, 0, 2) + cloud(275, 0, 2)


def royal(unicorn=False):
    d = meadow()
    if unicorn:
        d += dot(913, 160, 81, "B5E1F2") + cloud(1014, 214, 1.05)
        d += at(rainbow(), 600, 486)
        d += oval(606, 682, 305, 106, "E8EABC") + oval(606, 676, 282, 94, "8ACEDA")
        d += line("M426 646 h74 m35 60 h101 m41 -43 h93", "CFF2EB", 7)
        for x, y in [(507, 337), (581, 379), (716, 402), (625, 276), (331, 268)]:
            d += star(x, y, 18, paper, 4, .33)
    else:
        d += palace()
        d += shape("M555 527 C970 624 280 660 370 900 H830 C501 728 1120 625 645 527", "FFE1B3")
        for x in [160, 330, 865, 1035]:
            d += tree(x, 591, 1.06 if x != 330 and x != 865 else .65, "72B291", True)
    for i in range(25):
        x, y = 55 + (193*i)%1100, 549 + (59*i)%255
        if abs(x-600) > 280:
            d += flower(x, y, 7+i%6, paper if i%2 else gold, ochre)
    return d + border()



def garland(x, y, w, sag, bulbs=True):
    d = line(f"M{x} {y} q{w/2} {sag*2} {w} 0", brown, 4)
    for i in range(1, 12):
        t = i/12
        u, v = x+t*w, y+sag*4*t*(1-t)
        if bulbs:
            d += line(f"M{u} {v} v19", brown, 3) + dot(u, v+22, 13, gold) + dot(u, v+20, 8, "FFFACB")
        else:
            d += at(shape("M-19 0 H19 L0 44Z", [gold, rose, mint, iris][i%4]),
                    u, v, 1, 38*(1-2*t))
    return d


def cottage(x, y, s):
    d = oval(0, 127, 152, 22, teal)
    d += box(-96, -45, 192, 174, "FCDCAD", 40)
    d += box(-40, 15, 80, 116, toast, 40) + box(-40, 70, 80, 60, toast)
    d += box(-30, 26, 60, 100, teal, 29) + box(-30, 72, 60, 58, teal)
    d += heart(0, 57, 1.5, gold) + dot(17, 91, 6, ochre)
    for a in (-66, 66):
        d += dot(a, 49, 21, wood) + dot(a, 49, 16, gold)
        d += line(f"M{a} 32 v33 M{a-17} 49 h34", paper, 3)
    d += oval(0, -16, 141, 31, red)
    d += shape("M-140 -13 C-166 -41 -56 -165 0 -160 Q72 -158 140 -32 Q163 4 0 -5 Q-128 2 -140 -13", rose)
    d += oval(-8, -67, 18, 16, paper) + oval(-62, -90, 20, 14, paper, -42)
    d += dot(27, -122, 12, paper) + oval(84, -53, 18, 24, paper, -37) + dot(-105, -36, 10, paper)
    return at(d, x, y, s)


def woods(magic):
    d = box(0, 0, 1200, 900, "ADBEE7" if magic else "FFEDBB")
    d += dot(755, 179, 76, "FFF7D9")
    if magic:
        d += dot(789, 151, 64, "ADBEE7")
    for row, color in enumerate((("92B1C8", "679FA3") if magic else ("CCD894", "98C897"))):
        for i in range(8):
            x = i*183 - row*103
            d += box(x, -18, 46+row*35, 630, color, 22)
            d += line(f"M{x+22} 409 q9 -180 -102 -222", color, 25)
            d += dot(x, 440+row*50, 110, color)
    d += shape("M0 531 Q470 407 1200 508 V900 H0", mint if magic else "C4DB99")
    d += shape("M300 900 Q230 772 573 643 Q743 581 565 505 Q831 536 737 649 Q633 792 891 900",
               "C7E7CD" if magic else "F7DBA5")
    for x, flip in [(114, False), (1086, True)]:
        bark = "525573" if magic else toast
        b = shape("M-160 -10 H132 Q71 269 111 468 Q121 566 234 657 Q172 677 83 643 L26 702 L-150 698", bark)
        b += shape("M70 336 Q86 163 302 136 Q325 147 290 159 Q126 193 93 424", bark)
        b += line("M48 303 Q12 518 70 579 M-31 426 Q-23 578 -55 600", plum if magic else wood, 12)
        b += oval(60, 401, 34, 64, "39476B" if magic else brown)
        b += oval(68, 457, 57, 10, wood)
        for j in range(6):
            b += dot(99*j-112, 15-j*15, 137-j*5, "466980" if magic else leaf)
            b += dot(94*j-139, -10-j*21, 133-j*4, teal if magic else grass)
        d += at(b, x, 0, 1, 0, flip)
    if magic:
        d += garland(224, 95, 725, 166)
        d += cottage(603, 444, 1.23)
        for i in range(28):
            x, y = 224+(i*163)%757, 184+(i*191)%568
            if abs(x-610)>195 or y>610:
                d += star(x, y, 7+i%8, "FFF3A6", 4, .32)
    else:
        d += garland(329, 153, 547, 95, False)
        d += line("M308 172 V520 M474 223 V520", brown, 7)
        d += box(278, 501, 228, 31, toast, 13) + box(275, 494, 232, 18, wood, 9)
        d += oval(783, 589, 131, 25, leaf)
        d += box(682, 462, 200, 121, toast, 18)
        d += line("M719 491 v67 M822 524 v46", brown, 9)
        d += oval(782, 468, 101, 34, "F2C387") + oval(782, 468, 75, 22, wood)
        d += oval(782, 468, 62, 16, "F2C387") + oval(782, 468, 31, 9, wood)
    for x, y in [(280, 646), (317, 669), (929, 592), (890, 628), (171, 700)]:
        d += box(x-8, y-32, 16, 42, paper, 8)
        d += oval(x, y-32, 25, 21, rose) + dot(x+8, y-40, 6, paper)
    return d + border()


def coral(x, y, s, color, flip=False):
    d = line("M0 0 Q-20 -65 -2 -139 M-7 -51 Q-69 -57 -66 -133 M-7 -80 Q40 -82 47 -153 "
             "M-60 -92 Q-95 -95 -98 -118 M38 -118 Q76 -116 76 -158 M-6 -103 L-31 -134", color, 21)
    d += line("M-17 -8 L-45 -24 M13 -8 Q46 -30 58 -70", color, 20)
    return at(d, x, y, s, 0, flip)


def reef(royal):
    water = ("63B7C7", "78C7CA", "95D7D8") if royal else ("5595BE", "71B5D9", "90D0E5")
    d = box(0, 0, 1200, 900, water[0])
    d += shape("M0 0 H1200 V446 Q880 362 582 467 T0 505Z", water[1])
    d += shape("M0 0 H1200 V146 Q859 237 598 178 T0 217Z", water[2])
    for x in (210, 539, 913):
        d += f'<g opacity=".14">{shape(f"M{x} 0 h95 l-210 655 h-235Z", paper)}</g>'
    for i in range(16):
        d += oval(i*85, -26, 89, 78+i%3*9, "BDE9E3")
        d += oval(i*85, -38, 96, 70+i%3*9, "E1F5E9")
        d += oval(i*88, 692, 107, 97+i%4*26, teal if royal else blue)
    d += shape("M0 657 Q268 558 540 649 T1200 607 V900 H0", "FFE3AB")
    d += shape("M0 718 Q390 760 676 710 T1200 696 V900 H0", "F9D39A")
    for i in range(55):
        d += oval((i*193)%1183, 712+(79*i)%170, 3+i%11, 4, [peach, oat, wood][i%3])
    if royal:
        d += oval(600, 658, 230, 38, "EAB183")
        for a in [-60,-40,-20,0,20,40,60]:
            d += at(oval(0, -134, 71, 148, red) + oval(0, -133, 66, 141, pink)
                    + oval(0, -169, 26, 83, "FFE5CC"), 600, 580, 1-.002*abs(a), a)
        d += oval(600, 604, 209, 68, rose) + oval(600, 580, 211, 59, pink)
        d += oval(600, 577, 175, 42, berry)
        for i in range(13):
            d += dot(408+i*32, 603+35*sin(tau*i/24), 13, paper)
        d += star(600, 324, 41, gold) + dot(600, 325, 14, paper)
    else:
        d += oval(605, 672, 259, 42, "E4B183")
        d += at(palace(), 162, 279, .73)
        d += at(coral(0, 0, 1, iris), 431, 686, .67)
        d += coral(771, 686, .74, rose)
    for i in range(2):
        x = 173+850*i
        for j in range(5):
            d += at(oval(0, -135, 33, 171, (teal, mint, leaf)[j%3]), x, 768, 1+j%2*.4, j*23-45)
        d += coral(x, 738, 1.4, rose if royal else honey, bool(i))
        d += oval(x, 789, 143, 66, plum) + oval(x-15, 765, 105, 47, iris)
        d += coral(x+115-230*i, 881, .91, honey if royal else rose)
        for j in range(10):
            u, v = x+53+(j*55)%176-140*i, 113+49*j
            r = 10+(13*j)%22
            d += dot(u, v, r, "BDEBEA") + dot(u, v, r-3, water[1]) + dot(u-r*.36, v-r*.48, r*.18, paper)
    return d


def panel_window(x, y, s):
    d = box(-142, -168, 284, 334, wood, 132) + box(-142, -22, 284, 188, wood)
    d += box(-126, -150, 252, 304, "A0D5F0", 122) + box(-126, -22, 252, 176, "A0D5F0")
    d += cloud(-43, -24, 1.08) + dot(52, -68, 31, gold)
    d += shape("M-126 78 Q-24 38 126 116 V154 H-126Z", mint)
    d += shape("M-126 141 Q25 81 126 78 V154 H-126Z", grass)
    d += line("M0 -151 V155 M-126 18 H126", paper, 13)
    d += box(-163, 150, 326, 24, toast, 10) + box(-166, 144, 332, 15, wood, 7)
    return at(d, x, y, s)


def plant(x, y, s):
    d = ""
    for i in range(-2, 3):
        d += at(oval(0, -115, 22, 83-i*i*6, leaf if i%2 else teal)
                + line("M0 -38 v-86", mint, 4), 0, -26, 1, i*28)
    d += shape("M-65 -85 H65 L50 0 H-50Z", rose) + box(-73, -94, 146, 20, red, 10)
    d += flower(0, -40, 24, paper)
    return at(d, x, y, s)


def vanity():
    d = box(368, 83, 464, 470, ochre, 220) + box(368, 299, 464, 271, ochre)
    d += box(381, 96, 438, 457, gold, 211) + box(381, 303, 438, 260, gold)
    d += box(411, 126, 378, 421, "BBDEEB", 185) + box(411, 307, 378, 239, "BBDEEB")
    d += shape("M412 393 L663 138 Q697 148 723 174 L412 498Z M447 546 L766 222 L774 243 L475 546", "D8F0F6")
    for i in range(11):
        a = i*tau/20
        d += dot(600+204*cos(a), 317-204*sin(a), 13, paper)
    for x in (397, 803):
        for y in (378, 439, 500):
            d += dot(x, y, 13, paper)
    d += box(242, 545, 716, 212, rose, 16)
    for x in (261, 758):
        for y in (569, 661):
            d += box(x, y, 179, 78, "F5B7AB", 12) + dot(x+89, y+39, 14, ochre)
    d += box(458, 551, 282, 221, berry)
    d += box(203, 515, 794, 40, toast, 15) + box(193, 506, 814, 30, wood, 15)
    d += oval(600, 816, 259, 41, "D29581") + oval(600, 807, 159, 28, plum)
    d += box(566, 704, 68, 104, iris, 18)
    d += box(457, 407, 286, 302, berry, 105) + box(480, 427, 240, 271, rose, 87)
    d += heart(600, 482, 2.3, pink)
    d += box(418, 628, 364, 104, berry, 50) + box(428, 618, 344, 76, pink, 38)
    for x in (431, 769):
        d += box(x-37, 566, 74, 134, red, 37) + dot(x, 601, 38, rose)
    return d + plant(189, 732, 1.27) + plant(993, 509, .73)


def bath():
    d = panel_window(812, 241, .97)
    d += box(141, 285, 335, 21, toast, 9) + box(153, 274, 320, 17, wood, 7)
    d += plant(243, 274, .64)
    for i, c in enumerate((rose, mint, iris)):
        d += box(346+i*40, 211-i*14, 22, 56, ochre, 5)
        d += box(336+i*40, 224-i*14, 42, 51+i*14, c, 11) + heart(357+i*40, 248, .65, paper)
    d += oval(599, 791, 511, 71, "E8BA8A") + oval(599, 773, 479, 62, mint)
    d += line("M303 485 V370 Q303 307 350 309 Q406 309 406 364", ochre, 40)
    d += line("M299 476 V370 Q299 307 350 309 Q406 309 402 360", gold, 22)
    d += box(373, 345, 68, 27, honey, 13)
    d += oval(600, 491, 414, 109, "FFF9EE") + oval(600, 493, 383, 87, "87CDE0")
    for x in (374, 826):
        d += box(x-24, 676, 48, 110, ochre, 23) + dot(x, 766, 30, gold)
    d += shape("M185 478 Q232 716 384 725 Q600 747 824 725 Q970 713 1016 478 Q609 621 185 478", "FDF9EA")
    d += shape("M227 583 Q612 713 969 589 Q896 745 797 723 Q400 776 310 683Z", "DAE9EE")
    d += line("M186 478 Q568 644 1018 478", paper, 44)
    for i in range(19):
        x = 191+i*44
        y = 491+75*sin(i*tau/36)
        d += dot(x, y, 31+i%4*5, "E6F6F8") + dot(x, y-13, 26+i%4*4, "FFFDF3")
    for i in range(11):
        x, y = 220+i*80, 80+(81*i)%360
        r = 12+i%3*14
        d += dot(x, y, r, paper) + dot(x, y, r-4, "BBDCE9") + dot(x-r*.3, y-r*.4, r*.19, paper)
    return d + plant(1017, 749, 1.1)


def bakery():
    d = panel_window(316, 307, .98)
    d += box(651, 214, 358, 271, toast, 26) + box(665, 229, 330, 241, "F3C48F", 15)
    for i in range(2):
        y = 326+111*i
        for j in range(4):
            x = 678+j*80
            d += box(x, y-71, 62, 73, paper, 16)
            d += box(x+4, y-50, 54, 48, (mint, pink, gold, rose)[(i+j)%4], 15)
            d += box(x, y-79, 62, 20, brown, 8) + heart(x+31, y-28, .91, paper)
        d += box(636, y, 385, 20, toast, 8)
    d += box(0, 529, 1200, 371, "DDA971")
    for x in range(0, 1200, 76):
        d += box(x, 542, 65, 364, "E8B984", 8)
    d += box(0, 472, 1200, 105, toast) + box(0, 464, 1200, 91, "FBD498")
    d += box(0, 534, 1200, 63, rose)
    for i in range(16):
        d += dot(i*80, 595, 40, rose) + dot(i*80, 606, 7, paper)
        d += dot(i*80, 141, 43, berry if i%2 else oat)
        d += dot(i*80, 133, 40, rose if i%2 else paper)
        d += box(i*80-40, 0, 80, 134, rose if i%2 else paper)
    d += box(205, 659, 790, 220, wood, 35) + box(218, 671, 764, 194, "8FBABD", 24)
    d += box(238, 802, 724, 24, oat, 10) + box(252, 815, 696, 12, wood, 5)
    d += box(572, 665, 23, 201, wood) + box(770, 665, 23, 201, wood) + box(413, 665, 23, 201, wood)
    return d


def room(name):
    wall, motif = {"salon": ("F6D3D3", "EFC2CB"), "spa": ("C4E3E4", "ADD8D7"),
                   "bakery": ("FFE7C2", "F6DCBA")}[name]
    d = box(0, 0, 1200, 900, wall)
    for i in range(16):
        d += box(i*80, 0, 4, 700, motif)
        for j in range(7):
            if name == "spa":
                d += box(i*80, j*80, 80, 4, motif)
            else:
                d += flower(i*80+40, j*102+46, 14, motif, wall)
    d += box(0, 665, 1200, 235, "F1C898") + box(0, 644, 1200, 25, paper)
    for j in range(5):
        d += box(0, 687+j*55, 1200, 3, "E4B68D")
    return d + {"salon": vanity, "spa": bath, "bakery": bakery}[name]()


def fence(y):
    d = box(0, y-78, 1200, 23, "EDD3AF") + box(0, y-31, 1200, 18, "EDD3AF")
    for x in range(0, 1200, 60):
        d += box(x, y-114, 36, 121, paper, 18)
        d += dot(x+18, y-68, 4, wood) + dot(x+18, y-23, 4, wood)
    return d


def garden():
    d = meadow() + fence(538)
    d += line("M370 571 V371 C370 96 830 96 830 371 V571", toast, 25)
    d += line("M406 552 V368 C406 150 794 150 794 368 V552", wood, 17)
    for i in range(23):
        a = i*tau/44
        x, y = 600+214*cos(a), 368-184*sin(a)
        d += oval(x, y, 28, 47, leaf if i%3 else teal, 45-i*8)
    for i in range(1, 23, 2):
        a = i*tau/44
        d += flower(600+214*cos(a), 368-184*sin(a), 25, (rose, paper, gold)[i%3], honey)
    for x in (388, 812):
        for i in range(5):
            d += oval(x+(-1)**i*14, 382+i*38, 40, 18, leaf, 23*(-1)**i)
            d += flower(x, 386+i*38, 17, rose if i%2 else pink)
    d += shape("M562 548 L315 900 H885 L638 548", "FFE0AA")
    for i in range(4):
        d += oval(567+i%2*66, 575+i*81, 47+i*10, 18+i*3, oat)
    for x in (70, 718):
        d += box(x, 641, 408, 101, toast, 17) + box(x, 665, 408, 56, wood)
        d += box(x-8, 591, 424, 87, "E8B985", 31) + box(x+7, 601, 394, 59, brown, 22)
        for j in range(6):
            a = x+58+j*57
            d += oval(a-9, 608, 22, 10, grass, 37) + oval(a+15, 611, 22, 10, teal, -34)
            d += flower(a, 587-(j%3)*12, 18, (pink, honey, paper)[j%3])
    return d + border()


def farm():
    d = meadow()
    for i in range(3):
        d += shape(f"M{530+i*30} 510 L{145+i*395} 900 h175 L{552+i*30} 510", "B7D18B")
    d += box(737, 227, 149, 292, "F9DCB9", 17) + oval(811, 227, 75, 69, plum)
    d += box(728, 212, 167, 24, iris, 11)
    for y in (273, 331, 389, 447):
        d += box(737, y, 149, 9, wood)
    d += shape("M328 525 V272 L401 180 L548 113 L695 180 L768 272 V525Z", red)
    for x in range(337, 761, 35):
        d += box(x, 274, 26, 251, "D66F65")
    d += line("M316 280 L393 178 L548 105 L703 178 L780 280", brown, 36)
    d += line("M316 296 L393 194 L548 121 L703 194 L780 296", paper, 17)
    d += box(423, 318, 248, 210, paper, 4)
    for x in [435, 552]:
        d += box(x, 331, 107, 196, red)
        d += line(f"M{x+4} 334 l99 184 m0 -184 l-99 184", "F7D6A2", 12)
    d += dot(548, 222, 53, paper) + dot(548, 222, 40, "78C3DF")
    d += line("M510 222 h76 M548 182 v80", paper, 10)
    for x in (374, 721):
        d += box(x-31, 339, 62, 74, paper, 4) + box(x-23, 348, 46, 55, gold)
        d += line(f"M{x} 348 v55 M{x-22} 376 h44", paper, 7)
    for x in (-876, 835):
        d += at(fence(536), x, 0)
    for i, j in [(222,593), (877,556), (951,610)]:
        d += box(i, j-80, 143, 88, ochre, 15) + box(i, j-82, 143, 69, gold, 15)
        d += line(f"M{i+30} {j-81} v86 M{i+113} {j-81} v86", toast, 7)
    return d + border()


def beach():
    d = box(0, 0, 1200, 900, "AFDCF1") + dot(782, 193, 96, "FFE597") + dot(782, 193, 73, gold)
    d += cloud(347, 214, 1.75) + cloud(823, 270, 1.37)
    d += shape("M599 408 Q693 254 808 340 Q960 229 1100 372 L1200 406", grass)
    d += box(0, 389, 1200, 511, sky)
    for i, c in enumerate((mint, "96DBDC", paper, "FFE3AA")):
        y = 432+i*57
        d += shape(f"M0 {y} q125 -57 300 0 t300 0 t300 0 t300 0 V900 H0Z", c)
    for i in range(18):
        d += oval((i*157)%1200, 415+(i*67)%136, 19+i%5*4, 4, "D6F2F3")
    for x, y, s, flip in [(231,230,1,False), (1003,301,.71,True)]:
        p = shape("M-150 494 Q-1 238 -15 0 H19 Q27 228 -71 494Z", toast)
        p += line("M-27 184 l28 11 M-75 353 l38 14 M-50 281 l34 11", wood, 12)
        for a in (-95,-44,8,63,126):
            p += at(shape("M0 0 Q73 -145 275 -49 L221 -44 L228 -29 Q119 -52 0 0",
                          leaf if a in (-95,8,126) else teal), 0, 0, .91, a)
        p += dot(-21, 16, 25, brown) + dot(28, 13, 25, brown) + dot(3, 42, 24, wood)
        d += at(p, x, y, s, 0, flip)
    d += at(box(-173, -73, 346, 146, rose, 22)
            + "".join(box(i, -73, 20, 146, paper) for i in range(-139, 150, 48)), 753, 773, 1, -8)
    for i in range(28):
        d += oval((i*213)%1170, 663+(i*63)%230, 8, 4, "F4C58B")
    return d


def scene(name):
    if name in ("beach", "garden", "farm"):
        return {"beach": beach, "garden": garden, "farm": farm}[name]()
    if name in ("salon", "spa", "bakery"):
        return room(name)
    if name in ("forest", "fairy"):
        return woods(name == "fairy")
    if name in ("mermaid", "aquarium"):
        return reef(name == "mermaid")
    if name in ("princess", "unicorn"):
        return royal(name == "unicorn")
    raise KeyError(name)
