"""Tailored vector pieces in the flat doll's native 1024-point drawing.
Refresh with dressup_flat.py wardrobe. No cell-bound stretching at runtime.
"""
from math import cos, sin, pi

from dressup_flat import (parse_path, emit_path, ellipse_subs, transform_subs,
                          subs_bbox, union_bbox, thumb_box)

# One symmetric block. The left arm's centre line runs from shoulder to grip.
CX, NECK = 512, 524
SHOULDER, CHEST, WAIST, HIP = (444, 555), 589, 630, 682
GRIP, HEM, ANKLE, SOLE = (358, 686), 754, (459, 826), 876
BACK = (512, 580)
PAPER, OAT, NAVY, COCOA = '#FDF8EE', '#F4EBD9', '#2E4057', '#5B534C'
ROSE, SKY, GOLD, SAGE, HONEY, BERRY, MINT, LILAC = range(8)
COLORS = [('#E2857E', '#C2655E'), ('#74B3E0', '#4E8EC0'), ('#F4CF65', '#D9AE3B'),
          ('#8CB88E', '#67946A'), ('#F2A45A', '#D6833A'), ('#D4829C', '#B2607A'),
          ('#8EC7BA', '#66A395'), ('#8E9ED6', '#6B7BB5'), (PAPER, '#E6D7BC'),
          (NAVY, '#4E8EC0')]
CREAM, BLUE = 8, 9
SKIN = '#F3B397'


class Piece:
    def __init__(self, color):
        self.parts = []
        self.color = color
        self.role = None

    def path(self, d, color='main', pair=False, width=0, **fields):
        data = parse_path(d) if isinstance(d, str) else d
        if pair:
            data = data + transform_subs(data, 1, 0, 0, CX)
        part = dict(d=emit_path(data), bbox=[round(v, 1) for v in subs_bbox(data)])
        if self.role:
            part['role'] = self.role
        if color in ('main', 'shade', 'skin', 'skinShade'):
            part['tintRole'] = color
            color = SKIN if color.startswith('skin') else COLORS[self.color][color == 'shade']
        if isinstance(color, int):
            color = COLORS[color][0]
        if width:
            part.update(stroke=color, strokeWidth=width)
        else:
            part['fill'] = color
        self.parts.append(dict(part, **fields))

    def oval(self, x, y, w, h, *args, **kw):
        self.path(ellipse_subs(x, y, w, h), *args, **kw)

    def heart(self, x, y, r, color, **kw):
        self.path(f'M{x} {y+r} c{-2*r} {-1.3*r} {-r} {-2.7*r} 0 {-1.6*r} '
                  f'c{r} {-1.1*r} {2*r} {0.3*r} 0 {1.6*r}Z', color, **kw)

    def star(self, x, y, r, color, **kw):
        pts = [(x + sin(i*pi/5)*a, y - cos(i*pi/5)*a)
               for i, a in enumerate([r, r*.52]*5)]
        self.path('M' + 'L'.join(f'{u:.2f} {v:.2f}' for u, v in pts) + 'Z', color, **kw)

    def bow(self, x, y, color, center):
        self.path(f'M{x} {y} c-35 -28 -36 28 0 4 c36 24 35 -32 0 -4Z', color)
        self.oval(x, y+2, 7, 8, center)


def arm(t):
    return tuple(round(a + (b-a)*t, 1) for a, b in zip(SHOULDER, GRIP))


def tube(t, start, end):
    x, y = arm(t)
    a, b = SHOULDER
    return (f'M{a-start} {b-10} L{x-end} {y-10} Q{x} {y+9} {x+end} {y+10} '
            f'L{a+start} {b+10} Q{a+16} {b-38} {a-start} {b-10}Z')


def sleeves(p, style, outer=False):
    if style == 'bare':
        return
    p.role = 'sleeve'
    if style == 'puff':
        p.oval(437, 565, 36, 36, 'main', True)
        p.path('M401 576 Q420 596 454 596 L445 607 Q414 603 397 585Z', 'shade', True)
    else:
        t = .85 if style == 'long' else .36
        wide = 36 if outer else 32
        p.path(tube(t, wide, 29), 'main', True)
        x, y = arm(t)
        p.path(f'M{x-29} {y-10} Q{x} {y+9} {x+29} {y+10} l6 -10 Q{x} {y-2} {x-23} {y-20}Z',
               'shade', True)
    p.role = None


def bodice(p, style='short', collar=True, hem=WAIST+10):
    sleeves(p, style)
    p.path(f'M481 {NECK} Q455 526 434 545 Q448 {CHEST} 446 {hem} '
           f'Q512 {hem+9} 578 {hem} Q576 {CHEST} 590 545 Q569 526 543 {NECK} '
           'C540 555 484 555 481 524Z')
    p.path(f'M581 562 Q578 602 578 {hem} Q539 {hem+6} 499 {hem+4} '
           f'Q566 {hem-3} 568 {hem-19}Z', 'shade')
    if collar:
        p.path('M481 524 Q483 543 512 547 Q488 574 466 529Z', PAPER, True)


def skirt(p, hem=HEM, flare=128, pleats=True):
    left, right = CX-flare, CX+flare
    p.path(f'M447 {WAIST-5} Q{left+14} {HIP} {left} {hem-12} '
           f'Q512 {hem+24} {right} {hem-12} Q{right-14} {HIP} 577 {WAIST-5}Z')
    p.path(f'M565 627 Q{right-14} {HIP+28} {right-26} {hem-15} '
           f'Q514 {hem+12} {left+2} {hem-20} L{left} {hem-12} '
           f'Q512 {hem+24} {right} {hem-12} Q{right-14} {HIP} 577 625Z', 'shade')
    if pleats:
        p.path(f'M477 632 Q452 {HIP} {CX-flare*.55} {hem-15} '
               f'Q{CX-flare*.46} {hem-22} 477 632Z', 'shade', True)


def sash(p, bow=False):
    p.path('M445 620 Q512 626 579 620 L581 638 Q512 644 443 638Z', 'shade')
    if bow:
        p.bow(512, 630, PAPER, GOLD)


def trousers(p, short=False):
    end = 716 if short else 829
    p.path(f'M447 625 Q420 648 422 {HIP} L425 {end} L493 {end} L505 691 '
           f'Q512 677 519 691 L531 {end} L599 {end} L602 {HIP} Q604 648 577 625Z')
    p.path(f'M425 {end} l-1 -15 l70 0 l-1 15Z', 'shade', True)
    p.path('M440 649 Q444 671 469 662', 'shade', True, width=5)


def body():
    p = Piece(CREAM)
    p.path('M482 489 L542 489 L543 524 Q575 526 585 552 L570 659 L454 659 '
           'L439 552 Q449 526 481 524Z', 'skin', role='neck', z=19)
    p.path(tube(.98, 23, 19), 'skin', True, role='arm', z=19)
    x, y = ANKLE
    p.path(f'M432 669 L486 669 L{x+22} {y+29} Q{x-19} 883 {x-29} 855Z',
           'skin', True, role='leg', z=19)
    p.oval(x-5, SOLE-21, 34, 20, 'skin', True, role='foot', z=19)
    x, y = GRIP
    p.oval(x, y-3, 23, 25, 'skin', True, role='hand', z=34)
    p.oval(x+17, y-8, 11, 13, 'skin', True, role='hand', z=34)
    p.path('M650 675 C641 683 649 701 664 702 C680 704 691 687 674 683 '
           'L668 684 Q656 670 650 675Z', 'skin', role='grip', z=70)
    upper = Piece(CREAM)
    bodice(upper)
    for part in upper.parts:
        part.update(role='underSleeve' if part.get('role') else 'under', z=21)
    lower = Piece(CREAM)
    trousers(lower, True)
    for part in lower.parts:
        part.update(role='underShorts', z=21)
    return p.parts + lower.parts + upper.parts


def dress(k, p):
    if k == 'bunnypj':
        trousers(p)
        bodice(p, 'long', False, HIP)
        p.oval(512, 601, 39, 49, OAT)
        p.oval(495, 581, 8, 19, ROSE, True)
        p.oval(512, 610, 28, 23, PAPER)
        p.oval(501, 607, 3, 5, NAVY, True)
        p.heart(512, 614, 5, BERRY)
        return
    puff = k in ('princess', 'magic', 'party', 'pumpkin', 'frilly', 'cake')
    style = 'puff' if puff else 'short' if k in ('aline', 'sailor', 'pinafore', 'witchy') else 'bare'
    bodice(p, style, style == 'short' or puff)
    long = k in ('gown', 'princess', 'mermaid')
    hem = 796 if long else 732 if k == 'ballerina' else HEM
    if k == 'mermaid':
        p.path('M447 625 C415 679 455 703 455 733 L569 733 C569 703 609 679 577 625Z')
        p.path('M455 713 Q512 749 569 713 L631 780 Q512 815 393 780Z', 'shade')
        p.path('M455 713 Q512 731 569 713 L618 771 Q512 798 406 771Z')
    else:
        skirt(p, hem, 140 if long else 128)
    if k in ('hearts', 'magic', 'star'):
        symbol = p.heart if k == 'hearts' else p.star
        color = ROSE if k == 'hearts' else GOLD
        symbol(512, 585, 18, color)
        for x, y in [(473, 671), (441, 711), (512, 718)]:
            symbol(x, y, 14, color, pair=x != 512)
    if k in ('cake', 'frilly', 'ballerina', 'rainbow'):
        for i, color in enumerate([ROSE, GOLD, SAGE, SKY, LILAC] if k == 'rainbow' else ['shade', 'main', 'shade']):
            y = 647+i*17
            x = 431-i*8
            p.path(f'M{x} {y} Q512 {y+20} {1024-x} {y} l7 17 Q512 {y+37} {x-7} {y+17}Z', color)
    if k in ('sun', 'tulip', 'pinafore', 'pumpkin', 'party'):
        for a in range(6):
            p.oval(512+13*cos(a*pi/3), 585+13*sin(a*pi/3), 9, 9, PAPER)
        p.oval(512, 585, 10, 10, GOLD if k != 'pumpkin' else SAGE)
    if k == 'witchy':
        p.star(512, 697, 33, GOLD)
    if k == 'sailor':
        p.path('M463 532 L512 585 L561 532', PAPER, width=10)
        p.bow(512, 578, ROSE, GOLD)
    sash(p, k in ('princess', 'gown', 'party', 'witchy', 'ballerina', 'cake'))

def top(k, p):
    style = ('long' if k in ('hoodie', 'sweater', 'blouse', 'long', 'turtle', 'bowblouse', 'rainbow')
             else 'bare' if k in ('vest', 'tank', 'ruffle') else 'puff' if k == 'puff' else 'short')
    if k == 'vest':
        jacket('cardigan', p, False)
        return
    bodice(p, style, k in ('blouse', 'puff', 'bowblouse', 'ruffle'), 631 if k == 'crop' else 649)
    if k == 'heart':
        p.heart(512, 592, 30, HONEY)
    elif k == 'star':
        p.star(512, 592, 32, GOLD)
    elif k == 'rainbow':
        for i, color in enumerate([ROSE, GOLD, SAGE, SKY]):
            r = 39-i*9
            p.path(f'M{512-r} 615 c0 {-1.32*r} {2*r} {-1.32*r} {2*r} 0', color, width=9)
    elif k == 'snowflake':
        for i in range(6):
            dx, dy = cos(i*pi/3), sin(i*pi/3)
            p.path(f'M512 590 l{34*dx} {34*dy} M{512+20*dx} {590+20*dy} '
                   f'l{6*dx-9*dy} {6*dy+9*dx}', PAPER, width=5)
    elif k == 'hoodie':
        p.path('M467 530 Q478 505 512 530 Q546 505 557 530 Q512 587 467 530Z', 'shade')
        p.path('M488 594 L536 594 L554 625 Q512 635 470 625Z', 'shade')
        p.path('M502 550 L499 577', PAPER, True, 4)
    elif k == 'turtle':
        p.path('M475 520 Q512 530 549 520 L550 546 Q512 556 474 546Z', 'shade')
    elif k in ('sailor', 'bowblouse'):
        p.path('M466 532 L512 575 L558 532', NAVY if k == 'sailor' else PAPER, width=8)
        p.bow(512, 573, ROSE, GOLD)
    elif k in ('long', 'sweater', 'tee', 'crop'):
        p.path('M481 525 C484 553 540 553 543 525', 'shade', width=7)
    if k == 'sweater':
        p.path('M451 616 L472 598 L492 616 L512 598 L532 616 L552 598 L573 616', PAPER, width=6)


def bottom(k, p):
    if k in ('leggings', 'pants', 'shorts', 'overalls'):
        trousers(p, k == 'shorts')
        if k == 'overalls':
            p.path('M459 534 L478 528 L485 578 L539 578 L546 528 L565 534 L572 638 L452 638Z', z=29, role='bib')
            p.oval(473, 581, 6, 6, GOLD, True, z=29, role='bib')
            p.path('M487 595 L537 595 Q537 644 487 617Z', 'shade', z=29, role='bib')
    else:
        skirt(p, {'long': 797, 'tutu': 720, 'bubble': 729}.get(k, HEM), 122)
        if k == 'pleated':
            p.path('M490 639 L478 749', 'shade', True, 8)
        if k in ('tiered', 'tutu', 'bubble'):
            for y, x in [(671, 422), (701, 410)]:
                p.path(f'M{x} {y} Q512 {y+25} {1024-x} {y}', 'shade', width=10)
    sash(p)


def jacket(k, p, arms=True):
    if arms:
        sleeves(p, 'long', True)
    if k in ('cardigan', 'cape'):
        p.path('M479 521 Q438 522 425 551 L438 598 L433 654 Q477 665 497 653 '
               'L495 559Z', 'main', True)
        p.path('M480 522 L496 555 L498 652 L487 655 L484 567 L455 535Z', 'shade', True)
        if k == 'cape':
            p.bow(512, 547, GOLD, PAPER)
        else:
            for y in [583, 610, 637]:
                p.oval(482, y, 5, 5, PAPER)
    else:
        end = 678 if k == 'raincoat' else 650
        p.path(f'M480 520 Q434 519 424 551 L436 590 L428 {end} Q512 {end+12} 596 {end} '
               'L588 590 L600 551 Q590 519 544 520 Q512 548 480 520Z')
        p.path(f'M428 {end} l1 -11 Q512 {end-1} 595 {end-11} l1 11 Q512 {end+12} 428 {end}Z', 'shade')
        p.path('M473 518 Q511 536 551 518 L562 538 Q512 567 462 538Z', 'shade')
        p.path(f'M512 550 L512 {end+5}', PAPER, width=6)
        p.path('M450 621 L481 605', 'shade', True, 10)
        p.path('M450 616 L481 600', PAPER, True, 5)
        if k == 'raincoat':
            for y in [566, 598, 630]:
                p.oval(526, y, 6, 6, PAPER)
        else:
            p.oval(512, 562, 7, 10, GOLD)


def neck(k, p):
    if k == 'scarf':
        p.path('M531 544 Q535 600 569 617 L588 596 Q553 568 561 537Z', 'shade')
        p.path('M464 517 Q512 533 560 517 Q583 533 566 555 Q512 579 458 555 Q441 533 464 517Z')
        p.path('M463 545 Q505 563 554 542', 'shade', width=6)
    elif k == 'bow':
        p.path('M474 527 Q512 549 550 527', 'shade', width=10)
        p.path('M507 546 L477 589 L498 584 L512 555Z', 'shade', True)
        p.path('M512 540 C448 491 448 598 512 550Z', 'main', True)
        p.oval(512, 545, 12, 15, 'shade')
    else:
        chain = 'M477 523 Q472 558 512 573 Q552 558 547 523'
        p.path(chain, COCOA, width=8)
        p.path(chain, GOLD, width=4)
        if k == 'pearls':
            for x, y in [(477, 528), (479, 543), (486, 556), (498, 566), (512, 573)]:
                p.oval(x, y, 9, 9, COCOA, x != 512)
                p.oval(x, y-1, 7, 7, 'main', x != 512)
        else:
            jewel = p.heart if k == 'heart' else p.star
            jewel(512, 583, 25, COCOA)
            jewel(512, 582, 20, 'main')


def back(k, p):
    x, y = BACK
    if k == 'cape':
        p.path('M443 542 Q512 516 581 542 L709 787 Q512 826 315 787Z')
        p.path('M447 550 L349 787 L400 788Z', 'shade', True)
    elif k == 'backpack':
        p.path('M512 529 Q361 508 379 681 Q380 745 512 726 Q644 745 645 681 Q663 508 512 529Z', 'shade')
        p.oval(394, 676, 35, 53, 'main', True)
        p.oval(400, 686, 31, 37, PAPER, True)
        p.star(400, 692, 16, GOLD, pair=True)
    elif k == 'angel':
        for i in range(3):
            edge, tip = 231+i*25, 463+i*69
            p.path(f'M{x} {y} C314 532 230 380 {edge} {tip} Q{edge+7} {tip+103} 444 638Z'
                   if i == 0 else f'M490 576 Q{edge-60} {tip-43} {edge} {tip} Q{edge+6} {tip+88} 460 638Z',
                   'shade', True)
            p.path(f'M488 577 Q{edge-27} {tip-86} {edge+11} {tip} Q{edge+15} {tip+47} 460 621Z',
                   'main', True)
    elif k == 'bat':
        p.path('M512 584 Q290 395 218 575 Q293 555 301 625 Q369 603 385 677 L512 598Z', 'main', True)
        p.path('M301 621 Q305 555 328 515 L385 670 Q366 573 328 515Z', 'shade', True)
    else:
        for outer, inner, cx, cy in [
            ('M501 600 C303 334 196 410 232 522 C255 595 368 615 501 600Z',
             'M473 588 C310 391 228 436 255 515 C279 572 353 585 473 588Z', 289, 505),
            ('M466 584 C202 598 223 802 353 729 Q410 701 466 584Z',
             'M444 600 C233 628 261 771 347 709 Q399 677 444 600Z', 313, 675)]:
            p.path(outer, 'shade', True)
            p.path(inner, 'main', True)
            if k == 'fairy':
                p.heart(cx, cy, 17, PAPER, pair=True)
            else:
                p.oval(cx, cy, 20, 20, GOLD, True)
            p.oval(cx+30, cy+21, 8, 8, PAPER, True)

def socks(k, p):
    y = {'tights': 691, 'thigh': 735, 'knee': 769, 'hearts': 776, 'stripes': 775}.get(k, 805)
    p.path(f'M428 {y} Q457 {y+5} 485 {y} L486 854 Q488 874 451 875 '
           'Q403 874 422 844 L428 831Z', 'main', True)
    p.path(f'M429 {y+6} Q457 {y+11} 484 {y+6}', 'shade', True, width=9)
    if k == 'stripes':
        for i in range(3):
            p.path(f'M431 {y+19+15*i} l51 2', ROSE, True, width=7)
    elif k == 'hearts':
        p.heart(456, 801, 10, ROSE, pair=True)
    elif k == 'frilly':
        for x in range(428, 486, 14):
            p.oval(x, y, 10, 8, 'main', True)


def shoes(k, p):
    tall = k in ('rain', 'boots', 'skates', 'hightops')
    if tall:
        p.path('M422 787 Q453 793 491 787 L489 854 L425 854Z', 'main', True)
        p.path('M423 791 Q457 797 490 791', 'shade', True, 10)
    p.path('M426 826 Q465 811 487 824 Q497 830 497 859 Q496 876 447 876 '
           'Q399 876 405 852 Q406 838 426 826Z', 'main', True)
    p.path('M405 856 Q439 870 497 854 L497 862 Q496 876 447 876 Q403 876 405 856Z', 'shade', True)
    if k in ('sneakers', 'skates', 'hightops'):
        for y in range(804 if tall else 827, 846, 12):
            p.path(f'M438 {y} l31 1', PAPER, True, width=5)
        p.path('M413 846 Q429 836 446 857 Q418 860 409 853Z', PAPER, True)
    if k in ('maryjane', 'ballet', 'glitter', 'sandals'):
        p.oval(457, 828, 26, 9, OAT, True)
        p.path('M428 823 Q453 833 487 824', 'shade', True, 8)
        p.oval(479, 827, 5, 5, GOLD, True)
    if k == 'ballet':
        for x in [450, 574]:
            p.bow(x, 833, PAPER, BERRY)
    if k == 'glitter':
        p.star(446, 845, 13, PAPER, pair=True)
    if k == 'bunny':
        for x in [438, 463]:
            p.oval(x, 815, 10, 21, 'main', True)
            p.oval(x, 815, 5, 13, ROSE, True)
            p.oval(x, 842, 4, 5, NAVY, True)
        p.heart(450, 849, 6, ROSE, pair=True)
    if k == 'skates':
        p.path('M411 870 L491 870', NAVY, True, 7)
    if k == 'sandals':
        p.path('M418 844 L480 850', PAPER, True, 7)


# Explicit colorways keep garment families stable across rebuilds and dyes.
PALETTE = {
    'dress': 'aline:0 princess:1 gown:2 sun:3 party:4 sailor:1 mermaid:6 frilly:0 pinafore:8 '
             'magic:9 bunnypj:8 star:1 tulip:0 ballerina:5 rainbow:8 hearts:3 pumpkin:4 witchy:9 cake:4',
    'top': 'tee:1 hoodie:0 sweater:2 blouse:8 tank:1 long:3 puff:0 sailor:8 crop:2 ruffle:3 star:9 '
           'vest:1 turtle:1 heart:8 bowblouse:8 rainbow:8 snowflake:1',
    'bottom': 'skirt:3 tutu:0 shorts:4 pants:1 overalls:3 pleated:9 leggings:3 long:0 tiered:4 bubble:1',
    'outer': 'cardigan:0 jacket:1 raincoat:2 cape:3',
    'neck': 'pearls:8 heart:0 bow:1 scarf:3 star:2',
    'back': 'fairy:1 angel:8 butterfly:4 bat:9 backpack:3 cape:0',
    'socks': 'ankle:8 frilly:0 knee:1 stripes:8 thigh:8 tights:3 hearts:8',
    'shoes': 'sneakers:1 maryjane:0 boots:4 rain:2 ballet:3 sandals:4 bunny:8 skates:0 hightops:1 glitter:2'
}


def install(manifest):
    manifest['body'] = body()
    renderers = dict(dress=dress, top=top, bottom=bottom, outer=jacket, neck=neck,
                     back=back, socks=socks, shoes=shoes)
    for item_id, item in manifest['items'].items():
        cat = item['category']
        if cat not in renderers:
            continue
        name = item_id.split('_', 1)[1]
        colors = dict(pair.split(':') for pair in PALETTE[cat].split())
        p = Piece(int(colors[name]))
        renderers[cat](name, p)
        box = union_bbox(p.parts)
        item.update(parts=p.parts, bbox=box, thumb=thumb_box(box))
