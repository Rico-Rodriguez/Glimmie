"""Host sample for the Puffy feel checkpoint 2.

Mirrors the shipped Swift constants (asserted below): empty slots as a
white die-cut rim ghost with a recessed inner shadow (before: the old
flat grey silhouette), peel with a 4pt deadzone and travel capped to
38-42pt, and a haptic tick at detach. Not iOS; a geometry/art sample.
"""
import json
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "App/Resources/Games/PuffyContent"
OUT = ROOT / "docs/art/proof/puffy-feel-dec15/puffy-feel-host.jpg"
W, H = 1024, 768
SIDE = 150
SLOTS = [(300, 190), (560, 190), (820, 190), (300, 470), (560, 470), (820, 470)]
IMAGES = ["princess/crown.png", "princess/wand.png", "princess/carriage.png",
          "princess/princess.png", "princess/pegasus.png", "princess/castle.png"]
EMPTY = {1, 3, 4}  # slot indices rendered empty


def check_swift():
    contact = (ROOT / "App/Sources/Games/PuffyStickers/PuffyStickerContact.swift").read_text()
    raster = (ROOT / "App/Sources/Games/PuffyStickers/PuffyRasterArt.swift").read_text()
    sound = (ROOT / "App/Sources/Games/PuffyStickers/PuffyStickerSound.swift").read_text()
    feedback = (ROOT / "App/Sources/Games/PuffyStickers/PuffyStickerFeedback.swift").read_text()
    grip = (ROOT / "App/Sources/Games/PuffyStickers/PuffyPrincessPlayGeometry.swift").read_text()
    assert "peelDeadzone: CGFloat = 4" in contact
    assert "peelTravelRange: ClosedRange<CGFloat> = 38...42" in contact
    assert "cappedPeelTravel" in grip
    assert "slotGhost" in raster and "0x9A86B4" in raster and "0xF3EAF4" in raster
    assert "case .lift: return 0.68" in sound and "case .press: return volume" in sound
    assert "static let volume: Float = 0.80" in sound and "sheetFlipGain: Float = 0.56" in sound
    assert "if phase == .stickyRelease { stickyImpact() }" in feedback
    for f in (ROOT / "App/Sources/Games/PuffyStickers").glob("*.swift"):
        assert "0xD9CBE0" not in f.read_text(), f


def load(path, side):
    with Image.open(ART / path) as im:
        return im.convert("RGBA").resize((side, side), Image.Resampling.LANCZOS)


def silhouette(img, color):
    out = Image.new("RGBA", img.size, color + (0,))
    out.putalpha(img.getchannel("A"))
    return out


def flat_grey_slot(tile, path, cx, cy):
    img = load(path, SIDE)
    for dx, dy, op in ((-0.8, -1.0, 0.46), (0.8, 1.0, 0.18)):
        ghost = silhouette(img, (0xD9, 0xCB, 0xE0))
        ghost.putalpha(ghost.getchannel("A").point(lambda a: round(a * op)))
        tile.alpha_composite(ghost, (round(cx - SIDE / 2 + dx), round(cy - SIDE / 2 + dy)))


def ghost_slot(tile, path, cx, cy, side=SIDE):
    img = load(path, side)
    rim = max(2, side * 0.024)
    alpha = img.getchannel("A")
    dilated = alpha.filter(ImageFilter.MaxFilter(9))
    white = Image.new("RGBA", img.size, (255, 255, 255, 0))
    white.putalpha(dilated.point(lambda a: round(a * 0.96)))
    tile.alpha_composite(white, (round(cx - side / 2), round(cy - side / 2)))
    shadow = silhouette(img, (0x9A, 0x86, 0xB4))
    shadow.putalpha(shadow.getchannel("A").point(lambda a: round(a * 0.55)))
    tile.alpha_composite(shadow.resize((round(side * 0.992),) * 2, Image.Resampling.LANCZOS),
                          (round(cx - side / 2 - rim * 0.18), round(cy - side / 2 - rim * 0.30)))
    floor = silhouette(img, (0xF3, 0xEA, 0xF4))
    floor.putalpha(floor.getchannel("A").point(lambda a: round(a * 0.94)))
    small = floor.resize((round(side * 0.982),) * 2, Image.Resampling.LANCZOS)
    tile.alpha_composite(small, (round(cx - side / 2 + rim * 0.16), round(cy - side / 2 + rim * 0.34)))
    # Top inner shadow gradient clipped to the cavity alpha.
    grad = Image.linear_gradient("L").resize(img.size).rotate(180)
    shade = Image.new("RGBA", img.size, (57, 65, 92, 0))
    shade.putalpha(Image.composite(grad.point(lambda a: round(a * 0.20)), Image.new("L", img.size, 0),
                                   alpha.point(lambda a: 255 if a > 40 else 0)))
    tile.alpha_composite(shade, (round(cx - side / 2), round(cy - side / 2)))


def sheet_panel(before):
    catalog = json.loads((ART / "catalog.json").read_text())
    board = {b["id"]: b for b in catalog["boards"]}["princess"]
    tile = Image.new("RGBA", (W, H), "#" + board["sheetColor"])
    with Image.open(ART / board["scene"]) as im:
        tile.alpha_composite(ImageOps.fit(im.convert("RGBA"), (W, H), Image.Resampling.LANCZOS), (0, 0))
    veil = Image.new("RGBA", (W, H), (249, 223, 220, 150))
    tile.alpha_composite(veil)
    card = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(card).rounded_rectangle((70, 55, W - 70, H - 55), 28,
                                           fill=(249, 223, 220, 235), outline=(255, 255, 255, 255), width=4)
    tile.alpha_composite(card)
    for i, (cx, cy) in enumerate(SLOTS):
        if i in EMPTY:
            (flat_grey_slot if before else ghost_slot)(tile, IMAGES[i], cx, cy)
        else:
            tile.alpha_composite(load(IMAGES[i], SIDE), (round(cx - SIDE / 2), round(cy - SIDE / 2)))
    return tile


def peel_panel():
    tile = Image.new("RGBA", (W, H), "#F9DFDC")
    draw = ImageDraw.Draw(tile)
    cx, cy, side = 112, H // 2, 150
    travels = [0, 14, 26, 34, 44]  # deadzone 4 + peelTravel 40 -> detach at 44pt of finger travel
    for i, travel in enumerate(travels):
        x = cx + i * 200
        ghost_slot(tile, IMAGES[3], x, cy, side)
        progress = max(0.0, min(1.0, (travel - 4) / 40))
        if progress > 0:
            img = load(IMAGES[3], side)
            lift = progress * 46
            shadow = silhouette(img, (30, 25, 45))
            shadow.putalpha(shadow.getchannel("A").point(lambda a: round(a * (0.14 + 0.14 * progress))))
            tile.alpha_composite(shadow, (round(x - side / 2 + 3 + lift * 0.3), round(cy - side / 2 + 6)))
            squished = img.resize((side, round(side * (1 - 0.18 * math.sin(math.pi * progress)))),
                                  Image.Resampling.LANCZOS)
            tile.alpha_composite(squished, (round(x - side / 2 - lift), round(cy - side / 2 - lift * 0.4)))
        try:
            font = ImageFont.truetype("DejaVuSans-Bold.ttf", 19)
            small = ImageFont.truetype("DejaVuSans.ttf", 17)
        except OSError:
            font = small = ImageFont.load_default()
        label = f"travel {travel}pt  peel {progress:.2f}"
        draw.text((x, cy + 118), label, fill="#3A2430", font=small, anchor="mm")
        if progress >= 1:
            draw.rounded_rectangle((x - 86, cy + 152, x + 86, cy + 190), 10, fill="#39415C")
            draw.text((x, cy + 176), "DETACH: tick!", fill="#FFF6E8", font=font, anchor="mm")
    return tile


def main():
    check_swift()
    panels = [
        ("BEFORE: empty slots = flat grey silhouette", sheet_panel(True)),
        ("AFTER: white die-cut rim ghost + recessed inner shadow", sheet_panel(False)),
        ("Peel sequence: 4pt deadzone, 40pt travel (cap 38-42), tick at detach", peel_panel()),
    ]
    label_h = 44
    out = Image.new("RGB", (W, len(panels) * (H + label_h)), "#FFF8EC")
    draw = ImageDraw.Draw(out)
    try:
        font = ImageFont.truetype("DejaVuSans-Bold.ttf", 25)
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
