"""Additive, original Puffy dress-up art and fixed contact geometry.

Run python3 -B tools/puffy_content/mannequin.py to regenerate only both
mannequin scenes, their wearables, and their entries in the native catalog.
"""
import json
if __package__:
    from .art import at, box, dot, face, flower, heart, line, oval, shape, star
else:
    from art import at, box, dot, face, flower, heart, line, oval, shape, star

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

def castle_towers(moon):
    masonry, shadow, roof, trim = ("A8A4C1","8988A8","665E8C","D8B6D0") if moon else ("D8A894","AD7B77","AD6B82","F0C49A")
    d = ""
    for x,y,h in ((58,305,178),(164,256,220),(930,286,200),(1055,237,251)):
        d += box(x-7,y-9,86,h+9,shadow,8)+box(x,y,74,h,masonry,7)
        d += shape(f"M{x-16} {y+4} L{x+37} {y-63} L{x+90} {y+4}Z",roof)
        d += line(f"M{x+38} {y-62} v-38",shadow,5)
        d += shape(f"M{x+40} {y-98} q22 -8 48 5 q-19 13 -48 12Z",trim)
        for yy in (y+47,y+111):
            d += box(x+20,yy,34,51,shadow,16)+box(x+25,yy+5,24,42,trim,12)
            d += line(f"M{x+37} {yy+8} v35",shadow,3)
        d += line(f"M{x+6} {y+h-14} h61",trim,6)
    return d

def backdrop(moon):
    if moon:
        d = box(0,0,1200,900,"66779D")
        d += shape("M0 487 Q246 393 430 447 Q648 474 841 417 Q1002 379 1200 455 V900 H0Z","8193B0")
        d += shape("M0 517 Q288 481 422 513 Q731 542 922 478 Q1099 459 1200 488 V900 H0Z","788D9C")
        d += castle_towers(True)
        d += shape("M254 532 V348 Q254 219 416 138 L600 37 L784 138 Q946 219 946 348 V532 H891 V349 Q891 254 743 184 L600 109 L457 184 Q309 254 309 349 V532Z","A8AEC1")
        d += shape("M267 514 V349 Q267 233 424 153 L600 58 L776 153 Q933 233 933 349 V514 H907 V349 Q907 240 752 164 L600 85 L448 164 Q293 240 293 349 V514Z","C1B6CD")
        d += shape("M983 96 C945 143 970 188 1019 190 C972 218 920 182 927 137 Q934 100 983 96Z","F6D9A2")
        for x,y,r in ((132,108,13),(202,194,8),(445,101,12),(628,171,8),(994,260,10),(1077,162,8),(1146,106,14),(347,281,8)):
            d += star(x,y,r,"E7D6AA",4,.30)
        for x in (30,204,992,1150):
            d += box(x,403,24,155,"B4ABC5",13) + dot(x+12,402,13,"D1BDD0")
        d += box(0,432,266,21,"C3B0C6",8)+box(956,432,244,21,"C3B0C6",8)
        d += box(0,537,1200,363,"A6A0BA")
        d += shape("M0 537 H1200 V572 H0Z","C2A9BF")
        d += line("M320 572 L175 900 M839 572 L1006 900 M0 801 H1200","998DA9",5)
        d += oval(592,711,403,80,"9187A6") + oval(592,702,402,80,"BDA5C2")
        d += oval(592,701,378,66,"CEABC4")
        d += line("M227 706 C278 782 924 780 956 706","E3BCD3",4)
        return d
    d = box(0,0,1200,900,"F4DDC0")
    d += dot(928,144,89,"F5C781")
    d += shape("M0 483 Q188 353 356 440 Q616 500 824 396 Q1013 350 1200 432 V900 H0Z","A3B59B")
    d += shape("M0 512 Q268 426 439 478 Q774 514 974 449 Q1090 425 1200 454 V900 H0Z","BDC5A1")
    d += castle_towers(False)
    d += shape("M235 559 V309 C235 153 413 81 600 81 C787 81 965 153 965 309 V559 H913 V312 C913 187 760 135 600 135 C440 135 287 187 287 312 V559Z","BB938B")
    d += shape("M252 541 V312 C252 164 423 98 600 98 C777 98 948 164 948 312 V541 H931 V312 C931 173 777 118 600 118 C423 118 269 173 269 312 V541Z","F0C0A9")
    for i,x in enumerate((52,130,1072,1141)):
        d += box(x-38,515,76,55,"C29880",8)
        d += oval(x,510,48,27,"819D7A")
        for j in (-1,0,1):
            d += flower(x+j*25,489+abs(j)*11,16,"D9969A","F2D19A")
    d += box(0,555,1200,345,"DDC29F")
    d += shape("M390 555 H795 L1018 900 H179Z","F0D1AA")
    d += line("M363 604 H827 M311 682 H887 M263 770 H959","DAB695",5)
    d += oval(597,709,304,70,"CDA68E") + oval(597,701,308,71,"CA9794")
    d += oval(597,699,289,60,"E8AE9E")
    return d

def unicorn(moon):
    coat, shade, mane, light = ("F3DFED","CFB9D8","9B86C5","C2AEDA") if moon else ("FFF1D7","E2BB9A","C77E90","EDA6A1")
    d = oval(63,98,49,7,"918CA1" if moon else "B8A68B")
    d += shape("M80 49 Q112 25 116 56 Q112 85 95 82 Q104 71 95 66 L80 66Z",mane)
    d += line("M89 51 Q111 38 108 60 Q106 69 102 72",light,4)
    for x,y,c in ((49,93,shade),(86,92,shade),(44,97,coat),(79,99,coat)):
        d += box(x,y-33,10,31,c,5)+box(x-1,y-6,12,8,mane,3)
    d += oval(66,63,32,19,coat)+oval(39,56,18,26,coat)
    d += shape("M32 33 Q58 17 60 42 Q67 65 74 70 Q53 74 48 58 L36 42Z",mane)
    d += line("M46 33 Q54 36 55 47 Q56 58 65 64",light,3.5)
    d += shape("M29 29 L25 4 Q26 0 30 4 L41 26Z","E8BA75")
    d += line("M28 13 L34 11 M29 20 L37 17","BD905F",1.6)
    d += shape("M39 28 Q46 11 54 16 Q56 23 48 35Z",coat)
    d += shape("M36 28 Q17 24 15 38 L8 50 Q9 63 24 60 Q51 59 48 38Z",coat)
    d += shape("M9 46 Q21 49 26 56 Q18 63 11 57Z",shade)
    d += dot(30,41,2.8,"614B65")+dot(29,40,.83,"FFF4DE")
    d += oval(33,48,5,2.7,"DDA2AC")
    d += star(68,63,8.5,"E4B971",4,.38)+dot(68,63,1.5,"F7D6AA")
    return d

def mannequin(moon):
    skin,tone = ("B97F67","A66A5A") if moon else ("F2CAB3","D1988B")
    tunic,seam = ("9CA9C9","7C86AB") if moon else ("B5BDA2","8E9B84")
    d = oval(579,732,111,17,"B393A9" if moon else "C9988B")
    d += line("M539 599 L538 688 M620 599 L621 688",skin,34)
    d += oval(533,697,29,13,skin)+oval(626,697,29,13,skin)
    d += line("M514 416 Q484 453 455 475 M645 416 Q688 467 724 477",skin,26)
    d += oval(451,476,18,13,skin)+oval(727,477,17,13,skin)
    d += box(555,344,51,67,tone,21)
    d += shape("M530 383 Q550 393 580 394 Q608 394 633 382 Q654 411 634 489 Q660 546 654 608 Q582 630 505 606 Q504 547 529 485 Q510 416 530 383Z",tunic)
    d += line("M522 481 Q580 493 639 481 M517 597 Q578 613 643 597",seam,6)
    d += oval(484,302,13,25,tone)+oval(676,302,13,25,tone)
    d += oval(580,287,98,95,skin)
    hair_ink,hair_high = ("4F4259","755E73") if moon else ("76504C","A47462")
    d += shape("M486 296 Q468 262 491 223 Q517 184 573 186 Q624 183 660 218 Q693 246 677 296 L666 290 Q666 250 629 233 Q597 226 578 210 Q553 238 519 245 Q498 260 495 294 Z",hair_ink)
    d += line("M509 231 Q534 207 559 206 M612 205 Q647 219 664 241",hair_high,7)
    d += oval(493,271,5,15,hair_high,22)+oval(664,272,5,13,hair_high,-19)
    d += face(580,298,2.55)
    d += oval(580,319,5,4,tone)
    return d

def scene(moon):
    return backdrop(moon)+at(unicorn(moon),795,464,3.06,-2 if moon else 0)+mannequin(moon)

def dress(which, moon):
    colors = (("745889","9C6BA4","D5A1C1","E8BCD4") if which == 0 else ("546D91","7598BB","ABC3DB","C7D7E8")) if moon else (("A15F7C","D58CA7","E9AFB7","F6CDD0") if which == 0 else ("5E7F86","7DAEA6","ACCFBA","D1E3C9"))
    shade, main, light, silk = colors
    if which == 0:
        d = shape("M518 393 Q542 394 580 415 Q620 397 639 392 Q651 423 630 483 Q669 516 738 657 Q682 699 582 695 Q480 701 422 657 Q485 522 529 483 Q511 432 518 393Z",shade)
        d += shape("M526 402 Q550 408 581 426 Q616 408 634 403 Q637 442 620 485 Q664 535 721 651 Q666 686 582 681 Q501 684 439 651 Q499 525 541 485 Q526 443 526 402Z",main)
        d += shape("M558 490 Q534 550 487 646 Q538 671 580 635 Q620 676 673 647 Q629 561 605 489Z",light)
        d += shape("M519 396 Q546 390 557 420 Q536 426 516 449 Q494 445 501 423 Q507 407 519 396Z",light)
        d += shape("M642 396 Q615 390 604 420 Q625 426 645 449 Q667 445 660 423 Q654 407 642 396Z",light)
        d += line("M453 650 Q485 677 524 665 Q555 689 581 671 Q611 691 640 663 Q679 673 708 651",silk,7)
    else:
        d = shape("M535 395 L580 420 L625 395 Q653 413 630 476 L694 613 L672 646 L642 627 L613 664 L581 643 L551 664 L520 627 L484 647 L466 612 L530 476 Q508 418 535 395Z",shade)
        d += shape("M537 406 L581 433 L622 406 Q635 434 618 477 L681 612 L666 629 L641 612 L611 646 L581 625 L551 646 L522 610 L495 628 L480 613 L542 477 Q525 433 537 406Z",main)
        d += shape("M548 478 Q540 539 514 610 L549 626 L581 602 L614 626 L650 610 Q619 541 612 479Z",light)
        d += line("M503 592 L532 608 L553 618 L581 594 L612 618 L635 606 L660 592",silk,5)
    d += line("M537 478 Q583 490 624 478",silk,9)
    d += star(582,482,10,"F8D39B",4,.4)
    for x,y in ((535,581),(624,592),(579,615)):
        d += star(x,y,7,silk,4,.42) if moon else heart(x,y,.68,silk)
    return d

def crown(which, moon):
    trim,gold,gem = ("7F82A7","D9CDE9","AE80B2") if moon else ("B7835E","F2CC81","D88496")
    if which == 0:
        d = shape("M507 226 L501 176 L540 195 L580 151 L620 195 L659 176 L651 228 Q580 213 507 226Z",trim)
        d += shape("M514 218 L510 188 L540 204 L581 163 L620 204 L650 189 L645 219 Q580 207 514 218Z",gold)
        for x,y in ((505,177),(580,152),(655,177)): d += dot(x,y,6,gold)
        d += heart(581,202,.88,gem)
    else:
        d = shape("M505 229 Q507 194 559 183 Q569 162 581 153 Q605 164 607 183 Q653 196 655 229 Q580 216 505 229Z",trim)
        d += shape("M512 221 Q522 194 566 191 Q567 173 583 163 Q594 171 599 192 Q637 197 647 221 Q580 211 512 221Z",gold)
        d += shape("M587 178 Q572 189 589 203 Q574 210 568 196 Q565 181 587 178Z",gem)
        d += star(549,208,8,gem,4,.34)+star(616,208,8,gem,4,.34)
    return d

def hair(which, moon):
    hair, shine = ("484361","756385") if moon else ("895D59","C18372")
    if which == 0:
        # U-shaped cutout: the face is truly transparent, not a printed face.
        d = shape("M457 381 Q442 352 453 308 Q456 231 500 199 Q535 172 583 176 Q651 177 688 221 Q715 255 709 314 Q719 356 701 392 Q690 417 663 429 Q652 412 659 388 Q685 361 682 327 Q686 284 663 261 Q617 256 575 225 Q548 251 498 268 Q479 309 485 339 Q488 365 508 385 Q514 410 498 431 Q469 415 457 381Z",hair)
        d += line("M463 302 Q466 253 500 224 Q519 209 538 207 M673 222 Q698 249 700 290",shine,9)
        d += line("M470 340 Q491 348 479 368 Q465 390 498 405 M690 338 Q670 355 685 374 Q690 391 670 406",shine,8)
        d += flower(483,398,12,"DEA1B5","F4D69A")+flower(677,400,12,"DEA1B5","F4D69A")
    else:
        d = shape("M465 311 Q446 295 459 267 Q442 243 471 220 Q469 195 500 191 Q525 168 558 177 Q579 163 601 179 Q630 170 659 195 Q690 194 695 221 Q722 233 707 263 Q720 289 694 306 Q712 327 688 349 Q708 379 681 396 Q679 420 655 424 Q645 398 654 376 Q683 342 677 304 Q679 275 657 252 Q620 256 592 230 Q541 250 503 253 Q477 276 483 307 Q475 340 501 375 Q516 397 502 424 Q473 424 468 398 Q443 385 458 356 Q442 338 465 311Z",hair)
        for x,y in ((481,228),(518,204),(605,197),(670,222),(475,375),(683,372)):
            d += line(f"M{x-8} {y+4} q8 -13 17 -9",shine,7)
        d += star(496,236,10,"F1CD96",4,.4)+star(669,242,10,"F1CD96",4,.4)
    return d

def shoes(which, moon):
    sole, upper, ribbon = ("806581","BB9DBF","E6BED4") if moon else ("A56D6E","D78C98","F5C4AB")
    d = line("M553 704 Q579 717 606 704",ribbon,7)
    for x,k in ((531,-1),(629,1)):
        d += oval(x,703,35,19,sole)+oval(x,700,33,16,upper)
        d += line(f"M{x-k*12} 691 q{k*15} -10 {k*27} 0",ribbon,6)
        if which == 0:
            d += heart(x+k*12,701,.70,ribbon)
        else:
            d += star(x+k*12,701,11,ribbon,4,.42)
    return d

def wand(which, moon):
    d = line("M697 550 L778 421","A17576",13)+line("M700 546 L778 425","F2C99A",6)
    d += line("M722 507 Q738 515 746 526 M724 502 Q753 497 767 497","A78BC0" if moon else "D48F9B",9)
    if which == 0:
        d += shape("M755 426 L749 379 L772 395 L786 370 L795 398 L819 386 Q814 444 781 447 Q761 446 755 426Z","AB779E" if moon else "C3768B")
        d += shape("M760 420 L758 392 L773 408 L786 384 L791 411 L811 398 Q804 441 782 441 Q766 441 760 420Z","DCB2D4" if moon else "EAA0AA")
    else:
        d += star(784,411,39,"AA8497" if moon else "C48D6E",5,.57)
        d += star(784,409,33,"EDCB9A",5,.55)+star(784,410,12,"F8DFC1",4,.4)
    return d

def necklace(which, moon):
    d = line("M531 382 Q539 420 579 436 Q625 420 630 382","926C77",8)
    d += line("M531 382 Q539 420 579 436 Q625 420 630 382","F1CD8E",4)
    if which == 0:
        d += heart(580,442,1.37,"A96F8D" if moon else "BA7185") + heart(580,440,.96,"E8A8BD")
    else:
        for x,y in ((549,417),(563,426),(596,426),(610,417)):
            d += dot(x,y,7,"BCCAE8" if moon else "DEC7D7")+dot(x-1,y-2,2,"FFF1D9")
        if moon:
            d += star(580,442,17,"AB91BF",4,.56) + star(580,441,12,"E4D4EA",4,.56)
        else:
            d += dot(580,443,14,"AD8EAD")+dot(580,440,11,"F4DCCF")+dot(577,437,3,"FFF1DC")
    return d

DRAW = (dress,crown,hair,shoes,wand,necklace)
BOARDS = (("sun-court","Sun Court Dressing Room","F0D5CA"), ("moon-court","Moon Court Dressing Room","DED2E7"))

def decoration(index, moon):
    pink, blue, gold = ("B880AD","7E92B7","E9CA97") if moon else ("D18D9D","85ABA3","EDBE7C")
    ivory, ink = "FFF0D8","75586D"
    if index == 12:
        d = at(unicorn(moon),5,8,.79)
        return d + shape("M54 57 Q51 22 84 19 Q91 32 80 42 Q92 42 91 50 Q82 63 54 66Z",pink) + line("M59 56 Q69 44 81 36 M66 60 L82 50",ivory,3)
    if index == 13:
        d = oval(50,52,36,26,ink)+oval(50,49,32,26,blue)+oval(51,48,20,19,ivory)
        return d+line("M51 29 v37 M35 49 h32",gold,3)+heart(51,51,.54,pink)+oval(27,74,15,15,ink)+oval(74,74,15,15,ink)+dot(27,74,8,gold)+dot(74,74,8,gold)+star(50,20,8,gold,4,.42)
    if index == 14:
        d = shape("M19 40 L81 37 L62 78 L46 89 L37 73Z",blue)+shape("M24 49 L72 43 L60 72 L44 77Z",ivory)
        return d+flower(35,34,15,pink,gold)+flower(54,25,14,pink,gold)+flower(68,38,14,pink,gold)+line("M34 64 Q51 62 65 69",gold,6)
    if index == 15:
        d = shape("M47 43 Q12 17 12 36 L16 58 Q18 72 47 55 Q38 69 33 83 L49 78 L57 59 L72 83 L77 66 L58 52 Q85 69 89 52 L88 26 Q83 20 54 43Z",ink)
        return d+shape("M49 46 Q21 25 16 34 L20 58 Q27 62 48 51 L39 77 L47 73 L56 55 L71 76 L71 66 L56 50 Q82 62 85 52 L84 30 Q76 31 56 45Z",pink)+oval(52,49,10,12,gold)+line("M25 39 Q31 39 41 45 M64 44 Q72 37 78 36",ivory,3)
    if index == 16:
        d = oval(50,72,28,17,blue)+shape("M24 55 L22 22 L42 34 Q51 31 60 34 L76 21 L77 57 Q73 71 51 72 Q29 69 24 55Z",ink)
        return d+shape("M27 54 L27 29 L41 40 Q50 37 61 39 L72 29 L73 55 Q68 67 51 68 Q32 67 27 54Z",ivory)+face(51,52,.74)+line("M69 71 Q91 68 82 54",blue,8)+dot(51,72,5,gold)
    if index == 17:
        return box(14,29,72,49,ink,8)+box(18,33,64,41,ivory,6)+line("M20 36 L50 58 L80 36 M21 71 L41 52 M80 71 L60 52",gold,3)+heart(50,57,.75,pink)
    if index == 18:
        return star(50,51,36,ink,8,.79)+star(50,50,31,gold,8,.80)+shape("M50 23 L73 49 L50 75 L27 49 Z",pink)+shape("M50 26 L59 47 L32 47Z",ivory)+line("M50 72 L58 49 L70 49",ink,2)
    return box(17,69,66,12,ink,5)+box(22,46,56,27,pink,9)+box(30,30,40,24,blue,9)+line("M25 56 Q33 66 41 56 Q49 66 57 56 Q64 65 74 56",ivory,5)+line("M33 39 Q42 47 49 39 Q57 46 67 39",ivory,4)+dot(50,23,7,gold)

def compile_boards(out, render):
    from PIL import Image, ImageFilter
    boards = []
    for moon,(board,title,tint) in enumerate(BOARDS):
        folder = out/board
        folder.mkdir(parents=True,exist_ok=True)
        render(scene(bool(moon)),1200,900,2).convert("RGB").resize((1800,1350),Image.Resampling.LANCZOS).save(folder/"scene.png")
        pieces = []
        for i,(key,label,x,y,side) in enumerate(ORDER):
            # This is a registered physical footprint, not a per-image content crop.
            width = int(round(side*900))
            ink = DRAW[i//2](i%2,bool(moon)) if i < 12 else at(decoration(i,bool(moon)),x-width*.46,y-width*.46,width*.0092)
            if i//2 == 1:
                ink = at(at(ink,-x,-y),x,y,.94)  # keep the die-cut rim inside the crown footprint
            body = at(ink,width/2-x,width/2-y)
            rgba = render(body,width,width,4).resize((384,384),Image.Resampling.LANCZOS)
            mask = rgba.getchannel("A").filter(ImageFilter.GaussianBlur(4))
            mask = mask.point(lambda p: 255 if p>34 else 0).filter(ImageFilter.GaussianBlur(.72))
            plate = Image.new("RGBA",(384,384),"#FFFCF3")
            plate.putalpha(mask)
            plate.alpha_composite(rgba)
            plate.save(folder/(key+".png"))
            piece = dict(id=i,label=label,image=f"{board}/{key}.png")
            piece.update(x=x/1200,y=y/900,side=side)
            pieces.append(piece)
        boards.append(dict(id=board,title=title,sheetColor=tint,columns=4,scene=f"{board}/scene.png",stickers=pieces))
    return boards

def refresh():
    from build import OUT, render
    manifest = OUT/"catalog.json"
    raw = json.loads(manifest.read_text(encoding="utf8"))
    ids = {b[0] for b in BOARDS}
    raw["boards"] = [b for b in raw["boards"] if b["id"] not in ids] + compile_boards(OUT,render)
    manifest.write_text(json.dumps(raw,indent=2)+"\n",encoding="utf8")

if __name__ == "__main__":
    refresh()
