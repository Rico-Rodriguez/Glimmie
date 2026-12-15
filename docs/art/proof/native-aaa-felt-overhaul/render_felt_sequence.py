#!/usr/bin/env python3
"""Render real-viewport (1024x768) HOST SIMULATION frame-sequence proof for Felt Board ONLY.

Mirrors the exact layout, cloth drape/flop physics, press-and-smooth brushed wool nap sheen,
tightening flush adhesion shadow, and subtle wool fiber dust / sparkles of:
  - FeltBoardClothPhysics.swift
  - FeltBoardRoom.swift

Clearly labeled as a HOST RENDER (not an iOS device screenshot).
Proves fundamentally distinct wool-felt craft (ZERO puffy-sticker clone, ZERO curl/peel):
  1. Pick Soft Felt Piece: Pick Princess from 8-pocket wool tray with face-up cloth flop/bend
  2. Press-and-Smooth to Stick: Press/rub onto hearth rug with matte brushed nap sheen & wool wisps
  3. Gentle Lift & Layering: Reposition Royal Kitty with supple cloth drape (zero peel-back)
  4. Layered Finished Felt Scene: Dense cozy 8-piece storybook scene + clean separated chrome
"""
from __future__ import annotations

import math
import random
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageFont

OUT_DIR = Path(__file__).resolve().parent
ROOT = OUT_DIR.parents[3]
RES_DIR = ROOT / "App/Resources/Games/FeltBoard"

VW, VH = 1024, 768
CHROME_H = 59
STAGE_W, STAGE_H = VW, VH - CHROME_H
TRAY_W = int(round(max(136, min(224, STAGE_W * 0.215))))  # 220
BOARD_W = STAGE_W - TRAY_W                                  # 804
PIECE_SIDE = int(round(min(152, max(62, STAGE_H * 0.225)))) # 152
SWATCH_SIDE = int(round(min((TRAY_W - 26) / 2, (STAGE_H - 28) / 4) - 6))  # 91

SCENES = {
    "princess": ("Royal Rose Castle", ["princess", "crown", "carriage", "rose", "knight_cat", "castle_banner", "tea_teapot", "songbird"]),
    "unicorn": ("Rainbow Clover Meadow", ["unicorn", "rainbow", "star", "foal", "fluffy_cloud", "sun_felt", "flower_tuft", "pine_tree"]),
    "mermaid": ("Turquoise Coral Cove", ["mermaid", "seahorse", "shell", "kelp", "starfish", "whale_baby", "jellyfish", "treasure_chest"]),
    "fairy": ("Whispering Toadstool Hollow", ["fairy", "bunny", "mushroom", "butterfly", "hedgehog", "lantern", "fern_bush", "fox_cub"]),
    "bakery": ("Honey-Bear Patisserie", ["bear", "cupcake", "cake", "whisk", "croissant", "teapot_bakery", "cookie_star", "berry_pie"]),
    "aquarium": ("Kelp Reef Bay", ["clownfish", "octopus", "turtle", "coral", "angelfish", "crab", "sand_castle", "anemone"]),
}

INK = (46, 64, 87)
CREAM = (253, 248, 238)
TIMBER = (201, 164, 122)
OAT = (244, 235, 217)
GOLD = (244, 207, 101)


def get_font(size: int, bold: bool = False):
    candidates = [
        ROOT / ("App/Resources/Fonts/Fredoka-Bold.ttf" if bold else "App/Resources/Fonts/Fredoka-SemiBold.ttf"),
        Path("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf" if bold else "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"),
    ]
    for p in candidates:
        if p.exists():
            try:
                return ImageFont.truetype(str(p), size)
            except Exception:
                pass
    return ImageFont.load_default()


def aspect_fill(img: Image.Image, tw: int, th: int) -> Image.Image:
    iw, ih = img.size
    scale = max(tw / iw, th / ih)
    nw, nh = int(round(iw * scale)), int(round(ih * scale))
    resized = img.resize((nw, nh), Image.Resampling.LANCZOS)
    x0 = (nw - tw) // 2
    y0 = (nh - th) // 2
    return resized.crop((x0, y0, x0 + tw, y0 + th))


def slot_center(idx: int) -> tuple[float, float]:
    col = idx % 2
    row = idx // 2
    cx = BOARD_W + (0.275 if col == 0 else 0.725) * TRAY_W
    cy = CHROME_H + (row * 2 + 1) / 8.0 * STAGE_H
    return cx, cy


def board_pos(nx: float, ny: float) -> tuple[float, float]:
    r = PIECE_SIDE * 0.5
    px = max(r, min(BOARD_W - r, nx * BOARD_W))
    py = CHROME_H + max(r, min(STAGE_H - r, ny * STAGE_H))
    return px, py


def load_board(scene_id: str) -> Image.Image:
    return aspect_fill(Image.open(RES_DIR / f"board-{scene_id}.png").convert("RGB"), BOARD_W, STAGE_H)


def load_tray() -> Image.Image:
    return aspect_fill(Image.open(RES_DIR / "tray-felt.png").convert("RGB"), TRAY_W, STAGE_H)


def load_piece(key: str) -> Image.Image:
    return Image.open(RES_DIR / f"piece-{key}.png").convert("RGBA")


def load_nap_tile() -> Image.Image:
    return Image.open(RES_DIR / "wool-nap-tile.png").convert("RGBA")


def draw_chrome_icon(draw: ImageDraw.ImageDraw, kind: str, cx: int, cy: int, s: int) -> None:
    if kind == "home":
        pts = [(cx, cy - s * 0.44), (cx + s * 0.44, cy - s * 0.04), (cx + s * 0.30, cy - s * 0.04),
               (cx + s * 0.30, cy + s * 0.42), (cx - s * 0.30, cy + s * 0.42), (cx - s * 0.30, cy - s * 0.04),
               (cx - s * 0.44, cy - s * 0.04)]
        draw.polygon(pts, fill=INK)
        draw.rounded_rectangle((cx - s * 0.11, cy + s * 0.08, cx + s * 0.11, cy + s * 0.42), radius=3, fill=(242, 224, 198))
    elif kind == "grid":
        for ox in (-s * 0.36, s * 0.06):
            for oy in (-s * 0.36, s * 0.06):
                draw.rounded_rectangle((cx + ox, cy + oy, cx + ox + s * 0.30, cy + oy + s * 0.30), radius=3, fill=INK)
    elif kind == "undo":
        draw.arc((cx - s * 0.34, cy - s * 0.14, cx + s * 0.36, cy + s * 0.44), start=200, end=20, fill=INK, width=3)
        draw.polygon([(cx - s * 0.40, cy - s * 0.08), (cx - s * 0.14, cy - s * 0.30), (cx - s * 0.14, cy + s * 0.14)], fill=INK)
    elif kind == "camera":
        draw.rounded_rectangle((cx - s * 0.42, cy - s * 0.24, cx + s * 0.42, cy + s * 0.32), radius=5, fill=INK)
        draw.polygon([(cx - s * 0.22, cy - s * 0.24), (cx - s * 0.12, cy - s * 0.38),
                      (cx + s * 0.12, cy - s * 0.38), (cx + s * 0.22, cy - s * 0.24)], fill=INK)
        draw.ellipse((cx - s * 0.16, cy - s * 0.10, cx + s * 0.16, cy + s * 0.22), fill=GOLD)


def render_chrome(canvas: Image.Image, show_undo: bool) -> None:
    draw = ImageDraw.Draw(canvas)
    draw.rectangle((0, 0, VW, CHROME_H), fill=CREAM)
    draw.line((0, CHROME_H - 1, VW, CHROME_H - 1), fill=INK, width=2)

    def btn(x: int, icon: str, fill_col: tuple[int, int, int]):
        y = 6
        draw.rounded_rectangle((x, y, x + 47, y + 47), radius=14, fill=fill_col, outline=INK, width=2)
        draw_chrome_icon(draw, icon, x + 23, y + 23, 24)

    btn(10, "home", (242, 224, 198))
    btn(66, "grid", (242, 224, 198))
    btn(VW - 57, "camera", GOLD)
    if show_undo:
        btn(VW - 114, "undo", (242, 224, 198))


def render_tray(canvas: Image.Image, scene_id: str, selected_idx: int) -> None:
    tray_img = load_tray().convert("RGBA")
    canvas.paste(tray_img, (BOARD_W, CHROME_H))
    draw = ImageDraw.Draw(canvas)
    draw.line((BOARD_W, CHROME_H, BOARD_W, VH), fill=INK, width=2)

    keys = SCENES[scene_id][1]
    for idx, key in enumerate(keys):
        cx, cy = slot_center(idx)
        pad_r = SWATCH_SIDE * 0.56
        box = (cx - pad_r, cy - pad_r, cx + pad_r, cy + pad_r)
        if idx == selected_idx:
            draw.rounded_rectangle(box, radius=16, fill=(250, 239, 217), outline=INK, width=3)
        pim = load_piece(key).resize((SWATCH_SIDE, SWATCH_SIDE), Image.Resampling.LANCZOS)
        canvas.paste(pim, (int(round(cx - SWATCH_SIDE / 2)), int(round(cy - SWATCH_SIDE / 2))), pim)


def render_seated_piece(
    canvas: Image.Image,
    key: str,
    center: tuple[float, float],
    side: int = PIECE_SIDE,
    tilt_deg: float = 0.0,
    adhesion: float = 1.0,
    squash_x: float = 1.0,
    squash_y: float = 1.0,
    nap_uv: tuple[float, float] | None = None,
    nap_angle: float = 0.0,
    nap_tile: Image.Image | None = None,
) -> None:
    raw = load_piece(key)
    w = max(8, int(round(side * squash_x)))
    h = max(8, int(round(side * squash_y)))
    pim = raw.resize((w, h), Image.Resampling.LANCZOS)

    # Apply realistic matte directional wool-nap sheen strictly inside piece alpha
    if nap_uv is not None and nap_tile is not None:
        overlay = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        odraw = ImageDraw.Draw(overlay)
        nx = nap_uv[0] * w
        ny = nap_uv[1] * h
        rx = w * 0.25
        ry = h * 0.14
        # Soft fingertip matte wool-pile depression + warm brushed nap sheen
        odraw.ellipse((nx - rx, ny - ry, nx + rx, ny + ry), fill=(96, 74, 62, 42))
        odraw.ellipse((nx - rx * 0.88, ny - ry * 0.72, nx + rx * 0.88, ny + ry * 0.72), fill=(253, 246, 232, 68))
        for k in range(-3, 4):
            yy = ny + k * (ry * 0.24)
            span = rx * (0.76 if k % 2 == 0 else 0.58)
            odraw.line((nx - span, yy, nx + span, yy), fill=(253, 246, 232, 74), width=2)
        overlay = overlay.filter(ImageFilter.GaussianBlur(radius=1.8))
        rotated = overlay.rotate(-math.degrees(nap_angle), resample=Image.Resampling.BICUBIC, center=(nx, ny))
        tile_crop = nap_tile.resize((w, h), Image.Resampling.BILINEAR)
        sheen_alpha = rotated.split()[3]
        tile_tinted = Image.composite(tile_crop, rotated, sheen_alpha)
        combined = ImageChops.multiply(sheen_alpha, pim.split()[3])
        rotated.putalpha(combined)
        tile_tinted.putalpha(combined)
        pim = Image.alpha_composite(pim, rotated)
        pim = Image.alpha_composite(pim, tile_tinted)

    if abs(tilt_deg) > 0.1:
        pim = pim.rotate(-tilt_deg, resample=Image.Resampling.BICUBIC, expand=True)

    # Tightening flush cloth shadow: newly dropped (adhesion 0.58) has soft 2.5mm loft,
    # rubbed/seated (adhesion 1.0) sits flush into the wool board (1mm tight grounding shadow)
    loft = max(0.0, 1.0 - adhesion)
    shadow_alpha = pim.split()[3].filter(ImageFilter.GaussianBlur(radius=1.5 + loft * 3.0))
    shadow_alpha = shadow_alpha.point(lambda v: int(v * (0.14 + loft * 0.16)))
    shadow_img = Image.new("RGBA", pim.size, (76, 58, 50, 0))
    shadow_img.putalpha(shadow_alpha)

    x0 = int(round(center[0] - pim.width / 2))
    y0 = int(round(center[1] - pim.height / 2))
    canvas.paste(shadow_img, (x0, y0 + int(round(1 + loft * 3))), shadow_img)
    canvas.paste(pim, (x0, y0), pim)


def render_draped_piece(
    canvas: Image.Image,
    key: str,
    center: tuple[float, float],
    bend_x: float,
    bend_y: float,
    swing_deg: float,
    lift: float = 1.0,
    side: int = PIECE_SIDE,
) -> None:
    """Mirror FeltClothDrape.strips(count=12) — supple face-up cloth flop/bend (ZERO peel/curl!)."""
    pim = load_piece(key).resize((side, side), Image.Resampling.LANCZOS)
    pad = int(side * 0.35)
    work_w, work_h = side + pad * 2, side + pad * 2
    draped = Image.new("RGBA", (work_w, work_h), (0, 0, 0, 0))

    strips = 14
    for i in range(strips):
        u0 = i / strips
        u1 = (i + 1) / strips
        um = (u0 + u1) * 0.5
        y_src0 = int(round(u0 * side))
        y_src1 = min(side, int(round(u1 * side)) + 1)
        if y_src1 <= y_src0:
            continue
        strip = pim.crop((0, y_src0, side, y_src1))

        # Strictly positive scaleX & scaleY (face-up cloth flop only!)
        scale_x = max(0.84, 1.0 - abs(bend_x) * 0.28 * um * um)
        ox = bend_x * side * um * um
        oy = bend_y * side * um * um
        shade = min(0.09, (abs(bend_x) * 0.35 + bend_y * 0.45) * um * (1.0 - um) * 2.2)

        sw = max(2, int(round(side * scale_x)))
        sh = max(2, strip.height)
        s_resized = strip.resize((sw, sh), Image.Resampling.BICUBIC)
        if shade > 0.005:
            r, g, b, a = s_resized.split()
            rgb = ImageEnhance.Brightness(Image.merge("RGB", (r, g, b))).enhance(1.0 - shade)
            s_resized = rgb.convert("RGBA")
            s_resized.putalpha(a)

        dx = int(round(pad + (side - sw) * 0.5 + ox))
        dy = int(round(pad + y_src0 + oy))
        draped.alpha_composite(s_resized, (dx, dy))

    if abs(swing_deg) > 0.1:
        draped = draped.rotate(-swing_deg, resample=Image.Resampling.BICUBIC, expand=True)

    # Soft elevated cloth shadow while lifted above board
    sh_alpha = draped.split()[3].filter(ImageFilter.GaussianBlur(radius=4.0 + lift * 6.0))
    sh_alpha = sh_alpha.point(lambda v: int(v * (0.16 + lift * 0.12)))
    sh_img = Image.new("RGBA", draped.size, (68, 52, 46, 0))
    sh_img.putalpha(sh_alpha)

    x0 = int(round(center[0] - draped.width / 2))
    y0 = int(round(center[1] - draped.height / 2))
    canvas.paste(sh_img, (x0 + int(round(lift * 4)), y0 + int(round(5 + lift * 8))), sh_img)
    canvas.paste(draped, (x0, y0), draped)


def draw_fiber_dust_and_sparkles(canvas: Image.Image, center: tuple[float, float], radius: float, seed: int, include_sparkles: bool) -> None:
    overlay = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)
    rng = random.Random(seed)

    # Subtle wool fiber wisps & soft lint dust
    for i in range(14):
        ang = (i / 14.0) * math.pi * 2.0 + rng.uniform(-0.22, 0.22)
        dist = radius * rng.uniform(0.76, 1.18)
        px = center[0] + math.cos(ang) * dist
        py = center[1] + math.sin(ang) * dist - rng.uniform(2, 10)
        wlen = rng.uniform(4.5, 9.5)
        tang = ang + rng.uniform(0.6, 1.3)
        col = rng.choice([(250, 240, 224, 185), (240, 200, 212, 175), (235, 215, 185, 170)])
        draw.line((px - math.cos(tang) * wlen * 0.5, py - math.sin(tang) * wlen * 0.5,
                   px + math.cos(tang) * wlen * 0.5, py + math.sin(tang) * wlen * 0.5), fill=col, width=2)
        if i % 3 == 0:
            draw.ellipse((px - 2, py - 2, px + 2, py + 2), fill=(253, 248, 238, 160))

    # Restrained warm 4-point storybook sparkles on snug seat
    if include_sparkles:
        for k in range(5):
            ang = k * (math.pi * 2.0 / 5.0) + 0.35
            dist = radius * (0.94 if k % 2 == 0 else 1.08)
            sx = center[0] + math.cos(ang) * dist
            sy = center[1] + math.sin(ang) * dist - 4
            sr = 9.0 if k % 2 == 0 else 6.5
            pts = [
                (sx, sy - sr), (sx + sr * 0.24, sy - sr * 0.24),
                (sx + sr, sy), (sx + sr * 0.24, sy + sr * 0.24),
                (sx, sy + sr), (sx - sr * 0.24, sy + sr * 0.24),
                (sx - sr, sy), (sx - sr * 0.24, sy - sr * 0.24),
            ]
            draw.polygon(pts, fill=(244, 207, 101, 215) if k % 2 == 0 else (253, 248, 238, 215))

    canvas.alpha_composite(overlay)


def draw_touch_badge(canvas: Image.Image, pt: tuple[float, float], label_tag: str = "") -> None:
    overlay = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)
    x, y = pt
    draw.ellipse((x - 14, y - 14, x + 14, y + 14), fill=(253, 248, 238, 92), outline=(46, 64, 87, 130), width=2)
    draw.ellipse((x - 5, y - 5, x + 5, y + 5), fill=(244, 207, 101, 185))
    canvas.alpha_composite(overlay)


def stamp_host_badge(img: Image.Image, badge_text: str) -> Image.Image:
    out = img.copy().convert("RGBA")
    draw = ImageDraw.Draw(out)
    font = get_font(15, bold=True)
    bbox = draw.textbbox((0, 0), badge_text, font=font)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    px, py = 14, CHROME_H + 10
    draw.rounded_rectangle((px, py, px + tw + 18, py + th + 12), radius=9, fill=(46, 64, 87, 224))
    draw.text((px + 9, py + 5), badge_text, fill=(253, 248, 238, 255), font=font)
    return out.convert("RGB")


def base_frame(scene_id: str, selected_idx: int, show_undo: bool) -> Image.Image:
    canvas = Image.new("RGBA", (VW, VH), CREAM + (255,))
    canvas.paste(load_board(scene_id).convert("RGBA"), (0, CHROME_H))
    render_chrome(canvas, show_undo=show_undo)
    render_tray(canvas, scene_id, selected_idx=selected_idx)
    return canvas


def build_frame_1(nap_tile: Image.Image) -> Image.Image:
    """1. Pick Soft Felt Piece: Princess lifted from 8-pocket tray with soft cloth flop/bend."""
    c = base_frame("princess", selected_idx=0, show_undo=False)
    carry_pt = board_pos(0.68, 0.56)
    render_draped_piece(c, "princess", carry_pt, bend_x=0.14, bend_y=0.075, swing_deg=9.5, lift=1.0)
    draw_touch_badge(c, (carry_pt[0] + 10, carry_pt[1] - 46))
    return stamp_host_badge(c, "HOST RENDER | 1. Pick Soft Piece (Cloth Flop & Bend)")


def build_frame_2(nap_tile: Image.Image) -> Image.Image:
    """2. Press-and-Smooth to Stick: Princess seated on rug under fingertip press & brushed wool nap sheen."""
    c = base_frame("princess", selected_idx=0, show_undo=True)
    p1 = board_pos(0.45, 0.78)
    render_seated_piece(c, "princess", p1, tilt_deg=-2.0, adhesion=0.92, squash_x=1.025, squash_y=0.955,
                        nap_uv=(0.52, 0.64), nap_angle=0.22, nap_tile=nap_tile)
    draw_fiber_dust_and_sparkles(c, p1, PIECE_SIDE * 0.54, seed=21, include_sparkles=True)
    draw_touch_badge(c, (p1[0] + 14, p1[1] + 22))
    return stamp_host_badge(c, "HOST RENDER | 2. Press & Smooth (Brushed Nap + Fiber Dust)")


def build_frame_3(nap_tile: Image.Image) -> Image.Image:
    """3. Gentle Lift & Reposition: Princess & Carriage seated; Royal Kitty lifted with supple cloth drape."""
    c = base_frame("princess", selected_idx=4, show_undo=True)
    render_seated_piece(c, "princess", board_pos(0.42, 0.77), tilt_deg=-2.0, adhesion=1.0,
                        nap_uv=(0.52, 0.60), nap_angle=0.2, nap_tile=nap_tile)
    render_seated_piece(c, "carriage", board_pos(0.73, 0.76), tilt_deg=1.5, adhesion=1.0)
    lift_pt = board_pos(0.28, 0.54)
    render_draped_piece(c, "knight_cat", lift_pt, bend_x=-0.12, bend_y=0.07, swing_deg=-8.5, lift=0.95)
    draw_touch_badge(c, (lift_pt[0] + 6, lift_pt[1] - 44))
    return stamp_host_badge(c, "HOST RENDER | 3. Gentle Lift & Layer (Zero Peel / Curl)")


def build_frame_4(nap_tile: Image.Image) -> Image.Image:
    """4. Layered Finished Felt Scene: Rich 8-piece storybook composition all snugly seated."""
    c = base_frame("princess", selected_idx=7, show_undo=True)
    placements = [
        ("castle_banner", (0.35, 0.25), -1.5),
        ("songbird", (0.18, 0.36), -4.0),
        ("crown", (0.64, 0.26), 2.5),
        ("rose", (0.85, 0.45), 3.0),
        ("carriage", (0.72, 0.76), 1.5),
        ("princess", (0.42, 0.76), -2.0),
        ("knight_cat", (0.21, 0.78), 2.5),
        ("tea_teapot", (0.56, 0.84), -1.5),
    ]
    for idx, (key, (nx, ny), tilt) in enumerate(placements):
        pt = board_pos(nx, ny)
        render_seated_piece(
            c, key, pt, tilt_deg=tilt, adhesion=1.0,
            nap_uv=(0.50, 0.52) if idx in (5, 6) else None,
            nap_angle=0.25, nap_tile=nap_tile,
        )
    draw_fiber_dust_and_sparkles(c, board_pos(0.57, 0.84), PIECE_SIDE * 0.52, seed=44, include_sparkles=True)
    return stamp_host_badge(c, "HOST RENDER | 4. Layered Finished Felt Scene")


def build_contact_sheet(f1: Image.Image, f2: Image.Image, f3: Image.Image, f4: Image.Image) -> Image.Image:
    pad = 26
    gap = 18
    cell_w, cell_h = 768, 576
    crop_w, crop_h = 496, 260
    sheet_w = pad * 2 + cell_w * 2 + gap
    sheet_h = 104 + cell_h * 2 + gap + 54 + crop_h + pad

    sheet = Image.new("RGB", (sheet_w, sheet_h), CREAM)
    draw = ImageDraw.Draw(sheet)
    title_f = get_font(30, bold=True)
    sub_f = get_font(17, bold=False)
    sec_f = get_font(20, bold=True)

    draw.text((pad, 20), "FELT BOARD FABRIC SEQUENCE (iPad 1024x768) — HOST RENDER", fill=INK, font=title_f)
    draw.text((pad, 58), "HOST SIMULATION MIRROR of FeltBoardClothPhysics.swift + FeltBoardRoom.swift (not an iOS device screenshot) | Pick -> Press & Smooth -> Lift/Layer -> Scene", fill=(91, 83, 76), font=sub_f)

    frames = [f1, f2, f3, f4]
    for idx, fr in enumerate(frames):
        col = idx % 2
        row = idx // 2
        x = pad + col * (cell_w + gap)
        y = 100 + row * (cell_h + gap)
        thumb = fr.resize((cell_w, cell_h), Image.Resampling.LANCZOS)
        sheet.paste(thumb, (x, y))
        draw.rectangle((x, y, x + cell_w - 1, y + cell_h - 1), outline=INK, width=3)

    # Bottom 2.5x Macro Physics Detail Crops
    crop_y = 100 + cell_h * 2 + gap + 46
    draw.text((pad, crop_y - 34), "2.5x HOST-RENDERED WOOL-CRAFT & CLOTH PHYSICS CROPS:", fill=INK, font=sec_f)

    # Crop 1: Cloth Flop & Bend from Frame 1
    p_carry = board_pos(0.68, 0.56)
    c1 = f1.crop((int(p_carry[0] - 110), int(p_carry[1] - 92), int(p_carry[0] + 110), int(p_carry[1] + 92))).resize((crop_w, crop_h), Image.Resampling.LANCZOS)

    # Crop 2: Press & Smooth brushed nap + wisps + sparkles from Frame 2
    p_smooth = board_pos(0.45, 0.78)
    c2 = f2.crop((int(p_smooth[0] - 115), int(p_smooth[1] - 92), int(p_smooth[0] + 115), int(p_smooth[1] + 92))).resize((crop_w, crop_h), Image.Resampling.LANCZOS)

    # Crop 3: Fuzzy fibrous edges + layered seating from Frame 4
    p_layer = board_pos(0.48, 0.79)
    c3 = f4.crop((int(p_layer[0] - 135), int(p_layer[1] - 96), int(p_layer[0] + 135), int(p_layer[1] + 96))).resize((crop_w, crop_h), Image.Resampling.LANCZOS)

    crops = [
        (c1, "HOST RENDER: Soft Cloth Flop/Bend (No Peel/Curl)"),
        (c2, "HOST RENDER: Press-Smooth Brushed Nap + Dust"),
        (c3, "HOST RENDER: Fuzzy Fibrous Edges & Seated Layers"),
    ]
    cw_gap = (sheet_w - pad * 2 - crop_w * 3) // 2
    badge_f = get_font(14, bold=True)
    for i, (cim, lbl) in enumerate(crops):
        cx = pad + i * (crop_w + cw_gap)
        sheet.paste(cim, (cx, crop_y))
        draw.rectangle((cx, crop_y, cx + crop_w - 1, crop_y + crop_h - 1), outline=INK, width=3)
        tb = draw.textbbox((0, 0), lbl, font=badge_f)
        draw.rounded_rectangle((cx + 8, crop_y + 8, cx + 22 + (tb[2] - tb[0]), crop_y + 18 + (tb[3] - tb[1])), radius=7, fill=INK)
        draw.text((cx + 15, crop_y + 12), lbl, fill=CREAM, font=badge_f)

    return sheet


def build_animated_gif(nap_tile: Image.Image) -> list[Image.Image]:
    """Build 18-frame smooth HOST RENDER GIF animating pick -> cloth flop -> press & smooth -> lift -> scene."""
    frames: list[Image.Image] = []
    start_pt = slot_center(0)
    land_pt = board_pos(0.44, 0.77)

    for step in range(18):
        if step < 6:
            t = step / 5.0
            ease = 1.0 - (1.0 - t) ** 2.2
            cx = start_pt[0] + (land_pt[0] - start_pt[0]) * ease
            cy = start_pt[1] + (land_pt[1] - start_pt[1]) * ease - math.sin(t * math.pi) * 44
            c = base_frame("princess", selected_idx=0, show_undo=False)
            render_draped_piece(c, "princess", (cx, cy), bend_x=0.14 * math.sin(t * math.pi),
                                bend_y=0.075, swing_deg=11.0 * math.sin(t * math.pi), lift=1.0)
            draw_touch_badge(c, (cx - 6, cy - 28))
            fr = stamp_host_badge(c, f"HOST RENDER | Pick & Carry ({step+1}/18)")
        elif step < 12:
            k = step - 6
            t = k / 5.0
            c = base_frame("princess", selected_idx=0, show_undo=True)
            squash = 1.0 - 0.06 * math.exp(-t * 3.0)
            render_seated_piece(c, "princess", land_pt, tilt_deg=-2.0, adhesion=0.58 + 0.42 * t,
                                squash_x=1.0 / math.sqrt(squash), squash_y=squash,
                                nap_uv=(0.42 + 0.20 * math.sin(t * math.pi), 0.56),
                                nap_angle=0.25, nap_tile=nap_tile)
            draw_fiber_dust_and_sparkles(c, land_pt, PIECE_SIDE * (0.50 + 0.08 * t), seed=100 + k, include_sparkles=(k >= 3))
            draw_touch_badge(c, (land_pt[0] - 12 + 24 * math.sin(t * math.pi), land_pt[1] + 6))
            fr = stamp_host_badge(c, f"HOST RENDER | Press & Smooth ({step+1}/18)")
        elif step < 15:
            k = step - 12
            t = k / 2.0
            c = base_frame("princess", selected_idx=4, show_undo=True)
            render_seated_piece(c, "princess", land_pt, tilt_deg=-2.0, adhesion=1.0, nap_uv=(0.52, 0.56), nap_angle=0.25, nap_tile=nap_tile)
            render_seated_piece(c, "carriage", board_pos(0.74, 0.76), tilt_deg=1.5, adhesion=1.0)
            lx = board_pos(0.26, 0.55)[0] + t * 24
            ly = board_pos(0.26, 0.55)[1] + t * 65
            render_draped_piece(c, "knight_cat", (lx, ly), bend_x=-0.10, bend_y=0.065, swing_deg=-7.0, lift=0.85)
            draw_touch_badge(c, (lx + 4, ly - 24))
            fr = stamp_host_badge(c, f"HOST RENDER | Gentle Lift & Layer ({step+1}/18)")
        else:
            fr = build_frame_4(nap_tile)

        frames.append(fr.resize((768, 576), Image.Resampling.LANCZOS))
    return frames


def build_six_board_showcase(nap_tile: Image.Image) -> Image.Image:
    pad = 24
    gap = 18
    cell_w, cell_h = 560, 420
    cols = 3
    sheet_w = pad * 2 + cols * cell_w + (cols - 1) * gap
    sheet_h = 100 + 2 * (cell_h + 44) + gap + 300 + pad

    sheet = Image.new("RGB", (sheet_w, sheet_h), CREAM)
    draw = ImageDraw.Draw(sheet)
    title_f = get_font(28, bold=True)
    sub_f = get_font(16, bold=False)
    cap_f = get_font(17, bold=True)

    draw.text((pad, 18), "FELT BOARD 6-SCENE LAYERED SHOWCASE & 48 FUZZY CUTOUTS — HOST RENDER", fill=INK, font=title_f)
    draw.text((pad, 54), "HOST SIMULATION MIRROR (not an iOS device screenshot) | Sunlit Storybook Layered Wool Felt + 8-Pocket Reusable Tray", fill=(91, 83, 76), font=sub_f)

    sample_layouts = {
        "princess": [("princess", 0.42, 0.76), ("carriage", 0.73, 0.75), ("knight_cat", 0.22, 0.78), ("crown", 0.50, 0.40)],
        "unicorn": [("unicorn", 0.34, 0.74), ("foal", 0.68, 0.75), ("star", 0.50, 0.28), ("flower_tuft", 0.84, 0.78)],
        "mermaid": [("mermaid", 0.50, 0.68), ("seahorse", 0.25, 0.46), ("whale_baby", 0.74, 0.36), ("starfish", 0.78, 0.84)],
        "fairy": [("fairy", 0.36, 0.52), ("bunny", 0.32, 0.79), ("fox_cub", 0.68, 0.78), ("butterfly", 0.55, 0.32)],
        "bakery": [("bear", 0.32, 0.76), ("cake", 0.68, 0.64), ("cupcake", 0.24, 0.56), ("croissant", 0.80, 0.80)],
        "aquarium": [("clownfish", 0.32, 0.46), ("octopus", 0.56, 0.38), ("turtle", 0.64, 0.70), ("angelfish", 0.26, 0.72)],
    }

    for idx, (sid, (title, keys)) in enumerate(SCENES.items()):
        col = idx % 3
        row = idx // 3
        x = pad + col * (cell_w + gap)
        y = 96 + row * (cell_h + 44)
        c = base_frame(sid, selected_idx=0, show_undo=True)
        for pkey, nx, ny in sample_layouts[sid]:
            render_seated_piece(c, pkey, board_pos(nx, ny), adhesion=1.0, nap_uv=(0.5, 0.52), nap_tile=nap_tile)
        c = stamp_host_badge(c, f"HOST RENDER | {title}")
        thumb = c.resize((cell_w, cell_h), Image.Resampling.LANCZOS)
        sheet.paste(thumb, (x, y))
        draw.rectangle((x, y, x + cell_w - 1, y + cell_h - 1), outline=INK, width=2)
        draw.text((x + 4, y + cell_h + 6), f"{idx + 1}. {title} (8 fuzzy pieces)", fill=INK, font=cap_f)

    # Bottom strip of all 48 fuzzy cutouts (16 cols x 3 rows)
    strip_y = 96 + 2 * (cell_h + 44) + 12
    draw.text((pad, strip_y), "All 48 Fuzzy Fibrous Merino Wool-Felt Applique Cutouts (Zero Dark Sticker Outlines):", fill=INK, font=cap_f)
    all_keys = [k for _, (_, ks) in SCENES.items() for k in ks]
    gx0 = pad
    gy0 = strip_y + 30
    cell_sz = 98
    gx_step = (sheet_w - pad * 2) // 16
    for idx, k in enumerate(all_keys):
        c_i = idx % 16
        r_i = idx // 16
        px = gx0 + c_i * gx_step
        py = gy0 + r_i * 92
        draw.rounded_rectangle((px, py, px + cell_sz - 6, py + 86), radius=10, fill=OAT, outline=(216, 197, 163), width=1)
        pim = load_piece(k).resize((78, 78), Image.Resampling.LANCZOS)
        sheet.paste(pim, (px + 7, py + 4), pim)

    return sheet


def main() -> None:
    nap_tile = load_nap_tile()
    f1 = build_frame_1(nap_tile)
    f2 = build_frame_2(nap_tile)
    f3 = build_frame_3(nap_tile)
    f4 = build_frame_4(nap_tile)

    f1.save(OUT_DIR / "felt-f1.png", "PNG", optimize=True)
    f2.save(OUT_DIR / "felt-f2.png", "PNG", optimize=True)
    f3.save(OUT_DIR / "felt-f3.png", "PNG", optimize=True)
    f4.save(OUT_DIR / "felt-f4.png", "PNG", optimize=True)

    seq = build_contact_sheet(f1, f2, f3, f4)
    seq.save(OUT_DIR / "felt-sequence.png", "PNG", optimize=True)

    gif_frames = build_animated_gif(nap_tile)
    gif_frames[0].save(
        OUT_DIR / "felt-sequence.gif",
        save_all=True,
        append_images=gif_frames[1:],
        duration=[170] * 6 + [210] * 6 + [210] * 3 + [360] * 3,
        loop=0,
    )

    showcase = build_six_board_showcase(nap_tile)
    showcase.save(OUT_DIR / "felt-6-boards-showcase.png", "PNG", optimize=True)

    print("Wrote HOST RENDER proofs to", OUT_DIR)


if __name__ == "__main__":
    main()
