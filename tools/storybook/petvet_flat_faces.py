"""PetVet face registration and proof sheets. Coordinates are in patient units."""
from pathlib import Path

from bakery_flat import sample_cover
from dressup_flat import hex_rgb, lum, subs_bbox, transform_subs

# Per-trace calibration: source pixel box of the smile (often joined to the nose
# in ONE closed contour), source (shape, subpath) addresses belonging to that
# muzzle, cover expansion, and y nudge to keep the nose above the live mouth.
# Keep the whole-animal scale, feet, all path commands and paint order. Only
# register the isolated features, not the head silhouette. In the long-eared
# traces a literal overlay would otherwise put the new mouth ABOVE the nose.
_MUZZLES = {
    "puppy": ((109, 105, 29, 8), [(9, 0), (14, 0)], 1.39, -5),
    "kitty": ((89, 110, 31, 8), [(1, 0), (7, 0)], 1.38, -5),
    "bunny": ((90, 156, 29, 7), [(8, 0), (13, 0)], 1.55, -5),
    "piglet": ((110, 136, 38, 11), [(7, 2)], 1.38, 10),
    "panda": ((94, 108, 32, 8), [(5, 0)], 1.38, -5),
    "fox": ((95, 117, 29, 8), [(7, 0)], 1.37, -5),
    "hamster": ((98, 98, 30, 8), [(6, 0), (12, 0)], 1.4, -5),
    "lamb": ((121, 155, 34, 12), [(1, 2), (4, 0), (12, 0)], 1.4, -3),
    "bear": ((94, 110, 30, 7), [(1, 0), (5, 0), (9, 0)], 1.45, -5),
    "duckling": ((78, 116, 45, 4), [(2, 0), (5, 0)], 1.77, 0),
    "frog": ((64, 107, 131, 28), [(3, 0)], 1.48, 0),
    "mouse": ((137, 150, 32, 8), [(2, 0), (6, 0), (13, 0)], 1.52, -7),
    "koala": ((147, 149, 32, 9), [(2, 0), (11, 0)], 1.58, -2),
    "penguin": ((84, 117, 42, 13), [(2, 0), (5, 0), (6, 0)], 1.62, 0),
    "unicorn": ((252, 448, 30, 16), [(1, 0), (15, 0), (15, 1), (17, 0)], 1.4, 4),
    "fawn": ((217, 454, 57, 15), [(1, 0), (2, 0), (9, 0)], 1.55, -9),
}


def _eye_pair(name, w, h, shapes):
    # Some catchlights are separate overprints. On the panda, look for the
    # small cream pupils instead of confusing the navy patches with the ears.
    candidates = []
    for i, shape in enumerate(shapes):
        fill = shape["fill"]
        # Some navy eyes quantized to sage. Do not let warm inner ears
        # (notably hamster's) stand in for a genuinely missing eye.
        if not fill or not (fill == "#F4EBD9" if name == "panda" else
                            lum(fill) < .32 or fill == "#729674"):
            continue
        for j, sub in enumerate(shape["subs"]):
            x, y, a, b = subs_bbox([sub])
            if (.045*w < a < .15*w and .70*a < b < 1.55*a and
                    .09*h < y < .56*h and .14*w < x < .84*w):
                candidates.append((x + a/2, y + b/2, a, b, i, j))
    pairs = []
    for l in candidates:
        for r in candidates:
            if (l[0] < w/2 < r[0] and .20*w < r[0]-l[0] < .58*w
                    and abs(l[1]-r[1]) < h*.035 and abs(l[0]+r[0]-w) < w*.16
                    and abs(l[2]-r[2]) < .025*w and abs(l[3]-r[3]) < .025*h
                    and min(l[3], r[3]) > .8*max(l[3], r[3])):
                pairs.append((abs(l[1]-r[1]) + abs(l[3]-r[3]), l, r))
    if not pairs:
        raise ValueError(f"{name}: no symmetric baked eye pair: {candidates}")
    return min(pairs)[1:]


def face_anchors(name, w, h, shapes, png_path, eye, mouth):
    """Register *isolated* facial subpaths in place before native parts emit."""
    scale = min(540/w, 540/h)
    ox, oy = 300-w*scale/2, 640-h*scale

    def translate(address, dx, dy):
        i, j = address
        subs = shapes[i]["subs"]
        subs[j] = transform_subs([subs[j]], 1, dx, dy)[0]

    def sample(cx, cy, width, height):
        # The PNG predates palette-locked tracing. Sample its ring but snap to
        # the actual traced fill to avoid a visibly different disk at runtime.
        rgb = hex_rgb(sample_cover(png_path, cx, cy, width/2, height/2))
        return min((s["fill"] for s in shapes if s["fill"]),
                   key=lambda f: sum((a-b)**2 for a, b in zip(rgb, hex_rgb(f))))

    eyes, covers = [], []
    for side, (cx, cy, width, height, i, j) in enumerate(_eye_pair(name, w, h, shapes)):
        tx = 600-eye[0] if side else eye[0]
        ty = eye[1]
        dx, dy = (tx-ox)/scale-cx, (ty-oy)/scale-cy
        cover = sample(cx, cy, width, height)
        if name == "panda":
            cover = shapes[1]["fill"]
            translate((1, 2+side), dx, dy)
        elif name == "frog":
            cover = shapes[0]["fill"]
        elif name in ("koala", "mouse", "unicorn"):
            cover = shapes[0]["fill"]  # powder blue/oat in PNG, different trace
        covers.append(cover)
        # Move catchlight paths along with the baked eye. A single local
        # cover later erases both even in the blink and shifted-look poses.
        for si, s in enumerate(shapes):
            for sj, sub in enumerate(s["subs"]):
                x, y, a, b = subs_bbox([sub])
                if ((si, sj) == (i, j) or (a <= width*1.3 and b <= height*1.3
                        and abs(x+a/2-cx) < width*.6 and abs(y+b/2-cy) < height*.6)):
                    translate((si, sj), dx, dy)
        eyes.append([round(z, 2) for z in (tx-width*scale/2, ty-height*scale/2,
                                           width*scale, height*scale)])

    (x, y, a, b), group, expansion, nudge = _MUZZLES[name]
    cx, cy = x+a/2, y+b/2
    mx, my = mouth[0], mouth[1]+nudge
    if not any(abs(sx+sw/2-cx) <= a/3 and sy <= cy <= sy+sh and .8*a <= sw <= 1.5*a
               for i, j in group for sx, sy, sw, sh in [subs_bbox([shapes[i]["subs"][j]])]):
        raise ValueError(f"{name}: could not locate baked mouth at {x}, {y}")
    # On these traces the old smile is a separate, fully occluded layer.
    # Register it inside a small mask: covering the frog's original full-width
    # grin instead would wipe out both live cheeks and on-fur effects.
    isolated = {"frog": .28, "piglet": .48, "duckling": .44, "penguin": .48}
    if name == "piglet":
        # Keep the snout and both nostril paths together, above the open mouth.
        for address in ((2, 0), (9, 0), (9, 1)):
            translate(address, 0, -20/scale)
    for address in group:
        if name in isolated and address == group[-1]:
            i, j = address
            k = isolated[name]
            shapes[i]["subs"][j] = transform_subs(
                [shapes[i]["subs"][j]], k, cx*(1-k), cy*(1-k))[0]
        translate(address, (mx-ox)/scale-cx, (my-oy)/scale-cy)
    mouth_cover = sample(cx, cy, a, b)
    # Ring crosses the lip or mixed substrate; these are the traced fills
    # immediately beneath the isolated smile, not new colors.
    substrate = {"duckling": 2, "penguin": 2, "fox": 0, "koala": 0, "frog": 0,
                 "unicorn": 1, "piglet": 0, "hamster": 0, "puppy": 0, "bunny": 0}
    if name in substrate:
        mouth_cover = shapes[substrate[name]]["fill"]
    pad = scale*expansion*isolated.get(name, 1)
    mw, mh = a*pad, b*pad
    face = {"eyes": eyes, "cover": covers[0], "rightCover": covers[1],
            "ink": "#FDF8EE" if name == "panda" else "#2E4057",
            "mouth": [round(z, 2) for z in (mx-mw/2, my-mh/2, mw, mh)],
            "mouthCover": mouth_cover}
    if name == "fox":
        # Negative space in the cream ruff also outlines the old smile.
        face["underlayCover"] = [221, 393, 90, 34]
    return face


PRESETS = {
    "calm": ("open", "smile"), "sad": ("sad", "frown"),
    "poorly": ("tired", "wavy"), "ouch": ("wince", "ouch"),
    "giggle": ("happy", "grin"), "yum": ("happy", "yum"),
    "wow": ("sparkle", "grin"), "oh": ("open", "o"),
    "brushing": ("open", "wide"), "sneeze": ("wince", "o"),
    "blinkSmile": ("blink", "smile"),
}


def draw_patient(draw, manifest, name, rect, preset="calm", look=(0, 0), exam=False):
    """Proof renderer: same 600x660 coordinate system and paint order as Swift."""
    from petvet_flat import draw_item
    items = manifest["items"]
    patient = items["patient:" + name]
    face = patient["face"]
    eye, mouth = PRESETS[preset]
    x, y, w, h = rect

    def mapped(r):
        return [x+r[0]*w/600, y+r[1]*h/660, r[2]*w/600, r[3]*h/660]

    def mask(r, color, patch=False):
        left, top, width, height = mapped(r)
        box = (left, top, left+width, top+height)
        draw.ellipse(box, fill=face["cover"] if patch else color)
        if patch:
            # Both ellipses cross the puppy's two-tone coat. Restore the
            # original patch paths *only* inside the wipes, just as in Swift.
            from PIL import Image, ImageChops, ImageDraw
            from bakery_flat import _flatten
            from dressup_flat import parse_path
            l, t, r, b = map(int, box)
            clip = Image.new("L", (r-l+1, b-t+1))
            ImageDraw.Draw(clip).ellipse((0, 0, r-l, b-t), fill=255)
            coat = Image.new("L", clip.size)
            ink = ImageDraw.Draw(coat)
            px, py, pw, ph = mapped(patient["repo"])
            sx, sy = pw/patient["art"][0], ph/patient["art"][1]
            for i in (1, 3):
                path = parse_path(patient["parts"][i]["d"])
                for poly in _flatten(path, sx, sy, px-l, py-t):
                    ink.polygon(poly, fill=255)
            draw.bitmap((l, t), ImageChops.multiply(coat, clip), fill=face["rightCover"])

    draw_item(draw, patient, mapped(patient["repo"]))
    cheeks = items["code:cheeks"]
    c = 208/190 * (.65 if exam else 1)
    for part, anchor, cx in zip(cheeks["parts"], (196, 404), (55, 245)):
        alpha = part.get("opacity", 1) * (.65 if exam else 1)
        draw_item(draw, dict(cheeks, parts=[dict(part, opacity=alpha)]),
                  mapped([anchor-cx*c, 322-40*c, 300*c, 80*c]))
    ex, ey = patient["eye"]
    s = (600-2*ex)/124
    for box, cx, color in zip(face["eyes"], (ex, 600-ex),
                              (face["cover"], face["rightCover"])):
        l, t = min(box[0], cx-19*s), min(box[1], ey-24*s)
        r, b = max(box[0]+box[2], cx+19*s), max(box[1]+box[3], ey+24*s)
        mask([l-.13*(r-l), t-.13*(b-t), 1.26*(r-l), 1.26*(b-t)], color,
             patch=name == "puppy" and cx > 300)
    mask(face["mouth"], face["mouthCover"], patch=name == "puppy")
    if "underlayCover" in face:
        mask(face["underlayCover"], "#F4EBD9")
    lx, ly = look if eye in ("open", "sad", "sparkle") else (0, 0)

    def pair(state, dx=0, dy=0, brows=False):
        item = items["code:eyes_" + state]
        parts = item["parts"]
        if brows:
            parts = [p for p in parts if p.get("stroke")]
        if face["ink"] == "#FDF8EE":
            swap = {"#FDF8EE": "#2E4057", "#2E4057": "#FDF8EE"}
            parts = [{k: swap.get(v, v) if k in ("fill", "stroke") else v
                      for k, v in part.items()} for part in parts]
        draw_item(draw, dict(item, parts=parts),
                  mapped([300+dx-124*s, ey+dy-62*s, 248*s, 120*s]))

    pair(eye, lx, ly)
    if preset == "poorly":
        pair("sad", brows=True)
    item = items["code:mouth_" + mouth]
    mx, my = patient["mouth"]
    left, top, width, height = item["repo"]
    draw_item(draw, item, mapped([mx+left, my+top, width, height]))


def sheet_faces(manifest, out_dir):
    """All 176 patient/preset combinations plus the two tracking extrema."""
    from PIL import Image, ImageDraw
    names = [k.split(":", 1)[1] for k in manifest["items"] if k.startswith("patient:")]
    columns = [(p, (0, 0), p) for p in PRESETS]
    columns += [("calm", (-6, -5), "look L"), ("wow", (6, 5), "look R")]
    cell, row, margin = 210, 228, 84
    for start in range(0, len(names), 4):
        page = names[start:start+4]
        im = Image.new("RGB", ((margin+len(columns)*cell)*2, (row*len(page)+30)*2), "#FDF8EE")
        draw = ImageDraw.Draw(im, "RGBA")
        for j, (preset, look, label) in enumerate(columns):
            x = (margin+j*cell)*2
            for i, name in enumerate(page):
                y = 60+i*row*2
                if i % 2:
                    draw.rectangle([x, y, x+cell*2, y+row*2], fill="#DCF2EC")
                draw_patient(draw, manifest, name, [x+10, y, 400, 440], preset, look)
        im = im.resize((im.width//2, im.height//2), Image.Resampling.LANCZOS)
        draw = ImageDraw.Draw(im)
        for i, name in enumerate(page):
            draw.text((10, 30+i*row+row//2), name, fill="#2E4057")
        for j, (_, _, label) in enumerate(columns):
            draw.text((margin+j*cell+cell//2-18, 9), label, fill="#2E4057")
        im.save(Path(out_dir) / f"petvet-faces-{1+start//4}.png")
