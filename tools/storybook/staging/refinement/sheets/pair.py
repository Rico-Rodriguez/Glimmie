"""Pair unmodified iPad captures by proof ID. Run from the repo root:
python tools/storybook/staging/refinement/sheets/pair.py BEFORE_DIR AFTER_DIR
Each directory holds the xcresulttool export (manifest.json and PNGs).
"""
import json
import re
import sys
from math import ceil
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

OUT = Path(__file__).resolve().parent
PAPER, NAVY, SAND = "#FDF8EE", "#2E4057", "#E6D7BC"


def font(size, weight="Medium"):
    return ImageFont.truetype(f"App/Resources/Fonts/Fredoka-{weight}.ttf", size)


def captures(directory):
    root = Path(directory)
    result = {}
    for case in json.loads((root / "manifest.json").read_text(encoding="utf8")):
        for item in case["attachments"]:
            name = item["suggestedHumanReadableName"]
            match = re.fullmatch(r"proof-(.+)_\d+_[0-9A-Fa-f-]+\.png", name)
            if match:
                key = match[1]
                assert key not in result and not item["isAssociatedWithFailure"], key
                result[key] = root / item["exportedFileName"]
    return result


before, after = map(captures, sys.argv[1:])
assert before.keys() == after.keys() and len(before) == 123
seen = set()


def sheet(name, title, keys, cols, w, h, labels=None):
    cw, ch = 2 * w + 36, h + 68
    width, height = 24 + cols * cw, 108 + ceil(len(keys) / cols) * ch
    page = Image.new("RGB", (width, height), PAPER)
    draw = ImageDraw.Draw(page)
    draw.text((26, 14), title, NAVY, font(34, "Bold"))
    draw.text((26, 57), "GLIMMIE   /   iPad simulator     •     Matched views     •     Visual review only", NAVY, font(19))
    draw.rounded_rectangle((width - 233, 24, width - 27, 69), 22, "#FDF2CC")
    draw.text((width - 130, 46), "PROPOSAL   /   " + name[:2], NAVY, font(19, "SemiBold"), anchor="mm")
    for i, key in enumerate(keys):
        seen.add(key)
        x, y = 24 + (i % cols) * cw, 100 + (i // cols) * ch
        label = labels[i] if labels else key.split("-", 1)[1]
        draw.rounded_rectangle((x, y, x + 2 * w + 11, y + h + 44), 15, SAND)
        draw.rounded_rectangle((x, y, x + 2 * w + 11, y + 42), 15, "#F4EBD9")
        draw.text((x + 14, y + 20), "BEFORE", NAVY, font(17, "SemiBold"), anchor="lm")
        draw.text((x + w + 6, y + 20), label, NAVY, font(21, "SemiBold"), anchor="mm")
        draw.rounded_rectangle((x + 2 * w - 84, y + 5, x + 2 * w + 4, y + 36), 14, "#DDF0DE")
        draw.text((x + 2 * w - 40, y + 20), "AFTER", NAVY, font(17, "SemiBold"), anchor="mm")
        for side, files in enumerate((before, after)):
            xx = x + 2 + side * (w + 7)
            with Image.open(files[key]) as frame:
                assert frame.width <= w and frame.height <= h, (key, frame.size)
                draw.rectangle((xx, y + 39, xx + w - 1, y + h + 38), "#DCEEFB" if w == 308 else PAPER)
                page.paste(frame, (xx + (w - frame.width) // 2, y + 39 + (h - frame.height) // 2), frame.convert("RGBA"))
    page.save(OUT / (name + ".png"))
    print(name, len(keys), page.size)


for name, title, group, cols in [
    ("01-dresses", "Dress Up   /   Dresses & sleepwear", "dress", 4),
    ("02-separates", "Dress Up   /   Tops & bottoms", "top", 3),
    ("03-outerwear", "Dress Up   /   Jackets & capes", "outer", 2),
    ("04-wings", "Dress Up   /   Wings & back pieces", "back", 3),
    ("05-neck", "Dress Up   /   Neckwear", "neck", 3),
    ("06-grips", "Dress Up   /   Hands & props", "hold", 3),
    ("07-hats", "Dress Up   /   Headwear", "hat", 5),
]:
    sheet(name, title, sorted(k for k in before if k.startswith(group + "-")), cols, 308, 416)

sheet("08-hand", "Manicure   /   Hand & polish", ["hand"], 1, 520, 650, ["Three painted nails"])
sheet("09-counter", "Bakery   /   At the counter", ["order", "serve"], 1, 1800, 834, ["Order  •  1194 pt", "Serve  •  1800 pt"])
sheet("10-kitchen", "Bakery   /   Four kitchen steps", [f"kitchen-{i}" for i in range(4)], 1, 1194, 834, ["Mix", "Bake", "Frost", "Decorate"])
sheet("11-menu", "Dress Up   /   Activity menu", ["menu"], 1, 1668, 834, ["Activity picker"])
sheet("12-trays", "Dress Up   /   Wardrobe", ["tray-outer", "tray-back", "tray-neck"], 1, 480, 786, ["Outerwear", "Wings & back", "Neckwear"])
sheet("13-scenes", "Dress Up   /   Character against backdrops", ["bg_bedroom", "bg_park", "bg_candy"], 1, 1194, 834, ["Bedroom", "Park", "Candy"])
sheet("14-tidy", "Tidy   /   Room & shelves", ["room", "tidy-0", "tidy-1", "tidy-2"], 1, 1194, 834, ["Unpacking", "Bookshelf", "Fridge", "Toys"])
sheet("15-petvet", "Pet Vet   /   Clinic", ["lobby", "exam"], 1, 1194, 834, ["Waiting room", "Examination"])
assert seen == set(before), set(before) - seen
print("All", len(seen), "pairs placed without resampling.")
