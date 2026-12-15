"""Render high-res Two-Stage Puffy Princess Studio IRL proof sheet (iPad + iPhone SE).

Uses 100% actual production PNG assets in App/Resources/Games/PuffyContent and exact
Swift geometry equations from PuffyPrincessPlayGeometry.swift & PuffyStickerMotion.swift.
Outputs:
  docs/art/proof/native-aaa-puffy-irl-dense/puffy-two-stage-irl-proof.jpg
"""
import hashlib
import json
import math
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "App/Resources/Games/PuffyContent"
OUT = ROOT / "docs/art/proof/native-aaa-puffy-irl-dense/puffy-two-stage-irl-proof.jpg"
SIZES = ((1024, 768), (667, 375))


def font(n):
    for p in (
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
        "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf",
        "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
    ):
        if Path(p).exists():
            return ImageFont.truetype(p, n)
    return ImageFont.load_default()


def font_reg(n):
    for p in (
        "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
        "/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf",
    ):
        if Path(p).exists():
            return ImageFont.truetype(p, n)
    return ImageFont.load_default()


def png(path):
    with Image.open(path) as im:
        return im.convert("RGBA")


def stage_art(studio, name):
    return png(ART / "stages" / studio / f"{name}.png")


def garment_path(boards, studio, k):
    if k >= 12:
        return ART / "stages" / studio / "wardrobe" / f"{k}.png"
    cat = "sun-court" if studio == "rose-court" else studio
    return ART / boards[cat]["stickers"][k]["image"]


def stamp(dst, src, cx, cy, side, shadow=False):
    s = max(1, int(round(side)))
    im = src.resize((s, s), Image.Resampling.LANCZOS)
    x, y = int(round(cx - s / 2)), int(round(cy - s / 2))
    if shadow:
        a = im.getchannel("A")
        sh = Image.new("RGBA", (s, s), (35, 16, 48, 0))
        sh.putalpha(a.filter(ImageFilter.GaussianBlur(max(2, s * 0.022))).point(lambda p: int(p * 0.34)))
        dst.alpha_composite(sh, (x + max(1, int(s * 0.012)), y + max(2, int(s * 0.024))))
    dst.alpha_composite(im, (x, y))


def silhouette_tint(src, color=(217, 203, 224), alpha_scale=0.38):
    a = src.getchannel("A").point(lambda p: int(p * alpha_scale))
    out = Image.new("RGBA", src.size, (*color, 0))
    out.putalpha(a)
    return out


def compose_princess(boards, studio, outfit, die_cut=True):
    """Exact replica of PuffyPrincessComposite.image(studio:wearing:dieCut:)."""
    base = stage_art(studio, "base")
    by_slot = {(k // 2 if k < 12 else k - 12): k for k in outfit}
    for slot in (2, 0, 3, 4, 5, 1):
        if slot not in by_slot:
            continue
        k = by_slot[slot]
        anchor = boards["sun-court"]["stickers"][slot * 2]
        stamp(base, png(garment_path(boards, studio, k)),
              anchor["x"] * 1800, anchor["y"] * 1350, anchor["side"] * 1350)
    raw = base.crop((420, 180, 1380, 1140))  # 960x960
    if not die_cut:
        return raw

    # Unified thick crisp pure-white vinyl die-cut + 3D foam lip + glossy dome sheen
    w, h = raw.size
    alpha = raw.getchannel("A")
    radius = 21  # matches 14pt @ 1.5x scale in PuffyPrincessComposite.vinylDieCut!
    steps = 18
    dilated = Image.new("L", (w, h), 0)
    for i in range(steps):
        ang = 2.0 * math.pi * i / steps
        dx = int(round(math.cos(ang) * radius))
        dy = int(round(math.sin(ang) * radius))
        shifted = ImageChops.offset(alpha, dx, dy)
        dilated = ImageChops.lighter(dilated, shifted)
    dilated = dilated.filter(ImageFilter.GaussianBlur(1.4)).point(lambda p: 255 if p > 80 else int(p * 3))
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    # 1. 3D vinyl foam side lip
    lip_a = Image.new("L", (w, h), 0)
    lip_a.paste(dilated, (5, 8))
    lip = Image.new("RGBA", (w, h), (184, 148, 194, 0))
    lip.putalpha(lip_a)
    out.alpha_composite(lip)
    # 2. Pure crisp white vinyl die-cut
    white = Image.new("RGBA", (w, h), (255, 255, 255, 0))
    white.putalpha(dilated)
    out.alpha_composite(white)
    # 3. Unified dressed princess
    out.alpha_composite(raw)
    # 4. Glossy upper-left vinyl dome highlight clipped to raw alpha
    sheen = Image.new("L", (w, h), 0)
    sd = ImageDraw.Draw(sheen)
    sd.ellipse((w * 0.22, h * 0.08, w * 0.72, h * 0.44), fill=72)
    sd.arc((w * 0.26, h * 0.12, w * 0.74, h * 0.62), 198, 252, fill=190, width=10)
    sheen = ImageChops.multiply(sheen.filter(ImageFilter.GaussianBlur(8)), alpha)
    glint = Image.new("RGBA", (w, h), (255, 255, 255, 0))
    glint.putalpha(sheen)
    out.alpha_composite(glint)
    return out


# Exact Python mirror of PuffyPrincessPlayLayout
class Layout:
    def __init__(self, w, h, has_stock=True):
        self.w, self.h = float(w), float(h)
        self.has_stock = has_stock
        self.tool = min(62.0, max(44.0, math.floor(self.h / 9.0)))
        self.rail = self.tool + 14.0
        self.dock = min(self.w * 0.43, max(206.0, self.h * 0.54))
        self.cols, self.rows = 3, 6
        self.gap = 6.0 if self.dock >= 300 else 4.0
        pad_x = 18.0 if self.dock >= 300 else 12.0
        pad_y = 20.0 if self.h >= 500 else 14.0
        self.wardrobe_side = math.floor(min((self.dock - pad_x - self.gap * 2) / 3.0,
                                            (self.h - pad_y - self.gap * 5) / 6.0))
        self.sheet_rect = (self.w - self.dock, 0.0, self.dock, self.h)
        self.wardrobe_cx = self.w - self.dock / 2.0
        self.wardrobe_cy = self.h * 0.50
        self.grid_h = 6 * self.wardrobe_side + 5 * self.gap
        self.wardrobe_top = self.wardrobe_cy - self.grid_h / 2.0

        # Dressing region & full-height panel
        rx, rw = self.rail, max(1.0, self.w - self.rail - self.dock)
        self.dressing_region = (rx, 0.0, rw, self.h)
        ph = max(self.h, rw * 0.75)
        pw = ph * 4.0 / 3.0
        focus_x = 0.555 if rw < pw * 0.65 else 0.515
        desired_min_x = (rx + rw / 2.0) - focus_x * pw
        clamped_min_x = min(rx, max(rx + rw - pw, desired_min_x))
        self.panel = (clamped_min_x, self.h / 2.0 - ph / 2.0, pw, ph)

        # Place mode
        peel_w = min(self.w * 0.31, max(144.0, self.h * 0.37))
        self.peel_dock_w = peel_w if has_stock else 0.0
        self.stock_x = self.w - peel_w / 2.0
        self.stock_y = self.h * 0.50
        self.stock_side = min(peel_w * 0.94, self.h * 0.66)
        bw = max(self.w, self.h * 4.0 / 3.0)
        bh = bw * 0.75
        self.stage_backdrop = (self.w / 2.0 - bw / 2.0, self.h / 2.0 - bh / 2.0, bw, bh)
        right_res = self.peel_dock_w + 6.0 if self.peel_dock_w > 0 else 6.0
        self.stage_area = (self.rail + 6.0, 6.0, max(1.0, self.w - self.rail - right_res - 6.0), max(1.0, self.h - 12.0))
        self.seated_side = min(self.stage_area[2], self.stage_area[3]) * 0.52

    def wardrobe_slot(self, idx):
        r, c = divmod(idx, 3)
        cell = self.wardrobe_side + self.gap
        return (self.wardrobe_cx + (c - 1.0) * cell, self.wardrobe_top + self.wardrobe_side / 2.0 + r * cell)

    def project(self, rect):
        px, py, pw, ph = self.panel
        rx, ry, rw, rh = rect
        return (px + rx / 1200.0 * pw, py + ry / 900.0 * ph, rw / 1200.0 * pw, rh / 900.0 * ph)

    def stage_point(self, u, v):
        sx, sy, sw, sh = self.stage_area
        return (sx + u * sw, sy + v * sh)


def motion_vertices(progress=0.58, grip=0.42, pull_w=0.12):
    """Exact mirror of PuffyStickerMotion.swift cylindrical peel math."""
    p = max(0.0, min(1.0, progress))
    reveal = p * p * (3.0 - 2.0 * p)
    height = math.sin(math.pi * p)
    t = max(0.0, min(1.0, (p - 0.55) / 0.45))
    tension = 4.0 * t * (1.0 - t)
    front = 0.48 - 0.68 * reveal
    angle = height * 2.36
    roll = 0.21
    edges = [-0.72 + i * 1.44 / 22.0 for i in range(23)]
    feats = [front, front + roll]
    if angle > math.pi / 2.0:
        feats.append(front + roll * (math.pi / 2.0) / angle)
    for fe in feats:
        if -0.72 <= fe <= 0.72:
            edges = [e for e in edges if not (abs(e - fe) < 1e-4 and abs(e) < 0.7199)]
            edges.append(fe)
    edges.sort()

    def projected(x):
        dist = x - front
        if dist <= 0 or angle <= 0.001:
            return x
        arc = min(dist, roll)
        return front + math.sin(angle * arc / roll) * roll / angle + max(0.0, dist - roll) * math.cos(angle)

    def surface(x):
        behind = max(0.0, min(1.0, (front - x) / 0.38))
        pinned = behind * (1.0 - max(0.0, min(1.0, (p - 0.55) / 0.40)))
        crest = front + roll / angle if angle > math.pi / 2.0 else projected(grip)
        shift = max(0.0, grip - crest)
        stretch = tension * max(0.0, grip - x) * 0.10
        along = projected(x) + (1.0 - pinned) * (shift - stretch) - pinned * pull_w
        return (along, 0.0)

    return [(x, *surface(x)) for x in edges], tension


def render_curled(image, side, progress=0.58):
    """Exact mirror of upgraded PuffyRoll cylindrical curl with glossy bend ridge & pearl underside."""
    vertices, tension = motion_vertices(progress=progress)
    w = int(round(side * 2))
    d = int(round(w * 1.6))
    im = image.resize((w, w), Image.Resampling.LANCZOS).transpose(Image.Transpose.ROTATE_180)
    # Bright glossy pearl-vinyl adhesive underside
    back = Image.new("RGBA", (w, w), (235, 224, 240, 0))
    back.putalpha(im.getchannel("A"))
    result = Image.new("RGBA", (d, d), (0, 0, 0, 0))
    for (u, a, ay), (v, b, by) in zip(vertices, vertices[1:]):
        slope = (b - a) / (v - u)
        if abs(slope) <= 0.002:
            continue
        x0 = max(0, math.floor(d / 2 + min(a, b) * w - 0.7))
        x1 = min(d, math.ceil(d / 2 + max(a, b) * w + 0.7))
        if x1 <= x0:
            continue
        ox = (x0 - d / 2 - a * w) / slope + u * w + w / 2
        shear = (by - ay) / (v - u)
        oy = (w - d) / 2 - ay * w - shear * (ox - w / 2 - u * w)
        sample = (back if slope < 0 else im).transform(
            (x1 - x0, d), Image.Transform.AFFINE,
            (1.0 / slope, 0, ox, -shear / slope, 1, oy), Image.Resampling.BICUBIC
        )
        crease_glow = max(0.0, 1.0 - slope) if slope >= 0 else 0.0
        if slope < 0:
            light = 0.22 + 0.14 * abs(slope)
        elif crease_glow > 0.35:
            light = 0.42 * crease_glow
        else:
            light = max(-0.08, 0.24 * crease_glow)
        ch = sample.split()
        sample = Image.merge("RGBA", tuple(c.point(lambda n: int(round(max(0, min(255, n + 255 * light))))) for c in ch[:3]) + (ch[3],))
        result.alpha_composite(sample, (x0, 0))
    curled = result.transpose(Image.Transpose.ROTATE_180).resize((int(round(d / 2)), int(round(d / 2))), Image.Resampling.LANCZOS)
    return curled, tension


def draw_glossy_backing(dst, rect, top_col, bot_col):
    """Render the glossy laminated vinyl sticker sheet backing with diagonal shine & spiral spine."""
    x, y, w, h = [int(round(v)) for v in rect]
    sheet = Image.new("RGBA", (w, h))
    px = sheet.load()
    for yy in range(h):
        ty = yy / max(1, h - 1)
        for xx in range(w):
            tx = xx / max(1, w - 1)
            t = 0.55 * ty + 0.45 * tx
            r = int(top_col[0] + (bot_col[0] - top_col[0]) * t)
            g = int(top_col[1] + (bot_col[1] - top_col[1]) * t)
            b = int(top_col[2] + (bot_col[2] - top_col[2]) * t)
            # Diagonal laminated gloss sheen bands
            diag = tx * 0.72 + ty * 0.28
            boost = 0.0
            if diag < 0.28:
                boost = (0.28 - diag) * 0.75
            elif 0.54 < diag < 0.70:
                boost = math.sin((diag - 0.54) / 0.16 * math.pi) * 0.18
            r = min(255, int(r + (255 - r) * boost))
            g = min(255, int(g + (255 - g) * boost))
            b = min(255, int(b + (255 - b) * boost))
            px[xx, yy] = (r, g, b, 255)
    # Soft drop shadow on left seam
    sh = Image.new("RGBA", (14, h), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sh)
    for i in range(14):
        sd.line([(i, 0), (i, h)], fill=(25, 10, 40, int(68 * (i / 14.0) ** 2)))
    dst.alpha_composite(sh, (max(0, x - 14), y))
    dst.alpha_composite(sheet, (x, y))
    draw = ImageDraw.Draw(dst)
    # Crisp white vinyl spine edge + storybook spiral binding rings
    draw.rectangle((x, y, x + 4, y + h), fill=(255, 255, 255, 240))
    step = max(24, h // 12)
    for ry in range(step // 2, h, step):
        draw.rounded_rectangle((x - 7, y + ry - 3, x + 9, y + ry + 3), radius=3,
                               fill=(255, 255, 255, 255), outline=(bot_col[0], bot_col[1], bot_col[2], 220), width=2)


def draw_tool_rail(dst, layout, icons):
    """Separated slim cream control rail on the far left edge."""
    rw, rh = int(round(layout.rail)), int(round(layout.h))
    rail = Image.new("RGBA", (rw, rh), (255, 247, 234, 236))
    dst.alpha_composite(rail, (0, 0))
    draw = ImageDraw.Draw(dst)
    draw.rectangle((rw - 2, 0, rw, rh), fill=(255, 255, 255, 230))
    side = int(round(layout.tool))
    cx = rw // 2
    for idx, kind in enumerate(icons):
        cy = 8 + side // 2 + idx * (side + (3 if rh < 420 else 6))
        r = side // 2
        if kind == "go":
            draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(255, 114, 146, 255), outline=(255, 255, 255, 255), width=3)
            draw.rounded_rectangle((cx - 10, cy - 8, cx + 10, cy + 8), radius=3, fill=(255, 232, 102, 255))
            draw.polygon([(cx - 2, cy - 4), (cx + 6, cy), (cx - 2, cy + 4)], fill=(216, 62, 146, 255))
            continue
        draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(255, 250, 240, 255), outline=(46, 64, 87, 255), width=2)
        if kind == "back":
            draw.line([(cx + 5, cy - 9), (cx - 6, cy), (cx + 5, cy + 9)], fill=(46, 64, 87, 255), width=3)
        elif kind == "doll":
            draw.ellipse((cx - 6, cy - 11, cx + 6, cy + 1), fill=(46, 64, 87, 255))
            draw.chord((cx - 11, cy + 1, cx + 11, cy + 17), 180, 360, fill=(46, 64, 87, 255))
        elif kind == "dress":
            draw.polygon([(cx - 6, cy - 9), (cx + 6, cy - 9), (cx + 12, cy + 10), (cx - 12, cy + 10)], fill=(216, 62, 146, 255))
        elif kind == "map":
            draw.rounded_rectangle((cx - 11, cy - 8, cx + 11, cy + 8), radius=3, outline=(46, 64, 87, 255), width=2)
            draw.ellipse((cx - 3, cy - 3, cx + 3, cy + 3), fill=(216, 62, 146, 255))
        elif kind == "resize":
            draw.line([(cx - 8, cy - 8), (cx + 8, cy + 8)], fill=(46, 64, 87, 255), width=3)
            draw.line([(cx - 8, cy - 8), (cx - 2, cy - 8)], fill=(46, 64, 87, 255), width=3)
            draw.line([(cx - 8, cy - 8), (cx - 8, cy - 2)], fill=(46, 64, 87, 255), width=3)
            draw.line([(cx + 8, cy + 8), (cx + 2, cy + 8)], fill=(46, 64, 87, 255), width=3)
            draw.line([(cx + 8, cy + 8), (cx + 8, cy + 2)], fill=(46, 64, 87, 255), width=3)
        elif kind == "turn":
            draw.arc((cx - 9, cy - 9, cx + 9, cy + 9), 30, 310, fill=(46, 64, 87, 255), width=3)
            draw.polygon([(cx + 9, cy - 8), (cx + 11, cy - 1), (cx + 3, cy - 2)], fill=(46, 64, 87, 255))
        elif kind == "undo":
            draw.arc((cx - 9, cy - 7, cx + 9, cy + 9), 200, 70, fill=(46, 64, 87, 255), width=3)
            draw.polygon([(cx - 11, cy - 2), (cx - 4, cy - 8), (cx - 3, cy + 1)], fill=(46, 64, 87, 255))


def draw_sparkles(dst, cx, cy, side):
    draw = ImageDraw.Draw(dst)
    for idx in range(6):
        ang = idx * math.tau / 6.0 + 0.25
        rad = side * (0.48 if idx % 2 == 0 else 0.40)
        sx, sy = cx + math.cos(ang) * rad, cy + math.sin(ang) * rad
        sz = side * (0.09 if idx % 2 == 0 else 0.06)
        pts = []
        for k in range(8):
            a = k * math.pi / 4.0
            rr = sz if k % 2 == 0 else sz * 0.34
            pts.append((sx + math.cos(a) * rr, sy + math.sin(a) * rr))
        col = (255, 232, 102, 245) if idx % 2 == 0 else (255, 255, 255, 245)
        draw.polygon(pts, fill=col, outline=(255, 255, 255, 255))


def render_frame(boards, w, h, state, art_pack):
    rose_full, rose_half, sun_full, moon_full, rose_body_full, rose_body_half = art_pack
    has_stock = state == "peel"
    g = Layout(w, h, has_stock=has_stock)
    out = Image.new("RGBA", (w, h), (180, 42, 118, 255))

    if state in ("dress", "return"):
        # 1. Full-height zero-margin Royal Dressing Chamber clipped cleanly to dressingRegion
        bg = stage_art("rose-court", "dressing")
        px, py, pw, ph = g.panel
        bg_resized = bg.resize((int(round(pw)), int(round(ph))), Image.Resampling.LANCZOS)
        rx, ry, rw, rh = [int(round(v)) for v in g.dressing_region]
        crop_x0 = rx - int(round(px))
        crop_y0 = ry - int(round(py))
        cropped = bg_resized.crop((crop_x0, crop_y0, crop_x0 + rw, crop_y0 + rh))
        out.alpha_composite(cropped, (rx, ry))

        # 2. Full-height heroic Princess Mannequin!
        ax, ay, aw, ah = g.project((280, 120, 640, 640))
        doll = rose_body_half if state == "dress" else rose_body_full
        stamp(out, doll, ax + aw / 2, ay + ah / 2, aw, shadow=True)

        # 3. Dense Glossy Vinyl Puffy Sticker Sheet on the right (18 BIG stickers, ZERO cream boxes!)
        draw_glossy_backing(out, g.sheet_rect, (218, 62, 146), (156, 36, 112))
        worn = {12, 14, 15} if state == "dress" else {12, 13, 14, 15, 16, 17}
        peeling_id = 13 if state == "dress" else None
        for idx in range(18):
            sx, sy = g.wardrobe_slot(idx)
            im = png(garment_path(boards, "rose-court", idx))
            if idx in worn or idx == peeling_id:
                stamp(out, silhouette_tint(im, (255, 224, 245), 0.36), sx, sy, g.wardrobe_side * 0.96, shadow=False)
            else:
                stamp(out, im, sx, sy, g.wardrobe_side * 0.98, shadow=True)

        if state == "dress":
            # Show the tiara actively peeling with 3D curl + warm golden snap-zone halo on the princess's head!
            tx = px + (580 / 1200.0) * pw
            ty = py + (201 / 900.0) * ph
            tr = (0.18 * ph) * 0.39
            halo = Image.new("RGBA", (w, h), (0, 0, 0, 0))
            hd = ImageDraw.Draw(halo)
            hd.ellipse((tx - tr, ty - tr, tx + tr, ty + tr), fill=(255, 224, 102, 62), outline=(255, 232, 102, 245), width=4)
            out.alpha_composite(halo)
            # Curled tiara lifting from slot 13
            sx, sy = g.wardrobe_slot(13)
            tiara = png(garment_path(boards, "rose-court", 13))
            curled_t, _ = render_curled(tiara, g.wardrobe_side * 1.15, progress=0.56)
            stamp(out, curled_t, sx - g.wardrobe_side * 0.14, sy - g.wardrobe_side * 0.06, curled_t.width, shadow=True)
        else:
            # Sparkle glints celebrating returned full princess ready for redesign!
            draw_sparkles(out, ax + aw / 2, ay + ah * 0.44, aw * 0.62)

        draw_tool_rail(out, g, ["back", "doll", "go", "undo"])
        return out

    # PLACE STAGE: Full-bleed panoramic scene board (ZERO pink margins!)
    dest = {
        "peel": "sun-court",
        "castle": "sun-court",
        "moon-castle": "moon-court",
        "forest": "fern-brook",
        "salon": "bonbon-salon",
    }[state]
    plate = stage_art(dest, "stage") if dest in ("sun-court", "moon-court") else png(ART / boards[dest]["scene"])
    bx, by, bw, bh = g.stage_backdrop
    plate_im = plate.resize((int(round(bw)), int(round(bh))), Image.Resampling.LANCZOS)
    out.alpha_composite(plate_im, (int(round(bx)), int(round(by))))

    if state == "peel":
        # Glossy vinyl peel-off sheet on the right edge + DRAMATIC 3D mid-peel whole princess sticker!
        peel_rect = (w - g.peel_dock_w, 0, g.peel_dock_w, h)
        draw_glossy_backing(out, peel_rect, (218, 62, 146), (156, 36, 112))
        # Recessed die-cut silhouette left behind on the glossy backing sheet
        stamp(out, silhouette_tint(rose_full, (255, 224, 245), 0.38), g.stock_x, g.stock_y, g.stock_side, shadow=False)
        # Smooth scale bloom from stock_side toward seated_side as she curls free (matching flying(_:) in Swift)
        peel_p = 0.49
        bloom_side = g.stock_side + (g.seated_side - g.stock_side) * peel_p
        curled_p, _ = render_curled(rose_full, bloom_side, progress=peel_p)
        # Glistening translucent sticky-release strands anchoring the trailing edge to the glossy backing
        strands = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        sd = ImageDraw.Draw(strands)
        for s_idx in (-1, 0, 1):
            sy = g.stock_y + s_idx * bloom_side * 0.14
            sd.rounded_rectangle((g.stock_x + bloom_side * 0.14, sy - 3.0,
                                  g.stock_x + bloom_side * 0.34, sy + 3.0),
                                 radius=3, fill=(255, 255, 255, 225))
        out.alpha_composite(strands)
        # Dramatic lifted elevation shadow + 3D cylindrical curl of the WHOLE dressed princess!
        sh_a = curled_p.getchannel("A").filter(ImageFilter.GaussianBlur(max(4, bloom_side * 0.045))).point(lambda p: int(p * 0.44))
        sh = Image.new("RGBA", curled_p.size, (32, 12, 46, 0))
        sh.putalpha(sh_a)
        cx, cy = int(round(g.stock_x - bloom_side * 0.15)), int(round(g.stock_y - bloom_side * 0.02))
        out.alpha_composite(sh, (cx - curled_p.width // 2 + 12, cy - curled_p.height // 2 + 18))
        out.alpha_composite(curled_p, (cx - curled_p.width // 2, cy - curled_p.height // 2))
        # Already-placed princess on the Castle Courtyard showing live multi-princess play
        px0, py0 = g.stage_point(0.36, 0.70)
        stamp(out, sun_full, px0, py0, g.seated_side * 0.96, shadow=True)
    elif state in ("castle", "moon-castle"):
        # Panoramic Castle Courtyard (Sun Day / Moon Twilight) with 2 princesses + unicorn + sparkle burst!
        p1 = g.stage_point(0.35, 0.70)
        p2 = g.stage_point(0.66, 0.72)
        stamp(out, sun_full if state == "castle" else moon_full, *p1, g.seated_side, shadow=True)
        stamp(out, rose_full, *p2, g.seated_side, shadow=True)
        draw_sparkles(out, p2[0], p2[1], g.seated_side * 0.65)
    elif state == "forest":
        # Panoramic Enchanted Forest with Rose Princess + Moon Princess!
        p1 = g.stage_point(0.37, 0.68)
        p2 = g.stage_point(0.65, 0.70)
        stamp(out, rose_full, *p1, g.seated_side, shadow=True)
        stamp(out, moon_full, *p2, g.seated_side, shadow=True)
    elif state == "salon":
        # Panoramic Royal Bonbon Beauty Salon with Rose Princess + Sun Princess (distinct outfits)!
        p1 = g.stage_point(0.36, 0.69)
        p2 = g.stage_point(0.65, 0.69)
        stamp(out, rose_full, *p1, g.seated_side, shadow=True)
        stamp(out, sun_full, *p2, g.seated_side, shadow=True)

    rail_icons = ["back", "dress", "doll", "map", "resize", "turn", "undo"] if h >= 420 else ["back", "dress", "doll", "map", "resize", "undo"]
    draw_tool_rail(out, g, rail_icons)
    return out


def render_before_after(after_frames):
    """Side-by-side visual comparison against Dot's rejected 0b2ba60 sample if present on host."""
    baseline = Path("/home/antigravity/upload/5c1a17e2-a1a7-4925-b600-751367ab3e98/princess-studio-host.jpg")
    if not baseline.exists():
        return None
    old = Image.open(baseline).convert("RGB")
    ow, oh = old.size
    # Exact iPad panel crops inside Dot's 0b2ba60 princess-studio-host.jpg
    old_crops = {
        "dress": old.crop((int(ow * 0.012), int(oh * 0.092), int(ow * 0.372), int(oh * 0.338))),
        "peel": old.crop((int(ow * 0.505), int(oh * 0.092), int(ow * 0.868), int(oh * 0.338))),
        "castle": old.crop((int(ow * 0.012), int(oh * 0.562), int(ow * 0.372), int(oh * 0.788))),
    }
    comp = Image.new("RGB", (1720, 1980), "#FFF6EA")
    cd = ImageDraw.Draw(comp)
    cd.text((32, 20), "BEFORE (Dot 0b2ba60 FAIL)  vs.  AFTER (Rico IRL Two-Stage Overhaul)", font=font(34), fill="#3E1E4A")
    cd.text((32, 66), "Left: rejected small princess, pink letterbox margins, tiny tray, sparse board, flat side card.  Right: full-viewport glossy two-stage overhaul.", font=font_reg(19), fill="#6D466E")

    rows = [
        ("Stage 1 · DESIGN (Dressing Mannequin + Sticker Sheet)", "dress"),
        ("Stage 2 · PEEL (Whole Dressed Princess Lifting Off Sheet)", "peel"),
        ("Stage 2 · PLACED (Multiple Whole Princesses on Scene Board)", "castle"),
    ]
    tw, th = 790, 520
    for idx, (label, key) in enumerate(rows):
        ry = 114 + idx * 612
        cd.text((32, ry), label, font=font(22), fill="#3E1E4A")
        cd.text((32, ry + 30), "BEFORE · Dot 0b2ba60 (REJECTED)", font=font_reg(16), fill="#A3315B")
        cd.text((878, ry + 30), "AFTER · Current Branch (iPad 1024×768)", font=font_reg(16), fill="#1D7A5B")
        b_im = old_crops[key].resize((tw, th), Image.Resampling.LANCZOS)
        a_im = after_frames[key].resize((tw, th), Image.Resampling.LANCZOS)
        comp.paste(b_im, (32, ry + 56))
        comp.paste(a_im, (878, ry + 56))
        cd.rectangle((32, ry + 56, 32 + tw, ry + 56 + th), outline="#D67C92", width=3)
        cd.rectangle((878, ry + 56, 878 + tw, ry + 56 + th), outline="#2E9E72", width=3)

    cd.text((32, 1940), "HOST PROOF COMPARISON • Left from attached princess-studio-host.jpg • Right from live production PNGs & Swift layout/curl math", font=font_reg(16), fill="#6D466E")
    out_path = OUT.parent / "before-after-vs-dot-0b2ba60.jpg"
    comp.save(out_path, "JPEG", quality=91, optimize=True)
    return out_path


def main():
    boards = {b["id"]: b for b in json.loads((ART / "catalog.json").read_text(encoding="utf-8"))["boards"]}
    art_pack = (
        compose_princess(boards, "rose-court", (12, 15, 14, 17, 16, 13), die_cut=True),
        compose_princess(boards, "rose-court", (12, 15, 14), die_cut=True),
        compose_princess(boards, "sun-court", (1, 7, 5, 11, 9, 3), die_cut=True),
        compose_princess(boards, "moon-court", (1, 7, 5, 11, 9, 3), die_cut=True),
        compose_princess(boards, "rose-court", (12, 15, 14, 17, 16, 13), die_cut=False),
        compose_princess(boards, "rose-court", (12, 15, 14), die_cut=False),
    )

    panels = (
        ("1 · DESIGN: Full-height princess + 18-sticker glossy sheet", "dress"),
        ("2 · PLACE: Whole princess mid-peel (3D curl + sticky strands)", "peel"),
        ("3 · PLACED: Castle Courtyard + Unicorn (two princesses)", "castle"),
        ("4 · PLACED: Enchanted Fern Brook Forest (zero margins)", "forest"),
        ("5 · PLACED: Royal Bonbon Beauty Salon (Rico IRL spread)", "salon"),
        ("6 · PEEL-BACK & REDESIGN: Returned with all 6 pieces intact", "return"),
    )

    sheet = Image.new("RGB", (1840, 2600), "#FFF6EA")
    draw = ImageDraw.Draw(sheet)
    draw.text((32, 20), "Puffy Two-Stage Overhaul · Rico IRL Dense Glossy Bar", font=font(38), fill="#3E1E4A")
    draw.text((32, 70), "Production PNG art + unified white vinyl die-cut + full-viewport zero-margin layout (iPad 1024×768 & iPhone SE 667×375)", font=font_reg(20), fill="#6D466E")

    OUT.parent.mkdir(parents=True, exist_ok=True)
    after_frames = {}
    for i, (title, state) in enumerate(panels):
        x = 32 + (i % 2) * 900
        y = 118 + (i // 2) * 808
        draw.text((x, y), title, font=font(21), fill="#3E1E4A")
        for j, (w, h) in enumerate(SIZES):
            dy = (40, 524)[j]
            label = f"{'iPad' if j == 0 else 'iPhone SE'} · {w} × {h} pt"
            draw.text((x, y + dy - 22), label, font=font_reg(16), fill="#6D466E")
            fr = render_frame(boards, w, h, state, art_pack).convert("RGB")
            if j == 0 and state in ("dress", "peel", "castle"):
                after_frames[state] = fr
                full_out = OUT.parent / f"real-viewport-ipad-{state}.jpg"
                fr.save(full_out, "JPEG", quality=92, optimize=True)
            scale = 0.60 if j == 0 else 0.63
            fr_s = fr.resize((int(round(w * scale)), int(round(h * scale))), Image.Resampling.LANCZOS)
            sheet.paste(fr_s, (x, y + dy))
            draw.rectangle((x, y + dy, x + fr_s.width, y + dy + fr_s.height), outline="#D6B8CC", width=2)

    moon_fr = render_frame(boards, 1024, 768, "moon-castle", art_pack).convert("RGB")
    moon_out = OUT.parent / "real-viewport-ipad-moon-castle.jpg"
    moon_fr.save(moon_out, "JPEG", quality=92, optimize=True)

    ba_out = render_before_after(after_frames)

    draw.text((32, 2556), "HOST PROOF REPLAY • actual native PNG assets & Swift layout/curl geometry • zero pink margins • not iOS screenshots", font=font_reg(17), fill="#6D466E")
    sheet.save(OUT, "JPEG", quality=91, optimize=True)
    print(OUT.relative_to(ROOT), sheet.size, OUT.stat().st_size, hashlib.sha256(OUT.read_bytes()).hexdigest())
    for p in [OUT.parent / f"real-viewport-ipad-{st}.jpg" for st in ("dress", "peel", "castle", "moon-castle")] + ([ba_out] if ba_out else []):
        print(p.relative_to(ROOT), p.stat().st_size, hashlib.sha256(p.read_bytes()).hexdigest())


if __name__ == "__main__":
    main()
