"""Check shipped resources for the native play rooms without rendering iOS views."""
import json
import re
import unittest
import wave
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "App/Resources"
GAMES = ASSETS / "Games"
CODE = ROOT / "App/Sources/Games"


def load(path):
    return json.loads(path.read_text(encoding="utf-8"))


class NewModeAssetTests(unittest.TestCase):
    def png(self, path):
        with Image.open(path) as image:
            self.assertEqual(image.format, "PNG", path)
            image.load()
            self.assertIsNotNone(image.getbbox(), path)
            return image.size

    def test_tidy_plates_and_character_layers(self):
        # One broken dependency makes the entire shared flat catalog fall back.
        base = GAMES / "Storybook"
        manifest = load(base / "storybook-tidy.json")
        self.assertEqual(len(manifest["rooms"]), 6)  # Two additional rooms use Swift paths.
        for group in ("rooms", "scenes"):
            for entry in manifest[group].values():
                for name in filter(None, (entry["file"], entry.get("front"))):
                    w, h = self.png(base / name)
                    x, y = entry["design"]
                    self.assertAlmostEqual(w / h, x / y, delta=0.003, msg=name)

        base = GAMES / "Tidy/sprites"
        atlas = load(base / "atlas.json")
        source = (CODE / "Tidy/UnpackingItems.swift").read_text(encoding="utf-8")
        keys = set(re.findall(r'TidyCharacterArt.draw\("([^"]+)"', source))
        self.assertTrue(keys)
        self.assertFalse(keys.difference(sprite["id"] for sprite in atlas["sprites"]))
        canvas = atlas["canvas"]
        for sprite in atlas["sprites"]:
            layers = [sprite, *sprite["layers"], *sprite["expressions"].values()]
            for layer in layers:
                size = self.png(base / layer["image"])
                self.assertEqual(size, (canvas["w"], canvas["h"]), layer["image"])

    def test_puffy_png_decode_including_boards(self):
        base = GAMES / "PuffyContent"
        for board in load(base / "catalog.json")["boards"]:
            self.assertEqual(self.png(base / board["scene"]), (1800, 1350))
            for sticker in board["stickers"]:
                self.assertEqual(self.png(base / sticker["image"]), (384, 384))

    def test_contact_audio_resources_have_pcm_signal(self):
        # Puffy and Felt also generate PCM, exercised in their Swift suites.
        groups = {
            ASSETS / "Sounds": "flip tap boing sparkle coin ding note1 note2 note3 note4 whoosh pop",
            GAMES / "Tidy": "pickup boop pop whoosh chime clink tink tok thud click pat plunk",
            GAMES / "Aquarium": "puff pop bloop swish splish blub",
        }
        for folder, names in groups.items():
            for name in names.split():
                path = folder / (name + ".wav")
                with self.subTest(path=path), wave.open(str(path), "rb") as clip:
                    self.assertGreater(clip.getnframes(), 0)
                    pcm = clip.readframes(clip.getnframes())
                    self.assertEqual(len(pcm), clip.getnframes() * clip.getnchannels() * clip.getsampwidth())
                    self.assertGreater(len(set(pcm)), 2)
        self.assertGreater((GAMES / "Tidy/calm.m4a").stat().st_size, 0)


if __name__ == "__main__":
    unittest.main()
