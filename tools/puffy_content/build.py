"""Compile the self-contained game assets with Python 3, Pillow and PyMuPDF.

Run python3 -B tools/puffy_content/build.py from the repo root. The app only
needs Games/PuffyContent. No vector parsing or cross-game lookup at runtime.
"""
import json

from PIL import Image, ImageFilter
import pymupdf
import moonlit_library

from art import GAMES
from boards import BOARDS
from scenes import scene
from stickers import sticker
from variants import add_variants
from mannequin import compile_boards
from dense_woods_salon import build_dense

OUT = GAMES / "PuffyContent"


def render(svg, w, h, scale):
    xml = f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}">{svg}</svg>'
    with pymupdf.open(stream=xml.encode(), filetype="svg") as doc:
        pix = doc[0].get_pixmap(matrix=pymupdf.Matrix(scale, scale), alpha=True)
        return Image.frombytes("RGBa", (pix.width, pix.height), pix.samples).convert("RGBA")


def cutout(key):
    # Pad before trimming so ornaments extending beyond the nominal cell survive.
    art = render(f'<g transform="translate(15 15)">{sticker(key)}</g>', 130, 130, 6)
    art = art.crop(art.getbbox())
    art.thumbnail((352, 352), Image.Resampling.LANCZOS)
    centered = Image.new("RGBA", (384, 384))
    centered.alpha_composite(art, ((384-art.width)//2, (384-art.height)//2))
    # Threshold a soft expansion of the ink for rounded, continuous paper edges.
    mask = centered.getchannel("A").filter(ImageFilter.GaussianBlur(6))
    mask = mask.point(lambda p: 255 if p > 17 else 0).filter(ImageFilter.GaussianBlur(.82))
    backing = Image.new("RGBA", centered.size, "#FFFCF4")
    backing.putalpha(mask)
    backing.alpha_composite(centered)
    return backing


def build():
    catalog = []
    for name, (title, tint, pieces) in BOARDS.items():
        folder = OUT / name
        folder.mkdir(exist_ok=True, parents=True)
        plate = render(scene(name), 1200, 900, 2).convert("RGB")
        plate.resize((1800, 1350), Image.Resampling.LANCZOS).save(folder / "scene.png")
        sheet = []
        for slot, (key, label, x, y, side) in enumerate(pieces):
            file = key.rsplit(":", 1)[-1].split("/")[-1] + ".png"
            cutout(key).save(folder / file)
            sheet.append(dict(id=slot, label=label, image=f"{name}/{file}",
                              x=x/100, y=y/100, side=side/100))
        catalog.append(dict(id=name, title=title, sheetColor=tint, columns=2,
                            scene=f"{name}/scene.png", stickers=sheet))
    add_variants(OUT, catalog, render)
    moonlit_library.build(OUT / moonlit_library.ID, render)
    catalog.append(moonlit_library.catalog_entry())
    catalog.extend(compile_boards(OUT, render))
    catalog.extend(build_dense(OUT, render))
    (OUT / "catalog.json").write_text(json.dumps(dict(version=1, boards=catalog), indent=2)
                                      + "\n", encoding="utf8")


if __name__ == "__main__":
    build()
