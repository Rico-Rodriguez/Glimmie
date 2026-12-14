"""Production art replay of folded focus and open stock, not iOS capture."""
import argparse
import hashlib
import math

from PIL import Image, ImageDraw, ImageOps

from render_puffy_irl_dense_host import ART, ROOT, catalog, face, font, stamp

OUT = ROOT / "docs/art/proof/native-aaa-puffy-irl-dense/puffy-dense-focus-host.jpg"


def frame(b, w, h, folded, placements=()):
    court = b["id"] in ("sun-court", "moon-court")
    count = len(b["stickers"])
    rows = (count + 3) // 4
    pitch = max(1, math.floor(min((h - 16) / rows, (w * .43 - 16) / 4)))
    side = pitch * .98
    button = min(72, max(44, math.floor((h - 36) / 7)))
    dock = 4 * pitch + 16 if not folded else 0
    sx = w - dock
    rail = button + 14
    x, y, fw, fh = rail, 0, sx - rail - 3, h
    if court:
        dw = min(fh, fw * .75) * 4 / 3
        dh = dw * .75
        x, y, fw, fh = x + (fw - dw) / 2, (h - dh) / 2, dw, dh
    tint = "#" + b["sheetColor"]
    out = Image.new("RGBA", (w, h), tint)
    with Image.open(ART / b["scene"]) as src:
        art = src.convert("RGBA")
        if court:
            out.alpha_composite(art.resize((round(fw), round(fh)), Image.Resampling.LANCZOS), (round(x), round(y)))
        else:
            out.alpha_composite(ImageOps.fit(art, (sx, h), Image.Resampling.LANCZOS))
    if not folded:
        canvas = ImageDraw.Draw(out)
        canvas.rectangle((sx, 0, sx + 2, h), fill="#FDF8EE")
        canvas.rounded_rectangle((sx+3.5, 3.5, w-3.5, h-3.5), radius=min(15, pitch*.20),
                                 fill=tint, outline="#FDF8EE", width=3)
        assert not placements  # Replay shows all stock present in this pose.
        for index in range(count):
            row, col = divmod(index, 4)
            row_count = min(4, count - row * 4)
            stamp(out, face(b, index),
                  sx + dock / 2 + (col - (row_count - 1) / 2) * pitch,
                  h / 2 + (row - (rows - 1) / 2) * pitch, side)
    for idx, u, v in placements:
        spec = b["stickers"][idx]
        size = spec["side"] * fh if court else side * 1.24
        inset = min(math.ceil(size / math.sqrt(2)) + 2, min(fw, fh) / 2)
        stamp(out, face(b, idx), x + min(fw-inset, max(inset, u*fw)),
              y + min(fh-inset, max(inset, v*fh)), size)
    return out, (x, y, fw, fh), dock, side


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    data = catalog()
    swift = (ROOT / "App/Sources/Games/PuffyStickers/PuffyStickerContact.swift").read_text(encoding="utf-8")
    room = (ROOT / "App/Sources/Games/PuffyStickers/PuffyStickerRoom.swift").read_text(encoding="utf-8")
    for needle in ("stockFolded && dense ? 0 : dockWidth", "let rail = button + 14",
                   "sheet.minX - rail - 3", "available.width * 0.75", "let width = height * 4 / 3",
                   "showsNext || dense ? 7 : 6"):
        assert needle in swift, needle
    for needle in ("var stockFolded = true", "if !book.stockFolded { sheet }",
                   'accessibilityIdentifier("puffy.foldSheet")'):
        assert needle in room, needle
    sun = data["sun-court"]
    dress = tuple((i, sun["stickers"][i]["x"], sun["stickers"][i]["y"]) for i in (0, 6, 4, 10, 8, 2))
    forest = ((0, .30, .75), (1, .60, .83), (12, .81, .87), (19, .46, .67))
    samples = (
        ("Sun Court • six fitted wearables", sun, True, dress),
        ("Bonbon Salon • all 20 die-cuts visible", data["bonbon-salon"], False, ()),
        ("Fern Brook • focused forest play", data["fern-brook"], True, forest),
        ("Bonbon Salon • focused play", data["bonbon-salon"], True, ()),
    )
    page = Image.new("RGB", (1760, 1635), "#FFF3DE")
    draw = ImageDraw.Draw(page)
    def label(x, y, text, n):
        draw.text((x, y), text, font=font(n), fill="#4B333B")
    label(22, 16, "Puffy Sticker: big play when the full sheet folds away", 43)
    label(22, 67, "HOST SOURCE REPLAY • exact board/stock framing and app PNGs • not iOS screenshots", 25)
    for i, (title, b, folded, placements) in enumerate(samples):
        x, y = 20 + (i % 2) * 880, 113 + (i // 2) * 740
        label(x, y, title, 29)
        for w, h, dy, name in ((1024, 768, 60, "iPad"), (667, 375, 505, "iPhone SE")):
            art, (_, _, fw, fh), dock, side = frame(b, w, h, folded, placements)
            note = f"Fitted panel {fw:g} × {fh:g} pt" if b["id"] == "sun-court" else (
                "Full-width background" if folded else f"20 stock faces • {side:.1f}-pt slots")
            label(x, y + dy - 24, f"{name} {w} × {h} pt • {note}", 19)
            page.paste(art.resize((round(.54*w), round(.54*h)), Image.Resampling.LANCZOS), (x, y + dy))
            print(b["id"], name, "sheet", dock, "cutout", round(side, 2), "art", fw, fh)
            if b["id"] == "bonbon-salon" and not folded and w == 1024:
                cutout = face(b, 0)
                pane = Image.new("RGBA", (248,248), "#E8B9AD")
                stamp(pane, cutout, 124, 124, 248)
                page.paste(pane, (x + 575, y + 101))
                label(x + 575, y + 361, "Gloss detail • separate art view", 18)
    label(20, 1589, "Nominal zero-inset landscape models, equal point scale. Native toolbar glyphs and gestures omitted.", 21)
    for device, expected in (((1024,768),(935,701.25)), ((667,375),(500,375))):
        assert frame(sun, *device, True)[1][2:] == expected
    for board_id in ("sun-court", "fern-brook", "bonbon-salon"):
        board = data[board_id]
        digest = hashlib.sha256()
        for name in [board["scene"], *(slot["image"] for slot in board["stickers"])]:
            digest.update(hashlib.sha256((ART / name).read_bytes()).digest())
        print(board_id, "ordered source PNG fingerprint", digest.hexdigest())
    if not args.check:
        page.save(OUT, "JPEG", quality=88, optimize=True)
        print(OUT.relative_to(ROOT), page.size, OUT.stat().st_size, hashlib.sha256(OUT.read_bytes()).hexdigest())


if __name__ == "__main__":
    main()
