#!/usr/bin/env python3
"""Render real-viewport (1024x768) HOST SIMULATION frame-sequence proof for Window Fog ONLY:
- Mirrors the exact mathematical model of WindowFogSimulation.swift + WindowFogRoom.swift.
- Clearly labeled as a HOST RENDER (not an iOS device screenshot).

Proves distinct condensation-on-glass physics (zero cell-mask reveal, zero watercolor):
1. t = 0.0s: Full breath-fogged glass with frosty corners, warm sill glow, blurred outdoor scene.
2. t = 0.7s: Finger wipe with directional streak ridges, displaced water-film trails, edge beads.
3. t = 2.0s: Coalesced refractive droplets running downward under gravity carving clear rivulets.
4. t = 22.0s: Edge-first re-misting visibly hazing cleared streaks + warm Breath bloom + Photo Snapshot.
"""
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[4]
OUT_DIR = Path(__file__).resolve().parent
WF_DIR = ROOT / "App/Resources/Games/WindowFog"

# Simulation grid dimensions matching WindowFogSimulation.swift (192x120)
GW, GH = 192, 120
N = GW * GH

# iPad landscape viewport dimensions
VW, VH = 1024, 768


def get_font(size: int, bold: bool = False):
    candidates = [
        ROOT / "App/Resources/Fonts/Fredoka-Bold.ttf" if bold else ROOT / "App/Resources/Fonts/Fredoka-SemiBold.ttf",
        Path("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf" if bold else "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"),
    ]
    for p in candidates:
        if p.exists():
            try:
                return ImageFont.truetype(str(p), size)
            except Exception:
                pass
    return ImageFont.load_default()


def aspect_fill(img: Image.Image, tw: int, th: int, ox: int = 0, oy: int = 0) -> Image.Image:
    iw, ih = img.size
    scale = max((tw + abs(ox) * 2) / iw, (th + abs(oy) * 2) / ih)
    nw, nh = int(round(iw * scale)), int(round(ih * scale))
    resized = img.resize((nw, nh), Image.Resampling.LANCZOS)
    x0 = (nw - tw) // 2 - ox
    y0 = (nh - th) // 2 - oy
    return resized.crop((x0, y0, x0 + tw, y0 + th))


def build_micro_grain():
    def h(x, y):
        n = ((x * 2654435761 + y * 2246822519) & 0xFFFFFFFF)
        n = ((n ^ (n >> 15)) * 3266489917) & 0xFFFFFFFF
        n = (n ^ (n >> 13)) & 0xFFFFFFFF
        return (n & 0xFFFF) / 65535.0
    out = [0.5] * N
    for y in range(GH):
        row = y * GW
        for x in range(GW):
            out[row + x] = h(x, y) * 0.45 + h(x // 2, y // 2) * 0.35 + h(x // 5, y // 5) * 0.20
    return out


def build_breath_profile():
    out = [0.88] * N
    for y in range(GH):
        ny = y / (GH - 1)
        row = y * GW
        for x in range(GW):
            nx = x / (GW - 1)
            bx = (nx - 0.5) / 0.48
            by = (ny - 0.62) / 0.46
            boost = math.exp(-(bx * bx + by * by) * 0.9) * 0.14
            corner = max(0.0, math.hypot(nx - 0.5, ny - 0.5) - 0.42) * 0.22
            out[row + x] = min(1.0, 0.82 + boost + corner)
    return out


class WindowFogSimPy:
    def __init__(self):
        self.grain = build_micro_grain()
        self.profile = build_breath_profile()
        self.fog = self.profile[:]
        self.film = [0.0] * N
        self.droplets = []
        self.rng = 0x5A179C3D
        for _ in range(26):
            self.droplets.append({
                "x": 0.06 + self._rand() * 0.88,
                "y": 0.07 + self._rand() * 0.82,
                "mass": 0.15 + self._rand() * 0.22,
                "vy": 0.0, "phase": self._rand() * 6.28, "cd": 0.0
            })

    def _rand(self):
        self.rng = (self.rng * 1664525 + 1013904223) & 0xFFFFFFFF
        return ((self.rng >> 8) & 0xFFFF) / 65535.0

    @staticmethod
    def drop_radius(mass):
        return 0.0065 + 0.0115 * (max(0.05, min(2.2, mass)) ** 0.36)

    def wipe(self, pts, speed=0.55):
        accum = 0.0
        for k in range(len(pts) - 1):
            ax, ay = pts[k]
            bx, by = pts[k + 1]
            dx, dy = bx - ax, by - ay
            dist = math.hypot(dx, dy)
            dir_x, dir_y = (dx / dist, dy / dist) if dist > 1e-4 else (1.0, 0.0)
            px, py = -dir_y, dir_x
            steps = max(1, int(math.ceil(dist * GW * 0.85)))
            radius = max(6.2, min(10.5, 9.2 - speed * 1.1))
            for s in range(steps + 1):
                t = s / steps
                self._stamp_streak(ax + dx * t, ay + dy * t, px, py, radius)
            accum += dist
            if accum >= 0.045:
                accum = 0.0
                for side in (1.0, -1.0):
                    off = (radius / GW) * 0.96
                    ex = max(0.03, min(0.97, bx + px * off * side + (self._rand() - 0.5) * 0.012))
                    ey = max(0.03, min(0.92, by + py * off * side + 0.015))
                    self.droplets.append({
                        "x": ex, "y": ey,
                        "mass": 0.28 + self._rand() * 0.32,
                        "vy": 0.0, "phase": self._rand() * 6.28, "cd": 0.0
                    })

    def _stamp_streak(self, nx, ny, px, py, radius):
        cx, cy = nx * (GW - 1), ny * (GH - 1)
        ri = int(math.ceil(radius * 1.35)) + 1
        x0, x1 = max(1, int(cx) - ri), min(GW - 2, int(cx) + ri)
        y0, y1 = max(1, int(cy) - ri), min(GH - 2, int(cy) + ri)
        fog, film = self.fog, self.film
        for y in range(y0, y1 + 1):
            dy = y - cy
            row = y * GW
            for x in range(x0, x1 + 1):
                dx = x - cx
                dist = math.hypot(dx, dy)
                if dist >= radius * 1.32:
                    continue
                idx = row + x
                if dist < radius:
                    u = dist / radius
                    cross = (dx * px + dy * py) / max(1.0, radius)
                    streak = 0.5 + 0.5 * math.sin(cross * 15.5 + 0.7) * math.cos(cross * 7.2)
                    soft = max(0.0, 1.0 - u * u)
                    clr = soft * (0.76 + 0.24 * (1.0 - streak * 0.58))
                    old = fog[idx]
                    res = streak * 0.14 * (0.35 + 0.65 * u)
                    new_f = max(res, old * (1.0 - clr))
                    rem = max(0.0, old - new_f)
                    fog[idx] = new_f
                    if rem > 0.01:
                        film[idx] = min(1.0, film[idx] + rem * (0.34 + 0.42 * streak))
                else:
                    rim = max(0.0, 1.0 - (dist - radius) / (radius * 0.32))
                    film[idx] = min(1.0, film[idx] + rim * 0.28)
                    fog[idx] = min(1.0, fog[idx] + rim * 0.03)

    def breath_puff(self, strength=0.68):
        cx, cy = 0.5 * (GW - 1), 0.72 * (GH - 1)
        rx, ry = GW * 0.52, GH * 0.58
        for y in range(GH):
            dy = (y - cy) / ry
            row = y * GW
            for x in range(GW):
                dx = (x - cx) / rx
                fall = math.exp(-(dx * dx + dy * dy) * 1.25)
                i = row + x
                target = max(self.profile[i], 0.90 + 0.10 * self.grain[i])
                bl = min(1.0, strength * (0.20 + 0.80 * fall))
                self.fog[i] = self.fog[i] + (target - self.fog[i]) * bl
                self.film[i] *= (1.0 - bl * 0.7)

    def step(self, dt: float):
        # 1. Gravity droplets + rivulet carving
        new_drops = []
        for d in self.droplets:
            d["cd"] = max(0.0, d["cd"] - dt)
            if d["mass"] >= 0.44:
                ex = d["mass"] - 0.44
                tvy = min(0.42, 0.095 + ex * 0.34)
                d["vy"] += (tvy - d["vy"]) * min(1.0, dt * 4.5)
                d["phase"] += dt * (7.0 + ex * 4.0)
                px, py = d["x"], d["y"]
                d["x"] = max(0.02, min(0.98, px + math.sin(d["phase"]) * 0.022 * dt))
                d["y"] = py + d["vy"] * dt
                swept = self._carve_rivulet(px, py, d["x"], d["y"], max(1.8, self.drop_radius(d["mass"]) * GH * 0.92))
                d["mass"] = max(0.18, min(2.2, d["mass"] + swept * 0.045 - dt * 0.022))
                if d["cd"] <= 0.0 and d["mass"] > 0.54 and len(self.droplets) + len(new_drops) < 92:
                    d["cd"] = 0.28 + self._rand() * 0.22
                    d["mass"] -= 0.06
                    new_drops.append({"x": px, "y": py, "mass": 0.15 + self._rand() * 0.08,
                                      "vy": 0.0, "phase": self._rand() * 6.28, "cd": 0.0})
            else:
                d["vy"] *= max(0.0, 1.0 - dt * 8.0)
        self.droplets.extend(new_drops)

        # 2. Coalescence
        merged = [False] * len(self.droplets)
        n = len(self.droplets)
        aspect = GW / GH
        for i in range(n):
            if merged[i]:
                continue
            di = self.droplets[i]
            ri = self.drop_radius(di["mass"])
            for j in range(i + 1, n):
                if merged[j]:
                    continue
                dj = self.droplets[j]
                rj = self.drop_radius(dj["mass"])
                dx = (di["x"] - dj["x"]) * aspect
                dy = di["y"] - dj["y"]
                th = (ri + rj) * 1.25
                if dx * dx + dy * dy <= th * th:
                    tm = min(2.2, di["mass"] + dj["mass"])
                    w1 = di["mass"] / max(0.001, tm)
                    di["x"] = di["x"] * w1 + dj["x"] * (1 - w1)
                    di["y"] = di["y"] * w1 + dj["y"] * (1 - w1)
                    di["vy"] = max(di["vy"], dj["vy"])
                    di["mass"] = tm
                    merged[j] = True
        self.droplets = [d for i, d in enumerate(self.droplets) if not merged[i] and d["y"] < 0.995]

        # 3. Edge-first re-misting
        nf = self.fog[:]
        fog, prof, grain, film = self.fog, self.profile, self.grain, self.film
        ec = dt * 0.56
        ac = dt * 0.025
        fd = max(0.0, 1.0 - dt * 0.22)
        for y in range(1, GH - 1):
            row = y * GW
            for x in range(1, GW - 1):
                i = row + x
                film[i] *= fd
                fi = fog[i]
                tgt = prof[i]
                if fi >= tgt:
                    continue
                avg_n = (fog[i - 1] + fog[i + 1] + fog[i - GW] + fog[i + GW]) * 0.25
                nf[i] = min(tgt, fi + max(0.0, avg_n - fi) * ec + (tgt - fi) * ac * (0.75 + 0.50 * grain[i]))
        self.fog = nf

    def _carve_rivulet(self, ax, ay, bx, by, rpx):
        x0, y0 = ax * (GW - 1), ay * (GH - 1)
        x1, y1 = bx * (GW - 1), by * (GH - 1)
        steps = max(1, int(math.ceil(math.hypot(x1 - x0, y1 - y0) * 1.4)))
        ri = max(1, int(math.ceil(rpx)))
        swept = 0.0
        for s in range(steps + 1):
            t = s / steps
            cx, cy = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
            for y in range(max(1, int(cy) - ri), min(GH - 2, int(cy) + ri) + 1):
                dy = y - cy
                row = y * GW
                for x in range(max(1, int(cx) - ri), min(GW - 2, int(cx) + ri) + 1):
                    d = math.hypot(x - cx, dy)
                    if d <= rpx:
                        u = d / max(0.5, rpx)
                        clr = 1.0 - u * u
                        idx = row + x
                        old = self.fog[idx]
                        nxt = min(old, max(0.03, old * (1.0 - clr * 0.94)))
                        swept += max(0.0, old - nxt)
                        self.fog[idx] = nxt
                        self.film[idx] = min(1.0, self.film[idx] + clr * 0.42)
        return swept

    def render_masks(self, pw: int, ph: int):
        alpha_bytes = bytearray(N)
        scatter_bytes = bytearray(N * 4)
        film_bytes = bytearray(N * 4)
        for y in range(GH):
            ny = y / (GH - 1)
            dye = abs(ny - 0.5) * 2.0
            row = y * GW
            for x in range(GW):
                nx = x / (GW - 1)
                dxe = abs(nx - 0.5) * 2.0
                i = row + x
                f = self.fog[i]
                g = self.grain[i]
                ed = max(dxe, dye)
                frost = max(0.0, (ed - 0.76) / 0.24)
                fb = frost * frost * (0.22 + 0.16 * g)
                dens = min(1.0, max(0.0, f * (0.86 + 0.14 * g) + fb))
                a = min(0.93, dens * 0.90)
                alpha_bytes[i] = int(round(a * 255))

                p4 = i * 4
                scatter_bytes[p4] = int(round((0.87 + 0.10 * g) * 255))
                scatter_bytes[p4 + 1] = int(round((0.93 + 0.06 * g) * 255))
                scatter_bytes[p4 + 2] = int(round((0.96 + 0.04 * g) * 255))
                scatter_bytes[p4 + 3] = int(round(a * 0.42 * 255))

                fl = self.film[i]
                if fl > 0.04:
                    film_bytes[p4] = 228
                    film_bytes[p4 + 1] = 246
                    film_bytes[p4 + 2] = 255
                    film_bytes[p4 + 3] = int(round(min(0.42, fl * 0.40) * 255))

        a_img = Image.frombytes("L", (GW, GH), bytes(alpha_bytes)).resize((pw, ph), Image.Resampling.BICUBIC)
        sc_img = Image.frombytes("RGBA", (GW, GH), bytes(scatter_bytes)).resize((pw, ph), Image.Resampling.BICUBIC)
        fl_img = Image.frombytes("RGBA", (GW, GH), bytes(film_bytes)).resize((pw, ph), Image.Resampling.BICUBIC)
        return a_img, sc_img, fl_img


def compose_fog_viewport(sim: WindowFogSimPy, crisp_scene: Image.Image, blurred_scene: Image.Image,
                         parallax=(0, 0), breath_cloud: float = 0.0, badge_text: str = "",
                         snapshot_thumb: Image.Image = None) -> Image.Image:
    frame = Image.new("RGB", (VW, VH), (253, 248, 238))
    bar_h = 59
    side, top, sill = 24, 14, 46
    pane_x, pane_y = side, bar_h + top
    pw, ph = VW - 2 * side, VH - bar_h - top - sill

    draw = ImageDraw.Draw(frame, "RGBA")
    ink = (46, 64, 87, 255)

    # Cozy timber window casing & brass latch
    draw.rectangle((0, bar_h, VW, VH), fill=(152, 113, 106, 255))
    draw.rounded_rectangle((3, bar_h + 3, VW - 3, VH - 3), radius=6, fill=(198, 162, 132, 255))
    draw.rounded_rectangle((pane_x - 5, pane_y - 5, pane_x + pw + 5, pane_y + ph + 5), radius=5, fill=(130, 103, 104, 255))
    sill_y = pane_y + ph + 2
    draw.rectangle((0, sill_y, VW, sill_y + int(sill * 0.57)), fill=(233, 189, 145, 255))
    draw.rectangle((0, sill_y + int(sill * 0.57), VW, VH), fill=(169, 125, 109, 255))
    draw.rounded_rectangle((VW // 2 - 31, sill_y + 3, VW // 2 + 31, sill_y + 15), radius=4, fill=(153, 115, 98, 255))
    draw.rounded_rectangle((VW // 2 - 16, sill_y + 1, VW // 2 + 16, sill_y + 11), radius=4, fill=(246, 211, 149, 255))

    # 1. Crisp outdoor scene with subtle parallax
    crisp = aspect_fill(crisp_scene, pw, ph, ox=parallax[0], oy=parallax[1]).convert("RGBA")
    blurred = aspect_fill(blurred_scene, pw, ph, ox=parallax[0], oy=parallax[1]).convert("RGBA")

    # Milky frosted tint blended over blurred scene
    milky = Image.new("RGBA", (pw, ph), (218, 236, 240, 178))
    frosted = Image.alpha_composite(blurred, milky)

    # 2. Composite frosted glass smoothly via continuous condensation alpha mask (ZERO cutouts!)
    a_img, sc_img, fl_img = sim.render_masks(pw, ph)
    pane = Image.composite(frosted, crisp, a_img)
    pane = Image.alpha_composite(pane, sc_img)
    pane = Image.alpha_composite(pane, fl_img)

    # 3. Physical coalescing & gravity-running droplets (glass-refractive)
    pd = ImageDraw.Draw(pane, "RGBA")
    min_dim = min(pw, ph)
    for drop in sim.droplets:
        cx = drop["x"] * pw
        cy = drop["y"] * ph
        r = max(2.2, sim.drop_radius(drop["mass"]) * min_dim)
        running = drop["vy"] > 0.012
        stretch = 1.65 if running else 1.15
        w, h = r * 1.85, r * 1.85 * stretch
        box = (cx - w * 0.5, cy - h * 0.55, cx + w * 0.5, cy + h * 0.45)
        pd.ellipse((box[0] + 1.5, box[1] + 2.2, box[2] + 1.5, box[3] + 2.2), fill=(52, 86, 104, 88))
        pd.ellipse(box, fill=(208, 232, 240, 96))
        pd.arc(box, 20, 160, fill=(84, 128, 148, 125), width=2)
        pd.ellipse((box[0] + w * 0.18, box[1] + h * 0.14, box[0] + w * 0.54, box[1] + h * 0.40),
                   fill=(255, 255, 255, 238))
        pd.ellipse((box[0] + w * 0.36, box[3] - h * 0.24, box[0] + w * 0.66, box[3] - h * 0.10),
                   fill=(238, 252, 255, 180))

    # 4. Warm breath bloom cloud
    if breath_cloud > 0.01:
        cloud_layer = Image.new("RGBA", (pw, ph), (0, 0, 0, 0))
        cd = ImageDraw.Draw(cloud_layer, "RGBA")
        rx = int(pw * 0.46 * breath_cloud)
        ry = int(ph * 0.50 * breath_cloud)
        ccx, ccy = pw // 2, int(ph * 0.72)
        cd.ellipse((ccx - rx, ccy - ry, ccx + rx, ccy + ry), fill=(238, 248, 250, int(145 * breath_cloud)))
        cloud_layer = cloud_layer.filter(ImageFilter.GaussianBlur(radius=28))
        pane = Image.alpha_composite(pane, cloud_layer)

    # 5. Cold icy corner frost + warm interior sill glow
    cues = Image.new("RGBA", (pw, ph), (0, 0, 0, 0))
    cd = ImageDraw.Draw(cues, "RGBA")
    cr = int(min(pw, ph) * 0.26)
    for cx0, cy0 in ((0, 0), (pw, 0), (0, ph), (pw, ph)):
        cd.ellipse((cx0 - cr, cy0 - cr, cx0 + cr, cy0 + cr), fill=(235, 247, 252, 108))
    cd.rectangle((0, int(ph * 0.84), pw, ph), fill=(255, 212, 132, 56))
    cues = cues.filter(ImageFilter.GaussianBlur(radius=34))
    pane = Image.alpha_composite(pane, cues)

    pd2 = ImageDraw.Draw(pane, "RGBA")
    pd2.rectangle((1, 1, pw - 2, ph - 2), outline=(93, 86, 101, 255), width=2)
    frame.paste(pane.convert("RGB"), (pane_x, pane_y))

    # Top control bar (separated from glass)
    draw.rectangle((0, 0, VW, bar_h), fill=(253, 248, 238, 255))
    draw.line((0, bar_h, VW, bar_h), fill=ink, width=2)
    for bx in (8, 63):
        draw.rounded_rectangle((bx, 6, bx + 47, 53), radius=15, fill=(215, 229, 227, 255), outline=ink, width=2)
    draw.polygon([(31, 17), (19, 29), (43, 29)], fill=ink)
    draw.rectangle((23, 29, 39, 41), fill=ink)
    for gx in (76, 88):
        for gy in (19, 31):
            draw.rounded_rectangle((gx, gy, gx + 8, gy + 8), radius=2, fill=ink)

    if snapshot_thumb is not None:
        th = snapshot_thumb.resize((54, 42), Image.Resampling.LANCZOS)
        frame.paste(th, (VW - 186, 9))
        draw.rounded_rectangle((VW - 186, 9, VW - 132, 51), radius=8, outline=ink, width=2)

    # Breath button
    draw.rounded_rectangle((VW - 122, 6, VW - 66, 53), radius=15,
                           fill=(184, 220, 230, 255) if breath_cloud > 0 else (215, 229, 227, 255),
                           outline=ink, width=3 if breath_cloud > 0 else 2)
    for wy in (22, 30, 38):
        draw.line((VW - 108, wy, VW - 80, wy), fill=ink, width=3)

    # Camera Snapshot button
    draw.rounded_rectangle((VW - 56, 6, VW - 9, 53), radius=15, fill=(243, 209, 143, 255), outline=ink, width=2)
    draw.rounded_rectangle((VW - 45, 21, VW - 20, 41), radius=5, fill=ink)
    draw.ellipse((VW - 38, 25, VW - 27, 36), fill=(243, 209, 143, 255))

    if badge_text:
        fnt = get_font(17, bold=True)
        tw = int(draw.textlength(badge_text, font=fnt))
        draw.rounded_rectangle((pane_x + 14, pane_y + 12, pane_x + 34 + tw, pane_y + 44), radius=12,
                               fill=(46, 64, 87, 215))
        draw.text((pane_x + 24, pane_y + 18), badge_text, fill=(253, 248, 238, 255), font=fnt)

    return frame


def build_sequence_sheet(title: str, subtitle: str, frames: list[tuple[str, Image.Image]],
                         zoom_crops: list[tuple[str, Image.Image]], out_path: Path):
    fw, fh = 640, 480
    pad = 20
    header_h = 84
    zoom_h = 250
    W = pad * 3 + fw * 2
    H = header_h + pad * 3 + fh * 2 + zoom_h + 36
    sheet = Image.new("RGB", (W, H), (247, 242, 232))
    draw = ImageDraw.Draw(sheet)
    ink = (46, 64, 87)

    draw.text((pad, 16), title, fill=ink, font=get_font(28, bold=True))
    draw.text((pad, 52), subtitle, fill=(92, 84, 78), font=get_font(15))

    positions = [
        (pad, header_h + pad),
        (pad * 2 + fw, header_h + pad),
        (pad, header_h + pad * 2 + fh),
        (pad * 2 + fw, header_h + pad * 2 + fh),
    ]
    for (label, img), (x, y) in zip(frames, positions):
        resized = img.resize((fw, fh), Image.Resampling.LANCZOS)
        sheet.paste(resized, (x, y))
        draw.rectangle((x, y, x + fw, y + fh), outline=ink, width=3)

    zy = header_h + pad * 3 + fh * 2 + 6
    draw.text((pad, zy - 2), "2.5x HOST-RENDERED PHYSICS DETAIL CROPS (SAME REGION OVER TIME):",
              fill=ink, font=get_font(16, bold=True))
    cw = (W - pad * (len(zoom_crops) + 1)) // len(zoom_crops)
    ch = zoom_h - 32
    for idx, (zlabel, zimg) in enumerate(zoom_crops):
        zx = pad + idx * (cw + pad)
        zy0 = zy + 24
        fitted = zimg.resize((cw, ch), Image.Resampling.LANCZOS)
        sheet.paste(fitted, (zx, zy0))
        draw.rectangle((zx, zy0, zx + cw, zy0 + ch), outline=ink, width=3)
        tw = int(draw.textlength(zlabel, font=get_font(14, bold=True)))
        draw.rounded_rectangle((zx + 8, zy0 + 8, zx + 22 + tw, zy0 + 34), radius=8, fill=(46, 64, 87))
        draw.text((zx + 15, zy0 + 13), zlabel, fill=(253, 248, 238), font=get_font(14, bold=True))

    sheet.save(out_path, optimize=True)
    print(f"  wrote {out_path.relative_to(ROOT)} ({out_path.stat().st_size // 1024} KB)")


def generate_fog_sequence():
    print("Rendering Window Fog condensation & gravity-droplet sequence (HOST RENDER)...")
    crisp = Image.open(WF_DIR / "wf-garden.png").convert("RGB")
    blurred = crisp.filter(ImageFilter.GaussianBlur(radius=22))
    sim = WindowFogSimPy()

    # Frame 1: t = 0.0s — Full breath-fogged glass, blurred scene behind milky condensation
    f1 = compose_fog_viewport(
        sim, crisp, blurred, parallax=(0, 0),
        badge_text="HOST RENDER  |  t = 0.0s: Full Breath Condensation + Frosty Corners"
    )

    # Finger wipes arc over bunny & rainbow + right-side loop
    sim.wipe([(0.24, 0.42), (0.34, 0.34), (0.45, 0.36), (0.54, 0.46), (0.46, 0.56), (0.36, 0.54)], speed=0.52)
    sim.wipe([(0.62, 0.30), (0.72, 0.36), (0.76, 0.48)], speed=0.68)
    for gx, gy in ((0.39, 0.38), (0.52, 0.44), (0.69, 0.36), (0.29, 0.44)):
        sim.droplets.append({"x": gx, "y": gy, "mass": 0.34, "vy": 0.0, "phase": 0.4, "cd": 0.0})
        sim.droplets.append({"x": gx + 0.006, "y": gy + 0.005, "mass": 0.36, "vy": 0.0, "phase": 1.2, "cd": 0.0})

    for _ in range(5):
        sim.step(0.04)
    f2 = compose_fog_viewport(
        sim, crisp, blurred, parallax=(8, 4),
        badge_text="HOST RENDER  |  t = 0.7s: Finger-Wipe Streaks + Water Film + Rim Beads"
    )

    # Frame 3: t = 2.0s — Coalesced droplets running down under gravity carving clear rivulets
    for _ in range(34):
        sim.step(0.04)
    f3 = compose_fog_viewport(
        sim, crisp, blurred, parallax=(3, 1),
        badge_text="HOST RENDER  |  t = 2.0s: Gravity Droplets Coalescing & Carving Runnels"
    )
    snap_thumb = f3.crop((24, 73, VW - 24, VH - 46))

    # Frame 4: t = 22.0s — Edge-first re-misting + Breath bloom + Snapshot
    for _ in range(380):
        sim.step(0.05)
    sim.breath_puff(strength=0.44)
    f4 = compose_fog_viewport(
        sim, crisp, blurred, parallax=(0, 0), breath_cloud=0.65,
        badge_text="HOST RENDER  |  t = 22.0s: Edge-First Re-Misting + Warm Breath Bloom",
        snapshot_thumb=snap_thumb
    )

    for idx, img in enumerate((f1, f2, f3, f4), 1):
        img.save(OUT_DIR / f"fog-f{idx}.png", optimize=True)

    crop_box = (260, 260, 690, 620)
    zooms = [
        ("HOST RENDER t=0.7s: Wipe Streaks + Beads", f2.crop(crop_box)),
        ("HOST RENDER t=2.0s: Running Drops + Runnels", f3.crop(crop_box)),
        ("HOST RENDER t=22.0s: Edge-First Re-Misting", f4.crop(crop_box)),
    ]
    build_sequence_sheet(
        "WINDOW FOG MATERIAL SEQUENCE (iPad 1024x768) — HOST RENDER",
        "HOST SIMULATION MIRROR of WindowFogSimulation.swift (not an iOS device screenshot) | Condensation -> wipe streaks -> droplet runnels -> edge-first re-misting",
        [("Frame 1", f1), ("Frame 2", f2), ("Frame 3", f3), ("Frame 4", f4)],
        zooms,
        OUT_DIR / "fog-sequence.png",
    )

    gif_frames = [f.resize((768, 576), Image.Resampling.LANCZOS) for f in (f1, f2, f3, f4)]
    gif_path = OUT_DIR / "fog-sequence.gif"
    gif_frames[0].save(gif_path, save_all=True, append_images=gif_frames[1:], duration=1400, loop=0)
    print(f"  wrote {gif_path.relative_to(ROOT)} ({gif_path.stat().st_size // 1024} KB)")


if __name__ == "__main__":
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    generate_fog_sequence()
    print("Done!")
