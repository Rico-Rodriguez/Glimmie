"""Render the committed Lane C storyboards without external artwork or services."""
from pathlib import Path
from xml.etree import ElementTree as XML
import io

from PIL import Image
import resvg_py

SOURCE = Path(__file__).resolve().parent
OUT = SOURCE.parents[2]/"build"/"ux-stations-review"
PANELS = [
    ("01-icecream", "IceCream", ["Order", "Goal", "Serve", "Payoff"]),
    ("02-pizza", "Pizza", ["Order", "Goal", "Serve", "Payoff"]),
    ("03-potionlab", "PotionLab", ["Order", "Goal", "Serve", "Payoff"]),
    ("04-coloring-studio", "Coloring studio", ["Choose", "Fill", "Decorate", "Finish"]),
    ("05-tablet", "Tablet comparison", []),
]


def load_sheet(name, title, stages):
    raw = (SOURCE/f"{name}.svg").read_text(encoding="utf-8")
    root = XML.fromstring(raw)
    ns = "{http://www.w3.org/2000/svg}"
    assert root.tag == ns+"svg"
    assert title in root.find(ns+"title").text
    caption = {node.text.strip() for node in root.iter(ns+"text") if node.text}
    assert set(stages) <= caption, (name, caption)
    for node in root.iter():
        if node.tag.endswith(("image","use")):
            for key, val in node.attrib.items():
                if key.endswith("href"):
                    assert val.startswith(("data:", "#")), (name, val[:100])
    img = Image.open(io.BytesIO(resvg_py.svg_to_bytes(svg_string=raw))).convert("RGB")
    assert img.width == int(root.get("width")) and img.height == int(root.get("height"))
    return img


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    images = []
    for key, label, stages in PANELS:
        art = load_sheet(key, label, stages)
        art.save(OUT/f"glimmie-ux-c-{key}.jpg", quality=89, optimize=True)
        images.append(art)
    images[0].save(OUT/"glimmie-ux-c-storyboard.pdf", "PDF", save_all=True,
                   append_images=images[1:], resolution=148, title="Glimmie UX Lane C | Station and studio storyboard")
    print(f"Validated and rendered {len(images)} local storyboard sheets")
