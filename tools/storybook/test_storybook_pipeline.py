#!/usr/bin/env python3
"""Pipeline unit tests: python3 -m unittest tools.storybook.test_storybook_pipeline
(or run this file directly). No vtracer needed; tracing config is tested,
the trace call itself needs requirements.txt installed."""
import json
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import storybook_pipeline as sp

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", ".."))


def girl_manifest():
    grouped = open(os.path.join(HERE, "sources",
                                "storybook-girl-grouped.svg")).read()
    expr = open(os.path.join(HERE, "sources",
                             "storybook-girl-expressions.svg")).read()
    return sp.build_manifest(grouped, expr)


class PathParserTests(unittest.TestCase):
    def test_vtracer_absolute_and_relative(self):
        segs = sp.path_segments("M10,10C20,10,30,20,30,30c5,5,5,10,0,15Z")
        self.assertEqual(segs[0], ("M", (10.0, 10.0)))
        self.assertEqual(segs[1][0], "C")
        self.assertEqual(segs[2][-1], (30.0, 45.0))  # relative c resolved
        self.assertEqual(segs[3], ("Z",))

    def test_rejects_garbage(self):
        with self.assertRaises(ValueError):
            sp.path_segments("M10,10Q20,20,30,30")
        with self.assertRaises(ValueError):
            sp.path_segments("C1,2,3")


class ManifestTests(unittest.TestCase):
    def setUp(self):
        self.m = girl_manifest()

    def test_part_counts_and_expressions(self):
        self.assertEqual(len(self.m["parts"]), 38)
        self.assertEqual(self.m["expressions"],
                         ["neutral", "closed", "laugh", "surprised"])
        neutral = sp.visible_parts(self.m, "neutral")
        self.assertEqual(len(neutral), 19)  # bg dropped, 19 named parts
        self.assertNotIn("bg", [p["id"] for p in self.m["parts"]])

    def test_paint_order_preserved_non_contiguous(self):
        ids = [p["id"] for p in sp.visible_parts(self.m, "neutral")]
        # hair-back, face, dress-main, hair-top: authored order, not grouped
        self.assertEqual(ids[:4], ["hair-back", "face", "dress-main", "hair-top"])
        orders = [p["paintOrder"] for p in self.m["parts"]]
        self.assertEqual(orders, list(range(38)))

    def test_expression_visibility(self):
        laugh = [p["id"] for p in sp.visible_parts(self.m, "laugh")]
        self.assertNotIn("eye-l", laugh)
        self.assertNotIn("mouth", laugh)
        self.assertIn("laugh-1", laugh)
        closed = [p["id"] for p in sp.visible_parts(self.m, "closed")]
        self.assertIn("mouth", closed)       # mouth stays when eyes close
        self.assertNotIn("eye-l", closed)

    def test_anchors_clips_and_tint_roles(self):
        by_id = {p["id"]: p for p in self.m["parts"]}
        self.assertEqual(by_id["hair-back"]["anchor"], [512, 190])
        self.assertEqual(by_id["hair-back"]["clip"], [180.0, 60.0, 664.0, 520.0])
        self.assertEqual(by_id["dress-main"]["tintRole"], "dress")
        self.assertEqual(by_id["sleeve-l"]["tintRole"], "dressShade")
        self.assertAlmostEqual(by_id["eye-l"]["anchor"][0], 431.8, places=1)

    def test_qa_gates_pass_and_catch_black(self):
        errors, warnings = sp.validate_manifest(self.m)
        self.assertEqual(errors, [])
        bad = json.loads(json.dumps(self.m))
        bad["parts"][0]["fill"] = "#0A0A0A"
        errors, _ = sp.validate_manifest(bad)
        self.assertTrue(any("near-black" in e for e in errors))
        self.assertFalse(sp.is_near_black("#2E4057"))  # story navy passes
        self.assertFalse(sp.is_near_black("#1D2F43"))  # traced navy passes

    def test_bundled_manifest_matches_sources(self):
        bundled = json.load(open(os.path.join(
            REPO, "App/Resources/Games/Storybook/storybook-girl.json")))
        self.assertEqual(bundled, self.m)


try:
    import scipy  # noqa: F401
    HAVE_SCIPY = True
except ImportError:
    HAVE_SCIPY = False


class KeyingTests(unittest.TestCase):
    @unittest.skipUnless(HAVE_SCIPY, "scipy not installed (requirements.txt)")
    def test_cutout_and_slice_synthetic(self):
        from PIL import Image, ImageDraw
        with tempfile.TemporaryDirectory() as tmp:
            im = Image.new("RGB", (600, 600), (253, 248, 238))
            d = ImageDraw.Draw(im)
            for r in range(3):
                for c in range(3):
                    x, y = 60 + c * 200, 60 + r * 200
                    d.ellipse([x, y, x + 80, y + 80], fill=(226, 133, 126))
            src = os.path.join(tmp, "page.png")
            im.save(src)
            report = sp.slice_sprite_page(src, os.path.join(tmp, "out"))
            self.assertEqual(len(report["items"]), 9)
            qa = sp.qa_image(report["items"][0]["file"])
            self.assertTrue(qa["has_transparency"])
            self.assertEqual(qa["near_black_px"], 0)

    def test_keying_tolerance_guard(self):
        from PIL import Image
        with self.assertRaises(AssertionError):
            sp.key_background(Image.new("RGB", (10, 10)), {"cand": 40})


class TraceConfigTests(unittest.TestCase):
    def test_flat_and_palette_locked(self):
        self.assertEqual(sp.trace_config(),
                         dict(color_precision=6, layer_difference=16,
                              filter_speckle=8, max_colors=24,
                              path_precision=0))
        locked = sp.trace_config(palette_locked=True)
        self.assertEqual(len(locked["palette"]), 15)
        self.assertNotIn("max_colors", locked)


if __name__ == "__main__":
    unittest.main()
