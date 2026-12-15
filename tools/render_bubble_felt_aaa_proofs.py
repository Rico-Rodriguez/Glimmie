#!/usr/bin/env python3
"""Render fresh, real-viewport host sample proofs for Lane 4 Bubble Garden + Felt Board.

Replays exact Swift layout geometry (`BubbleGardenLayout`, `FeltBoardLayout`) and VFX recipes
(`burst` pond ripples + iridescent soap snap, `napMark` combed wool + `woolPressPuff` matte settle)
against the actual shipped 2x Retina boards/scenes and 4x Retina cutouts.
Note: Host-rendered from production PNGs + Swift layout/VFX formulas (not an iOS Simulator capture).
"""
from __future__ import annotations

import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[1]
BG_RES = ROOT / "App/Resources/Games/BubbleGarden"
FB_RES = ROOT / "App/Resources/Games/FeltBoard"
OUT = ROOT / "docs/art/proof/native-aaa-bubble-felt-crisp"
OUT.mkdir(parents=True, exist_ok=True)


def font(size: int, bold: bool = False) -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    candidates = [
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf" if bold else "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
        "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf" if bold else "/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf",
    ]
    for c in candidates:
        if Path(c).exists():
            return ImageFont.truetype(c, size)
    return ImageFont.load_default()


def aspect_fill(img: Image.Image, w: int, h: int) -> Image.Image:
    iw, ih = img.size
    scale = max(w / iw, h / ih)
    nw, nh = int(round(iw * scale)), int(round(ih * scale))
    resized = img.resize((nw, nh), Image.Resampling.LANCZOS)
    x0 = (nw - w) // 2
    y0 = (nh - h) // 2
    return resized.crop((x0, y0, x0 + w, y0 + h))


def draw_soap_bubble(canvas: Image.Image, cx: float, cy: float, r: float) -> None:
    """Render BubbleGlass iridescent pearlescent soap bubble onto RGBA canvas."""
    s = int(math.ceil(r * 2.4))
    ov = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    c = s / 2.0
    # Translucent radial body
    d.ellipse((c - r, c - r, c + r, c + r), fill=(214, 244, 250, 74))
    d.ellipse((c - r * 0.86, c - r * 0.82, c + r * 0.94, c + r * 0.94), fill=(250, 212, 232, 62))
    d.ellipse((c - r * 0.72, c - r * 0.72, c + r * 0.48, c + r * 0.48), fill=(255, 255, 255, 58))
    # Iridescent segmented rim
    rim_colors = [
        (111, 212, 230, 235),
        (249, 184, 210, 228),
        (252, 229, 143, 225),
        (168, 200, 245, 232),
        (140, 234, 208, 228),
    ]
    lw = max(2, int(round(r * 0.08)))
    for i in range(60):
        a0 = i * 6
        a1 = a0 + 8
        col = rim_colors[(i // 12) % len(rim_colors)]
        d.arc((c - r, c - r, c + r, c + r), a0, a1, fill=col, width=lw)
    d.ellipse((c - r + 4, c - r + 4, c + r - 4, c + r - 4), outline=(255, 255, 255, 210), width=max(1, lw // 2))
    # Dual curved specular highlights & warm caustic bounce
    d.arc((c - r * 0.76, c - r * 0.76, c + r * 0.42, c + r * 0.42), 198, 254, fill=(255, 255, 255, 245), width=max(3, int(r * 0.14)))
    dot_r = max(2, r * 0.09)
    d.ellipse((c - r * 0.56 - dot_r, c - r * 0.14 - dot_r, c - r * 0.56 + dot_r, c - r * 0.14 + dot_r), fill=(255, 255, 255, 235))
    cb_r = max(3, r * 0.14)
    d.ellipse((c + r * 0.36 - cb_r, c + r * 0.38 - cb_r * 0.7, c + r * 0.36 + cb_r, c + r * 0.38 + cb_r * 0.7), fill=(255, 243, 184, 215))
    canvas.alpha_composite(ov, (int(round(cx - c)), int(round(cy - c))))


def draw_midpop_vfx(canvas: Image.Image, cx: float, cy: float, base_r: float, t: float = 0.34, pond: bool = False, accent=(250, 210, 102)) -> None:
    """Replay BubbleGardenRoom.burst VFX at normalized time t (0..1)."""
    ov = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    ease = 1 - (1 - t) ** 2.4
    elapsed = t * 0.62

    if pond:
        # 3 staggered concentric expanding water ripples
        for ring_idx, col in enumerate([(238, 252, 255), (184, 240, 250), (140, 220, 232)]):
            rt = min(1.0, max(0.0, (elapsed - ring_idx * 0.10) / 0.50))
            if rt <= 0 or rt >= 1:
                continue
            rease = 1 - (1 - rt) ** 2.2
            rx = base_r * (0.45 + 1.65 * rease)
            ry = rx * 0.34
            ry_center = cy + base_r * 0.34
            alpha = int(240 * (1 - rt * 0.72))
            lw = max(2, int(round((3.8 - ring_idx * 0.6) * (1 - rt * 0.45))))
            d.ellipse((cx - rx, ry_center - ry, cx + rx, ry_center + ry), outline=(*col, alpha), width=lw)
        # 6 water crown splash droplets
        st = min(1.0, t / 0.72)
        for i in range(6):
            side = (i / 5.0 - 0.5) * 2.0
            dx = side * base_r * (0.42 + 0.72 * st)
            dy = -math.sin(st * math.pi) * base_r * (0.58 + (0.25 if i % 2 == 0 else 0.08))
            dr = max(2.5, 5.8 * (1 - st * 0.65))
            px, py = cx + dx, cy + base_r * 0.22 + dy
            d.ellipse((px - dr, py - dr, px + dr, py + dr), fill=(230, 250, 255, int(235 * (1 - st * 0.5))))

    # Iridescent soap-film snap rings
    st_ring = min(1.0, t / 0.76)
    outer_r = base_r * (0.88 + 1.18 * ease)
    inner_r = base_r * (0.62 + 0.85 * ease)
    d.ellipse((cx - outer_r, cy - outer_r, cx + outer_r, cy + outer_r),
              outline=(156, 232, 244, int(235 * (1 - st_ring * 0.55))), width=max(2, int(round(4.4 * (1 - st_ring * 0.4)))))
    d.ellipse((cx - inner_r, cy - inner_r, cx + inner_r, cy + inner_r),
              outline=(250, 208, 226, int(218 * (1 - st_ring * 0.55))), width=max(2, int(round(3.0 * (1 - st_ring * 0.4)))))

    # 12 shimmering soap mist droplets + 4 sparkle stars
    for i in range(12):
        ang = i / 12.0 * math.pi * 2 + 0.22
        spd = 1.38 if i % 2 == 0 else 1.02
        dist = base_r * (0.68 + spd * ease)
        px = cx + math.cos(ang) * dist
        py = cy + math.sin(ang) * dist + 14.0 * t * t
        dr = max(2.2, (6.5 if i % 3 == 0 else 4.4) * (1 - t * 0.65))
        col = accent if i % 3 == 0 else ((184, 242, 250) if i % 3 == 1 else (252, 246, 232))
        d.ellipse((px - dr, py - dr, px + dr, py + dr), fill=(*col, int(242 * (1 - t * 0.5))))
    for s_idx in range(4):
        ang = s_idx * math.pi * 0.5 + math.pi * 0.25
        dist = base_r * (0.55 + 1.12 * ease)
        sx = cx + math.cos(ang) * dist
        sy = cy + math.sin(ang) * dist
        sr = max(4.0, 9.5 * (1 - t * 0.5))
        pts = [
            (sx, sy - sr), (sx + sr * 0.28, sy - sr * 0.28),
            (sx + sr, sy), (sx + sr * 0.28, sy + sr * 0.28),
            (sx, sy + sr), (sx - sr * 0.28, sy + sr * 0.28),
            (sx - sr, sy), (sx - sr * 0.28, sy - sr * 0.28),
        ]
        d.polygon(pts, fill=(255, 242, 170, int(242 * (1 - t * 0.5))))

    canvas.alpha_composite(ov)


def draw_nap_mark_masked(piece_img: Image.Image, uv: tuple[float, float], angle_rad: float, strength: float = 1.0) -> Image.Image:
    """Replay FeltBoardRoom.napMark masked strictly inside the cutout's alpha silhouette."""
    w, h = piece_img.size
    mark = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(mark)
    cx, cy = uv[0] * w, uv[1] * h
    unit = min(w, h)
    rad = unit * 0.31
    hh = rad * 0.52

    # Draw unrotated in local patch, then rotate
    ps = int(unit * 0.9)
    patch = Image.new("RGBA", (ps, ps), (0, 0, 0, 0))
    pd = ImageDraw.Draw(patch)
    pc = ps / 2.0
    pd.ellipse((pc - rad, pc - hh, pc + rad, pc + hh), fill=(82, 59, 52, int(78 * strength)))
    pd.ellipse((pc - rad * 0.76, pc - hh * 0.68, pc + rad * 0.76, pc + hh * 0.68), fill=(250, 241, 223, int(48 * strength)))
    lw = max(2, int(round(unit * 0.017)))
    for row in range(-4, 5):
        y = pc + row * hh * 0.20
        length = rad * (1.44 if row % 2 == 0 else 1.20)
        x0, x1 = pc - length / 2, pc + length / 2
        step = unit * 0.068
        dash = unit * 0.042
        x = x0 + (abs(row) % 3) * unit * 0.015
        while x < x1:
            xe = min(x1, x + dash)
            pd.line((x, y + unit * 0.018, xe, y + unit * 0.014), fill=(82, 59, 52, int(125 * strength)), width=lw)
            pd.line((x, y, xe, y - unit * 0.004), fill=(250, 242, 225, int(225 * strength)), width=lw)
            x += step

    rot = patch.rotate(-math.degrees(angle_rad), resample=Image.Resampling.BICUBIC, expand=False)
    mark.alpha_composite(rot, (int(round(cx - pc)), int(round(cy - pc))))
    # Mask strictly by piece alpha
    out = piece_img.copy()
    alpha = piece_img.getchannel("A")
    m_alpha = mark.getchannel("A")
    # Multiply alpha cleanly
    mp = m_alpha.load()
    ap = alpha.load()
    for yy in range(h):
        for xx in range(w):
            mp[xx, yy] = (mp[xx, yy] * ap[xx, yy]) // 255
    mark.putalpha(m_alpha)
    out.alpha_composite(mark)
    return out


def draw_wool_press_puff(canvas: Image.Image, cx: float, cy: float, side: float, t: float = 0.28) -> None:
    """Replay FeltBoardRoom.woolPressPuff matte fabric-compression ring + wool lint motes."""
    ov = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    ease = 1 - (1 - t) ** 2.2
    ring_r = side * (0.44 + 0.16 * ease)
    # Dashed matte stitched compression halo
    segs = 22
    for i in range(segs):
        a0 = i * (360 / segs)
        a1 = a0 + (180 / segs)
        d.arc((cx - ring_r, cy - ring_r, cx + ring_r, cy + ring_r), a0, a1,
              fill=(250, 240, 220, int(215 * (1 - t))), width=max(2, int(round(3.0 * (1 - t * 0.4)))))
    # 8 tiny matte cream/oatmeal wool fiber motes
    for i in range(8):
        ang = i / 8.0 * math.pi * 2 + 0.35
        dist = side * (0.44 + 0.24 * ease)
        x = cx + math.cos(ang) * dist
        y = cy + math.sin(ang) * dist + 4 * t
        ln = 6.5 * (1 - t * 0.5)
        col = (250, 240, 220) if i % 2 == 0 else (223, 196, 168)
        d.line((x - math.cos(ang + 0.6) * ln, y - math.sin(ang + 0.6) * ln,
                x + math.cos(ang + 0.6) * ln, y + math.sin(ang + 0.6) * ln),
               fill=(*col, int(230 * (1 - t * 0.4))), width=3)
    canvas.alpha_composite(ov)


def render_bg_viewport(scene_id: str, vw: int, vh: int, reveals: list[tuple[str, int, float, float]],
                       bubbles: list[tuple[float, float]], pops: list[tuple[float, float, bool, float]]) -> Image.Image:
    """Render full Bubble Garden viewport: 59pt separated rail + full-bleed garden stage."""
    rail_h = 59
    gw, gh = vw, vh - rail_h
    canvas = Image.new("RGBA", (vw, vh), (250, 244, 232, 255))
    d = ImageDraw.Draw(canvas)

    # Separated top rail (cream + ink bottom divider + Home/Picker left, Undo/Refill/Wand right)
    d.rectangle((0, 0, vw, rail_h), fill=(250, 244, 232, 255))
    d.line((0, rail_h - 1, vw, rail_h - 1), fill=(72, 56, 52, 255), width=2)
    for bx in (8, 64):
        d.rounded_rectangle((bx, 6, bx + 47, 53), radius=14, fill=(215, 234, 224, 255), outline=(72, 56, 52, 255), width=2)
    # Home glyph & 2x2 picker glyph
    d.polygon([(31, 18), (19, 30), (43, 30)], fill=(72, 56, 52, 255))
    d.rectangle((23, 29, 39, 42), fill=(72, 56, 52, 255))
    for dx in (0, 12):
        for dy in (0, 12):
            d.rounded_rectangle((76 + dx, 18 + dy, 85 + dx, 27 + dy), radius=2, fill=(72, 56, 52, 255))
    # Right side: Undo + Wand circle with actual wand-icon.png
    ux = vw - 112
    d.rounded_rectangle((ux, 6, ux + 47, 53), radius=14, fill=(215, 234, 224, 255), outline=(72, 56, 52, 255), width=2)
    d.arc((ux + 14, 18, ux + 34, 38), 210, 60, fill=(72, 56, 52, 255), width=3)
    wx = vw - 55
    d.ellipse((wx, 6, wx + 47, 53), fill=(224, 240, 230, 255), outline=(72, 56, 52, 255), width=3)
    wand = Image.open(BG_RES / "wand-icon.png").convert("RGBA").resize((40, 40), Image.Resampling.LANCZOS)
    canvas.alpha_composite(wand, (wx + 4, 10))

    # Full-viewport garden backdrop
    stage = aspect_fill(Image.open(BG_RES / f"scene-{scene_id}.png").convert("RGB"), gw, gh).convert("RGBA")
    sd = ImageDraw.Draw(stage)
    r = min(54.0, max(25.0, min(gw, gh) * 0.083))
    side = int(round(r * 2.32))

    # Big hero reveals with ground shadow
    for kind, var, ux_f, uy_f in reveals:
        cx, cy = ux_f * gw, uy_f * gh
        rx0 = max(4, min(gw - side - 4, int(round(cx - side / 2))))
        ry0 = max(4, min(gh - side - 4, int(round(cy - side * 0.80))))
        sh_ov = Image.new("RGBA", stage.size, (0, 0, 0, 0))
        ImageDraw.Draw(sh_ov).ellipse((rx0 + side * 0.20, ry0 + side * 0.87, rx0 + side * 0.80, ry0 + side * 1.02),
                                      fill=(63, 92, 68, 66))
        stage.alpha_composite(sh_ov)
        rev = Image.open(BG_RES / f"reveal-{kind}-v{var}.png").convert("RGBA").resize((side, side), Image.Resampling.LANCZOS)
        stage.alpha_composite(rev, (rx0, ry0))

    # Live buoyant iridescent soap bubbles
    for bx_f, by_f in bubbles:
        draw_soap_bubble(stage, bx_f * gw, by_f * gh, r * 1.12)

    # Active mid-pop & pond-ripple bursts
    for px_f, py_f, is_pond, t_pop in pops:
        draw_midpop_vfx(stage, px_f * gw, py_f * gh, r, t=t_pop, pond=is_pond)

    canvas.alpha_composite(stage, (0, rail_h))
    return canvas.convert("RGB")


def render_fb_viewport(scene_id: str, piece_keys: list[str], vw: int, vh: int,
                       placed: list[tuple[int, float, float, bool, float]],
                       selected: int = 0, press_puff_idx: int | None = None) -> Image.Image:
    """Render full Felt Board viewport: 59pt separated rail + wool board + reusable oatmeal swatch tray."""
    rail_h = 59
    sh = vh - rail_h
    tray_w = int(round(max(82, min(176, vw * 0.185))))
    bw = vw - tray_w
    piece_side = int(round(min(148, max(58, sh * 0.245))))

    canvas = Image.new("RGBA", (vw, vh), (250, 244, 232, 255))
    d = ImageDraw.Draw(canvas)

    # Separated top rail
    d.rectangle((0, 0, vw, rail_h), fill=(250, 244, 232, 255))
    d.line((0, rail_h - 1, vw, rail_h - 1), fill=(72, 56, 52, 255), width=2)
    for bx in (8, 64):
        d.rounded_rectangle((bx, 6, bx + 47, 53), radius=14, fill=(240, 213, 189, 255), outline=(72, 56, 52, 255), width=2)
    d.polygon([(31, 18), (19, 30), (43, 30)], fill=(72, 56, 52, 255))
    d.rectangle((23, 29, 39, 42), fill=(72, 56, 52, 255))
    for dx in (0, 12):
        for dy in (0, 12):
            d.rounded_rectangle((76 + dx, 18 + dy, 85 + dx, 27 + dy), radius=2, fill=(72, 56, 52, 255))
    ux = vw - 55
    d.rounded_rectangle((ux, 6, ux + 47, 53), radius=14, fill=(240, 213, 189, 255), outline=(72, 56, 52, 255), width=2)
    d.arc((ux + 14, 18, ux + 34, 38), 210, 60, fill=(72, 56, 52, 255), width=3)

    # Wool-felt diorama board
    board = aspect_fill(Image.open(FB_RES / f"board-{scene_id}.png").convert("RGB"), bw, sh).convert("RGBA")

    for idx, (mat, ux_f, uy_f, has_nap, nap_ang) in enumerate(placed):
        cx = max(piece_side // 2, min(bw - piece_side // 2, int(round(ux_f * bw))))
        cy = max(piece_side // 2, min(sh - piece_side // 2, int(round(uy_f * sh))))
        key = piece_keys[mat]
        pim = Image.open(FB_RES / f"piece-{key}.png").convert("RGBA").resize((piece_side, piece_side), Image.Resampling.LANCZOS)
        if has_nap:
            pim = draw_nap_mark_masked(pim, (0.58, 0.48), nap_ang, strength=1.0)
        board.alpha_composite(pim, (cx - piece_side // 2, cy - piece_side // 2))
        if press_puff_idx == idx:
            draw_wool_press_puff(board, cx, cy, piece_side, t=0.28)

    # Reusable oatmeal wool swatch tray (ALL 4 swatches always stocked — ZERO empty sticker-peel silhouettes!)
    tray = aspect_fill(Image.open(FB_RES / "tray-felt.png").convert("RGB"), tray_w, sh).convert("RGBA")
    td = ImageDraw.Draw(tray)
    td.line((0, 0, 0, sh), fill=(72, 56, 52, 255), width=2)
    swatch_side = int(round(min(piece_side * 0.90, tray_w - 22)))
    for i in range(4):
        sy = int(round((i * 2 + 1) / 8.0 * sh))
        sx = tray_w // 2
        box = (sx - swatch_side // 2 - 5, sy - swatch_side // 2 - 5, sx + swatch_side // 2 + 5, sy + swatch_side // 2 + 5)
        if i == selected:
            td.rounded_rectangle(box, radius=16, fill=(250, 242, 226, 245), outline=(72, 56, 52, 255), width=3)
        else:
            td.rounded_rectangle(box, radius=16, fill=(231, 206, 182, 225), outline=(250, 242, 225, 205), width=2)
        pim = Image.open(FB_RES / f"piece-{piece_keys[i]}.png").convert("RGBA").resize((swatch_side, swatch_side), Image.Resampling.LANCZOS)
        tray.alpha_composite(pim, (sx - swatch_side // 2, sy - swatch_side // 2))

    canvas.alpha_composite(board, (0, rail_h))
    canvas.alpha_composite(tray, (bw, rail_h))
    return canvas.convert("RGB")


def build_midpop_ripple_proof() -> None:
    """Proof 1: Dedicated Bubble Garden mid-pop & pond-ripple proof (iPad + iPhone + 1:1 crops)."""
    ipad_pond = render_bg_viewport(
        "pond", 1024, 768,
        reveals=[("bunny", 0, 0.25, 0.78), ("daisy", 1, 0.14, 0.68), ("tulip", 0, 0.36, 0.84),
                 ("butterfly", 1, 0.56, 0.38), ("ladybug", 2, 0.45, 0.68), ("sunflower", 0, 0.16, 0.90)],
        bubbles=[(0.30, 0.40), (0.68, 0.32), (0.50, 0.55)],
        pops=[(0.79, 0.80, True, 0.32), (0.36, 0.58, False, 0.26)],
    )
    iphone_meadow = render_bg_viewport(
        "meadow", 667, 375,
        reveals=[("sunflower", 0, 0.24, 0.76), ("bunny", 1, 0.42, 0.82), ("butterfly", 0, 0.55, 0.38)],
        bubbles=[(0.28, 0.42), (0.64, 0.34)],
        pops=[(0.82, 0.82, True, 0.30)],
    )
    ipad_twilight = render_bg_viewport(
        "twilight", 667, 375,
        reveals=[("tulip", 2, 0.22, 0.78), ("bunny", 2, 0.40, 0.82), ("daisy", 0, 0.52, 0.72)],
        bubbles=[(0.32, 0.42), (0.62, 0.44)],
        pops=[(0.80, 0.81, True, 0.35)],
    )

    sheet = Image.new("RGB", (1760, 1180), (250, 245, 235))
    d = ImageDraw.Draw(sheet)
    d.text((34, 22), "Glimmie BUBBLE GARDEN — Mid-Pop & 3-Ring Pond Ripple Proof (Real Viewports)", fill=(64, 48, 44), font=font(30, True))
    d.text((34, 62), "Host replay of BubbleGardenLayout + BubbleGardenRoom.burst VFX + 2x Bluey scenes + 4x big hero reveals (radius*2.32) • Not an iOS capture", fill=(104, 86, 78), font=font(17))

    # Left: iPad 1024x768
    d.text((34, 98), "iPad 1024×768 pt · Cedar Bridge Pond · 3-Ring Pond Ripple + Mid-Pop", fill=(64, 48, 44), font=font(18, True))
    sheet.paste(ipad_pond, (34, 126))
    d.rectangle((34, 126, 34 + 1024, 126 + 768), outline=(72, 56, 52), width=2)

    # Right top: iPhone SE Meadow
    d.text((1082, 98), "iPhone 667×375 pt · Sunlit Cottage Meadow · Pond Ripple", fill=(64, 48, 44), font=font(17, True))
    sheet.paste(iphone_meadow, (1082, 126))
    d.rectangle((1082, 126, 1082 + 667, 126 + 375), outline=(72, 56, 52), width=2)

    # Right bottom: iPhone SE Twilight
    d.text((1082, 518), "iPhone 667×375 pt · Firefly Lantern Twilight · Pond Ripple", fill=(64, 48, 44), font=font(17, True))
    sheet.paste(ipad_twilight, (1082, 546))
    d.rectangle((1082, 546, 1082 + 667, 546 + 375), outline=(72, 56, 52), width=2)

    # Bottom strip: 3 zoomed detail crops (pond ripple burst, soap bubble + hero reveal, wand + 6 heroes)
    d.text((34, 916), "Close-Up Crops (Pond Ripple Burst • Big Hero Reveals • Iridescent Bubble & Separated Wand):", fill=(64, 48, 44), font=font(18, True))
    crop1 = ipad_pond.crop((620, 470, 990, 720)).resize((540, 210), Image.Resampling.LANCZOS)
    crop2 = ipad_pond.crop((110, 440, 480, 690)).resize((540, 210), Image.Resampling.LANCZOS)
    sheet.paste(crop1, (34, 946))
    d.rectangle((34, 946, 574, 1156), outline=(72, 56, 52), width=2)
    sheet.paste(crop2, (598, 946))
    d.rectangle((598, 946, 1138, 1156), outline=(72, 56, 52), width=2)

    # Right bottom crop: 6 big reveal heroes bar
    bar = Image.new("RGBA", (586, 210), (246, 238, 224, 255))
    kinds = ["daisy", "tulip", "sunflower", "butterfly", "ladybug", "bunny"]
    for i, k in enumerate(kinds):
        im = Image.open(BG_RES / f"reveal-{k}-v{i % 3}.png").convert("RGBA").resize((92, 92), Image.Resampling.LANCZOS)
        bar.alpha_composite(im, (14 + i * 94, 58))
    sheet.paste(bar.convert("RGB"), (1162, 946))
    d.rectangle((1162, 946, 1748, 1156), outline=(72, 56, 52), width=2)

    out_path = OUT / "bubble-garden-midpop-ripple-proof.jpg"
    sheet.save(out_path, "JPEG", quality=93, subsampling=0)
    print(f"Wrote {out_path.name} ({sheet.size})")


def build_press_smooth_proof() -> None:
    """Proof 2: Dedicated Felt Board press-and-smooth wool tactile proof (iPad + iPhone + macro crops)."""
    ipad_princess = render_fb_viewport(
        "princess", ["princess", "crown", "carriage", "rose"], 1024, 768,
        placed=[
            (0, 0.24, 0.62, False, 0.0),
            (1, 0.50, 0.42, True, -0.35),    # Active combed wool-nap rub!
            (2, 0.72, 0.74, False, 0.0),     # Fresh press-down wool compression puff!
            (3, 0.82, 0.46, True, 0.42),     # Persistent smoothed nap!
            (0, 0.44, 0.78, False, 0.0),
        ],
        selected=2,
        press_puff_idx=2,
    )
    iphone_bakery = render_fb_viewport(
        "bakery", ["bear", "cupcake", "cake", "whisk"], 667, 375,
        placed=[
            (0, 0.28, 0.68, False, 0.0),
            (1, 0.54, 0.54, True, -0.25),
            (2, 0.80, 0.66, False, 0.0),
            (3, 0.68, 0.34, False, 0.0),
        ],
        selected=1,
        press_puff_idx=2,
    )
    iphone_unicorn = render_fb_viewport(
        "unicorn", ["unicorn", "rainbow", "star", "foal"], 667, 375,
        placed=[
            (0, 0.30, 0.66, True, 0.28),
            (1, 0.52, 0.32, False, 0.0),
            (2, 0.76, 0.34, False, 0.0),
            (3, 0.70, 0.72, False, 0.0),
        ],
        selected=0,
        press_puff_idx=3,
    )

    sheet = Image.new("RGB", (1760, 1180), (250, 245, 235))
    d = ImageDraw.Draw(sheet)
    d.text((34, 22), "Glimmie FELT BOARD — Tactile Press-and-Smooth Wool Craft Proof (ZERO Sticker-Peel Clone)", fill=(64, 48, 44), font=font(29, True))
    d.text((34, 62), "Big 148pt hand-stitched wool cutouts • Active combed wool-nap rub • Soft matte press-down wool puff • Reusable oatmeal swatch tray (no empty peel slots)", fill=(104, 86, 78), font=font(17))

    d.text((34, 98), "iPad 1024×768 pt · Royal Rose Felt Castle · Combed Nap + Matte Wool Press Puff", fill=(64, 48, 44), font=font(18, True))
    sheet.paste(ipad_princess, (34, 126))
    d.rectangle((34, 126, 34 + 1024, 126 + 768), outline=(72, 56, 52), width=2)

    d.text((1082, 98), "iPhone 667×375 pt · Cozy Patisserie Counter · Press & Smooth", fill=(64, 48, 44), font=font(17, True))
    sheet.paste(iphone_bakery, (1082, 126))
    d.rectangle((1082, 126, 1082 + 667, 126 + 375), outline=(72, 56, 52), width=2)

    d.text((1082, 518), "iPhone 667×375 pt · Rainbow Star Meadow · Press & Smooth", fill=(64, 48, 44), font=font(17, True))
    sheet.paste(iphone_unicorn, (1082, 546))
    d.rectangle((1082, 546, 1082 + 667, 546 + 375), outline=(72, 56, 52), width=2)

    # Bottom strip: 1:1 macro wool fiber, blanket stitch, combed nap, and fuzzy edge crops
    d.text((34, 916), "Macro Wool-Felt Tactile Crops (Directional Combed Nap • Matte Wool Press Puff • Fuzzy Heathered Fibers & Reusable Wool Swatches):", fill=(64, 48, 44), font=font(18, True))
    crop_nap = ipad_princess.crop((280, 260, 560, 405)).resize((410, 210), Image.Resampling.LANCZOS)
    crop_puff = ipad_princess.crop((470, 480, 770, 635)).resize((410, 210), Image.Resampling.LANCZOS)
    # 1:1 native 512px cutouts macro
    uni_raw = Image.open(FB_RES / "piece-unicorn.png").convert("RGBA")
    bg_patch = Image.open(FB_RES / "board-unicorn.png").convert("RGB").crop((700, 680, 1212, 1192)).convert("RGBA")
    bg_patch.alpha_composite(draw_nap_mark_masked(uni_raw, (0.58, 0.56), -0.32, strength=1.0), (0, 0))
    crop_macro1 = bg_patch.convert("RGB").crop((30, 125, 440, 335))
    # Un-stretched 1:1 crop spanning board edge + reusable oatmeal wool tray swatch
    tray_crop = ipad_princess.crop((614, 420, 1024, 630))

    for idx, cr in enumerate([crop_nap, crop_puff, crop_macro1, tray_crop]):
        x = 34 + idx * 432
        sheet.paste(cr, (x, 946))
        d.rectangle((x, 946, x + 410, 1156), outline=(72, 56, 52), width=2)

    out_path = OUT / "felt-board-press-smooth-proof.jpg"
    sheet.save(out_path, "JPEG", quality=93, subsampling=0)
    print(f"Wrote {out_path.name} ({sheet.size})")


def build_bg_full_showcase() -> None:
    """Proof 3: All 3 dense full-viewport Bubble Garden boards + 1:1 crops."""
    cards = [
        ("meadow", "1. Sunlit Cottage Meadow",
         [("daisy", 0, 0.16, 0.78), ("tulip", 1, 0.28, 0.66), ("bunny", 0, 0.22, 0.88),
          ("sunflower", 0, 0.42, 0.68), ("butterfly", 0, 0.58, 0.36), ("ladybug", 0, 0.52, 0.80)],
         [(0.36, 0.38), (0.68, 0.34)], [(0.80, 0.82, True, 0.32)]),
        ("pond", "2. Cedar Bridge Lotus Pond",
         [("sunflower", 1, 0.14, 0.72), ("tulip", 0, 0.25, 0.82), ("bunny", 1, 0.34, 0.86),
          ("daisy", 1, 0.44, 0.84), ("ladybug", 1, 0.38, 0.68), ("butterfly", 1, 0.58, 0.38)],
         [(0.28, 0.38), (0.64, 0.32)], [(0.80, 0.82, True, 0.30)]),
        ("twilight", "3. Firefly Lantern Twilight",
         [("sunflower", 2, 0.18, 0.78), ("tulip", 2, 0.32, 0.70), ("bunny", 2, 0.44, 0.82),
          ("daisy", 2, 0.26, 0.88), ("ladybug", 2, 0.56, 0.84), ("butterfly", 2, 0.66, 0.42)],
         [(0.34, 0.44), (0.58, 0.36)], [(0.80, 0.82, True, 0.34)]),
    ]
    cw, ch = 800, 600
    sheet = Image.new("RGB", (2512, 1040), (250, 245, 235))
    d = ImageDraw.Draw(sheet)
    d.text((34, 20), "Glimmie BUBBLE GARDEN — Full Boards AAA Showcase (3 Dense Bluey Gardens • Big 4x Heroes • Pond Ripples)", fill=(64, 48, 44), font=font(30, True))
    d.text((34, 60), "Full-viewport 2048×1536 flat Bluey picture-book gardens • 18 varied hero reveals • Iridescent bubbles + 3-ring pond ripples • Zero near-black • Host proof", fill=(104, 86, 78), font=font(18))

    for i, (sid, title, revs, bubs, pops) in enumerate(cards):
        x = 34 + i * (cw + 22)
        view = render_bg_viewport(sid, cw, ch, revs, bubs, pops)
        sheet.paste(view, (x, 102))
        d.rectangle((x, 102, x + cw, 102 + ch), outline=(72, 56, 52), width=2)
        d.text((x, 712), title, fill=(64, 48, 44), font=font(20, True))

    d.text((34, 756), "1:1 Native 2048×1536 Crispness Crops (Zero Pixelation • Saturated Flat Gouache):", fill=(64, 48, 44), font=font(18, True))
    c_meadow = Image.open(BG_RES / "scene-meadow.png").crop((320, 420, 920, 650))
    c_pond = Image.open(BG_RES / "scene-pond.png").crop((720, 560, 1320, 790))
    c_twi = Image.open(BG_RES / "scene-twilight.png").crop((680, 440, 1280, 670))
    for i, crop in enumerate([c_meadow, c_pond, c_twi]):
        x = 34 + i * 620
        sheet.paste(crop, (x, 788))
        d.rectangle((x, 788, x + 600, 1018), outline=(72, 56, 52), width=2)
    # 6 Reveal kinds bar
    bar = Image.new("RGBA", (580, 230), (246, 238, 224, 255))
    for i, k in enumerate(["daisy", "tulip", "sunflower", "butterfly", "ladybug", "bunny"]):
        im = Image.open(BG_RES / f"reveal-{k}.png").convert("RGBA").resize((90, 90), Image.Resampling.LANCZOS)
        bar.alpha_composite(im, (14 + i * 92, 70))
    sheet.paste(bar.convert("RGB"), (1894, 788))
    d.rectangle((1894, 788, 2474, 1018), outline=(72, 56, 52), width=2)

    out_path = OUT / "bubble-garden-dense-showcase.jpg"
    sheet.save(out_path, "JPEG", quality=93, subsampling=0)
    print(f"Wrote {out_path.name} ({sheet.size})")


def build_fb_full_showcase() -> None:
    """Proof 4: All 6 dense full-viewport Felt Board wool-felt boards + 1:1 weave/stitch crops."""
    specs = [
        ("princess", "1. Royal Rose Felt Castle", ["princess", "crown", "carriage", "rose"],
         [(0, 0.24, 0.66, False, 0), (1, 0.50, 0.42, True, -0.3), (2, 0.74, 0.74, False, 0), (3, 0.84, 0.46, False, 0), (0, 0.46, 0.78, False, 0)], 1, 2),
        ("unicorn", "2. Rainbow Star Felt Meadow", ["unicorn", "rainbow", "star", "foal"],
         [(0, 0.28, 0.68, True, 0.25), (1, 0.50, 0.34, False, 0), (2, 0.76, 0.30, False, 0), (3, 0.72, 0.72, False, 0), (0, 0.46, 0.80, False, 0)], 0, 3),
        ("mermaid", "3. Pearl Coral Felt Lagoon", ["mermaid", "seahorse", "shell", "kelp"],
         [(0, 0.30, 0.56, True, -0.2), (1, 0.54, 0.38, False, 0), (2, 0.72, 0.76, False, 0), (3, 0.84, 0.56, False, 0), (0, 0.48, 0.72, False, 0)], 0, 2),
        ("fairy", "4. Toadstool Woodland Glade", ["fairy", "bunny", "mushroom", "butterfly"],
         [(0, 0.26, 0.54, False, 0), (1, 0.48, 0.74, True, 0.32), (2, 0.68, 0.76, False, 0), (3, 0.78, 0.42, False, 0), (0, 0.34, 0.80, False, 0)], 1, 1),
        ("bakery", "5. Cozy Patisserie Counter", ["bear", "cupcake", "cake", "whisk"],
         [(0, 0.26, 0.68, False, 0), (1, 0.50, 0.58, True, -0.25), (2, 0.78, 0.62, False, 0), (3, 0.66, 0.36, False, 0), (1, 0.44, 0.78, False, 0)], 2, 2),
        ("aquarium", "6. Kelp Reef Felt Aquarium", ["clownfish", "octopus", "turtle", "coral"],
         [(0, 0.26, 0.52, False, 0), (1, 0.52, 0.46, True, 0.28), (2, 0.72, 0.70, False, 0), (3, 0.84, 0.74, False, 0), (0, 0.36, 0.78, False, 0)], 1, 2),
    ]
    cw, ch = 840, 560
    sheet = Image.new("RGB", (2660, 1560), (250, 245, 235))
    d = ImageDraw.Draw(sheet)
    d.text((34, 20), "Glimmie FELT BOARD — Full 6-Board Matte Wool-Felt AAA Showcase (Big Cutouts • Dense Dioramas • Press-and-Smooth)", fill=(64, 48, 44), font=font(30, True))
    d.text((34, 60), "6 rich wool-felt 2x boards • 24 hand-stitched fuzzy 4x cutouts (148pt on iPad) • Reusable oatmeal swatch tray (NO peel silhouettes) • Combed nap & matte press puffs", fill=(104, 86, 78), font=font(18))

    for i, (sid, title, keys, placed, sel, puff_idx) in enumerate(specs):
        col, row = i % 3, i // 3
        x = 34 + col * (cw + 36)
        y = 102 + row * (ch + 56)
        view = render_fb_viewport(sid, keys, cw, ch, placed, selected=sel, press_puff_idx=puff_idx)
        sheet.paste(view, (x, y))
        d.rectangle((x, y, x + cw, y + ch), outline=(72, 56, 52), width=2)
        d.text((x, y + ch + 10), title, fill=(64, 48, 44), font=font(20, True))

    d.text((34, 1326), "1:1 Native Wool-Felt Fiber Weave, Blanket Stitches & Fuzzy Cutout Crops (Strictly Matte • Zero Gloss):", fill=(64, 48, 44), font=font(18, True))
    crops = [
        Image.open(FB_RES / "board-princess.png").crop((680, 380, 1300, 565)),
        Image.open(FB_RES / "board-bakery.png").crop((960, 340, 1580, 525)),
        Image.open(FB_RES / "board-mermaid.png").crop((720, 960, 1340, 1145)),
        Image.open(FB_RES / "board-aquarium.png").crop((1240, 1020, 1860, 1205)),
    ]
    for i, cr in enumerate(crops):
        x = 34 + i * 654
        sheet.paste(cr, (x, 1358))
        d.rectangle((x, 1358, x + 620, 1543), outline=(72, 56, 52), width=2)

    out_path = OUT / "felt-board-dense-showcase.jpg"
    sheet.save(out_path, "JPEG", quality=93, subsampling=0)
    print(f"Wrote {out_path.name} ({sheet.size})")


def build_fb_cutouts_sheet() -> None:
    """Proof 5: Complete 24 hand-stitched matte wool-felt cutouts gallery."""
    all_keys = [
        "princess", "crown", "carriage", "rose", "unicorn", "rainbow", "star", "foal",
        "mermaid", "seahorse", "shell", "kelp", "fairy", "bunny", "mushroom", "butterfly",
        "bear", "cupcake", "cake", "whisk", "clownfish", "octopus", "turtle", "coral",
    ]
    sheet = Image.new("RGB", (1520, 720), (250, 245, 235))
    d = ImageDraw.Draw(sheet)
    d.text((32, 18), "Glimmie FELT BOARD — All 24 Hand-Stitched Matte Wool-Felt Appliqué Cutouts (512×512 RGBA)", fill=(64, 48, 44), font=font(26, True))
    d.text((32, 52), "Heathered wool-fiber grain • Scissor-cut fuzzy edges • Blanket/running embroidery stitches • Matte 2mm ply shadow • Zero gloss • Zero near-black", fill=(104, 86, 78), font=font(16))

    cw, ch = 172, 192
    for idx, key in enumerate(all_keys):
        col, row = idx % 8, idx // 8
        x = 32 + col * (cw + 12)
        y = 92 + row * (ch + 12)
        d.rounded_rectangle((x, y, x + cw, y + ch), radius=16, fill=(242, 231, 216), outline=(196, 174, 152), width=2)
        pim = Image.open(FB_RES / f"piece-{key}.png").convert("RGBA").resize((148, 148), Image.Resampling.LANCZOS)
        sheet.paste(pim, (x + 12, y + 8), pim)
        d.text((x + 12, y + 162), key, fill=(76, 58, 52), font=font(16, True))

    out_path = OUT / "felt-24-stitched-cutouts-sheet.jpg"
    sheet.save(out_path, "JPEG", quality=93, subsampling=0)
    print(f"Wrote {out_path.name} ({sheet.size})")


def main() -> None:
    build_midpop_ripple_proof()
    build_press_smooth_proof()
    build_bg_full_showcase()
    build_fb_full_showcase()
    build_fb_cutouts_sheet()


if __name__ == "__main__":
    main()
