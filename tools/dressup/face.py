"""Face B. Shared 600x900 vectors; the Storybook converter projects the same
paths onto the 1024 canvas. c and a are the category's main and accent inks."""
from geom import *
from body import EYE_L, MOUTH

PAPER = '#FDF8EE'
LASH = '#2E4057'
ROSE = '#E2857E'


def feature(id_, cat, z, shapes, color=None):
    return {'id': id_, 'cat': cat, 'color': color, 'layers': [{'z': z, 'shapes': shapes}]}


def line(d, w=5, ink='c', opacity=1):
    return {'d': d, 's': ink, 'w': w, 'o': opacity}


def shut(happy=False, dreamy=False):
    y = EYE_L[1]
    arc = [(219, y + 5), (240, y - 12), (261, y + 5)] if happy else [
        (220, y - 3), (240, y + (4 if dreamy else 7)), (260, y - 3)]
    return [line(both(smooth_open(arc, 1.45)), 7, LASH),
            line(both(smooth_open([(211, y - 4), (216, y), arc[0]])), 4, LASH)]


def closed_eyes_item():
    return feature('eyes_closed', 'special', 40, shut())


def happy_eyes():
    return feature('eyes_happy', 'special', 40, shut(True))


def eyes_item(id_, style):
    if id_ in ('e_sleepy', 'e_dreamy'):
        return feature(id_, 'eyes', 40, shut(id_ == 'e_dreamy', True), 'eye')
    rx, ry, flicks = style or (23, 28, 2)
    shapes = []
    for side in (-1, 1):
        x, y = 300 + side * (300 - EYE_L[0]), EYE_L[1]
        shapes.append({'d': ellipse(x, y, rx, ry), 'f': 'c'})
        # Every lash grows out of the oval. Both reflections face the light.
        for k in range(flicks):
            a = x + side * (rx - 6)
            b = y - ry * .53 + 7 * k
            shapes.append(line(smooth_open([(a, b), (a + side * 9, b + 1),
                                           (a + side * (17 - k * 2), b - 5)]),
                               5.2 - .9 * k))
        if id_ in ('e_heart', 'e_star'):
            emblem = heart(x + 5, y + 8, 8) if id_ == 'e_heart' else star(x + 5, y + 8, 9)
            shapes.append({'d': emblem, 'f': ROSE if id_ == 'e_heart' else '#F4CF65'})
        shapes.append({'d': circle(x - rx * .30, y - ry * .35, rx * .29), 'f': PAPER})
    return feature(id_, 'eyes', 40, shapes, 'eye')


def mouths():
    x, y = MOUTH
    def smile(w, h):
        return line(smooth_open([(x-w, y-5), (x, y+h), (x+w, y-5)], 1.4), 5.6)
    def open_smile(w, h, teeth=False):
        d = (f'M{300-w} {y-10} C{300-w} {y-8} {300+w} {y-8} {300+w} {y-10} '
             f'C{300+w} {y+h} {300-w} {y+h} {300-w} {y-10} Z')
        tongue = smooth_closed([(300-.55*w, y+.41*h), (300, y+.18*h),
                                (300+.55*w, y+.41*h), (300, y+.62*h)], 1.3)
        parts = [{'d': d, 'f': 'c'}, {'d': tongue, 'f': 'a'}]
        if teeth:
            parts.append({'d': 'M277 359 C279 369 321 369 323 359 C312 360 288 360 277 359 Z',
                          'f': PAPER})
        return parts
    shapes = {
        'm_smile': open_smile(23, 19),
        'm_open': [smile(20, 7)],
        'm_cat': [line(both('M281 365 C285 374 296 373 300 367'), 5)],
        'm_o': [{'d': ellipse(x, y, 11, 14), 'f': 'c'},
                {'d': ellipse(x, y + 8, 6, 3.5), 'f': 'a'}],
        'm_grin': open_smile(31, 35, True),
        'm_tongue': [smile(19, 4), {'d': 'M298 371 C297 389 317 387 314 367 Z', 'f': 'a'}],
        'm_fang': [smile(20, 6), {'d': 'M304 374 L313 370 L311 381 Z',
                                   'f': PAPER},
                               line('M304 374 L313 370 L311 381 Z', 2)],
        'm_pout': [line('M287 372 C295 363 305 363 313 372', 5.5),
                   line('M296 378 L304 378', 3, 'a')],
        'm_wavy': [line(smooth_open([(281, 369), (290, 365), (300, 370),
                                     (310, 365), (319, 369)]), 4.5)],
        'm_kiss': [{'d': heart(x, y, 11), 'f': 'a'}, line(heart(x, y, 11), 2)],
        'm_big': open_smile(34, 39),
        'm_tiny': [line('M289 366 C296 371 304 371 311 366', 4.5)]}
    return [feature(k, 'mouth', 41, v) for k, v in shapes.items()]


def blushes():
    def flush(rx, ry, opacity):
        return {'d': both(ellipse(204, 349, rx, ry)), 'f': 'c', 'o': opacity}
    freckles = ' '.join(circle(x, y, 2.7) for x, y in
                        [(195, 347), (204, 342), (213, 346), (201, 354), (211, 355)])
    shapes = {
        'b_none': [],
        'b_soft': [flush(24.5, 14, .45)],
        'b_lines': [flush(22, 12, .31), line(both('M198 345 L195 351 M207 345 L204 351'), 3, 'a', .53)],
        'b_freckles': [flush(24, 13, .26), {'d': both(freckles), 'f': 'a', 'o': .83}],
        'b_hearts': [flush(24, 13, .29), {'d': both(heart(204, 348, 11)), 'f': ROSE}],
        'b_stars': [flush(24, 13, .29), {'d': both(star(204, 348, 11)), 'f': '#F4CF65'}],
        'b_rosy': [flush(26, 16, .70)]}
    return [feature(k, 'cheeks', 39, v) for k, v in shapes.items()]


def brows():
    arcs = {'br_soft': 'M226 269 C236 263 248 264 256 271',
            'br_happy': 'M226 264 C235 256 248 256 256 265',
            'br_worried': 'M226 274 C237 275 249 272 255 264',
            'br_angry': 'M226 265 C238 265 247 269 255 276',
            'br_short': 'M230 269 C236 266 243 266 248 269',
            'br_none': None}
    return [feature(k, 'brows', 56, [line(both(d), 5.2, 'c', .73)] if d else [], 'hair')
            for k, d in arcs.items()]
