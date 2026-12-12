#!/usr/bin/env python3
"""Glimmie Sunlit Storybook production pipeline.

Stages: prompt (prompt_template_v2.md) -> generate (local Ideogram bulk /
NB3 heroes / Kontext variants) -> key/slice -> vtracer -> grouped parts ->
manifest (glimmie.storybook-parts.v1) -> QA gates -> app runtime
(StorybookCharacter.swift parses the manifest's M/C/Z path data; no
third-party SVG renderer).

Adapted from the Dec 11 style-lock scripts (slice.py / trace_final.py),
which proved: sprite-page slicing 9/9 on both routes, NB3 cream keying
tolerance <= ~20, vtracer flat config below, fringe decontamination by
un-multiplying the cream background from partial-alpha pixels.
"""
import argparse
import json
import math
import os
import re
import sys
import xml.etree.ElementTree as ET

HERE = os.path.dirname(os.path.abspath(__file__))
MANIFEST_SCHEMA = "glimmie.storybook-parts.v1"

# Proven Dec 11 vtracer settings for flat two-plane art.
VTRACER_FLAT = dict(color_precision=6, layer_difference=16, filter_speckle=8,
                    max_colors=24, path_precision=0)
# Keying: NB3 cream backgrounds carry vignette/JPEG noise; candidate
# threshold must stay <= ~20 or pale detail (pearls, polka dots) keys out.
KEYING = dict(t_lo=6.0, t_hi=18.0, cand=18.0, pad=28, dilate=3)
KEYING_LOCAL = dict(t_lo=4.0, t_hi=18.0, cand=18.0, pad=16, dilate=2)


def load_palette(path=None):
    with open(path or os.path.join(HERE, "palette.json")) as f:
        return json.load(f)


def hex_to_rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def rgb_to_hex(rgb):
    return "#%02X%02X%02X" % tuple(max(0, min(255, round(c))) for c in rgb)


def color_distance(a, b):
    return math.sqrt(sum((x - y) ** 2 for x, y in zip(a, b)))


def nearest_token(hex_color, palette):
    rgb = hex_to_rgb(hex_color)
    best = min(palette["tokens"].items(),
               key=lambda kv: color_distance(rgb, hex_to_rgb(kv[1])))
    return best[0], round(color_distance(rgb, hex_to_rgb(best[1])), 1)


def is_near_black(hex_color):
    """Zero black ink: flag fills that read as black, not story navy.

    Story navy #2E4057 (max channel 87) and traced navy variants such as
    #1D2F43 (max 67) must pass; true near-black has every channel < 40.
    """
    return max(hex_to_rgb(hex_color)) < 40


# ---------------------------------------------------------------- keying

def key_background(image, cfg=None):
    """Key a plain cream background out of a PIL image -> (RGBA, report).

    Edge-aware: only background-connected near-cream pixels (flood fill from
    the borders) plus enclosed essentially-exact-cream holes become
    transparent, so enclosed pale detail stays opaque. Partial-alpha fringe
    is decontaminated by un-multiplying the background color.
    """
    cfg = {**KEYING, **(cfg or {})}
    assert cfg["cand"] <= 20, "keying tolerance must stay <= ~20 (NB3 noise)"
    import numpy as np
    from PIL import Image
    from scipy import ndimage
    a = np.array(image.convert("RGB")).astype(float)
    h, w, _ = a.shape
    border = np.concatenate([a[0], a[-1], a[:, 0], a[:, -1]])
    bg = np.median(border, axis=0)
    d = np.sqrt(((a - bg) ** 2).sum(2))

    cand = d < cfg["cand"]
    lab, _ = ndimage.label(cand, structure=np.ones((3, 3)))
    border_labels = set(np.unique(np.concatenate(
        [lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    flood = np.isin(lab, list(border_labels))
    hole = np.zeros_like(flood)
    for i, sl in enumerate(ndimage.find_objects(lab), 1):
        if i in border_labels:
            continue
        m = lab[sl] == i
        if m.sum() >= 30 and float(d[sl][m].mean()) < 6.0:
            hole[sl] |= m
    ramp = np.clip((d - cfg["t_lo"]) / (cfg["t_hi"] - cfg["t_lo"]), 0, 1)
    alpha = np.where(flood | hole, ramp, 1.0)

    rgb = a.copy()
    partial = (alpha > 0.02) & (alpha < 0.98)
    if partial.any():  # fringe decontamination
        aa = alpha[partial][:, None]
        rgb[partial] = np.clip((rgb[partial] - (1 - aa) * bg) / aa, 0, 255)
    rgba = np.dstack([rgb, alpha * 255]).astype(np.uint8)
    report = dict(bg=rgb_to_hex(bg), size=[w, h],
                  transparent_px=int((alpha < 0.03).sum()),
                  fringe_px=int(partial.sum()))
    return Image.fromarray(rgba, "RGBA"), report


def cutout(src, dst, cfg=None):
    """Single-subject cream-background image -> transparent PNG, cropped."""
    import numpy as np
    from PIL import Image

    cfg = {**KEYING, **(cfg or {})}
    rgba, report = key_background(Image.open(src), cfg)
    alpha = np.array(rgba)[..., 3]
    ys, xs = np.where(alpha > 8)
    if len(xs) == 0:
        raise ValueError(f"{src}: nothing left after keying")
    pad = cfg["pad"]
    box = (max(0, xs.min() - pad), max(0, ys.min() - pad),
           min(rgba.width, xs.max() + 1 + pad), min(rgba.height, ys.max() + 1 + pad))
    rgba.crop(box).save(dst)
    report.update(src=src, dst=dst, bbox=list(map(int, box)))
    return report


def slice_sprite_page(src, outdir, rows=3, cols=3, names=None, cfg=None):
    """Slice a rows x cols sprite page into transparent PNGs, row-major."""
    import numpy as np
    from PIL import Image
    from scipy import ndimage

    cfg = {**KEYING, **(cfg or {})}
    rgba, report = key_background(Image.open(src), cfg)
    alpha = np.array(rgba)[..., 3].astype(float) / 255
    fg = alpha > 0.5
    lab, n = ndimage.label(fg, structure=np.ones((3, 3)))
    sizes = ndimage.sum(fg, lab, range(1, n + 1)) if n else []
    big = [i + 1 for i, s in enumerate(sizes) if s > 0.001 * fg.size]
    if len(big) != rows * cols:
        raise ValueError(f"{src}: found {len(big)} big components, "
                         f"expected {rows * cols}")
    cents = {i: ndimage.center_of_mass(fg, lab, i) for i in big}
    order = sorted(big, key=lambda i: cents[i][0])
    grid = [sorted(order[r * cols:(r + 1) * cols],
                   key=lambda i: cents[i][1]) for r in range(rows)]
    ordered = [i for row in grid for i in row]

    os.makedirs(outdir, exist_ok=True)
    items = []
    for idx, comp in enumerate(ordered, 1):
        keep = ndimage.binary_dilation(
            ndimage.binary_fill_holes(lab == comp), iterations=cfg["dilate"])
        a = np.where(keep, alpha, 0.0)
        ys, xs = np.where(a > 0.03)
        pad = cfg["pad"]
        y0, y1 = max(0, ys.min() - pad), min(fg.shape[0], ys.max() + 1 + pad)
        x0, x1 = max(0, xs.min() - pad), min(fg.shape[1], xs.max() + 1 + pad)
        crop = np.array(rgba)[y0:y1, x0:x1].copy()
        crop[..., 3] = (a[y0:y1, x0:x1] * 255).astype(np.uint8)
        name = (names[idx - 1] if names else f"item-{idx}")
        path = os.path.join(outdir, f"{name}.png")
        Image.fromarray(crop, "RGBA").save(path)
        items.append(dict(idx=idx, name=name, file=path,
                          bbox=[int(x0), int(y0), int(x1), int(y1)],
                          size=[int(x1 - x0), int(y1 - y0)]))
    report.update(src=src, items=items)
    return report


# ---------------------------------------------------------------- tracing

def trace_config(palette_locked=False, palette=None):
    """vtracer config dict. Palette-locked uses the 15-color option."""
    cfg = dict(VTRACER_FLAT)
    if palette_locked:
        cfg.pop("max_colors")
        cfg["palette"] = (palette or load_palette())["vtracerPalette15"]
    return cfg


def trace_image(src, dst, palette_locked=False):
    """Trace a cutout/flat PNG to SVG with vtracer (lazy import).

    Alpha is hardened first: soft fringe otherwise becomes a cream
    outline path in the trace.
    """
    try:
        import vtracer
    except ImportError as e:
        raise RuntimeError("vtracer not installed; pip install -r "
                           "tools/storybook/requirements.txt") from e
    import numpy as np
    from PIL import Image

    im = Image.open(src).convert("RGBA")
    a = np.array(im)
    if (a[..., 3] < 255).any():
        a[..., 3] = np.where(a[..., 3] > 127, 255, 0)
        hard = dst + ".hard.png"
        Image.fromarray(a).save(hard)
        src = hard
    cfg = vtracer.Config()
    for k, v in trace_config(palette_locked).items():
        setattr(cfg, k, v)
    vtracer.convert_file(src, dst, cfg)
    svg = open(dst).read()
    return dict(src=src, dst=dst, svg_bytes=os.path.getsize(dst),
                paths=svg.count("<path"),
                fills=sorted(set(re.findall(r'fill="([^"]+)"', svg))))


# ---------------------------------------------------------------- SVG parts

_TOKEN = re.compile(r"([MmCcLlHhVvZz])|(-?\d*\.?\d+(?:e[-+]?\d+)?)")


def path_segments(d):
    """Parse vtracer path data (M/C/Z, relative c) into absolute segments.

    Returns [("M", (x, y)), ("C", (x1, y1), (x2, y2), (x, y)),
             ("L", (x, y)), ("Z",)]. Raises ValueError on anything else.
    """
    tokens = [(m.group(1), m.group(2)) for m in _TOKEN.finditer(d)]
    if "".join(c or n for c, n in tokens).replace(",", "") != \
            re.sub(r"[\s,]", "", d):
        raise ValueError(f"unparseable path data: {d[:60]}...")
    segs, i, cmd, cur, start = [], 0, None, (0.0, 0.0), (0.0, 0.0)

    def nums(k):
        nonlocal i
        out = []
        for _ in range(k):
            if i >= len(tokens) or tokens[i][0] is not None:
                raise ValueError(f"path data truncated at {cmd}")
            out.append(float(tokens[i][1])); i += 1
        return out

    while i < len(tokens):
        if tokens[i][0] is not None:
            cmd = tokens[i][0]; i += 1
            if cmd in "Zz":
                segs.append(("Z",)); cur = start; continue
        if cmd is None:
            raise ValueError("path data must start with a command")
        rel = cmd.islower()
        op = cmd.upper()
        if op == "M":
            x, y = nums(2)
            cur = (cur[0] + x, cur[1] + y) if rel else (x, y)
            start = cur
            segs.append(("M", cur))
            cmd = "l" if rel else "L"  # implicit lineto after moveto
        elif op == "L":
            x, y = nums(2)
            cur = (cur[0] + x, cur[1] + y) if rel else (x, y)
            segs.append(("L", cur))
        elif op == "H":
            (x,) = nums(1)
            cur = (cur[0] + x if rel else x, cur[1])
            segs.append(("L", cur))
        elif op == "V":
            (y,) = nums(1)
            cur = (cur[0], cur[1] + y if rel else y)
            segs.append(("L", cur))
        elif op == "C":
            v = nums(6)
            pts = [(v[j], v[j + 1]) for j in (0, 2, 4)]
            if rel:
                pts = [(cur[0] + x, cur[1] + y) for x, y in pts]
            segs.append(("C", *pts))
            cur = pts[-1]
        else:
            raise ValueError(f"unsupported path command {cmd}")
    return segs


def _cubic(p0, p1, p2, p3, t):
    mt = 1 - t
    return tuple(mt**3 * p0[k] + 3 * mt**2 * t * p1[k] +
                 3 * mt * t**2 * p2[k] + t**3 * p3[k] for k in (0, 1))


def path_points(d, steps=16):
    """Flatten a path to polygon points (for bbox / sheet rendering)."""
    pts, cur, start = [], (0.0, 0.0), (0.0, 0.0)
    for seg in path_segments(d):
        if seg[0] == "M":
            cur = start = seg[1]; pts.append(cur)
        elif seg[0] == "L":
            cur = seg[1]; pts.append(cur)
        elif seg[0] == "C":
            for s in range(1, steps + 1):
                pts.append(_cubic(cur, seg[1], seg[2], seg[3], s / steps))
            cur = seg[3]
        elif seg[0] == "Z":
            pts.append(start); cur = start
    return pts


def parse_transform(transform):
    """SVG transform list (translate/scale/rotate) -> affine [a,b,c,d,tx,ty]
    with x' = a*x + c*y + tx, y' = b*x + d*y + ty."""
    m = [1.0, 0.0, 0.0, 1.0, 0.0, 0.0]

    def compose(n):
        return [m[0] * n[0] + m[2] * n[1], m[1] * n[0] + m[3] * n[1],
                m[0] * n[2] + m[2] * n[3], m[1] * n[2] + m[3] * n[3],
                m[0] * n[4] + m[2] * n[5] + m[4],
                m[1] * n[4] + m[3] * n[5] + m[5]]

    for name, args in re.findall(r"(translate|scale|rotate)\(([^)]*)\)",
                                 transform or ""):
        v = [float(x) for x in re.split(r"[\s,]+", args.strip()) if x]
        if name == "translate":
            n = [1, 0, 0, 1, v[0], v[1] if len(v) > 1 else 0]
        elif name == "scale":
            n = [v[0], 0, 0, v[1] if len(v) > 1 else v[0], 0, 0]
        else:
            r = math.radians(v[0])
            n = [math.cos(r), math.sin(r), -math.sin(r), math.cos(r), 0, 0]
            if len(v) > 2:  # rotate about a center
                cx, cy = v[1], v[2]
                m = compose([1, 0, 0, 1, cx, cy])
                m = compose(n)
                m = compose([1, 0, 0, 1, -cx, -cy])
                continue
        m = compose(n)
    return [round(x, 6) for x in m]


def apply_affine(m, pt):
    return (m[0] * pt[0] + m[2] * pt[1] + m[4],
            m[1] * pt[0] + m[3] * pt[1] + m[5])


def _local(tag):
    return tag.rsplit("}", 1)[-1]


def parse_svg_parts(svg_text):
    """Grouped SVG -> (viewBox, [part dicts in document/paint order]).

    Preserves non-contiguous paint order exactly as authored (e.g. the
    girl's hair-back, face, dress-main, hair-top sequence); never sorts
    or regroups by role. Clip rects come from <clipPath> defs, which is
    how stacked silhouettes (hair under the dress) stay hidden during
    transforms.
    """
    root = ET.fromstring(svg_text)
    vb = [float(x) for x in re.split(r"[\s,]+", root.get("viewBox", "0 0 1024 1024"))]
    clips = {}
    for el in root.iter():
        if _local(el.tag) == "clipPath":
            for child in el:
                if _local(child.tag) == "rect":
                    clips[el.get("id")] = [float(child.get(k, 0)) for k in
                                           ("x", "y", "width", "height")]
    parts = []

    def walk(el, group_id, transform):
        gid = el.get("id") if _local(el.tag) == "g" else group_id
        tr = transform
        if el.get("transform"):
            outer = parse_transform(transform) if transform else None
            inner = parse_transform(el.get("transform"))
            tr = el.get("transform") if not outer else None
            if outer:  # compose outer ∘ inner into one affine string form
                a, b, c, d, tx, ty = outer
                m = [a * inner[0] + c * inner[1], b * inner[0] + d * inner[1],
                     a * inner[2] + c * inner[3], b * inner[2] + d * inner[3],
                     a * inner[4] + c * inner[5] + tx,
                     b * inner[4] + d * inner[5] + ty]
                tr = f"matrix({','.join(str(x) for x in m)})"
        if _local(el.tag) == "path":
            clip = None
            ref = el.get("clip-path") or ""
            mref = re.search(r"url\(#([^)]+)\)", ref)
            if mref and mref.group(1) in clips:
                clip = clips[mref.group(1)]
            parts.append(dict(id=el.get("id"), group=gid,
                              className=el.get("class"),
                              fill=(el.get("fill") or "#000000").upper(),
                              d=el.get("d"), clip=clip, transform=tr))
        for child in el:
            walk(child, gid, tr)

    walk(root, None, None)
    return vb, parts


# ---------------------------------------------------------------- manifest

ROLE_RULES = [  # (id prefix, role, tintRole or None, visibility)
    ("hair", "hair", "hair", "always"),
    ("dress", "dress", "dress", "always"),
    ("sleeve", "dressShade", "dressShade", "always"),
    ("eye", "eye", None, "neutral"),
    ("catch", "catchDot", None, "neutral"),
    ("mouth", "mouth", None, "neutral+closed"),
    ("nose", "nose", None, "always"),
    ("face", "skin", "skin", "always"),
    ("arm", "skin", "skin", "always"),
    ("leg", "skin", "skin", "always"),
    ("shoe", "shoe", "shoe", "always"),
    ("collar", "collar", None, "always"),
]
ANCHOR_OVERRIDES = {"hair-back": [512, 190], "hair-top": [512, 190]}


def _part_record(raw, order, palette, expression=None, index_in_group=0):
    pid = raw["id"] or f"{expression}-{index_in_group + 1}"
    role, tint_role, visibility = "detail", None, "always"
    for prefix, r, t, v in ROLE_RULES:
        if pid.startswith(prefix):
            role, tint_role, visibility = r, t, v
            break
    if expression:
        role, tint_role, visibility = "expression", None, expression
    affine = parse_transform(raw["transform"]) \
        if raw.get("transform") and not raw["transform"].startswith("matrix(") \
        else ([float(x) for x in re.findall(r"-?\d*\.?\d+",
                                            raw["transform"])]
              if raw.get("transform") else None)
    pts = path_points(raw["d"])
    if affine:
        pts = [apply_affine(affine, p) for p in pts]
    xs = [p[0] for p in pts]; ys = [p[1] for p in pts]
    bbox = [round(min(xs), 1), round(min(ys), 1),
            round(max(xs) - min(xs), 1), round(max(ys) - min(ys), 1)]
    token, dist = nearest_token(raw["fill"], palette)
    rec = dict(id=pid, role=role, fill=raw["fill"], fillToken=token,
               paletteDistance=dist, paintOrder=order, bbox=bbox,
               anchor=ANCHOR_OVERRIDES.get(
                   pid, [round(bbox[0] + bbox[2] / 2, 1),
                         round(bbox[1] + bbox[3] / 2, 1)]),
               visibility=visibility, d=raw["d"])
    if tint_role:
        rec["tintRole"] = tint_role
    if raw.get("clip"):
        rec["clip"] = raw["clip"]
    if affine:
        rec["transform"] = affine
    return rec


def build_manifest(grouped_svg, expressions_svg=None,
                   character_id="storybook-girl", palette=None):
    """Grouped neutral SVG (+ expression feature groups) -> manifest dict.

    The cream background path (id "bg") is dropped: the character is a
    transparent part stack. Expression parts are appended after the
    neutral parts in paint order and tagged with their expression name;
    neutral eyes/mouth carry visibility so the runtime swaps features on
    the identical body.
    """
    palette = palette or load_palette()
    vb, raw_parts = parse_svg_parts(grouped_svg)
    parts, order = [], 0
    for raw in raw_parts:
        if raw["id"] == "bg":
            continue
        parts.append(_part_record(raw, order, palette)); order += 1
    expressions = ["neutral"]
    if expressions_svg:
        _, expr_raw = parse_svg_parts(expressions_svg)
        counters = {}
        for raw in expr_raw:
            name = (raw["group"] or "").removeprefix("expr-")
            if not name:
                continue
            if name not in expressions:
                expressions.append(name)
            counters[name] = counters.get(name, 0) + 1
            parts.append(_part_record(raw, order, palette, expression=name,
                                      index_in_group=counters[name] - 1))
            order += 1
    return dict(schema=MANIFEST_SCHEMA, id=character_id, viewBox=vb,
                expressions=expressions, parts=parts)


def visible_parts(manifest, expression="neutral", hidden=()):
    """Parts shown for an expression, in paint order (mirrors the runtime)."""
    out = []
    for p in sorted(manifest["parts"], key=lambda p: p["paintOrder"]):
        if p["id"] in hidden:
            continue
        v = p["visibility"]
        if v == "always" or v == expression or \
                (v == "neutral+closed" and expression in ("neutral", "closed")):
            out.append(p)
    return out


# ---------------------------------------------------------------- QA gates

def validate_manifest(manifest, palette=None, max_palette_distance=80.0):
    """Return (errors, warnings). Errors block shipping."""
    palette = palette or load_palette()
    errors, warnings = [], []
    if manifest.get("schema") != MANIFEST_SCHEMA:
        errors.append(f"schema {manifest.get('schema')!r} != {MANIFEST_SCHEMA}")
    parts = manifest.get("parts", [])
    ids = [p["id"] for p in parts]
    if len(ids) != len(set(ids)):
        errors.append("duplicate part ids")
    orders = [p["paintOrder"] for p in parts]
    if orders != sorted(orders) or len(set(orders)) != len(orders):
        errors.append("paintOrder must be unique and increasing in file order")
    for p in parts:
        for key in ("id", "role", "fill", "paintOrder", "bbox", "anchor",
                    "visibility", "d"):
            if key not in p:
                errors.append(f"{p.get('id')}: missing {key}")
        if is_near_black(p["fill"]):
            errors.append(f"{p['id']}: near-black fill {p['fill']} (zero black ink)")
        token, dist = nearest_token(p["fill"], palette)
        if dist > max_palette_distance:
            warnings.append(f"{p['id']}: fill {p['fill']} is {dist} from "
                            f"nearest palette token {token}")
        try:
            path_segments(p["d"])
        except ValueError as e:
            errors.append(f"{p['id']}: {e}")
        if p["visibility"] not in ("always", "neutral", "neutral+closed") and \
                p["visibility"] not in manifest.get("expressions", []):
            errors.append(f"{p['id']}: unknown visibility {p['visibility']}")
    return errors, warnings


def qa_image(path, palette=None):
    """Transparency / near-black / palette-distance report for a PNG."""
    import numpy as np
    from PIL import Image

    palette = palette or load_palette()
    im = Image.open(path).convert("RGBA")
    a = np.array(im)
    opaque = a[..., 3] > 200
    rgb = a[..., :3][opaque]
    near_black = int((rgb.max(axis=1) < 40).sum()) if len(rgb) else 0
    # dominant colors by coarse quantization
    q = (rgb // 16).astype(int)
    keys, counts = np.unique(q[:, 0] * 256 + q[:, 1] * 16 + q[:, 2],
                             return_counts=True)
    dominant = []
    for k in keys[np.argsort(-counts)[:8]]:
        center = [int((k // 256) * 16 + 8), int(((k // 16) % 16) * 16 + 8),
                  int((k % 16) * 16 + 8)]
        token, dist = nearest_token(rgb_to_hex(center), palette)
        dominant.append(dict(color=rgb_to_hex(center), token=token,
                             distance=dist))
    return dict(path=path, size=list(im.size),
                transparent_fraction=round(float((a[..., 3] < 8).mean()), 4),
                has_transparency=bool((a[..., 3] < 8).any()),
                near_black_px=near_black, dominant=dominant)


def render_sheet(manifest, dst, variants=None, cell=420):
    """Composite QA sheet: one cell per (expression, tint overrides) variant,
    rasterized from the manifest paths themselves (what the app draws)."""
    from PIL import Image, ImageDraw

    variants = variants or [(e, {}) for e in manifest["expressions"]]
    vb = manifest["viewBox"]
    sheet = Image.new("RGBA", (cell * len(variants), cell), (253, 248, 238, 255))
    for col, (expression, tints) in enumerate(variants):
        layer = Image.new("RGBA", (cell, cell), (0, 0, 0, 0))
        draw = ImageDraw.Draw(layer)
        scale = min(cell / vb[2], cell / vb[3]) * 0.96
        ox = col * cell + (cell - vb[2] * scale) / 2 - vb[0] * scale
        oy = (cell - vb[3] * scale) / 2 - vb[1] * scale
        for p in visible_parts(manifest, expression):
            pts = path_points(p["d"], steps=24)
            if p.get("transform"):
                pts = [apply_affine(p["transform"], q) for q in pts]
            fill = tints.get(p.get("tintRole"), p["fill"])
            poly = [(ox - col * cell + x * scale, oy + y * scale) for x, y in pts]
            part_layer = Image.new("RGBA", (cell, cell), (0, 0, 0, 0))
            ImageDraw.Draw(part_layer).polygon(
                poly, fill=hex_to_rgb(fill) + (255,))
            if p.get("clip"):
                cx, cy, cw, ch = p["clip"]
                mask = Image.new("L", (cell, cell), 0)
                ImageDraw.Draw(mask).rectangle(
                    [ox - col * cell + cx * scale, oy + cy * scale,
                     ox - col * cell + (cx + cw) * scale,
                     oy + (cy + ch) * scale], fill=255)
                alpha = part_layer.split()[3].point(
                    lambda v: v)
                from PIL import ImageChops
                part_layer.putalpha(ImageChops.multiply(alpha, mask))
            layer.alpha_composite(part_layer)
        sheet.alpha_composite(layer, (col * cell, 0))
    sheet.convert("RGB").save(dst)
    return dst


def emit_swift(manifest):
    """Generated Swift data alternative to the bundled JSON manifest."""
    body = json.dumps(manifest, separators=(",", ":"))
    return ("// Generated by tools/storybook/storybook_pipeline.py emit-swift.\n"
            "// Prefer the bundled JSON manifest; this exists for targets\n"
            "// that cannot ship resources.\n"
            f"enum StorybookManifestData {{\n"
            f"    static let {manifest['id'].replace('-', '_')}JSON = "
            f"#\"\"\"\n{body}\n\"\"\"#\n}}\n")


# ---------------------------------------------------------------- CLI

def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__)
    sub = ap.add_subparsers(dest="cmd", required=True)
    p = sub.add_parser("cutout"); p.add_argument("src"); p.add_argument("dst")
    p.add_argument("--local", action="store_true", help="local-route keying")
    p = sub.add_parser("slice"); p.add_argument("src"); p.add_argument("outdir")
    p.add_argument("--rows", type=int, default=3)
    p.add_argument("--cols", type=int, default=3)
    p.add_argument("--names", help="comma-separated, row-major")
    p.add_argument("--local", action="store_true")
    p = sub.add_parser("trace"); p.add_argument("src"); p.add_argument("dst")
    p.add_argument("--palette-locked", action="store_true")
    p = sub.add_parser("manifest"); p.add_argument("grouped_svg")
    p.add_argument("dst"); p.add_argument("--expressions")
    p.add_argument("--id", default="storybook-girl")
    p = sub.add_parser("qa"); p.add_argument("paths", nargs="+")
    p = sub.add_parser("sheet"); p.add_argument("manifest"); p.add_argument("dst")
    p = sub.add_parser("emit-swift"); p.add_argument("manifest")
    p.add_argument("dst")
    args = ap.parse_args(argv)

    if args.cmd == "cutout":
        print(json.dumps(cutout(args.src, args.dst,
                                KEYING_LOCAL if args.local else None), indent=1))
    elif args.cmd == "slice":
        names = args.names.split(",") if args.names else None
        print(json.dumps(slice_sprite_page(
            args.src, args.outdir, args.rows, args.cols, names,
            KEYING_LOCAL if args.local else None), indent=1))
    elif args.cmd == "trace":
        print(json.dumps(trace_image(args.src, args.dst,
                                     args.palette_locked), indent=1))
    elif args.cmd == "manifest":
        manifest = build_manifest(
            open(args.grouped_svg).read(),
            open(args.expressions).read() if args.expressions else None,
            character_id=args.id)
        errors, warnings = validate_manifest(manifest)
        for w in warnings:
            print("warning:", w, file=sys.stderr)
        if errors:
            for e in errors:
                print("error:", e, file=sys.stderr)
            return 1
        with open(args.dst, "w") as f:
            json.dump(manifest, f, indent=1)
            f.write("\n")
        print(f"{args.dst}: {len(manifest['parts'])} parts, "
              f"expressions {manifest['expressions']}")
    elif args.cmd == "qa":
        failed = False
        for path in args.paths:
            if path.endswith(".json"):
                errors, warnings = validate_manifest(json.load(open(path)))
                print(path, "errors:", errors, "warnings:", warnings)
                failed |= bool(errors)
            else:
                report = qa_image(path)
                print(json.dumps(report, indent=1))
                failed |= report["near_black_px"] > 0
        return 1 if failed else 0
    elif args.cmd == "sheet":
        manifest = json.load(open(args.manifest))
        variants = [(e, {}) for e in manifest["expressions"]] + [
            ("neutral", {"dress": "#74B3E0", "dressShade": "#4E8EC0"})]
        print(render_sheet(manifest, args.dst, variants))
    elif args.cmd == "emit-swift":
        manifest = json.load(open(args.manifest))
        open(args.dst, "w").write(emit_swift(manifest))
        print(args.dst)
    return 0


if __name__ == "__main__":
    sys.exit(main())
