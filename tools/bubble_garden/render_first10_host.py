#!/usr/bin/env python3
"""HOST RENDER sample sequence for the Bubble Garden first-10-seconds pass.

Replays the seeded entry bubbles, in-bubble full-strength reveal, pop-on-contact
burst, and glide-to-seat geometry from BubbleGardenMotion/BubbleGardenRoom
against the production scene/reveal/bottle/wand assets. Pure Python + Pillow;
this is not an iOS Simulator capture and every sheet says so.

Usage: python3 tools/bubble_garden/render_first10_host.py [output-dir]
"""
from __future__ import annotations

import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
from render_overhaul_host import (  # noqa: E402
    BG_RES,
    RAIL_H,
    aspect_fill,
    draw_grounded_bottle_and_tether,
    draw_pop_spray_and_pond,
    draw_separated_rail,
    draw_soap_shell,
    draw_wand_at,
    font,
    layout_radius,
    seated_reveal_center,
    wand_rest,
)

W, H = 1024, 709  # stage; viewport adds the rail
SCENE = "meadow"

# Mirror of BubbleGardenSim.seedEntryBubbles
SEEDS = [
    ("bunny", 0, 0.34, 0.26, 1.28),
    ("butterfly", 0, 0.58, 0.20, 1.12),
    ("daisy", 1, 0.80, 0.34, 1.22),
    ("ladybug", 2, 0.66, 0.54, 1.05),
]


def reveal_pose(elapsed: float) -> tuple[float, float, float]:
    """Mirror of BubbleGardenMotion.revealPose (glide, scale, lift)."""
    if elapsed >= 0.78:
        return 1.0, 1.0, 0.0
    if elapsed <= 0:
        return 0.0, 0.55, 0.0
    if elapsed < 0.16:
        t = elapsed / 0.16
        c1, c3 = 1.70158, 2.70158
        ease = 1 + c3 * (t - 1) ** 3 + c1 * (t - 1) ** 2
        return 0.0, 0.55 + 0.75 * ease, 0.0
    u = (elapsed - 0.16) / 0.62
    glide = u * u * (3 - 2 * u)
    return glide, 1.30 - 0.30 * glide + math.sin(u * math.pi) * 0.04, math.sin(u * math.pi) * 26


def paste_reveal(stage: Image.Image, kind: str, variant: int, cx: float, cy: float,
                 side: float, alpha: float = 1.0) -> None:
    spr = Image.open(BG_RES / f"reveal-{kind}-v{variant}.png").convert("RGBA")
    spr = spr.resize((int(round(side)), int(round(side))), Image.Resampling.LANCZOS)
    if alpha < 1.0:
        a = spr.getchannel("A").point(lambda v: int(v * alpha))
        spr.putalpha(a)
    stage.alpha_composite(spr, (int(round(cx - side / 2)), int(round(cy - side / 2))))


def draw_bubble(stage: Image.Image, kind: str, variant: int, cx: float, cy: float,
                radius: float, film_angle: float) -> None:
    # Creature clearly inside (Room: side = radius*1.5, opacity 1.0, under shell)
    paste_reveal(stage, kind, variant, cx, cy + radius * 0.06, radius * 1.5, alpha=1.0)
    draw_soap_shell(stage, cx, cy, radius, wobble_amp=0.05, wobble_angle=0.6,
                    hex_amp=0.015, film_angle=film_angle)


def seeded_bubbles(skip: str | None = None) -> list[tuple[str, int, float, float, float]]:
    base = layout_radius(W, H)
    return [
        (kind, var, ux * W, uy * H, base * factor)
        for kind, var, ux, uy, factor in SEEDS if kind != skip
    ]


def bunny_pop_point() -> tuple[float, float, float]:
    base = layout_radius(W, H)
    return 0.34 * W, 0.26 * H, base * 1.28


def bunny_seated_center() -> tuple[float, float, float]:
    px, py, _ = bunny_pop_point()
    cx, cy = seated_reveal_center(px, py, "bunny", SCENE, W, H)
    base_side = layout_radius(W, H) * 2.25
    anchor_y = min(H - 6, cy + base_side * 0.12)
    clamped_x = min(W - base_side * 0.5, max(base_side * 0.5, cx))
    top_y = max(4.0, anchor_y - base_side)
    return clamped_x, top_y + base_side / 2, base_side


def touch_ring(stage: Image.Image, cx: float, cy: float) -> None:
    ov = Image.new("RGBA", stage.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    d.ellipse((cx - 34, cy - 34, cx + 34, cy + 34), outline=(255, 255, 255, 235), width=5)
    d.ellipse((cx - 34, cy - 34, cx + 34, cy + 34), outline=(46, 64, 87, 160), width=2)
    d.ellipse((cx - 7, cy - 7, cx + 7, cy + 7), fill=(255, 255, 255, 235))
    stage.alpha_composite(ov)


def frame(draw_fn) -> Image.Image:
    canvas = Image.new("RGBA", (W, H + RAIL_H), (253, 248, 238, 255))
    draw_separated_rail(canvas, W, can_undo=True)
    stage = aspect_fill(Image.open(BG_RES / f"scene-{SCENE}.png").convert("RGB"), W, H).convert("RGBA")
    draw_fn(stage)
    canvas.alpha_composite(stage, (0, RAIL_H))
    return canvas.convert("RGB")


def base_stage(stage: Image.Image, skip: str | None = None, extra_bubbles=()) -> None:
    draw_grounded_bottle_and_tether(stage, W, H, wand_rest(W, H), 14, film=1.0)
    for i, (kind, var, cx, cy, r) in enumerate(seeded_bubbles(skip) + list(extra_bubbles)):
        draw_bubble(stage, kind, var, cx, cy, r, film_angle=0.4 + i * 1.3)
    draw_wand_at(stage, W, H, wand_rest(W, H), 14, film=1.0)


def draw_bunny_reveal(stage: Image.Image, elapsed: float) -> None:
    px, py, _ = bunny_pop_point()
    sx, sy, base_side = bunny_seated_center()
    glide, scale, lift = reveal_pose(elapsed)
    cx = px + (sx - px) * glide
    cy = py + (sy - py) * glide - lift
    # Seat shadow stays at the landing spot while gliding.
    ov = Image.new("RGBA", stage.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    d.ellipse((sx - base_side * 0.30, sy + base_side * 0.38, sx + base_side * 0.30, sy + base_side * 0.52),
              fill=(58, 84, 64, 70))
    if 0 < glide < 1:
        for step in range(1, 14):
            u = step / 14
            gx = px + (sx - px) * u
            gy = py + (sy - py) * u - math.sin(u * math.pi) * 26
            d.ellipse((gx - 4, gy - 4, gx + 4, gy + 4), fill=(255, 255, 255, 150))
    stage.alpha_composite(ov)
    paste_reveal(stage, "bunny", 0, cx, cy, base_side * scale)


def build_frames() -> list[tuple[str, str, Image.Image]]:
    px, py, pr = bunny_pop_point()
    frames = []

    frames.append((
        "1-entry-seeded.png",
        "1  Entry: 4 large seeded bubbles, creature clearly inside each",
        frame(lambda st: base_stage(st)),
    ))

    def burst(st: Image.Image) -> None:
        draw_bunny_reveal(st, 0.11)  # burst peak, ~1.37x at the pop point
        base_stage(st, skip="bunny")
        draw_pop_spray_and_pond(st, px, py, pr, t=0.25)
        touch_ring(st, px, py)

    frames.append((
        "2-pop-burst.png",
        "2  Touch bunny bubble: pop on contact, burst big at pop point",
        frame(burst),
    ))

    def glide(st: Image.Image) -> None:
        draw_bunny_reveal(st, 0.47)
        base_stage(st, skip="bunny")

    frames.append((
        "3-glide-to-seat.png",
        "3  Bunny glides on an arc to its seated garden spot",
        frame(glide),
    ))

    def seated_and_blow(st: Image.Image) -> None:
        draw_bunny_reveal(st, 0.78)
        wx, wy = wand_rest(W, H)
        base = layout_radius(W, H)
        # Quick tap on empty sky blows the next story bubble (sunflower) from
        # the wand (spawnTapBubbleFromWand geometry, sequence 4 -> 5), shown
        # ~0.8s into its rise.
        r = base * 1.14
        angle = -math.pi * 0.42 + ((5 % 5) - 2) * 0.22
        spawn_x = wx + math.cos(angle) * (r + 18)
        spawn_y = wy + math.sin(angle) * (r + 22)
        new_bubble = ("sunflower", 1, spawn_x + 16, spawn_y - 78, r)
        base_stage(st, skip="bunny", extra_bubbles=[new_bubble])
        touch_ring(st, W * 0.40, H * 0.14)

    frames.append((
        "4-seated-and-sky-tap-blow.png",
        "4  Seated. Sky/bottle quick tap blows a bubble from the wand",
        frame(seated_and_blow),
    ))
    return frames


def build_sheet(frames: list[tuple[str, str, Image.Image]]) -> Image.Image:
    panel_w = 1000
    panel_h = int(panel_w * (H + RAIL_H) / W)
    label_h = 46
    header_h = 92
    sheet = Image.new("RGB", (panel_w * 2 + 36, header_h + (panel_h + label_h) * 2 + 24),
                      (253, 248, 238))
    d = ImageDraw.Draw(sheet)
    d.text((24, 16), "Bubble Garden — first 10 seconds", font=font(40, bold=True), fill=(46, 64, 87))
    d.text((24, 58), "HOST RENDER (Pillow replay of production assets + Swift geometry) — not an iOS Simulator capture",
           font=font(24), fill=(120, 90, 60))
    for i, (_, caption, img) in enumerate(frames):
        col, row = i % 2, i // 2
        x = 12 + col * (panel_w + 12)
        y = header_h + row * (panel_h + label_h)
        sheet.paste(img.resize((panel_w, panel_h), Image.Resampling.LANCZOS), (x, y))
        d.rectangle((x, y, x + panel_w - 1, y + panel_h - 1), outline=(46, 64, 87), width=3)
        d.text((x + 6, y + panel_h + 8), caption, font=font(25, bold=True), fill=(46, 64, 87))
    return sheet


def main() -> None:
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("/tmp/bubble-first10-samples")
    out.mkdir(parents=True, exist_ok=True)
    frames = build_frames()
    for name, _, img in frames:
        img.save(out / name)
        print(out / name, img.size)
    sheet = build_sheet(frames)
    sheet_path = out / "bubble-garden-first10-sequence-host-render.png"
    sheet.save(sheet_path)
    print(sheet_path, sheet.size)


if __name__ == "__main__":
    main()
