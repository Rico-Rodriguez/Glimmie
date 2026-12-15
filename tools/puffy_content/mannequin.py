"""Crisp Bluey picture-book Puffy dress-up princesses, royal courts, unicorn, and glossy vinyl wearables.

Run python3 -B tools/puffy_content/mannequin.py to regenerate both mannequin
scenes, their wearables, and their entries in the native catalog.
"""
import json
if __package__:
    from .art import at, box, dot, face, flower, heart, line, oval, shape, star
    from .vinyl import apply_puffy_vinyl
else:
    from art import at, box, dot, face, flower, heart, line, oval, shape, star
    from vinyl import apply_puffy_vinyl

ORDER = (
    ("rose-gown", "Petal ballroom gown", 580, 548, .40),
    ("star-gown", "Star messenger dress", 580, 548, .40),
    ("sun-tiara", "Sun tiara", 580, 201, .18),
    ("moon-tiara", "Moon tiara", 580, 201, .18),
    ("petal-braids", "Flower braids", 580, 309, .36),
    ("cloud-curls", "Cloud curls", 580, 309, .36),
    ("bow-slippers", "Bow slippers", 580, 708, .20),
    ("star-slippers", "Star slippers", 580, 708, .20),
    ("tulip-wand", "Tulip wand", 745, 469, .26),
    ("comet-wand", "Comet wand", 745, 469, .26),
    ("heart-pendant", "Heart necklace", 580, 411, .14),
    ("pearl-pendant", "Pearl necklace", 580, 411, .14),
    ("pegasus-friend", "Winged unicorn friend", 955, 620, .28),
    ("glass-carriage", "Royal carriage", 265, 655, .26),
    ("rose-bouquet", "Wrapped rose bouquet", 145, 590, .16),
    ("velvet-bow", "Velvet ribbon bow", 330, 439, .13),
    ("palace-cat", "Palace kitten", 845, 697, .18),
    ("love-letter", "Royal invitation", 300, 728, .15),
    ("gem-brooch", "Jeweled brooch", 401, 514, .12),
    ("royal-cake", "Celebration cake", 155, 682, .18),
)


def unicorn(moon):
    """Crisp Bluey-storybook Unicorn companion with glossy mane & sparkling horn."""
    coat, shade, mane, light, accent = (
        ("FAF0FF", "D8C2EB", "8F56D9", "C59BFF", "FFE066")
        if moon else
        ("FFFFFF", "F0D8D8", "F04B96", "FF97C9", "FFD44D")
    )
    ink = "4D2F59"
    d = oval(63, 98, 49, 7, "684D8C" if moon else "A85B73")
    # Flowing multi-strand tail
    d += shape("M80 48 Q114 22 119 56 Q115 86 96 84 Q105 71 95 66 L80 66 Z", mane)
    d += line("M89 50 Q111 36 108 60 Q106 70 101 73", light, 5)
    d += line("M92 56 Q106 52 103 68", accent, 3)
    # Legs with shiny hooves
    for x, y, c in ((49, 93, shade), (86, 92, shade), (44, 97, coat), (79, 99, coat)):
        d += box(x, y - 33, 11, 31, c, 5) + box(x - 1, y - 7, 13, 9, mane, 4)
    # Body & chest
    d += oval(66, 63, 33, 20, coat) + oval(39, 56, 19, 27, coat)
    # Flowing rainbow-touched mane
    d += shape("M31 32 Q59 15 62 42 Q69 65 76 70 Q53 75 48 58 L35 42 Z", mane)
    d += line("M45 32 Q55 36 56 47 Q57 59 66 64", light, 4.5)
    d += line("M49 38 Q56 43 59 54", accent, 2.5)
    # Golden spiral unicorn horn
    d += shape("M29 29 L24 3 Q26 -1 30 3 L41 26 Z", "FFC93D")
    d += line("M27 12 L34 10 M29 19 L37 16", "C98229", 2.0)
    # Ear, head, rosy snout & sparkling eye
    d += shape("M39 28 Q46 10 55 15 Q57 23 48 35 Z", coat) + shape("M43 24 Q47 16 51 19 Q51 24 47 29 Z", light)
    d += shape("M36 28 Q16 23 14 38 L7 50 Q8 64 24 61 Q52 59 49 38 Z", coat)
    d += shape("M8 46 Q21 49 27 56 Q18 64 10 57 Z", "FFD6E7" if not moon else "E3C8F7")
    d += dot(30, 40, 3.6, ink) + dot(29, 38.5, 1.3, "FFFFFF")
    d += oval(33, 49, 5.5, 3.0, "FF7EB6")
    d += star(68, 62, 9.5, accent, 4, .40) + dot(68, 62, 2.0, "FFFFFF")
    return d


def storybook_face(cx, cy, cheek="FF84A8", mouth="9C3B5B", eye="2F2442"):
    """Expressive, joyful Bluey picture-book princess face."""
    d = ""
    for sx in (-1, 1):
        ex = cx + sx * 33
        # Warm expressive eyebrows
        d += line(f"M{ex - 11} {cy - 18} Q{ex} {cy - 25} {ex + 11} {cy - 18}", "59394A", 4.5)
        # Bright sparkling storybook eyes with double catchlights
        d += oval(ex, cy + 2, 10, 12.5, eye)
        d += dot(ex - 3.5, cy - 2.5, 3.6, "FFFFFF")
        d += dot(ex + 3.0, cy + 5.0, 1.8, "FFFFFF")
        # Soft curved lashes
        d += line(f"M{ex + sx * 8} {cy - 5} q{sx * 6} -4 {sx * 9} -2", eye, 3.2)
        # Rosy storybook cheeks
        d += oval(cx + sx * 53, cy + 20, 15, 8.5, cheek)
    # Cute tiny nose
    d += oval(cx, cy + 16, 4.5, 3.2, "D69182")
    # Sweet joyful smile
    d += shape(f"M{cx - 17} {cy + 27} Q{cx} {cy + 43} {cx + 17} {cy + 27} Q{cx} {cy + 50} {cx - 17} {cy + 27} Z", mouth)
    d += line(f"M{cx - 13} {cy + 29} Q{cx} {cy + 36} {cx + 13} {cy + 29}", "FFF7F0", 3.2)
    return d


def mannequin(moon, shadow=True):
    """Crisp Bluey picture-book princess doll base registered to exact canonical anchors."""
    skin, tone = ("C6866B", "A96A55") if moon else ("FFD2B8", "E4A58C")
    tunic, tunic_hi, seam = ("7C8CE0", "A9B7FA", "5564B8") if moon else ("FF8DC2", "FFB5D8", "D85692")
    hair_ink, hair_high = ("3C2F57", "6F5796") if moon else ("7A483B", "B8755C")
    d = oval(579, 732, 114, 18, "7C5B9E" if moon else "B8637F") if shadow else ""
    # Legs & feet
    d += line("M539 599 L538 688 M620 599 L621 688", skin, 34)
    d += oval(533, 697, 29, 13, skin) + oval(626, 697, 29, 13, skin)
    # Arms & hands (open welcoming pose, right hand ready to hold wand at 745,469!)
    d += line("M514 416 Q482 453 454 475 M645 416 Q688 467 725 477", skin, 26)
    d += oval(451, 476, 18, 13, skin) + oval(727, 477, 17, 13, skin)
    # Neck
    d += box(555, 344, 51, 67, tone, 21)
    # Crisp starter dress-up tunic
    d += shape("M530 383 Q550 394 580 395 Q608 395 633 382 Q654 411 634 489 Q660 546 654 608 Q582 630 505 606 Q504 547 529 485 Q510 416 530 383 Z", tunic)
    d += shape("M550 486 Q580 495 612 486 Q632 548 626 594 Q580 608 534 594 Q530 546 550 486 Z", tunic_hi)
    d += line("M522 481 Q580 494 639 481 M517 597 Q578 614 643 597", seam, 6)
    d += heart(580, 444, 0.72, "FFFFFF")
    # Ears & crisp expressive head
    d += oval(484, 302, 13, 25, tone) + oval(676, 302, 13, 25, tone)
    d += oval(580, 287, 98, 95, skin)
    # Starter cropped hair cap (cleanly sits under all 3 full hairstyle stickers!)
    d += shape("M486 296 Q468 262 491 223 Q517 184 573 186 Q624 183 660 218 Q693 246 677 296 L666 290 Q666 250 629 233 Q597 226 578 210 Q553 238 519 245 Q498 260 495 294 Z", hair_ink)
    d += line("M509 231 Q534 207 559 206 M612 205 Q647 219 664 241", hair_high, 8)
    d += oval(493, 271, 5, 15, hair_high, 22) + oval(664, 272, 5, 13, hair_high, -19)
    d += storybook_face(580, 297, cheek="E87C98" if moon else "FF8AA8")
    return d


def court_interior(moon, rose_theme=False):
    """Lush vibrant royal dressing boudoir (Sun Gold-Berry / Moon Royal Amethyst / Rose Salon Closet)."""
    if moon:
        wall_top, wall_bot, panel, wallshade = "3D3270", "5F4A99", "6D56AD", "2C2356"
        trim, drape, fold, light = "FFD86B", "7E3BB0", "4E2378", "B66EE6"
        sky_top, sky_bot, lawn, floor_top, floor_bot = "263370", "6756A6", "3C8C82", "B97E62", "945B49"
        rug, ruglight = "72329E", "B45ED6"
    elif rose_theme:
        wall_top, wall_bot, panel, wallshade = "A83B92", "D95FB2", "E67AC4", "78246A"
        trim, drape, fold, light = "FFD45A", "D92B7A", "9C1A58", "FF70B2"
        sky_top, sky_bot, lawn, floor_top, floor_bot = "5EC7F5", "CBEFFA", "4CB86B", "E59655", "C4753A"
        rug, ruglight = "B63596", "F066C4"
    else:
        wall_top, wall_bot, panel, wallshade = "B84478", "DF6C8D", "EE85A0", "852B56"
        trim, drape, fold, light = "FFD25A", "C82B6B", "8E1A4E", "F76BA0"
        sky_top, sky_bot, lawn, floor_top, floor_bot = "4EB9F0", "BAEBFB", "4EB36C", "E08B52", "BC6B3A"
        rug, ruglight = "C62C6E", "F6639C"

    defs = f"""
    <defs>
      <linearGradient id="cwall" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0%" stop-color="#{wall_top}"/>
        <stop offset="100%" stop-color="#{wall_bot}"/>
      </linearGradient>
      <linearGradient id="csky" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0%" stop-color="#{sky_top}"/>
        <stop offset="100%" stop-color="#{sky_bot}"/>
      </linearGradient>
      <linearGradient id="cfloor" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0%" stop-color="#{floor_top}"/>
        <stop offset="100%" stop-color="#{floor_bot}"/>
      </linearGradient>
    </defs>
    """
    d = defs
    d += '<rect x="0" y="0" width="1200" height="565" fill="url(#cwall)"/>'
    # Ornate wainscoting panels with golden star motifs
    for x in range(28, 1200, 128):
        d += box(x, 38, 108, 496, wallshade, 18) + box(x + 6, 44, 96, 484, panel, 14)
        for y in (84, 198, 312, 426):
            d += star(x + 54, y, 16, wall_bot, 4, .36)
    d += box(0, 0, 1200, 26, wallshade) + box(0, 24, 1200, 12, trim)

    # Grand recessed palace arched window overlooking garden & castle spires
    d += shape("M238 558 V317 C238 192 374 102 600 46 C826 102 962 192 962 317 V558 Z", wallshade)
    d += shape("M250 552 V314 C250 201 398 111 600 58 C802 111 950 201 950 314 V552 Z", trim)
    d += '<path d="M270 546 V319 C270 218 412 135 600 81 C789 135 930 218 930 319 V546 Z" fill="url(#csky)"/>'
    # Glowing sun/moon & twinkling stars in window
    if moon:
        d += shape("M808 172 A52 52 0 1 0 842 254 A40 40 0 1 1 808 172 Z", "FFF09A")
        for x, y, r in [(346, 279, 12), (462, 205, 13), (560, 141, 10), (685, 170, 13), (857, 284, 10)]:
            d += star(x, y, r, "FFF5B8", 4, .38)
    else:
        d += dot(796, 224, 54, "FFE782")
        d += oval(382, 232, 54, 16, "FFFFFF") + oval(364, 222, 28, 18, "FFFFFF") + oval(396, 220, 32, 20, "FFFFFF")
        d += oval(668, 172, 46, 14, "FFFFFF") + oval(682, 164, 26, 16, "FFFFFF")
    # Lush garden hills outside window
    d += shape("M270 402 Q410 326 577 398 Q751 320 930 378 V546 H270 Z", lawn)
    d += shape("M270 450 Q443 392 632 454 Q773 394 930 422 V546 H270 Z", "2E6F64" if moon else "358E58")
    for x, y in [(302, 446), (364, 432), (418, 460), (788, 440), (856, 426), (908, 454)]:
        d += oval(x - 24, y - 16, 48, 28, lawn) + flower(x, y, 13, "FF6CA3", trim)
    d += line("M274 356 H926 M432 158 V544 M770 158 V544", trim, 7)
    d += box(228, 538, 744, 27, wallshade, 9) + box(236, 538, 728, 14, trim, 5)

    # Rich velvet swagged valance & heavy draped palace curtains with gold tiebacks
    d += shape("M174 20 H1026 L978 110 Q898 68 821 106 Q732 154 602 126 Q467 154 372 106 Q286 68 222 112 Z", fold)
    d += shape("M188 21 H1012 L976 86 Q870 59 805 97 Q726 126 601 106 Q478 127 393 96 Q322 65 224 89 Z", drape)
    d += line("M218 81 Q309 61 394 91 Q478 119 602 102 Q734 122 810 91 Q905 58 982 81", trim, 7)
    for x, k in [(208, 1), (991, -1)]:
        d += at(
            f'<g transform="scale({k},1)">'
            + shape("M-124 44 Q-58 52 38 38 Q6 201 15 291 Q25 378 76 472 Q-14 510 -124 470 Z", fold)
            + shape("M-106 48 Q-47 62 27 44 Q-3 201 7 291 Q13 384 56 467 Q-22 487 -109 460 Z", drape)
            + shape("M-84 67 L-52 61 Q-63 203 -45 292 Q-40 372 -9 462 L-42 465 Q-70 370 -77 283 Q-93 210 -84 67 Z", light)
            + line("M-114 300 Q-42 324 9 300", trim, 12)
            + line("M-9 309 Q-3 342 22 355", trim, 8) + dot(23, 357, 10, trim) + "</g>",
            x, 0,
        )

    # Warm wood parquet floor + royal crimson/violet carpet with gold embroidery
    d += '<rect x="0" y="558" width="1200" height="342" fill="url(#cfloor)"/>'
    for y in range(590, 901, 58):
        d += line(f"M0 {y} H1200", wallshade, 3)
        for x in range(58 if (y // 58) % 2 else 4, 1200, 112):
            d += line(f"M{x} {y} l-17 58", wallshade, 3)
    d += shape("M412 578 H788 L1002 900 H218 Z", wallshade) + shape("M426 584 H774 L978 900 H242 Z", rug)
    d += line("M446 587 L278 896 M754 587 L942 896", trim, 7)
    d += oval(594, 718, 298, 60, ruglight)
    for x in (358, 434, 754, 830):
        for y in (706, 808, 866):
            d += star(x, y, 14, trim, 4, .44)

    # Ornate side vanity tables with overflowing rose bouquets
    for x in (112, 1090):
        d += oval(x, 726, 82, 18, wallshade)
        d += box(x - 51, 583, 16, 139, wallshade, 5) + box(x + 34, 583, 16, 139, wallshade, 5)
        d += box(x - 64, 586, 128, 21, trim, 9) + box(x - 57, 606, 114, 42, fold, 10)
        d += line(f"M{x - 45} 618 h90", light, 4) + dot(x, 629, 7, trim)
        d += box(x - 24, 552, 48, 36, "46A876", 14) + flower(x - 16, 550, 17, "FF7EB6", trim)
        d += flower(x + 2, 524, 21, "FF4B8E", trim) + flower(x + 23, 545, 17, "FFF0A6", trim)

    # Scattered golden rosettes on the floor
    for x, y in ((48, 808), (146, 842), (215, 771), (1000, 831), (1091, 786), (1164, 856)):
        d += oval(x - 23, y + 8, 46, 9, wallshade) + flower(x, y, 16, ruglight, trim) + dot(x, y, 4.5, trim)
    return d


def scene(moon):
    return court_interior(moon) + at(unicorn(moon), 795, 464, 3.06, -2 if moon else 0) + mannequin(moon)


def dress(which, moon):
    """Vibrant royal ballgowns with puffed sleeves, layered petal overskirts, satin sashes & pearl hems."""
    if moon:
        colors = ("6A2E9C", "A95BE8", "DEB2FF", "FFF2B2") if which == 0 else ("265CA8", "4D9BF0", "9ED5FF", "FFF2B2")
    else:
        colors = ("C92972", "FF5EA3", "FFB3D7", "FFE47A") if which == 0 else ("1D8A8C", "3EC9B8", "A4F5E4", "FFE47A")
    shade, main, light, silk = colors
    if which == 0:
        d = shape("M518 393 Q542 394 580 415 Q620 397 639 392 Q651 423 630 483 Q669 516 738 657 Q682 699 582 695 Q480 701 422 657 Q485 522 529 483 Q511 432 518 393 Z", shade)
        d += shape("M526 402 Q550 408 581 426 Q616 408 634 403 Q637 442 620 485 Q664 535 721 651 Q666 686 582 681 Q501 684 439 651 Q499 525 541 485 Q526 443 526 402 Z", main)
        # Center satin underskirt panel + scalloped petal peplum overskirt
        d += shape("M558 490 Q534 550 487 646 Q538 671 580 635 Q620 676 673 647 Q629 561 605 489 Z", light)
        d += shape("M526 482 Q552 496 580 492 Q608 496 634 482 Q658 518 672 544 Q640 562 612 536 Q596 562 580 540 Q564 562 548 536 Q520 562 488 544 Q504 518 526 482 Z", main)
        d += line("M492 542 Q520 558 548 534 Q564 558 580 538 Q596 558 612 534 Q640 558 668 542", silk, 5.5)
        # Puff princess sleeves with satin cuffs
        d += shape("M519 396 Q546 390 557 420 Q536 426 516 449 Q494 445 501 423 Q507 407 519 396 Z", light)
        d += shape("M642 396 Q615 390 604 420 Q625 426 645 449 Q667 445 660 423 Q654 407 642 396 Z", light)
        d += line("M453 650 Q485 677 524 665 Q555 689 581 671 Q611 691 640 663 Q679 673 708 651", silk, 8)
        for px in (484, 524, 581, 639, 678):
            d += dot(px, 668 if px == 581 else 662, 5.5, "FFFFFF")
    else:
        d = shape("M535 395 L580 420 L625 395 Q653 413 630 476 L694 613 L672 646 L642 627 L613 664 L581 643 L551 664 L520 627 L484 647 L466 612 L530 476 Q508 418 535 395 Z", shade)
        d += shape("M537 406 L581 433 L622 406 Q635 434 618 477 L681 612 L666 629 L641 612 L611 646 L581 625 L551 646 L522 610 L495 628 L480 613 L542 477 Q525 433 537 406 Z", main)
        d += shape("M548 478 Q540 539 514 610 L549 626 L581 602 L614 626 L650 610 Q619 541 612 479 Z", light)
        # Starlight cap sleeves + tiered waist overskirt
        d += shape("M526 398 Q544 394 550 420 Q531 426 516 440 Q506 426 526 398 Z", light)
        d += shape("M634 398 Q616 394 610 420 Q629 426 644 440 Q654 426 634 398 Z", light)
        d += shape("M530 478 L581 492 L630 478 L656 526 L615 514 L581 536 L546 514 L506 526 Z", main)
        d += line("M508 524 L546 513 L581 534 L615 513 L654 524", silk, 5)
        d += line("M503 592 L532 608 L553 618 L581 594 L612 618 L635 606 L660 592", silk, 6)
    d += line("M534 478 Q581 493 626 478", silk, 11)
    d += star(581, 482, 13, "FFD24D", 4, .42) + dot(581, 482, 4, "FFFFFF")
    for x, y in ((535, 588), (624, 594), (580, 616)):
        d += star(x, y, 8.5, silk, 4, .42) if moon else heart(x, y, .76, silk)
    return d


def crown(which, moon):
    trim, gold, gem = ("5E4BA8", "E8DBFF", "FF63B4") if moon else ("C98229", "FFD44D", "FF4993")
    if which == 0:
        d = shape("M507 226 L501 176 L540 195 L580 151 L620 195 L659 176 L651 228 Q580 213 507 226 Z", trim)
        d += shape("M514 218 L510 188 L540 204 L581 163 L620 204 L650 189 L645 219 Q580 207 514 218 Z", gold)
        for x, y in ((505, 177), (580, 152), (655, 177)):
            d += dot(x, y, 7, gold) + dot(x - 1, y - 2, 2.5, "FFFFFF")
        d += heart(581, 202, .92, gem)
    else:
        d = shape("M505 229 Q507 194 559 183 Q569 162 581 153 Q605 164 607 183 Q653 196 655 229 Q580 216 505 229 Z", trim)
        d += shape("M512 221 Q522 194 566 191 Q567 173 583 163 Q594 171 599 192 Q637 197 647 221 Q580 211 512 221 Z", gold)
        d += shape("M587 178 Q572 189 589 203 Q574 210 568 196 Q565 181 587 178 Z", gem)
        d += star(549, 208, 9, gem, 4, .36) + star(616, 208, 9, gem, 4, .36)
    return d


def hair(which, moon):
    hair_c, shine = ("3B2E66", "7E63BA") if moon else ("9C523B", "DF8B5F")
    if which == 0:
        d = shape("M457 381 Q442 352 453 308 Q456 231 500 199 Q535 172 583 176 Q651 177 688 221 Q715 255 709 314 Q719 356 701 392 Q690 417 663 429 Q652 412 659 388 Q685 361 682 327 Q686 284 663 261 Q617 256 575 225 Q548 251 498 268 Q479 309 485 339 Q488 365 508 385 Q514 410 498 431 Q469 415 457 381 Z", hair_c)
        d += line("M463 302 Q466 253 500 224 Q519 209 538 207 M673 222 Q698 249 700 290", shine, 9)
        d += line("M470 340 Q491 348 479 368 Q465 390 498 405 M690 338 Q670 355 685 374 Q690 391 670 406", shine, 8)
        d += flower(483, 398, 14, "FF6CA3", "FFD754") + flower(677, 400, 14, "FF6CA3", "FFD754")
    else:
        d = shape("M465 311 Q446 295 459 267 Q442 243 471 220 Q469 195 500 191 Q525 168 558 177 Q579 163 601 179 Q630 170 659 195 Q690 194 695 221 Q722 233 707 263 Q720 289 694 306 Q712 327 688 349 Q708 379 681 396 Q679 420 655 424 Q645 398 654 376 Q683 342 677 304 Q679 275 657 252 Q620 256 592 230 Q541 250 503 253 Q477 276 483 307 Q475 340 501 375 Q516 397 502 424 Q473 424 468 398 Q443 385 458 356 Q442 338 465 311 Z", hair_c)
        for x, y in ((481, 228), (518, 204), (605, 197), (670, 222), (475, 375), (683, 372)):
            d += line(f"M{x - 8} {y + 4} q8 -13 17 -9", shine, 7)
        d += star(496, 236, 12, "FFD754", 4, .4) + star(669, 242, 12, "FFD754", 4, .4)
    return d


def shoes(which, moon):
    """Adorable sculpted Cinderella / Mary-Jane princess slippers with ankle straps, bows & sparkle gems."""
    if moon:
        sole, upper, hi, ribbon = ("4F2985", "9A5CE6", "D6B2FF", "FFE27A") if which == 0 else ("26569E", "589CF0", "B5DBFF", "FFE27A")
    else:
        sole, upper, hi, ribbon = ("B0246A", "FF5AA3", "FFB8D8", "FFE27A") if which == 0 else ("1F8287", "42C9B8", "B3F5E8", "FFE27A")
    # Delicate draped satin ribbon linking the pair into one cohesive puffy die-cut sticker
    d = line("M560 704 Q580 715 600 704", ribbon, 6)
    for x, k in ((532, -1), (628, 1)):
        # Sculpted slipper silhouette: rounded toe pointing outward, dainty heel arch inward
        d += shape(
            f"M{x - k * 24} 680 Q{x - k * 6} 676 {x + k * 6} 688 Q{x + k * 26} 689 {x + k * 36} 703 "
            f"Q{x + k * 37} 722 {x + k * 14} 724 L{x - k * 12} 723 Q{x - k * 28} 722 {x - k * 29} 706 Z",
            sole,
        )
        d += shape(
            f"M{x - k * 20} 684 Q{x - k * 5} 681 {x + k * 6} 691 Q{x + k * 24} 692 {x + k * 31} 704 "
            f"Q{x + k * 31} 716 {x + k * 13} 718 L{x - k * 11} 717 Q{x - k * 24} 716 {x - k * 24} 704 Z",
            upper,
        )
        # Inner cream insole peek + glossy Mary-Jane strap
        d += oval(x - k * 8, 692, 11, 6, "FFF4EC", k * 10)
        d += line(f"M{x - k * 19} 691 Q{x - k * 5} 683 {x + k * 7} 693", ribbon, 5.5)
        # Glossy toe highlight arc
        d += line(f"M{x + k * 14} 698 Q{x + k * 23} 701 {x + k * 26} 708", hi, 4)
        # Cute bow / star emblem right on the slipper vamp
        if which == 0:
            d += oval(x + k * 10, 697, 8, 5, ribbon, -22 * k) + oval(x + k * 18, 697, 8, 5, ribbon, 22 * k)
            d += heart(x + k * 14, 698, .62, "FFFFFF")
        else:
            d += star(x + k * 14, 699, 11.5, ribbon, 4, .44) + dot(x + k * 14, 699, 3, "FFFFFF")
    return d


def wand(which, moon):
    d = line("M697 550 L778 421", "9E6340", 14) + line("M700 546 L778 425", "FFD45A", 7)
    d += line("M722 507 Q738 515 746 526 M724 502 Q753 497 767 497", "9E62EB" if moon else "FF5EA3", 10)
    if which == 0:
        d += shape("M755 426 L749 379 L772 395 L786 370 L795 398 L819 386 Q814 444 781 447 Q761 446 755 426 Z", "8B3CC9" if moon else "D9307A")
        d += shape("M760 420 L758 392 L773 408 L786 384 L791 411 L811 398 Q804 441 782 441 Q766 441 760 420 Z", "DDA6FF" if moon else "FF93C4")
    else:
        d += star(784, 411, 40, "C97C24", 5, .57)
        d += star(784, 409, 34, "FFD84D", 5, .55) + star(784, 410, 14, "FFFCE0", 4, .42)
    return d


def necklace(which, moon):
    d = line("M531 382 Q539 420 579 436 Q625 420 630 382", "B5752A", 8)
    d += line("M531 382 Q539 420 579 436 Q625 420 630 382", "FFD654", 4.5)
    if which == 0:
        d += heart(580, 442, 1.40, "8A2E9C" if moon else "C9286E") + heart(580, 440, .98, "FF7EC9")
    else:
        for x, y in ((549, 417), (563, 426), (596, 426), (610, 417)):
            d += dot(x, y, 7, "A5D8FF" if moon else "FFD4EB") + dot(x - 1, y - 2, 2.2, "FFFFFF")
        if moon:
            d += star(580, 442, 17, "7B4BD1", 4, .56) + star(580, 441, 12, "DEC7FF", 4, .56)
        else:
            d += dot(580, 443, 14, "56B8E8") + dot(580, 440, 11, "B3F0FF") + dot(577, 437, 3.5, "FFFFFF")
    return d


DRAW = (dress, crown, hair, shoes, wand, necklace)
BOARDS = (("sun-court", "Sun Court Dressing Room", "D1438B"), ("moon-court", "Moon Court Dressing Room", "6B44A8"))


def decoration(index, moon):
    pink, blue, gold = ("C46BE8", "5EA6F0", "FFD44D") if moon else ("FF5CA2", "49C6E5", "FFD44D")
    ivory, ink = "FFFDF5", "533466"
    if index == 12:
        d = at(unicorn(moon), 5, 8, .79)
        return d + shape("M54 57 Q51 22 84 19 Q91 32 80 42 Q92 42 91 50 Q82 63 54 66 Z", pink) + line("M59 56 Q69 44 81 36 M66 60 L82 50", ivory, 3)
    if index == 13:
        d = oval(50, 52, 36, 26, ink) + oval(50, 49, 32, 26, blue) + oval(51, 48, 20, 19, ivory)
        return d + line("M51 29 v37 M35 49 h32", gold, 3) + heart(51, 51, .56, pink) + oval(27, 74, 15, 15, ink) + oval(74, 74, 15, 15, ink) + dot(27, 74, 8, gold) + dot(74, 74, 8, gold) + star(50, 20, 8, gold, 4, .42)
    if index == 14:
        d = shape("M19 40 L81 37 L62 78 L46 89 L37 73 Z", blue) + shape("M24 49 L72 43 L60 72 L44 77 Z", ivory)
        return d + flower(35, 34, 15, pink, gold) + flower(54, 25, 14, pink, gold) + flower(68, 38, 14, pink, gold) + line("M34 64 Q51 62 65 69", gold, 6)
    if index == 15:
        d = shape("M47 43 Q12 17 12 36 L16 58 Q18 72 47 55 Q38 69 33 83 L49 78 L57 59 L72 83 L77 66 L58 52 Q85 69 89 52 L88 26 Q83 20 54 43 Z", ink)
        return d + shape("M49 46 Q21 25 16 34 L20 58 Q27 62 48 51 L39 77 L47 73 L56 55 L71 76 L71 66 L56 50 Q82 62 85 52 L84 30 Q76 31 56 45 Z", pink) + oval(52, 49, 10, 12, gold) + line("M25 39 Q31 39 41 45 M64 44 Q72 37 78 36", ivory, 3)
    if index == 16:
        d = oval(50, 72, 28, 17, blue) + shape("M24 55 L22 22 L42 34 Q51 31 60 34 L76 21 L77 57 Q73 71 51 72 Q29 69 24 55 Z", ink)
        return d + shape("M27 54 L27 29 L41 40 Q50 37 61 39 L72 29 L73 55 Q68 67 51 68 Q32 67 27 54 Z", ivory) + face(51, 52, .74) + line("M69 71 Q91 68 82 54", blue, 8) + dot(51, 72, 5, gold)
    if index == 17:
        return box(14, 29, 72, 49, ink, 8) + box(18, 33, 64, 41, ivory, 6) + line("M20 36 L50 58 L80 36 M21 71 L41 52 M80 71 L60 52", gold, 3) + heart(50, 57, .78, pink)
    if index == 18:
        return star(50, 51, 36, ink, 8, .79) + star(50, 50, 31, gold, 8, .80) + shape("M50 23 L73 49 L50 75 L27 49 Z", pink) + shape("M50 26 L59 47 L32 47 Z", ivory) + line("M50 72 L58 49 L70 49", ink, 2)
    return box(17, 69, 66, 12, ink, 5) + box(22, 46, 56, 27, pink, 9) + box(30, 30, 40, 24, blue, 9) + line("M25 56 Q33 66 41 56 Q49 66 57 56 Q64 65 74 56", ivory, 5) + line("M33 39 Q42 47 49 39 Q57 46 67 39", ivory, 4) + dot(50, 23, 7, gold)


def compile_boards(out, render):
    from PIL import Image
    boards = []
    for moon, (board, title, tint) in enumerate(BOARDS):
        folder = out / board
        folder.mkdir(parents=True, exist_ok=True)
        render(scene(bool(moon)), 1200, 900, 2).convert("RGB").resize((1800, 1350), Image.Resampling.LANCZOS).save(folder / "scene.png")
        pieces = []
        for i, (key, label, x, y, side) in enumerate(ORDER):
            width = int(round(side * 900))
            ink = DRAW[i // 2](i % 2, bool(moon)) if i < 12 else at(decoration(i, bool(moon)), x - width * .46, y - width * .46, width * .0092)
            if i // 2 == 1:
                ink = at(at(ink, -x, -y), x, y, .94)
            body = at(ink, width / 2 - x, width / 2 - y)
            rgba = render(body, width, width, 4).resize((384, 384), Image.Resampling.LANCZOS)
            # Keep face opening crisp on hair (i in 4,5) and clean thick die-cut on gowns & accessories!
            is_hair = i in (4, 5)
            is_gown = i < 2
            depth = apply_puffy_vinyl(
                rgba,
                border_radius=13 if is_gown else (6 if is_hair else 10),
                lip_dx=4 if is_gown else 2,
                lip_dy=6 if is_gown else 4,
                lip_color="#9D628A" if is_gown else "#AD82A8",
                rim_color="#FFFFFF",
                sheen_strength=1.05,
                preserve_inner_holes=is_hair,
            )
            depth.save(folder / (key + ".png"))
            piece = dict(id=i, label=label, image=f"{board}/{key}.png")
            piece.update(x=x / 1200, y=y / 900, side=side)
            pieces.append(piece)
        boards.append(dict(id=board, title=title, sheetColor=tint, columns=4, scene=f"{board}/scene.png", stickers=pieces))
    return boards


def refresh():
    from build import OUT, render
    manifest = OUT / "catalog.json"
    raw = json.loads(manifest.read_text(encoding="utf8"))
    ids = {b[0] for b in BOARDS}
    raw["boards"] = [b for b in raw["boards"] if b["id"] not in ids] + compile_boards(OUT, render)
    manifest.write_text(json.dumps(raw, indent=2) + "\n", encoding="utf8")


if __name__ == "__main__":
    refresh()
