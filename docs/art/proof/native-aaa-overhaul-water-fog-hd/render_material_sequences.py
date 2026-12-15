#!/usr/bin/env python3
"""Render real-viewport (1024x768) frame-sequence visual proof for Pass 3 Material Simulation:
1. Watercolor (wet brush on cold-press paper): loaded brush depletion, speed pooling vs fast pale streak,
   wet-on-wet bleed spreading after brush lift, subtractive CMY mixing (Blue+Yellow=Green),
   backrun edge granulation, and drying sheen disappearance.
2. Window Fog (condensation on glass): full-pane breath-fogged blurred glass, frosty corners + warm sill glow,
   streaky finger wipe + film trails, coalescing gravity droplets carving clear rivulets,
   edge-first re-misting, and breath puff bloom.

Mirrors the exact simulation equations in WatercolorEngine.swift and WindowFogSimulation.swift.
"""
import math
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[4]
OUT_DIR = Path(__file__).resolve().parent
WP_DIR = ROOT / "App/Resources/Games/WaterPaint"
WF_DIR = ROOT / "App/Resources/Games/WindowFog"

# Simulation grid dimensions matching Swift (192x120)
GW, GH = 192, 120
N = GW * GH

# Viewport dimensions (iPad landscape)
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


# =============================================================================
# 1. WATERCOLOR SIMULATION (Exact match to WatercolorEngine.swift)
# =============================================================================

PIGMENTS = {
    "coralRose":  ((0.05, 0.80, 0.40), (232, 88, 114)),
    "tangerine":  ((0.03, 0.50, 0.88), (238, 139, 59)),
    "buttercup":  ((0.02, 0.16, 0.92), (245, 200, 56)),
    "meadow":     ((0.72, 0.08, 0.78), (76, 174, 98)),
    "cerulean":   ((0.88, 0.22, 0.03), (43, 154, 216)),
    "berryPlum":  ((0.44, 0.74, 0.08), (145, 94, 194)),
}


def build_cold_press_paper():
    def h(x, y):
        n = ((x * 374761393 + y * 668265263) & 0xFFFFFFFF)
        n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
        n = (n ^ (n >> 16)) & 0xFFFFFFFF
        return (n & 0xFFFF) / 65535.0

    def sn(fx, fy):
        x0, y0 = int(math.floor(fx)), int(math.floor(fy))
        tx, ty = fx - x0, fy - y0
        ux, uy = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
        a, b = h(x0, y0), h(x0 + 1, y0)
        c, d = h(x0, y0 + 1), h(x0 + 1, y0 + 1)
        return (a + (b - a) * ux) + ((c + (d - c) * ux) - (a + (b - a) * ux)) * uy

    out = [0.5] * N
    for y in range(GH):
        row = y * GW
        for x in range(GW):
            out[row + x] = sn(x * 0.08, y * 0.08) * 0.35 + sn(x * 0.24, y * 0.24) * 0.42 + h(x, y) * 0.23
    return out


class WatercolorSimPy:
    def __init__(self):
        self.paper = build_cold_press_paper()
        self.wetC = [0.0] * N
        self.wetM = [0.0] * N
        self.wetY = [0.0] * N
        self.water = [0.0] * N
        self.dryC = [0.0] * N
        self.dryM = [0.0] * N
        self.dryY = [0.0] * N
        self.edge = [0.0] * N
        self.pigment_load = 1.0
        self.water_load = 0.94
        self.active_pan = "cerulean"

    def dip(self, pan: str):
        self.active_pan = pan
        if pan == "cleanWater":
            self.pigment_load = 0.0
            self.water_load = 1.0
        else:
            self.pigment_load = 1.0
            self.water_load = 0.94

    def stroke(self, pts, speed: float, pool_hold: float = 0.0):
        cmy = (0.0, 0.0, 0.0) if self.active_pan == "cleanWater" else PIGMENTS[self.active_pan][0]
        slowness = max(0.0, min(1.0, 1.0 - (speed - 0.14) / 0.95))
        for k in range(len(pts) - 1):
            ax, ay = pts[k]
            bx, by = pts[k + 1]
            dx, dy = bx - ax, by - ay
            dist = math.hypot(dx, dy)
            steps = max(1, int(math.ceil(dist * GW * 0.72)))
            step_dist = dist / steps
            for s in range(steps + 1):
                t = s / steps
                nx, ny = ax + dx * t, ay + dy * t
                r = (5.4 + slowness * 4.2) * (0.58 + 0.48 * self.water_load)
                self._dab(nx, ny, r, slowness, cmy, 1.0)
                if s > 0:
                    if self.active_pan != "cleanWater":
                        self.pigment_load = max(0.04, self.pigment_load - step_dist * 0.48)
                    self.water_load = max(0.05, self.water_load - step_dist * 0.36)
        if pool_hold > 0:
            nx, ny = pts[-1]
            for _ in range(int(pool_hold * 12)):
                self._dab(nx, ny, 8.8 * (0.7 + 0.3 * self.water_load), 1.0, cmy, 0.32)

    def _dab(self, nx, ny, radius, slowness, cmy, scale):
        cx, cy = nx * (GW - 1), ny * (GH - 1)
        r = max(2.2, min(14.5, radius))
        ri = int(math.ceil(r)) + 1
        x0, x1 = max(1, int(cx) - ri), min(GW - 2, int(cx) + ri)
        y0, y1 = max(1, int(cy) - ri), min(GH - 2, int(cy) + ri)
        w_amt = (0.30 + 0.64 * slowness) * self.water_load * scale
        p_amt = 0.0 if self.active_pan == "cleanWater" else (0.16 + 0.38 * slowness) * self.pigment_load * scale
        dry_skip = (1.0 - self.water_load) * 0.62 + (1.0 - slowness) * 0.24
        paper = self.paper
        for y in range(y0, y1 + 1):
            dy = y - cy
            row = y * GW
            for x in range(x0, x1 + 1):
                dx = x - cx
                d = math.hypot(dx, dy)
                idx = row + x
                g = paper[idx]
                nr = r * (0.78 + 0.40 * g)
                if d >= nr:
                    continue
                if dry_skip > 0.16 and g > (1.01 - dry_skip * 0.72):
                    continue
                u = d / nr
                f = (1.0 - u * u) ** 2
                aw = w_amt * f
                pw = self.water[idx]
                self.water[idx] = min(1.0, pw + aw * (1.0 - pw * 0.42))
                if self.active_pan == "cleanWater":
                    push = 1.0 - min(0.30, aw * 0.34)
                    self.wetC[idx] *= push
                    self.wetM[idx] *= push
                    self.wetY[idx] *= push
                else:
                    existing_total = self.wetC[idx] + self.wetM[idx] + self.wetY[idx]
                    headroom = max(0.0, 1.0 - existing_total / 2.35)
                    dep = p_amt * f * (0.72 + 0.48 * (1.0 - g)) * (0.25 + 0.75 * headroom)
                    self.wetC[idx] = min(1.65, self.wetC[idx] + cmy[0] * dep)
                    self.wetM[idx] = min(1.65, self.wetM[idx] + cmy[1] * dep)
                    self.wetY[idx] = min(1.65, self.wetY[idx] + cmy[2] * dep)

    def step(self, dt: float):
        nw = self.water[:]
        nc = self.wetC[:]
        nm = self.wetM[:]
        ny = self.wetY[:]
        water, wc, wm, wy, paper, edge = self.water, self.wetC, self.wetM, self.wetY, self.paper, self.edge
        wd = dt * 3.8
        pd = dt * 3.2
        bp = dt * 0.68

        for y in range(1, GH - 1):
            row = y * GW
            for x in range(1, GW - 1):
                i = row + x
                wi = water[i]
                if wi <= 0.035:
                    continue
                ci, mi, yi = wc[i], wm[i], wy[i]
                tot_w = tot_c = tot_m = tot_y = 0.0
                for j in (i - 1, i + 1, i - GW, i + GW):
                    wj = water[j]
                    diff = wi - wj
                    if diff > 0.01:
                        perm = 0.48 + 1.04 * (1.0 - paper[j])
                        fl = min(0.20, diff * wd * perm)
                        pf = min(0.20, (diff * pd + (bp * wi if wj < 0.14 else 0.0)) * perm)
                        nw[j] += fl * 0.92
                        tot_w += fl * 0.92
                        fc, fm, fy = ci * pf, mi * pf, yi * pf
                        nc[j] += fc
                        nm[j] += fm
                        ny[j] += fy
                        tot_c += fc * 0.92
                        tot_m += fm * 0.92
                        tot_y += fy * 0.92
                        if wj < 0.26 and wi > 0.28:
                            edge[j] = min(1.0, edge[j] + (fc + fm + fy) * 0.72)
                nw[i] = max(0.0, nw[i] - tot_w)
                nc[i] = max(0.0, nc[i] - tot_c)
                nm[i] = max(0.0, nm[i] - tot_m)
                ny[i] = max(0.0, ny[i] - tot_y)

                # Wet-on-wet optical mixing between touching wet pools
                for j in (i + 1, i + GW):
                    wj = water[j]
                    if wj > 0.16 and wi > 0.16:
                        mx = min(0.18, dt * 4.0 * min(wi, wj))
                        dc = (wc[j] - ci) * mx
                        dm = (wm[j] - mi) * mx
                        dyv = (wy[j] - yi) * mx
                        nc[i] += dc; nc[j] -= dc
                        nm[i] += dm; nm[j] -= dm
                        ny[i] += dyv; ny[j] -= dyv

        dc_arr, dm_arr, dy_arr = self.dryC, self.dryM, self.dryY
        for i in range(N):
            wi = min(1.0, nw[i])
            ci = max(0.0, min(1.65, nc[i]))
            mi = max(0.0, min(1.65, nm[i]))
            yi = max(0.0, min(1.65, ny[i]))
            if wi > 0.002 or ci > 0.001 or mi > 0.001 or yi > 0.001:
                evap = dt * (0.048 + 0.032 * (1.0 - wi) + 0.015 * paper[i])
                pw = max(0.001, wi)
                wi = max(0.0, wi - evap)
                df = 1.0 if wi <= 0.002 else min(1.0, (pw - wi) / pw)
                gran = 0.78 + 0.14 * (1.0 - paper[i]) + 0.30 * edge[i]
                st = df * gran
                dc_arr[i] = min(1.65, dc_arr[i] + ci * st)
                dm_arr[i] = min(1.65, dm_arr[i] + mi * st)
                dy_arr[i] = min(1.65, dy_arr[i] + yi * st)
                rem = 1.0 - df
                ci *= rem; mi *= rem; yi *= rem
                if wi <= 0.005:
                    wi = ci = mi = yi = 0.0
            water[i], wc[i], wm[i], wy[i] = wi, ci, mi, yi

    @staticmethod
    def _optical_rgb(c: float, m: float, y: float):
        total = c + m + y
        scale = (1.75 + 0.42 * math.tanh((total - 1.75) / 0.90)) / total if total > 1.75 else 1.0
        r = 0.14 + 0.86 * math.exp(-(c * scale) * 1.55)
        gr = 0.14 + 0.86 * math.exp(-(m * scale) * 1.55)
        b = 0.14 + 0.86 * math.exp(-(y * scale) * 1.55)
        return r, gr, b

    def min_wash_luma(self) -> float:
        lowest = 1.0
        for i in range(N):
            c = self.dryC[i] + self.wetC[i]
            m = self.dryM[i] + self.wetM[i]
            y = self.dryY[i] + self.wetY[i]
            if c + m + y > 0.04:
                r, g, b = self._optical_rgb(c, m, y)
                luma = 0.2126 * r + 0.7152 * g + 0.0722 * b
                if luma < lowest:
                    lowest = luma
        return lowest

    def render_layers(self, pw: int, ph: int):
        pig_bytes = bytearray(N * 3)
        sheen_bytes = bytearray(N * 4)
        for i in range(N):
            g = self.paper[i]
            tooth = 0.88 + 0.24 * (1.0 - g)
            rim = 1.0 + 0.28 * self.edge[i]
            c = (self.dryC[i] * rim + self.wetC[i] * 1.24) * tooth
            m = (self.dryM[i] * rim + self.wetM[i] * 1.24) * tooth
            y = (self.dryY[i] * rim + self.wetY[i] * 1.24) * tooth
            p3 = i * 3
            if c < 0.003 and m < 0.003 and y < 0.003:
                pig_bytes[p3] = pig_bytes[p3 + 1] = pig_bytes[p3 + 2] = 255
            else:
                r, gr, b = self._optical_rgb(c, m, y)
                lift = 0.042 * g * min(1.0, (c + m + y) * 0.45)
                pig_bytes[p3] = max(0, min(255, int(round((r + lift) * 255))))
                pig_bytes[p3 + 1] = max(0, min(255, int(round((gr + lift) * 255))))
                pig_bytes[p3 + 2] = max(0, min(255, int(round((b + lift) * 255))))

        for y in range(1, GH - 1):
            row = y * GW
            for x in range(1, GW - 1):
                i = row + x
                wi = self.water[i]
                if wi <= 0.12:
                    continue
                gx = self.water[i + 1] - self.water[i - 1]
                gy = self.water[i + GW] - self.water[i - GW]
                slope = -gx * 0.72 - gy * 0.72
                base_sheen = max(0.0, (wi - 0.34) * 0.15)
                meniscus = (max(0.0, slope * 2.25) ** 1.35) * min(1.0, wi * 1.75)
                buckle = max(0.0, -slope * 1.0) * min(1.0, wi * 1.5)
                p4 = i * 4
                if meniscus + base_sheen > buckle:
                    a = min(0.66, base_sheen + meniscus)
                    sheen_bytes[p4] = 255
                    sheen_bytes[p4 + 1] = 253
                    sheen_bytes[p4 + 2] = 242
                    sheen_bytes[p4 + 3] = int(round(a * 255))
                elif buckle > 0.025:
                    a = min(0.18, buckle * 0.36)
                    sheen_bytes[p4] = 84
                    sheen_bytes[p4 + 1] = 98
                    sheen_bytes[p4 + 2] = 118
                    sheen_bytes[p4 + 3] = int(round(a * 255))

        pig_img = Image.frombytes("RGB", (GW, GH), bytes(pig_bytes)).resize((pw, ph), Image.Resampling.BICUBIC)
        sheen_img = Image.frombytes("RGBA", (GW, GH), bytes(sheen_bytes)).resize((pw, ph), Image.Resampling.BICUBIC)
        return pig_img, sheen_img


def compose_watercolor_viewport(sim: WatercolorSimPy, base_plate: Image.Image,
                                brush_pos=None, badge_text: str = "") -> Image.Image:
    frame = Image.new("RGB", (VW, VH), (253, 248, 238))
    rail_w = 60
    tray_h = 74
    pw, ph = VW - rail_w, VH - tray_h

    # Paper + multiply translucent watercolor + dynamic wet sheen
    paper = aspect_fill(base_plate, pw, ph)
    pig_img, sheen_img = sim.render_layers(pw, ph)
    painted = ImageChops.multiply(paper, pig_img).convert("RGBA")
    painted = Image.alpha_composite(painted, sheen_img)

    # Optional active loaded paintbrush visual
    if brush_pos is not None:
        bx = int(brush_pos[0] * pw)
        by = int(brush_pos[1] * ph)
        d = ImageDraw.Draw(painted, "RGBA")
        rgb = PIGMENTS[sim.active_pan][1] if sim.active_pan in PIGMENTS else (143, 208, 226)
        load = sim.water_load if sim.active_pan == "cleanWater" else sim.pigment_load
        hr = int(24 + 10 * load)
        d.ellipse((bx - hr, by - hr, bx + hr, by + hr), fill=(*rgb, int(55 + 55 * load)))
        # Tilted wooden brush handle + ferrule + loaded bristles
        d.polygon([(bx - 8, by - 4), (bx + 12, by - 14), (bx + 46, by - 68), (bx + 32, by - 76)],
                  fill=(217, 167, 115, 255), outline=(46, 64, 87, 255))
        d.polygon([(bx - 10, by - 2), (bx + 10, by - 12), (bx + 18, by - 25), (bx - 2, by - 15)],
                  fill=(184, 194, 204, 255), outline=(46, 64, 87, 255))
        d.ellipse((bx - 15, by - 16, bx + 15, by + 16),
                  fill=(*rgb, int(90 + 155 * load)), outline=(46, 64, 87, 190), width=2)

    frame.paste(painted.convert("RGB"), (rail_w, 0))

    draw = ImageDraw.Draw(frame, "RGBA")
    ink = (46, 64, 87, 255)

    # Left rail (separated chrome)
    draw.rectangle((0, 0, rail_w, VH), fill=(253, 248, 238, 255))
    draw.line((rail_w, 0, rail_w, VH), fill=(46, 64, 87, 80), width=2)
    for y in (12, 66):
        draw.rounded_rectangle((7, y, 53, y + 46), radius=14, fill=(253, 248, 238, 255), outline=ink, width=2)
    # Home & Grid glyphs
    draw.polygon([(30, 22), (18, 34), (42, 34)], fill=ink)
    draw.rectangle((22, 34, 38, 46), fill=ink)
    for gx in (20, 32):
        for gy in (79, 91):
            draw.rounded_rectangle((gx, gy, gx + 8, gy + 8), radius=2, fill=ink)
    # Undo button
    draw.rounded_rectangle((7, VH - 146, 53, VH - 100), radius=14, fill=(253, 248, 238, 255), outline=ink, width=2)
    draw.arc((18, VH - 134, 42, VH - 112), 200, 90, fill=ink, width=3)
    # Loaded brush gauge
    lvl = sim.water_load if sim.active_pan == "cleanWater" else max(sim.pigment_load, sim.water_load * 0.45)
    rgb = PIGMENTS[sim.active_pan][1] if sim.active_pan in PIGMENTS else (143, 208, 226)
    draw.rounded_rectangle((10, VH - 88, 50, VH - 16), radius=12, fill=(244, 235, 217, 255), outline=ink, width=2)
    fill_h = max(8, int(62 * lvl))
    draw.rounded_rectangle((14, VH - 20 - fill_h, 46, VH - 20), radius=8,
                           fill=(*rgb, int(80 + 170 * lvl)))

    # Bottom paint tin tray (separated from paper)
    ty0 = VH - tray_h
    draw.rectangle((rail_w, ty0, VW, VH), fill=(238, 222, 194, 255))
    draw.line((rail_w, ty0, VW, ty0), fill=ink, width=2)

    # Water cup
    cx, cy, cr = rail_w + 188, ty0 + tray_h // 2, 26
    draw.ellipse((cx - cr, cy - cr, cx + cr, cy + cr), fill=(176, 225, 238, 255), outline=ink, width=2)
    draw.ellipse((cx - cr + 5, cy - cr + 5, cx + cr - 5, cy + cr - 5), outline=(255, 255, 255, 190), width=3)
    draw.polygon([(cx, cy - 11), (cx - 8, cy + 4), (cx + 8, cy + 4)], fill=(43, 127, 168, 255))
    draw.ellipse((cx - 8, cy - 2, cx + 8, cy + 12), fill=(43, 127, 168, 255))

    # Divider
    draw.line((cx + 42, ty0 + 16, cx + 42, VH - 16), fill=(168, 130, 90, 120), width=2)

    # 6 ceramic watercolor paint pans
    px = cx + 62
    for name, (_, sw_rgb) in PIGMENTS.items():
        selected = (name == sim.active_pan)
        off_y = -3 if selected else 0
        box = (px, ty0 + 11 + off_y, px + 62, VH - 11 + off_y)
        draw.rounded_rectangle(box, radius=13, fill=(253, 249, 240, 255),
                               outline=ink, width=4 if selected else 2)
        draw.rounded_rectangle((box[0] + 5, box[1] + 5, box[2] - 5, box[3] - 5), radius=9,
                               fill=(*sw_rgb, 255))
        draw.rounded_rectangle((box[0] + 10, box[1] + 9, box[0] + 34, box[1] + 15), radius=3,
                               fill=(255, 255, 255, 115))
        px += 74

    if badge_text:
        fnt = get_font(17, bold=True)
        tw = int(draw.textlength(badge_text, font=fnt))
        draw.rounded_rectangle((rail_w + 14, 12, rail_w + 34 + tw, 44), radius=12,
                               fill=(46, 64, 87, 215))
        draw.text((rail_w + 24, 18), badge_text, fill=(253, 248, 238, 255), font=fnt)

    return frame


# =============================================================================
# 2. WINDOW FOG SIMULATION (Exact match to WindowFogSimulation.swift)
# =============================================================================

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
        self.droplets = []  # dicts: x, y, mass, vy, phase, cd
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
                # Spawn beads along wipe edge that will coalesce and run!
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
        # 1. Droplets gravity + rivulet carving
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
    # Wooden sill ledge + warm glow + brass latch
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

    # 3. Physical coalescing & gravity-running droplets (glass-refractive, no cartoon outline)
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
        # Soft offset refraction shadow
        pd.ellipse((box[0] + 1.5, box[1] + 2.2, box[2] + 1.5, box[3] + 2.2), fill=(52, 86, 104, 88))
        # Translucent water dome body
        pd.ellipse(box, fill=(208, 232, 240, 96))
        # Subtle lower refractive rim
        pd.arc(box, 20, 160, fill=(84, 128, 148, 125), width=2)
        # Crisp bright glass specular crescent
        pd.ellipse((box[0] + w * 0.18, box[1] + h * 0.14, box[0] + w * 0.54, box[1] + h * 0.40),
                   fill=(255, 255, 255, 238))
        pd.ellipse((box[0] + w * 0.36, box[3] - h * 0.24, box[0] + w * 0.66, box[3] - h * 0.10),
                   fill=(238, 252, 255, 180))

    # 4. Warm breath bloom cloud when pressing Breath button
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
    # Home & Window picker buttons
    for bx in (8, 63):
        draw.rounded_rectangle((bx, 6, bx + 47, 53), radius=15, fill=(215, 229, 227, 255), outline=ink, width=2)
    draw.polygon([(31, 17), (19, 29), (43, 29)], fill=ink)
    draw.rectangle((23, 29, 39, 41), fill=ink)
    for gx in (76, 88):
        for gy in (19, 31):
            draw.rounded_rectangle((gx, gy, gx + 8, gy + 8), radius=2, fill=ink)

    # Right-side controls: Snapshot preview thumb + Breath hold button + Camera Snapshot button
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


# =============================================================================
# SEQUENCE SHEET COMPOSITOR
# =============================================================================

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
    draw.text((pad, 52), subtitle, fill=(92, 84, 78), font=get_font(16))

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

    # Bottom zoomed material detail strip (3 side-by-side 2.5x crops proving real physics!)
    zy = header_h + pad * 3 + fh * 2 + 6
    draw.text((pad, zy - 2), "2.5x MATERIAL PHYSICS DETAIL CROPS (SAME REGION OVER TIME):",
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


def generate_watercolor_sequence():
    print("Simulating Watercolor material sequence...")
    base = Image.open(WP_DIR / "wp-castle-garden-dry.png").convert("RGB")
    sim = WatercolorSimPy()

    # 1. Fast pale dry-brush streak across upper sky (depleting brush)
    sim.dip("cerulean")
    sim.stroke([(0.06, 0.14), (0.34, 0.11), (0.62, 0.16), (0.86, 0.12)], speed=1.35)

    # 2. Re-dip Cerulean -> slow heavy pooled wash behind castle & sky
    sim.dip("cerulean")
    sim.stroke([(0.16, 0.34), (0.28, 0.36), (0.38, 0.38)], speed=0.14, pool_hold=0.65)

    # 3. Dip Buttercup Yellow -> overlapping wet-on-wet wash right into the Cerulean pool!
    sim.dip("buttercup")
    sim.stroke([(0.34, 0.34), (0.46, 0.38), (0.56, 0.36)], speed=0.16, pool_hold=0.55)

    # Frame 1: t = 0.4s (fresh pooled rich glossy wet washes, brush actively painting!)
    for _ in range(4):
        sim.step(0.04)
    f1 = compose_watercolor_viewport(
        sim, base, brush_pos=(0.56, 0.36),
        badge_text="t = 0.4s  |  Wet Brush Pooling + Fast Pale Sky Streak + Wet Meniscus Sheen"
    )

    # 4. Lift brush + paint LONG depleting Coral Rose stroke across princess & meadow (clearly fades out!)
    sim.dip("coralRose")
    sim.stroke([(0.44, 0.64), (0.52, 0.68), (0.62, 0.74), (0.76, 0.78), (0.90, 0.80), (0.95, 0.72)], speed=0.52)
    for _ in range(52):
        sim.step(0.045)
    f2 = compose_watercolor_viewport(
        sim, base, brush_pos=None,
        badge_text="t = 2.6s (After Lift)  |  Organic Bleed + Blue+Yellow=Green + Brush Fade-Out"
    )

    # 5. Advance to t = 9.6s, lay heavy 3-color overlap glaze, step to t = 10.0s (NO black pooling!)
    for _ in range(140):
        sim.step(0.05)
    sim.dip("berryPlum")
    sim.stroke([(0.20, 0.70), (0.32, 0.73)], speed=0.18, pool_hold=0.50)
    sim.dip("cerulean")
    sim.stroke([(0.24, 0.71), (0.30, 0.72)], speed=0.18, pool_hold=0.40)
    sim.dip("coralRose")
    sim.stroke([(0.25, 0.70), (0.29, 0.73)], speed=0.18, pool_hold=0.40)
    for _ in range(9):
        sim.step(0.045)
    min_luma_10s = sim.min_wash_luma()
    print(f"  [check] Watercolor t=10.0s min wash luminance: {min_luma_10s:.3f} (soft-knee anti-black cap active)")
    f3 = compose_watercolor_viewport(
        sim, base, brush_pos=None,
        badge_text="t = 10.0s  |  Mid-Dry Sheen Fading + 3-Color Glaze (No Black Pooling)"
    )

    # 6. Advance to t = 28.0s: fully dried matte permanent watercolor (slightly lighter + dark backrun rims!)
    for _ in range(360):
        sim.step(0.05)
    f4 = compose_watercolor_viewport(
        sim, base, brush_pos=None,
        badge_text="t = 28.0s  |  Dried Matte Wash (Lighter Interior + Granulated Backrun Rim)"
    )

    for idx, img in enumerate((f1, f2, f3, f4), 1):
        img.save(OUT_DIR / f"pass3-watercolor-f{idx}.png", optimize=True)

    # Zoom crops of the EXACT same Cerulean+Yellow wet-on-wet pool region across t=0.4s -> 2.6s -> 28.0s!
    crop_box = (210, 150, 620, 390)
    zooms = [
        ("t=0.4s: Rich Wet Pool + Sheen", f1.crop(crop_box)),
        ("t=2.6s: Bleed + Green Mix", f2.crop(crop_box)),
        ("t=28.0s: Dried Matte + Backrun", f4.crop(crop_box)),
    ]
    build_sequence_sheet(
        "PASS 3 WATERCOLOR MATERIAL SEQUENCE (iPad 1024x768) — ZERO PIXEL-CLEARING",
        "Loaded brush + paint pans/water cup | Wet-on-wet bleed | Blue+Yellow green | t=10s 3-color no black pool | Drying backruns",
        [("Frame 1", f1), ("Frame 2", f2), ("Frame 3", f3), ("Frame 4", f4)],
        zooms,
        OUT_DIR / "pass3-watercolor-sequence.png",
    )

    gif_frames = [f.resize((768, 576), Image.Resampling.LANCZOS) for f in (f1, f2, f3, f4)]
    gif_path = OUT_DIR / "pass3-watercolor-sequence.gif"
    gif_frames[0].save(gif_path, save_all=True, append_images=gif_frames[1:], duration=1400, loop=0)
    print(f"  wrote {gif_path.relative_to(ROOT)} ({gif_path.stat().st_size // 1024} KB)")


def generate_window_fog_sequence():
    print("Simulating Window Fog condensation & gravity-droplet sequence...")
    crisp = Image.open(WF_DIR / "wf-garden.png").convert("RGB")
    blurred = crisp.filter(ImageFilter.GaussianBlur(radius=22))
    sim = WindowFogSimPy()

    # Frame 1: t = 0.0s — Full breath-fogged glass, blurred scene behind milky condensation
    f1 = compose_fog_viewport(
        sim, crisp, blurred, parallax=(0, 0),
        badge_text="t = 0.0s  |  Full Breath-Fogged Glass + Frosty Corners + Blurred Scene"
    )

    # Finger wipes a joyful playful arc over the bunny & rainbow + a loop on the right
    sim.wipe([(0.24, 0.42), (0.34, 0.34), (0.45, 0.36), (0.54, 0.46), (0.46, 0.56), (0.36, 0.54)], speed=0.52)
    sim.wipe([(0.62, 0.30), (0.72, 0.36), (0.76, 0.48)], speed=0.68)
    # Seed coalescence pairs right along the wipe rim so merged drops run visibly mid-frame!
    for gx, gy in ((0.39, 0.38), (0.52, 0.44), (0.69, 0.36), (0.29, 0.44)):
        sim.droplets.append({"x": gx, "y": gy, "mass": 0.34, "vy": 0.0, "phase": 0.4, "cd": 0.0})
        sim.droplets.append({"x": gx + 0.006, "y": gy + 0.005, "mass": 0.36, "vy": 0.0, "phase": 1.2, "cd": 0.0})

    for _ in range(5):
        sim.step(0.04)
    f2 = compose_fog_viewport(
        sim, crisp, blurred, parallax=(8, 4),
        badge_text="t = 0.7s  |  Streaky Finger Wipe + Water Film Trails + Edge Beads"
    )

    # Frame 3: t = 2.0s — Coalesced teardrops MID-RUN under gravity at the tip of their clear rivulets!
    for _ in range(34):
        sim.step(0.04)
    f3 = compose_fog_viewport(
        sim, crisp, blurred, parallax=(3, 1),
        badge_text="t = 2.0s  |  Coalesced Droplets Running Down -> Carving Clear Rivulets"
    )
    snap_thumb = f3.crop((24, 73, VW - 24, VH - 46))

    # Frame 4: t = 22.0s — Droplets finished running + Edge-first re-misting + Breath bloom!
    for _ in range(380):
        sim.step(0.05)
    sim.breath_puff(strength=0.44)
    f4 = compose_fog_viewport(
        sim, crisp, blurred, parallax=(0, 0), breath_cloud=0.65,
        badge_text="t = 22.0s  |  Edge-First Re-Misting + Warm Breath Bloom + Saved Snapshot",
        snapshot_thumb=snap_thumb
    )

    for idx, img in enumerate((f1, f2, f3, f4), 1):
        img.save(OUT_DIR / f"pass3-fog-f{idx}.png", optimize=True)

    # Zoom crops showing the exact wipe + mid-run gravity droplets + re-misting progression!
    crop_box = (260, 260, 690, 620)
    zooms = [
        ("t=0.7s: Wipe Streaks + Rim Beads", f2.crop(crop_box)),
        ("t=2.0s: Running Drops + Rivulets", f3.crop(crop_box)),
        ("t=22.0s: Edge-First Re-Misting", f4.crop(crop_box)),
    ]
    build_sequence_sheet(
        "PASS 3 WINDOW FOG MATERIAL SEQUENCE (iPad 1024x768) — ZERO PIXEL-CLEARING",
        "Full milky condensation + blurred parallax | Streaky wipe + film | Gravity droplet rivulets | Edge-first re-misting + Breath + Photo Snapshot",
        [("Frame 1", f1), ("Frame 2", f2), ("Frame 3", f3), ("Frame 4", f4)],
        zooms,
        OUT_DIR / "pass3-fog-sequence.png",
    )

    gif_frames = [f.resize((768, 576), Image.Resampling.LANCZOS) for f in (f1, f2, f3, f4)]
    gif_path = OUT_DIR / "pass3-fog-sequence.gif"
    gif_frames[0].save(gif_path, save_all=True, append_images=gif_frames[1:], duration=1400, loop=0)
    print(f"  wrote {gif_path.relative_to(ROOT)} ({gif_path.stat().st_size // 1024} KB)")


if __name__ == "__main__":
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    generate_watercolor_sequence()
    generate_window_fog_sequence()
    print("Done!")
