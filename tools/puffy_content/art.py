"""Flat vector artwork for the PuffyContent asset build. Coordinates are in art units."""
from functools import cache
import json
from math import cos, sin, tau
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
GAMES = ROOT / "App/Resources/Games"
paper, oat, ink, cocoa = "FDF8EE", "F4EBD9", "2E4057", "5B534C"
gold, ochre, honey, peach = "F4CF65", "DB9A43", "F2A45A", "F3B397"
rose, red, pink, berry = "E2857E", "BD5B5E", "F8C9C3", "B2607A"
sky, blue, iris, plum = "74B3E0", "4E8EC0", "8E9ED6", "6B7BB5"
mint, teal, leaf, grass = "8EC7BA", "468E87", "67946A", "8CB88E"
wood, toast, brown = "C99B72", "A97A52", "83533F"


def oval(x, y, a, b, c, angle=0):
    return (f'<ellipse cx="{x}" cy="{y}" rx="{a}" ry="{b}" fill="#{c}" '
            f'transform="rotate({angle} {x} {y})"/>')


def dot(x, y, r, c):
    return oval(x, y, r, r, c)


def box(x, y, w, h, c, r=0):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="#{c}"/>'


def shape(d, c):
    return f'<path d="{d}" fill="#{c}"/>'


def line(d, c, w):
    return (f'<path d="{d}" fill="none" stroke="#{c}" stroke-width="{w}" '
            'stroke-linejoin="round" stroke-linecap="round"/>')


def at(d, x, y, s=1, angle=0, flip=False):
    return f'<g transform="translate({x} {y}) rotate({angle}) scale({-s if flip else s} {s})">{d}</g>'


def heart(x, y, s, c):
    return at(shape("M0 10 C-23 -4 -6 -16 0 -6 C6 -16 23 -4 0 10", c), x, y, s)


def star(x, y, r, c, n=5, waist=.53):
    points = []
    for i in range(n * 2):
        a, b = tau * i / (n * 2), (r * waist if i % 2 else r)
        points.append(f"{x+b*sin(a):.2f} {y-b*cos(a):.2f}")
    return shape("M" + "L".join(points) + "Z", c)


def flower(x, y, r, c, center=gold):
    return "".join(dot(x + .57*r*sin(i*tau/5), y - .57*r*cos(i*tau/5), .47*r, c)
                   for i in range(5)) + dot(x, y, .38*r, center)


def cloud(x, y, s, c=paper):
    return at(box(-64, -4, 128, 25, c, 13) + dot(-25, -4, 22, c)
              + dot(4, -12, 30, c) + dot(32, -2, 19, c), x, y, s)


@cache
def collection(game):
    return json.loads((GAMES / "Storybook" / f"storybook-{game}.json").read_text())["items"]


def source(name):
    """Use the same local Storybook vector parts as the other games, fitted by ink bounds."""
    game, key = name.split(":", 1)
    item = collection(game)[key]
    x, y, w, h = item.get("ink") or item.get("artRect") or [0, 0, *item["art"]]
    body = "".join(f'<path d="{p["d"]}" fill="{p["fill"]}" opacity="{p.get("opacity",1)}"/>'
                   for p in item["parts"] if p.get("fill"))
    return at(at(body, -x-w/2, -y-h/2), 50, 50, 94/max(w, h))


def face(x, y, s=1, smile=False):
    d = ""
    for i in (-1, 1):
        d += oval(i*14, 5, 4, 2.3, rose)
        if smile:
            d += line(f"M{i*10-3} 0 q3 -5 6 0", ink, 2)
        else:
            d += oval(i*10, 0, 2.7, 3.7, ink) + dot(i*10-.7, -1, .8, paper)
    return at(d + line("M-3 5 Q0 9 3 5", ink, 1.8), x, y, s)


def crown():
    d = shape("M-19 -7 L-10 -1 0 -13 10 -1 19 -7 16 9 -16 9Z", gold)
    d += box(-17, 6, 34, 5, ochre, 2) + heart(0, 1, .43, red)
    for x in (-18, 0, 18):
        d += dot(x, -13 if x == 0 else -7, 2.5, honey)
    return d


def girl(kind, sister=False):
    """Draw a smiling child with a shaped skirt, wings or curled fish tail."""
    mer = kind == "mermaid"
    skin, hair, shine = ("B97954", "5A3C40", "865357") if sister else ("F7CCAA", "A95142", "D97652")
    main, shade, trim = (iris, plum, "DDE4FF") if sister else (rose, red, "FFE1D4")
    if mer:
        main, shade, trim = (sky, blue, "CBE8FA") if sister else (mint, teal, "D9F5E8")
        hair, shine = ("504468", "776590") if sister else ("AC5262", "DF7383")
    d = shape("M24 38 Q19 4 52 11 C87 11 71 49 88 57 Q90 69 70 70 L29 70 Q5 69 13 56 Q22 54 24 38", hair)
    if sister:
        for i in range(7):
            d += dot(50+25*cos(i*tau/7), 37+22*sin(i*tau/7), 11, hair)
    if mer:
        d += shape("M38 65 C32 100 74 104 79 78 Q71 86 62 69Z", shade)
        d += shape("M39 66 C39 88 63 98 78 77 Q66 81 60 66Z", main)
        d += shape("M76 80 Q64 72 72 63 Q77 68 78 74 Q85 59 99 65 Q96 83 76 80", main)
        d += line("M44 74 q3 4 6 0 q3 4 6 0 M52 82 q3 4 6 0 q3 4 6 0", trim, 2)
    else:
        d += oval(50, 88, 32, 6, shade)
        d += shape("M39 62 Q23 67 14 86 Q50 97 86 86 Q78 68 61 62Z", main)
        d += shape("M47 62 Q45 74 30 89 Q50 93 70 89 Q55 74 53 62Z", trim)
        d += line("M21 80 Q29 90 39 81 Q50 92 61 81 Q71 90 79 80", gold, 2)
        for x in (22, 39, 61, 78):
            d += dot(x, 80, 2, paper)
    d += line("M39 55 Q25 66 16 53 M61 55 Q73 60 85 43", skin, 7)
    for x in (37, 63):
        d += dot(x, 56, 7, trim)
    d += box(38, 48, 24, 21, main, 7) + box(38, 64, 24, 4, gold, 2) + heart(50, 64, .52, shade)
    d += oval(50, 36, 24, 20, skin) + face(50, 39, 1.06, sister)
    d += shape("M23 38 Q16 11 47 10 Q79 8 76 36 Q66 36 56 23 Q46 34 23 38", hair)
    d += line("M31 26 Q35 18 46 18", shine, 4)
    if mer:
        d += star(68, 23, 11, gold) + dot(68, 23, 3, paper) + flower(31, 24, 6, pink)
    else:
        d += at(crown(), 52, 12, .78, 8 if sister else -7)
    return d


def pony(flying=False, royal=False):
    coat, shadow = ("F8DADE", "E7ACB9") if flying else ("FFFBEE", "E9D7C2")
    mane, curl = (iris, plum) if flying else (rose, red)
    if royal:
        coat, shadow, mane, curl = "E6F3FF", "ABCBE4", honey, ochre
    d = shape("M69 56 C83 37 99 56 96 74 Q87 70 78 84 Q68 86 70 80 Q82 68 69 63", curl)
    d += line("M74 58 Q90 46 92 67", gold, 5) + line("M75 60 Q86 55 86 67 L80 75", mint, 5)
    for x in (42, 69, 33, 58):
        y = 82 if x in (42, 69) else 88
        d += box(x, 63, 11, y-61, shadow if y == 82 else coat, 5) + box(x, y-4, 11, 7, curl, 3)
    d += oval(55, 61, 25, 16, coat) + oval(41, 52, 15, 20, coat)
    d += shape("M36 24 C57 13 63 36 59 45 Q55 55 66 54 Q54 68 45 56 L35 36Z", curl)
    d += shape("M30 28 L21 6 Q22 2 25 4 L40 23Z", gold) + line("M26 16 l5 -3 M28 22 l7 -4", ochre, 2)
    d += shape("M37 26 Q43 8 49 12 Q54 21 47 31", coat)
    d += shape("M40 23 Q20 18 17 36 L6 48 Q2 66 26 61 Q54 55 49 34Z", coat)
    d += oval(17, 52, 12, 9, pink, -15) + dot(11, 50, 1.7, brown)
    d += line("M16 57 q4 1 6 -3", brown, 1.7) + oval(32, 41, 3.5, 4.5, ink) + dot(31, 40, 1.2, paper)
    d += oval(36, 48, 5, 2.5, rose) + shape("M44 24 Q29 13 16 29 Q12 35 9 30 Q10 44 29 34 Q39 27 44 24", mane)
    d += at(crown(), 47, 17, .63, 17) if royal else flower(46, 30, 6, gold, paper)
    if flying:
        d += shape("M52 56 Q62 29 84 26 Q82 35 77 39 Q88 36 85 41 Q80 57 52 56", paper)
        d += line("M59 52 L74 42", sky, 3)
    d += star(67, 62, 7, gold, 4) + dot(61, 57, 2, mane)
    return d
