#!/usr/bin/env python3
"""Process generated Bluey picture-book Bubble Garden overhaul assets.

Outputs (all zero near-black RGB < 32):
- App/Resources/Games/BubbleGarden/scene-twilight.png (2048x1536 RGB)
- App/Resources/Games/BubbleGarden/soap-bottle.png    (512x512 RGBA, seated wooden coaster)
- App/Resources/Games/BubbleGarden/bubble-wand.png    (512x512 RGBA, transparent hollow hoop)
- App/Resources/Games/BubbleGarden/wand-icon.png      (256x256 RGBA, tilted rail/button icon)
"""
from __future__ import annotations

import json
import math
from collections import deque
from pathlib import Path
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "App/Resources/Games/BubbleGarden"
BRAIN = Path(
    "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/6204abcd-f146-46dc-b279-99a42b8c1315"
)


def latest_match(prefix: str) -> Path:
    matches = sorted(BRAIN.glob(f"{prefix}*.jpg")) + sorted(BRAIN.glob(f"{prefix}*.png"))
    if not matches:
        raise FileNotFoundError(f"Missing generated asset matching {prefix}* in {BRAIN}")
    return matches[-1]


def count_near_black(img: Image.Image, threshold: int = 32) -> int:
    if img.mode == "RGBA":
        return sum(1 for r, g, b, a in img.get_flattened_data() if a >= 24 and r < threshold and g < threshold and b < threshold)
    return sum(1 for r, g, b in img.convert("RGB").get_flattened_data() if r < threshold and g < threshold and b < threshold)


def lift_near_black_rgb(img: Image.Image, floor: int = 40) -> Image.Image:
    rgb = img.convert("RGB")
    px = rgb.load()
    w, h = rgb.size
    for y in range(h):
        for x in range(w):
            r, g, b = px[x, y]
            if r < floor and g < floor and b < floor:
                scale = floor / max(1, max(r, g, b))
                px[x, y] = (
                    min(255, max(floor + 6, int(r * scale) + 8)),
                    min(255, max(floor + 2, int(g * scale) + 4)),
                    min(255, max(floor, int(b * scale))),
                )
    return rgb


def lift_near_black_rgba(img: Image.Image, floor: int = 42) -> Image.Image:
    rgba = img.convert("RGBA")
    px = rgba.load()
    w, h = rgba.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a >= 16 and r < floor and g < floor and b < floor:
                px[x, y] = (min(255, max(floor + 12, r + 24)), min(255, max(floor + 6, g + 18)), min(255, max(floor + 2, b + 14)), a)
    return rgba


def process_twilight_scene() -> None:
    src = latest_match("twilight_garden_scene_")
    im = Image.open(src).convert("RGB")
    im = im.resize((2048, 1536), Image.Resampling.LANCZOS)
    im = ImageEnhance.Color(im).enhance(1.06)
    im = ImageEnhance.Contrast(im).enhance(1.03)
    im = im.filter(ImageFilter.UnsharpMask(radius=1.0, percent=55, threshold=3))
    im = lift_near_black_rgb(im, floor=40)
    assert count_near_black(im) == 0
    dst = OUT / "scene-twilight.png"
    im.save(dst, "PNG", optimize=True)
    print(f"Wrote {dst.name}: {im.size}, {dst.stat().st_size // 1024} KB, near-black=0")


def flood_background(rgb: Image.Image, thresh: int, chroma_max: int, seeds: list[tuple[int, int]] | None = None) -> list[list[bool]]:
    w, h = rgb.size
    px = rgb.load()
    bg = [[False] * w for _ in range(h)]
    q: deque[tuple[int, int]] = deque()

    def is_bg(r: int, g: int, b: int, t: int) -> bool:
        return min(r, g, b) >= t and (max(r, g, b) - min(r, g, b)) <= chroma_max

    if seeds is None:
        for x in range(w):
            for y in (0, h - 1):
                if is_bg(*px[x, y], thresh - 8):
                    bg[y][x] = True
                    q.append((x, y))
        for y in range(h):
            for x in (0, w - 1):
                if not bg[y][x] and is_bg(*px[x, y], thresh - 8):
                    bg[y][x] = True
                    q.append((x, y))
    else:
        for sx, sy in seeds:
            if 0 <= sx < w and 0 <= sy < h and not bg[sy][sx] and is_bg(*px[sx, sy], thresh):
                bg[sy][sx] = True
                q.append((sx, sy))

    while q:
        cx, cy = q.popleft()
        for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
            if 0 <= nx < w and 0 <= ny < h and not bg[ny][nx]:
                if is_bg(*px[nx, ny], thresh):
                    bg[ny][nx] = True
                    q.append((nx, ny))
    return bg


def apply_alpha_defringe(rgb: Image.Image, bg: list[list[bool]], bright_cut: int = 232) -> Image.Image:
    w, h = rgb.size
    px = rgb.load()
    rgba = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    out = rgba.load()

    for y in range(h):
        for x in range(w):
            if bg[y][x]:
                continue
            r, g, b = px[x, y]
            near_bg = False
            for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                if 0 <= nx < w and 0 <= ny < h and bg[ny][nx]:
                    near_bg = True
                    break
            if not near_bg:
                out[x, y] = (r, g, b, 255)
            else:
                lum = (r + g + b) / 3.0
                sat = max(r, g, b) - min(r, g, b)
                if lum >= bright_cut and sat <= 24:
                    alpha = int(max(0, min(255, (250 - lum) / max(1.0, (250 - bright_cut)) * 255)))
                else:
                    alpha = 236
                if alpha > 8:
                    # Gentle white fringe removal
                    a_f = alpha / 255.0
                    nr = int(max(0, min(255, (r - 255 * (1 - a_f) * 0.45) / max(0.35, a_f * 0.55 + 0.45))))
                    ng = int(max(0, min(255, (g - 255 * (1 - a_f) * 0.45) / max(0.35, a_f * 0.55 + 0.45))))
                    nb = int(max(0, min(255, (b - 255 * (1 - a_f) * 0.45) / max(0.35, a_f * 0.55 + 0.45))))
                    out[x, y] = (nr, ng, nb, alpha)
    return rgba


def keep_main_components(rgba: Image.Image, min_area: int = 120) -> Image.Image:
    w, h = rgba.size
    px = rgba.load()
    vis = [[False] * w for _ in range(h)]
    comps: list[list[tuple[int, int]]] = []
    for y in range(h):
        for x in range(w):
            if px[x, y][3] >= 16 and not vis[y][x]:
                comp: list[tuple[int, int]] = []
                q = deque([(x, y)])
                vis[y][x] = True
                while q:
                    cx, cy = q.popleft()
                    comp.append((cx, cy))
                    for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
                        if 0 <= nx < w and 0 <= ny < h and not vis[ny][nx] and px[nx, ny][3] >= 16:
                            vis[ny][nx] = True
                            q.append((nx, ny))
                comps.append(comp)
    for comp in comps:
        if len(comp) < min_area:
            for cx, cy in comp:
                px[cx, cy] = (0, 0, 0, 0)
    return rgba


def process_soap_bottle() -> None:
    src = latest_match("soap_bottle_prop_")
    rgb = Image.open(src).convert("RGB")
    w, h = rgb.size
    px = rgb.load()
    # Border flood-fill that cleans pure white AND the faint pale beige cast shadow outside the
    # dark cocoa-brown wooden coaster outline (coaster outline has r<165, wood has b<115 & chroma>55,
    # whereas pale shadow has r>=190, g>=170, b>=150 and chroma<=44).
    bg = [[False] * w for _ in range(h)]
    q: deque[tuple[int, int]] = deque()

    def is_outer_bg_or_shadow(x: int, y: int) -> bool:
        r, g, b = px[x, y]
        lum_min = min(r, g, b)
        chroma = max(r, g, b) - lum_min
        if lum_min >= 224 and chroma <= 24:
            return True
        # Below the coaster top rim (lower 35%), allow pale desaturated cast shadow to wash away up to the dark brown outline
        if y >= int(h * 0.68) and r >= 188 and g >= 170 and b >= 148 and chroma <= 46:
            return True
        return False

    for x in range(w):
        for y in (0, h - 1):
            if is_outer_bg_or_shadow(x, y):
                bg[y][x] = True
                q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            if not bg[y][x] and is_outer_bg_or_shadow(x, y):
                bg[y][x] = True
                q.append((x, y))

    while q:
        cx, cy = q.popleft()
        for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
            if 0 <= nx < w and 0 <= ny < h and not bg[ny][nx]:
                if is_outer_bg_or_shadow(nx, ny):
                    bg[ny][nx] = True
                    q.append((nx, ny))

    rgba = apply_alpha_defringe(rgb, bg, bright_cut=222)
    rgba = keep_main_components(rgba, min_area=400)

    bbox = rgba.getbbox()
    assert bbox is not None
    crop = rgba.crop(bbox)
    cw, ch = crop.size
    out_size = 512
    target_h = int(out_size * 0.90)
    target_w = int(out_size * 0.88)
    scale = min(target_w / cw, target_h / ch)
    nw, nh = max(1, int(round(cw * scale))), max(1, int(round(ch * scale)))
    resized = crop.resize((nw, nh), Image.Resampling.LANCZOS)

    canvas = Image.new("RGBA", (out_size, out_size), (0, 0, 0, 0))
    px = (out_size - nw) // 2
    py = out_size - nh - 16
    canvas.paste(resized, (px, py), resized)
    canvas = lift_near_black_rgba(canvas, floor=42)
    assert count_near_black(canvas) == 0
    dst = OUT / "soap-bottle.png"
    canvas.save(dst, "PNG", optimize=True)
    print(f"Wrote {dst.name}: {canvas.size}, {dst.stat().st_size // 1024} KB, bbox={(px, py, px + nw, py + nh)}, near-black=0")


def process_bubble_wand() -> dict[str, float]:
    src = latest_match("bubble_wand_prop_")
    rgb = Image.open(src).convert("RGB")
    w, h = rgb.size

    # 1. Outer background flood-fill from borders
    bg = flood_background(rgb, thresh=234, chroma_max=22)

    # 2. Find the largest interior enclosed white cavity (the hollow ring inside the wand hoop!)
    px = rgb.load()
    vis = [[bg[y][x] for x in range(w)] for y in range(h)]
    best_hole: list[tuple[int, int]] = []
    for y in range(int(h * 0.12), int(h * 0.55)):
        for x in range(int(w * 0.25), int(w * 0.75)):
            if not vis[y][x]:
                r, g, b = px[x, y]
                if min(r, g, b) >= 235 and (max(r, g, b) - min(r, g, b)) <= 20:
                    comp: list[tuple[int, int]] = []
                    q = deque([(x, y)])
                    vis[y][x] = True
                    while q:
                        cx, cy = q.popleft()
                        comp.append((cx, cy))
                        for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
                            if 0 <= nx < w and 0 <= ny < h and not vis[ny][nx]:
                                nr, ng, nb = px[nx, ny]
                                if min(nr, ng, nb) >= 232 and (max(nr, ng, nb) - min(nr, ng, nb)) <= 22:
                                    vis[ny][nx] = True
                                    q.append((nx, ny))
                    if len(comp) > len(best_hole):
                        best_hole = comp

    assert len(best_hole) > 5000, f"Could not locate hollow wand hoop interior (found {len(best_hole)} px)"
    hx_min = min(x for x, _ in best_hole)
    hx_max = max(x for x, _ in best_hole)
    hy_min = min(y for _, y in best_hole)
    hy_max = max(y for _, y in best_hole)
    hole_cx = (hx_min + hx_max) / 2.0
    hole_cy = (hy_min + hy_max) / 2.0
    hole_r = ((hx_max - hx_min) + (hy_max - hy_min)) / 4.0

    # Merge interior hoop hole into bg mask so it becomes 100% transparent!
    for hx, hy in best_hole:
        bg[hy][hx] = True

    rgba = apply_alpha_defringe(rgb, bg, bright_cut=232)
    rgba = keep_main_components(rgba, min_area=400)

    bbox = rgba.getbbox()
    assert bbox is not None
    crop = rgba.crop(bbox)
    cw, ch = crop.size
    rel_hx = hole_cx - bbox[0]
    rel_hy = hole_cy - bbox[1]

    out_size = 512
    target_h = int(out_size * 0.90)
    target_w = int(out_size * 0.78)
    scale = min(target_w / cw, target_h / ch)
    nw, nh = max(1, int(round(cw * scale))), max(1, int(round(ch * scale)))
    resized = crop.resize((nw, nh), Image.Resampling.LANCZOS)

    canvas = Image.new("RGBA", (out_size, out_size), (0, 0, 0, 0))
    # Center horizontally on the hoop center so hoopCenterX == 0.50!
    ox = int(round(out_size * 0.5 - rel_hx * scale))
    oy = (out_size - nh) // 2
    canvas.paste(resized, (ox, oy), resized)
    canvas = lift_near_black_rgba(canvas, floor=42)
    assert count_near_black(canvas) == 0

    final_cx = (ox + rel_hx * scale) / out_size
    final_cy = (oy + rel_hy * scale) / out_size
    final_r = (hole_r * scale) / out_size
    # Verify exact center pixel of hoop is transparent
    center_alpha = canvas.getpixel((int(round(final_cx * out_size)), int(round(final_cy * out_size))))[3]
    assert center_alpha == 0, f"Hoop interior is not transparent: alpha={center_alpha}"

    dst = OUT / "bubble-wand.png"
    canvas.save(dst, "PNG", optimize=True)
    metrics = {
        "hoop_cx": round(final_cx, 4),
        "hoop_cy": round(final_cy, 4),
        "hoop_inner_r": round(final_r, 4),
    }
    print(f"Wrote {dst.name}: {canvas.size}, {dst.stat().st_size // 1024} KB, metrics={metrics}, near-black=0")

    # Build crisp 256x256 wand-icon.png with shimmering iridescent soap film inside the hollow hoop + tilted pose
    icon_base = canvas.copy()
    film = Image.new("RGBA", (out_size, out_size), (0, 0, 0, 0))
    fd = ImageDraw.Draw(film)
    cx_px, cy_px, r_px = final_cx * out_size, final_cy * out_size, final_r * out_size
    fd.ellipse((cx_px - r_px, cy_px - r_px, cx_px + r_px, cy_px + r_px), fill=(195, 240, 248, 128))
    fd.arc((cx_px - r_px * 0.9, cy_px - r_px * 0.9, cx_px + r_px * 0.9, cy_px + r_px * 0.9), 205, 325, fill=(249, 184, 210, 175), width=10)
    fd.arc((cx_px - r_px * 0.9, cy_px - r_px * 0.9, cx_px + r_px * 0.9, cy_px + r_px * 0.9), 25, 145, fill=(252, 229, 143, 165), width=9)
    fd.arc((cx_px - r_px * 0.68, cy_px - r_px * 0.68, cx_px + r_px * 0.45, cy_px + r_px * 0.45), 202, 256, fill=(255, 255, 255, 235), width=12)
    # Composite film BEHIND wand ring
    icon_composed = Image.alpha_composite(film, icon_base)
    tilted = icon_composed.rotate(-34, resample=Image.Resampling.BICUBIC, expand=True)
    tb = tilted.getbbox()
    if tb:
        tilted = tilted.crop(tb)
    tw, th = tilted.size
    isc = min(220 / tw, 220 / th)
    iw, ih = max(1, int(round(tw * isc))), max(1, int(round(th * isc)))
    icon_256 = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    icon_256.paste(tilted.resize((iw, ih), Image.Resampling.LANCZOS), ((256 - iw) // 2, (256 - ih) // 2))
    icon_256 = lift_near_black_rgba(icon_256, floor=42)
    assert count_near_black(icon_256) == 0
    icon_256.save(OUT / "wand-icon.png", "PNG", optimize=True)
    print(f"Wrote wand-icon.png: {icon_256.size}, {(OUT / 'wand-icon.png').stat().st_size // 1024} KB, near-black=0")
    return metrics


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    process_twilight_scene()
    process_soap_bottle()
    metrics = process_bubble_wand()
    print("METRICS_JSON=" + json.dumps(metrics))


if __name__ == "__main__":
    main()
