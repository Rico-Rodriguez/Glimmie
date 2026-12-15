#!/usr/bin/env python3
"""HOST RENDER simulator for Native Glimmie Home & Room Picker overhaul.

Explicitly renders HOST RENDER visuals (NOT an iOS device screenshot) using exact
HomeVillageLayout + ShelfGridLayout geometry formulas and production PNG assets
from App/Resources/Games/Home/.
"""
from __future__ import annotations

import argparse
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
RES = ROOT / "App/Resources/Games/Home"
FONTS = ROOT / "App/Resources/Fonts"
PROOFS = ROOT / "docs/art/proof/native-aaa-home-picker-overhaul"
BEFORE_IMG = ROOT / "docs/art/proof/native-aaa-overhaul-home-puffy/village-home-host.jpg"

# Palette mirroring Theme.swift
CREAM = (253, 248, 238)
OAT = (244, 235, 217)
BLUSH = (230, 215, 188)
LEDGE = (216, 197, 163)
TIMBER = (201, 164, 122)
TIMBER_SHADE = (168, 130, 90)
INK = (46, 64, 87)
COCOA = (91, 83, 76)
PINK = (226, 133, 126)
PINK_SHADE = (194, 101, 94)
LILAC = (142, 158, 214)
LILAC_SHADE = (107, 123, 181)
LEMON = (244, 207, 101)
LEMON_SHADE = (217, 174, 59)
LEMON_WASH = (253, 242, 204)
EUCALYPTUS = (140, 184, 142)

NEIGHBORHOODS = [
    ("meadow", "Craft Meadow", ["puffy-stickers", "felt-board", "bubble-garden", "window-fog"],
     (140, 184, 142), (221, 240, 222), (103, 148, 106)),
    ("terrace", "Fairy Terrace", ["dressup", "salon", "fairies", "coloring", "tidy"],
     (243, 179, 151), (252, 229, 218), (215, 143, 113)),
    ("market", "Treats Market", ["bakery", "icecream", "pizza", "potionlab"],
     (242, 164, 90), (252, 232, 210), (214, 131, 58)),
    ("creek", "Critter Creek", ["petvet", "garden", "aquarium", "spa"],
     (116, 179, 224), (220, 238, 251), (78, 142, 192)),
]

ROOM_META = {
    "puffy-stickers": ("Puffy Stickers", (243, 194, 139)),
    "felt-board": ("Felt Board", (232, 190, 161)),
    "bubble-garden": ("Bubble Garden", (168, 217, 190)),
    "window-fog": ("Foggy Window", (155, 191, 203)),
    "dressup": ("Dress Up", (243, 179, 151)),
    "salon": ("Salon", (212, 130, 156)),
    "fairies": ("Fairies", (212, 130, 156)),
    "coloring": ("Coloring", (244, 207, 101)),
    "tidy": ("Tidy Up", (201, 164, 122)),
    "bakery": ("Bakery", (242, 164, 90)),
    "icecream": ("Ice Cream", (116, 179, 224)),
    "pizza": ("Pizza", (226, 133, 126)),
    "potionlab": ("Potions", (142, 158, 214)),
    "petvet": ("Pet Vet", (142, 199, 186)),
    "garden": ("Garden", (140, 184, 142)),
    "aquarium": ("Aquarium", (142, 199, 186)),
    "spa": ("Bubble Spa", (116, 179, 224)),
}


def font(name: str, size: int) -> ImageFont.FreeTypeFont:
    p = FONTS / name
    if p.exists():
        return ImageFont.truetype(str(p), size)
    return ImageFont.load_default()


def load_png(name: str) -> Image.Image | None:
    p = RES / f"{name}.png"
    if not p.exists():
        return None
    return Image.open(p)


# --- Exact mirrors of HomeVillageLayout.swift geometry ---

PATH_BASELINE_RATIO = 0.755
BACKDROP_ANCHOR_Y = 0.74
COTTAGE_ASPECT = 1.25
MAX_COTTAGE_WIDTH = 240.0


def chrome_height(total_h: float) -> float:
    return 74.0 if total_h >= 500.0 else 58.0


def door_foot(stage_h: float) -> float:
    return stage_h * PATH_BASELINE_RATIO


def cottage_size(count: int, stage_w: float, stage_h: float) -> tuple[float, float]:
    n = max(1, count)
    side_margin = max(14.0, stage_w * 0.032)
    gap = max(8.0, min(26.0, stage_w * 0.018))
    max_w_by_width = (stage_w - side_margin * 2.0 - gap * (n - 1)) / n
    max_w_by_height = (stage_h * (PATH_BASELINE_RATIO - 0.10)) / COTTAGE_ASPECT
    w = max(44.0, min(MAX_COTTAGE_WIDTH, max_w_by_width, max_w_by_height))
    return (w, w * COTTAGE_ASPECT)


def cottage_rect(index: int, count: int, stage_w: float, stage_h: float) -> tuple[float, float, float, float]:
    cw, ch = cottage_size(count, stage_w, stage_h)
    gap = max(8.0, min(26.0, stage_w * 0.018))
    row_w = count * cw + max(0, count - 1) * gap
    start_x = (stage_w - row_w) * 0.5
    x = start_x + index * (cw + gap)
    y = door_foot(stage_h) - ch
    return (x, y, cw, ch)


def mascot_rect(stage_w: float, stage_h: float) -> tuple[float, float, float, float]:
    side = min(132.0, max(54.0, stage_h * 0.225))
    bottom = stage_h - max(4.0, stage_h * 0.012)
    return (stage_w * 0.5 - side * 0.5, bottom - side, side, side)


def backdrop_draw_rect(img_w: float, img_h: float, bw: float, bh: float) -> tuple[float, float, float, float]:
    scale = max(bw / img_w, bh / img_h)
    w = img_w * scale
    h = img_h * scale
    x = (bw - w) * 0.5
    y = -(h - bh) * BACKDROP_ANCHOR_Y
    return (x, y, w, h)


def shelf_grid_layout(stage_w: float, stage_h: float):
    all_ids = [r for _, _, rooms, _, _, _ in NEIGHBORHOODS for r in rooms]
    show_bookmarks = stage_h >= 480.0
    if show_bookmarks:
        rows = [rooms for _, _, rooms, _, _, _ in NEIGHBORHOODS]
    else:
        rows = [all_ids[0:6], all_ids[6:12], all_ids[12:17]]

    row_count = len(rows)
    max_cols = max(len(r) for r in rows)
    side_pad = 22.0 if stage_h >= 480 else 12.0
    top_pad = 14.0 if stage_h >= 480 else 10.0
    bottom_pad = 14.0 if stage_h >= 480 else 10.0
    plank_h = 14.0 if stage_h >= 480 else 9.0
    row_gap = 12.0 if stage_h >= 480 else 7.0
    col_gap = 16.0 if stage_h >= 480 else 8.0
    bookmark_w = 72.0 if show_bookmarks else 0.0
    bookmark_gap = 14.0 if show_bookmarks else 0.0

    avail_w = stage_w - side_pad * 2.0 - bookmark_w - bookmark_gap - col_gap * (max_cols - 1)
    avail_h = stage_h - top_pad - bottom_pad - row_count * plank_h - (row_count - 1) * row_gap
    max_card_w = avail_w / max_cols
    max_card_h = avail_h / row_count
    card_s = math.floor(max(44.0, min(148.0, max_card_w, max_card_h)))
    return {
        "rows": rows,
        "show_bookmarks": show_bookmarks,
        "card": card_s,
        "side_pad": side_pad,
        "top_pad": top_pad,
        "plank_h": plank_h,
        "row_gap": row_gap,
        "col_gap": col_gap,
        "bookmark_w": bookmark_w,
        "bookmark_gap": bookmark_gap,
    }


# --- Drawing helpers at @S scale ---

def paste_rgba_fit(canvas: Image.Image, asset: Image.Image, box: tuple[float, float, float, float], anchor_bottom: bool = True) -> None:
    x, y, w, h = box
    iw, ih = asset.size
    sc = min(w / iw, h / ih)
    nw = max(1, int(round(iw * sc)))
    nh = max(1, int(round(ih * sc)))
    resized = asset.convert("RGBA").resize((nw, nh), Image.Resampling.LANCZOS)
    px = int(round(x + (w - nw) * 0.5))
    py = int(round(y + h - nh)) if anchor_bottom else int(round(y + (h - nh) * 0.5))
    canvas.paste(resized, (px, py), resized)


def draw_pill_shadow(draw: ImageDraw.ImageDraw, rect, radius: float, fill, stroke, stroke_w: float, ledge_col=LEDGE, ledge_depth: float = 3.0) -> None:
    x0, y0, x1, y1 = rect
    draw.rounded_rectangle((x0, y0 + ledge_depth, x1, y1 + ledge_depth), radius=radius, fill=ledge_col)
    draw.rounded_rectangle((x0, y0, x1, y1), radius=radius, fill=fill, outline=stroke, width=max(1, int(round(stroke_w))))


def draw_circle_btn(draw: ImageDraw.ImageDraw, cx: float, cy: float, r: float, fill, stroke, stroke_w: float, ledge_col=LEDGE, ledge_depth: float = 3.0) -> None:
    draw.ellipse((cx - r, cy - r + ledge_depth, cx + r, cy + r + ledge_depth), fill=ledge_col)
    draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=fill, outline=stroke, width=max(1, int(round(stroke_w))))


def draw_speaker_glyph(draw: ImageDraw.ImageDraw, cx: float, cy: float, s: float) -> None:
    pts = [
        (cx - s * 0.42, cy - s * 0.14),
        (cx - s * 0.22, cy - s * 0.14),
        (cx + s * 0.04, cy - s * 0.38),
        (cx + s * 0.04, cy + s * 0.38),
        (cx - s * 0.22, cy + s * 0.14),
        (cx - s * 0.42, cy + s * 0.14),
    ]
    draw.polygon(pts, fill=INK)
    for rr in (s * 0.22, s * 0.36):
        draw.arc((cx + s * 0.04 - rr, cy - rr, cx + s * 0.04 + rr, cy + rr), start=-46, end=46, fill=INK, width=max(2, int(round(s * 0.11))))


def draw_grid_glyph(draw: ImageDraw.ImageDraw, cx: float, cy: float, s: float, col=INK) -> None:
    box = s * 0.34
    off = s * 0.24
    for dx in (-off, off):
        for dy in (-off, off):
            draw.rounded_rectangle((cx + dx - box * 0.5, cy + dy - box * 0.5, cx + dx + box * 0.5, cy + dy + box * 0.5),
                                   radius=max(1, box * 0.22), fill=col)


def draw_house_glyph(draw: ImageDraw.ImageDraw, cx: float, cy: float, s: float, col=CREAM) -> None:
    pts = [
        (cx, cy - s * 0.44), (cx + s * 0.44, cy - s * 0.05), (cx + s * 0.30, cy - s * 0.05),
        (cx + s * 0.30, cy + s * 0.40), (cx - s * 0.30, cy + s * 0.40), (cx - s * 0.30, cy - s * 0.05),
        (cx - s * 0.44, cy - s * 0.05),
    ]
    draw.polygon(pts, fill=col)
    draw.rounded_rectangle((cx - s * 0.09, cy + s * 0.08, cx + s * 0.09, cy + s * 0.40), radius=max(1, s * 0.04), fill=INK)


def draw_star(draw: ImageDraw.ImageDraw, cx: float, cy: float, r: float, fill, outline=None) -> None:
    pts = []
    for i in range(10):
        rr = r if i % 2 == 0 else r * 0.45
        ang = -math.pi * 0.5 + i * math.pi / 5.0
        pts.append((cx + math.cos(ang) * rr, cy + math.sin(ang) * rr))
    draw.polygon(pts, fill=fill, outline=outline)


def draw_book_glyph(draw: ImageDraw.ImageDraw, cx: float, cy: float, s: float) -> None:
    w, h = s * 0.62, s * 0.80
    draw.rounded_rectangle((cx - w * 0.5, cy - h * 0.5, cx + w * 0.5, cy + h * 0.5), radius=max(2, s * 0.1), fill=INK)
    draw.rounded_rectangle((cx - w * 0.34, cy - h * 0.38, cx - w * 0.24, cy + h * 0.38), radius=1, fill=CREAM)
    draw.rounded_rectangle((cx - w * 0.08, cy - h * 0.24, cx + w * 0.32, cy - h * 0.12), radius=1, fill=CREAM)
    draw.rounded_rectangle((cx - w * 0.08, cy + h * 0.04, cx + w * 0.32, cy + h * 0.16), radius=1, fill=CREAM)


def draw_gift_glyph(draw: ImageDraw.ImageDraw, cx: float, cy: float, s: float) -> None:
    draw.rounded_rectangle((cx - s * 0.34, cy - s * 0.08, cx + s * 0.34, cy + s * 0.38), radius=max(1, s * 0.07), fill=CREAM)
    draw.rounded_rectangle((cx - s * 0.40, cy - s * 0.22, cx + s * 0.40, cy - s * 0.02), radius=max(1, s * 0.06), fill=CREAM)
    draw.rectangle((cx - s * 0.07, cy - s * 0.22, cx + s * 0.07, cy + s * 0.38), fill=PINK_SHADE)
    draw.ellipse((cx - s * 0.28, cy - s * 0.38, cx, cy - s * 0.16), outline=CREAM, width=max(2, int(round(s * 0.1))))
    draw.ellipse((cx, cy - s * 0.38, cx + s * 0.28, cy - s * 0.16), outline=CREAM, width=max(2, int(round(s * 0.1))))


def render_chrome_bar(
    canvas: Image.Image,
    vp_w: float,
    ch_h: float,
    active_lane: str,
    picker_open: bool,
    scale: float,
) -> None:
    draw = ImageDraw.Draw(canvas)
    S = scale
    # Solid opaque top rail + crisp warm timber bottom seam
    draw.rectangle((0, 0, vp_w * S, ch_h * S), fill=CREAM)
    draw.rectangle((0, (ch_h - 3) * S, vp_w * S, ch_h * S), fill=BLUSH)

    compact = ch_h < 64
    btn_d = 42.0 if compact else 52.0
    btn_r = btn_d * 0.5 * S
    cy = (ch_h - 1.5) * 0.5 * S
    pad_x = (12.0 if compact else 18.0) * S
    gap = (7.0 if compact else 11.0) * S

    # Left cluster: Sound + Mode Toggle
    lx = pad_x + btn_r
    draw_circle_btn(draw, lx, cy, btn_r, CREAM, BLUSH, 2.5 * S, LEDGE, 2.5 * S)
    draw_speaker_glyph(draw, lx, cy, btn_d * 0.46 * S)

    lx2 = lx + btn_d * S + gap
    if picker_open:
        draw_circle_btn(draw, lx2, cy, btn_r, INK, CREAM, 2.5 * S, PINK_SHADE, 2.5 * S)
        draw_house_glyph(draw, lx2, cy, btn_d * 0.48 * S, CREAM)
    else:
        draw_circle_btn(draw, lx2, cy, btn_r, CREAM, BLUSH, 2.5 * S, LEDGE, 2.5 * S)
        draw_grid_glyph(draw, lx2, cy, btn_d * 0.48 * S, INK)

    # Right cluster: StickerBook + TreasureShop(+Coins if wide) + Recent medallion
    rx = vp_w * S - pad_x - btn_r
    draw_circle_btn(draw, rx, cy, btn_r, LILAC, CREAM, 3.0 * S, LILAC_SHADE, 2.5 * S)
    draw_book_glyph(draw, rx, cy, btn_d * 0.46 * S)
    draw_star(draw, rx + btn_r * 0.72, cy - btn_r * 0.72, 6.5 * S, LEMON)

    # Shop button
    shop_r = (21.0 if compact else 24.0) * S
    if vp_w >= 640:
        pill_w = (82.0 if compact else 98.0) * S
        pill_h = (40.0 if compact else 48.0) * S
        gift_cx = rx - btn_r - gap - shop_r
        px0 = gift_cx - pill_w + shop_r * 0.35
        px1 = gift_cx + shop_r * 0.1
        draw_pill_shadow(draw, (px0, cy - pill_h * 0.5, px1, cy + pill_h * 0.5), pill_h * 0.5, CREAM, BLUSH, 2.5 * S, LEDGE, 2.5 * S)
        coin_r = pill_h * 0.34
        coin_cx = px0 + pill_h * 0.48
        draw.ellipse((coin_cx - coin_r, cy - coin_r, coin_cx + coin_r, cy + coin_r), fill=LEMON, outline=LEMON_SHADE, width=max(1, int(round(2 * S))))
        draw_star(draw, coin_cx, cy, coin_r * 0.52, LEMON_WASH)
        fnt = font("Fredoka-Bold.ttf", int(round((17 if compact else 21) * S)))
        draw.text((coin_cx + coin_r + 5 * S, cy), "12", font=fnt, fill=INK, anchor="lm")
        draw_circle_btn(draw, gift_cx, cy, shop_r, PINK, CREAM, 2.8 * S, PINK_SHADE, 2.5 * S)
        draw_gift_glyph(draw, gift_cx, cy, shop_r * 1.15)
        right_edge = px0
    else:
        gift_cx = rx - btn_r - gap - shop_r
        draw_circle_btn(draw, gift_cx, cy, shop_r, PINK, CREAM, 2.8 * S, PINK_SHADE, 2.5 * S)
        draw_gift_glyph(draw, gift_cx, cy, shop_r * 1.15)
        right_edge = gift_cx - shop_r

    # Recent Play-Again Cottage Medallion
    if vp_w >= 620:
        rec_r = (20.0 if compact else 25.0) * S
        rec_cx = right_edge - gap - rec_r
        draw_circle_btn(draw, rec_cx, cy, rec_r, CREAM, EUCALYPTUS, 2.5 * S, LEDGE, 2.5 * S)
        cot = load_png("cottage-puffy-stickers")
        if cot:
            paste_rgba_fit(canvas, cot, (rec_cx - rec_r * 0.72, cy - rec_r * 0.72, rec_r * 1.44, rec_r * 1.44), anchor_bottom=False)
        pip_r = 7.5 * S
        draw.ellipse((rec_cx + rec_r * 0.5 - pip_r, cy + rec_r * 0.5 - pip_r, rec_cx + rec_r * 0.5 + pip_r, cy + rec_r * 0.5 + pip_r),
                     fill=EUCALYPTUS, outline=CREAM, width=max(1, int(round(1.5 * S))))
        left_bound = lx2 + btn_r + gap
        right_bound = rec_cx - rec_r - gap
    else:
        left_bound = lx2 + btn_r + gap
        right_bound = right_edge - gap

    # Center cluster: 4 Pictorial Neighborhood Tabs
    tab_gap = (6.0 if vp_w < 640 else 12.0) * S
    max_tab_w = (right_bound - left_bound - tab_gap * 3) / 4.0
    tab_w = min((48.0 if compact else 68.0) * S, max(38.0 * S, max_tab_w))
    tab_h = (42.0 if compact else 54.0) * S
    total_tabs_w = tab_w * 4 + tab_gap * 3
    tx_start = (left_bound + right_bound - total_tabs_w) * 0.5

    for idx, (lane_id, _, _, tint, wash, shade) in enumerate(NEIGHBORHOODS):
        selected = (not picker_open) and (lane_id == active_lane)
        tx0 = tx_start + idx * (tab_w + tab_gap)
        ty0 = cy - tab_h * 0.5 - (1.5 * S if selected else 0)
        fill_col = wash if selected else (249, 243, 232)
        stroke_col = INK if selected else BLUSH
        ledge_col = shade if selected else LEDGE
        draw_pill_shadow(draw, (tx0, ty0, tx0 + tab_w, ty0 + tab_h), 15 * S, fill_col, stroke_col, (2.8 if selected else 2.0) * S, ledge_col, (3.2 if selected else 2.0) * S)
        tab_im = load_png(f"tab-{lane_id}")
        if tab_im:
            pad = tab_h * 0.12
            paste_rgba_fit(canvas, tab_im, (tx0 + pad, ty0 + pad, tab_w - pad * 2, tab_h - pad * 2), anchor_bottom=False)
        if lane_id in ("meadow", "market"):
            # Indicator pip for unseen reward inside that neighborhood
            pr = 5.5 * S
            px = tx0 + tab_w - 3 * S
            py = ty0 + 3 * S
            draw.ellipse((px - pr, py - pr, px + pr, py + pr), fill=LEMON, outline=CREAM, width=max(1, int(round(1.5 * S))))


def render_village_viewport(vp_w: int, vp_h: int, lane_id: str = "meadow", scale: int = 2) -> Image.Image:
    S = float(scale)
    canvas = Image.new("RGBA", (int(vp_w * S), int(vp_h * S)), CREAM + (255,))
    ch_h = chrome_height(vp_h)
    stage_w = float(vp_w)
    stage_h = float(vp_h) - ch_h

    stage = Image.new("RGBA", (int(round(stage_w * S)), int(round(stage_h * S))), CREAM + (255,))
    bg = load_png(f"bg-{lane_id}")
    if bg:
        bx, by, bw, bh = backdrop_draw_rect(bg.width, bg.height, stage_w, stage_h)
        bg_resized = bg.convert("RGBA").resize((int(round(bw * S)), int(round(bh * S))), Image.Resampling.LANCZOS)
        stage.paste(bg_resized, (int(round(bx * S)), int(round(by * S))))

    sdraw = ImageDraw.Draw(stage, "RGBA")
    rooms = next(r for lid, _, r, _, _, _ in NEIGHBORHOODS if lid == lane_id)
    foot_y = door_foot(stage_h)

    # Seated Cottages + Grounded Contact Shadows hugging doorstep base
    for i, rid in enumerate(rooms):
        rx, ry, rw, rh = cottage_rect(i, len(rooms), stage_w, stage_h)
        sh_rx = rw * 0.42 * S
        sh_ry = max(3.5, rh * 0.025) * S
        sh_cx = (rx + rw * 0.5) * S
        sh_cy = (foot_y - rh * 0.022) * S
        sdraw.ellipse((sh_cx - sh_rx, sh_cy - sh_ry, sh_cx + sh_rx, sh_cy + sh_ry), fill=(116, 94, 70, 52))

        cot = load_png(f"cottage-{rid}")
        if cot:
            paste_rgba_fit(stage, cot, (rx * S, ry * S, rw * S, rh * S), anchor_bottom=True)

        # Reward badges neatly anchored inside top corners of cottage card
        if rid in ("puffy-stickers", "dressup", "bakery"):
            br = max(9.0, rw * 0.095) * S
            bcx = (rx + rw * 0.84) * S
            bcy = (ry + rh * 0.14) * S
            sdraw.ellipse((bcx - br, bcy - br + 2 * S, bcx + br, bcy + br + 2 * S), fill=LILAC_SHADE)
            sdraw.ellipse((bcx - br, bcy - br, bcx + br, bcy + br), fill=LILAC, outline=CREAM, width=max(1, int(round(2.5 * S))))
            draw_star(sdraw, bcx, bcy, br * 0.56, LEMON)

    # Seated Interactive Mascot
    mx, my, mw, mh = mascot_rect(stage_w, stage_h)
    m_sh_rx = mw * 0.36 * S
    m_sh_ry = max(3.5, mh * 0.042) * S
    m_cx = (mx + mw * 0.5) * S
    m_cy = (my + mh - mh * 0.028) * S
    sdraw.ellipse((m_cx - m_sh_rx, m_cy - m_sh_ry, m_cx + m_sh_rx, m_cy + m_sh_ry), fill=(96, 86, 60, 56))
    mascot = load_png("mascot-awake")
    if mascot:
        paste_rgba_fit(stage, mascot, (mx * S, my * S, mw * S, mh * S), anchor_bottom=True)

    canvas.paste(stage, (0, int(round(ch_h * S))))
    render_chrome_bar(canvas, vp_w, ch_h, lane_id, picker_open=False, scale=S)
    return canvas.convert("RGB")


def render_picker_viewport(vp_w: int, vp_h: int, scale: int = 2) -> Image.Image:
    S = float(scale)
    canvas = Image.new("RGBA", (int(vp_w * S), int(vp_h * S)), OAT + (255,))
    ch_h = chrome_height(vp_h)
    stage_w = float(vp_w)
    stage_h = float(vp_h) - ch_h

    stage = Image.new("RGBA", (int(round(stage_w * S)), int(round(stage_h * S))), OAT + (255,))
    sdraw = ImageDraw.Draw(stage, "RGBA")

    # Warm storybook wallpaper soft vertical timber bands + frame
    sdraw.rectangle((0, 0, stage_w * S, stage_h * S), fill=OAT)
    for x in range(36, int(stage_w), 72):
        sdraw.rectangle((x * S, 0, (x + 2) * S, stage_h * S), fill=(235, 223, 198, 120))
    # Left & right warm timber bookcase rails
    rail_w = (12.0 if stage_h >= 480 else 7.0) * S
    sdraw.rectangle((0, 0, rail_w, stage_h * S), fill=TIMBER)
    sdraw.rectangle((stage_w * S - rail_w, 0, stage_w * S, stage_h * S), fill=TIMBER)

    g = shelf_grid_layout(stage_w, stage_h)
    rows = g["rows"]
    card = g["card"]
    plank_h = g["plank_h"]
    row_gap = g["row_gap"]
    col_gap = g["col_gap"]
    show_bm = g["show_bookmarks"]
    bm_w = g["bookmark_w"]
    bm_gap = g["bookmark_gap"]

    total_rows_h = len(rows) * (card + plank_h) + (len(rows) - 1) * row_gap
    y_cursor = (stage_h - total_rows_h) * 0.5

    for r_idx, row_ids in enumerate(rows):
        row_cards_w = len(row_ids) * card + max(0, len(row_ids) - 1) * col_gap
        total_row_w = (bm_w + bm_gap if show_bm else 0) + row_cards_w
        x_start = (stage_w - total_row_w) * 0.5

        # Full-width honey-oak wood shelf plank directly under this row's cards!
        plank_y0 = (y_cursor + card - 2) * S
        plank_y1 = plank_y0 + plank_h * S
        px0 = (g["side_pad"] * 0.6) * S
        px1 = (stage_w - g["side_pad"] * 0.6) * S
        sdraw.rectangle((px0, plank_y0 + plank_h * 0.55 * S, px1, plank_y1 + 3 * S), fill=TIMBER_SHADE)
        sdraw.rounded_rectangle((px0, plank_y0, px1, plank_y0 + plank_h * 0.72 * S), radius=4 * S, fill=TIMBER, outline=(146, 108, 72), width=max(1, int(round(1.5 * S))))
        sdraw.line((px0 + 6 * S, plank_y0 + 2 * S, px1 - 6 * S, plank_y0 + 2 * S), fill=(244, 224, 192), width=max(1, int(round(1.5 * S))))

        if show_bm and r_idx < len(NEIGHBORHOODS):
            lane_id, _, _, tint, wash, shade = NEIGHBORHOODS[r_idx]
            bx0 = x_start * S
            by0 = (y_cursor + (card - bm_w) * 0.5) * S
            draw_pill_shadow(sdraw, (bx0, by0, bx0 + bm_w * S, by0 + bm_w * S), 18 * S, wash, shade, 2.5 * S, shade, 3 * S)
            tab_im = load_png(f"tab-{lane_id}")
            if tab_im:
                pad = bm_w * 0.14 * S
                paste_rgba_fit(stage, tab_im, (bx0 + pad, by0 + pad, bm_w * S - pad * 2, bm_w * S - pad * 2), anchor_bottom=False)
            x_cards = x_start + bm_w + bm_gap
        else:
            x_cards = x_start

        for c_idx, rid in enumerate(row_ids):
            cx0 = (x_cards + c_idx * (card + col_gap)) * S
            cy0 = y_cursor * S
            cs = card * S
            _, tint = ROOM_META[rid]
            soft_bg = tuple(int(CREAM[k] * 0.72 + tint[k] * 0.28) for k in range(3))
            draw_pill_shadow(sdraw, (cx0, cy0, cx0 + cs, cy0 + cs), min(22, card * 0.19) * S,
                             soft_bg, BLUSH, 2.5 * S, TIMBER_SHADE, 3 * S)
            cot = load_png(f"cottage-{rid}")
            if cot:
                pad_h = cs * 0.08
                pad_top = cs * 0.06
                paste_rgba_fit(stage, cot, (cx0 + pad_h, cy0 + pad_top, cs - pad_h * 2, cs - pad_top - 4 * S), anchor_bottom=True)

            if rid in ("puffy-stickers", "dressup", "bakery"):
                br = max(8.0, card * 0.105) * S
                bcx = cx0 + cs - br * 0.85
                bcy = cy0 + br * 0.85
                sdraw.ellipse((bcx - br, bcy - br, bcx + br, bcy + br), fill=LILAC, outline=CREAM, width=max(1, int(round(2 * S))))
                draw_star(sdraw, bcx, bcy, br * 0.55, LEMON)

        y_cursor += card + plank_h + row_gap

    canvas.paste(stage, (0, int(round(ch_h * S))))
    render_chrome_bar(canvas, vp_w, ch_h, "meadow", picker_open=True, scale=S)
    return canvas.convert("RGB")


def frame_panel(img: Image.Image, target_w: int, target_h: int) -> Image.Image:
    return img.resize((target_w, target_h), Image.Resampling.LANCZOS)


def draw_header_banner(sheet: Image.Image, title: str, subtitle: str) -> None:
    d = ImageDraw.Draw(sheet)
    W = sheet.width
    d.rounded_rectangle((28, 22, 232, 62), radius=14, fill=INK)
    d.text((130, 42), "HOST RENDER", font=font("Fredoka-Bold.ttf", 22), fill=CREAM, anchor="mm")
    d.text((252, 42), title, font=font("Fredoka-Bold.ttf", 34), fill=INK, anchor="lm")
    d.text((28, 86), subtitle, font=font("Fredoka-Medium.ttf", 20), fill=COCOA, anchor="lm")


def build_early_sample() -> Path:
    PROOFS.mkdir(parents=True, exist_ok=True)
    ipad = render_village_viewport(1024, 768, "meadow", scale=2)     # 2048x1536
    phone = render_village_viewport(667, 375, "meadow", scale=2)     # 1334x750

    sheet = Image.new("RGB", (2360, 1280), (255, 244, 225))
    draw_header_banner(
        sheet,
        "Glimmie Home Overhaul — Early Sample (Lane 1: Craft Meadow)",
        "HOST RENDER (Not an iOS screenshot) • Bluey SVG2 Storybook Art • Grounded Cottages & Mascot • Separated Top Rail",
    )
    d = ImageDraw.Draw(sheet)
    d.text((32, 134), "iPad Landscape (1024 × 768 pt @2x) — Lane 1: Puffy Stickers • Felt Board • Bubble Garden • Foggy Window",
           font=font("Fredoka-SemiBold.ttf", 22), fill=INK, anchor="lm")
    ipad_p = frame_panel(ipad, 1380, 1035)
    d.rounded_rectangle((30, 156, 30 + 1384, 156 + 1039), radius=10, outline=TIMBER_SHADE, width=3)
    sheet.paste(ipad_p, (32, 158))

    d.text((1448, 134), "iPhone SE Landscape (667 × 375 pt @2x)", font=font("Fredoka-SemiBold.ttf", 22), fill=INK, anchor="lm")
    phone_p = frame_panel(phone, 880, 495)
    d.rounded_rectangle((1446, 156, 1446 + 884, 156 + 499), radius=10, outline=TIMBER_SHADE, width=3)
    sheet.paste(phone_p, (1448, 158))

    # Macro crop row under iPhone panel: Mascot + Doorstep Grounding + Top Rail
    d.text((1448, 692), "1:1 Craft Details (Zero Floating, Zero White Fringe, Separated Rail):",
           font=font("Fredoka-SemiBold.ttf", 21), fill=INK, anchor="lm")
    # Crop 1: Puffy cottage doorstep sitting on cobblestones
    crop1 = ipad.crop((140, 840, 740, 1320)).resize((430, 344), Image.Resampling.LANCZOS)
    # Crop 2: Seated puppy mascot on meadow grass + top rail tab sample
    crop2 = ipad.crop((820, 1140, 1228, 1536)).resize((220, 214), Image.Resampling.LANCZOS)
    crop3 = ipad.crop((680, 0, 1368, 152)).resize((430, 95), Image.Resampling.LANCZOS)
    sheet.paste(crop1, (1448, 720))
    d.rectangle((1447, 719, 1448 + 430, 720 + 344), outline=TIMBER_SHADE, width=2)
    sheet.paste(crop2, (1898, 720))
    d.rectangle((1897, 719, 1898 + 220, 720 + 214), outline=TIMBER_SHADE, width=2)
    sheet.paste(crop3, (1448, 1084))
    d.rectangle((1447, 1083, 1448 + 430, 1084 + 95), outline=TIMBER_SHADE, width=2)

    out = PROOFS / "home-early-sample-host-render.png"
    sheet.save(out, "PNG", optimize=True)
    print(f"Wrote {out.relative_to(ROOT)} ({sheet.size}, {out.stat().st_size // 1024} KB)")
    return out


def build_all_proofs() -> None:
    PROOFS.mkdir(parents=True, exist_ok=True)
    build_early_sample()

    # 1. Overview (iPad + iPhone SE)
    ipad = render_village_viewport(1024, 768, "meadow", scale=2)
    phone = render_village_viewport(667, 375, "meadow", scale=2)
    ov = Image.new("RGB", (2360, 1220), (255, 244, 225))
    draw_header_banner(
        ov,
        "Glimmie Native Home Overhaul — Full Viewport Village",
        "HOST RENDER (Not an iOS screenshot) • Full-Viewport Bluey Scenery • Separated Permanent Top Rail • Seated Cottages & Puppy",
    )
    d = ImageDraw.Draw(ov)
    d.text((32, 132), "iPad Landscape (1024 × 768 pt)", font=font("Fredoka-SemiBold.ttf", 22), fill=INK, anchor="lm")
    ov.paste(frame_panel(ipad, 1380, 1035), (32, 154))
    d.text((1448, 132), "iPhone SE Landscape (667 × 375 pt)", font=font("Fredoka-SemiBold.ttf", 22), fill=INK, anchor="lm")
    ov.paste(frame_panel(phone, 880, 495), (1448, 154))
    # Also show Mascot Wave + Terraced Doorstep + Tabs
    wave = load_png("mascot-wave")
    if wave:
        wbox = Image.new("RGBA", (320, 320), (244, 235, 217, 255))
        paste_rgba_fit(wbox, wave, (20, 20, 280, 280), anchor_bottom=True)
        ov.paste(wbox.convert("RGB"), (1448, 690))
        d.text((1448, 672), "Interactive Mascot Wave Pose", font=font("Fredoka-SemiBold.ttf", 20), fill=INK, anchor="lm")
    d.text((1796, 672), "All 4 Neighborhood Tabs (256×256)", font=font("Fredoka-SemiBold.ttf", 20), fill=INK, anchor="lm")
    for idx, (lid, title, _, _, wash, shade) in enumerate(NEIGHBORHOODS):
        tx = 1796 + (idx % 2) * 260
        ty = 696 + (idx // 2) * 165
        d.rounded_rectangle((tx, ty, tx + 240, ty + 144), radius=20, fill=wash, outline=shade, width=3)
        im = load_png(f"tab-{lid}")
        if im:
            ov.paste(im.resize((96, 96), Image.Resampling.LANCZOS), (tx + 72, ty + 10), im.resize((96, 96), Image.Resampling.LANCZOS))
        d.text((tx + 120, ty + 124), title, font=font("Fredoka-SemiBold.ttf", 19), fill=INK, anchor="mm")
    p_ov = PROOFS / "home-overview-host-render.png"
    ov.save(p_ov, "PNG", optimize=True)
    print(f"Wrote {p_ov.relative_to(ROOT)}")

    # 2. All 4 Neighborhood Lanes (17 Bespoke Cottages)
    lanes = Image.new("RGB", (2480, 1860), (255, 244, 225))
    draw_header_banner(
        lanes,
        "Glimmie Home Overhaul — All 4 Storybook Neighborhoods (17 Cottages)",
        "HOST RENDER (Not an iOS screenshot) • Craft Meadow (4) • Fairy Terrace (5) • Treats Market (4) • Critter Creek (4)",
    )
    ld = ImageDraw.Draw(lanes)
    for idx, (lid, title, rooms, _, _, _) in enumerate(NEIGHBORHOODS):
        col = idx % 2
        row = idx // 2
        px = 36 + col * 1216
        py = 148 + row * 852
        ld.text((px, py - 18), f"{idx + 1}. {title} ({len(rooms)} rooms)", font=font("Fredoka-Bold.ttf", 24), fill=INK, anchor="lm")
        v = render_village_viewport(1024, 690, lid, scale=2)
        lanes.paste(frame_panel(v, 1180, 795), (px, py))
        ld.rectangle((px - 1, py - 1, px + 1181, py + 796), outline=TIMBER_SHADE, width=2)
    p_lanes = PROOFS / "home-4-lanes-host-render.png"
    lanes.save(p_lanes, "PNG", optimize=True)
    print(f"Wrote {p_lanes.relative_to(ROOT)}")

    # 3. All-Worlds Picture Shelf Picker (iPad + iPhone SE)
    pk_ipad = render_picker_viewport(1024, 768, scale=2)
    pk_phone = render_picker_viewport(667, 375, scale=2)
    pk = Image.new("RGB", (2360, 1220), (255, 244, 225))
    draw_header_banner(
        pk,
        "Glimmie Home Overhaul — All-Worlds Picture Shelf Picker",
        "HOST RENDER (Not an iOS screenshot) • All 17 Rooms Seated on Honey-Oak Planks • Zero Scrolling on iPad & iPhone SE",
    )
    pd = ImageDraw.Draw(pk)
    pd.text((32, 132), "iPad Landscape Shelf (4 Neighborhood Rows: 4 • 5 • 4 • 4)", font=font("Fredoka-SemiBold.ttf", 22), fill=INK, anchor="lm")
    pk.paste(frame_panel(pk_ipad, 1380, 1035), (32, 154))
    pd.text((1448, 132), "iPhone SE Landscape Shelf (3 Compact Rows: 6 • 6 • 5)", font=font("Fredoka-SemiBold.ttf", 22), fill=INK, anchor="lm")
    pk.paste(frame_panel(pk_phone, 880, 495), (1448, 154))
    p_pk = PROOFS / "home-picker-host-render.png"
    pk.save(p_pk, "PNG", optimize=True)
    print(f"Wrote {p_pk.relative_to(ROOT)}")

    # 4. Before vs After Comparison
    ba = Image.new("RGB", (2360, 1080), (255, 244, 225))
    draw_header_banner(
        ba,
        "Glimmie Home Overhaul — Before vs After (10-Second Difference Check)",
        "HOST RENDER (Not an iOS screenshot) • Left: Prior 3-Door Village • Right: New 4-Lane Bluey Storybook Village",
    )
    bad = ImageDraw.Draw(ba)
    if BEFORE_IMG.exists():
        b_full = Image.open(BEFORE_IMG).convert("RGB")
        # Crop the iPad 1024x768 panel from village-home-host.jpg (at 24, 120, 1024, 768)
        b_ipad = b_full.crop((24, 120, 1048, 888)).resize((1120, 840), Image.Resampling.LANCZOS)
        ba.paste(b_ipad, (36, 168))
    bad.text((36, 142), "BEFORE: Flat polygon backdrop + 3 generic doors + floating arrows", font=font("Fredoka-Bold.ttf", 24), fill=COCOA, anchor="lm")
    bad.text((1204, 142), "AFTER: Full-viewport Bluey scenery + 4 bespoke cottages + separated top rail", font=font("Fredoka-Bold.ttf", 24), fill=INK, anchor="lm")
    ba.paste(frame_panel(ipad, 1120, 840), (1204, 168))
    p_ba = PROOFS / "home-before-after-host-render.png"
    ba.save(p_ba, "PNG", optimize=True)
    print(f"Wrote {p_ba.relative_to(ROOT)}")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--early-sample", action="store_true")
    args = ap.parse_args()
    if args.early_sample:
        build_early_sample()
    else:
        build_all_proofs()
