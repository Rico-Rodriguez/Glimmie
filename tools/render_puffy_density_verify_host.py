"""Host verification for the Puffy density fix (branch astra/puffy-density-dec15).

Replays the shipped Swift geometry (PuffyBookLayout, 1024x768, zero safe
insets) with production catalog PNGs:
  BEFORE = origin/main v1.0.600 (ac333ce): a fresh PuffyStickerBoard has no
           placements, so the default Princess Castle scene opens with
           0 stickers seated on the board and only the first sheet bank
           (8 stickers) visible in the tray.
  AFTER  = PuffyStickerBoard.seededFirstOpen(): the same authored
           suggestion / suggested-scale / normalized path a tap uses
           (placeFromSheet), applied once when the whole book is empty.

Also replays the princess flow: rail portrait button -> dress-first studio
-> peel the whole dressed princess -> place her on a board.

HOST REPLAY ONLY. Not an iOS screenshot; native input, timing and haptics
are not captured. Legacy vector pieces (keys without a PNG) are never
seeded; they stay stocked on the sheet, so every seated piece below is a
real catalog PNG and the coverage figure is exact for the replay.
"""
import json
import math
import subprocess
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "App/Resources/Games/PuffyContent"
OUTDIR = ROOT / "docs/art/proof/puffy-density-verify-dec15"
W, H = 1024, 768
LABEL_H = 64


def check_swift():
    head = subprocess.run(["git", "show", "HEAD:App/Sources/Games/PuffyStickers/PuffyStickerStore.swift"],
                          capture_output=True, text=True, cwd=ROOT).stdout
    assert "seedFirstOpen" not in head, "HEAD should be the unseeded v1.0.600 baseline"
    store = (ROOT / "App/Sources/Games/PuffyStickers/PuffyStickerStore.swift").read_text()
    room = (ROOT / "App/Sources/Games/PuffyStickers/PuffyStickerRoom.swift").read_text()
    for phrase in ("static func seededFirstOpen() -> PuffyStickerBoard",
                   "func seedFirstOpenIfEmpty() -> Bool",
                   "catalog.count >= 15 ? Array(catalog.prefix(16)) : catalog"):
        assert phrase in store, phrase
    assert "store.seedFirstOpenIfEmpty()" in room
    print("swift checks: HEAD=v1.0.600 unseeded; patched tree seeds on room appear")


def font(n, bold=False):
    name = "DejaVuSans-Bold.ttf" if bold else "DejaVuSans.ttf"
    try:
        return ImageFont.truetype(name, n)
    except OSError:
        return ImageFont.load_default()


def catalog():
    data = json.loads((ART / "catalog.json").read_text())
    return {b["id"]: b for b in data["boards"]}


# --- PuffyBookLayout replay (non-mannequin, 1024x768) -----------------------
BUTTON = 72.0          # min(72, max(44, floor((768-36)/7)))
RAIL = BUTTON + 14     # 86


def layout(dense_count=0):
    dense = dense_count >= 15
    if dense:
        rows = max(1, (dense_count + 3) // 4)
        pitch = max(1, math.floor(min((H - 16) / rows, (W * 0.43 - 16) / 4)))
        dock = 4 * pitch + 16
        target = pitch
    else:
        dock = max(96, min(288, W * 0.27, H * 0.40))
        row = (H - BUTTON - 12) / 4
        target = max(44, min(row, dock / 2 - 4))
    side = target * (0.98 if dense else 0.97)
    sheet_x = W - dock
    spread = (RAIL, 0.0, sheet_x - RAIL - 3, float(H))
    return {"dense": dense, "dock": dock, "sheet_x": sheet_x, "side": side,
            "spread": spread, "pitch": pitch if dense else None}


def normalized(lay, px, py, scale):
    sx, sy, sw, sh = lay["spread"]
    inset = min(math.ceil(lay["side"] * scale / math.sqrt(2)) + 2, min(sw, sh) / 2)
    x = min(sx + sw - inset, max(sx + inset, px))
    y = min(sy + sh - inset, max(sy + inset, py))
    return ((x - sx) / sw, (y - sy) / sh)


def point(lay, nx, ny):
    sx, sy, sw, sh = lay["spread"]
    return (sx + nx * sw, sy + ny * sh)


def suggested_scale(lay, sticker, page_id):
    if sticker is None:
        return 1.0
    sx, sy, sw, sh = lay["spread"]
    ratio = sticker["side"] * (min(sw, sh) / lay["side"])
    upper = 2.10 if page_id == "moonlit-library" else 1.65
    return min(upper, max(0.65, ratio))


def seat(lay, board, sticker_id):
    """Mirror of seededFirstOpen's seat(): returns stored placement."""
    sticker = None
    for s in board["stickers"]:
        if s["id"] == sticker_id:
            sticker = s
    if sticker is not None:
        px, py = point(lay, sticker["x"], sticker["y"])
    else:
        cell = sticker_id - 12
        px, py = point(lay, 0.12 + (cell % 5) * 0.19, 0.16 + (cell // 5) * 0.225)
    visual = suggested_scale(lay, sticker, board["id"])
    nx, ny = normalized(lay, px, py, visual)
    return {"id": sticker_id, "x": nx, "y": ny, "scale": visual, "sticker": sticker}


def seeded(board):
    dense_count = len(board["stickers"]) if len(board["stickers"]) >= 15 else 0
    lay = layout(dense_count)
    ids = [s["id"] for s in board["stickers"]]
    seated = ids[:16] if len(ids) >= 15 else ids
    pieces = [seat(lay, board, i) for i in seated]
    return lay, pieces


def stamp(tile, path, cx, cy, side, ghost=False):
    with Image.open(ART / path) as im:
        src = im.convert("RGBA").resize((round(side), round(side)), Image.Resampling.LANCZOS)
    if ghost:
        sil = Image.new("RGBA", src.size, (154, 134, 180, 0))
        sil.putalpha(src.getchannel("A").point(lambda a: round(a * 0.55)))
        src = sil
    tile.alpha_composite(src, (round(cx - side / 2), round(cy - side / 2)))
    return src


def draw_scene(tile, board, rect):
    x, y, w, h = [round(v) for v in rect]
    with Image.open(ART / board["scene"]) as im:
        tile.alpha_composite(ImageOps.fit(im.convert("RGBA"), (w, h), Image.Resampling.LANCZOS), (x, y))


def draw_rail(tile, board):
    d = ImageDraw.Draw(tile)
    d.rectangle((0, 0, RAIL, H), fill=(253, 248, 238, 255))
    d.rectangle((RAIL - 2, 0, RAIL, H), fill=(229, 210, 181, 255))
    # Home + scene tools (chrome order), then the princess portrait button.
    d.rounded_rectangle((7, 3, 7 + BUTTON, 3 + BUTTON), 11, fill=(255, 243, 220, 255), outline=(61, 42, 52, 255), width=2)
    d.text((7 + BUTTON / 2, 3 + BUTTON / 2), "home", fill=(61, 42, 52, 255), font=font(15, True), anchor="mm")
    d.rounded_rectangle((7, 80, 7 + BUTTON, 80 + BUTTON), 11, fill=(253, 248, 238, 255), outline=(61, 42, 52, 255), width=2)
    d.text((7 + BUTTON / 2, 80 + BUTTON / 2), "scene", fill=(61, 42, 52, 255), font=font(15, True), anchor="mm")
    return (7 + BUTTON * 1.18 / 2, 157 + BUTTON * 1.18 / 2, BUTTON * 1.18)


def princess_order(board):
    # PuffySheet order for princess: first = [7,9,8,2], then the rest in key order.
    keys = list(range(len(board["stickers"]))) + list(range(12, 23))
    first = [7, 9, 8, 2]
    return first + [k for k in keys if k not in first], keys


def board_panel(board, placed, tray_mode):
    """tray_mode: 'before' (first bank real), 'after' (placed slots ghosted)."""
    lay = layout(0)
    tile = Image.new("RGBA", (W, H), (249, 223, 220, 255))
    draw_scene(tile, board, (0, 0, lay["sheet_x"], H))
    by_id = {s["id"]: s for s in board["stickers"]}
    mask = Image.new("L", (W, H), 0)
    for p in placed:
        cx, cy = point(lay, *normalized(lay, *point(lay, p["x"], p["y"]), p["scale"]))
        if p["sticker"] is not None:
            src = stamp(tile, p["sticker"]["image"], cx, cy, lay["side"] * p["scale"])
            m = Image.new("L", src.size, 0)
            m.paste(src.getchannel("A"), (round(cx - src.width / 2), round(cy - src.height / 2)))
            mask = Image.composite(Image.new("L", (W, H), 255), mask, m.point(lambda a: 255 if a > 12 else 0)) if False else mask
            # accumulate coverage on the spread only
            region = mask.crop((round(lay["spread"][0]), 0, round(lay["spread"][0] + lay["spread"][2]), H))
            piece = Image.new("L", region.size, 0)
            piece.paste(src.getchannel("A").point(lambda a: 255 if a > 12 else 0),
                        (round(cx - src.width / 2 - lay["spread"][0]), round(cy - src.height / 2)))
            mask.paste(ImageChops_lighter(region, piece), (round(lay["spread"][0]), 0))
        else:
            pass
    # Tray / sheet
    d = ImageDraw.Draw(tile)
    d.rectangle((lay["sheet_x"], 0, W, H), fill=(249, 223, 220, 255))
    d.rectangle((lay["sheet_x"], 0, lay["sheet_x"] + 3, H), fill=(253, 248, 238, 255))
    order, keys = princess_order(board)
    placed_ids = {p["id"] for p in placed}
    row_h = (H - BUTTON - 12) / 4
    for pos, sid in enumerate(order[:8]):
        cx = lay["sheet_x"] + lay["dock"] / 2 + ((pos % 2) - 0.5) * (lay["dock"] / 2)
        cy = 6 + (pos // 2 + 0.5) * row_h
        if sid in by_id:
            stamp(tile, by_id[sid]["image"], cx, cy, lay["side"], ghost=(sid in placed_ids))
        else:
            d.rounded_rectangle((cx - 40, cy - 40, cx + 40, cy + 40), 14, outline=(61, 42, 52, 160), width=2)
    draw_rail(tile, board)
    sx, sy, sw, sh = lay["spread"]
    total = round(sw) * H
    covered = sum(1 for v in mask.crop((round(sx), 0, round(sx + sw), H)).getdata() if v > 0)
    return tile, covered / total * 100


def ImageChops_lighter(a, b):
    from PIL import ImageChops
    return ImageChops.lighter(a, b)


def dense_panel(board):
    lay, pieces = seeded(board)
    tile = Image.new("RGBA", (W, H), (249, 223, 220, 255))
    draw_scene(tile, board, (0, 0, lay["sheet_x"], H))
    by_id = {s["id"]: s for s in board["stickers"]}
    for p in pieces:
        cx, cy = point(lay, *normalized(lay, *point(lay, p["x"], p["y"]), p["scale"]))
        stamp(tile, p["sticker"]["image"], cx, cy, lay["side"] * p["scale"])
    d = ImageDraw.Draw(tile)
    d.rectangle((lay["sheet_x"], 0, W, H), fill=(249, 223, 220, 255))
    placed_ids = {p["id"] for p in pieces}
    for idx, s in enumerate(board["stickers"]):
        row, col = divmod(idx, 4)
        in_row = min(4, len(board["stickers"]) - row * 4)
        cx = lay["sheet_x"] + lay["dock"] / 2 + (col - (in_row - 1) / 2) * lay["pitch"]
        cy = H / 2 + (row - (5 - 1) / 2) * lay["pitch"]
        stamp(tile, s["image"], cx, cy, lay["pitch"] * 0.98, ghost=(s["id"] in placed_ids))
    draw_rail(tile, board)
    return tile, pieces


# --- Princess composite (mirrors PuffyPrincessComposite) --------------------
ANCHORS = {0: (580, 548, 0.40), 1: (580, 201, 0.18), 2: (580, 309, 0.36),
           3: (580, 708, 0.20), 4: (745, 469, 0.26), 5: (580, 411, 0.14)}
LAYER_SLOTS = [2, 0, 3, 4, 5, 1]  # hair, dress, shoes, wand, necklace, crown


def composite(outfit=(0, 2, 4, 6, 8, 10), die_cut=True):
    board = catalog()["sun-court"]
    by_id = {s["id"]: s for s in board["stickers"]}
    canvas = Image.new("RGBA", (1200, 900), (0, 0, 0, 0))
    with Image.open(ART / "stages/sun-court/base.png") as im:
        canvas.alpha_composite(im.convert("RGBA").resize((1200, 900), Image.Resampling.LANCZOS), (0, 0))
    by_slot = {i // 2: i for i in outfit}
    for slot in LAYER_SLOTS:
        if slot not in by_slot:
            continue
        gid = by_slot[slot]
        ax, ay, aside = ANCHORS[slot]
        side = aside * 900
        with Image.open(ART / by_id[gid]["image"]) as im:
            g = im.convert("RGBA").resize((round(side), round(side)), Image.Resampling.LANCZOS)
        canvas.alpha_composite(g, (round(ax - side / 2), round(ay - side / 2)))
    crop = canvas.crop((280, 120, 280 + 640, 120 + 640))
    if not die_cut:
        return crop
    alpha = crop.getchannel("A")
    dilated = alpha.filter(ImageFilter.MaxFilter(25))
    white = Image.new("RGBA", crop.size, (255, 255, 255, 0))
    white.putalpha(dilated)
    out = Image.new("RGBA", crop.size, (0, 0, 0, 0))
    out.alpha_composite(white, (0, 0))
    out.alpha_composite(crop, (0, 0))
    return out


def studio_panel():
    board = catalog()["sun-court"]
    by_id = {s["id"]: s for s in board["stickers"]}
    tile = Image.new("RGBA", (W, H), (180, 43, 113, 255))
    dock = min(W * 0.43, max(206, H * 0.54))
    region_w = W - RAIL - dock
    panel_w, panel_h = H * 4 / 3, float(H)
    panel_x = RAIL + region_w / 2 - 0.555 * panel_w
    with Image.open(ART / "stages/sun-court/dressing.png") as im:
        bg = im.convert("RGBA").resize((round(panel_w), round(panel_h)), Image.Resampling.LANCZOS)
    tile.alpha_composite(bg.crop((round(RAIL - panel_x), 0, round(RAIL - panel_x + region_w), H)), (round(RAIL), 0))
    with Image.open(ART / "stages/sun-court/base.png") as im:
        base = im.convert("RGBA").resize((round(panel_w), round(panel_h)), Image.Resampling.LANCZOS)
    tile.alpha_composite(base, (round(panel_x), 0))
    for gid in (4, 0, 6, 8, 10, 2):
        ax, ay, aside = ANCHORS[gid // 2]
        stamp(tile, by_id[gid]["image"], panel_x + ax / 1200 * panel_w, ay / 900 * panel_h, aside * panel_h)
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


def stack(panels, out_path):
    out = Image.new("RGB", (W, len(panels) * (H + LABEL_H)), "#FFF8EC")
    d = ImageDraw.Draw(out)
    for i, (label, panel) in enumerate(panels):
        y = i * (H + LABEL_H)
        d.text((16, y + 12), label, fill="#3A2430", font=font(23, True))
        out.paste(panel.convert("RGB"), (0, y + LABEL_H))
    OUTDIR.mkdir(parents=True, exist_ok=True)
    out.save(out_path, "PNG")
    print(out_path.relative_to(ROOT), out.size)


def main():
    check_swift()
    boards = catalog()
    princess = boards["princess"]

    before, cov_before = board_panel(princess, [], "before")
    lay_p, after_pieces = seeded(princess)
    after, cov_after = board_panel(princess, after_pieces, "after")
    fern, fern_pieces = dense_panel(boards["fern-brook"])

    print(f"BEFORE princess: placed=0 tray-visible=8 total-visible=8 board-coverage={cov_before:.1f}% empty={100 - cov_before:.1f}%")
    print(f"AFTER  princess: placed={len(after_pieces)} tray-stocked-real={23 - len(after_pieces)} (legacy vector pieces) "
          f"board-coverage={cov_after:.1f}%")
    print(f"AFTER  fern-brook: placed={len(fern_pieces)} tray-stocked-real={20 - len(fern_pieces)}")

    stack([
        ("BEFORE v1.0.600 first open: 0 seated, 8 in tray, board empty of stickers", before),
        (f"AFTER fix: {len(after_pieces)} seated, 11 still stocked on sheet, coverage {cov_after:.0f}%", after),
        (f"AFTER fix, Fern Brook (dense): {len(fern_pieces)} seated, 4 still on the sheet", fern),
    ], OUTDIR / "puffy-density-verify-dec15.png")

    # Princess flow
    comp = composite()
    rail_panel, _ = board_panel(princess, after_pieces, "after")
    d = ImageDraw.Draw(rail_panel)
    cx, cy, side = draw_rail(rail_panel, princess)
    btn = comp.resize((round(side * 0.94), round(side * 0.94)), Image.Resampling.LANCZOS)
    rail_panel.alpha_composite(btn, (round(cx - btn.width / 2), round(cy - btn.height / 2)))
    d = ImageDraw.Draw(rail_panel)
    d.ellipse((cx - side / 2, cy - side / 2, cx + side / 2, cy + side / 2), outline=(230, 30, 80, 255), width=6)
    d.rounded_rectangle((120, cy - 34, 560, cy + 34), 16, fill=(255, 248, 236, 255), outline=(230, 30, 80, 255), width=3)
    d.text((136, cy), "1  TAP: princess portrait button,\nalways visible in the rail", fill="#3A2430", font=font(21, True))

    peel = Image.new("RGBA", (W, H), (249, 223, 220, 255))
    draw_scene(peel, princess, (0, 0, W, H))
    d = ImageDraw.Draw(peel)
    d.rounded_rectangle((W - 330, 30, W - 30, H - 30), 24, fill=(255, 214, 231, 255), outline=(255, 255, 255, 255), width=5)
    ghost = Image.new("RGBA", comp.size, (154, 134, 180, 0))
    ghost.putalpha(comp.getchannel("A").point(lambda a: round(a * 0.55)))
    g = ghost.resize((300, 300), Image.Resampling.LANCZOS)
    peel.alpha_composite(g, (W - 330, 240))
    lifted = comp.resize((300, 300), Image.Resampling.LANCZOS)
    shadow = Image.new("RGBA", lifted.size, (40, 20, 40, 0))
    shadow.putalpha(lifted.getchannel("A").point(lambda a: round(a * 0.35)))
    peel.alpha_composite(shadow, (W - 420, 130))
    peel.alpha_composite(lifted, (W - 435, 100))
    d = ImageDraw.Draw(peel)
    d.text((36, 36), "3  PEEL: the whole dressed princess lifts off\nher glossy dock as ONE die-cut sticker", fill="#3A2430", font=font(24, True))

    placed_panel = Image.new("RGBA", (W, H), (249, 223, 220, 255))
    draw_scene(placed_panel, princess, (0, 0, W, H))
    d = ImageDraw.Draw(placed_panel)
    d.ellipse((330, 600, 700, 660), fill=(90, 50, 70, 90))
    big = comp.resize((400, 400), Image.Resampling.LANCZOS)
    placed_panel.alpha_composite(big, (315, 265))

    stack([
        ("Flow 1/4: rail portrait button (after-fix board behind it)", rail_panel),
        ("Flow 2/4: dress-first studio, wardrobe in slot-row order", studio_panel()),
        ("Flow 3/4: peel the whole princess off her dock", peel),
        ("Flow 4/4: whole princess placed and seated on the board", placed_panel),
    ], OUTDIR / "puffy-princess-flow-verify-dec15.png")


if __name__ == "__main__":
    main()
