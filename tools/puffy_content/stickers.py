"""Original die-cut designs alongside the game's existing Storybook vector library."""
from art import (
    at, box, cloud, cocoa, crown, ink, dot, face, flower, girl, heart, line, oval, pony,
    shape, source, star, blue, brown, gold, grass, honey, iris, leaf, mint,
    oat, ochre, paper, peach, pink, plum, red, rose, sky, teal, toast, wood,
)
from scenes import palace, rainbow


def carriage():
    d = line("M11 69 H90 M13 69 Q5 67 9 60", ochre, 6)
    d += oval(50, 45, 35, 28, red) + oval(50, 43, 28, 29, rose)
    d += box(33, 24, 34, 40, pink, 13) + box(37, 27, 26, 25, plum, 9)
    d += line("M50 28 V52 M37 40 H63", paper, 2)
    d += at(crown(), 50, 15, .7)
    for x in (25, 75):
        d += dot(x, 74, 16, brown) + dot(x, 74, 12, gold) + dot(x, 74, 8, paper)
        d += heart(x, 74, .58, red)
    return d


def sticker(key):
    if key == "potionlab:creatures/dragon":
        return source(key) + face(50, 40, .97)
    if ":" in key:
        return source(key)
    if key.startswith(("princess", "mermaid")):
        return girl(key.split("-")[0], "-" in key)
    if key == "palace/pegasus":
        return at(pony(flying=True, royal=True), 100, 0, flip=True)
    if key == "smiling/starfish":
        d = ""
        for a in range(0, 360, 72):
            d += at(oval(0, -18, 13, 29, honey) + dot(0, -36, 4, gold)
                    + dot(0, -26, 2.5, paper), 50, 52, 1, a)
        return d + dot(50, 52, 24, honey) + face(50, 51, 1.05, True)
    if key in ("pony", "pegasus"):
        return pony(key == "pegasus")
    if key == "castle":
        return at(palace(), -70, -17, .20)
    if key == "carriage":
        return carriage()
    if key == "crown":
        return at(crown(), 50, 55, 2.14, -9)
    if key == "slipper":
        return (shape("M9 30 Q18 24 29 33 Q54 71 72 53 Q86 42 95 62 Q89 79 55 74 Q27 53 23 56 L22 75 H14Z", plum)
                + shape("M9 30 Q24 20 41 43 Q59 61 73 50 Q88 44 95 62 Q72 76 51 62 Q35 48 14 45", sky)
                + flower(71, 47, 13, gold, rose) + star(32, 32, 9, paper, 4))
    if key == "wand":
        return (line("M23 86 L63 35", ochre, 10) + line("M21 83 L61 32", gold, 6)
                + line("M52 50 Q31 44 19 57 M52 50 Q66 71 52 85", rose, 6)
                + star(65, 31, 30, gold) + star(65, 31, 17, honey) + heart(65, 32, .82, paper))
    if key == "rainbow":
        return at(rainbow(), 50, 70, .112)
    if key == "cloud":
        return cloud(50, 54, .72) + face(50, 53, 1.28) + star(76, 28, 13, gold)
    if key == "sun":
        return star(50, 50, 47, honey, 12, .76) + dot(50, 50, 33, gold) + face(50, 49, 1.4, True)
    if key == "acorn":
        return (oval(50, 55, 30, 36, toast) + oval(45, 56, 24, 30, wood)
                + line("M49 32 Q45 10 65 8", brown, 8) + box(12, 24, 76, 23, brown, 10)
                + line("M24 33 h20", toast, 5) + face(50, 61, 1.05))
    if key == "pearls":
        return (line("M13 25 Q49 108 87 25", ochre, 4)
                + "".join(dot(14+9*i, 26+39*(1-((i-4)/4)**2), 8, pink) for i in range(9))
                + "".join(dot(14+9*i, 24+39*(1-((i-4)/4)**2), 6, paper) for i in range(9))
                + star(50, 66, 25, gold) + dot(50, 66, 8, rose))
    if key == "polish":
        return (box(38, 6, 24, 45, plum, 7) + box(41, 9, 6, 25, iris, 3)
                + box(23, 41, 54, 52, red, 14) + box(23, 40, 54, 45, rose, 14)
                + heart(50, 64, 1.35, pink) + dot(34, 49, 3, paper))
    if key == "mirror":
        return (line("M19 86 L49 47", ochre, 15) + line("M17 84 L47 45", gold, 10)
                + oval(59, 37, 30, 35, gold, 32) + oval(59, 37, 24, 29, sky, 32)
                + line("M43 39 L63 22 M52 47 L69 32", "BEE6F3", 5)
                + flower(39, 60, 12, rose, paper))
    if key == "perfume":
        return (box(41, 23, 18, 22, ochre, 4) + box(30, 9, 40, 18, iris, 8)
                + oval(50, 64, 38, 30, plum) + oval(48, 61, 35, 27, iris)
                + flower(50, 62, 16, paper, rose) + box(36, 31, 28, 7, gold, 3))
    if key == "hairbrush":
        return (line("M21 84 L64 36", red, 18) + line("M19 82 L62 34", rose, 13)
                + oval(63, 35, 22, 36, rose, 39) + oval(63, 35, 17, 29, oat, 39)
                + at("".join(dot(i*9, j*9, 2.8, toast) for i in (-1,0,1)
                             for j in range(-2,3)), 63, 35, 1, 39))
    if key == "cupcake":
        d = shape("M14 51 H86 L77 90 Q52 96 23 90Z", plum)
        for i in range(5):
            d += line(f"M{26+i*12} 56 L{32+i*9} 85", iris, 7)
        d += box(9, 35, 82, 25, rose, 12) + box(17, 24, 66, 24, pink, 12)
        d += box(32, 15, 36, 21, pink, 10) + dot(49, 15, 10, red)
        d += oval(59, 8, 8, 4, leaf, -32) + face(50, 44, 1)
        return d
    if key == "cake":
        d = oval(50, 84, 47, 8, teal) + oval(50, 81, 47, 7, mint)
        for i in range(2):
            x, y, w = 11+i*12, 53-i*29, 78-i*24
            d += box(x, y, w, 29, honey, 5) + box(x, y+15, w, 7, paper)
            d += box(x-1, y-2, w+2, 12, rose, 5)
            for j in range(5):
                d += dot(x+(j+.5)*w/5, y+8, w/10, rose)
        d += heart(50, 13, 1.1, red)
        return d
    if key == "bubbles":
        d = ""
        for x, y, r, c in [(29, 68, 23, sky), (74, 66, 20, iris), (52, 33, 29, mint)]:
            d += dot(x, y, r, c) + dot(x-7, y-10, 4, paper)
        return d + face(52, 35, .94) + star(83, 15, 10, gold, 4)
    if key == "bathbomb":
        return (dot(50, 50, 42, rose) + shape("M9 43 Q50 77 90 39 Q96 63 74 84 Q23 89 9 43", iris)
                + shape("M9 53 Q56 92 91 45 Q90 60 85 70 Q51 94 14 70Z", mint)
                + star(40, 36, 17, gold) + star(65, 24, 8, paper, 4) + dot(65, 42, 4, pink))
    if key == "cow":
        d = oval(50, 69, 28, 22, paper) + oval(34, 70, 11, 12, cocoa)
        for i in (-1, 1):
            d += oval(50+i*18, 83, 11, 9, cocoa)
            d += oval(50+i*37, 27, 12, 8, brown, i*34)
            d += oval(50+i*20, 18, 7, 13, gold, -i*19)
        d += box(29, 55, 42, 12, red, 6) + dot(50, 69, 7, gold)
        d += oval(50, 37, 34, 27, paper) + oval(65, 31, 14, 17, toast, -31)
        d += face(50, 35, 1.4) + oval(50, 51, 21, 11, pink)
        d += dot(42, 50, 2.5, brown) + dot(58, 50, 2.5, brown)
        return d
    if key == "tractor":
        d = box(15, 16, 44, 47, red, 6) + box(21, 22, 32, 32, "B5E1F2", 3)
        d += box(10, 12, 53, 9, rose, 4) + box(72, 29, 8, 27, cocoa, 4)
        d += box(13, 47, 80, 28, rose, 9) + dot(85, 56, 5, gold)
        for x, y, r in [(28, 68, 23), (77, 74, 16)]:
            d += dot(x, y, r, ink) + dot(x, y, r*.65, gold) + dot(x, y, r*.3, ochre)
        return d
    if key == "hen":
        d = oval(21, 44, 10, 26, rose, -40) + oval(19, 57, 11, 21, red, -50)
        d += line("M35 68 V88 h9 M58 68 V88 h9", ochre, 5)
        d += dot(54, 18, 9, red) + dot(67, 13, 9, red) + dot(78, 22, 8, red)
        d += oval(47, 57, 34, 25, paper) + dot(66, 39, 22, paper)
        d += oval(39, 60, 20, 13, gold, 27) + dot(70, 36, 4, ink)
        return d + shape("M84 38 L99 44 L83 49", honey) + dot(73, 46, 4, rose)
    if key == "sandcastle":
        d = line("M50 11 V43", toast, 4) + shape("M50 9 L74 18 L50 26", rose)
        d += box(30, 36, 40, 49, ochre, 6)
        for x in (9,59):
            d += box(x, 51, 32, 37, gold, 3)
            for j in (0,12,24):
                d += box(x+j, 44, 8, 10, gold, 2)
        d += box(36, 60, 28, 34, toast, 14)
        return d + oval(50, 87, 48, 6, honey) + heart(50, 47, .77, paper)
    if key == "pail":
        return (line("M17 50 C13 -4 87 -4 83 50", teal, 7)
                + shape("M15 37 H85 L75 89 Q50 96 25 89Z", rose)
                + box(11, 33, 78, 13, red, 6) + star(50, 66, 19, gold))
    if key == "shades":
        return (line("M9 39 Q49 28 91 39", red, 9)
                + "".join(dot(x, 51, 23, rose) + dot(x, 51, 18, ink)
                          + line(f"M{x-9} 48 l7 -7", sky, 4) for x in (26,74)))
    if key == "parasol":
        return (line("M50 43 v48", toast, 6)
                + shape("M5 48 Q9 12 50 10 Q91 12 95 48", rose)
                + shape("M35 48 Q35 25 50 10 Q65 25 65 48", paper)
                + dot(50, 10, 4, ochre)
                + "".join(oval(x, 48, 15, 9, paper if x == 50 else rose) for x in (20,50,80)))
    if key == "drink":
        return (line("M60 53 L72 14 H88", teal, 5)
                + dot(31, 28, 19, honey) + dot(31, 28, 14, gold)
                + shape("M19 35 H81 L72 89 H28Z", mint) + box(17, 32, 66, 8, teal, 4)
                + face(50, 58, 1.1) + line("M33 81 H67", teal, 4))
    raise KeyError(key)
