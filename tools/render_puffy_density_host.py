"""Host sample for the Puffy density + princess-path checkpoint.

Mirrors the shipped Swift geometry (asserted below) with catalog art:
dense board open, non-dense 2-column sheet, studio dress + wardrobe rows.
Not iOS; a geometry/art sample only.
"""
import json
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "App/Resources/Games/PuffyContent"
OUT = ROOT / "docs/art/proof/puffy-density-dec15/puffy-density-host.jpg"
W, H = 1024, 768


def check_swift():
    room = (ROOT / "App/Sources/Games/PuffyStickers/PuffyStickerRoom.swift").read_text()
    store = (ROOT / "App/Sources/Games/PuffyStickers/PuffyStickerStore.swift").read_text()
    geo = (ROOT / "App/Sources/Games/PuffyStickers/PuffyPrincessPlayGeometry.swift").read_text()
    assert "@State private var stockFolded = false" in room
    assert "stockFolded = true; wholeStock" not in room
    assert "static let bankSize = 8" in store
    assert "[slot * 2, slot * 2 + 1, 12 + slot]" in geo


def boards():
    catalog = json.loads((ART / "catalog.json").read_text())
    return {b["id"]: b for b in catalog["boards"]}


def stamp(tile, path, cx, cy, side):
    with Image.open(ART / path) as im:
        src = im.convert("RGBA").resize((round(side), round(side)), Image.Resampling.LANCZOS)
    tile.alpha_composite(src, (round(cx - side / 2), round(cy - side / 2)))


def scene(tile, board, rect):
    x, y, w, h = [round(v) for v in rect]
    with Image.open(ART / board["scene"]) as im:
        tile.alpha_composite(ImageOps.fit(im.convert("RGBA"), (w, h), Image.Resampling.LANCZOS), (x, y))


def dense_panel(b):
    tile = Image.new("RGBA", (W, H), "#" + b["sheetColor"])
    rows, count = 5, len(b["stickers"])
    pitch = math.floor(min((H - 16) / rows, (W * 0.43 - 16) / 4))
    dock = 4 * pitch + 16
    sheet_x = W - dock
    rail = 72 + 14
    spread_w = sheet_x - rail - 3
    spread_h = min(H, spread_w * 0.75)
    scene(tile, b, (rail + (spread_w - spread_w) / 2, (H - spread_h) / 2, spread_w, spread_h))
    by_id = {s["id"]: s for s in b["stickers"]}
    for i in range(count):
        row, col = divmod(i, 4)
        in_row = min(4, count - row * 4)
        cx = sheet_x + dock / 2 + (col - (in_row - 1) / 2) * pitch
        cy = H / 2 + (row - (rows - 1) / 2) * pitch
        stamp(tile, by_id[i]["image"], cx, cy, pitch * 0.98)
    return tile


def nondense_panel(b):
    tile = Image.new("RGBA", (W, H), "#" + b["sheetColor"])
    dock = max(96, min(288, W * 0.27, H * 0.40))
    sheet_x = W - dock
    scene(tile, b, (0, 0, sheet_x, H))
    button, row_h = 72, (H - 72 - 12) / 4
    side = max(44, min(row_h, dock / 2 - 4)) * 0.97
    order = [7, 9, 8, 2, 0, 1, 3, 4]  # princess order, first bank of 8
    by_id = {s["id"]: s for s in b["stickers"]}
    for pos, sid in enumerate(order):
        cx = sheet_x + dock / 2 + ((pos % 2) - 0.5) * (dock / 2)
        cy = 6 + (pos // 2 + 0.5) * row_h
        path = by_id[sid]["image"] if sid in by_id else "unicorn/unicorn.png"
        stamp(tile, path, cx, cy, side)
    return tile


def studio_panel(b):
    tile = Image.new("RGBA", (W, H), "#B42B71")
    dock = min(W * 0.43, max(206, H * 0.54))
    rail = 62 + 14
    region_w = W - rail - dock
    panel_h, panel_w = H, H * 4 / 3
    panel_x = min(rail, max(rail + region_w - panel_w, rail + region_w / 2 - 0.555 * panel_w))
    with Image.open(ART / "stages/sun-court/dressing.png") as im:
        bg = im.convert("RGBA").resize((round(panel_w), round(panel_h)), Image.Resampling.LANCZOS)
    tile.alpha_composite(bg.crop((round(rail - panel_x), 0, round(rail - panel_x + region_w), H)), (rail, 0))
    # Princess: base + outfit ids 2 (hair), 0 (gown), 6 (shoes), 8 (wand)
    anchors = {0: (580, 548, 0.40), 1: (580, 201, 0.18), 2: (580, 309, 0.36),
               3: (580, 708, 0.20), 4: (745, 469, 0.26), 5: (580, 411, 0.14)}
    by_id = {s["id"]: s for s in b["stickers"]}
    with Image.open(ART / "stages/sun-court/base.png") as im:
        base = im.convert("RGBA").resize((round(panel_w), round(panel_h)), Image.Resampling.LANCZOS)
    tile.alpha_composite(base, (round(panel_x), 0))
    for sid in (2, 0, 6, 8):
        ax, ay, aside = anchors[sid // 2]
        stamp(tile, by_id[sid]["image"], panel_x + ax / 1200 * panel_w, ay / 900 * panel_h,
              aside * panel_h)
    # Wardrobe: slot-row order, 3 variants across, 6 family rows.
    side = math.floor(min((dock - 18 - 12) / 3, (H - 20 - 30) / 6))
    gap, grid_h = 6, 6 * side + 5 * 6
    top, center_x = H / 2 - grid_h / 2, W - dock / 2
    ids = [x for slot in range(6) for x in (slot * 2, slot * 2 + 1, 12 + slot)]
    for pos, sid in enumerate(ids):
        cx = center_x + (pos % 3 - 1) * (side + gap)
        cy = top + side / 2 + (pos // 3) * (side + gap)
        path = by_id[sid]["image"] if sid < 12 else f"stages/sun-court/wardrobe/{sid}.png"
        stamp(tile, path, cx, cy, side * 0.98)
    return tile


def main():
    check_swift()
    b = boards()
    panels = [
        ("Dense Sun Court opens with all 20 stickers visible", dense_panel(b["sun-court"])),
        ("Princess Castle: 8 stickers first screen, 2-column sheet", nondense_panel(b["princess"])),
        ("Studio dress mode: wardrobe in slot-row order", studio_panel(b["sun-court"])),
    ]
    label_h = 44
    out = Image.new("RGB", (W, len(panels) * (H + label_h)), "#FFF8EC")
    draw = ImageDraw.Draw(out)
    try:
        font = ImageFont.truetype("DejaVuSans-Bold.ttf", 26)
    except OSError:
        font = ImageFont.load_default()
    for i, (label, panel) in enumerate(panels):
        y = i * (H + label_h)
        draw.text((18, y + 8), label, fill="#3A2430", font=font)
        out.paste(panel.convert("RGB"), (0, y + label_h))
    OUT.parent.mkdir(parents=True, exist_ok=True)
    out.save(OUT, quality=88)
    print(OUT.relative_to(ROOT), out.size)


if __name__ == "__main__":
    main()
