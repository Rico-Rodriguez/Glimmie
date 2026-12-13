"""Run with Python 3 and Pillow from a clone containing the refinement evidence."""
import io
import subprocess

from PIL import Image, ImageDraw, ImageFont

from hand import BARE, MATCH, NAILS, OUT, PAPER, POLISH, ROOT, SKINS, hand, proof

REF = "ca0b54e1456188ad088bf55938b6d34468e6d469:tools/storybook/staging/refinement/"
NAVY, LINEN, SAND, MINT = "#2E4057", "#F4EBD9", "#E6D7BC", "#DDF0DE"


def evidence(name):
    data = subprocess.check_output(["git", "show", REF+name], cwd=ROOT)
    return Image.open(io.BytesIO(data)).convert("RGB")


def label(page, x, y, text, size=24, weight="Medium", anchor="lm"):
    font = ImageFont.truetype(str(ROOT / f"App/Resources/Fonts/Fredoka-{weight}.ttf"), size)
    draw = ImageDraw.Draw(page)
    assert draw.textbbox((x, y), text, font=font, anchor=anchor)[2] <= page.width - 24
    draw.text((x, y), text, NAVY, font, anchor=anchor)


def page_for(width, height, number, title, caption):
    page = Image.new("RGB", (width, height), PAPER)
    label(page, 32, 46, title, 42, "Bold")
    label(page, 33, 94, caption)
    ImageDraw.Draw(page).rounded_rectangle((width-269, 26, width-32, 77), 25, "#FDF2CC")
    label(page, width-150, 51, f"GLIMMIE    /    {number} of 3", 22, "SemiBold", "mm")
    return page


def cell(page, x, y, art, title, subtitle, fill=LINEN):
    w, h = art.size
    d = ImageDraw.Draw(page)
    d.rounded_rectangle((x-2, y, x+w+1, y+h+82), 19, SAND)
    d.rectangle((x-2, y+h+54, x+w+1, y+h+82), SAND)
    d.rounded_rectangle((x, y, x+w-1, y+96), 17, fill)
    label(page, x+16, y+24, title, 25, "SemiBold")
    label(page, x+16, y+56, subtitle, 20)
    d.rectangle((x, y+78, x+w-1, y+77+h), PAPER)
    page.paste(art, (x, y+78), art if art.mode == "RGBA" else None)


def comparison():
    page = page_for(1664, 896, 1, "Nail Salon   /   Hand comparison",
                    "Skin 1    •    Periwinkle on the index, dusty berry on the ring and little fingers    •    Bare thumb and middle finger")
    old = evidence("sheets/08-hand.png")
    cell(page, 32, 132, old.crop((26, 139, 546, 789)), "Before   /   Original", "Sheet 08   •   Three nails painted")
    cell(page, 572, 132, old.crop((553, 139, 1073, 789)), "Before   /   Rejected revision", "Sheet 08   •   Three nails painted")
    cell(page, 1112, 132, proof(1, MATCH), "After   /   Proposed hand", "Same 520 × 650 view   •   Three nails painted", MINT)
    page.save(OUT / "01-comparison.png")


def tones():
    page = page_for(1684, 1316, 2, "Nail Salon   /   Eight skin tones",
                    "After    •    Skin numbers follow the Dress Up palette. Each swatch below uses the in-game polish color.")
    choices = [(3, "Pale pink"), (8, "Violet"), (0, "Cherry"), (6, "Mint"),
               (10, "Midnight"), (11, "White"), (5, "Lemon"), (1, "Rose")]
    assert len(choices) == len(SKINS)
    for tone, (index, name) in enumerate(choices):
        x, y = 32+410*(tone % 4), 132+586*(tone//4)
        color = POLISH[index]
        art = proof(tone, (color,)*5, dimensions=(388, 485))
        cell(page, x, y, art, f"Skin {tone}   /   {SKINS[tone]}",
             f"{name}  {color}  •  Finished")
        ImageDraw.Draw(page).ellipse((x+334, y+10, x+370, y+46), color, NAVY, 2)
    page.save(OUT / "02-skin-and-polish.png")


def studio():
    # Original controls at native resolution. Rebuild the left stage in flat
    # colors at the evidence scale, using BeautyWorld.handBox and stageSize.
    controls = evidence("03-salon-hand-nails.jpg")
    assert controls.size == (1206, 555)
    frame = Image.new("RGB", controls.size, "#FCE5DA")
    panel = controls.crop((490, 14, 1106, 512))
    panel_mask = Image.new("L", panel.size)
    ImageDraw.Draw(panel_mask).rounded_rectangle((0, 0, 615, 497), 24, 255)
    frame.paste(panel, (490, 14), panel_mask)
    stage = Image.new("RGB", (1200, 1580), PAPER)
    d = ImageDraw.Draw(stage)
    d.rounded_rectangle((40, 916, 1160, 1706), 80, "#DCF2EC")
    for y in range(964, 1580, 52):
        for x in range(80, 1120, 20):
            d.line((x, y, x+7, y), PAPER, 4)
    colors = (None, POLISH[8], None, POLISH[1], POLISH[1])
    # 600/520 fit leaves 20 stage units above and below the proof box.
    art = hand(2, colors).crop((120, 158, 1680, 2212)).resize(stage.size, Image.Resampling.BOX)
    stage.paste(art, mask=art)
    clip = Image.new("L", stage.size)
    ImageDraw.Draw(clip).rounded_rectangle((0, 0, 1199, 1579), 80, 255)
    d.rounded_rectangle((0, 0, 1199, 1579), 80, outline=SAND, width=9)
    stage.putalpha(clip)
    stage = stage.resize((380, 500), Image.Resampling.LANCZOS)
    frame.paste(stage, (98, 13), stage)
    return frame


def detail():
    page = page_for(1712, 1260, 3, "Nail Salon   /   At play and up close",
                    "After    •    The studio mockup pairs the proposed hand with the original controls at the screenshot’s native size.")
    cell(page, 32, 132, studio(), "Manicure screen   /   1206 × 555",
         "Skin 2    •    Violet and rose finished on three fingers    •    Thumb and middle bare", MINT)
    cell(page, 1264, 132, proof(7, BARE, dimensions=(416, 520)), "Bare hand", "Skin 7    •    No polish")
    label(page, 32, 827, "Fingertips   /   2.5× detail", 31, "SemiBold")
    examples = [(2, None, "Bare", "No polish"), (0, 3, "Finished", "Pale pink"),
                (4, 0, "Wet", "Cherry"), (7, 10, "Decorated", "Midnight"),
                (5, 13, "Finished", "Teal")]
    for i, (tone, index, state, name) in enumerate(examples):
        x, y = NAILS[i][:2]
        crop = hand(tone, BARE if index is None else (POLISH[index],)*5, state.lower(),
                    scale=10, region=(x-62, y-59, 124, 120))
        title = ["Thumb", "Index", "Middle", "Ring", "Little"][i]
        cell(page, 32+i*334, 858, crop.resize((310, 300), Image.Resampling.LANCZOS),
             f"{title}   /   {state}", f"Skin {tone}    •    {name}")
    page.save(OUT / "03-studio-and-detail.png")


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    comparison()
    tones()
    detail()
