"""Full-screen scenes, drawn in a 1200x900 canvas (aspect-filled behind the doll)."""
import math, random
from geom import *

W, H = 1200, 900

def bg(id_, S, sky=None):
    return {'id': id_, 'cat': 'bg', 'color': None, 'layers': [{'z': 0, 'shapes': S}]}

def rect(x, y, w, h):
    return poly([(x, y), (x + w, y), (x + w, y + h), (x, y + h)])

def cloud(cx, cy, s=1.0):
    return ' '.join(circle(cx + dx * s, cy + dy * s, r * s) for dx, dy, r in ((-50, 10, 34), (-10, -12, 46), (40, 4, 38), (78, 18, 26), (-80, 24, 22))) + ' ' + rrect(cx - 100 * s, cy + 10 * s, 200 * s, 34 * s, 17 * s)

def hill(y, amp, n, x0=-50, x1=1250):
    pts = [(x0, H + 10)]
    for i in range(n + 1):
        x = x0 + (x1 - x0) * i / n
        pts.append((x, y - amp * math.sin(i * 1.7 + y)))
    pts.append((x1, H + 10))
    return smooth_closed(pts, 0.8)

def tree(x, y, s=1.0, top='#8CB88E', trunk='#A8825A'):
    return [{'d': rrect(x - 14 * s, y - 90 * s, 28 * s, 100 * s, 10 * s), 'f': trunk, 's': '#7D5C3E', 'w': 3.5},
            {'d': ' '.join(circle(x + dx * s, y + dy * s, r * s) for dx, dy, r in ((0, -150, 70), (-50, -110, 50), (50, -110, 50))), 'f': top, 's': '#67946A', 'w': 3.5}]

def flower_spr(x, y, col, s=1.0):
    return [{'d': smooth_open([(x, y), (x, y + 30 * s)]), 's': '#67946A', 'w': 3.5},
            {'d': flower(x, y, 22 * s), 'f': col, 's': '#D8C5A3', 'w': 2}, {'d': circle(x, y, 5 * s), 'f': '#F4CF65'}]

def sparkles(n, seed, col='#FDF8EE', area=(0, 0, W, 500), r=(6, 14)):
    random.seed(seed)
    return [{'d': ' '.join(star(random.uniform(area[0], area[2]), random.uniform(area[1], area[3]), random.uniform(*r), 0.35, 4) for _ in range(n)), 'f': col, 'o': 0.85}]

def all_bgs():
    out = []
    # 1 sunlit Queenslander bedroom (cream VJ walls, honey oak floor, eucalyptus window, diagonal sunbeam)
    S = [{'d': rect(0, 0, W, H), 'f': '#FDF8EE'}]
    S += [{'d': ' '.join(rect(x, 0, 3, 660) for x in range(60, W, 86)), 'f': '#EFE5D1'}]
    S += [{'d': rect(0, 636, W, 24), 'f': '#F4EBD9'}, {'d': rect(0, 660, W, 240), 'f': '#DFC096'},
          {'d': ' '.join(rect(0, y, W, 3) for y in range(705, 900, 54)), 'f': '#C9A47A'}]
    # Window with sky, flat clouds, eucalyptus hills & veranda-mint curtains
    S += [{'d': rrect(112, 118, 250, 316, 22), 'f': '#DCEEFB', 's': '#C9A47A', 'w': 14},
          {'d': hill(352, 22, 3, 118, 356), 'f': '#8CB88E'},
          {'d': cloud(206, 200, 0.48), 'f': '#FDF8EE'},
          {'d': rect(232, 118, 10, 316) + ' ' + rect(112, 270, 250, 10), 'f': '#C9A47A'},
          {'d': smooth_closed([(88, 106), (178, 110), (164, 300), (128, 456), (82, 456)]), 'f': '#8EC7BA', 's': '#66A395', 'w': 3.5},
          {'d': smooth_closed([(386, 106), (296, 110), (310, 300), (346, 456), (392, 456)]), 'f': '#8EC7BA', 's': '#66A395', 'w': 3.5},
          {'d': rrect(72, 92, 330, 18, 9), 'f': '#A8825A'}]
    # Diagonal afternoon sunbeam
    S += [{'d': poly([(130, 118), (350, 118), (790, 900), (330, 900)]), 'f': '#FFFDF4', 'o': 0.28}]
    # Woven cream-and-sky oval rug
    S += [{'d': ellipse(590, 792, 330, 64), 'f': '#F4EBD9'},
          {'d': ellipse(590, 792, 274, 46), 'f': '#DCEEFB', 's': '#74B3E0', 'w': 5, 'o': 0.72}]
    # Potted eucalyptus fern & warm wall shelf
    S += [{'d': ellipse(724, 598, 22, 52, -26) + ' ' + ellipse(764, 594, 22, 52, 24), 'f': '#8CB88E'},
          {'d': ellipse(744, 582, 18, 56, 0), 'f': '#67946A'},
          {'d': poly([(716, 614), (772, 614), (762, 666), (726, 666)]), 'f': '#E2857E'},
          {'d': rrect(710, 606, 68, 12, 5), 'f': '#F3B397'}]
    S += [{'d': rrect(856, 290, 220, 16, 6), 'f': '#C9A47A', 's': '#A8825A', 'w': 3},
          {'d': rrect(878, 240, 40, 50, 8), 'f': '#8EC7BA', 's': '#66A395', 'w': 3},
          {'d': star(958, 262, 26, 0.5), 'f': '#F4CF65', 's': '#D9AE3B', 'w': 3},
          {'d': circle(1030, 266, 22), 'f': '#F3B397', 's': '#D78F71', 'w': 3}]
    out.append(bg('bg_bedroom', S))
    # 2 park
    S = [{'d': rect(0, 0, W, H), 'g': ['#74B3E0', '#DCEEFB']}, {'d': circle(1040, 120, 58), 'f': '#F4CF65'}, {'d': circle(1040, 120, 82), 'f': '#F4CF65', 'o': 0.25},
         {'d': cloud(250, 130) + ' ' + cloud(700, 90, 0.8), 'f': '#FDF8EE'},
         {'d': hill(560, 40, 4), 'f': '#B4D3B5'}, {'d': hill(650, 30, 5), 'f': '#8CB88E', 's': '#67946A', 'w': 3.5}]
    S += tree(140, 640, 1.2) + tree(1060, 660, 1.0)
    S += [{'d': smooth_closed([(480, 900), (560, 680), (640, 680), (760, 900)]), 'f': '#F4EBD9'}]
    for i, (x, y) in enumerate(((300, 760), (380, 820), (860, 770), (960, 830), (240, 850), (1000, 740))):
        S += flower_spr(x, y, ['#F3B397', '#FDF8EE', '#8E9ED6', '#F4CF65'][i % 4])
    out.append(bg('bg_park', S))
    # 3 beach
    S = [{'d': rect(0, 0, W, H), 'g': ['#FCE5DA', '#FDF8EE']}, {'d': circle(880, 300, 86), 'f': '#F2A45A', 'o': 0.88},
         {'d': rect(0, 380, W, 260), 'g': ['#74B3E0', '#DCF2EC']},
         {'d': ' '.join(smooth_open([(x, y), (x + 30, y - 8), (x + 60, y)]) for x, y in ((120, 440), (420, 480), (760, 450), (980, 520), (260, 560))), 's': '#FDF8EE', 'w': 5, 'o': 0.8},
         {'d': smooth_closed([(-20, 640), (300, 600), (700, 620), (1220, 590), (1220, 910), (-20, 910)]), 'f': '#F4EBD9'},
         {'d': ' '.join(ellipse(x, y, 16, 11) for x, y in ((200, 780), (900, 820), (1040, 720))), 'f': '#F3B397', 's': '#D78F71', 'w': 3},
         {'d': star(380, 830, 22, 0.5, round_=0.4), 'f': '#F2A45A', 's': '#D6833A', 'w': 3}]
    S += [{'d': smooth_open([(1080, 760), (1060, 600), (1000, 470)]), 's': '#A8825A', 'w': 26}]
    S += [{'d': ' '.join(ellipse(1000 + math.cos(a) * 80, 470 + math.sin(a) * 30, 80, 20, math.degrees(a)) for a in (-2.6, -1.9, -1.2, -0.5, 0.3)), 'f': '#8CB88E', 's': '#67946A', 'w': 3.5}]
    out.append(bg('bg_beach', S))
    # 4 castle
    S = [{'d': rect(0, 0, W, H), 'g': ['#DCEEFB', '#FCE5DA']}, {'d': cloud(200, 160, 0.9) + ' ' + cloud(980, 110, 0.7), 'f': '#FDF8EE', 'o': 0.92}]
    S += [{'d': hill(700, 30, 4), 'f': '#B4D3B5'}]
    cx = 600
    S += [{'d': rect(cx - 220, 380, 440, 330), 'f': '#FDF8EE', 's': '#D8C5A3', 'w': 4}]
    for x, h in ((cx - 250, 300), (cx + 250, 300), (cx - 110, 250), (cx + 110, 250), (cx, 180)):
        w = 100 if x in (cx - 250, cx + 250, cx) else 80
        S += [{'d': rect(x - w / 2, h, w, 710 - h), 'f': '#F4EBD9', 's': '#D8C5A3', 'w': 4},
              {'d': poly([(x - w / 2 - 14, h), (x, h - 110), (x + w / 2 + 14, h)]), 'f': '#E2857E', 's': '#C2655E', 'w': 4},
              {'d': rrect(x - 14, h + 50, 28, 44, 14), 'f': '#8E9ED6', 's': '#6B7BB5', 'w': 3},
              {'d': poly([(x, h - 110), (x, h - 150), (x + 34, h - 138), (x, h - 126)]), 'f': '#F4CF65', 's': '#D9AE3B', 'w': 2.5}]
    S += [{'d': smooth_closed([(cx - 60, 710), (cx - 60, 600), (cx, 560), (cx + 60, 600), (cx + 60, 710)]), 'f': '#C9A47A', 's': '#A8825A', 'w': 4}]
    S += [{'d': hill(790, 20, 5), 'f': '#8CB88E', 's': '#67946A', 'w': 3.5}] + sparkles(14, 4, '#FDF8EE', (0, 0, W, 360))
    out.append(bg('bg_castle', S))
    # 5 night sky
    S = [{'d': rect(0, 0, W, H), 'g': ['#243447', '#4E6582']}, {'d': circle(960, 180, 80), 'f': '#FDF2CC'}, {'d': circle(1000, 150, 74), 'f': '#31455E'}]
    S += sparkles(40, 5, '#FDF2CC', (0, 0, W, 600), (4, 12))
    S += [{'d': hill(720, 40, 4), 'f': '#3D546F'}, {'d': hill(800, 30, 5), 'f': '#4B6584'}]
    S += [{'d': ' '.join(circle(x, y, 4) for x, y in ((200, 700), (260, 760), (900, 720), (1000, 780), (640, 820))), 'f': '#F4CF65'},
          {'d': ' '.join(circle(x, y, 12) for x, y in ((200, 700), (260, 760), (900, 720), (1000, 780), (640, 820))), 'f': '#F4CF65', 'o': 0.25}]
    out.append(bg('bg_night', S))
    # 6 pastel treat hills
    S = [{'d': rect(0, 0, W, H), 'g': ['#FCE5DA', '#FDF8EE']}, {'d': cloud(300, 140) + ' ' + cloud(900, 180, 0.8), 'f': '#FDF8EE'},
         {'d': hill(640, 50, 3), 'f': '#E3E8F8'}, {'d': hill(720, 30, 4), 'f': '#DCF2EC', 's': '#8EC7BA', 'w': 3.5}]
    for x, y, c in ((160, 520, '#E2857E'), (1040, 500, '#F2A45A'), (880, 600, '#8E9ED6')):
        S += [{'d': rect(x - 6, y, 12, 240), 'f': '#FDF8EE', 's': '#D8C5A3', 'w': 3}, {'d': circle(x, y, 60), 'f': c, 's': '#FDF8EE', 'w': 7}]
        sp = [(x + math.cos(k * 0.5) * (4 + k * 1.6), y + math.sin(k * 0.5) * (4 + k * 1.6)) for k in range(32)]
        S += [{'d': smooth_open(sp), 's': '#FDF8EE', 'w': 7}]
    S += [{'d': smooth_closed([(330, 800), (350, 720), (450, 720), (470, 800)]), 'f': '#DFC096', 's': '#A8825A', 'w': 3.5},
          {'d': cloud(400, 690, 0.5), 'f': '#FDF8EE', 's': '#E6D7BC', 'w': 3}, {'d': circle(400, 660, 14), 'f': '#C2655E'}]
    S += sparkles(20, 6, '#FDF8EE', (0, 0, W, 500))
    out.append(bg('bg_candy', S))
    # 7 flower garden
    S = [{'d': rect(0, 0, W, H), 'g': ['#DCEEFB', '#FDF8EE']}, {'d': cloud(600, 120, 0.9), 'f': '#FDF8EE'}]
    S += [{'d': rect(0, 600, W, 300), 'f': '#8CB88E'}]
    S += [{'d': ' '.join(rrect(x, 470, 34, 170, 12) for x in range(10, W, 60)), 'f': '#FDF8EE', 's': '#E6D7BC', 'w': 3}, {'d': rect(0, 520, W, 22) + ' ' + rect(0, 590, W, 22), 'f': '#FDF8EE', 's': '#E6D7BC', 'w': 3}]
    random.seed(7)
    for i in range(26):
        x = random.uniform(20, 1180); y = random.uniform(640, 880)
        S += flower_spr(x, y, ['#F3B397', '#FDF8EE', '#8E9ED6', '#F4CF65', '#E2857E'][i % 5], random.uniform(0.8, 1.3))
    for x, y in ((240, 300), (960, 240)):
        S += [{'d': ellipse(x - 18, y, 18, 24, -20) + ' ' + ellipse(x + 18, y, 18, 24, 20), 'f': '#F3B397', 's': '#D78F71', 'w': 3}, {'d': ellipse(x, y, 4, 16), 'f': '#2E4057'}]
    out.append(bg('bg_garden', S))
    # 8 under the sea
    S = [{'d': rect(0, 0, W, H), 'g': ['#9BD3DA', '#5E9CA8']}]
    S += [{'d': ' '.join(smooth_open([(x, 0), (x + 120, 900)]) for x in range(-200, 1300, 180)), 's': '#FDF8EE', 'w': 40, 'o': 0.12}]
    S += [{'d': smooth_closed([(-20, 760), (300, 720), (700, 740), (1220, 710), (1220, 910), (-20, 910)]), 'f': '#E8D2AA'}]
    for x in (120, 200, 1000, 1100):
        S += [{'d': smooth_open([(x, 760), (x - 20, 680), (x + 16, 600), (x - 10, 520)]), 's': '#67946A', 'w': 18}]
    S += [{'d': ' '.join(circle(950 + dx, 720 + dy, r) for dx, dy, r in ((0, 0, 30), (30, -30, 24), (-30, -40, 20), (10, -70, 16))), 'f': '#F3B397', 's': '#D78F71', 'w': 3.5}]
    random.seed(8)
    S += [{'d': ' '.join(circle(random.uniform(0, W), random.uniform(0, 700), random.uniform(6, 16)) for _ in range(24)), 's': '#FDF8EE', 'w': 3, 'o': 0.7}]
    for x, y, c in ((260, 300, '#F2A45A'), (980, 420, '#F4CF65')):
        S += [{'d': ellipse(x, y, 40, 26), 'f': c, 's': '#C98344', 'w': 3.5}, {'d': poly([(x + 36, y), (x + 70, y - 24), (x + 70, y + 24)]), 'f': c, 's': '#C98344', 'w': 3.5},
              {'d': circle(x - 18, y - 4, 5), 'f': '#2E4057'}]
    out.append(bg('bg_sea', S))
    # 9 stage
    S = [{'d': rect(0, 0, W, H), 'f': '#2E4057'}, {'d': poly([(470, 0), (730, 0), (900, 900), (300, 900)]), 'f': '#FDF2CC', 'o': 0.22},
         {'d': ellipse(600, 800, 420, 80), 'f': '#FDF2CC', 'o': 0.28}, {'d': rect(0, 720, W, 180), 'f': '#C9A47A'}, {'d': rect(0, 720, W, 12), 'f': '#A8825A'}]
    for side in (1, -1):
        x0 = 0 if side == 1 else W
        S += [{'d': smooth_closed([(x0, 0), (x0 + side * 300, 0), (x0 + side * 220, 300), (x0 + side * 260, 760), (x0, 760)]), 'f': '#E2857E', 's': '#C2655E', 'w': 4},
              {'d': ' '.join(smooth_open([(x0 + side * k, 20), (x0 + side * (k - 30), 740)]) for k in (70, 140, 210)), 's': '#C2655E', 'w': 4}]
    S += [{'d': smooth_closed([(0, 0), (W, 0), (W, 70), (1000, 110), (800, 80), (600, 112), (400, 80), (200, 110), (0, 70)]), 'f': '#C2655E', 's': '#A04A44', 'w': 4}]
    S += sparkles(18, 9, '#F4CF65', (200, 120, 1000, 600))
    out.append(bg('bg_stage', S))
    # 10 snow day
    S = [{'d': rect(0, 0, W, H), 'g': ['#B8D4EA', '#FDF8EE']}, {'d': hill(620, 40, 4), 'f': '#FDF8EE', 's': '#DCEEFB', 'w': 4}]
    for x, y, s in ((140, 640, 1.2), (1060, 620, 1.0), (980, 680, 0.7)):
        S += [{'d': poly([(x, y - 220 * s), (x + 80 * s, y - 60 * s), (x - 80 * s, y - 60 * s)]) + ' ' + poly([(x, y - 160 * s), (x + 100 * s, y), (x - 100 * s, y)]), 'f': '#67946A', 's': '#4C724F', 'w': 3.5},
              {'d': ' '.join(ellipse(x + dx * s, y + dy * s, 26 * s, 8 * s) for dx, dy in ((-30, -10), (40, -70), (-10, -150))), 'f': '#FDF8EE'}]
    S += [{'d': circle(860, 760, 60) + ' ' + circle(860, 670, 44), 'f': '#FDF8EE', 's': '#D8C5A3', 'w': 3.5}, {'d': poly([(860, 668), (900, 676), (860, 682)]), 'f': '#F2A45A'},
          {'d': circle(846, 656, 5) + ' ' + circle(874, 656, 5), 'f': '#2E4057'}, {'d': rrect(820, 698, 80, 16, 8), 'f': '#E2857E'}]
    random.seed(10)
    S += [{'d': ' '.join(circle(random.uniform(0, W), random.uniform(0, 860), random.uniform(4, 9)) for _ in range(60)), 'f': '#FDF8EE', 'o': 0.9}]
    out.append(bg('bg_snow', S))
    # 11 rainbow sky
    S = [{'d': rect(0, 0, W, H), 'g': ['#FCE5DA', '#DCEEFB']}]
    for i, c in enumerate(('#E2857E', '#F2A45A', '#F4CF65', '#8CB88E', '#74B3E0', '#8E9ED6')):
        r = 520 - i * 36
        S += [{'d': ellipse(600, 760, r, r * 0.9), 's': c, 'w': 36}]
    S += [{'d': rect(0, 740, W, 160), 'f': '#DCEEFB'}, {'d': cloud(120, 740, 1.4) + ' ' + cloud(1080, 740, 1.4) + ' ' + cloud(600, 860, 2.2), 'f': '#FDF8EE'}]
    S += sparkles(18, 11, '#FDF8EE', (0, 0, W, 400))
    out.append(bg('bg_rainbow', S))
    # 12 photo booth: warm paper polka dots
    S = [{'d': rect(0, 0, W, H), 'f': '#FDF8EE'}, {'d': ' '.join(circle(x + (30 if (y // 60) % 2 else 0), y, 10) for y in range(30, H, 60) for x in range(30, W + 60, 60)), 'f': '#E6D7BC'}]
    S += [{'d': ellipse(600, 860, 300, 50), 'f': '#F4EBD9'}]
    out.append(bg('bg_dots', S))
    return out
