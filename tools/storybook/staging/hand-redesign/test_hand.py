"""Geometry and pixel checks for the sample renderer only."""
import unittest

from PIL import Image, ImageChops, ImageColor, ImageFilter

from hand import (BED, CONTOUR, NAILS, OUT, POLISH, SKINS, curve, hand,
                  local, mask, paint, target)


class HandTests(unittest.TestCase):
    def test_shipped_inputs(self):
        self.assertEqual(len(set(SKINS)), 8)
        self.assertEqual(len(set(POLISH)), 14)
        self.assertEqual(len(NAILS), 5)

    def test_skin_margin(self):
        body = mask((600, 760), curve(CONTOUR))
        # Removing 10 units at every edge must leave all five beds intact.
        safe = body.filter(ImageFilter.MinFilter(21))
        for i in range(5):
            bed = mask(body.size, [local(i, u, v) for u, v in curve(BED)])
            self.assertIsNone(ImageChops.subtract(bed, safe).getbbox(), i)

    def test_targets(self):
        # At least a 60-pixel diameter at the scale of the supplied studio screenshot.
        self.assertGreater(96 * 380 / 520, 60)
        for i, (x, y, *_) in enumerate(NAILS):
            for dx in range(-48, 49):
                for dy in range(-48, 49):
                    if dx*dx + dy*dy <= 48**2:
                        self.assertEqual(target(x+dx, y+dy), i)
        self.assertIsNone(target(310, 430))

    def test_clipping(self):
        for i, (x, y, *_) in enumerate(NAILS):
            for color in POLISH:
                for state in ("wet", "finished", "decorated"):
                    with self.subTest(i=i, color=color, state=state):
                        _, bed, layer = paint((240, 240), i, color, state, 2, (x-60, y-60))
                        alpha = layer.getchannel("A")
                        self.assertIsNone(ImageChops.subtract(alpha, bed).getbbox())
                        self.assertIsNotNone(alpha.getbbox())
                        if state == "wet":
                            self.assertIsNotNone(ImageChops.subtract(bed, alpha).getbbox())
                        else:
                            self.assertIsNone(ImageChops.difference(bed, alpha).getbbox())
                        values = {rgba[:3] for _, rgba in layer.getcolors() if rgba[3]}
                        self.assertIn(ImageColor.getrgb(color), values)
                        if state == "decorated":
                            self.assertIn((244, 207, 101), values)

    def test_bare_vs_painted(self):
        for tone in range(len(SKINS)):
            bare = hand(tone, scale=1).convert("RGB")
            beds = Image.new("L", bare.size)
            for i in range(5):
                nail = mask(bare.size, [(round(x), round(y)) for x, y in
                                        (local(i, u, v) for u, v in curve(BED))])
                beds = ImageChops.lighter(beds, nail)
            for state in ("wet", "finished", "decorated"):
                art = hand(tone, (POLISH[tone],)*5, state, scale=1).convert("RGB")
                delta = ImageChops.difference(art, bare)
                self.assertIsNotNone(delta.getbbox())
                delta.paste((0, 0, 0), mask=beds)
                self.assertIsNone(delta.getbbox())

    def test_sheets(self):
        expected = {"01-comparison.png": (1664, 896), "02-skin-and-polish.png": (1684, 1316),
                    "03-studio-and-detail.png": (1712, 1260)}
        for name, size in expected.items():
            with Image.open(OUT / name) as page:
                self.assertEqual(page.size, size)
                page.verify()
