"""Host catalog checks. preview() composes actual resources, without simulating the app."""
import json
from pathlib import Path
import unittest

from PIL import Image, ImageDraw, ImageFilter, ImageOps

ROOT = Path(__file__).resolve().parents[2] / "App/Resources/Games/PuffyContent"
DATA = json.loads((ROOT / "catalog.json").read_text(encoding="utf8"))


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
        self.assertTrue({"princess", "unicorn"} <= {b["id"] for b in boards})
        for b in boards:
            with self.subTest(board=b["id"]):
                self.assertRegex(b["sheetColor"], "^[0-9A-F]{6}$")
                self.assertEqual(b["columns"], 2)
                with Image.open(ROOT / b["scene"]) as scene:
                    self.assertEqual(scene.size, (1800, 1350))
                self.assertEqual([p["id"] for p in b["stickers"]], list(range(12)))
                self.assertEqual(len({p["image"] for p in b["stickers"]}), 12)
                for p in b["stickers"]:
                    self.assertTrue(p["label"].strip())
                    self.assertTrue(.16 <= p["side"] <= .35)
                    for a in ("x", "y"):
                        self.assertTrue(p["side"]/2 <= p[a] <= 1-p["side"]/2, p)
                    with Image.open(ROOT / p["image"]) as im:
                        self.assertEqual(im.size, (384, 384))
                        self.assertEqual(im.mode, "RGBA")
                        x, y, r, s = im.getbbox()
                        self.assertGreaterEqual(max(r-x, s-y), 340)
                        self.assertGreater(min(x, y, 384-r, 384-s), 0)
                        self.assertGreater(im.getchannel("A").histogram()[255], 24000)


if __name__ == "__main__":
    unittest.main()
