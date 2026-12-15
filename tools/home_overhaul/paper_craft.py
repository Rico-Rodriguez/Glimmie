"""Pure-Pillow paper craft texture, warm near-black clamp, and bottom-seated cutout utilities."""
from __future__ import annotations

import math
import random
from PIL import Image, ImageChops, ImageDraw, ImageFilter


def make_paper_grain_tile(size: int = 512, seed: int = 409) -> Image.Image:
    """Seamless warm uncoated picture-book paper grain tile (mode 'L')."""
    rng = random.Random(seed)
    base = Image.new("L", (size, size), 128)
    draw = ImageDraw.Draw(base)

    # Soft organic pulp warmth waves
    for _ in range(260):
        x = rng.randint(0, size - 1)
        y = rng.randint(0, size - 1)
        r = rng.randint(14, 38)
        v = rng.randint(120, 136)
        for dx in (-size, 0, size):
            for dy in (-size, 0, size):
                if -r <= x + dx <= size + r and -r <= y + dy <= size + r:
                    draw.ellipse((x + dx - r, y + dy - r, x + dx + r, y + dy + r), fill=v)

    base = base.filter(ImageFilter.GaussianBlur(radius=7.0))
    draw = ImageDraw.Draw(base)

    # Fine cotton-rag paper fibers (subtle, never noisy)
    for _ in range(3200):
        x0 = rng.uniform(0, size)
        y0 = rng.uniform(0, size)
        ang = rng.uniform(0, math.pi * 2.0)
        length = rng.uniform(3.5, 8.0)
        x1 = x0 + math.cos(ang) * length
        y1 = y0 + math.sin(ang) * length
        v = rng.choice((114, 119, 137, 142))
        for dx in (-size, 0, size):
            for dy in (-size, 0, size):
                if -12 <= x0 + dx <= size + 12 and -12 <= y0 + dy <= size + 12:
                    draw.line((x0 + dx, y0 + dy, x1 + dx, y1 + dy), fill=v, width=1)

    return base.filter(ImageFilter.GaussianBlur(radius=0.55))


def _tile_greyscale(tile: Image.Image, width: int, height: int) -> Image.Image:
    tw, th = tile.size
    out = Image.new("L", (width, height))
    for y in range(0, height, th):
        for x in range(0, width, tw):
            out.paste(tile, (x, y))
    return out


def _clamp_lut(min_v: int = 40, max_v: int = 253) -> list[int]:
    return [min_v if i < min_v else (max_v if i > max_v else i) for i in range(256)]


_RGB_CLAMP = _clamp_lut(40, 253) * 3


def count_near_black(img: Image.Image, threshold: int = 32) -> int:
    if img.mode == "RGBA":
        return sum(
            1
            for r, g, b, a in img.getdata()
            if a >= 24 and r < threshold and g < threshold and b < threshold
        )
    return sum(
        1
        for r, g, b in img.convert("RGB").getdata()
        if r < threshold and g < threshold and b < threshold
    )


def apply_paper_grain_rgb(img: Image.Image, tile: Image.Image, strength: float = 0.16) -> Image.Image:
    """Apply subtle matte storybook paper grain to an RGB scene backdrop."""
    rgb = img.convert("RGB")
    w, h = rgb.size
    tiled = _tile_greyscale(tile, w, h)
    tiled_rgb = Image.merge("RGB", (tiled, tiled, tiled))
    soft = ImageChops.soft_light(rgb, tiled_rgb)
    blended = Image.blend(rgb, soft, max(0.0, min(1.0, strength)))
    return blended.point(_RGB_CLAMP)


def apply_paper_grain_rgba(img: Image.Image, tile: Image.Image, strength: float = 0.14) -> Image.Image:
    """Apply subtle paper grain strictly inside RGBA silhouette, keeping alpha crisp."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
    r_ch, g_ch, b_ch, a_ch = rgba.split()
    rgb = Image.merge("RGB", (r_ch, g_ch, b_ch))
    tiled = _tile_greyscale(tile, w, h)
    tiled_rgb = Image.merge("RGB", (tiled, tiled, tiled))
    soft = ImageChops.soft_light(rgb, tiled_rgb)
    blended = Image.blend(rgb, soft, max(0.0, min(1.0, strength))).point(_RGB_CLAMP)
    out = blended.convert("RGBA")
    out.putalpha(a_ch)
    return out


def trim_and_seat_rgba(
    img: Image.Image,
    target_w: int,
    target_h: int,
    max_w: int,
    max_h: int,
    bottom_y: int,
) -> Image.Image:
    """Crop tight to visible alpha, scale cleanly, center horizontally, and seat bottom flush at bottom_y."""
    rgba = img.convert("RGBA")
    alpha = rgba.getchannel("A")
    mask = alpha.point(lambda a: 255 if a >= 16 else 0)
    bbox = mask.getbbox()
    if bbox is None:
        return rgba.resize((target_w, target_h), Image.Resampling.LANCZOS)

    cropped = rgba.crop(bbox)
    cw, ch = cropped.size
    scale = min(max_w / max(1, cw), max_h / max(1, ch))
    nw = max(1, int(round(cw * scale)))
    nh = max(1, int(round(ch * scale)))
    resized = cropped.resize((nw, nh), Image.Resampling.LANCZOS)

    canvas = Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    px = (target_w - nw) // 2
    py = max(0, bottom_y - nh)
    canvas.paste(resized, (px, py), resized)
    return canvas
