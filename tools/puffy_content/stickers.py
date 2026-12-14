"""Original die-cut designs alongside the game's existing Storybook vector library."""
from art import (
    at, box, cloud, crown, dot, face, flower, girl, heart, line, oval, pony,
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
    raise KeyError(key)
