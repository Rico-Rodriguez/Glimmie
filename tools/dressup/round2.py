"""Round 2: face shapes, noses, makeup, earrings."""
from geom import *
from body import HEAD_PTS, EYE_L
from clothes import item
from face import feature, line


def faces():
    # Preserve each pick's character without giving even the heart a sharp chin.
    offsets = {'face_round': (0, 0, 0), 'face_chubby': (8, 4, 0),
               'face_heart': (0, -13, 5), 'face_oval': (-7, -4, 7),
               'face_soft': (2, 6, 4)}
    out = []
    for name, (width, jaw, chin) in offsets.items():
        pts = [(x - (width if 2 <= i <= 5 else jaw if i in (6, 7) else 0),
                y + (chin if i == 8 else chin * .5 if i == 7 else 0))
               for i, (x, y) in enumerate(HEAD_PTS)]
        ear = 157 - width
        shapes = [{'d': ellipse(x, 332, 13, 17), 'f': 'skin'} for x in (ear, 600-ear)]
        # Keep the two inner-ear marks separate: the broadest path must
        # be the head contour, also used to clip painted makeup.
        fold = smooth_open([(ear-8, 331), (ear-5, 326), (ear, 328)])
        shapes += [line(fold, 3, 'a', .7), line(mirror_path(fold), 3, 'a', .7),
                   {'d': sym(pts), 'f': 'c'},
                   {'d': sym([(x, y - max(0, y-314) * .078) for x, y in pts]), 'f': 'skin'}]
        out.append(feature(name, 'face', 20, shapes, 'skin'))
    return out


def noses():
    tiny = line('M295 336 C298 340 302 340 305 336', 4.5)
    shapes = {'n_none': [], 'n_dot': [tiny],
              'n_hook': [line('M301 331 C304 337 304 339 297 339', 3.8)],
              'n_button': [{'d': ellipse(300, 337, 7, 4.8), 'f': 'c', 'o': .76}],
              'n_cat': [{'d': smooth_closed([(294, 334), (306, 334), (300, 341)]), 'f': 'c'}],
              'n_blush': [{'d': ellipse(300, 336, 10, 6), 'f': '#E2857E', 'o': .6}, tiny]}
    return [feature(k, 'nose', 41, v, 'skin') for k, v in shapes.items()]


def makeup():
    def m(id_, paths, default=19, opacity=1, z=42):
        shapes = [{'d': p, 'f': 'c', 'o': opacity} for d in paths for p in (d, mirror_path(d))]
        return item(id_, 'makeup', [{'z': z, 'shapes': shapes}], default=default, patternable=False)
    # A slim arc under the oval, never an opaque plane through the eye.
    return [m('mk_shadow', ['M212 307 C214 277 259 277 265 310 C253 292 227 290 212 307 Z'],
              opacity=.38, z=39),
            m('mk_liner', ['M206 295 C216 301 223 294 229 293 C224 305 212 307 206 295 Z'], 23, .8, 39),
            m('mk_glitter', [star(205, 346, 7, .4, 4), star(216, 354, 4, .4, 4)], 10),
            m('mk_gems', [star(205, 348, 8), circle(193, 345, 3), circle(217, 345, 3)], 15),
            m('mk_heart', [heart(204, 349, 10)], 4),
            m('mk_moon', ['M199 339 C190 354 207 365 216 349 C204 355 200 347 199 339 Z',
                          star(210, 341, 4, .4, 4)], 10),
            item('mk_rainbow', 'makeup', [{'z': 42, 'shapes': [
                line(both(smooth_open([(191, 350+i*4), (204, 343+i*4), (217, 350+i*4)])),
                     4.5, color) for i, color in enumerate(('#E2857E', '#F4CF65', '#74B3E0'))]}],
                 default=0, patternable=False)]


def earrings():
    out = []
    xs = (157, 443)
    def e(id_, per, default=10):
        S = []
        for x in xs: S += per(x)
        return item(id_, 'earrings', [{'z': 52, 'shapes': S}], default=default, patternable=False)
    out.append(e('er_pearl', lambda x: [{'d': circle(x, 344, 7), 'f': '#FFFFFF', 's': '#C7B9C6', 'w': 2}, {'d': circle(x - 2, 342, 2), 'f': '#FFFFFF'}], default=0))
    out.append(e('er_hoop', lambda x: [{'d': circle(x, 360, 15), 's': 'c', 'w': 4.5}]))
    out.append(e('er_star', lambda x: [{'d': smooth_open([(x, 340), (x, 354)]), 's': 'c.o', 'w': 2}, {'d': star(x, 364, 12, 0.5), 'f': 'c', 's': 'c.o', 'w': 2}], default=9))
    out.append(e('er_heart', lambda x: [{'d': smooth_open([(x, 340), (x, 352)]), 's': 'c.o', 'w': 2}, {'d': heart(x, 362, 10), 'f': 'c', 's': 'c.o', 'w': 2}], default=4))
    out.append(e('er_cherry', lambda x: [{'d': smooth_open([(x, 340), (x - 6, 360)]) + ' ' + smooth_open([(x, 340), (x + 7, 362)]), 's': '#4E9A63', 'w': 2.5},
                                         {'d': circle(x - 7, 366, 7) + ' ' + circle(x + 8, 368, 7), 'f': 'c', 's': 'c.o', 'w': 2}], default=5))
    out.append(e('er_drop', lambda x: [{'d': circle(x, 344, 4), 'f': '#F2C14E'}, {'d': smooth_closed([(x, 350), (x + 9, 368), (x, 378), (x - 9, 368)]), 'f': 'c', 's': 'c.o', 'w': 2},
                                       {'d': ellipse(x - 3, 366, 2, 4), 'f': '#FFFFFF', 'o': 0.7}], default=15))
    out.append(e('er_flower', lambda x: [{'d': flower(x, 346, 14), 'f': 'c', 's': 'c.o', 'w': 1.5}, {'d': circle(x, 346, 3), 'f': '#FFE27A'}], default=3))
    return out
