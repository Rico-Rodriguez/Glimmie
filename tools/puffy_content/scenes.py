"""Full-bleed scenery. Keep landmarks inside the center crop of a 1200 by 900 plate."""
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


def scene(name):
    return royal(name == "unicorn")
