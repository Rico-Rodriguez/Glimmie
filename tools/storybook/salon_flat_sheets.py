"""Salon vector registration proofs. See SalonFlatTests for the real sim and live client."""
import json
import re
import shutil
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw
from petvet_flat import draw_item


def runtime_proofs(source, out):
    """Reuse the real client, Verlet strands and hit points; never fake them in PIL."""
    expected = ("stage", "yaw", "album", "states", "dyes", "held", "clips", "trays")
    sources = {key: source / (key + ".png") for key in expected}

    def collect(record):
        if isinstance(record, list):
            for item in record:
                collect(item)
        if isinstance(record, dict):
            file = record.get("exportedFileName")
            if file:
                labels = " ".join(x for x in record.values() if isinstance(x, str))
                match = re.search(r"salon-proof-([a-z0-9-]+)", labels)
                if match and match[1] in expected:
                    sources[match[1]] = source / Path(file).name
            for item in record.values():
                collect(item)

    index = source / "manifest.json"
    if index.is_file():
        collect(json.loads(index.read_text(encoding="utf-8")))
    for key, path in sources.items():
        with Image.open(path) as proof:
            if proof.format != "PNG" or min(proof.size) < 400:
                raise ValueError("invalid runtime sheet: " + key)
            proof.verify()
        target = out / (key + ".png")
        if path.resolve() != target.resolve():
            shutil.copyfile(path, target)
    print("Salon iPad sheets:", ", ".join(expected))


def sheet(manifest, out, plate_dir, runtime_dir=None):
    out.mkdir(parents=True, exist_ok=True)
    items = manifest["items"]

    def put(draw, key, scale, x, y, rect=None):
        item = items[key]
        left, top, w, h = rect or item.get("placement", item["repo"])
        dest = (x + left * scale, y + top * scale, w * scale, h * scale)
        if key == "tool-scissor-half":
            # Intersect the trimmed remnant with the same source clip as Swift.
            frame = Image.new("RGBA", (int(w * scale + 1), int(h * scale + 1)))
            draw_item(ImageDraw.Draw(frame), item, (0, 0, w*scale, h*scale))
            l, t, sw, sh = item["artRect"]
            mask = Image.new("L", frame.size)
            outline = [(7, 0), (94, 0), (94, 235), (22, 235), (18, 129), (7, 119)]
            ImageDraw.Draw(mask).polygon([((u-l)*w*scale/sw, (v-t)*h*scale/sh) for u, v in outline], 255)
            frame.putalpha(ImageChops.multiply(frame.getchannel("A"), mask))
            cards.paste(frame, (round(dest[0]), round(dest[1])), frame)
        else:
            draw_item(draw, item, dest)

    cards = Image.new("RGB", (1200, 1200), "#FDF8EE")
    draw = ImageDraw.Draw(cards, "RGBA")
    for i, key in enumerate(manifest["coverage"]["tools"] + ["tool-star-dryer", "tool-scissor-half"]):
        x, y = (i % 6) * 200, (i // 6) * 200
        if key == "tool-scissor-half":
            put(draw, key, 1.7, x + 100, y + 100)
            continue
        put(draw, key, 1.7, x+15, y+15)
        tip = "dryer" if key == "tool-star-dryer" else key[5:]
        u, v = manifest["tips"][tip]
        x, y = x+15+u*1.7, y+15+v*1.7
        draw.ellipse((x-6,y-6,x+6,y+6), outline="#2E4057", width=2)
    for i, key in enumerate(manifest["coverage"]["clips"]):
        x, y = (i % 8)*150 + 75, (i // 8)*130 + 660
        put(draw, key, 1.9, x, y)
    for i, key in enumerate(manifest["coverage"]["finds"]):
        put(draw, key, 1.75, i*200+100, 1040)
    cards.save(out / "tools-clips-finds.png")

    image = Image.open(plate_dir / manifest["plates"]["berry"]["file"]).convert("RGB")
    floor = 298 + (752 - 287)*1.02
    scale = max(1024/1536, floor/933, (834-floor)/219)
    width, height = round(1536*scale), round(1152*scale)
    bg = image.resize((width,height), Image.Resampling.LANCZOS)
    stage = Image.new("RGB", (1024,834), "#F6DEE6")
    stage.paste(bg, ((1024-width)//2, round(floor - 933*scale)))
    room = ImageDraw.Draw(stage, "RGBA")
    shelf = floor - 184
    put(room, "vanity-mirror", 1, 487, 0)
    put(room, "counter-ledge", 1, 0, shelf)
    for name in ("bottles-left", "bottles-right"):
        put(room, name, 1, 487, shelf)
    for x in (235,739):
        room.line((x,0,x,68), fill="#C9A47A", width=2)
        put(room, "pendant", 1, x, 0)
    for name in ("chair-base", "chair-front", "cape"):
        put(room, name, 1.02, 487 - 300*1.02, 298 - 287*1.02)
    stage.save(out / "registration.png")
    print("Salon vector registration proofs:", out)

    if runtime_dir is not None:
        runtime_proofs(runtime_dir, out)
    else:
        print("For live client, hair and tool sheets, pass --runtime-dir with SalonFlatTests attachments.")
