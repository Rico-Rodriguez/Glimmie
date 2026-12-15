#!/usr/bin/env python3
"""Generate labeled HOST RENDER frame-sequence proofs for the Puffy Peel/Stick Feel Overhaul.

Outputs under docs/art/proof/native-aaa-puffy-peel-feel/:
  - puffy-f1-curl.png
  - puffy-f2-stretch.png
  - puffy-f3-squash.png
  - puffy-f4-peelback.png
  - puffy-peel-sequence-host-render.png  (4-panel contact sheet + 2.5x macro crops)
  - puffy-peel-sequence-host-render.gif  (animated peel -> stretch -> pop -> squash -> peel-back loop)
  - puffy-unicorn-princess-host-render.png (upgraded Unicorn & Princess two-stage showcase)

Mirrors PuffyStickerMotion, PuffyPeelProfile, PuffyBookLayout, and PuffyPrincessPlayLayout
using pure Python + Pillow (no numpy required). Every proof is explicitly labeled HOST RENDER.
"""
from __future__ import annotations

import json
import math
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parents[2]
ASSETS = ROOT / "App/Resources/Games/PuffyContent"
OUT = ROOT / "docs/art/proof/native-aaa-puffy-peel-feel"

CREAM = "#FDF8EE"
INK = "#2E4057"
BORDER_WARM = "#E5D2B5"
LEMON = "#FFE174"


def load_font(size: int, bold: bool = True) -> ImageFont.ImageFont:
    candidates = [
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf" if bold else "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
        "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf",
    ]
    for p in candidates:
        if Path(p).exists():
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


FONT_TITLE = load_font(22, True)
FONT_SUB = load_font(13, False)
FONT_TAG = load_font(12, True)
FONT_CAP = load_font(13, True)


def unit(v: float) -> float:
    return min(1.0, max(0.0, v))


def motion_metrics(progress: float) -> dict:
    p = unit(progress)
    reveal = p * p * (3.0 - 2.0 * p)
    height = 0.0 if p <= 0 or p >= 1 else math.sin(math.pi * p)
    t = unit((p - 0.55) / 0.45)
    tension = 0.0 if p <= 0 or p >= 1 else 4.0 * t * (1.0 - t)
    front = 0.48 - 0.68 * reveal
    angle = height * 2.36
    roll = 0.21
    return dict(p=p, reveal=reveal, height=height, tension=tension, front=front, angle=angle, roll=roll)


def strip_edges(m: dict) -> list[float]:
    edges = [-0.72 + i * 1.44 / 22.0 for i in range(23)]
    if m["angle"] <= 0.001:
        return edges
    features = [m["front"], m["front"] + m["roll"]]
    if m["angle"] > math.pi / 2:
        features.append(m["front"] + m["roll"] * (math.pi / 2) / m["angle"])
    for f in features:
        if -0.72 <= f <= 0.72:
            edges = [e for e in edges if not (abs(e - f) < 0.0001 and abs(e) < 0.7199)]
            edges.append(f)
    return sorted(edges)


def attachment(x: float, m: dict) -> float:
    if m["p"] <= 0 or m["p"] >= 1:
        return 0.0
    behind = unit((m["front"] - x) / 0.38)
    return behind * (1.0 - unit((m["p"] - 0.55) / 0.40))


def projected(x: float, m: dict) -> float:
    dist = x - m["front"]
    if dist <= 0 or m["angle"] <= 0.001:
        return x
    arc = min(dist, m["roll"])
    return m["front"] + math.sin(m["angle"] * arc / m["roll"]) * m["roll"] / m["angle"] + max(0.0, dist - m["roll"]) * math.cos(m["angle"])


def surface(x: float, grip: float, pull: tuple[float, float], m: dict) -> tuple[float, float]:
    pinned = attachment(x, m)
    crest = m["front"] + m["roll"] / m["angle"] if m["angle"] > math.pi / 2 else projected(grip, m)
    shift = max(0.0, grip - crest)
    stretch = m["tension"] * max(0.0, grip - x) * 0.10
    along = projected(x, m) + (1.0 - pinned) * (shift - stretch) - pinned * pull[0]
    return along, -pinned * pull[1]


def z_height(x: float, m: dict) -> float:
    if m["p"] <= 0 or m["p"] >= 1:
        return 0.0
    dist = x - m["front"]
    if dist <= 0 or m["angle"] <= 0.001:
        return 0.0
    arc = min(dist, m["roll"])
    bend = (1.0 - math.cos(m["angle"] * arc / m["roll"])) * (m["roll"] / m["angle"])
    lip = max(0.0, dist - m["roll"]) * math.sin(m["angle"])
    return max(0.0, bend + lip)


def tint_alpha(rgba: Image.Image, color: str | tuple[int, int, int], opacity: float = 1.0) -> Image.Image:
    out = Image.new("RGBA", rgba.size, color)
    out.putalpha(rgba.getchannel("A").point(lambda a: int(round(a * opacity))))
    return out


def make_adhesive_back(rgba: Image.Image) -> Image.Image:
    w, h = rgba.size
    a = rgba.getchannel("A")
    grad = Image.new("RGBA", (w, h), (251, 244, 234, 255))
    draw = ImageDraw.Draw(grad)
    for y in range(h):
        t = y / max(1, h - 1)
        r = int(255 - 20 * t)
        g = int(251 - 24 * t)
        b = int(245 - 9 * t)
        draw.line((0, y, w, y), fill=(r, g, b, 255))
    grad.putalpha(a)
    return grad


def brightness_adjust(img: Image.Image, delta: float) -> Image.Image:
    if abs(delta) < 0.01:
        return img
    shift = int(round(255 * delta))
    r, g, b, a = img.split()
    lut = [max(0, min(255, i + shift)) for i in range(256)]
    return Image.merge("RGBA", (r.point(lut), g.point(lut), b.point(lut), a))


def render_puffy_roll(sticker: Image.Image, progress: float, axis: float, grip: float,
                      pull_px: tuple[float, float]) -> Image.Image:
    """Mirror Swift PuffyRoll: Pass 1 split dynamic shadow + Pass 2 3D curl strips & pearl adhesive underside."""
    n = sticker.width
    dim = int(round(n * 1.72))
    m = motion_metrics(progress)
    edges = strip_edges(m)
    pull = (pull_px[0] / n, pull_px[1] / n)

    # Rotate sticker into grip space (+axis) so horizontal slice axis matches X
    rot_deg = -math.degrees(axis)
    pad = Image.new("RGBA", (dim, dim), (0, 0, 0, 0))
    pad.alpha_composite(sticker, ((dim - n) // 2, (dim - n) // 2))
    face_rot = pad.rotate(rot_deg, resample=Image.Resampling.BICUBIC)
    back_rot = make_adhesive_back(face_rot)
    shad_rot = tint_alpha(face_rot, INK, 1.0)

    # Pass 1: Split shadow layer in grip space
    shad_canvas = Image.new("RGBA", (dim, dim), (0, 0, 0, 0))
    # Pass 2: Curling body layer in grip space
    body_canvas = Image.new("RGBA", (dim, dim), (0, 0, 0, 0))

    crest_x = None
    crest_lift = 0.0
    for left, right in zip(edges, edges[1:]):
        w = right - left
        if w <= 0.0001:
            continue
        x0, y0 = surface(left, grip, pull, m)
        x1, y1 = surface(right, grip, pull, m)
        slope = (x1 - x0) / w
        if abs(slope) <= 0.002:
            continue

        mid = (left + right) * 0.5
        z = z_height(mid, m)
        stuck = z <= 0.0005
        is_back = slope < 0

        a_px = x0 * n
        b_px = x1 * n
        lift_y = -z * n * 0.20

        # Shadow strip
        sox = 0.6 if stuck else 1.5 + z * n * 0.24
        soy = 1.8 if stuck else 2.5 + z * n * 0.44
        s_alpha = 0.26 if stuck else max(0.15, 0.30 - z * 0.18)
        s_left = max(0, int(math.floor(dim / 2 + min(a_px, b_px) + sox - 0.3)))
        s_right = min(dim, int(math.ceil(dim / 2 + max(a_px, b_px) + sox + 0.3)))
        if s_right > s_left and abs(slope) > 0.03:
            shear = (y1 - y0) / w
            d_shear = max(-0.8, min(0.8, -shear / slope))
            u_px = left * n
            tx = dim / 2 + u_px - (dim / 2 + a_px + sox) / slope
            ty = -soy - y0 * n
            mat = (1.0 / slope, 0.0, tx + s_left / slope, d_shear, 1.0, ty)
            patch_s = shad_rot.transform((s_right - s_left, dim), Image.Transform.AFFINE, mat, Image.Resampling.BICUBIC)
            patch_s = tint_alpha(patch_s, INK, s_alpha)
            if not stuck:
                patch_s = patch_s.filter(ImageFilter.GaussianBlur(max(0.8, min(5.0, z * n * 0.12))))
            shad_canvas.alpha_composite(patch_s, (s_left, 0))

        # Body strip
        b_left = max(0, int(math.floor(dim / 2 + min(a_px, b_px) - 0.35)))
        b_right = min(dim, int(math.ceil(dim / 2 + max(a_px, b_px) + 0.35)))
        if b_right > b_left and abs(slope) > 0.025:
            shear = (y1 - y0) / w
            d_shear = max(-0.8, min(0.8, -shear / slope))
            u_px = left * n
            tx = dim / 2 + u_px - (dim / 2 + a_px) / slope
            ty = -y0 * n - lift_y
            mat = (1.0 / slope, 0.0, tx + b_left / slope, d_shear, 1.0, ty)
            src = back_rot if is_back else face_rot
            patch = src.transform((b_right - b_left, dim), Image.Transform.AFFINE, mat, Image.Resampling.BICUBIC)

            if is_back:
                light = 0.07 + 0.13 * min(1.0, abs(slope))
                if crest_x is None:
                    crest_x = dim / 2 + max(a_px, b_px)
                    crest_lift = lift_y
            else:
                dist_behind = max(0.0, m["front"] - mid)
                crease_occ = 0.0
                if mid <= m["front"] + 0.03:
                    band = max(0.0, 1.0 - dist_behind / 0.24)
                    crease_occ = band * band * math.sin(math.pi * m["p"]) * 0.42
                crease_glow = max(0.0, 1.0 - slope)
                dist_bend = abs(mid - (m["front"] + m["roll"] * 0.45))
                ridge_band = max(0.0, 1.0 - dist_bend / 0.12)
                ridge_spec = max(crease_glow * 0.85, ridge_band * math.sin(math.pi * m["p"]) * 0.92)
                light = 0.36 * ridge_spec - crease_occ * 0.56
            patch = brightness_adjust(patch, light)
            body_canvas.alpha_composite(patch, (b_left, 0))

    # Crisp 3D white foam rim crest along turnover
    if crest_x is not None:
        rdraw = ImageDraw.Draw(body_canvas)
        ry0 = int(dim / 2 - n * 0.36 + crest_lift)
        ry1 = int(dim / 2 + n * 0.36 + crest_lift)
        rdraw.rounded_rectangle((int(crest_x - 2), ry0, int(crest_x + 2), ry1), radius=2, fill=(255, 255, 255, 195))

    # Stretch during tension
    if m["tension"] > 0.02:
        sx = 1.0 + 0.13 * m["tension"]
        sy = 1.0 - 0.055 * m["tension"]
        sw, sh = max(1, int(round(dim * sx))), max(1, int(round(dim * sy)))
        body_canvas = body_canvas.resize((sw, sh), Image.Resampling.BICUBIC)
        stretched = Image.new("RGBA", (dim, dim), (0, 0, 0, 0))
        stretched.alpha_composite(body_canvas, ((dim - sw) // 2, (dim - sh) // 2))
        body_canvas = stretched

    combined = Image.alpha_composite(shad_canvas, body_canvas)
    return combined.rotate(-rot_deg, resample=Image.Resampling.BICUBIC)


def draw_sticky_strands(board: Image.Image, center: tuple[float, float], side: float, axis: float,
                        tension: float, pull_mag: float) -> None:
    if tension <= 0.02:
        return
    overlay = Image.new("RGBA", board.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)
    ca, sa = math.cos(axis), math.sin(axis)
    edge_r = side * 0.30
    for idx, frac in enumerate([-0.28, -0.14, 0.0, 0.14, 0.28]):
        lateral = side * frac
        weight = 1.18 if idx == 2 else (0.96 if abs(idx - 2) == 1 else 0.78)
        tip_x = center[0] - ca * edge_r - sa * lateral
        tip_y = center[1] - sa * edge_r + ca * lateral
        anc_x = tip_x - ca * pull_mag * weight
        anc_y = tip_y - sa * pull_mag * weight
        dx, dy = tip_x - anc_x, tip_y - anc_y
        ln = math.hypot(dx, dy)
        if ln < 1:
            continue
        ux, uy = dx / ln, dy / ln
        nx, ny = -uy, ux
        end_w = max(2.0, (2.2 + 1.8 * tension) * weight * 1.15)
        mid_w = max(0.9, (1.2 + 2.4 * tension) * weight * 0.45)
        mx, my = (anc_x + tip_x) * 0.5, (anc_y + tip_y) * 0.5
        alpha_body = int(min(235, (115 + 130 * tension) * weight))
        # Hourglass polygon approximation
        pts = [
            (anc_x + nx * end_w, anc_y + ny * end_w),
            (mx + nx * mid_w, my + ny * mid_w),
            (tip_x + nx * end_w * 0.85, tip_y + ny * end_w * 0.85),
            (tip_x - nx * end_w * 0.85, tip_y - ny * end_w * 0.85),
            (mx - nx * mid_w, my - ny * mid_w),
            (anc_x - nx * end_w, anc_y - ny * end_w),
        ]
        draw.polygon(pts, fill=(255, 253, 247, alpha_body))
        draw.line((anc_x, anc_y, tip_x, tip_y), fill=(255, 255, 255, min(255, alpha_body + 30)), width=max(1, int(mid_w * 1.3)))
        r = max(2.2, (2.2 + 1.8 * tension) * weight)
        draw.ellipse((anc_x - r, anc_y - r, anc_x + r, anc_y + r), fill=(255, 249, 238, alpha_body))
    board.alpha_composite(overlay)


def draw_glints_and_puff(board: Image.Image, center: tuple[float, float], side: float, spread_t: float = 0.35) -> None:
    overlay = Image.new("RGBA", board.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)
    cx, cy = center
    # Air-cushion squash puff ring
    ring_r = side * (0.36 + 0.30 * spread_t)
    ring_a = int(210 * (1.0 - spread_t * 0.65))
    draw.ellipse((cx - ring_r, cy - ring_r, cx + ring_r, cy + ring_r),
                 outline=(255, 253, 245, ring_a), width=max(3, int(side * 0.048 * (1.0 - spread_t * 0.4))))
    # Dome compression gloss flare
    draw.ellipse((cx - side * 0.34, cy - side * 0.32, cx + side * 0.08, cy - side * 0.08),
                 fill=(255, 255, 255, int(135 * (1.0 - spread_t * 0.5))))
    # 6 joyful 4-point twinkle stars
    for i in range(6):
        ang = i * 2 * math.pi / 6 + 0.2
        rad = side * (0.48 + 0.18 * spread_t)
        sx = cx + math.cos(ang) * rad
        sy = cy + math.sin(ang) * rad
        sr = max(7.0, side * (0.14 if i % 2 == 0 else 0.10) * (1.0 - spread_t * 0.4))
        col = (255, 225, 116, 255) if i % 2 == 0 else (253, 248, 238, 255)
        pts = [
            (sx, sy - sr), (sx + sr * 0.32, sy - sr * 0.32),
            (sx + sr, sy), (sx + sr * 0.32, sy + sr * 0.32),
            (sx, sy + sr), (sx - sr * 0.32, sy + sr * 0.32),
            (sx - sr, sy), (sx - sr * 0.32, sy - sr * 0.32),
        ]
        draw.polygon(pts, fill=col, outline=(255, 255, 255, 255))
    board.alpha_composite(overlay)


def paste_grounded(board: Image.Image, img: Image.Image, cx: float, cy: float,
                   rise: float = 0.0, pressing: bool = False) -> None:
    x, y = int(round(cx - img.width / 2)), int(round(cy - img.height / 2))
    if pressing:
        dy, blur, alpha = 2, 2.0, 0.24
        dx = 0
    elif rise <= 0.1:
        dy, blur, alpha = 4, 3.0, 0.28
        dx = 0
    else:
        t = min(1.0, rise / 16.0)
        dx = int(round(5 * t))
        dy = int(round(4 + 12 * t))
        blur = 3.0 + 9.0 * t
        alpha = 0.27
    margin = int(math.ceil(blur * 3))
    sh = ImageOps.expand(tint_alpha(img, INK, alpha), margin).filter(ImageFilter.GaussianBlur(blur))
    board.alpha_composite(sh, (x - margin + dx, y - margin + dy))
    board.alpha_composite(img, (x, y))


def draw_recessed_slot(board: Image.Image, sticker: Image.Image, cx: float, cy: float) -> None:
    x, y = int(round(cx - sticker.width / 2)), int(round(cy - sticker.height / 2))
    dark = tint_alpha(sticker, "#9484A0", 0.45)
    light = tint_alpha(sticker, "#FFFFFF", 0.24)
    board.alpha_composite(dark, (x - 1, y - 1))
    board.alpha_composite(light, (x + 1, y + 1))


def load_sticker(rel: str, side: int) -> Image.Image:
    return Image.open(ASSETS / rel).convert("RGBA").resize((side, side), Image.Resampling.LANCZOS)


def build_base_ipad_canvas(scene_rel: str, dock_hex: str, hero_icon: Image.Image,
                           show_sheet: bool = True, selected_tools: bool = False) -> tuple[Image.Image, dict]:
    W, H = 1024, 768
    btn = 72
    rail_w = btn + 12
    dock_w = 174 if show_sheet else 0
    scenery_w = W - dock_w

    board = Image.new("RGBA", (W, H), "#" + dock_hex)
    scene = Image.open(ASSETS / scene_rel).convert("RGBA")
    board.alpha_composite(ImageOps.fit(scene, (scenery_w, H), Image.Resampling.LANCZOS))

    draw = ImageDraw.Draw(board)
    if show_sheet:
        # Glossy laminated vinyl sheet with studio sheen & spiral binder rings
        sheet_x = W - dock_w
        sheet_overlay = Image.new("RGBA", (dock_w, H), (0, 0, 0, 0))
        sdraw = ImageDraw.Draw(sheet_overlay)
        sdraw.polygon([(0, 0), (dock_w, 0), (dock_w, int(H * 0.34)), (0, int(H * 0.22))], fill=(255, 255, 255, 72))
        sdraw.polygon([(0, int(H * 0.48)), (dock_w, int(H * 0.60)), (dock_w, int(H * 0.78)), (0, int(H * 0.66))], fill=(255, 255, 255, 48))
        board.alpha_composite(sheet_overlay, (sheet_x, 0))
        draw.rectangle((sheet_x, 0, sheet_x + 4, H), fill=(255, 255, 255, 240))
        draw.rectangle((sheet_x + 4, 0, sheet_x + 6, H), fill=(205, 188, 184, 150))
        for i in range(12):
            ry = 32 + i * 62
            draw.rounded_rectangle((sheet_x - 6, ry, sheet_x + 10, ry + 7), radius=3, fill="#FFFFFF", outline="#6E7891", width=2)
        # Bottom pager dots
        for i in range(3):
            dx = sheet_x + dock_w / 2 + (i - 1) * 14
            draw.ellipse((dx - 4, H - 24, dx + 4, H - 16), fill=INK if i == 0 else "#8F9BB0")

    # Solid separated opaque cream left chrome rail (zero translucent bleed)
    draw.rectangle((0, 0, rail_w, H), fill=CREAM)
    draw.rectangle((rail_w, 0, rail_w + 2, H), fill=BORDER_WARM)

    def circle_btn(y: int, fill: str = CREAM, glyph: str = "home") -> None:
        cx, cy, r = rail_w // 2, y, 31
        draw.ellipse((cx - r, cy - r + 2, cx + r, cy + r + 2), fill="#C9B79C")
        draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=fill, outline=INK, width=2)
        if glyph == "home":
            draw.polygon([(cx, cy - 13), (cx + 13, cy - 1), (cx - 13, cy - 1)], fill=INK)
            draw.rectangle((cx - 9, cy - 1, cx + 9, cy + 12), fill=INK)
        elif glyph == "next":
            draw.line((cx - 5, cy - 10, cx + 6, cy, cx - 5, cy + 10), fill=INK, width=4)
        elif glyph == "undo":
            draw.arc((cx - 11, cy - 8, cx + 11, cy + 12), 190, 60, fill=INK, width=4)
            draw.polygon([(cx - 13, cy - 6), (cx - 5, cy - 12), (cx - 5, cy)], fill=INK)
        elif glyph == "crown":
            draw.polygon([(cx - 12, cy + 8), (cx - 14, cy - 6), (cx - 6, cy + 1), (cx, cy - 10),
                          (cx + 6, cy + 1), (cx + 14, cy - 6), (cx + 12, cy + 8)], fill="#FFFFFF")
        elif glyph == "turn":
            draw.arc((cx - 11, cy - 11, cx + 11, cy + 11), 210, 120, fill=INK, width=4)
        elif glyph == "size":
            draw.line((cx - 9, cy - 9, cx + 9, cy + 9), fill=INK, width=4)
        elif glyph == "restock":
            draw.rectangle((cx - 11, cy + 4, cx + 11, cy + 11), fill=INK)
            draw.polygon([(cx, cy + 4), (cx - 8, cy - 6), (cx + 8, cy - 6)], fill=INK)

    circle_btn(42, "#FFF3DC", "home")
    # Pictorial scene tile button
    draw.rounded_rectangle((11, 86, rail_w - 11, 146), radius=12, fill=CREAM, outline=INK, width=2)
    ic = hero_icon.resize((48, 48), Image.Resampling.LANCZOS)
    board.alpha_composite(ic, (rail_w // 2 - 24, 92))
    circle_btn(188, "#E7F3FE", "next")

    circle_btn(H - 124, "#FFF0D4", "undo")
    if selected_tools:
        circle_btn(H - 252, "#FBE7F1", "turn")
        circle_btn(H - 188, "#EAF6EA", "size")
        circle_btn(H - 52, "#FFE9DB", "restock")
    else:
        circle_btn(H - 52, "#F66FA4", "crown")

    # Compute slot positions on right sheet
    slots = [(W - dock_w / 2, 16 + (i + 0.5) * ((H - 84) / 4)) for i in range(4)]
    spread = (rail_w + 10, 10, W - dock_w - 10, H - 10)
    return board, dict(slots=slots, spread=spread, sheet_x=W - dock_w, dock_w=dock_w, rail_w=rail_w)


def stamp_host_badge(im: Image.Image, text: str) -> None:
    draw = ImageDraw.Draw(im)
    tw = len(text) * 8 + 26
    draw.rounded_rectangle((14, 14, 14 + tw, 44), radius=10, fill="#2E4057E6", outline="#FFE174", width=2)
    draw.text((27, 22), text, fill="#FFF9EC", font=FONT_TAG)


def render_frames() -> tuple[list[Image.Image], dict]:
    cat = json.loads((ASSETS / "catalog.json").read_text(encoding="utf8"))
    uni = next(b for b in cat["boards"] if b["id"] == "unicorn")
    st = {s["id"]: load_sticker(s["image"], 144) for s in uni["stickers"][:6]}
    # Board-scaled stickers
    pony_sheet = load_sticker("unicorn/pony.png", 142)
    pony_board = load_sticker("unicorn/pony.png", 188)
    pegasus_board = load_sticker("unicorn/pegasus.png", 174)
    baby_board = load_sticker("unicorn/unicorn.png", 168)
    rainbow_board = load_sticker("unicorn/rainbow.png", 136)

    frames = []
    crops = {}

    # === FRAME 1: PEEL CURL / LIFT / DYNAMIC SPLIT SHADOW ===
    b1, meta = build_base_ipad_canvas("unicorn/scene.png", uni["sheetColor"], pony_sheet)
    s0, s1, s2, s3 = meta["slots"]
    # Already placed rainbow & pegasus on meadow
    paste_grounded(b1, rainbow_board, 470, 145)
    paste_grounded(b1, pegasus_board, 635, 290)
    # Recessed slot for s0 (being peeled), s1 (placed), s2 (placed baby unicorn)
    draw_recessed_slot(b1, pony_sheet, *s0)
    draw_recessed_slot(b1, load_sticker("unicorn/pegasus.png", 142), *s1)
    paste_grounded(b1, load_sticker("unicorn/unicorn.png", 142), *s2)
    paste_grounded(b1, load_sticker("unicorn/rainbow.png", 142), *s3)
    # Active peel curl of Honey Unicorn at s0 -> pulled toward left
    curl_img = render_puffy_roll(pony_sheet, progress=0.56, axis=math.pi * 0.96, grip=0.35, pull_px=(-18, 2))
    curl_pos = (s0[0] - 28, s0[1] - 4)
    b1.alpha_composite(curl_img, (int(curl_pos[0] - curl_img.width / 2), int(curl_pos[1] - curl_img.height / 2)))
    crops["curl"] = b1.crop((int(curl_pos[0] - 115), int(curl_pos[1] - 105), int(curl_pos[0] + 105), int(curl_pos[1] + 105)))
    stamp_host_badge(b1, "HOST RENDER • 1. Peel Curl, Dynamic Shadow & Pearl Adhesive")
    frames.append(b1)

    # === FRAME 2: STICKY STRETCH & 5 GLISTENING ADHESIVE STRANDS ===
    b2, _ = build_base_ipad_canvas("unicorn/scene.png", uni["sheetColor"], pony_sheet)
    paste_grounded(b2, rainbow_board, 470, 145)
    paste_grounded(b2, pegasus_board, 635, 290)
    draw_recessed_slot(b2, pony_sheet, *s0)
    draw_recessed_slot(b2, load_sticker("unicorn/pegasus.png", 142), *s1)
    paste_grounded(b2, load_sticker("unicorn/unicorn.png", 142), *s2)
    paste_grounded(b2, load_sticker("unicorn/rainbow.png", 142), *s3)
    stretch_pos = (s0[0] - 78, s0[1] + 24)
    m2 = motion_metrics(0.78)
    draw_sticky_strands(b2, stretch_pos, 152, axis=math.pi * 0.90, tension=m2["tension"], pull_mag=44)
    stretch_img = render_puffy_roll(load_sticker("unicorn/pony.png", 156), progress=0.78, axis=math.pi * 0.90, grip=0.32, pull_px=(-32, 8))
    b2.alpha_composite(stretch_img, (int(stretch_pos[0] - stretch_img.width / 2), int(stretch_pos[1] - stretch_img.height / 2)))
    crops["stretch"] = b2.crop((int(stretch_pos[0] - 115), int(stretch_pos[1] - 105), int(stretch_pos[0] + 115), int(stretch_pos[1] + 105)))
    stamp_host_badge(b2, "HOST RENDER • 2. Sticky Stretch & 5 Adhesive Strands")
    frames.append(b2)

    # === FRAME 3: PRESS / SQUASH STICK + AIR-CUSHION PUFF RING ===
    b3, _ = build_base_ipad_canvas("unicorn/scene.png", uni["sheetColor"], pony_sheet, selected_tools=True)
    paste_grounded(b3, rainbow_board, 470, 145)
    paste_grounded(b3, pegasus_board, 635, 290)
    paste_grounded(b3, baby_board, 725, 535)
    draw_recessed_slot(b3, pony_sheet, *s0)
    draw_recessed_slot(b3, load_sticker("unicorn/pegasus.png", 142), *s1)
    draw_recessed_slot(b3, load_sticker("unicorn/unicorn.png", 142), *s2)
    paste_grounded(b3, load_sticker("unicorn/rainbow.png", 142), *s3)
    # Squashed Honey Unicorn on sunny meadow (1.16 x 0.825 foam cushion squash)
    sq_w, sq_h = int(round(pony_board.width * 1.16)), int(round(pony_board.height * 0.825))
    pony_squash = pony_board.resize((sq_w, sq_h), Image.Resampling.LANCZOS)
    sq_pos = (335, 515)
    paste_grounded(b3, pony_squash, *sq_pos, pressing=True)
    draw_glints_and_puff(b3, sq_pos, pony_board.width, spread_t=0.28)
    crops["squash"] = b3.crop((sq_pos[0] - 130, sq_pos[1] - 120, sq_pos[0] + 130, sq_pos[1] + 120))
    stamp_host_badge(b3, "HOST RENDER • 3. Press Squash-Stick, Air Puff & Glints")
    frames.append(b3)

    # === FRAME 4: PEEL BACK & RESTOCK TO SHEET ===
    b4, _ = build_base_ipad_canvas("unicorn/scene.png", uni["sheetColor"], pony_sheet)
    paste_grounded(b4, rainbow_board, 470, 145)
    paste_grounded(b4, pegasus_board, 635, 290)
    paste_grounded(b4, pony_board, 335, 515)
    draw_recessed_slot(b4, pony_sheet, *s0)
    draw_recessed_slot(b4, load_sticker("unicorn/pegasus.png", 142), *s1)
    draw_recessed_slot(b4, load_sticker("unicorn/unicorn.png", 142), *s2)
    paste_grounded(b4, load_sticker("unicorn/rainbow.png", 142), *s3)
    # Highlight slot s2 as illuminated golden-cream return target
    rdraw = ImageDraw.Draw(b4)
    rdraw.ellipse((s2[0] - 64, s2[1] - 64, s2[0] + 64, s2[1] + 64), fill=(255, 225, 116, 175), outline=INK, width=3)
    rdraw.polygon([(s2[0], s2[1] + 18), (s2[0] - 14, s2[1]), (s2[0] + 14, s2[1])], fill=INK)
    rdraw.rectangle((s2[0] - 5, s2[1] - 18, s2[0] + 5, s2[1] + 2), fill=INK)
    # Baby Unicorn peeling back toward the right sheet
    pb_pos = (760, 475)
    draw_sticky_strands(b4, pb_pos, 160, axis=0.15, tension=0.72, pull_mag=36)
    pb_curl = render_puffy_roll(baby_board, progress=0.62, axis=0.15, grip=0.33, pull_px=(24, -4))
    b4.alpha_composite(pb_curl, (int(pb_pos[0] - pb_curl.width / 2), int(pb_pos[1] - pb_curl.height / 2)))
    stamp_host_badge(b4, "HOST RENDER • 4. Peel Back & Restock to Sheet")
    frames.append(b4)

    return frames, crops


def build_composite_princess_sticker(studio: str = "sun-court", die_cut: bool = True) -> Image.Image:
    base = Image.open(ASSETS / f"stages/{studio}/base.png").convert("RGBA")
    # Exact layer stack from PuffyPrincessComposite: hair(4), dress(0), shoes(6), wand(8), necklace(10), crown(2)
    anchors = {
        4: (580, 309, 0.36, "sun-court/petal-braids.png"),
        0: (580, 548, 0.40, "sun-court/rose-gown.png"),
        6: (580, 708, 0.20, "sun-court/bow-slippers.png"),
        8: (745, 469, 0.26, "sun-court/tulip-wand.png"),
        10: (580, 411, 0.14, "sun-court/heart-pendant.png"),
        2: (580, 201, 0.18, "sun-court/sun-tiara.png"),
    }
    comp = Image.new("RGBA", (1200, 900), (0, 0, 0, 0))
    comp.alpha_composite(base.resize((1200, 900), Image.Resampling.LANCZOS))
    for slot in (4, 0, 6, 8, 10, 2):
        ax, ay, side_f, rel = anchors[slot]
        p = ASSETS / rel
        if p.exists():
            gim = Image.open(p).convert("RGBA")
            s = int(round(side_f * 900))
            gim = gim.resize((s, s), Image.Resampling.LANCZOS)
            comp.alpha_composite(gim, (int(round(ax - s / 2)), int(round(ay - s / 2))))
    cropped = comp.crop((280, 120, 920, 760)).resize((360, 360), Image.Resampling.LANCZOS)
    if not die_cut:
        return cropped
    # Unified thick crisp white vinyl die-cut border + 3D foam lip
    a = cropped.getchannel("A")
    rim_a = Image.new("L", cropped.size, 0)
    for i in range(20):
        ang = 2 * math.pi * i / 20
        sh = ImageChops.offset(a, int(round(math.cos(ang) * 9)), int(round(math.sin(ang) * 9)))
        rim_a = ImageChops.lighter(rim_a, sh)
    rim_a = rim_a.filter(ImageFilter.GaussianBlur(0.8)).point(lambda v: 255 if v > 80 else 0)
    out = Image.new("RGBA", cropped.size, (0, 0, 0, 0))
    lip = Image.new("RGBA", cropped.size, (194, 166, 212, 255))
    lip.putalpha(rim_a)
    out.alpha_composite(lip, (3, 5))
    white = Image.new("RGBA", cropped.size, (255, 255, 255, 255))
    white.putalpha(rim_a)
    out.alpha_composite(white)
    out.alpha_composite(cropped)
    return out


def render_princess_peel_macro() -> tuple[Image.Image, Image.Image, Image.Image]:
    princess_mannequin = build_composite_princess_sticker("sun-court", die_cut=False)
    princess_sticker = build_composite_princess_sticker("sun-court", die_cut=True)

    # Stage 1: Sun Court Dressing Room (3x6 glossy wardrobe sheet matching PuffyPrincessPlayLayout)
    d1, _ = build_base_ipad_canvas("stages/sun-court/dressing.png", "D1438B", load_sticker("sun-court/sun-tiara.png", 64), show_sheet=False)
    draw = ImageDraw.Draw(d1)
    sheet_w = 414
    sx = 1024 - sheet_w
    draw.rectangle((sx, 0, 1024, 768), fill="#DF488E")
    overlay = Image.new("RGBA", (sheet_w, 768), (0, 0, 0, 0))
    od = ImageDraw.Draw(overlay)
    od.polygon([(0, 0), (sheet_w, 0), (sheet_w, 260), (0, 140)], fill=(255, 255, 255, 65))
    d1.alpha_composite(overlay, (sx, 0))
    draw.rectangle((sx, 0, sx + 4, 768), fill="#FFFFFF")
    for i in range(12):
        draw.rounded_rectangle((sx - 6, 30 + i * 62, sx + 10, 37 + i * 62), radius=3, fill="#FFFFFF", outline="#8F2257", width=2)
    # Paste dressed princess in center of dressing column (zero die-cut rim while designing)
    paste_grounded(d1, princess_mannequin.resize((440, 440), Image.Resampling.LANCZOS), 345, 385)
    # Wardrobe stickers (3x6 = 18 big pieces)
    cat = json.loads((ASSETS / "catalog.json").read_text(encoding="utf8"))
    sc = next(b for b in cat["boards"] if b["id"] == "sun-court")
    wardrobe_paths = [s["image"] for s in sc["stickers"][:12]] + [f"stages/sun-court/wardrobe/{k}.png" for k in range(12, 18)]
    for idx, rel in enumerate(wardrobe_paths):
        col, row = idx % 3, idx // 3
        cx = sx + 82 + col * 124
        cy = 72 + row * 124
        gim = load_sticker(rel, 114)
        if idx in (0, 2, 4, 6, 8, 10):
            draw_recessed_slot(d1, gim, cx, cy)
        else:
            paste_grounded(d1, gim, cx, cy)
    stamp_host_badge(d1, "HOST RENDER • Princess Stage 1: Dress on Mannequin")

    # Stage 2: Whole Princess Sticker Peel Curl onto Princess Castle Scene
    d2, _ = build_base_ipad_canvas("princess/scene.png", "F9DFDC", load_sticker("princess/crown.png", 64), show_sheet=False)
    peel_w = 270
    px = 1024 - peel_w
    draw2 = ImageDraw.Draw(d2)
    draw2.rectangle((px, 0, 1024, 768), fill="#D83E92")
    draw2.rectangle((px, 0, px + 4, 768), fill="#FFFFFF")
    for i in range(12):
        draw2.rounded_rectangle((px - 6, 30 + i * 62, px + 10, 37 + i * 62), radius=3, fill="#FFFFFF", outline="#8F2257", width=2)
    p_dock = princess_sticker.resize((250, 250), Image.Resampling.LANCZOS)
    draw_recessed_slot(d2, p_dock, px + peel_w / 2, 384)
    peel_pos = (px - 10, 390)
    draw_sticky_strands(d2, peel_pos, 260, axis=math.pi * 0.94, tension=0.68, pull_mag=42)
    p_curl = render_puffy_roll(princess_sticker.resize((270, 270), Image.Resampling.LANCZOS), progress=0.58, axis=math.pi * 0.94, grip=0.33, pull_px=(-24, 2))
    d2.alpha_composite(p_curl, (int(peel_pos[0] - p_curl.width / 2), int(peel_pos[1] - p_curl.height / 2)))
    macro = d2.crop((int(peel_pos[0] - 180), int(peel_pos[1] - 175), int(peel_pos[0] + 190), int(peel_pos[1] + 175)))
    stamp_host_badge(d2, "HOST RENDER • Princess Stage 2: Peel Whole Princess onto Scene")
    return d1, d2, macro


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    frames, crops = render_frames()
    names = ["puffy-f1-curl.png", "puffy-f2-stretch.png", "puffy-f3-squash.png", "puffy-f4-peelback.png"]
    for fn, im in zip(names, frames):
        im.save(OUT / fn, "PNG", optimize=True)
        print(f"Wrote {fn}")

    d1, d2, princess_macro = render_princess_peel_macro()

    # Build 4-panel contact sheet + 2.5x macro detail strip
    pw, ph = 640, 480
    macro_h = 220
    sheet_w = 24 + pw * 2 + 20 + 24
    sheet_h = 84 + ph * 2 + 20 + 44 + macro_h + 24
    sheet = Image.new("RGB", (sheet_w, sheet_h), CREAM)
    sdraw = ImageDraw.Draw(sheet)
    sdraw.text((24, 18), "GLIMMIE PUFFY STICKERS — PEEL / STRETCH / SQUASH / PEEL-BACK (HOST RENDER)", fill=INK, font=FONT_TITLE)
    sdraw.text((24, 48), "HOST RENDER (Not an iOS device screenshot) • Mirrors PuffyStickerMotion + PuffyPeelProfile + PuffyBookLayout @ 1024x768", fill="#5E6E85", font=FONT_SUB)

    coords = [(24, 84), (24 + pw + 20, 84), (24, 84 + ph + 20), (24 + pw + 20, 84 + ph + 20)]
    for (x, y), im in zip(coords, frames):
        thumb = im.convert("RGB").resize((pw, ph), Image.Resampling.LANCZOS)
        sheet.paste(thumb, (x, y))
        sdraw.rectangle((x - 1, y - 1, x + pw, y + ph), outline=INK, width=2)

    my = 84 + ph * 2 + 34
    sdraw.text((24, my), "2.5x HOST-RENDERED PHYSICS & FOAM GLOSS MACRO CROPS:", fill=INK, font=FONT_CAP)
    my += 26
    macro_items = [
        ("A. Curl + Split Shadow + Pearl Back", crops["curl"]),
        ("B. 5 Sticky Stretch Strands", crops["stretch"]),
        ("C. Foam Squash + Air Puff + Glints", crops["squash"]),
        ("D. Princess Whole-Sticker Peel", princess_macro),
    ]
    mw = (sheet_w - 48 - 36) // 4
    for i, (cap, crop_im) in enumerate(macro_items):
        mx = 24 + i * (mw + 12)
        c = crop_im.convert("RGB").resize((mw, macro_h), Image.Resampling.LANCZOS)
        sheet.paste(c, (mx, my))
        sdraw.rectangle((mx - 1, my - 1, mx + mw, my + macro_h), outline=INK, width=2)
        sdraw.rounded_rectangle((mx + 6, my + 6, mx + mw - 6, my + 28), radius=6, fill="#2E4057E0")
        sdraw.text((mx + 12, my + 10), cap, fill="#FFF9EC", font=FONT_TAG)

    seq_path = OUT / "puffy-peel-sequence-host-render.png"
    sheet.save(seq_path, "PNG", optimize=True)
    print(f"Wrote {seq_path.relative_to(ROOT)} ({sheet.size})")

    # Build animated GIF demonstrating continuous curl -> stretch -> pop -> squash -> peel back
    gif_frames = []
    cat = json.loads((ASSETS / "catalog.json").read_text(encoding="utf8"))
    uni = next(b for b in cat["boards"] if b["id"] == "unicorn")
    pony_sheet = load_sticker("unicorn/pony.png", 142)
    pony_board = load_sticker("unicorn/pony.png", 188)
    s0 = (1024 - 174 / 2, 16 + 0.5 * ((768 - 84) / 4))
    timeline = [
        ("curl", 0.30, (s0[0] - 8, s0[1] - 2)),
        ("curl", 0.52, (s0[0] - 24, s0[1] - 4)),
        ("stretch", 0.72, (s0[0] - 58, s0[1] + 14)),
        ("stretch", 0.86, (s0[0] - 96, s0[1] + 36)),
        ("carry", 1.0, (610, 355)),
        ("carry", 1.0, (440, 445)),
        ("squash", 0.0, (335, 515)),
        ("squash", 0.4, (335, 515)),
        ("seated", 1.0, (335, 515)),
        ("peelback", 0.55, (420, 480)),
        ("peelback", 0.78, (640, 370)),
        ("seated_sheet", 0.0, s0),
    ]
    for kind, prog, pos in timeline:
        fr, meta = build_base_ipad_canvas("unicorn/scene.png", uni["sheetColor"], pony_sheet)
        paste_grounded(fr, load_sticker("unicorn/rainbow.png", 136), 470, 145)
        paste_grounded(fr, load_sticker("unicorn/pegasus.png", 174), 635, 290)
        paste_grounded(fr, load_sticker("unicorn/pegasus.png", 142), *meta["slots"][1])
        paste_grounded(fr, load_sticker("unicorn/unicorn.png", 142), *meta["slots"][2])
        paste_grounded(fr, load_sticker("unicorn/rainbow.png", 142), *meta["slots"][3])
        if kind == "seated_sheet":
            paste_grounded(fr, pony_sheet, *s0)
        else:
            draw_recessed_slot(fr, pony_sheet, *s0)
        if kind in ("curl", "stretch"):
            m = motion_metrics(prog)
            draw_sticky_strands(fr, pos, 150, math.pi * 0.92, m["tension"], 38)
            ci = render_puffy_roll(pony_sheet, prog, math.pi * 0.92, 0.34, (-20, 4))
            fr.alpha_composite(ci, (int(pos[0] - ci.width / 2), int(pos[1] - ci.height / 2)))
        elif kind == "carry":
            elev = pony_board.rotate(6, resample=Image.Resampling.BICUBIC)
            paste_grounded(fr, elev, pos[0], pos[1], rise=15.0)
        elif kind == "squash":
            t = prog
            wave = math.cos(t * math.pi * 3) * ((1 - t) ** 2)
            sw = int(round(pony_board.width * (1 + 0.16 * wave)))
            sh = int(round(pony_board.height * (1 - 0.175 * wave)))
            paste_grounded(fr, pony_board.resize((sw, sh), Image.Resampling.LANCZOS), *pos, pressing=t < 0.2)
            draw_glints_and_puff(fr, pos, pony_board.width, spread_t=0.25 + t * 0.7)
        elif kind == "seated":
            paste_grounded(fr, pony_board, *pos)
        elif kind == "peelback":
            m = motion_metrics(prog)
            draw_sticky_strands(fr, pos, 174, 0.2, m["tension"], 34)
            ci = render_puffy_roll(pony_board, prog, 0.2, 0.34, (22, -4))
            fr.alpha_composite(ci, (int(pos[0] - ci.width / 2), int(pos[1] - ci.height / 2)))
        stamp_host_badge(fr, f"HOST RENDER • {kind.upper()}")
        gif_frames.append(fr.convert("RGB").resize((640, 480), Image.Resampling.LANCZOS))
    gif_path = OUT / "puffy-peel-sequence-host-render.gif"
    gif_frames[0].save(gif_path, save_all=True, append_images=gif_frames[1:], duration=240, loop=0)
    print(f"Wrote {gif_path.relative_to(ROOT)}")

    # Build Unicorn + Princess Two-Stage Showcase
    u1, u1_meta = build_base_ipad_canvas("unicorn/scene.png", "E3E8F8", pony_sheet)
    paste_grounded(u1, load_sticker("unicorn/rainbow.png", 145), 480, 140)
    paste_grounded(u1, pony_board, 320, 495)
    paste_grounded(u1, load_sticker("unicorn/pegasus.png", 174), 615, 290)
    paste_grounded(u1, load_sticker("unicorn/unicorn.png", 168), 695, 515)
    for slot_pt, rel, placed in zip(
        u1_meta["slots"],
        ["unicorn/pony.png", "unicorn/pegasus.png", "unicorn/unicorn.png", "unicorn/cloud.png"],
        [True, True, True, False],
    ):
        gim = load_sticker(rel, 142)
        if placed:
            draw_recessed_slot(u1, gim, *slot_pt)
        else:
            paste_grounded(u1, gim, *slot_pt)
    stamp_host_badge(u1, "HOST RENDER • Upgraded Unicorn Meadow + 3D Glossy Vinyl")

    u2, u2_meta = build_base_ipad_canvas("unicorn-cloud/scene.png", "E1E3F1", load_sticker("unicorn-cloud/sunbeam-unicorn.png", 64))
    paste_grounded(u2, load_sticker("unicorn-cloud/sunbeam-unicorn.png", 185), 350, 505)
    paste_grounded(u2, load_sticker("unicorn-cloud/sleepy-unicorn.png", 175), 625, 540)
    paste_grounded(u2, load_sticker("unicorn-cloud/puff-cloud.png", 132), 480, 185)
    for slot_pt, rel, placed in zip(
        u2_meta["slots"],
        ["unicorn-cloud/sunbeam-unicorn.png", "unicorn-cloud/sleepy-unicorn.png", "unicorn-cloud/cloud-sheep.png", "unicorn-cloud/golden-horseshoe.png"],
        [True, True, False, False],
    ):
        gim = load_sticker(rel, 142)
        if placed:
            draw_recessed_slot(u2, gim, *slot_pt)
        else:
            paste_grounded(u2, gim, *slot_pt)
    stamp_host_badge(u2, "HOST RENDER • Upgraded Unicorn Cloud Pasture + Redrawn Unicorns")

    show = Image.new("RGB", (24 + pw * 2 + 20 + 24, 84 + ph * 2 + 20 + 24), CREAM)
    shd = ImageDraw.Draw(show)
    shd.text((24, 18), "GLIMMIE PUFFY OVERHAUL — UNICORN BOARDS & PRINCESS TWO-STAGE SHOWCASE (HOST RENDER)", fill=INK, font=FONT_TITLE)
    shd.text((24, 48), "HOST RENDER (Not an iOS device screenshot) • Upgraded Bluey Storybook Boards, Redrawn Unicorns & Whole-Princess Peel", fill="#5E6E85", font=FONT_SUB)
    for (x, y), im in zip(coords, [u1, u2, d1, d2]):
        show.paste(im.convert("RGB").resize((pw, ph), Image.Resampling.LANCZOS), (x, y))
        shd.rectangle((x - 1, y - 1, x + pw, y + ph), outline=INK, width=2)
    up_path = OUT / "puffy-unicorn-princess-host-render.png"
    show.save(up_path, "PNG", optimize=True)
    print(f"Wrote {up_path.relative_to(ROOT)} ({show.size})")


if __name__ == "__main__":
    main()
