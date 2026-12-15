"""Third authentic Studio princess (Rose) and six vibrant glossy vinyl wearables per studio."""
from art import at, box, dot, flower, heart, line, oval, shape, star
from mannequin import court_interior, storybook_face, unicorn
from vinyl import apply_puffy_vinyl

STUDIOS = {
    "sun-court": ("C43558", "FF6D7A", "FFC4AE", "FFD44D", "632C3C"),
    "moon-court": ("5539A8", "9D68F0", "DEC4FF", "FFE47A", "32205E"),
    "rose-court": ("B02678", "F55CA8", "FFB8DC", "FFD754", "4D1F45"),
}
TARGETS = ((580, 548, .40), (580, 201, .18), (580, 309, .36), (580, 708, .20), (745, 469, .26), (580, 411, .14))


def rose():
    """Crisp Bluey picture-book Rose princess base doll."""
    skin, shade, hair, shine = "9F684E", "844F3E", "3F2640", "7D4972"
    d = line("M539 592 Q541 653 538 690 M620 591 Q618 642 621 690", skin, 33)
    d += oval(532, 698, 29, 12, skin) + oval(628, 697, 29, 13, skin)
    d += line("M515 414 Q475 459 451 476 M641 415 Q678 459 725 474", skin, 28)
    d += oval(451, 476, 18, 13, skin) + oval(725, 475, 18, 14, skin)
    d += box(556, 344, 48, 68, shade, 20)
    # Crisp lilac-orchid starter dress-up tunic
    d += shape("M527 384 Q567 399 582 398 Q619 397 633 382 Q646 409 634 485 Q658 557 653 606 Q578 629 506 606 Q503 549 530 485 Q514 422 527 384 Z", "B36EE0")
    d += shape("M550 486 Q580 494 612 486 Q632 548 626 594 Q580 608 534 594 Q530 546 550 486 Z", "D59FF7")
    d += line("M523 482 Q583 496 638 482 M515 594 Q579 612 644 592", "8543B5", 7)
    d += heart(580, 444, 0.72, "FFFFFF")
    # Ears & crisp expressive head
    d += oval(483, 305, 14, 25, shade) + oval(676, 305, 14, 25, shade)
    d += oval(580, 291, 97, 93, skin)
    d += shape("M481 300 Q473 283 478 253 Q481 206 521 198 Q542 172 573 185 Q594 173 614 187 Q651 191 672 229 Q692 257 677 297 L664 290 Q659 258 634 245 Q603 245 569 221 Q545 242 519 249 Q495 267 494 299 Z", hair)
    d += line("M491 254 Q501 217 534 210 M553 204 Q570 192 591 200 M618 206 Q648 214 663 239", shine, 8)
    d += storybook_face(580, 299, cheek="C9767A", mouth="70314B")
    return d


def wearable(j, p):
    dark, main, light, gold, ink = p
    if j == 0:
        d = shape("M506 416 Q518 387 543 400 L580 424 L615 400 Q644 378 656 419 L627 478 Q682 522 740 666 Q721 690 685 691 Q636 713 583 699 Q520 714 476 692 Q445 694 421 666 Q479 530 533 478 Z", dark)
        d += shape("M517 419 Q532 406 549 418 L580 442 L613 418 Q631 404 646 419 L616 478 Q666 532 725 662 Q688 682 650 681 Q622 696 582 687 Q543 698 505 680 Q467 686 436 664 Q487 544 543 479 Z", main)
        d += shape("M554 483 Q555 549 485 660 Q541 680 581 639 Q621 679 672 655 Q615 550 606 483 Z", light)
        # Puff rosette sleeves & scalloped royal peplum overskirt
        d += shape("M512 402 Q534 392 547 421 Q526 431 507 446 Q491 434 512 402 Z", light)
        d += shape("M648 402 Q626 392 613 421 Q634 431 653 446 Q669 434 648 402 Z", light)
        d += shape("M526 479 Q556 494 580 490 Q604 494 634 479 Q662 518 674 548 Q640 564 612 536 Q596 562 580 542 Q564 562 548 536 Q520 564 486 548 Q500 518 526 479 Z", main)
        d += line("M490 546 Q520 560 548 535 Q564 558 580 540 Q596 558 612 535 Q640 560 670 546", gold, 5.5)
        d += line("M534 476 Q580 493 626 476 M455 650 Q479 662 506 655 Q537 665 581 636 Q622 666 651 655 Q689 664 704 648", gold, 8)
        for x, y in ((529, 598), (578, 612), (625, 598)):
            d += flower(x, y, 14, main, gold)
        for px in (482, 532, 581, 630, 680):
            d += dot(px, 668 if px == 581 else 662, 5.5, "FFFFFF")
        return d + heart(581, 478, 1.18, gold) + dot(581, 476, 3.5, "FFFFFF")
    if j == 1:
        d = shape("M513 227 Q510 189 532 185 Q548 184 557 194 Q553 165 581 151 Q610 165 605 193 Q619 183 633 186 Q651 190 647 226 Q581 212 513 227 Z", dark)
        d += shape("M519 218 Q519 190 534 192 Q549 193 565 205 Q560 176 581 160 Q601 175 598 205 Q615 193 630 192 Q641 197 641 219 Q581 209 519 218 Z", gold)
        return d + flower(580, 190, 20, main, light) + dot(535, 205, 5.5, main) + dot(627, 205, 5.5, main)
    if j == 2:
        d = shape("M453 363 Q438 326 452 283 Q445 244 481 217 Q501 172 547 181 Q583 162 612 180 Q653 175 687 214 Q715 238 709 276 Q726 319 706 350 Q712 388 697 413 Q681 436 659 425 Q652 411 668 382 Q688 336 679 308 Q685 271 654 254 Q618 252 579 226 Q548 251 505 251 Q480 274 482 313 Q475 343 499 378 Q520 413 501 429 Q481 434 465 414 Q446 393 453 363 Z", ink)
        d += line("M467 326 Q456 283 479 250 Q493 229 516 216 M634 206 Q678 216 693 274 M476 375 Q484 386 490 406 M687 357 Q689 385 677 405", dark, 10)
        return d + flower(480, 386, 18, main, gold) + flower(683, 389, 18, main, gold) + dot(493, 407, 7, light) + dot(673, 408, 7, light)
    if j == 3:
        d = line("M560 704 Q580 715 600 704", gold, 6)
        for x, k in ((532, -1), (628, 1)):
            d += shape(
                f"M{x - k * 24} 680 Q{x - k * 6} 676 {x + k * 6} 688 Q{x + k * 26} 689 {x + k * 36} 703 "
                f"Q{x + k * 37} 722 {x + k * 14} 724 L{x - k * 12} 723 Q{x - k * 28} 722 {x - k * 29} 706 Z",
                dark,
            )
            d += shape(
                f"M{x - k * 20} 684 Q{x - k * 5} 681 {x + k * 6} 691 Q{x + k * 24} 692 {x + k * 31} 704 "
                f"Q{x + k * 31} 716 {x + k * 13} 718 L{x - k * 11} 717 Q{x - k * 24} 716 {x - k * 24} 704 Z",
                main,
            )
            d += oval(x - k * 8, 692, 11, 6, "FFF4EC", k * 10)
            d += line(f"M{x - k * 19} 691 Q{x - k * 5} 683 {x + k * 7} 693", gold, 5.5)
            d += flow_for_shoe(x, k, light, gold)
        return d
    if j == 4:
        d = line("M696 549 Q749 478 785 419", dark, 16) + line("M701 544 Q751 474 786 419", gold, 7)
        d += line("M729 501 Q752 525 756 538 M734 497 Q752 502 774 488", main, 10)
        return d + flower(786, 410, 40, dark, gold) + flower(786, 410, 33, main, gold) + heart(786, 411, .94, light)
    d = line("M533 383 Q545 429 580 439 Q618 430 627 384", dark, 8)
    d += line("M533 383 Q545 429 580 439 Q618 430 627 384", gold, 4.5)
    return d + flower(580, 443, 17, main, gold) + dot(580, 441, 4.5, light)


def flow_for_shoe(x, k, light, gold):
    return flower(x + 13 * k, 699, 13, light, gold) + line(f"M{x + 14 * k} 707 q{8 * k} 2 {12 * k} 5", light, 3.5)


def build_studio(out, render):
    from PIL import Image
    for studio, palette in STUDIOS.items():
        dst = out / "stages" / studio
        stock = dst / "wardrobe"
        stock.mkdir(parents=True, exist_ok=True)
        for slot, (x, y, side) in enumerate(TARGETS):
            n = round(side * 900)
            art = at(wearable(slot, palette), n / 2 - x, n / 2 - y)
            ink = render(art, n, n, 4).resize((384, 384), Image.Resampling.LANCZOS)
            is_hair = slot == 2
            is_gown = slot == 0
            top = apply_puffy_vinyl(
                ink,
                border_radius=13 if is_gown else (6 if is_hair else 10),
                lip_dx=4 if is_gown else 2,
                lip_dy=6 if is_gown else 4,
                lip_color="#9D628A",
                rim_color="#FFFFFF",
                sheen_strength=1.05,
                preserve_inner_holes=is_hair,
            )
            top.save(stock / f"{slot + 12}.png")
        if studio == "rose-court":
            clean = court_interior(False, rose_theme=True) + at(unicorn(False), 795, 464, 3.06, 0)
            for name, art, mode in (("base", rose(), "RGBA"), ("dressing", clean, "RGB")):
                render(art, 1200, 900, 2).convert(mode).resize((1800, 1350), Image.Resampling.LANCZOS).save(dst / f"{name}.png")


if __name__ == "__main__":
    from build import OUT, render
    build_studio(OUT, render)
