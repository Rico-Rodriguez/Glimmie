#!/usr/bin/env python3
"""Build / validate / sheet-render the Sunlit Storybook DressUp flat manifest.

Production flow (Dec 11, 2026): the wardrobe / hair / face / pet assets were
generated as sprite pages, sliced and vtracer-traced into per-item SVGs in the
production folders (character-wardrobe, character-wardrobe-wave2,
dressup-pets, backdrops-queue). This tool converts those SVGs into ONE bundled
manifest, `App/Resources/Games/Storybook/storybook-dressup.json`
(schema `glimmie.storybook-dressup.v1`), with every part already placed on the
shared girl's 1024x1024 canvas (pets on the 600x660 pet canvas), its paint
order (z), its tint role, and its thumbnail box. Backgrounds are composed from
the backdrop kit plates/components into 16 raster PNGs (one per bg id) next to
the manifest. The Swift runtime is
`App/Sources/Games/DressUp/DressUpFlat.swift`; when the manifest or a
background PNG is missing/invalid the game falls back to the old vector art in
dressup.json, so item ids, categories and save keys never change.

Usage:
  dressup_flat.py build --wave1 DIR --wave2 DIR --pets DIR --backdrops DIR \
      --dressup-json FILE --girl-json FILE --out-manifest FILE --out-bg-dir DIR
  dressup_flat.py head MANIFEST --dressup-json FILE
  dressup_flat.py validate MANIFEST [--dressup-json FILE]
  dressup_flat.py sheet MANIFEST --out-dir DIR [--bg-dir DIR]

Placement anchors come from the wave-2 anchor proofs (hairBack w540 top128
behind the body; hairFront w448 with fringe center-bottom y360 above the eyes
at y395; dress/top/outer neck-center; bottom waist-center; socks/shoes pair
center; earrings/makeup -l/-r split parts at ears/eyes; mk_shadow z39 under
the eye layer). Widths are box-fitted so narrow items (t_tank, b_leggings)
keep their proportions instead of stretching to the category width.
"""
import argparse
import colorsys
import json
import math
import os
import re
import sys
import xml.etree.ElementTree as ET

SCHEMA = "glimmie.storybook-dressup.v1"
CANVAS = [1024, 1024]
PET_CANVAS = [600, 660]

# Paint order (z) per category: the old dressup.json layer z values, so the
# flat stack interleaves with BeautyPainter passes exactly like the old doll.
CATEGORY_Z = {
    "back": 5, "hairBack": 10, "face": 20, "socks": 22, "shoes": 24,
    "bottom": 26, "dress": 27, "top": 28, "outer": 30, "neck": 32,
    "cheeks": 39, "makeup": 42, "eyes": 40, "nose": 41, "mouth": 41,
    "glasses": 45, "hairFront": 50, "earrings": 52, "brows": 56,
    "hat": 60, "hold": 70,
}
# mk_shadow sits UNDER the eye layer (old z39), the rest of makeup over cheeks.
MAKEUP_Z = {"mk_shadow": 39}
SPECIAL_Z = {"eyes_closed": 40, "eyes_happy": 40}

# ---------------------------------------------------------------- SVG parsing

_TOKEN = re.compile(r"([MLCQZmlcqz])|(-?\d*\.?\d+(?:e[-+]?\d+)?)")


def parse_path(d):
    """SVG path -> list of subpaths; each is [('M',x,y),('L',x,y),('C',..),('Z',)] absolute."""
    tokens = []
    for m in _TOKEN.finditer(d):
        if m.group(1):
            tokens.append(m.group(1))
        else:
            tokens.append(float(m.group(2)))
    subs, cur, cmd, i = [], None, None, 0
    pos = (0.0, 0.0)
    start = (0.0, 0.0)

    def nums(n):
        nonlocal i
        out = tokens[i:i + n]
        if len(out) < n or any(isinstance(t, str) for t in out):
            raise ValueError(f"bad path data near {tokens[i:i+4]} in {d[:80]}")
        i += n
        return out

    while i < len(tokens):
        if isinstance(tokens[i], str):
            cmd = tokens[i]
            i += 1
            if cmd in "Zz":
                if cur is not None:
                    cur.append(("Z",))
                    subs.append(cur)
                    cur = None
                pos = start
                cmd = None
                continue
        if cmd is None:
            raise ValueError(f"path data without command: {d[:80]}")
        rel = cmd.islower()
        up = cmd.upper()
        if up == "M":
            x, y = nums(2)
            if rel:
                x, y = x + pos[0], y + pos[1]
            if cur:
                subs.append(cur)
            cur = [("M", x, y)]
            pos = start = (x, y)
            cmd = "l" if rel else "L"
        elif up == "L":
            x, y = nums(2)
            if rel:
                x, y = x + pos[0], y + pos[1]
            cur.append(("L", x, y))
            pos = (x, y)
        elif up == "C":
            x1, y1, x2, y2, x, y = nums(6)
            if rel:
                x1, y1 = x1 + pos[0], y1 + pos[1]
                x2, y2 = x2 + pos[0], y2 + pos[1]
                x, y = x + pos[0], y + pos[1]
            cur.append(("C", x1, y1, x2, y2, x, y))
            pos = (x, y)
        elif up == "Q":
            x1, y1, x, y = nums(4)
            if rel:
                x1, y1 = x1 + pos[0], y1 + pos[1]
                x, y = x + pos[0], y + pos[1]
            # quadratic -> cubic
            c1 = (pos[0] + 2 / 3 * (x1 - pos[0]), pos[1] + 2 / 3 * (y1 - pos[1]))
            c2 = (x + 2 / 3 * (x1 - x), y + 2 / 3 * (y1 - y))
            cur.append(("C", c1[0], c1[1], c2[0], c2[1], x, y))
            pos = (x, y)
        else:
            raise ValueError(f"unsupported path command {cmd}")
    if cur:
        subs.append(cur)
    return subs


def ellipse_subs(cx, cy, rx, ry):
    k = 0.5522847498
    return [[
        ("M", cx - rx, cy),
        ("C", cx - rx, cy - k * ry, cx - k * rx, cy - ry, cx, cy - ry),
        ("C", cx + k * rx, cy - ry, cx + rx, cy - k * ry, cx + rx, cy),
        ("C", cx + rx, cy + k * ry, cx + k * rx, cy + ry, cx, cy + ry),
        ("C", cx - k * rx, cy + ry, cx - rx, cy + k * ry, cx - rx, cy),
        ("Z",),
    ]]


def transform_subs(subs, scale, tx, ty, mirror_cx=None):
    def pt(x, y):
        if mirror_cx is not None:
            x = 2 * mirror_cx - x
        return (x * scale + tx, y * scale + ty)
    out = []
    for sub in subs:
        new = []
        for seg in sub:
            if seg[0] == "Z":
                new.append(seg)
            elif seg[0] in "ML":
                new.append((seg[0],) + pt(seg[1], seg[2]))
            else:
                pts = []
                for j in (1, 3, 5):
                    pts.extend(pt(seg[j], seg[j + 1]))
                new.append(("C",) + tuple(pts))
        out.append(new)
    return out


def subs_bbox(subs):
    xs, ys = [], []
    for sub in subs:
        for seg in sub:
            for j in range(1, len(seg), 2):
                xs.append(seg[j])
                ys.append(seg[j + 1])
    if not xs:
        return [0, 0, 0, 0]
    return [min(xs), min(ys), max(xs) - min(xs), max(ys) - min(ys)]


def subs_area(subs):
    """Flattened shoelace area (for tint-family weighting)."""
    total = 0.0
    for sub in subs:
        pts = []
        pos = (0, 0)
        for seg in sub:
            if seg[0] in "ML":
                pos = (seg[1], seg[2])
                pts.append(pos)
            elif seg[0] == "C":
                p0 = pos
                for t in (0.25, 0.5, 0.75, 1.0):
                    mt = 1 - t
                    x = mt**3 * p0[0] + 3 * mt * mt * t * seg[1] + 3 * mt * t * t * seg[3] + t**3 * seg[5]
                    y = mt**3 * p0[1] + 3 * mt * mt * t * seg[2] + 3 * mt * t * t * seg[4] + t**3 * seg[6]
                    pts.append((x, y))
                pos = (seg[5], seg[6])
        a = 0.0
        for (x1, y1), (x2, y2) in zip(pts, pts[1:] + pts[:1]):
            a += x1 * y2 - x2 * y1
        total += abs(a) / 2
    return total


def emit_path(subs):
    parts = []
    for sub in subs:
        for seg in sub:
            if seg[0] == "Z":
                parts.append("Z")
            elif seg[0] in "ML":
                parts.append(f"{seg[0]}{seg[1]:.1f},{seg[2]:.1f}")
            else:
                parts.append("C" + ",".join(f"{v:.1f}" for v in seg[1:]))
    return "".join(parts)


def load_svg(path):
    """-> (width, height, [ {subs, fill, stroke, strokeWidth, opacity, clip} ]) in paint order."""
    tree = ET.parse(path)
    root = tree.getroot()
    ns = {"s": "http://www.w3.org/2000/svg"}

    def tag(el):
        return el.tag.split("}")[-1]

    vb = root.get("viewBox")
    if vb:
        _, _, w, h = [float(v) for v in vb.split()]
    else:
        w, h = float(root.get("width")), float(root.get("height"))

    # clipPath id -> clip rect approximated by its path bbox (hair-split arc)
    clips = {}
    for el in root.iter():
        if tag(el) == "clipPath":
            for child in el:
                if tag(child) == "path":
                    clips[el.get("id")] = subs_bbox(parse_path(child.get("d")))

    shapes = []

    def walk(el, clip):
        for child in el:
            t = tag(child)
            child_clip = clip
            cp = child.get("clip-path") or ""
            m = re.search(r"url\(#([^)]+)\)", cp)
            if m and m.group(1) in clips:
                child_clip = clips[m.group(1)]
            if t == "g":
                walk(child, child_clip)
            elif t == "path":
                shapes.append({
                    "subs": parse_path(child.get("d")),
                    "fill": child.get("fill"),
                    "stroke": child.get("stroke"),
                    "strokeWidth": float(child.get("stroke-width") or 0) or None,
                    "opacity": float(child.get("opacity") or 1),
                    "clip": child_clip,
                })
            elif t in ("circle", "ellipse"):
                cx, cy = float(child.get("cx")), float(child.get("cy"))
                rx = float(child.get("rx") or child.get("r"))
                ry = float(child.get("ry") or child.get("r"))
                shapes.append({
                    "subs": ellipse_subs(cx, cy, rx, ry),
                    "fill": child.get("fill"),
                    "stroke": child.get("stroke"),
                    "strokeWidth": float(child.get("stroke-width") or 0) or None,
                    "opacity": float(child.get("opacity") or 1),
                    "clip": child_clip,
                })
            elif t == "defs":
                continue
            else:
                raise ValueError(f"{path}: unsupported element <{t}>")

    walk(root, None)
    return w, h, shapes

# ---------------------------------------------------------------- tint roles


def hex_rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


def lum(h):
    r, g, b = hex_rgb(h)
    return 0.3 * r + 0.59 * g + 0.11 * b


def hue_sat(h):
    r, g, b = hex_rgb(h)
    hue, sat, _ = colorsys.rgb_to_hsv(r, g, b)
    return hue * 360, sat


def classify_tints(parts, color_source):
    """Assign each part a tintRole (or None = fixed traced fill).

    parts: list of dicts with fill/stroke + area. The dominant hue family of a
    cloth item becomes main/shade/light (by luminance); other hues stay fixed
    accents, so a rainbow dress keeps its rainbow when recolored. Cream/oat
    neutrals stay fixed unless the item is mostly neutral (pearls).
    """
    def color_of(p):
        c = p.get("fill")
        if not c or c == "none":
            c = p.get("stroke")
        return c.upper() if c and c.startswith("#") else None

    for p in parts:
        p["tintRole"] = None
    if color_source in (None, "none"):
        return
    colored = [(p, color_of(p)) for p in parts if color_of(p)]
    if not colored:
        return

    if color_source == "hair":
        # every hair fill tints; brows are navy strokes but follow hair color.
        # Largest-area fill is the main tone, darker = shade, lighter = light.
        by_fill = {}
        for p, c in colored:
            by_fill[c] = by_fill.get(c, 0) + p["area"]
        main_fill = max(by_fill, key=by_fill.get)
        for p, c in colored:
            if c == main_fill:
                p["tintRole"] = "hair"
            elif lum(c) < lum(main_fill) - 0.03:
                p["tintRole"] = "hairShade"
            elif lum(c) > lum(main_fill) + 0.03:
                p["tintRole"] = "hairLight"
            else:
                p["tintRole"] = "hair"
        return
    if color_source == "skin":
        for p, c in colored:
            r, g, b = hex_rgb(c)
            if r >= g >= b and lum(c) > 0.45:  # skin-like
                p["tintRole"] = "skinShade" if lum(c) < 0.72 else "skin"
        return
    if color_source == "eye":
        for p, c in colored:
            hue, sat = hue_sat(c)
            if lum(c) < 0.45 and 180 <= hue <= 280:  # navy oval / lid line
                p["tintRole"] = "eye"
        return
    # own (cloth palette): dominant hue family tints
    families = {}
    for p, c in colored:
        hue, sat = hue_sat(c)
        key = "neutral" if sat < 0.14 else int(hue // 36)
        families.setdefault(key, []).append((p, c))
    area = {k: sum(p["area"] for p, _ in v) for k, v in families.items()}
    total = sum(area.values()) or 1
    non_neutral = {k: a for k, a in area.items() if k != "neutral"}
    if non_neutral and max(non_neutral.values()) >= 0.18 * total:
        main_key = max(non_neutral, key=non_neutral.get)
    elif area.get("neutral", 0) >= 0.5 * total:
        main_key = "neutral"
    else:
        return
    fam = families[main_key]
    fills = sorted({c for _, c in fam}, key=lum)
    # main = the fill with the most area in the family
    by_fill = {}
    for p, c in fam:
        by_fill[c] = by_fill.get(c, 0) + p["area"]
    main_fill = max(by_fill, key=by_fill.get)
    for p, c in fam:
        if c == main_fill:
            p["tintRole"] = "main"
        elif lum(c) < lum(main_fill) - 0.03:
            p["tintRole"] = "shade"
        elif lum(c) > lum(main_fill) + 0.03:
            p["tintRole"] = "light"
        else:
            p["tintRole"] = "main"

# ---------------------------------------------------------------- placement


def fit(w, h, box_w, box_h, cx, top=None, bottom=None, cy=None):
    """Uniform scale fitting (w,h) into the box, centered at cx. -> (scale, tx, ty)"""
    scale = min(box_w / w, box_h / h)
    tx = cx - w * scale / 2
    if top is not None:
        ty = top
    elif bottom is not None:
        ty = bottom - h * scale
    else:
        ty = cy - h * scale / 2
    return scale, tx, ty


HAT_SIDE = {"h_bigbow", "h_flowers", "h_sunflower"}       # worn to one side
HAT_TOP = {"h_crown", "h_starcrown", "h_tiara", "h_halo", "h_moonband",
           "h_headband", "h_clips", "h_twobows", "h_earmuffs", "h_boppers"}


def placement(item_id, category, w, h, png_path=None):
    """(scale, tx, ty) placing the item SVG on the 1024 girl canvas."""
    if category in ("face", "eyes", "brows", "mouth", "nose", "cheeks") or item_id in SPECIAL_Z:
        return 1.0, 0.0, 0.0  # authored full-canvas overlays
    if category == "hairBack":
        return fit(w, h, 540, 760, 512, top=128)
    if category == "hairFront":
        # fringe center-bottom at y360 (above eyes y395), width 448
        scale = min(448 / w, 340 / h)
        center_bottom = h
        if png_path and os.path.exists(png_path):
            center_bottom = fringe_center_bottom(png_path, w, h)
        return scale, 512 - w * scale / 2, 360 - center_bottom * scale
    if category == "dress":
        return fit(w, h, 368, 380, 512, top=492)
    if category == "top":
        return fit(w, h, 330, 250, 512, top=498)
    if category == "bottom":
        if item_id in ("b_leggings", "b_pants", "b_long", "b_overalls"):
            return fit(w, h, 300, 320, 512, top=560 if item_id == "b_overalls" else 592)
        return fit(w, h, 310, 260, 512, top=592)
    if category == "outer":
        return fit(w, h, 388, 320, 512, top=488)
    if category == "socks":
        return fit(w, h, 200, 170, 512, top=742)
    if category == "shoes":
        return fit(w, h, 220, 130, 512, bottom=880)
    if category == "glasses":
        return fit(w, h, 310, 160, 512, cy=395)
    if category == "neck":
        if item_id == "n_scarf":
            return fit(w, h, 220, 190, 512, top=468)
        return fit(w, h, 150, 170, 512, top=478)
    if category == "back":
        if item_id == "w_backpack":
            return fit(w, h, 340, 320, 512, top=500)
        if item_id == "w_cape":
            return fit(w, h, 400, 420, 512, top=488)
        return fit(w, h, 660, 460, 512, cy=470)  # wings
    if category == "hold":
        if item_id in ("p_balloon", "p_umbrella"):
            return fit(w, h, 210, 420, 712, bottom=660)
        return fit(w, h, 180, 280, 700, cy=600)
    if category == "hat":
        if item_id in HAT_SIDE:
            return fit(w, h, 220, 220, 648, top=138)
        if item_id == "h_halo":
            return fit(w, h, 250, 150, 512, bottom=205)
        if item_id in ("h_crown", "h_starcrown"):
            return fit(w, h, 260, 200, 512, bottom=268)
        if item_id in ("h_tiara", "h_moonband", "h_headband", "h_clips", "h_twobows"):
            return fit(w, h, 400, 220, 512, bottom=300)
        if item_id in ("h_earmuffs", "h_boppers"):
            return fit(w, h, 430, 300, 512, bottom=330)
        return fit(w, h, 400, 340, 512, bottom=312)
    raise ValueError(f"no placement for {item_id} ({category})")


def fringe_center_bottom(png_path, svg_w, svg_h):
    """Alpha bottom in the center columns (avoids side locks), in SVG coords."""
    from PIL import Image
    import numpy as np
    im = Image.open(png_path).convert("RGBA")
    a = np.array(im)[..., 3] > 10
    hh, ww = a.shape
    cx0, cx1 = int(ww * 0.35), int(ww * 0.65)
    ys = np.where(a[:, cx0:cx1].any(1))[0]
    bottom = (ys.max() + 1) if len(ys) else hh
    return bottom * svg_h / hh

# ---------------------------------------------------------------- build


def make_parts(shapes, scale, tx, ty, mirror_cx=None):
    parts = []
    for s in shapes:
        subs = transform_subs(s["subs"], scale, tx, ty, mirror_cx)
        fill = (s["fill"] or "none").upper() if s["fill"] else None
        if fill == "NONE":
            fill = None
        stroke = s["stroke"].upper() if s["stroke"] else None
        part = {
            "d": emit_path(subs),
            "fill": fill,
            "bbox": [round(v, 1) for v in subs_bbox(subs)],
            "area": subs_area(subs),
        }
        if stroke:
            part["stroke"] = stroke
            part["strokeWidth"] = round((s["strokeWidth"] or 4) * scale, 2)
        if s["opacity"] != 1:
            part["opacity"] = s["opacity"]
        if s.get("clip"):
            c = s["clip"]
            part["clip"] = [round(c[0] * scale + tx, 1), round(c[1] * scale + ty, 1),
                            round(c[2] * scale, 1), round(c[3] * scale, 1)]
        parts.append(part)
    return parts


def union_bbox(parts):
    xs = [p["bbox"][0] for p in parts] + [p["bbox"][0] + p["bbox"][2] for p in parts]
    ys = [p["bbox"][1] for p in parts] + [p["bbox"][1] + p["bbox"][3] for p in parts]
    return [round(min(xs), 1), round(min(ys), 1),
            round(max(xs) - min(xs), 1), round(max(ys) - min(ys), 1)]


def thumb_box(bbox, pad=0.12):
    x, y, w, h = bbox
    side = max(w, h) * (1 + 2 * pad)
    return [round(x + w / 2 - side / 2, 1), round(y + h / 2 - side / 2, 1),
            round(side, 1), round(side, 1)]


def strip_areas(parts):
    for p in parts:
        p.pop("area", None)
    return parts


def storybook_details(item_id, parts):
    # The traced sparkle variant adds a second, smaller glint to each eye.
    # Keep only the original 10pt paper catch-dot on each navy oval.
    if item_id == "e_sparkle":
        return [p for p in parts if not (
            p.get("fill") == "#FDF8EE" and p["bbox"][2:] == [8, 8])]
    if item_id in ("g_round", "n_bow", "p_bubbles"):
        neutrals = {"#FFFFFF": "#FDF8EE", "#D1D1D1": "#E6D7BC"}
        for p in parts:
            if not p.get("tintRole") and p.get("fill") in neutrals:
                p["fill"] = neutrals[p["fill"]]
    return parts


def build_item(item_id, category, color_source, svg_path, png_path=None,
               split_paths=None):
    """One manifest item. split_paths: [(side, svg, png)] for -l/-r pair items."""
    if category in ("earrings", "makeup"):
        parts = []
        if split_paths:
            for side, sp, _pp in split_paths:
                w, h, shapes = load_svg(sp)
                if category == "earrings":
                    scale, tx, ty = fit(w, h, 62, 110, 318 if side == "l" else 706, top=398)
                else:
                    cx = 432 if side == "l" else 592
                    if item_id == "mk_shadow":
                        scale, tx, ty = fit(w, h, 130, 90, cx, top=302)
                    elif item_id == "mk_liner":
                        scale, tx, ty = fit(w, h, 130, 70, cx, top=338)
                    else:
                        scale, tx, ty = fit(w, h, 120, 90, cx, top=412)
                parts += make_parts(shapes, scale, tx, ty)
        else:
            # unsplit pair (wave-1 earrings): assign paths to L/R by bbox center,
            # place each group at its ear scaled to the split-part size.
            w, h, shapes = load_svg(svg_path)
            groups = {"l": [], "r": []}
            for s in shapes:
                # a pair is often ONE path with two subpaths: split by subpath
                for sub in s["subs"]:
                    bb = subs_bbox([sub])
                    side = "l" if bb[0] + bb[2] / 2 < w / 2 else "r"
                    groups[side].append({**s, "subs": [sub]})
            for side, group in groups.items():
                if not group:
                    continue
                bb = union_bbox([{"bbox": subs_bbox(s["subs"])} for s in group])
                scale = min(62 / max(bb[2], 1), 110 / max(bb[3], 1))
                cx = 318 if side == "l" else 706
                tx = cx - (bb[0] + bb[2] / 2) * scale
                ty = 398 - bb[1] * scale
                parts += make_parts(group, scale, tx, ty)
    else:
        w, h, shapes = load_svg(svg_path)
        scale, tx, ty = placement(item_id, category, w, h, png_path)
        parts = make_parts(shapes, scale, tx, ty)
    classify_tints(parts, color_source)
    parts = storybook_details(item_id, parts)
    # *_none face features are legitimately empty (no cheeks/brows/nose)
    bbox = union_bbox(parts) if parts else [307, 185, 410, 380]
    z = MAKEUP_Z.get(item_id, SPECIAL_Z.get(item_id, CATEGORY_Z.get(category, 40)))
    return {
        "category": category,
        "z": z,
        "bbox": bbox,
        "thumb": thumb_box(bbox),
        "parts": strip_areas(parts),
    }


def build_body(girl_json_path):
    """Under-body from the bundled storybook girl: oat underlayer + arms/legs.

    The worn dress/top/outer covers the torso; under sleeves + collar are
    tagged role=underSleeve/underCollar so the runtime hides them under a
    worn top layer (no undershirt sleeves peeking out of sleeveless dresses).
    """
    girl = json.load(open(girl_json_path))
    by_id = {p["id"]: p for p in girl["parts"]}
    spec = [
        # (girl part id, role, z, fill override, tintRole)
        ("leg-l", "leg", 19, None, "skin"),
        ("leg-r", "leg", 19, None, "skin"),
        ("dress-main", "under", 21, "#F4EBD9", None),
        ("sleeve-l", "underSleeve", 21, "#E6D7BC", None),
        ("sleeve-r", "underSleeve", 21, "#E6D7BC", None),
        ("collar", "underCollar", 22, None, None),
        ("arm-l", "arm", 25, None, "skin"),
        ("arm-r", "arm", 25, None, "skin"),
    ]
    parts = []
    for pid, role, z, fill, tint in spec:
        src = by_id[pid]
        subs = parse_path(src["d"])
        parts.append({
            "id": pid, "role": role, "z": z,
            "d": emit_path(subs),
            "fill": fill or src["fill"].upper(),
            "tintRole": tint,
            "bbox": [round(v, 1) for v in subs_bbox(subs)],
        })
    return parts


def build_pet(kind, svg_path):
    """Normalize to the 600x660 pet canvas: feet baseline y=640, center x=300."""
    w, h, shapes = load_svg(svg_path)
    scale = min(540 / w, 540 / h)
    tx = 300 - w * scale / 2
    ty = 640 - h * scale
    parts = make_parts(shapes, scale, tx, ty)
    # fur tint family = dominant hue (for salon dye), rest fixed
    classify_tints(parts, "own")
    for p in parts:
        if p["tintRole"] in ("main", "shade", "light"):
            p["tintRole"] = "fur" if p["tintRole"] == "main" else "furShade"
    bbox = union_bbox(parts)
    return {
        "bbox": bbox,
        "thumb": thumb_box(bbox),
        "anchors": {
            "hat": [300, round(bbox[1] + 6, 1)],
            "eyes": [300, round(bbox[1] + bbox[3] * 0.34, 1)],
            "neck": round(bbox[1] + bbox[3] * 0.62, 1),
            "wide": round(max(0.7, min(1.25, bbox[2] / 430)), 3),
        },
        "parts": strip_areas(parts),
    }

# ---------------------------------------------------------------- backgrounds
# 16 bg ids composed from the backdrop kit (13 chapter plates + components).
# Indoor scenes use a Queenslander room plate; outdoor scenes use the hills
# panorama over a chapter wash; night/space/sea are flat washes with kit
# motifs. Every scene keeps the center clear for the doll and a floor line
# near the bottom. Composed at build time; shipped as raster PNG.

BG_PLAN = {
    # bg id: (kind, base, wash hex)
    "bg_bedroom": ("room", "plate-dressup-peach", None),
    "bg_park": ("hills", None, "#DCEEFB"),
    "bg_beach": ("beach", None, "#DCEEFB"),
    "bg_castle": ("room", "plate-fairies-berry", None),
    "bg_night": ("night", None, "#2E4057"),
    "bg_candy": ("room", "plate-salon-berry", None),
    "bg_garden": ("hills", None, "#DDF0DE"),
    "bg_sea": ("sea", None, "#74B3E0"),
    "bg_stage": ("room", "plate-pizza-terracotta", None),
    "bg_snow": ("snow", None, "#DCEEFB"),
    "bg_rainbow": ("rainbow", None, "#DCEEFB"),
    "bg_dots": ("room", "plate-coloring-buttercup", None),
    "bg_space": ("space", None, "#2E4057"),
    "bg_sunset": ("sunset", None, "#FCE0D8"),
    "bg_forest": ("forest", None, "#DDF0DE"),
    "bg_bakery": ("room", "plate-bakery-apricot", None),
}


def compose_backgrounds(backdrops_dir, out_dir):
    from PIL import Image, ImageDraw
    os.makedirs(out_dir, exist_ok=True)
    W, H = 1536, 1152
    plates = os.path.join(backdrops_dir, "plates")
    comps = os.path.join(backdrops_dir, "components")

    def load_comp(name, width=None):
        im = Image.open(os.path.join(comps, name)).convert("RGBA")
        if width:
            im = im.resize((width, int(im.height * width / im.width)), Image.LANCZOS)
        return im

    def wash(hex_color):
        return Image.new("RGBA", (W, H), hex_color + "FF" if len(hex_color) == 7 else hex_color)

    def floor(im, color="#E6D7BC", y=960):
        d = ImageDraw.Draw(im)
        d.rectangle([0, y, W, H], fill=color)
        d.rectangle([0, y, W, y + 10], fill="#C9A47A")
        return im

    def hills(im, y=560):
        # hills-panorama is a full scene (sky + gum trees + hills): use it as
        # the outdoor base, washed toward the chapter color
        h = Image.open(os.path.join(comps, "hills-panorama.png")).convert("RGBA")
        h = h.resize((W, H), Image.LANCZOS)
        return Image.alpha_composite(h, im)

    def sun(im, cx, cy, r, color="#F4CF65"):
        d = ImageDraw.Draw(im)
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=color)
        return im

    def moon(im, cx, cy, r):
        d = ImageDraw.Draw(im)
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill="#F4CF65")
        d.ellipse([cx - r + r * 0.45, cy - r - r * 0.15, cx + r + r * 0.45, cy + r - r * 0.15],
                  fill=(52, 70, 94, 215))
        return im

    def stars(im, n=90, seed=7, ymax=800):
        import random
        rng = random.Random(seed)
        d = ImageDraw.Draw(im)
        for _ in range(n):
            x, y = rng.uniform(0, W), rng.uniform(0, ymax)
            r = rng.uniform(2, 6)
            d.ellipse([x - r, y - r, x + r, y + r], fill="#FDF8EE")
        return im

    def trees(im, xs, base_y=980, color="#8CB88E", trunk="#C9A47A"):
        d = ImageDraw.Draw(im)
        for x, s in xs:
            d.rectangle([x - 12 * s, base_y - 130 * s, x + 12 * s, base_y], fill=trunk)
            for dx, dy, r in [(0, -210, 95), (-70, -150, 70), (70, -150, 70)]:
                d.ellipse([x + dx * s - r * s, base_y + dy * s - r * s,
                           x + dx * s + r * s, base_y + dy * s + r * s], fill=color)
        return im

    def waves(im, y0=620, color="#74B3E0", deep="#5287B8"):
        d = ImageDraw.Draw(im)
        d.rectangle([0, y0, W, H], fill=color)
        for row, yy in enumerate(range(y0 + 60, H - 40, 90)):
            for x in range(-40 + (row % 2) * 90, W, 180):
                d.arc([x, yy, x + 120, yy + 44], 180, 360, fill="#DCEEFB", width=9)
        d.rectangle([0, H - 70, W, H], fill=deep)
        return im

    out = {}
    for bg_id, (kind, base, wash_hex) in BG_PLAN.items():
        if kind == "room":
            im = Image.open(os.path.join(plates, base + ".png")).convert("RGBA")
            im = im.resize((W, H), Image.LANCZOS)
            if bg_id == "bg_bakery":
                awning = load_comp("awning-two-tone-cutout.png", 760)
                im.alpha_composite(awning, (W - 800, 40))
                shelf = load_comp("shelf-arch-cutout.png", 420)
                im.alpha_composite(shelf, (60, 430))
            if bg_id == "bg_bedroom":
                rug = load_comp("rug-flat-cutout.png", 900)
                rug = rug.resize((900, 190), Image.LANCZOS)
                im.alpha_composite(rug, ((W - 900) // 2, H - 215))
            if bg_id == "bg_stage":
                d = ImageDraw.Draw(im)
                for x0 in (0, W - 210):
                    d.rectangle([x0, 0, x0 + 210, H], fill="#B96D67")
                    for x in range(x0 + 26, x0 + 210, 44):
                        d.rectangle([x, 0, x + 18, H], fill="#E2857E")
                d.rectangle([0, 0, W, 90], fill="#B96D67")
            if bg_id == "bg_castle":
                d = ImageDraw.Draw(im)
                for x in (90, W - 240):
                    d.rectangle([x, 300, x + 150, 960], fill="#C9B8D9")
                    d.polygon([(x - 18, 300), (x + 75, 150), (x + 168, 300)], fill="#E2857E")
                    d.rectangle([x + 52, 430, x + 98, 520], fill="#F4CF65")
            if bg_id == "bg_candy":
                d = ImageDraw.Draw(im)
                for cx, cy, r, c in [(180, 240, 90, "#E2857E"), (W - 200, 300, 70, "#74B3E0"),
                                      (300, 520, 52, "#F4CF65"), (W - 330, 560, 46, "#8CB88E")]:
                    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=c)
                    d.ellipse([cx - r * 0.55, cy - r * 0.55, cx + r * 0.55, cy + r * 0.55], fill="#FDF8EE")
                    d.ellipse([cx - r * 0.25, cy - r * 0.25, cx + r * 0.25, cy + r * 0.25], fill=c)
                    d.rectangle([cx - 7, cy + r, cx + 7, cy + r + 190], fill="#FDF8EE")
            if bg_id == "bg_dots":
                d = ImageDraw.Draw(im)
                cols = ["#E2857E", "#74B3E0", "#8CB88E", "#F2A45A"]
                n = 0
                for yy in range(90, 900, 150):
                    for xx in range(90 + (n % 2) * 75, W - 60, 150):
                        d.ellipse([xx - 26, yy - 26, xx + 26, yy + 26], fill=cols[n % 4])
                        n += 1
        elif kind in ("hills", "forest", "snow", "rainbow", "sunset"):
            im = wash(wash_hex)
            im.putalpha(70 if kind != "sunset" else 120)
            if kind == "sunset":
                sun(im, W // 2, 620, 210, "#F2A45A")
                sun(im, W // 2, 620, 150, "#F4CF65")
            elif kind != "snow":
                sun(im, W - 260, 210, 105)
            if kind == "rainbow":
                d = ImageDraw.Draw(im)
                for r, c in [(640, "#E2857E"), (570, "#F2A45A"), (500, "#F4CF65"),
                             (430, "#8CB88E"), (360, "#74B3E0")]:
                    d.arc([W // 2 - r, 980 - r, W // 2 + r, 980 + r], 180, 360, fill=c, width=64)
            im = hills(im, 600)
            im = floor(im, "#DDF0DE" if kind != "snow" else "#FDF8EE", 1020)
            if kind == "forest":
                im = trees(im, [(150, 1.25), (330, 0.95), (W - 170, 1.3), (W - 360, 0.9), (70, 0.8), (W - 60, 0.75)])
            elif kind == "hills":
                im = trees(im, [(170, 1.0), (W - 190, 1.05)])
                d = ImageDraw.Draw(im)
                import random
                rng = random.Random(11)
                for _ in range(46):
                    x, y = rng.uniform(30, W - 30), rng.uniform(990, H - 30)
                    c = rng.choice(["#E2857E", "#F4CF65", "#F2A45A", "#FDF8EE"])
                    d.ellipse([x - 9, y - 9, x + 9, y + 9], fill=c)
            elif kind == "snow":
                im = trees(im, [(170, 1.0), (W - 190, 1.05)], color="#B9D8C9")
                import random
                rng = random.Random(13)
                d = ImageDraw.Draw(im)
                for _ in range(160):
                    x, y, r = rng.uniform(0, W), rng.uniform(0, H - 120), rng.uniform(3, 8)
                    d.ellipse([x - r, y - r, x + r, y + r], fill="#FFFFFF")
        elif kind == "beach":
            im = wash(wash_hex)
            sun(im, 250, 200, 100)
            im = waves(im, 560)
            d = ImageDraw.Draw(im)
            d.rectangle([0, 950, W, H], fill="#F4EBD9")
            d.ellipse([-220, 880, 620, 1120], fill="#F4EBD9")
            d.ellipse([W - 620, 880, W + 220, 1120], fill="#F4EBD9")
        elif kind == "sea":
            im = wash(wash_hex)
            im = waves(im, 120)
            d = ImageDraw.Draw(im)
            for cx, cy in [(240, 300), (W - 280, 420), (330, 760), (W - 360, 820)]:
                for r in (16, 26, 38):
                    d.ellipse([cx - r, cy - r, cx + r, cy + r], outline="#DCEEFB", width=6)
            for x, s in [(150, 1.0), (W - 170, 1.15)]:
                d.polygon([(x, 980), (x + 26 * s, 760), (x + 52 * s, 980)], fill="#8CB88E")
                d.polygon([(x - 40 * s, 980), (x - 16 * s, 820), (x + 8 * s, 980)], fill="#729674")
        elif kind in ("night", "space"):
            im = wash(wash_hex)
            im = stars(im, 130 if kind == "space" else 90, seed=17 if kind == "space" else 7)
            im = moon(im, W - 300, 240, 105)
            if kind == "space":
                d = ImageDraw.Draw(im)
                d.ellipse([150, 300, 430, 580], fill="#E2857E")
                d.ellipse([205, 355, 375, 525], fill="#F2A45A")
                d.arc([90, 390, 490, 500], 15, 165, fill="#F4CF65", width=26)
                d.ellipse([W - 430, 640, W - 290, 780], fill="#74B3E0")
            else:
                dark = wash("#2E4057"); dark.putalpha(165)
                im = hills(dark, 640)
                im = stars(im, 70, seed=23, ymax=620)
                im = moon(im, W - 300, 240, 105)
            im = floor(im, "#3D4864", 1000)
        else:
            raise ValueError(kind)
        beam = os.path.join(comps, "sunbeam-overlay.png")
        if kind == "room" and os.path.exists(beam):
            b = load_comp("sunbeam-overlay.png", W)
            alpha = b.getchannel("A").point(lambda a: int(a * 0.35))
            b.putalpha(alpha)
            im.alpha_composite(b, (0, 0))
        name = bg_id + ".png"
        im.convert("RGB").save(os.path.join(out_dir, name), optimize=True)
        out[bg_id] = {"file": name, "size": [W, H], "kind": kind, "base": base}
    return out

# ---------------------------------------------------------------- validate / sheet


def validate(manifest, dressup=None):
    errors = []
    if manifest.get("schema") != SCHEMA:
        errors.append(f"schema {manifest.get('schema')}")
    items = manifest.get("items", {})
    pets = manifest.get("pets", {})
    bgs = manifest.get("backgrounds", {})
    for item_id, item in items.items():
        if not item.get("parts") and not item_id.endswith("_none"):
            errors.append(f"{item_id}: no parts")
        for p in item.get("parts", []):
            for key in ("fill", "stroke"):
                c = p.get(key)
                if c:
                    r, g, b = hex_rgb(c)
                    if max(r, g, b) * 255 < 40:
                        errors.append(f"{item_id}: near-black {key} {c}")
            try:
                parse_path(p["d"])
            except Exception as e:  # noqa: BLE001
                errors.append(f"{item_id}: unparseable path {e}")
    if dressup:
        cats = {c["id"]: c for c in dressup["categories"]}
        for cat_id, cat in cats.items():
            if cat_id in ("skin", "bg"):
                continue
            for item_id in cat["items"]:
                if item_id not in items:
                    errors.append(f"missing flat item {item_id} ({cat_id})")
                elif items[item_id]["category"] != cat_id:
                    errors.append(f"{item_id}: category {items[item_id]['category']} != {cat_id}")
        for bg_id in cats["bg"]["items"]:
            if bg_id not in bgs:
                errors.append(f"missing background {bg_id}")
        for kind in dressup["pets"]["order"]:
            if kind not in pets:
                errors.append(f"missing pet {kind}")
        # paint-order anchors the design depends on
        z = {i: items[i]["z"] for i in items}
        checks = [
            (z.get("hb_long", 99) < 20, "hairBack behind body"),
            (z.get("hf_classic", 0) > 40, "hairFront above eyes"),
            (z.get("mk_shadow", 99) < z.get("e_sparkle", 0), "mk_shadow under eyes"),
            (z.get("er_pearl", 0) > z.get("hf_classic", 0), "earrings over hairFront"),
            (z.get("w_fairy", 99) < z.get("hb_long", 0), "wings behind hairBack"),
            (z.get("p_wand", 0) > z.get("h_crown", 0), "hold on top"),
        ]
        for ok, label in checks:
            if not ok:
                errors.append(f"paint order: {label}")
    return errors


def compose_look(manifest, picks, expression="normal"):
    """Ordered (z, item_id, part) list for a look — mirrors the Swift painter."""
    items = manifest["items"]
    layers = []
    for p in manifest["body"]:
        layers.append((p["z"], "body", p))
    chosen = dict(picks)
    if expression == "blink":
        chosen.pop("eyes", None)
        chosen["special"] = "eyes_closed"
    elif expression == "happy":
        chosen.pop("eyes", None)
        chosen.pop("mouth", None)
        chosen["special"] = "eyes_happy"
        chosen["mouth"] = "m_open"
    torso_worn = any(c in chosen for c in ("dress", "top", "outer"))
    for cat, item_id in chosen.items():
        item = items.get(item_id)
        if not item:
            continue
        for p in item["parts"]:
            layers.append((p.get("z", item["z"]), item_id, p))
    out = []
    for z, item_id, p in sorted(layers, key=lambda t: t[0]):
        if torso_worn and p.get("role") in ("underSleeve", "underCollar"):
            continue
        if p.get("role") == "hairSplitFront" and "hairFront" in picks:
            continue
        out.append((z, item_id, p))
    return out


def render_look(manifest, picks, size=512, expression="normal", bg_image=None):
    from PIL import Image, ImageDraw
    im = Image.new("RGBA", (size, size), (253, 248, 238, 255))
    if bg_image is not None:
        bg = bg_image.convert("RGBA")
        side = min(bg.width, bg.height)
        bg = bg.crop(((bg.width - side) // 2, 0, (bg.width + side) // 2, side)).resize((size, size), Image.LANCZOS)
        im.alpha_composite(bg, (0, 0))
    # rasterize parts at 2x then downscale for smooth edges
    ss = 2
    layer = Image.new("RGBA", (size * ss, size * ss), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    scale = size * ss / 1024
    for _z, _id, p in compose_look(manifest, picks, expression):
        for sub in parse_path(p["d"]):
            pts, pos = [], (0, 0)
            for seg in sub:
                if seg[0] in "ML":
                    pos = (seg[1], seg[2])
                    pts.append(pos)
                elif seg[0] == "C":
                    p0 = pos
                    for i in range(1, 13):
                        t = i / 12
                        mt = 1 - t
                        pts.append((
                            mt**3 * p0[0] + 3 * mt * mt * t * seg[1] + 3 * mt * t * t * seg[3] + t**3 * seg[5],
                            mt**3 * p0[1] + 3 * mt * mt * t * seg[2] + 3 * mt * t * t * seg[4] + t**3 * seg[6]))
                    pos = (seg[5], seg[6])
            pts = [(x * scale, y * scale) for x, y in pts]
            if len(pts) < 2:
                continue
            if p.get("fill"):
                d.polygon(pts, fill=p["fill"])
            if p.get("stroke"):
                d.line(pts, fill=p["stroke"], width=max(1, int((p.get("strokeWidth") or 4) * scale)),
                       joint="curve")
    im.alpha_composite(layer.resize((size, size), Image.LANCZOS), (0, 0))
    return im


def sheet(manifest, out_dir, bg_dir=None):
    from PIL import Image, ImageDraw
    os.makedirs(out_dir, exist_ok=True)
    base = {"hairBack": "hb_long", "hairFront": "hf_classic", "face": "face_round",
            "eyes": "e_sparkle", "brows": "br_soft", "mouth": "m_smile",
            "nose": "n_dot", "cheeks": "b_soft", "dress": "d_princess",
            "shoes": "sh_maryjane", "socks": "s_frilly", "hat": "h_twobows"}
    outfits = [
        ("starter", dict(base), "normal", "bg_bedroom"),
        ("rainbow party", {**base, "hairBack": "hb_wavy", "dress": "d_rainbow",
                           "hat": "h_bigbow", "glasses": "g_cateye", "earrings": "er_flower",
                           "neck": "n_star", "hold": "p_wand", "shoes": "sh_glitter"}, "happy", "bg_rainbow"),
        ("twintails magic", {**base, "hairBack": "hb_twintails", "hairFront": "hf_part",
                             "dress": "d_magic", "hat": "h_halo", "glasses": "g_sun",
                             "earrings": "er_heart", "hold": "p_balloon"}, "normal", "bg_night"),
        ("top + skirt", {**base, "hairBack": "hb_bob", "hairFront": "hf_blunt",
                         "dress": None, "top": "t_sailor", "bottom": "b_pleated",
                         "hat": "h_beret", "hold": "p_book"}, "blink", "bg_park"),
        ("sleeveless sun", {**base, "hairBack": "hb_xlong", "hairFront": "hf_curtain",
                            "dress": "d_sun", "hat": "h_sunhat", "earrings": "er_pearl",
                            "makeup": "mk_shadow", "shoes": "sh_sandals"}, "normal", "bg_beach"),
        ("winter outer", {**base, "hairBack": "hb_curly", "hairFront": "hf_curly",
                          "dress": None, "top": "t_sweater", "bottom": "b_leggings",
                          "outer": "o_raincoat", "hat": "h_beanie", "neck": "n_scarf",
                          "shoes": "sh_rain"}, "normal", "bg_snow"),
        ("fairy wings", {**base, "hairBack": "hb_drills", "hairFront": "hf_heart",
                         "dress": "d_ballerina", "back": "w_fairy", "hat": "h_tiara",
                         "makeup": "mk_gems", "hold": "p_bubbles"}, "happy", "bg_garden"),
        ("cake + cape", {**base, "hairBack": "hb_afro", "hairFront": "hf_pixie",
                         "dress": "d_cake", "outer": "o_cape", "hat": "h_crown",
                         "earrings": "er_cherry", "neck": "n_pearls"}, "normal", "bg_castle"),
    ]
    cell = 420
    cols = 4
    rows = math.ceil(len(outfits) / cols)
    im = Image.new("RGB", (cols * cell, rows * (cell + 30)), (253, 248, 238))
    d = ImageDraw.Draw(im)
    for i, (label, picks, expr, bg_id) in enumerate(outfits):
        picks = {k: v for k, v in picks.items() if v}
        bg_image = None
        if bg_dir:
            p = os.path.join(bg_dir, bg_id + ".png")
            if os.path.exists(p):
                bg_image = Image.open(p)
        panel = render_look(manifest, picks, cell, expr, bg_image)
        x, y = (i % cols) * cell, (i // cols) * (cell + 30)
        im.paste(panel.convert("RGB"), (x, y + 30))
        d.text((x + 10, y + 8), f"{label} · {bg_id} · {expr}", fill=(46, 64, 87))
    path = os.path.join(out_dir, "dressup-flat-outfits.png")
    im.save(path)
    print(path, im.size)

    # backgrounds sheet
    if bg_dir:
        bg_ids = sorted(manifest["backgrounds"])
        cols, cell_w, cell_h = 4, 420, 315
        rows = math.ceil(len(bg_ids) / cols)
        im = Image.new("RGB", (cols * cell_w, rows * (cell_h + 28)), (253, 248, 238))
        d = ImageDraw.Draw(im)
        for i, bg_id in enumerate(bg_ids):
            p = os.path.join(bg_dir, manifest["backgrounds"][bg_id]["file"])
            panel = Image.open(p).convert("RGB").resize((cell_w, cell_h), Image.LANCZOS)
            x, y = (i % cols) * cell_w, (i // cols) * (cell_h + 28)
            im.paste(panel, (x, y + 28))
            d.text((x + 10, y + 8), bg_id, fill=(46, 64, 87))
        path = os.path.join(out_dir, "dressup-flat-backgrounds.png")
        im.save(path)
        print(path, im.size)

    # pets sheet
    kinds = list(manifest["pets"])
    cols, cell = 5, 300
    rows = math.ceil(len(kinds) / cols)
    im = Image.new("RGB", (cols * cell, rows * (cell + 28)), (253, 248, 238))
    d = ImageDraw.Draw(im)
    for i, kind in enumerate(kinds):
        fake = {"items": {}, "body": [], "backgrounds": {}}
        pet = manifest["pets"][kind]
        fake["items"][kind] = {"z": 1, "parts": pet["parts"]}
        # render pet parts scaled from 600x660 into the cell via render_look math
        panel = Image.new("RGBA", (cell, cell), (253, 248, 238, 255))
        ss = 2
        layer = Image.new("RGBA", (cell * ss, cell * ss), (0, 0, 0, 0))
        ld = ImageDraw.Draw(layer)
        scale = cell * ss / 660
        ox = (cell * ss - 600 * scale) / 2
        for p in pet["parts"]:
            for sub in parse_path(p["d"]):
                pts, pos = [], (0, 0)
                for seg in sub:
                    if seg[0] in "ML":
                        pos = (seg[1], seg[2]); pts.append(pos)
                    elif seg[0] == "C":
                        p0 = pos
                        for j in range(1, 13):
                            t = j / 12; mt = 1 - t
                            pts.append((mt**3 * p0[0] + 3 * mt * mt * t * seg[1] + 3 * mt * t * t * seg[3] + t**3 * seg[5],
                                        mt**3 * p0[1] + 3 * mt * mt * t * seg[2] + 3 * mt * t * t * seg[4] + t**3 * seg[6]))
                        pos = (seg[5], seg[6])
                pts = [(x * scale + ox, y * scale) for x, y in pts]
                if len(pts) >= 2 and p.get("fill"):
                    ld.polygon(pts, fill=p["fill"])
        panel.alpha_composite(layer.resize((cell, cell), Image.LANCZOS), (0, 0))
        x, y = (i % cols) * cell, (i // cols) * (cell + 28)
        im.paste(panel.convert("RGB"), (x, y + 28))
        d.text((x + 10, y + 8), kind, fill=(46, 64, 87))
    path = os.path.join(out_dir, "dressup-flat-pets.png")
    im.save(path)
    print(path, im.size)

# ---------------------------------------------------------------- main


# Project the approved DressUp head once at build time. No per-style cell
# registration or corrective lash geometry in the game. The raw art is also
# consumed by Salon, Spa, BeautyStudio and the vector fallback.
HEAD_CATEGORIES = {"hairBack", "hairFront", "face", "eyes", "special",
                   "nose", "mouth", "brows", "cheeks", "makeup"}


# The traced earmuffs have one continuous path from cup to cup, and
# the traced spectacles are either solid or have half-height apertures.
# Use the anchored vector counterparts, preserving the traced colorways.
HEAD_ACCESSORIES = {
    "h_earmuffs": ("#E2857E", "#B96D67"),
    "g_cateye": ("#2E4057", "#2E4057"),
    "g_round": ("#81C8FA", "#74B3E0"),
    "g_star": ("#F4CF65", "#E1B788"),
    "g_heart": ("#E2857E", "#B96D67"),
}


def head_shapes(shapes):
    # A FlatPart has just one tint role. Separate any two-ink contours.
    for shape in shapes:
        if "f" in shape and "s" in shape:
            yield {k: v for k, v in shape.items() if k not in ("s", "w")}
            yield {k: v for k, v in shape.items() if k != "f"}
        else:
            yield shape


def install_head(manifest, dressup):
    for key, item in dressup["items"].items():
        cat = item["cat"]
        if cat not in HEAD_CATEGORIES and key not in HEAD_ACCESSORIES:
            continue
        if key in HEAD_ACCESSORIES:
            main, shade = HEAD_ACCESSORIES[key]
            roles = {"c": ("main", main), "c.o": ("shade", shade),
                     "a": ("main", main), "a.o": ("shade", shade),
                     "a.l": ("light", "#F9CCAB")}
        elif cat in ("hairBack", "hairFront"):
            roles = {"c": ("hair", "#8F5A3E"), "c.s": ("hairShade", "#764F40"),
                     "c.d": ("hairDeep", "#614E4A"), "c.l": ("hairLight", "#B77B5B"),
                     "c.o": ("hairDeep", "#614E4A")}
        else:
            name, hue, accent = {
                "face": ("complexion", "#D98D65", "#C2655E"),
                "eyes": ("eye", "#2E4057", None),
                "special": ("eye", "#2E4057", None),
                "brows": ("brow", "#764F40", None),
                "nose": ("nose", "#C2655E", None),
                "mouth": ("mouth", "#893C36", "#E2857E"),
                "cheeks": ("cheek", "#EF735E", "#A45D42"),
                "makeup": ("main", dressup["palettes"]["cloth"][item.get("default", 0)], None)
            }[cat]
            roles = {"skin": ("skin", "#E9AE86"), "c": (name, hue), "a": (name+"Accent", accent)}
        parts = []
        for layer in item["layers"]:
            for shape in head_shapes(layer["shapes"]):
                tint = None

                def ink(slot):
                    nonlocal tint
                    raw = shape.get(slot)
                    if raw is None or raw.startswith("#"):
                        return raw
                    tint, default = roles[raw]
                    assert default, (key, raw)
                    return default

                p = make_parts([{"subs": parse_path(shape["d"]), "fill": ink("f"),
                                 "stroke": ink("s"), "strokeWidth": shape.get("w"),
                                 "opacity": shape.get("o", 1)}], 1.25, 512-300*1.25, 538-422*1.25)[0]
                if tint:
                    p["tintRole"] = tint
                if cat == "hairBack" and layer["z"] >= 40:
                    p.update(role="hairSplitFront", z=49)
                parts.append(p)
        bbox = union_bbox(parts) if parts else [332, 195, 360, 343]
        z = SPECIAL_Z[key] if cat == "special" else CATEGORY_Z[cat]
        if key in ("mk_shadow", "mk_liner"):
            z = 39
        manifest["items"][key] = {"category": cat, "z": z, "bbox": bbox,
                                  "thumb": thumb_box(bbox), "parts": strip_areas(parts)}


def cmd_build(args):
    dressup = json.load(open(args.dressup_json))
    cat_of = {i: v["cat"] for i, v in dressup["items"].items()}
    color_of = {i: v.get("color") for i, v in dressup["items"].items()}
    items = {}

    # wave 1 + wave 2 wardrobe assets (exact dressup ids only)
    for root in (args.wave1, args.wave2):
        m = json.load(open(os.path.join(root, "manifest.json")))
        for a in m["assets"]:
            if a["id"] not in cat_of or a["id"] in items:
                continue
            split = None
            if cat_of[a["id"]] in ("earrings", "makeup"):
                cand = [(s, os.path.join(root, "items", f"{a['id']}-{s}.svg"),
                         os.path.join(root, "items", f"{a['id']}-{s}.png")) for s in ("l", "r")]
                if all(os.path.exists(c[1]) for c in cand):
                    split = cand
            items[a["id"]] = build_item(
                a["id"], cat_of[a["id"]], color_of[a["id"]],
                os.path.join(root, a["svg"]), os.path.join(root, a["png"]), split)
    # face shapes (wave 2) + face features (wave 1 character/features)
    m2 = json.load(open(os.path.join(args.wave2, "manifest.json")))
    for a in m2["face_shapes"]:
        items[a["id"]] = build_item(a["id"], "face", "skin",
                                    os.path.join(args.wave2, a["svg"]))
    m1 = json.load(open(os.path.join(args.wave1, "manifest.json")))
    for a in m1["features"]:
        items[a["id"]] = build_item(a["id"], cat_of[a["id"]], color_of[a["id"]],
                                    os.path.join(args.wave1, a["svg"]))
    # hair split fronts for the five wave-1 wigs: arc-clipped top of the wig,
    # painted over the face only when no hairFront pick is worn.
    for split in m2["split_parts"]:
        if not split["id"].endswith("-front"):
            continue
        base_id = split["id"][:-len("-front")]
        if base_id not in items:
            continue
        w, h, shapes = load_svg(os.path.join(args.wave2, split["svg"]))
        scale, tx, ty = placement(base_id, "hairBack", w, h)
        parts = make_parts(shapes, scale, tx, ty)
        classify_tints(parts, "hair")
        for p in strip_areas(parts):
            p["role"] = "hairSplitFront"
            p["z"] = 49
            items[base_id]["parts"].append(p)

    pets = {}
    pm = json.load(open(os.path.join(args.pets, "manifest.json")))
    for a in pm["assets"]:
        pets[a["id"]] = build_pet(a["id"], os.path.join(args.pets, a["svg"]))

    backgrounds = compose_backgrounds(args.backdrops, args.out_bg_dir)
    manifest = {
        "schema": SCHEMA,
        "id": "storybook-dressup",
        "canvas": CANVAS,
        "petCanvas": PET_CANVAS,
        "body": build_body(args.girl_json),
        "items": items,
        "pets": pets,
        "backgrounds": backgrounds,
    }
    install_head(manifest, dressup)
    from wardrobe_fit import install
    install(manifest)
    errors = validate(manifest, dressup)
    if errors:
        print("VALIDATION ERRORS:")
        for e in errors:
            print(" -", e)
        return 1
    os.makedirs(os.path.dirname(os.path.abspath(args.out_manifest)), exist_ok=True)
    with open(args.out_manifest, "w") as f:
        json.dump(manifest, f, separators=(",", ":"))
    size = os.path.getsize(args.out_manifest)
    print(f"items {len(items)} pets {len(pets)} backgrounds {len(backgrounds)} "
          f"manifest {size} bytes -> {args.out_manifest}")
    return 0


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    sub = ap.add_subparsers(dest="cmd", required=True)
    b = sub.add_parser("build")
    for name in ("wave1", "wave2", "pets", "backdrops", "dressup-json",
                 "girl-json", "out-manifest", "out-bg-dir"):
        b.add_argument("--" + name, required=True)
    h = sub.add_parser("head", help="Refresh only head vectors from the generated wardrobe")
    h.add_argument("manifest")
    h.add_argument("--dressup-json", required=True)
    sub.add_parser("wardrobe").add_argument("manifest")
    v = sub.add_parser("validate")
    v.add_argument("manifest")
    v.add_argument("--dressup-json")
    s = sub.add_parser("sheet")
    s.add_argument("manifest")
    s.add_argument("--out-dir", required=True)
    s.add_argument("--bg-dir")
    args = ap.parse_args()
    if args.cmd == "build":
        return cmd_build(args)
    manifest = json.load(open(args.manifest))
    if args.cmd == "wardrobe":
        from wardrobe_fit import install
        install(manifest)
        errors = validate(manifest)
        if errors:
            raise ValueError(errors)
        with open(args.manifest, "w") as output:
            json.dump(manifest, output, separators=(",", ":"))
        return 0
    if args.cmd == "head":
        dressup = json.load(open(args.dressup_json))
        install_head(manifest, dressup)
        errors = validate(manifest, dressup)
        if errors:
            raise ValueError(errors)
        with open(args.manifest, "w") as output:
            json.dump(manifest, output, separators=(",", ":"))
        print("Projected", sum(i["category"] in HEAD_CATEGORIES or k in HEAD_ACCESSORIES for k, i in manifest["items"].items()), "head items")
        return 0
    if args.cmd == "validate":
        dressup = json.load(open(args.dressup_json)) if args.dressup_json else None
        errors = validate(manifest, dressup)
        for e in errors:
            print(" -", e)
        print(f"{len(manifest['items'])} items, {len(manifest['pets'])} pets, "
              f"{len(manifest['backgrounds'])} backgrounds, {len(errors)} errors")
        return 1 if errors else 0
    sheet(manifest, args.out_dir, args.bg_dir)
    return 0


if __name__ == "__main__":
    sys.exit(main())
