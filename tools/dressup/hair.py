"""The approved B head, in the two independent wardrobe slots.

Draw at the scale of the 02-hair-framing study, with the eyes at (242, 353)
and (358, 353). Register every path once, including long locks and hair ties,
against the same eye line as the face. Keep main dye, shade and shadow as
paint roles so custom colors work exactly like the eighteen preset swatches.
"""
import math

from body import EYE_L
from geom import circle, ellipse, mirror_path, smooth_closed, sym, xform


def plane(d, color='c', opacity=1):
    return {'d': d, 'f': color, **({'o': opacity} if opacity != 1 else {})}


def register(shapes):
    scale = (300 - EYE_L[0]) / 58
    return [dict(s, d=xform(s['d'], sx=scale, oy=353, dy=EYE_L[1] - 353))
            for s in shapes]


def reflect(shapes):
    return [dict(s, d=mirror_path(s['d'])) for s in shapes]


def pair(shapes):
    return shapes + reflect(shapes)


# Crowns run from left temple to right, fringes back from right to left.
# Each fringe is a continuous silhouette, not a row of repeated scallops.
ROUND = 'M136 324 C136 223 207 177 298 177 C398 177 464 230 464 324'
SPLIT = 'M136 324 C136 199 245 158 300 188 C355 158 464 199 464 324'
HIGH = 'M136 324 C119 201 234 134 329 168 C417 161 480 238 464 324'
SHORT = 'M136 324 C135 227 190 186 299 186 C407 186 473 247 464 324'
CLASSIC = ('M136 324 C134 248 175 202 236 186 C250 167 261 170 277 179 '
           'C298 174 324 175 347 184 C412 191 469 243 464 324')

# Inside edges stop outside the lashes. The hairline, not a crop or mask,
# sets the forehead opening. The extra contour near the ear tapers to a curl.
LOCK = ('C461 367 475 403 439 431 C447 393 396 361 403 277')
CROP = 'C465 341 460 353 450 366 C450 332 429 319 403 277'
SLEEK = 'C465 382 463 414 478 456 C432 441 431 337 403 277'
TURN = ('C481 367 448 380 479 414 C515 454 472 488 497 495 '
        'C460 505 470 474 461 455 C447 430 421 426 423 386 C431 342 427 314 403 277')
# Return path along the left-hand lock, with the same tangent as the right.
RETURN = {
    LOCK: 'C204 361 153 393 161 431 C125 403 139 367 136 324',
    CROP: 'C171 319 150 332 150 366 C140 353 135 341 136 324',
    SLEEK: 'C169 337 168 441 122 456 C137 414 135 382 136 324',
    TURN: ('C173 314 169 342 177 386 C179 426 153 430 139 455 '
           'C130 474 140 505 103 495 C128 488 85 454 121 414 C152 380 119 367 136 324')
}


def cut(crown, fringe, lock=LOCK):
    return plane(' '.join([crown, lock, fringe, RETURN[lock], 'Z']))


def fringe(style):
    """Study-space cut plus a single shadow plane and a few tapered seams."""
    if style == 'swept_l':
        return reflect(fringe('swept'))
    if style == 'curly':
        # Head-hugging spirals; leave both eyebrows and the open eyes clear.
        curls = [
            plane('M118 285 C108 242 137 209 170 209 C178 170 222 165 252 181 '
                  'C280 150 331 149 350 178 C382 161 435 175 433 210 '
                  'C478 205 502 251 480 284 C524 310 506 358 479 365 '
                  'C497 404 426 407 435 371 C440 391 465 375 438 358 '
                  'C404 346 401 313 414 292 C393 294 381 285 374 266 '
                  'C361 296 316 295 306 262 C297 297 233 299 224 268 '
                  'C216 295 199 302 183 299 C199 331 183 348 165 352 '
                  'C136 390 183 386 169 362 C196 397 136 414 122 372 '
                  'C87 351 86 305 118 285 Z'),
            plane('M102 311 C91 362 149 334 143 344 C119 381 167 412 173 379 '
                  'C170 411 126 395 122 372 C102 360 87 336 102 311 Z '
                  'M225 250 C235 282 282 278 292 265 C284 293 224 304 225 250 Z '
                  'M464 224 C490 248 472 285 452 289 C491 289 493 352 441 345 '
                  'C493 363 445 400 435 371 C426 407 497 404 479 365 '
                  'C506 358 524 310 480 284 C495 261 486 235 464 224 Z', 'c.s'),
            plane('M150 281 C110 241 174 215 181 246 C188 277 157 277 163 262 '
                  'C178 271 183 248 171 242 C149 232 137 257 150 275 Z '
                  'M253 197 C278 170 319 194 293 223 C281 235 264 224 265 217 '
                  'C286 239 310 193 275 191 C265 191 260 195 253 197 Z '
                  'M374 220 C414 202 420 251 394 250 C410 243 411 215 374 220 Z', 'c.d', .57)
        ]
        return curls
    cuts = {
        'classic': (CLASSIC, 'C385 301 326 278 320 250 C318 270 325 282 333 287 '
                    'C305 301 251 289 238 261 C239 273 243 281 251 285 '
                    'C231 290 210 288 197 277', LOCK),
        'wispy': (ROUND, 'C382 269 355 249 349 225 C344 250 358 272 368 279 '
                  'C341 278 319 246 318 228 C311 254 326 276 337 286 '
                  'C313 280 294 252 289 227 C284 252 287 267 301 280 '
                  'C272 276 264 251 263 232 C258 251 256 269 243 278 '
                  'C242 265 246 259 244 244 C235 262 218 274 197 277', LOCK),
        'swept': (SPLIT, 'C356 275 318 253 276 218 C270 257 231 280 197 277', CROP),
        'blunt': (ROUND, 'C349 284 343 280 329 280 L323 253 L319 280 '
                  'C278 283 240 283 197 277', SLEEK),
        'part': (SPLIT, 'C366 268 313 252 300 216 C287 252 234 268 197 277', SLEEK),
        'ahoge': (ROUND, 'C370 294 314 267 308 232 C304 250 317 271 325 276 '
                  'C273 298 255 249 254 233 C243 259 227 271 197 277', LOCK),
        'pixie': (SHORT, 'C374 278 343 239 341 222 C340 244 351 254 356 257 '
                  'C337 256 312 239 299 213 C300 231 311 240 316 243 '
                  'C281 251 264 223 263 217 C249 246 222 274 197 277', CROP),
        'swoop': (HIGH, 'C392 261 390 252 388 238 C356 285 260 298 197 277', LOCK),
        'heart': (SPLIT, 'C378 294 337 286 300 237 C266 285 229 296 197 277', LOCK),
        'micro': (SHORT, 'C397 265 390 240 386 231 C336 226 268 226 214 231 '
                  'C210 240 203 265 197 277', CROP),
        'chunky': (HIGH, 'C396 291 355 296 352 255 C339 294 283 303 263 255 '
                   'C258 295 213 291 197 277', LOCK),
        'curtain': (SPLIT, 'C364 289 319 285 300 226 C281 285 236 289 197 277', TURN),
        'wavy_long': (HIGH, 'C398 262 381 250 365 247 C333 281 241 283 197 277', TURN),
        'spiky': ('M136 324 C128 244 160 203 223 190 L210 160 L270 176 '
                  'L291 145 L314 175 L374 151 L361 181 C431 188 479 244 464 324',
                  'L366 243 L363 277 L323 241 L312 281 L287 245 L242 282 L249 244 L197 277', CROP),
    }
    crown, bangs, lock = cuts[style]
    result = [cut(crown, bangs, lock)]
    # A single curved shadow on the turned-away temple, not a gloss ribbon.
    if lock == LOCK:
        result.append(plane('M376 200 C434 233 451 290 442 322 C436 330 413 301 404 265 '
                            'C403 318 427 367 449 393 C449 365 462 337 457 302 '
                            'C452 254 427 218 376 200 Z', 'c.s'))
    if lock == TURN:
        result += pair([plane('M145 335 C159 372 117 418 128 451 C147 489 117 494 103 495 '
                              'C128 488 85 454 121 414 C143 390 134 371 145 335 Z', 'c.s')])
    if style == 'ahoge':
        result.insert(0, plane('M294 202 C245 147 296 95 345 125 C304 134 288 155 312 195 Z'))
    if style == 'part':
        result += pair([plane('M300 194 C302 227 266 255 191 269 L172 348 '
                              'C196 284 268 302 300 222 Z', 'c.s')])
    if style in ('part', 'curtain', 'heart'):
        result += pair([plane('M279 200 '
                             'C271 230 242 246 215 249 C234 239 256 234 279 200 Z', 'c.d', .62)])
    elif style in ('swoop', 'wavy_long'):
        result += [plane('M193 271 C247 281 349 261 366 208 C371 272 264 290 193 271 Z', 'c.s'),
                   plane('M177 246 C245 250 274 224 307 201 C273 242 218 258 177 246 Z', 'c.d', .47)]
    elif style == 'swept':
        result += [plane('M197 277 C231 280 270 257 276 218 C318 253 356 275 403 277 '
                         'C373 280 310 273 276 242 C259 264 233 281 197 277 Z', 'c.s')]
    elif style == 'blunt':
        result += pair([plane('M230 205 C223 219 222 236 228 254 C229 237 227 222 230 205 Z', 'c.d', .6)])
    elif style in ('pixie', 'spiky', 'micro'):
        result += pair([plane('M209 216 C193 230 182 248 184 266 C187 253 197 232 209 216 Z', 'c.d', .54)])
    else:
        result.append(plane('M297 202 C286 223 295 246 305 268 C290 255 280 219 297 202 Z '
                            'M184 245 C176 267 172 274 170 288 C165 277 174 252 184 245 Z '
                            'M372 230 C372 246 385 261 395 262 C385 255 380 249 372 230 Z', 'c.d', .52))
    return result


PRIMARY_FRONTS = ('classic', 'wispy', 'swept', 'blunt', 'part', 'curly',
                  'ahoge', 'pixie', 'swoop', 'heart')
EXTRA_FRONTS = ('swept_l', 'micro', 'chunky', 'curtain', 'wavy_long', 'spiky')


def fronts(styles=PRIMARY_FRONTS):
    return [{'id': 'hf_' + style, 'cat': 'hairFront', 'color': 'hair',
             'layers': [{'z': 50, 'shapes': register(fringe(style))}]} for style in styles]


# A back carries the fringe that gives the cut its character when worn
# alone. An explicit hairFront replaces only that z=50 layer.
PRIMARY_BACKS = {
    'short': 'pixie', 'bob': 'classic', 'long': 'part', 'wavy': 'wavy_long',
    'medium': 'swept_l', 'curly': 'curly', 'twintails': 'wispy', 'buns': 'swept',
    'pony': 'swoop', 'braids': 'blunt', 'drills': 'curtain', 'xlong': 'part',
}
EXTRA_BACKS = {
    'sidepony': 'swept_l', 'puffs': 'heart', 'afro': 'curly', 'lowtails': 'micro',
    'halfbuns': 'chunky', 'shoulder': 'part',
}


def plait():
    # Alternate the light and shaded lobes along a tapered plait. The ribbon
    # sits at the gathering point, not at the edge of the cheek.
    locks = [plane('M147 332 C62 345 111 397 119 411 C88 453 144 480 139 515 '
                   'C135 545 162 554 174 560 C161 524 213 499 196 461 '
                   'C225 425 177 376 147 332 Z', 'c.s')]
    for i in range(3):
        left = 'M151 335 C97 346 90 390 154 423 C162 394 117 392 151 335 Z'
        right = 'M160 351 C175 377 196 387 154 424 C214 405 200 377 160 351 Z'
        for path in [left, right]:
            locks.append(plane(xform(path, sx=1 - i * .135, ox=141, oy=338,
                                     dx=i * 11, dy=i * 48)))
    locks += [
        plane('M164 510 C118 477 115 541 164 519 C201 540 209 485 164 510 Z', '#E2857E'),
        plane(circle(164, 514, 11), '#F4CF65'),
    ]
    return locks


def bun(x, y, radius):
    return [
        plane(circle(x, y, radius), 'c.s'),
        plane(ellipse(x - radius * .2, y - radius * .14, radius * .75, radius * .79, 27)),
        plane(xform('M118 227 C115 206 127 188 151 185 C131 195 126 201 118 227 Z',
                    sx=radius / 64, ox=164, oy=223, dx=x - 164, dy=y - 223), 'c.d', .56),
    ]


def cloud(x, y, rx, ry, lobes):
    # The joined outline is a single path, so overlapping curls never punch
    # transparent holes under even-odd SwiftUI fills.
    pts = []
    for n in range(lobes):
        for offset, size in ((0, .94), (.22, 1.05), (.5, 1.09), (.78, 1.05)):
            a = (n + offset) * 2 * math.pi / lobes
            pts.append((x + math.cos(a) * rx * size, y + math.sin(a) * ry * size))
    return smooth_closed(pts)


def back(style):
    top = [(300, 187), (218, 201), (157, 257), (145, 321)]
    ends = {
        'short': [(158, 395), (194, 425), (300, 439)],
        'bob': [(125, 417), (152, 459), (199, 455), (227, 472), (300, 463)],
        'long': [(131, 487), (129, 620), (155, 636), (218, 648), (300, 647)],
        'medium': [(140, 424), (107, 504), (175, 529), (228, 527), (300, 537)],
        'shoulder': [(136, 432), (122, 473), (174, 491), (300, 485)],
        'xlong': [(123, 481), (117, 643), (96, 752), (156, 781), (221, 767), (300, 787)],
        'wavy': [(139, 371), (108, 446), (129, 518), (99, 574), (138, 590),
                 (202, 580), (247, 599), (300, 595)],
    }
    cut_name = 'long' if style == 'halfbuns' else style
    silhouette = sym(top + ends.get(cut_name, ends['short']))
    if style in ('curly', 'afro'):
        dims = (300, 334, 189, 162, 12) if style == 'curly' else (300, 304, 223, 218, 15)
        return [plane(cloud(*dims), 'c.s'),
                plane(cloud(295, dims[1] - 12, dims[2] - 10, dims[3] - 19, dims[4])),
                plane(cloud(300, 355, 155, 116, 11), 'c.d', .47)]
    shapes = [plane(silhouette, 'c.s')]
    if cut_name in ends and cut_name != 'short':
        # Inset the shade so the outside edge remains warm against the room.
        shapes += [plane(xform(silhouette, sx=.84, sy=.91, oy=300), 'c.d', .46)]
    if style == 'twintails':
        shapes += pair([
            plane('M166 234 C88 176 76 289 81 362 C85 419 30 502 67 548 '
                  'C104 591 153 548 153 442 C153 376 131 324 166 234 Z', 'c.s'),
            plane('M159 241 C125 225 83 260 91 357 C97 418 57 470 63 519 '
                  'C80 541 128 507 121 420 C114 326 118 310 159 241 Z'),
            plane(ellipse(135, 254, 10, 28, 33), '#E2857E')])
    elif style in ('buns', 'halfbuns'):
        if style == 'buns':
            shapes += pair(bun(164, 223, 64) + [plane(ellipse(158, 245, 10, 44, 39), '#E2857E')])
        else:
            shapes += pair(bun(213, 181, 43))
    elif style == 'pony':
        shapes += [
            plane('M339 195 C378 71 530 141 518 272 C512 353 493 371 536 429 '
                  'C466 436 439 382 449 307 C455 254 417 207 339 195 Z', 'c.s'),
            plane('M369 182 C441 94 526 200 506 285 C504 227 442 165 369 182 Z'),
            plane(ellipse(389, 183, 12, 35, 32), '#E2857E')]
    elif style == 'braids':
        shapes += pair(plait())
    elif style == 'drills':
        spiral = [plane('M139 260 C72 285 94 439 137 552 C154 536 180 442 173 303 Z', 'c.s')]
        for i in range(5):
            spiral.append(plane(ellipse(134, 311 + 47 * i, 58 - 7 * i, 32 - 2 * i, 25)))
            spiral.append(plane(ellipse(127, 325 + 47 * i, 43 - 6 * i, 11 - i, 25), 'c.s'))
        shapes += pair(spiral)
    elif style == 'sidepony':
        shapes += [
            plane('M177 316 C58 301 106 415 55 496 C28 539 59 585 120 567 '
                  'C98 541 156 502 153 436 C153 400 148 381 177 316 Z', 'c.s'),
            plane('M160 327 C73 330 112 429 62 504 C46 529 58 546 68 554 '
                  'C61 513 139 478 130 391 C128 367 142 338 160 327 Z'),
            plane(ellipse(139, 349, 31, 10, 20), '#E2857E')]
    elif style == 'puffs':
        shapes += pair([plane(cloud(140, 219, 76, 74, 9), 'c.s'),
                        plane(cloud(135, 211, 67, 62, 9)),
                        plane(ellipse(146, 251, 10, 42, 40), '#F4CF65')])
    elif style == 'lowtails':
        shapes += pair([
            plane('M172 389 C71 382 107 498 66 529 C143 589 187 486 172 389 Z', 'c.s'),
            plane('M147 400 C105 407 99 510 78 529 C128 531 144 483 147 400 Z'),
            plane(ellipse(151, 402, 28, 11, 20), '#E2857E')])
    return shapes


def backs(styles=PRIMARY_BACKS):
    return [{'id': 'hb_' + style, 'cat': 'hairBack', 'color': 'hair',
             'layers': [{'z': 10, 'shapes': register(back(style))},
                        {'z': 50, 'shapes': register(fringe(default_front))}]}
            for style, default_front in styles.items()]
