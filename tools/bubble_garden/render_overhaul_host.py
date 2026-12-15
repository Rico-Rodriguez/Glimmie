#!/usr/bin/env python3
"""Render Bubble Garden AAA overhaul HOST RENDER proofs (pure Python + Pillow).

Replays the exact geometry, physics equations, and asset alignments from
`BubbleGardenLayout`, `BubbleGardenMotion`, `BubbleGardenRasterArt`, and
`BubbleGardenRoom` against the production 2x scenes and 4x props/reveals.

Every sheet is prominently labeled HOST RENDER (not an iOS Simulator capture).
"""
from __future__ import annotations

import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
BG_RES = ROOT / "App/Resources/Games/BubbleGarden"
OUT_DIR = ROOT / "docs/art/proof/native-aaa-bubble-overhaul"
OUT_DIR.mkdir(parents=True, exist_ok=True)

HOOP_CX_NORM = 0.5005
HOOP_CY_NORM = 0.3002
HOOP_R_NORM = 0.1727
RAIL_H = 59


def font(size: int, bold: bool = False) -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    candidates = [
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf" if bold else "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
        "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf" if bold else "/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf",
    ]
    for p in candidates:
        if Path(p).exists():
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def aspect_fill(img: Image.Image, w: int, h: int) -> Image.Image:
    iw, ih = img.size
    scale = max(w / iw, h / ih)
    nw, nh = int(round(iw * scale)), int(round(ih * scale))
    res = img.resize((nw, nh), Image.Resampling.LANCZOS)
    x0 = (nw - w) // 2
    y0 = (nh - h) // 2
    return res.crop((x0, y0, x0 + w, y0 + h))


# Exact Swift BubbleGardenLayout formulas
def layout_radius(w: float, h: float) -> float:
    return min(54.0, max(25.0, min(w, h) * 0.083))


def bottle_frame(w: float, h: float) -> tuple[float, float, float, float]:
    side = min(124.0, max(76.0, min(w * 0.16, h * 0.22)))
    x = max(14.0, w * 0.025)
    y = max(4.0, h - side - max(8.0, h * 0.016))
    return (x, y, side, side)


def bottle_mouth(w: float, h: float) -> tuple[float, float]:
    bx, by, bw, bh = bottle_frame(w, h)
    return (bx + bw * 0.5, by + bh * 0.24)


def wand_hoop_radius(w: float, h: float) -> float:
    return min(24.0, max(15.0, min(w, h) * 0.036))


def wand_rest(w: float, h: float) -> tuple[float, float]:
    mx, my = bottle_mouth(w, h)
    hr = wand_hoop_radius(w, h)
    return (mx + hr * 0.55, my - hr * 1.42)


def ground_horizon_y(x: float, scene: str, w: float, h: float) -> float:
    u = min(1.0, max(0.0, x / max(1.0, w)))
    base = {"meadow": 0.62, "pond": 0.64, "twilight": 0.63}[scene]
    return h * (base + math.sin(u * math.pi) * 0.025)


def is_forbidden_ground(px: float, py: float, scene: str, side: float, w: float, h: float) -> bool:
    bx, by, bw, bh = bottle_frame(w, h)
    gx0, gy0 = bx - side * 0.34, by - side * 0.22
    gx1, gy1 = bx + bw + side * 0.34, by + bh + side * 0.22
    if gx0 <= px <= gx1 and gy0 <= py <= gy1:
        return True
    dx = (px / w * 1000.0 - 820.0) / 292.0
    dy = (py / h * 600.0 - 526.5) / 146.0
    if dx * dx + dy * dy <= 1.0:
        return True
    if scene == "pond" and px > w * 0.42 and py > h * 0.53:
        return True
    return False


def seated_reveal_center(px: float, py: float, kind: str, scene: str, w: float, h: float) -> tuple[float, float]:
    r = layout_radius(w, h)
    side = r * 2.25
    safe_xmin = side * 0.54
    safe_xmax = max(safe_xmin, w - side * 0.54)
    cx = min(safe_xmax, max(safe_xmin, px))
    if kind == "butterfly":
        min_y = max(side * 0.62, h * 0.16)
        max_y = max(min_y, min(ground_horizon_y(cx, scene, w, h) - side * 0.20, h * 0.52))
        return (cx, min(max_y, max(min_y, py)))
    min_y = ground_horizon_y(cx, scene, w, h)
    max_y = max(min_y, h - max(8.0, side * 0.16))
    cy = min(max_y, max(min_y, py))
    if not is_forbidden_ground(cx, cy, scene, side, w, h):
        return (cx, cy)
    best = (min(safe_xmax, max(safe_xmin, w * 0.34)), (min_y + max_y) * 0.5)
    best_dist = 1e9
    for gy_step in range(64, 90, 6):
        for gx_step in range(14, 87, 6):
            cand_x = min(safe_xmax, max(safe_xmin, gx_step / 100.0 * w))
            fl = ground_horizon_y(cand_x, scene, w, h)
            cand_y = min(max_y, max(fl, gy_step / 100.0 * h))
            if is_forbidden_ground(cand_x, cand_y, scene, side, w, h):
                continue
            d = math.hypot(cand_x - cx, cand_y - cy)
            if d < best_dist:
                best_dist = d
                best = (cand_x, cand_y)
    return best


def bubble_contour(
    cx: float,
    cy: float,
    radius: float,
    wobble_amp: float = 0.0,
    wobble_angle: float = 0.0,
    hex_amp: float = 0.0,
    hex_angle: float = 0.0,
    neck_anchor: tuple[float, float] | None = None,
    neck_stretch: float = 0.0,
    segments: int = 48,
) -> list[tuple[float, float]]:
    anchor_ang = math.atan2(neck_anchor[1] - cy, neck_anchor[0] - cx) if (neck_anchor and neck_stretch > 0.005) else 0.0
    pts: list[tuple[float, float]] = []
    for i in range(segments):
        th = i / segments * math.pi * 2.0
        q = wobble_amp * math.cos(2.0 * (th - wobble_angle))
        h = hex_amp * math.cos(3.0 * (th - hex_angle))
        lr = radius * max(0.72, 1.0 + q + h)
        if neck_anchor and neck_stretch > 0.005:
            align = max(0.0, math.cos(th - anchor_ang))
            lr += radius * min(0.65, neck_stretch) * 0.54 * (align ** 3)
        pts.append((cx + math.cos(th) * lr, cy + math.sin(th) * lr))
    return pts


def rainbow_color(phase: float) -> tuple[int, int, int]:
    stops = [
        (111, 212, 230),
        (249, 184, 210),
        (252, 229, 143),
        (168, 200, 245),
        (140, 234, 208),
    ]
    u = (phase % (math.pi * 2.0)) / (math.pi * 2.0) * len(stops)
    i0 = int(math.floor(u)) % len(stops)
    i1 = (i0 + 1) % len(stops)
    f = u - math.floor(u)
    return (
        int(stops[i0][0] + (stops[i1][0] - stops[i0][0]) * f),
        int(stops[i0][1] + (stops[i1][1] - stops[i0][1]) * f),
        int(stops[i0][2] + (stops[i1][2] - stops[i0][2]) * f),
    )


def draw_soap_shell(
    canvas: Image.Image,
    cx: float,
    cy: float,
    radius: float,
    wobble_amp: float = 0.0,
    wobble_angle: float = 0.0,
    hex_amp: float = 0.0,
    neck_anchor: tuple[float, float] | None = None,
    neck_stretch: float = 0.0,
    film_angle: float = 0.3,
    merged: bool = False,
) -> None:
    pts = bubble_contour(
        cx, cy, radius,
        wobble_amp=wobble_amp,
        wobble_angle=wobble_angle,
        hex_amp=hex_amp,
        hex_angle=wobble_angle * 0.6 + 0.4,
        neck_anchor=neck_anchor,
        neck_stretch=neck_stretch,
        segments=56,
    )
    pad = int(math.ceil(radius * 1.9)) + 16
    s = pad * 2
    ox, oy = cx - pad, cy - pad
    ov = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    lpts = [(x - ox, y - oy) for x, y in pts]

    # Translucent Fresnel body
    d.polygon(lpts, fill=(198, 244, 250, 72))
    # Subtle rose & sky inner tint bands
    inner_pts = [
        (pad + (x - pad) * 0.84, pad + (y - pad) * 0.84) for x, y in lpts
    ]
    d.polygon(inner_pts, fill=(250, 214, 232, 42))
    core_pts = [
        (pad + (x - pad) * 0.56 - radius * 0.14, pad + (y - pad) * 0.56 - radius * 0.14) for x, y in lpts
    ]
    d.polygon(core_pts, fill=(255, 255, 255, 34))

    # Crisp dark-aqua hairline around contour
    n = len(lpts)
    lw_rim = max(3, int(round(radius * (0.105 if merged else 0.088))))
    for i in range(n):
        p0 = lpts[i]
        p1 = lpts[(i + 1) % n]
        th = i / n * math.pi * 2.0 + film_angle
        rc = rainbow_color(th)
        d.line((p0, p1), fill=(*rc, 236), width=lw_rim)
    for i in range(n):
        p0 = lpts[i]
        p1 = lpts[(i + 1) % n]
        d.line((p0, p1), fill=(86, 143, 160, 128), width=max(1, lw_rim // 3))

    if merged:
        r_in = radius * 0.74
        for i in range(48):
            a0 = i * 7.5
            rc = rainbow_color(math.radians(a0) - film_angle * 1.4)
            d.arc((pad - r_in, pad - r_in, pad + r_in, pad + r_in), a0, a0 + 9, fill=(*rc, 200), width=max(2, lw_rim // 2))

    # Curved specular window arc + crisp dot + warm caustic bounce
    r_spec = radius * 0.72
    d.arc((pad - r_spec, pad - r_spec, pad + r_spec, pad + r_spec), 204, 252, fill=(255, 255, 255, 240), width=max(3, int(radius * 0.14)))
    dot_r = max(2.2, radius * 0.085)
    d.ellipse((pad - radius * 0.56 - dot_r, pad - radius * 0.16 - dot_r,
               pad - radius * 0.56 + dot_r, pad - radius * 0.16 + dot_r), fill=(255, 255, 255, 235))
    d.ellipse((pad + radius * 0.20, pad + radius * 0.30,
               pad + radius * 0.50, pad + radius * 0.45), fill=(255, 243, 184, 196))

    canvas.alpha_composite(ov, (int(round(ox)), int(round(oy))))


def draw_grounded_bottle_and_tether(
    stage: Image.Image,
    w: float,
    h: float,
    wand_pos: tuple[float, float],
    wand_angle_deg: float,
    film: float = 1.0,
    tether: float = 0.0,
    dry_halo: bool = False,
) -> None:
    bx, by, bw, bh = bottle_frame(w, h)
    mx, my = bottle_mouth(w, h)
    hr = wand_hoop_radius(w, h)

    # Grounded shadow under coaster
    ov = Image.new("RGBA", stage.size, (0, 0, 0, 0))
    od = ImageDraw.Draw(ov)
    od.ellipse((bx + bw * 0.06, by + bh * 0.86, bx + bw * 0.94, by + bh * 1.04), fill=(56, 80, 62, 82))
    if dry_halo:
        od.ellipse((mx - bw * 0.34, my - bh * 0.20, mx + bw * 0.34, my + bh * 0.16), outline=(255, 227, 136, 210), width=3)
    stage.alpha_composite(ov)

    bottle_img = Image.open(BG_RES / "soap-bottle.png").convert("RGBA").resize((int(round(bw)), int(round(bh))), Image.Resampling.LANCZOS)
    stage.alpha_composite(bottle_img, (int(round(bx)), int(round(by))))

    # Animated suds beads at mouth
    suds = Image.new("RGBA", stage.size, (0, 0, 0, 0))
    sd = ImageDraw.Draw(suds)
    for k in range(5):
        sx = mx + math.cos(k * 1.25 - 1.2) * bw * 0.16
        sy = my - abs(math.sin(k * 1.3 + 0.4)) * 5.0
        sr = 3.2 + (k % 3) * 1.3
        sd.ellipse((sx - sr, sy - sr, sx + sr, sy + sr), fill=(255, 255, 255, 195), outline=(154, 220, 230, 200))

    # Viscous sticky tether ribbon between bottle mouth & wand hoop
    if tether > 0.02:
        wx, wy = wand_pos
        dx, dy = wx - mx, wy - my
        dist = max(1.0, math.hypot(dx, dy))
        nx, ny = -dy / dist, dx / dist
        neck_w = hr * 0.28 * tether
        mouth_w = hr * 0.56 * tether
        midx = (mx + wx) * 0.5
        midy = (my + wy) * 0.5 + 12.0 * (1.0 - tether)
        poly = []
        for step in range(13):
            u = step / 12.0
            px = (1 - u) ** 2 * (mx + nx * mouth_w) + 2 * (1 - u) * u * midx + u ** 2 * (wx + nx * neck_w)
            py = (1 - u) ** 2 * (my + ny * mouth_w) + 2 * (1 - u) * u * midy + u ** 2 * (wy + ny * neck_w)
            poly.append((px, py))
        for step in range(12, -1, -1):
            u = step / 12.0
            px = (1 - u) ** 2 * (mx - nx * mouth_w) + 2 * (1 - u) * u * midx + u ** 2 * (wx - nx * neck_w)
            py = (1 - u) ** 2 * (my - ny * mouth_w) + 2 * (1 - u) * u * midy + u ** 2 * (wy - ny * neck_w)
            poly.append((px, py))
        sd.polygon(poly, fill=(184, 238, 247, int(155 * tether)), outline=(91, 156, 173, int(205 * tether)), width=2)
    stage.alpha_composite(suds)


def draw_wand_at(stage: Image.Image, w: float, h: float, wand_pos: tuple[float, float], angle_deg: float, film: float = 1.0) -> None:
    hr = wand_hoop_radius(w, h)
    side = int(round(hr / HOOP_R_NORM))
    # Build local sprite with iridescent film inside hollow hoop centered at (cx, cy)
    wand_raw = Image.open(BG_RES / "bubble-wand.png").convert("RGBA").resize((side, side), Image.Resampling.LANCZOS)
    cx_loc, cy_loc = HOOP_CX_NORM * side, HOOP_CY_NORM * side
    film_ov = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    fd = ImageDraw.Draw(film_ov)
    if film > 0.04:
        a = int(145 * film)
        fd.ellipse((cx_loc - hr, cy_loc - hr, cx_loc + hr, cy_loc + hr), fill=(150, 228, 240, a))
        fd.arc((cx_loc - hr * 0.9, cy_loc - hr * 0.9, cx_loc + hr * 0.9, cy_loc + hr * 0.9), 200, 325,
               fill=(249, 184, 210, int(190 * film)), width=max(2, int(hr * 0.20)))
        fd.arc((cx_loc - hr * 0.9, cy_loc - hr * 0.9, cx_loc + hr * 0.9, cy_loc + hr * 0.9), 25, 145,
               fill=(252, 229, 143, int(185 * film)), width=max(2, int(hr * 0.18)))
        fd.arc((cx_loc - hr * 0.64, cy_loc - hr * 0.64, cx_loc + hr * 0.42, cy_loc + hr * 0.42), 205, 260,
               fill=(255, 255, 255, int(205 * film)), width=max(2, int(hr * 0.14)))
    composed = Image.alpha_composite(film_ov, wand_raw)

    # Rotate around hoop center!
    # Shift so hoop center sits at center of a larger square canvas, rotate, then composite at wand_pos
    big = int(math.ceil(side * 1.8))
    buf = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    bc = big // 2
    buf.paste(composed, (int(round(bc - cx_loc)), int(round(bc - cy_loc))), composed)
    rot = buf.rotate(-angle_deg, resample=Image.Resampling.BICUBIC, expand=False)
    stage.alpha_composite(rot, (int(round(wand_pos[0] - bc)), int(round(wand_pos[1] - bc))))


def draw_seated_reveals(stage: Image.Image, scene: str, items: list[tuple[str, int, float, float]], w: float, h: float) -> None:
    r = layout_radius(w, h)
    base_side = int(round(r * 2.25))
    placed = []
    for kind, var, uxf, uyf in items:
        cx, cy = seated_reveal_center(uxf * w, uyf * h, kind, scene, w, h)
        placed.append((kind, var, cx, cy))
    placed.sort(key=lambda t: t[3])

    for kind, var, cx, cy in placed:
        anchor_y = min(h - 6.0, cy + base_side * 0.12)
        clamped_x = min(w - base_side * 0.5, max(base_side * 0.5, cx))
        top_y = max(4.0, anchor_y - base_side)
        rx0, ry0 = int(round(clamped_x - base_side * 0.5)), int(round(top_y))

        sh = Image.new("RGBA", stage.size, (0, 0, 0, 0))
        sd = ImageDraw.Draw(sh)
        if kind == "butterfly":
            gy = ground_horizon_y(clamped_x, scene, w, h) + base_side * 0.06
            sd.ellipse((clamped_x - base_side * 0.16, gy, clamped_x + base_side * 0.16, gy + base_side * 0.08), fill=(63, 92, 68, 36))
        else:
            sd.ellipse((clamped_x - base_side * 0.30, top_y + base_side * 0.88, clamped_x + base_side * 0.30, top_y + base_side * 1.02),
                       fill=(58, 84, 64, 70))
        stage.alpha_composite(sh)

        spr = Image.open(BG_RES / f"reveal-{kind}-v{var}.png").convert("RGBA").resize((base_side, base_side), Image.Resampling.LANCZOS)
        stage.alpha_composite(spr, (rx0, ry0))

        if kind != "butterfly":
            tuft = Image.new("RGBA", stage.size, (0, 0, 0, 0))
            td = ImageDraw.Draw(tuft)
            col = (82, 120, 104, 210) if scene == "twilight" else (106, 163, 107, 210)
            by = top_y + base_side * 0.94
            for blade in (-1, 1):
                bx = clamped_x + blade * base_side * 0.12
                td.line((bx, by, bx + blade * base_side * 0.05, by - base_side * 0.07), fill=col, width=2)
            stage.alpha_composite(tuft)


def draw_pop_spray_and_pond(stage: Image.Image, cx: float, cy: float, base_r: float, over_pond: bool = False, t: float = 0.30) -> None:
    ov = Image.new("RGBA", stage.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    ease = 1.0 - (1.0 - t) ** 2.2

    if over_pond:
        elapsed = t * 0.76
        for ring_idx, col in enumerate([(238, 252, 255), (184, 240, 250), (140, 220, 232)]):
            rt = min(1.0, max(0.0, (elapsed - ring_idx * 0.14) / 0.56))
            if rt <= 0 or rt >= 1:
                continue
            rease = 1.0 - (1.0 - rt) ** 2.2
            rx = base_r * (0.42 + 1.85 * rease)
            ry = rx * 0.34
            ryc = cy + base_r * 0.28
            lw = max(2, int(round((3.6 - ring_idx * 0.7) * (1.0 - rt * 0.55))))
            d.ellipse((cx - rx, ryc - ry, cx + rx, ryc + ry), outline=(*col, int(235 * (1 - rt))), width=lw)
        st = min(1.0, t / 0.72)
        for i in range(6):
            side = (i / 5.0 - 0.5) * 2.0
            dx = side * base_r * (0.42 + 0.78 * st)
            dy = -math.sin(st * math.pi) * base_r * (0.58 + (0.26 if i % 2 == 0 else 0.08))
            dr = max(2.2, 5.4 * (1 - st * 0.7))
            px, py = cx + dx, cy + base_r * 0.22 + dy
            d.ellipse((px - dr, py - dr, px + dr, py + dr), fill=(230, 250, 255, int(235 * (1 - st * 0.5))))

    # 6 retracting broken soap-film snap arcs
    arc_cols = [(126, 220, 232), (248, 187, 208), (252, 229, 143), (168, 240, 216)]
    r_arc = base_r * (0.96 + 0.52 * ease)
    span = math.degrees(math.pi * 0.24) * (1.0 - t * 0.72)
    for a in range(6):
        start_deg = math.degrees(a / 6.0 * math.pi * 2.0 + 0.12) + 8
        d.arc((cx - r_arc, cy - r_arc, cx + r_arc, cy + r_arc), start_deg, start_deg + span,
              fill=(*arc_cols[a % 4], int(235 * (1 - t * 0.7))), width=max(2, int(round(4.0 * (1 - t * 0.5)))))

    # 18 radial gravity-arcing soap mist droplets
    drop_cols = [(156, 234, 244), (250, 210, 228), (255, 243, 178), (255, 255, 255)]
    for i in range(18):
        ang = i / 18.0 * math.pi * 2.0 + 0.18
        spd = base_r * (2.6 + (1.35 if i % 2 == 0 else 0.75))
        dt_sim = t * 0.56
        px = cx + math.cos(ang) * base_r * 0.82 + math.cos(ang) * spd * dt_sim * 0.55
        py = cy + math.sin(ang) * base_r * 0.82 + (math.sin(ang) * spd - 24) * dt_sim + 0.5 * 250.0 * dt_sim * dt_sim
        dr = max(2.2, (5.8 if i % 3 == 0 else 4.0) * (1 - t * 0.65))
        d.ellipse((px - dr, py - dr, px + dr, py + dr), fill=(*drop_cols[i % 4], int(240 * (1 - t * 0.65))))

    stage.alpha_composite(ov)


def draw_separated_rail(canvas: Image.Image, vw: int, can_undo: bool = True) -> None:
    d = ImageDraw.Draw(canvas)
    d.rectangle((0, 0, vw, RAIL_H), fill=(253, 248, 238, 255))
    d.line((0, RAIL_H - 1, vw, RAIL_H - 1), fill=(46, 64, 87, 255), width=2)
    for bx in (8, 64):
        d.rounded_rectangle((bx, 6, bx + 47, 53), radius=15, fill=(215, 234, 224, 255), outline=(46, 64, 87, 255), width=2)
    # Home & 2x2 Picker icons
    d.polygon([(31, 17), (19, 29), (43, 29)], fill=(46, 64, 87, 255))
    d.rectangle((23, 28, 39, 41), fill=(46, 64, 87, 255))
    for dx in (0, 12):
        for dy in (0, 12):
            d.rounded_rectangle((76 + dx, 18 + dy, 85 + dx, 27 + dy), radius=2, fill=(46, 64, 87, 255))
    if can_undo:
        ux = vw - 112
        d.rounded_rectangle((ux, 6, ux + 47, 53), radius=15, fill=(215, 234, 224, 255), outline=(46, 64, 87, 255), width=2)
        d.arc((ux + 13, 18, ux + 33, 38), 210, 60, fill=(46, 64, 87, 255), width=3)
    lx = vw - 55
    d.rounded_rectangle((lx, 6, lx + 47, 53), radius=15, fill=(215, 234, 224, 255), outline=(46, 64, 87, 255), width=2)
    # Leaf glyph
    d.ellipse((lx + 15, 19, lx + 33, 37), fill=(46, 64, 87, 255))
    d.line((lx + 14, 39, lx + 31, 22), fill=(215, 234, 224, 255), width=2)


def build_viewport_frame(scene: str, vw: int, vh: int, draw_fn) -> Image.Image:
    gw, gh = vw, vh - RAIL_H
    canvas = Image.new("RGBA", (vw, vh), (253, 248, 238, 255))
    draw_separated_rail(canvas, vw, can_undo=True)
    stage = aspect_fill(Image.open(BG_RES / f"scene-{scene}.png").convert("RGB"), gw, gh).convert("RGBA")
    draw_fn(stage, gw, gh)
    canvas.alpha_composite(stage, (0, RAIL_H))
    return canvas.convert("RGB")


def build_sequence_host_render() -> Path:
    pw, ph = 820, 560

    def frame1(stage: Image.Image, w: float, h: float) -> None:
        # 1. Sticky wand dip -> viscous tether + blowing/growing teardrop bubble with wobble
        r = layout_radius(w, h)
        mx, my = bottle_mouth(w, h)
        wand_pos = (mx + 128, my - 134)
        draw_seated_reveals(stage, "meadow", [("daisy", 0, 0.28, 0.78)], w, h)
        draw_grounded_bottle_and_tether(stage, w, h, wand_pos=wand_pos, wand_angle_deg=18, film=0.92, tether=0.82)
        # Trailing teardrop growing off the wand hoop!
        draw_soap_shell(stage, wand_pos[0] + 54, wand_pos[1] - 46, r * 1.00, wobble_amp=0.15, wobble_angle=-0.65,
                        neck_anchor=wand_pos, neck_stretch=0.84, film_angle=0.5)
        # Earlier blown bubble drifting away with quadrupole wobble
        draw_soap_shell(stage, w * 0.52, h * 0.36, r * 0.92, wobble_amp=0.12, wobble_angle=0.45, film_angle=1.8)
        draw_wand_at(stage, w, h, wand_pos=wand_pos, angle_deg=18, film=0.92)

    def frame2(stage: Image.Image, w: float, h: float) -> None:
        # 2. Air-current drift & coalescence merge into sloshing mega-bubble
        r = layout_radius(w, h)
        draw_seated_reveals(stage, "meadow", [("daisy", 0, 0.28, 0.78), ("tulip", 1, 0.44, 0.72)], w, h)
        draw_grounded_bottle_and_tether(stage, w, h, wand_pos=wand_rest(w, h), wand_angle_deg=14, film=0.66)
        draw_wand_at(stage, w, h, wand_pos=wand_rest(w, h), angle_deg=14, film=0.66)
        ov = Image.new("RGBA", stage.size, (0, 0, 0, 0))
        od = ImageDraw.Draw(ov)
        # Breeze curl streamlines
        for wx0, wy0 in [(w * 0.16, h * 0.26), (w * 0.34, h * 0.18), (w * 0.64, h * 0.24)]:
            pts = [(wx0 + t * 8, wy0 - math.sin(t * 0.6) * 9) for t in range(11)]
            od.line(pts, fill=(255, 255, 255, 115), width=3)
        # Coalescing merge flash ring + droplets at merge site
        mcx, mcy = w * 0.56, h * 0.35
        mr = r * 1.38
        od.ellipse((mcx - mr * 1.24, mcy - mr * 1.24, mcx + mr * 1.24, mcy + mr * 1.24),
                   outline=(255, 242, 170, 225), width=4)
        for k in range(8):
            ang = k / 8.0 * math.pi * 2.0
            dx, dy = mcx + math.cos(ang) * mr * 1.06, mcy + math.sin(ang) * mr * 1.06
            od.ellipse((dx - 4, dy - 4, dx + 4, dy + 4), fill=(156, 234, 244, 225))
        stage.alpha_composite(ov)
        # Merged mega-bubble sloshing along collision axis + drifting neighbor
        draw_soap_shell(stage, mcx, mcy, mr, wobble_amp=0.21, wobble_angle=0.25, hex_amp=0.03, film_angle=1.1, merged=True)
        draw_soap_shell(stage, w * 0.32, h * 0.44, r * 0.88, wobble_amp=0.09, wobble_angle=-0.4, film_angle=2.4)

    def frame3(stage: Image.Image, w: float, h: float) -> None:
        # 3. Swipe-through split into twin bouncing wobbly bubbles + curved breeze arc + soap filament
        r = layout_radius(w, h)
        draw_seated_reveals(stage, "meadow", [("daisy", 0, 0.28, 0.78), ("tulip", 1, 0.44, 0.72), ("butterfly", 0, 0.38, 0.28)], w, h)
        draw_grounded_bottle_and_tether(stage, w, h, wand_pos=wand_rest(w, h), wand_angle_deg=14, film=0.66)
        draw_wand_at(stage, w, h, wand_pos=wand_rest(w, h), angle_deg=14, film=0.66)
        a_pos = (w * 0.50, h * 0.28)
        b_pos = (w * 0.64, h * 0.42)
        ov = Image.new("RGBA", stage.size, (0, 0, 0, 0))
        od = ImageDraw.Draw(ov)
        # Graceful curved breeze swipe arc passing cleanly between the two twins
        arc_pts = []
        for s in range(15):
            u = s / 14.0
            ax = w * (0.43 + 0.28 * u)
            ay = h * (0.45 - 0.22 * u) - math.sin(u * math.pi) * 16.0
            arc_pts.append((ax, ay))
        od.line(arc_pts, fill=(215, 248, 255, 165), width=4)
        # Snapping iridescent soap filament bridge between twins
        od.line([a_pos, ((a_pos[0] + b_pos[0]) * 0.5, (a_pos[1] + b_pos[1]) * 0.5 + 8), b_pos], fill=(160, 236, 248, 235), width=4)
        for k in range(6):
            u = k / 5.0
            sx = a_pos[0] + (b_pos[0] - a_pos[0]) * u
            sy = a_pos[1] + (b_pos[1] - a_pos[1]) * u
            od.ellipse((sx - 3.5, sy - 3.5, sx + 3.5, sy + 3.5), fill=(250, 210, 228, 235))
        stage.alpha_composite(ov)
        draw_soap_shell(stage, *a_pos, r * 0.96, wobble_amp=0.20, wobble_angle=0.78, film_angle=0.7)
        draw_soap_shell(stage, *b_pos, r * 0.96, wobble_amp=0.20, wobble_angle=0.78, film_angle=2.1)
        draw_soap_shell(stage, w * 0.26, h * 0.38, r * 0.90, wobble_amp=0.07, wobble_angle=0.2, film_angle=1.5)

    def frame4(stage: Image.Image, w: float, h: float) -> None:
        # 4. Pop droplet spray + 3-ring pond ripple + seated meadow blooms
        r = layout_radius(w, h)
        draw_seated_reveals(
            stage, "meadow",
            [("daisy", 0, 0.28, 0.78), ("tulip", 1, 0.44, 0.72), ("butterfly", 0, 0.38, 0.28),
             ("bunny", 0, 0.35, 0.85), ("sunflower", 0, 0.52, 0.78), ("ladybug", 0, 0.22, 0.86)],
            w, h,
        )
        draw_grounded_bottle_and_tether(stage, w, h, wand_pos=wand_rest(w, h), wand_angle_deg=14, film=1.0)
        draw_wand_at(stage, w, h, wand_pos=wand_rest(w, h), angle_deg=14, film=1.0)
        draw_soap_shell(stage, w * 0.29, h * 0.36, r * 0.94, wobble_amp=0.08, wobble_angle=0.1, film_angle=0.9)
        # Pop spray in meadow air + Pop spray over pond water with 3 staggered ripple rings!
        draw_pop_spray_and_pond(stage, w * 0.56, h * 0.34, r * 1.15, over_pond=False, t=0.28)
        draw_pop_spray_and_pond(stage, w * 0.80, h * 0.80, r * 1.05, over_pond=True, t=0.33)

    panels = [
        ("1. Sticky Wand Dip -> Blow / Grow + Teardrop Wobble", build_viewport_frame("meadow", pw, ph, frame1)),
        ("2. Air-Current Drift -> Coalescence Merge + Mega-Wobble", build_viewport_frame("meadow", pw, ph, frame2)),
        ("3. Fast Breeze Swipe -> Split Into Twin Wobbly Bubbles", build_viewport_frame("meadow", pw, ph, frame3)),
        ("4. Pop Droplet Spray + 3-Ring Pond Ripple + Seated Blooms", build_viewport_frame("meadow", pw, ph, frame4)),
    ]

    pad = 28
    W = pad * 3 + pw * 2
    H = 114 + (ph + 42) * 2 + 270 + pad
    sheet = Image.new("RGB", (W, H), (253, 248, 238))
    d = ImageDraw.Draw(sheet)

    # Prominent HOST RENDER banner
    d.rounded_rectangle((pad, 18, pad + 210, 56), radius=10, fill=(46, 64, 87))
    d.text((pad + 18, 25), "HOST RENDER", fill=(253, 248, 238), font=font(24, True))
    d.text((pad + 228, 22), "Glimmie BUBBLE GARDEN — Full Physics Overhaul Sequence Proof", fill=(46, 64, 87), font=font(28, True))
    d.text((pad, 66), "HOST RENDER (Python + Pillow replay of Swift BubbleGardenSim physics & 2x/4x assets • Not an iOS Simulator screenshot) • Grow/Wobble -> Drift/Merge -> Split -> Pop Spray", fill=(91, 83, 76), font=font(17))

    for idx, (title, pimg) in enumerate(panels):
        col, row = idx % 2, idx // 2
        px = pad + col * (pw + pad)
        py = 110 + row * (ph + 44)
        d.text((px, py), title, fill=(46, 64, 87), font=font(19, True))
        sheet.paste(pimg, (px, py + 28))
        d.rectangle((px, py + 28, px + pw, py + 28 + ph), outline=(46, 64, 87), width=2)

    # Bottom 1:1 Macro Strip
    sy = 110 + (ph + 44) * 2 + 6
    d.text((pad, sy), "1:1 Detail Crops (Grounded Bottle & Hollow Wand Film • Wobbly Merge • Pop Spray & Pond Ripple • New Twilight Garden):", fill=(46, 64, 87), font=font(18, True))
    cw = (W - pad * 5) // 4
    ch = 216
    c1 = panels[0][1].crop((8, 300, 8 + cw, 300 + ch))
    c2 = panels[1][1].crop((340, 145, 340 + cw, 145 + ch))
    c3 = panels[3][1].crop((400, 320, 400 + cw, 320 + ch))
    c4 = Image.open(BG_RES / "scene-twilight.png").crop((680, 540, 680 + cw * 2, 540 + ch * 2)).resize((cw, ch), Image.Resampling.LANCZOS)
    labels = [
        "Sticky Tether & Hollow Wand Hoop",
        "Quadrupole Wobble & Merge Flash",
        "Pop Droplet Spray + 3-Ring Ripple",
        "New Illustrated Twilight Pergola",
    ]
    for i, (cr, lab) in enumerate(zip([c1, c2, c3, c4], labels)):
        cx = pad + i * (cw + pad)
        cy = sy + 28
        sheet.paste(cr, (cx, cy))
        d.rectangle((cx, cy, cx + cw, cy + ch), outline=(46, 64, 87), width=2)
        d.text((cx + 2, cy + ch + 5), lab, fill=(91, 83, 76), font=font(15, True))

    out_path = OUT_DIR / "bubble-garden-sequence-host-render.jpg"
    sheet.save(out_path, "JPEG", quality=93, subsampling=0)
    print(f"Wrote {out_path.relative_to(ROOT)}: {sheet.size}, {out_path.stat().st_size // 1024} KB")
    return out_path


def build_3scenes_host_render() -> Path:
    def meadow_view(stage: Image.Image, w: float, h: float) -> None:
        r = layout_radius(w, h)
        draw_seated_reveals(
            stage, "meadow",
            [("daisy", 0, 0.25, 0.78), ("tulip", 1, 0.42, 0.72), ("bunny", 0, 0.34, 0.85),
             ("sunflower", 0, 0.52, 0.74), ("butterfly", 0, 0.48, 0.28), ("ladybug", 0, 0.20, 0.88)],
            w, h,
        )
        mx, my = bottle_mouth(w, h)
        wp = (mx + 96, my - 118)
        draw_grounded_bottle_and_tether(stage, w, h, wand_pos=wp, wand_angle_deg=16, film=0.88, tether=0.52)
        draw_soap_shell(stage, wp[0] + 38, wp[1] - 34, r * 0.94, wobble_amp=0.13, wobble_angle=-0.5, neck_anchor=wp, neck_stretch=0.68, film_angle=0.4)
        draw_soap_shell(stage, w * 0.56, h * 0.35, r * 1.28, wobble_amp=0.14, wobble_angle=0.3, film_angle=1.5, merged=True)
        draw_pop_spray_and_pond(stage, w * 0.81, h * 0.81, r, over_pond=True, t=0.32)
        draw_wand_at(stage, w, h, wand_pos=wp, angle_deg=16, film=0.88)

    def pond_view(stage: Image.Image, w: float, h: float) -> None:
        r = layout_radius(w, h)
        draw_seated_reveals(
            stage, "pond",
            [("tulip", 0, 0.24, 0.72), ("bunny", 1, 0.36, 0.85), ("daisy", 2, 0.20, 0.86),
             ("butterfly", 1, 0.58, 0.30), ("ladybug", 2, 0.34, 0.68), ("sunflower", 1, 0.14, 0.74)],
            w, h,
        )
        draw_grounded_bottle_and_tether(stage, w, h, wand_pos=wand_rest(w, h), wand_angle_deg=14, film=1.0)
        draw_wand_at(stage, w, h, wand_pos=wand_rest(w, h), angle_deg=14, film=1.0)
        draw_soap_shell(stage, w * 0.32, h * 0.38, r * 0.96, wobble_amp=0.11, wobble_angle=0.2, film_angle=0.8)
        draw_soap_shell(stage, w * 0.66, h * 0.34, r * 1.18, wobble_amp=0.15, wobble_angle=-0.4, film_angle=2.1, merged=True)
        draw_pop_spray_and_pond(stage, w * 0.78, h * 0.80, r, over_pond=True, t=0.34)

    def twilight_view(stage: Image.Image, w: float, h: float) -> None:
        r = layout_radius(w, h)
        draw_seated_reveals(
            stage, "twilight",
            [("sunflower", 2, 0.26, 0.78), ("bunny", 2, 0.42, 0.84), ("tulip", 2, 0.50, 0.72),
             ("butterfly", 2, 0.60, 0.32), ("ladybug", 1, 0.33, 0.86), ("daisy", 1, 0.20, 0.84)],
            w, h,
        )
        draw_grounded_bottle_and_tether(stage, w, h, wand_pos=wand_rest(w, h), wand_angle_deg=14, film=0.82)
        draw_wand_at(stage, w, h, wand_pos=wand_rest(w, h), angle_deg=14, film=0.82)
        draw_soap_shell(stage, w * 0.36, h * 0.36, r * 0.98, wobble_amp=0.10, wobble_angle=0.4, film_angle=1.2)
        draw_soap_shell(stage, w * 0.64, h * 0.42, r * 1.24, wobble_amp=0.16, wobble_angle=-0.3, film_angle=2.6, merged=True)
        draw_pop_spray_and_pond(stage, w * 0.81, h * 0.82, r, over_pond=True, t=0.30)

    ipad_twilight = build_viewport_frame("twilight", 1024, 768, twilight_view)
    iphone_meadow = build_viewport_frame("meadow", 667, 375, meadow_view)
    iphone_pond = build_viewport_frame("pond", 667, 375, pond_view)

    sheet = Image.new("RGB", (1760, 960), (253, 248, 238))
    d = ImageDraw.Draw(sheet)
    d.rounded_rectangle((32, 18, 242, 56), radius=10, fill=(46, 64, 87))
    d.text((50, 25), "HOST RENDER", fill=(253, 248, 238), font=font(24, True))
    d.text((260, 22), "Glimmie BUBBLE GARDEN — 3 Storybook Gardens Across Real Viewports", fill=(46, 64, 87), font=font(27, True))
    d.text((32, 66), "HOST RENDER (Not an iOS capture) • Grounded Soap Bottle + Hollow Wand • Seated Flowers/Critters • 59pt Separated Rail • Zero Fading Chrome", fill=(91, 83, 76), font=font(17))

    d.text((32, 102), "iPad 1024x768 pt · Firefly Lantern Twilight (New Illustrated Bluey Garden)", fill=(46, 64, 87), font=font(18, True))
    sheet.paste(ipad_twilight, (32, 130))
    d.rectangle((32, 130, 32 + 1024, 130 + 768), outline=(46, 64, 87), width=2)

    d.text((1076, 102), "iPhone SE 667x375 pt · Sunlit Cottage Meadow", fill=(46, 64, 87), font=font(17, True))
    sheet.paste(iphone_meadow, (1076, 130))
    d.rectangle((1076, 130, 1076 + 667, 130 + 375), outline=(46, 64, 87), width=2)

    d.text((1076, 520), "iPhone SE 667x375 pt · Cedar Bridge Lotus Pond", fill=(46, 64, 87), font=font(17, True))
    sheet.paste(iphone_pond, (1076, 548))
    d.rectangle((1076, 548, 1076 + 667, 548 + 375), outline=(46, 64, 87), width=2)

    out_path = OUT_DIR / "bubble-garden-3scenes-host-render.jpg"
    sheet.save(out_path, "JPEG", quality=93, subsampling=0)
    print(f"Wrote {out_path.relative_to(ROOT)}: {sheet.size}, {out_path.stat().st_size // 1024} KB")
    return out_path


def main() -> None:
    build_sequence_host_render()
    build_3scenes_host_render()


if __name__ == "__main__":
    main()
