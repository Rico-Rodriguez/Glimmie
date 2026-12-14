"""Reproduce landscape host samples with Swift 6 Docker, Pillow and NumPy.
Geometry/PCM come from application Swift. Pillow approximates native drawing.
Run from the repo with python3 -B docs/art/proof/native-aaa-puffy-feel2/render.py
"""
import base64
import json
import math
import subprocess
import wave
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageOps

OUT = Path(__file__).resolve().parent
ROOT = OUT.parents[3]
GAME = ROOT / "App/Sources/Games"
ASSETS = ROOT / "App/Resources/Games/PuffyContent"
CREAM = "#FDF8EE"
INK = "#2E4057"

# Just as in the portable tests, remove only Apple-specific dependencies.
def swift():
    def read(path):
        return path.read_text(encoding="utf8")

    def source(name):
        return read(GAME / "PuffyStickers" / f"PuffySticker{name}.swift")

    program = "\n".join([
        "import Foundation",
        read(GAME / "PuffyContent/PuffyContentCatalog.swift"),
        source("Store").split("final class PuffyStickerStore")[0].replace(
            "Bundle.main", 'Bundle(path: "/src/App/Resources")!'),
        source("Contact"),
        source("Motion").split("/// One resolved face")[0],
        source("Feedback").split("    // Sound owns")[0].replace(
            "PuffyStickerFeedback.playContact", "{ _ in }") + "}",
        source("Sound").split("// Playback")[0],
        r"""
func sample(_ page: PuffyStickerPage, _ size: CGSize, _ left: CGFloat, _ top: CGFloat, _ bottom: CGFloat) {
    let b = PuffyBookLayout(size: size, left: left, right: left, top: top, bottom: bottom)
    func printPoint(_ x: CGFloat, _ y: CGFloat) { print(x + left, y + top, terminator: " ") }
    print(page.rawValue, b.scenery.width, b.scenery.height, b.stickerSide, b.button, b.gap,
          b.sheet.minX + left, page.sheet!.bankCount, left, top, bottom, b.dotSide)
    for id in page.order.prefix(4) {
        let center = b.slot(page.order.firstIndex(of: id)!)
        printPoint(center.x, center.y)
        print(id)
    }
    for id in 0..<12 {
        let scale = b.suggestedScale(page: page, id: id)
        let p = b.normalized(b.suggestion(page: page, id: id), scale: scale)
        let c = b.point(x: p.x, y: p.y)
        printPoint(c.x, c.y)
        print(b.stickerSide * CGFloat(scale))
    }
    let motion = PuffyStickerMotion(progress: 0.57)
    let landing = PuffyStickerMotion.landingScale(progress: 0, reduceMotion: false)
    print(landing.width, landing.height)
    for i in -11...11 {
        print(motion.surface(CGFloat(i) * 1.44 / 22, grip: 0.36, pull: .zero).x)
    }
}
sample(.unicorn, CGSize(width: 750, height: 369), 47, 0, 21)
sample(.princess, CGSize(width: 1194, height: 790), 0, 24, 20)
for variant in 0..<PuffyStickerSound.variants {
    for phase in PuffyStickerFeedback.Phase.allCases {
        let wav = PuffyStickerSound.wave(phase, variant: variant)
        print(phase, PuffyStickerSound.volume, wav.base64EncodedString())
    }
}
"""])
    for framework in ("Combine", "SwiftUI", "AVFoundation"):
        program = program.replace("import " + framework, "")
    data = subprocess.check_output(
        ["docker", "run", "--rm", "-i", "--network", "none", "-v", f"{ROOT}:/src:ro",
         "-w", "/src", "swift:6.0", "swift", "-"], input=program.encode())
    return iter(data.decode().splitlines())


def tint(image, color, opacity=1):
    ink = Image.new("RGBA", image.size, color)
    ink.putalpha(image.getchannel("A").point(lambda a: round(opacity*a)))
    return ink


def face(path, side):
    n = round(side)
    image = Image.open(ASSETS / path).convert("RGBA").resize((n, n), Image.Resampling.LANCZOS)
    y, x = np.indices((n, n))
    t = (np.hypot(x/n - .34, y/n + .29) - .22) / 1.04
    pixels = np.array(image)
    rgb = pixels[:, :, :3].astype(float)
    for color, stops in ((255, [.02, .3, .05, 0, 0]), ([46, 64, 87], [0, 0, 0, 0, .19])):
        alpha = np.interp(t, [0, .28, .31, .56, 1], stops)[:, :, None]
        rgb += (color - rgb) * alpha
    pixels[:, :, :3] = rgb
    return Image.fromarray(pixels)


def roll(image, projection):
    n = image.width
    dim = round(1.6*n)
    result = Image.new("RGBA", (dim, dim))
    back = tint(image, "#AD928A")
    strip = n*1.44/22
    for i, (a, b) in enumerate(zip(projection, projection[1:])):
        a, b = a*n, b*n
        slope = (b-a)/strip
        if abs(slope) <= .002:
            continue
        left = math.floor(dim/2 + min(a, b) - .7)
        right = math.ceil(dim/2 + max(a, b) + .7)
        patch = (back if slope < 0 else image).transform(
            (right-left, dim), Image.Transform.AFFINE,
            (1/slope, 0, (left-dim/2-a)/slope+(i-11)*strip+n/2, 0, 1, (n-dim)/2),
            Image.Resampling.BICUBIC)
        light = .08+.19*abs(slope) if slope < 0 else max(-.08, .31*(1-slope))
        rgb = patch.convert("RGB").point(lambda x: round(x + 255*light))
        rgb.putalpha(patch.getchannel("A"))
        result.alpha_composite(rgb, (left, 0))
    return result


def paste(board, img, x, y, rise=None):
    x, y = round(x-img.width/2), round(y-img.height/2)
    if rise is not None:
        blur = 4 + rise*.6
        margin = round(blur*3)
        shadow = ImageOps.expand(tint(img, INK, .36 if rise else .21), margin)
        board.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(blur)),
                              (x-margin+round(rise*.2), y-margin+6+round(rise)))
        if not rise:
            board.alpha_composite(tint(img, INK, .33), (x, y+min(8, round(img.width*.026))))
    board.alpha_composite(img, (x, y))


def render(lines, filename):
    name, *values = next(lines).split()
    sw, h, side, button, gap, sheet, banks, left, top, bottom, dot = [float(v)*2 for v in values]
    slots = [tuple(float(v)*2 for v in next(lines).split()) for _ in range(4)]
    homes = [tuple(float(v)*2 for v in next(lines).split()) for _ in range(12)]
    squash = list(map(float, next(lines).split()))
    projection = [float(next(lines)) for _ in range(23)]
    data = json.loads((ASSETS / "catalog.json").read_text())
    page = next(p for p in data["boards"] if p["id"] == name)
    art = {item["id"]: item["image"] for item in page["stickers"]}
    w = round(2*slots[0][0] - sheet + left)
    board = Image.new("RGBA", (w, round(h)), "#" + page["sheetColor"])
    scene = Image.open(ASSETS / page["scene"]).convert("RGBA")
    board.alpha_composite(ImageOps.fit(scene, (round(sw), round(h)), Image.Resampling.LANCZOS))
    draw = ImageDraw.Draw(board)
    draw.rectangle((sheet, 0, sheet+5, h), CREAM)
    board.alpha_composite(Image.new("RGBA", (round(button+24), round(h-top-bottom)), "#FDF8EEDB"),
                          (round(left), round(top)))
    phone = name == "unicorn"
    seated = [1, 3, 5, 8, 9, 0] if phone else [0, 2, 3, 5, 6, 8, 11, 7]
    for x, y, identifier in slots:
        key = int(identifier/2)
        sticker = face(art[key], side)
        empty = key in seated
        paste(board, tint(sticker, "#AD928A", .56) if empty else sticker, x, y, None if empty else 0)
        if not phone and key == 7:
            r = side*.46
            ring = Image.new("RGBA", board.size)
            ImageDraw.Draw(ring).ellipse((x-r, y-r, x+r, y+r), "#FDF8EE61", outline=INK, width=4)
            board.alpha_composite(ring)
            glyph(draw, x, y, side*.36, "⇣")
    for key in seated:
        x, y, s = homes[key]
        item = face(art[key], s)
        if not phone and key == 7:
            paste(board, roll(item, projection), x, y, min(36, .57*s*.13))
        elif phone and key == 0:
            item = item.resize(tuple(round(s*v) for v in squash), Image.Resampling.LANCZOS)
            paste(board, item, x, y, 0)
            draw.ellipse((x-item.width/2-10, y-item.height/2-10, x+item.width/2+10, y+item.height/2+10),
                         outline=CREAM, width=5)
            for i in range(5):
                a = 2*math.pi*i/5+.18
                cx, cy = x+math.cos(a)*s*.48, y+math.sin(a)*s*.48
                r = min(16, s*.075)
                draw.polygon([(cx+math.cos(j*math.pi/4)*r*(.28 if j%2 else 1),
                               cy+math.sin(j*math.pi/4)*r*(.28 if j%2 else 1)) for j in range(8)],
                             "#FFDA62" if i%2 == 0 else CREAM, outline="white", width=2)
        else:
            paste(board, item, x, y, 0)

    cx = left+12+button/2
    for i, symbol in enumerate(("⌂", "", "❯", "↶", "⟳", "⤢", "⇣")):
        cy = (top+6+button/2+i*(button+gap) if i < 3 else
              h-bottom-6-button/2-(6-i)*(button+gap))
        if symbol:
            icon(draw, cx, cy, button, symbol)
        else:
            r = button/2
            draw.rounded_rectangle((cx-r, cy-r, cx+r, cy+r), 20, CREAM, outline=INK, width=4)
            paste(board, face(art[int(slots[0][2]/2)], button-12), cx, cy)
    x, y = slots[0][0], h-bottom-8-button/2
    glyph(draw, x, y-8, button*.55, "⌄" if phone else "⇣")
    for i in range(int(banks/2)):
        dx = x+(i-(banks/2-1)/2)*(dot+8)
        dy = y+button*.29
        draw.ellipse((dx-dot/2, dy-dot/2, dx+dot/2, dy+dot/2), INK if not i else "#A7ABBE")
    frame = Image.new("RGB", (board.width, board.height + 60), CREAM)
    frame.paste(board.convert("RGB"))
    moment = "Unicorn / landing press" if phone else "Princess / mid-peel"
    label = f"{moment}  •  Source replay, not an iOS screenshot"
    ImageDraw.Draw(frame).text((24, board.height+17), label, fill=INK,
                              font=ImageFont.truetype("DejaVuSans-Bold.ttf", 23))
    frame.save(OUT/filename, quality=91, subsampling=0, optimize=True)
    print(filename, board.size, name, "sheet target", side/1.94)


def glyph(draw, x, y, size, symbol):
    if symbol == "⤢":
        # DejaVu lacks the diagonal resize symbol. Draw the two arrowheads.
        r, width = size*.34, round(size*.10)
        draw.line((x-r, y-r, x+r, y+r), INK, width)
        for k in (-1, 1):
            draw.line((x, y+k*r, x+k*r, y+k*r, x+k*r, y), INK, width)
        return
    font = ImageFont.truetype("DejaVuSans-Bold.ttf", round(size))
    l, t, r, b = draw.textbbox((0, 0), symbol, font=font)
    draw.text((x-(r+l)/2, y-(t+b)/2), symbol, font=font, fill=INK)


def icon(draw, x, y, size, symbol):
    r = size/2
    draw.ellipse((x-r, y-r, x+r, y+r), CREAM, outline=INK, width=4)
    glyph(draw, x, y, size*.59, symbol)


def audio(lines):
    # Three gesture sequences with quiet gaps, at the same digital gain as playback.
    rate = 44100
    track = np.zeros(rate*4)
    for i, line in enumerate(lines):
        phase, volume, data = line.split()
        pcm = np.frombuffer(base64.b64decode(data)[44:], dtype="<i2").astype(float)*float(volume)
        power = abs(np.fft.rfft(pcm))**2
        high = power[np.fft.rfftfreq(len(pcm), 1/rate) > 5000].sum()/power.sum()
        print(i//4, phase, "peak %.1f dBFS, >5kHz %.3f%%" %
              (20*math.log10(abs(pcm).max()/32768), 100*high))
        start = round(rate*(i//4*1.3 + [.06, .30, .51, .96][i%4]))
        track[start:start+len(pcm)] += pcm
    assert i == 11 and abs(track).max() < 32767
    with wave.open(str(OUT/"contacts.wav"), "wb") as file:
        file.setparams((1, 2, rate, 0, "NONE", "NONE"))
        file.writeframes(track.astype("<i2").tobytes())


if __name__ == "__main__":
    rows = swift()
    render(rows, "phone-press.jpg")
    render(rows, "ipad-peel.jpg")
    audio(rows)
