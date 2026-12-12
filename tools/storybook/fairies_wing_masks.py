"""Derive visible wing clips, never transform or crop the saved design itself.

Salon variants have four or six explicit outer SVG contours. Whole-body traces
reuse their wing fills on arms, dresses and hair. Sample the paired PNG's
original wing flats, then intersect with the *visible* traced wing paint in
native coordinates. Nothing in the app uses the source bitmap.
"""
from math import hypot
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

from bakery_flat import _flatten
from dressup_flat import emit_path, parse_path


# Reviewed source wing swatches and visible vtracer paint indices. Deliberately
# independent of kind tints, which are also used on the dress and emblem.
WING_PAINT = {
    "heart":    (["EED9D8"], (6, 7)),
    "star":     (["FBEDC1"], (9, 10)),
    "berry":    (["E6BFBF"], (7, 8)),
    "cloud":    (["FDFEFE", "E0F4F2", "EEF9F7"], (8, 9, 10, 11, 12)),
    "ribbon":   (["C1EAF6", "AEDFD7"], (0, 1, 10, 11, 12, 13)),
    "moon":     (["E3EAFC"], (6, 7)),
    "melody":   (["D5F0E8", "94D7D5"], (3, 7)),
    "peach":    (["FAC9AB"], (9,)),
    "dewdrop":  (["D1EDEC"], (0,)),
    "honey":    (["F9EAC1"], (9, 10)),
    "blossom":  (["E4B7BC"], (7, 8)),
    "silk":     (["DDF1ED", "9AD5C0"], (14, 19)),
}


def _simplify(points):
    """Douglas-Peucker with a tolerance smaller than the two-pixel inset."""
    x, y = points[0]
    dx, dy = points[-1][0] - x, points[-1][1] - y
    d, i = max((abs((a-x)*dy - (b-y)*dx), i) for i, (a, b) in enumerate(points))
    if d <= 1.25 * hypot(dx, dy):
        return [points[0], points[-1]]
    return _simplify(points[:i+1])[:-1] + _simplify(points[i:])


def _contours(mask):
    """Trace exposed pixel edges, including holes, in stable order (even-odd)."""
    px = mask.load()
    edges = {}
    left, top, right, bottom = mask.getbbox()
    for y in range(top, bottom):
        for x in range(left, right):
            if not px[x, y]:
                continue
            for a, b, nx, ny in (
                ((x, y), (x+1, y), x, y-1),
                ((x+1, y), (x+1, y+1), x+1, y),
                ((x+1, y+1), (x, y+1), x, y+1),
                ((x, y+1), (x, y), x-1, y),
            ):
                if not px[nx, ny]:
                    edges.setdefault(a, []).append(b)
    while edges:
        start = next(iter(edges))
        path = [start]
        while True:
            a = path[-1]
            path.append(edges[a].pop())
            if not edges[a]:
                del edges[a]
            if path[-1] == start:
                break
        if len(path) < 16:
            continue
        mid = len(path) // 2
        poly = _simplify(path[:mid+1])[:-1] + _simplify(path[mid:])[:-1]
        if len(poly) >= 3:
            yield ([("M", *poly[0])] + [("C", *p, *q, *q)
                                       for p, q in zip(poly, poly[1:])] + [("Z",)])


def wing_mask(stem: str, item: dict, png: Path) -> str:
    """Return one M/C/Z clip in native art coordinates, not canonical u/v."""
    if stem.startswith("wing-"):
        contours = parse_path(item["parts"][0]["d"])
        if len(contours) == 2:
            # Butterfly: each lower lobe also contains a decorative inner path.
            lower = parse_path(item["parts"][1]["d"])
            contours += [lower[0], lower[2]]
        elif len(item["parts"]) == 17:
            # Petal: a third pair is separate from the upper and middle lobes.
            contours += [parse_path(item["parts"][i]["d"])[0] for i in (1, 2)]
        if len(contours) not in (4, 6):
            raise ValueError(f"{stem}: expected four or six outer wing lobes")
        return emit_path(contours)

    kind = stem.removeprefix("fairy-")
    swatches, visible = WING_PAINT[kind]
    with Image.open(png) as src:
        original = src.convert("RGBA")
    w, h = original.size
    if [w, h] != list(item["art"]):
        raise ValueError(f"{stem}: source and trace dimensions disagree")
    rgb = original.convert("RGB")
    colors = Image.new("L", rgb.size)
    for swatch in swatches:
        ref = Image.new("RGB", rgb.size, "#" + swatch)
        r, g, b = ImageChops.difference(rgb, ref).split()
        delta = ImageChops.lighter(r, ImageChops.lighter(g, b))
        colors = ImageChops.lighter(colors, delta.point(lambda v: 255 if v <= 13 else 0))
    mask = Image.new("L", rgb.size)
    pen = ImageDraw.Draw(mask)
    for i, part in enumerate(item["parts"]):
        for poly in _flatten(parse_path(part["d"]), 1, 1, 0, 0):
            if len(poly) >= 3:
                pen.polygon(poly, 255 if i in visible else 0)
    # Exclude identical-color central bodices, skirt petals and emblems.
    pen.rectangle((0, 0, w, round(h*.40)), fill=0)
    pen.rectangle((round(.39*w), 0, round(.61*w), h), fill=0)
    if kind == "melody":
        pen.rectangle((round(.35*w), 0, round(.65*w), h), fill=0)
    if kind == "moon":
        # Moon's skirt is joined to both wings in the source and the trace.
        pen.rectangle((round(.35*w), 0, round(.65*w), h), fill=0)
        pen.rectangle((round(.30*w), round(.74*h), round(.70*w), h), fill=0)
        pen.rectangle((0, round(.79*h), w, h), fill=0)
    mask = ImageChops.darker(mask, colors)
    mask = ImageChops.darker(mask, original.getchannel("A").point(lambda a: 255 if a > 230 else 0))
    mask = mask.filter(ImageFilter.MinFilter(5))
    for x in (0, w//2):
        area = mask.crop((x, 0, x+w//2, h)).histogram()[255]
        if not .012*w*h < area < .09*w*h:
            raise ValueError(f"{stem}: suspect visible wing area on side {x}: {area}")
    return emit_path(list(_contours(mask)))


# Exact Swift FairyWingPainter upper/lower path geometry in saved u/v coordinates.
WINGS = (
    "M.06,-.04C.24,-.94,.86,-1.02,.96,-.60C1.03,-.34,.99,-.09,.84,0C.60,.16,.26,.20,.08,.14Z",
    "M.08,.12C.44,.10,.82,.28,.74,.56C.68,.84,.52,.94,.36,.88C.18,.80,.08,.56,.06,.34Z",
)
# Saved WingBrushColor base/shimmer pairs (not chapter tints).
BRUSHES = (
    ("#FF88C4", "#FFE0F2"), ("#FFA886", "#FFF0D4"), ("#F4CF65", "#FFFFD8"),
    ("#7AE4C4", "#D8FFF4"), ("#7AC8FF", "#E0F6FF"), ("#C49CFF", "#F0E4FF"),
    ("#EC82E0", "#FFE2FA"),
)
STROKES = (
    ((.34, -.54), (.52, -.73), (.75, -.73), (.93, -.56)),
    ((.24, -.39), (.42, -.56), (.63, -.60), (.83, -.55), (.94, -.43)),
    ((.16, -.23), (.45, -.42), (.72, -.42), (.94, -.28)),
    ((.12, -.06), (.46, -.26), (.70, -.24), (.90, -.13)),
    ((.13, .05), (.45, -.06), (.69, -.04), (.78, .01)),
    ((.15, .19), (.42, .22), (.58, .30), (.68, .44)),
    ((.15, .32), (.44, .37), (.59, .51), (.63, .65)),
    ((.19, .52), (.39, .56), (.48, .68), (.47, .78)),
)


def design(im, center, half, unit, item, dest, masked=True, items=None):
    """Proof-only dense saved design, before/after the second, artwork clip."""
    from bakery_flat import draw_item
    from PIL import ImageColor

    w, h = half
    x0, y0 = round(center[0] - w - 2), round(center[1] - h - 2)
    cx, cy = center[0] - x0, center[1] - y0
    size = round(2*w+5), round(2*h+5)
    layer = Image.new("RGBA", size)
    canonical = Image.new("L", size)
    for side in (-1, 1):
        def point(u, v):
            return round(cx + side * u * w), round(cy + v * h)

        for d in WINGS:
            for poly in _flatten(parse_path(d), side * w, h, cx, cy):
                ImageDraw.Draw(canonical).polygon(poly, 255)
        pen = ImageDraw.Draw(layer)
        for i, seq in enumerate(STROKES):
            a, b = BRUSHES[i % len(BRUSHES)]
            lw = max(2.2 * unit, .088 * min(w, h))
            pts = [point(*p) for p in seq]
            for color, width, alpha in ((a, lw, 209), (b, lw * .42, 158)):
                rgba = ImageColor.getrgb(color) + (alpha,)
                pen.line(pts, rgba, width=max(1, round(width)), joint="curve")
                r = width / 2
                for x, y in [pts[0], pts[-1]]:
                    pen.ellipse((x-r, y-r, x+r, y+r), fill=rgba)
        for u, v in ((.77, -.32), (.87, -.49), (.44, -.57), (.57, .06), (.34, .46), (.37, .69)):
            x, y = point(u, v)
            r = max(2.2 * unit, .048 * min(w, h))
            pen.polygon([(x, y-r), (x+.3*r, y-.3*r), (x+r, y), (x+.3*r, y+.3*r),
                         (x, y+r), (x-.3*r, y+.3*r), (x-r, y), (x-.3*r, y-.3*r)], "#FFF4FC")
        if items:
            r = max(4.2 * unit, min(w, h) * .115)
            for u, v, name, tint in ((.57, -.42, "star", "#F4CF65"), (.46, .43, "heart", "#FF88C4")):
                x, y = point(u, v)
                draw_item(pen, items["stamp-" + name], (x-r, y-r, 2*r, 2*r), tint)
    if masked:
        ox, oy, aw, ah = item["artRect"]
        dx, dy, dw, dh = dest
        sx, sy = dw/aw, dh/ah
        clip = Image.new("1", size)
        for poly in _flatten(parse_path(item["wingMask"]), sx, sy, dx-x0-ox*sx, dy-y0-oy*sy):
            ring = Image.new("1", size)
            ImageDraw.Draw(ring).polygon(poly, 1)
            clip = ImageChops.logical_xor(clip, ring)
        canonical = ImageChops.multiply(canonical, clip.convert("L"))
    layer.putalpha(ImageChops.multiply(layer.getchannel("A"), canonical))
    im.alpha_composite(layer, (x0, y0))
