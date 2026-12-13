"""Salon vector registration proofs. See SalonFlatTests for the real sim and live client."""
from PIL import Image, ImageDraw
from petvet_flat import draw_item


def sheet(manifest, out, plate_dir):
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
