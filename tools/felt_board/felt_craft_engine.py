"""Fast C-accelerated Pillow merino wool-felt texture and fuzzy fibrous edge engine."""
from __future__ import annotations

import math
import random
from PIL import Image, ImageChops, ImageDraw, ImageFilter


def make_merino_wool_tile(size: int = 512, seed: int = 108) -> Image.Image:
    """Create a seamless tileable merino wool-felt heather brightness map (mode 'L')."""
    rng = random.Random(seed)
    base = Image.new("L", (size, size), 128)
    draw = ImageDraw.Draw(base)

    # Soft mottled wool heather clouds (tactile organic density variation)
    for _ in range(420):
        x = rng.randint(0, size - 1)
        y = rng.randint(0, size - 1)
        r = rng.randint(10, 32)
        v = rng.randint(112, 146)
        for dx in (-size, 0, size):
            for dy in (-size, 0, size):
                if -r <= x + dx <= size + r and -r <= y + dy <= size + r:
                    draw.ellipse((x + dx - r, y + dy - r, x + dx + r, y + dy + r), fill=v)

    base = base.filter(ImageFilter.GaussianBlur(radius=6.0))
    draw = ImageDraw.Draw(base)

    # 5,500 multi-directional tangled 2-segment curved wool filaments wrapped cleanly across edges
    for _ in range(5500):
        x0 = rng.uniform(0, size)
        y0 = rng.uniform(0, size)
        ang1 = rng.uniform(0, math.pi * 2.0)
        ang2 = ang1 + rng.uniform(-0.65, 0.65)
        len1 = rng.uniform(4.0, 9.5)
        len2 = rng.uniform(3.5, 8.5)
        x1 = x0 + math.cos(ang1) * len1
        y1 = y0 + math.sin(ang1) * len1
        x2 = x1 + math.cos(ang2) * len2
        y2 = y1 + math.sin(ang2) * len2
        v = rng.choice((88, 96, 104, 112, 146, 154, 164, 172))
        for dx in (-size, 0, size):
            for dy in (-size, 0, size):
                if -24 <= x0 + dx <= size + 24 and -24 <= y0 + dy <= size + 24:
                    draw.line((x0 + dx, y0 + dy, x1 + dx, y1 + dy, x2 + dx, y2 + dy), fill=v, width=1)

    # Tiny fine micro-speckle heather fiber knots
    for _ in range(1400):
        x = rng.uniform(0, size)
        y = rng.uniform(0, size)
        v = rng.choice((94, 106, 152, 168))
        draw.point((int(x) % size, int(y) % size), fill=v)

    return base.filter(ImageFilter.GaussianBlur(radius=0.45))


def make_wool_nap_tile(size: int = 256, seed: int = 77) -> Image.Image:
    """Create a seamless 256x256 RGBA directional wool-nap fiber sheen overlay tile."""
    rng = random.Random(seed)
    rgba = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(rgba)

    # Warm brushed cream-wool micro-strands angled along horizontal nap brush axis (0 deg)
    for _ in range(2200):
        x = rng.uniform(0, size)
        y = rng.uniform(0, size)
        ang = rng.uniform(-0.28, 0.28)
        length = rng.uniform(5.0, 15.0)
        x2 = x + math.cos(ang) * length
        y2 = y + math.sin(ang) * length
        is_light = rng.random() > 0.34
        if is_light:
            col = (253, 246, 232, rng.randint(24, 66))
        else:
            col = (128, 104, 88, rng.randint(14, 38))
        for dx in (-size, 0, size):
            for dy in (-size, 0, size):
                if -20 <= x + dx <= size + 20 and -20 <= y + dy <= size + 20:
                    draw.line((x + dx, y + dy, x2 + dx, y2 + dy), fill=col, width=1)
    return rgba.filter(ImageFilter.GaussianBlur(radius=0.4))


def tile_greyscale(tile: Image.Image, width: int, height: int) -> Image.Image:
    """Tile a greyscale image to (width, height) using fast C paste."""
    tw, th = tile.size
    tiled = Image.new("L", (width, height))
    for y in range(0, height, th):
        for x in range(0, width, tw):
            tiled.paste(tile, (x, y))
    return tiled


def _clamp_rgb_lut(min_v: int = 40, max_v: int = 252) -> list[int]:
    return [min_v if i < min_v else (max_v if i > max_v else i) for i in range(256)]


_BOARD_LUT = _clamp_rgb_lut(40, 252) * 3
_CUTOUT_LUT = _clamp_rgb_lut(44, 252) * 3


def apply_wool_texture_rgb(img: Image.Image, tile: Image.Image, strength: float = 0.34) -> Image.Image:
    """Apply rich merino wool texture to an RGB board/tray via C-fast soft_light + blend."""
    rgb = img.convert("RGB")
    w, h = rgb.size
    tiled = tile_greyscale(tile, w, h)
    tiled_rgb = Image.merge("RGB", (tiled, tiled, tiled))
    soft = ImageChops.soft_light(rgb, tiled_rgb)
    blended = Image.blend(rgb, soft, max(0.0, min(1.0, strength)))
    # Subtle warm matte wool grain lift & zero near-black clamp
    return blended.point(_BOARD_LUT)


def apply_fuzzy_felt_cutout(img: Image.Image, tile: Image.Image, seed: int = 1) -> Image.Image:
    """Apply merino wool texture inside alpha + synthesize authentic scissor-cut fuzzy wool edges."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
    r_ch, g_ch, b_ch, a_ch = rgba.split()
    rgb = Image.merge("RGB", (r_ch, g_ch, b_ch))

    # Step A: Rich merino wool heather texture inside felt silhouette
    tiled = tile_greyscale(tile, w, h)
    tiled_rgb = Image.merge("RGB", (tiled, tiled, tiled))
    soft = ImageChops.soft_light(rgb, tiled_rgb)
    textured_rgb = Image.blend(rgb, soft, 0.42).point(_CUTOUT_LUT)

    # Step B: Subtle 2.5mm cut-felt thickness bevel (warm top-left lit edge, deeper bottom-right ply edge)
    a_tl = ImageChops.offset(a_ch, 2, 2)
    a_br = ImageChops.offset(a_ch, -2, -2)
    rim_lit = ImageChops.subtract(a_ch, a_tl)
    rim_shade = ImageChops.subtract(a_ch, a_br)

    warm_lit = ImageChops.add(textured_rgb, Image.new("RGB", (w, h), (22, 18, 12)))
    warm_shade = ImageChops.subtract(textured_rgb, Image.new("RGB", (w, h), (18, 16, 15)))
    textured_rgb = Image.composite(warm_lit, textured_rgb, rim_lit.point(lambda v: int(v * 0.45)))
    textured_rgb = Image.composite(warm_shade, textured_rgb, rim_shade.point(lambda v: int(v * 0.42)))
    textured_rgb = textured_rgb.point(_CUTOUT_LUT)

    # Step C: Synthesize organic scissor-cut fuzzy fibrous edges around the perimeter
    outer = a_ch.filter(ImageFilter.MaxFilter(5))
    inner = a_ch.filter(ImageFilter.MinFilter(5))
    perim = ImageChops.subtract(outer, inner)

    bbox = perim.getbbox()
    fuzz = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    if bbox:
        rng = random.Random(seed)
        fdraw = ImageDraw.Draw(fuzz)
        perim_px = perim.load()
        alpha_px = a_ch.load()
        col_px = textured_rgb.load()

        # Collect perimeter points cleanly inside bounding box at stride 2
        pts: list[tuple[int, int]] = []
        x0, y0, x1, y1 = bbox
        for py in range(max(4, y0), min(h - 4, y1), 2):
            for px in range(max(4, x0), min(w - 4, x1), 2):
                if perim_px[px, py] > 42:
                    pts.append((px, py))

        for px, py in pts:
            # Find outward normal via finite difference on alpha
            gx = int(alpha_px[min(w - 1, px + 3), py]) - int(alpha_px[max(0, px - 3), py])
            gy = int(alpha_px[px, min(h - 1, py + 3)]) - int(alpha_px[px, max(0, py - 3)])
            nx, ny = -gx, -gy
            nlen = math.hypot(nx, ny)
            if nlen < 1.0:
                out_ang = rng.uniform(0, math.pi * 2.0)
            else:
                out_ang = math.atan2(ny, nx)

            # Pick the brightest high-alpha interior pixel in a small local neighborhood
            # so narrow sharp tips never sample transparent black (0,0,0) or inner ply shadows.
            best_score = -1
            best_col = None
            for dy_s in (-4, -2, 0, 2, 4):
                yy = py + dy_s
                if yy < 0 or yy >= h:
                    continue
                for dx_s in (-4, -2, 0, 2, 4):
                    xx = px + dx_s
                    if xx < 0 or xx >= w:
                        continue
                    aa = alpha_px[xx, yy]
                    if aa < 160:
                        continue
                    rr, gg, bb = col_px[xx, yy]
                    score = aa * 4 + rr + gg + bb
                    if score > best_score:
                        best_score = score
                        best_col = (rr, gg, bb)
            if best_col is None:
                continue
            cr, cg, cb = best_col
            # Warm merino wool edge fiber tint
            fr = min(252, max(56, cr + rng.randint(12, 26)))
            fg = min(250, max(52, cg + rng.randint(12, 24)))
            fb = min(248, max(48, cb + rng.randint(10, 20)))

            # Draw 2–3 short velvety craft-felt micro-fibers along the cut ridge
            fiber_count = 3 if rng.random() < 0.5 else 2
            for _ in range(fiber_count):
                ang = out_ang + rng.uniform(-1.15, 1.15)
                flen = rng.uniform(2.2, 5.4)
                jx = px + rng.uniform(-1.0, 1.0)
                jy = py + rng.uniform(-1.0, 1.0)
                ex = jx + math.cos(ang) * flen
                ey = jy + math.sin(ang) * flen
                fa = rng.randint(65, 138)
                fdraw.line((jx, jy, ex, ey), fill=(fr, fg, fb, fa), width=1)

            # Soft matte wool nap tuft along the scissor-cut border
            if rng.random() < 0.34:
                tr = rng.uniform(1.3, 2.5)
                tx = px + math.cos(out_ang) * rng.uniform(0.3, 1.8)
                ty = py + math.sin(out_ang) * rng.uniform(0.3, 1.8)
                fdraw.ellipse((tx - tr, ty - tr, tx + tr, ty + tr), fill=(fr, fg, fb, rng.randint(75, 130)))

    fuzz = fuzz.filter(ImageFilter.GaussianBlur(radius=0.55))

    # Step D: Very subtle matte felt ply grounding shadow (dynamic loft/tightening happens in SwiftUI)
    soft_ply = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    shadow_alpha = a_ch.filter(ImageFilter.GaussianBlur(radius=3.5)).point(lambda v: int(v * 0.16))
    shadow_offset = ImageChops.offset(shadow_alpha, 0, 3)
    soft_ply.paste((82, 62, 54, 255), (0, 0), shadow_offset)

    main_rgba = textured_rgb.convert("RGBA")
    main_rgba.putalpha(a_ch)

    # Composite: soft ply shadow -> fuzzy wool edge fibers -> main textured wool cutout
    composed = Image.alpha_composite(soft_ply, fuzz)
    composed = Image.alpha_composite(composed, main_rgba)
    return composed
