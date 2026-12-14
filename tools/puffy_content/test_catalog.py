"""Host catalog checks. preview() composes actual resources, without simulating the app."""
import hashlib
import json
from pathlib import Path
import unittest

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageOps

ROOT = Path(__file__).resolve().parents[2] / "App/Resources/Games/PuffyContent"
DATA = json.loads((ROOT / "catalog.json").read_text(encoding="utf8"))
MANNEQUIN = {"sun-court", "moon-court"}
DENSE_VARIANTS = {"fern-brook", "bonbon-salon"}


def preview(name, placed=(), size=(1366, 1024)):
    board = next(b for b in DATA["boards"] if b["id"] == name)
    width, height = size
    cols = board["columns"]
    tray = round(height * .365)
    play = width - tray
    cell = min((tray - 20) / cols, (height - 32) / 6)
    result = Image.new("RGB", size, "#" + board["sheetColor"])
    result.paste(ImageOps.fit(Image.open(ROOT / board["scene"]), (play, height)))
    draw = ImageDraw.Draw(result)
    draw.rectangle((play, 0, play+6, height), "#FFF9EB")
    for p in board["stickers"]:
        i = p["id"]
        x = round(play + tray/2 + (i%cols-.5)*cell)
        y = round((i//cols+.5)*height/6)
        side = round(cell*.96)
        sticker = Image.open(ROOT / p["image"])
        slot = sticker.resize((side, side), Image.Resampling.LANCZOS)
        pos = (x - side//2, y - side//2)
        alpha = slot.getchannel("A")
        result.paste("#FFFDF6", (pos[0], pos[1]+3, pos[0]+side, pos[1]+side+3), alpha)
        result.paste("#8B5A60", (*pos, pos[0]+side, pos[1]+side), alpha.point(lambda v: v*.24))
        if i in placed:
            side = round(p["side"] * min(play, height))
            slot = sticker.resize((side, side), Image.Resampling.LANCZOS)
            pos = (round(p["x"]*play - side/2), round(p["y"]*height - side/2))
        alpha = slot.getchannel("A")
        result.paste("#5B534C", (pos[0], pos[1]+4, pos[0]+side, pos[1]+side+4),
                     alpha.filter(ImageFilter.GaussianBlur(2)).point(lambda v: v*.35))
        result.paste(slot, pos, alpha)
    return result


class CatalogTests(unittest.TestCase):
    def test_boards(self):
        self.assertEqual(DATA["version"], 1)
        boards = DATA["boards"]
        self.assertEqual(len(boards), len({b["id"] for b in boards}))
        self.assertEqual({b["id"] for b in boards}, {
            "princess", "unicorn", "fairy", "mermaid", "forest", "aquarium",
            "salon", "bakery", "spa", "garden", "beach", "farm",
            "princess-garden", "unicorn-cloud", "moonlit-library", *MANNEQUIN, *DENSE_VARIANTS,
        })
        for b in boards:
            with self.subTest(board=b["id"]):
                count = 20 if b["id"] in MANNEQUIN | DENSE_VARIANTS else 12
                self.assertTrue(b["title"].strip())
                self.assertEqual(b["scene"], b["id"] + "/scene.png")
                self.assertEqual(len({p["label"] for p in b["stickers"]}), count)
                self.assertRegex(b["sheetColor"], "^[0-9A-F]{6}$")
                self.assertEqual(b["columns"], 4 if count == 20 else 2)
                with Image.open(ROOT / b["scene"]) as scene:
                    self.assertEqual(scene.size, (1800, 1350))
                self.assertEqual([p["id"] for p in b["stickers"]], list(range(count)))
                self.assertEqual(len({p["image"] for p in b["stickers"]}), count)
                for p in b["stickers"]:
                    self.assertTrue(p["label"].strip())
                    self.assertEqual(Path(p["image"]).parent, Path(b["id"]))
                    if b["id"] in MANNEQUIN:
                        self.assertTrue((.12 if p["id"] >= 12 else .14) <= p["side"] <= .40)
                    elif b["id"] in DENSE_VARIANTS:
                        self.assertTrue(.10 <= p["side"] <= .25)
                    else:
                        max_side = .37 if b["id"] == "moonlit-library" and p["id"] == 0 else .35
                        self.assertTrue(.16 <= p["side"] <= max_side)
                    for a in ("x", "y"):
                        self.assertTrue(p["side"]/2 <= p[a] <= 1-p["side"]/2, p)
                    with Image.open(ROOT / p["image"]) as im:
                        self.assertEqual(im.size, (384, 384))
                        self.assertEqual(im.mode, "RGBA")
                        x, y, r, s = im.getbbox()
                        registered = b["id"] in MANNEQUIN
                        # Decorative drops keep transparent physical padding; wearables
                        # retain their original registered silhouette floor.
                        minimum_ink = (240 if p["id"] >= 12 else 290) if registered else 340
                        self.assertGreaterEqual(max(r-x, s-y), minimum_ink, p["image"])
                        self.assertGreater(min(x, y, 384-r, 384-s), 4 if registered else 0)
                        self.assertGreater(im.getchannel("A").histogram()[255], 15000 if registered else 24000)

    def test_original_slots(self):
        # The v1 store persists integer positions, so these meanings are fixed.
        first_eight = {
            "forest": "bunny fox decor_mushroom acorn top_butterfly leafGold visitor_owl bubbleBerry",
            "princess": "crown slipper carriage fairyRose castle wand emblem-heart princess",
            "salon": "tool-comb clip-bow polish mirror tool-dryer hairbrush clip-butterfly perfume",
        }
        for b in DATA["boards"]:
            if b["id"] in first_eight:
                self.assertEqual([Path(p["image"]).stem for p in b["stickers"][:8]],
                                 first_eight[b["id"]].split())

    def test_silhouettes_clear_at_suggested_positions(self):
        # A square is the tightest case for normalized positions and short-side sizing.
        for board in DATA["boards"]:
            if board["id"] in MANNEQUIN:
                continue  # Both alternatives intentionally target the same body joint.
            used = Image.new("L", (500, 500))
            for piece in board["stickers"]:
                side = round(piece["side"] * 500)
                x = round(piece["x"] * 500 - side/2)
                y = round(piece["y"] * 500 - side/2)
                with Image.open(ROOT / piece["image"]) as png:
                    ink = png.getchannel("A").resize((side, side)).point(lambda a: 255 if a > 127 else 0)
                mask = Image.new("L", used.size)
                mask.paste(ink, (x, y))
                with self.subTest(piece=piece["image"]):
                    self.assertIsNone(ImageChops.multiply(mask, used).getbbox())
                used = ImageChops.lighter(mask, used)

    def test_inventory(self):
        expected = {b["scene"] for b in DATA["boards"]}
        expected.update(p["image"] for b in DATA["boards"] for p in b["stickers"])
        self.assertEqual(len(expected), 279)
        studio = {f"stages/{court}/{asset}.png" for court in MANNEQUIN
                  for asset in ("base", "dressing", "stage")}
        studio.update(f"stages/rose-court/{asset}.png" for asset in ("base", "dressing"))
        studio.update(f"stages/{court}/wardrobe/{slot}.png"
                      for court in MANNEQUIN | {"rose-court"} for slot in range(12, 18))
        self.assertEqual(expected | studio, {p.relative_to(ROOT).as_posix() for p in ROOT.rglob("*.png")})

    def test_studio_base_is_transparent_and_dressing_is_separate(self):
        for court in MANNEQUIN | {"rose-court"}:
            path = ROOT / "stages" / court
            with Image.open(path / "base.png") as base:
                self.assertEqual(base.size, (1800, 1350))
                self.assertEqual(base.mode, "RGBA")
                alpha = base.getchannel("A")
                self.assertEqual(alpha.getextrema(), (0, 255))
                self.assertEqual(alpha.getpixel((0, 0)), 0)
                self.assertLess(sum(alpha.histogram()[1:]), base.width * base.height // 2)
            for name in ("dressing",) if court == "rose-court" else ("dressing", "stage"):
                with Image.open(path / f"{name}.png") as scene:
                    self.assertEqual(scene.size, (1800, 1350))
                    self.assertEqual(scene.mode, "RGB")
        for court in MANNEQUIN | {"rose-court"}:
            for slot in range(12, 18):
                with Image.open(ROOT / "stages" / court / "wardrobe" / f"{slot}.png") as item:
                    self.assertEqual(item.size, (384, 384))
                    self.assertEqual(item.mode, "RGBA")
                    self.assertEqual(item.getchannel("A").getextrema(), (0, 255))
                    x0, y0, x1, y1 = item.getbbox()
                    self.assertGreater(min(x0, y0, 384 - x1, 384 - y1), 4)

    def test_mannequin_wearables_register_without_covering_the_face(self):
        if __package__:
            from .mannequin import ORDER
        else:
            from mannequin import ORDER
        for board in DATA["boards"]:
            if board["id"] not in MANNEQUIN:
                continue
            pieces = board["stickers"]
            for i, (p, (name, label, x, y, side)) in enumerate(zip(pieces[:12], ORDER[:12])):
                with self.subTest(board=board["id"], piece=name), Image.open(ROOT / p["image"]) as im:
                    self.assertEqual((p["id"], Path(p["image"]).stem, p["label"]), (i, name, label))
                    self.assertEqual((p["x"]*1200, p["y"]*900, p["side"]), (x, y, side))
                    width = side * 900
                    def alpha_at(px, py):
                        u = int((.5 + (px-x)/width)*384)
                        v = int((.5 + (py-y)/width)*384)
                        if 0 <= u < 384 and 0 <= v < 384:
                            return im.getpixel((u,v))[3]
                        return 0
                    for px, py in ((555,297), (605,297), (580,322)):
                        self.assertLess(alpha_at(px,py), 10)

    def test_unique_continuous_cutouts(self):
        seen = set()
        for board in DATA["boards"]:
            for piece in board["stickers"]:
                with self.subTest(piece=piece["image"]), Image.open(ROOT / piece["image"]) as im:
                    digest = hashlib.sha256(im.tobytes()).digest()
                    self.assertNotIn(digest, seen)
                    seen.add(digest)
                    # Small sheet size. A die-cut should lift as one connected piece.
                    mask = im.getchannel("A").resize((64, 64)).point(lambda a: 255 if a > 128 else 0)
                    start = mask.tobytes().index(255)
                    ImageDraw.floodfill(mask, (start % 64, start // 64), 0)
                    self.assertIsNone(mask.getbbox())


if __name__ == "__main__":
    unittest.main()
