#!/usr/bin/env python3
"""Convert the staged PetVet SVGs without retracing or changing gameplay geometry."""
import argparse
import json
import math
from pathlib import Path
import re
import xml.etree.ElementTree as ET

from PIL import Image, ImageDraw

from bakery_flat import _flatten, item_rect, load_svg, union_bbox
from dressup_flat import ellipse_subs, emit_path, parse_path, subs_bbox, transform_subs

SCHEMA = "glimmie.storybook-petvet.v1"
PATIENTS = "puppy kitty bunny piglet panda fox hamster lamb bear duckling frog mouse koala penguin unicorn fawn".split()
# Eye x/y and mouth y (x is always 300). These and the shelf accents are
# deliberate pins, not defaults: reject a stale build against a changed game.
FEATURES = [(238, 270, 334), (238, 270, 330), (238, 272, 326), (236, 262, 350),
            (238, 272, 334), (238, 268, 334), (236, 266, 326), (240, 272, 326),
            (238, 268, 334), (236, 262, 320), (226, 176, 322), (240, 268, 326),
            (232, 268, 352), (244, 272, 324), (238, 274, 334), (238, 270, 334)]
TOOLS = {
    "sponge": ([70, 106], "#FDF2CC"), "shower": ([36, 96], "#DCEEFB"),
    "towel": ([70, 80], "#FCE5DA"), "tweezers": ([38, 122], "#F4EBD9"),
    "swab": ([72, 14], "#DCF2EC"), "bandage": ([70, 70], "#FCE8D2"),
    "thermometer": ([71, 120], "#F9DCD9"), "syrup": ([66, 76], "#E3E8F8"),
    "tissue": ([72, 22], "#DCEEFB"), "toothbrush": ([30, 34], "#DCF2EC"),
    "icepack": ([70, 82], "#DCEEFB"), "comb": ([70, 96], "#FCE8D2"),
    "cream": ([112, 78], "#FCE5DA"), "stethoscope": ([80, 114], "#E3E8F8"),
    "wrap": ([60, 72], "#F4EBD9"), "brush": ([50, 48], "#E3E8F8"),
    "treat": ([70, 72], "#FDF2CC"), "bow": ([70, 70], "#F9DCD9"),
    "spray": ([30, 30], "#DCF2EC"), "feather": ([110, 26], "#FCE5DA"),
}
FINDS = "firstHeal sparkleBath gentleDoctor sweetTooth tummyHero bowStylist clinicStar superVet".split()
ROOM_PROPS = "exam_table clinic_sign shelf_jars plant poster_paw scale_platform".split()
EYES = "open sparkle sad tired blink happy wince".split()
MOUTHS = "smile grin frown wavy ouch o yum wide".split()
EXTRAS = {"heart", "heart_cross", "sparkle"}
CODE = ["cheeks", *("eyes_" + e for e in EYES), *("mouth_" + m for m in MOUTHS), *sorted(EXTRAS)]
REPO = Path("App/Resources/Games/PetVet/petvet.json")


def read(path):
    return Path(path).read_text(encoding="utf-8")


def check_repo(repo):
    if (repo["order"] != PATIENTS or repo["patient"] != [600, 660] or
            repo["room"] != [1400, 834] or repo["toolOrder"] != list(TOOLS)
            or len(repo["props"]) != 29 or len(repo["anchors"]) != 17):
        raise ValueError("PetVet canvas, room, roster, props, anchors or tool order changed")
    for name, (x, y, my) in zip(PATIENTS, FEATURES):
        animal = repo["animals"][name]
        if animal["eye"] != [x, y] or animal["mouth"] != [300, my]:
            raise ValueError(f"{name}: eye/mouth differs from the wiring brief")
    for name, (tip, tint) in TOOLS.items():
        tool = repo["tools"][name]
        if tool["tip"] != tip or tool["tint"] != tint:
            raise ValueError(f"{name}: expected tip/tint {tip} {tint}, got {tool['tip']} {tool['tint']}")


def code_path(d):
    """Extend the shared parser only for authored badge and expression commands."""
    if "A" in d:
        # Every authored arc spans a horizontal chord of an unrotated
        # ellipse. Split it at <= 90 degrees before cubic approximation.
        match = re.fullmatch(r"M([\d.]+) ([\d.]+) A([\d.]+) ([\d.]+) 0 0 ([01]) ([\d.]+) \2( Z)?", d)
        if not match:
            raise ValueError(f"unexpected arc: {d}")
        x, y, rx, ry, sweep, end = map(float, match.groups()[:6])
        cx = (x + end) / 2
        a = math.asin(abs(end - x) / (2 * rx))
        # For a rightward sweep=0 the arc bows downwards (SVG y+ down).
        sign = 1 if (x < end) != bool(sweep) else -1
        cy = y - sign * ry * math.cos(a)
        start = -a if x < end else a
        delta = -start

        def point(t, k=0):
            return (cx + rx * (math.sin(t) + k * math.cos(t)),
                    cy + sign * ry * (math.cos(t) - k * math.sin(t)))

        sub = [("M", x, y)]
        k = 4 / 3 * math.tan(delta / 4)
        for t in (start, 0):
            sub.append(("C", *point(t, k), *point(t + delta, -k), *point(t + delta)))
        if match.group(7):
            sub.append(("Z",))
        return [sub]
    if "T" in d:
        # Reflected quadratic control in the wavy mouth.
        m = re.fullmatch(r"M([\d.]+) ([\d.]+) Q([\d.]+) ([\d.]+) ([\d.]+) ([\d.]+) T([\d.]+) ([\d.]+)", d)
        if not m:
            raise ValueError(f"unexpected quadratic: {d}")
        x, y, cx, cy, u, v, ex, ey = map(float, m.groups())
        d = f"M{x} {y} Q{cx} {cy} {u} {v} Q{2*u-cx} {2*v-cy} {ex} {ey}"
    d = re.sub(r"h(-?[\d.]+)", r"l\1 0", d)
    return parse_path(re.sub(r"v(-?[\d.]+)", r"l0 \1", d))


def load_authored(path):
    root = ET.parse(path).getroot()
    _, _, w, h = map(float, root.attrib["viewBox"].split())
    shapes = []

    def visit(el, scale=1, tx=0, ty=0):
        tag = el.tag.split("}")[-1]
        if "transform" in el.attrib:
            m = re.fullmatch(r"translate\(([\d.]+),([\d.]+)\) scale\(([\d.]+)\)", el.get("transform"))
            if not m:
                raise ValueError(f"unexpected transform in {path}")
            x, y, s = map(float, m.groups())
            scale, tx, ty = scale * s, tx + scale * x, ty + scale * y
        if tag in ("svg", "g"):
            for child in el:
                visit(child, scale, tx, ty)
            return
        if tag in ("circle", "ellipse"):
            subs = ellipse_subs(float(el.get("cx")), float(el.get("cy")),
                                float(el.get("rx") or el.get("r")), float(el.get("ry") or el.get("r")))
        elif tag == "path":
            subs = code_path(el.get("d"))
        else:
            raise ValueError(f"unsupported {tag} in {path}")
        shapes.append(dict(subs=transform_subs(subs, scale, tx, ty),
                           fill=el.get("fill"), stroke=el.get("stroke"),
                           strokeWidth=float(el.get("stroke-width", "0")) * scale,
                           opacity=float(el.get("fill-opacity", "1"))))

    visit(root)
    return w, h, shapes


def as_part(shape):
    # StorybookPathParser only takes M/C/Z. Collinear cubic controls keep
    # straight edges straight, including open, stroke-only expression paths.
    subs = []
    for sub in shape["subs"]:
        result = []
        for seg in sub:
            if seg[0] == "L":
                seg = ("C", *result[-1][-2:], *seg[1:], *seg[1:])
            result.append(seg)
        subs.append(result)
    part = {"d": emit_path(subs), "bbox": [round(x, 2) for x in subs_bbox(subs)]}
    for key in ("fill", "stroke"):
        if shape[key] and shape[key] != "none":
            part[key] = shape[key].upper()
    if "stroke" in part:
        part["strokeWidth"] = shape["strokeWidth"]
    if shape.get("opacity", 1) != 1:
        part["opacity"] = shape["opacity"]
    return part


def patient_rect(w, h):
    s = min(540 / w, 540 / h)
    return [300 - w*s/2, 640 - h*s, w*s, h*s]


def geometry(category, name, art, repo):
    if category == "patient":
        return patient_rect(*art)
    if category in ("tool", "prop"):
        shapes = repo["tools"][name]["shapes"] if category == "tool" else repo["props"][name]
        return union_bbox([s["d"] for s in shapes])
    if category == "find":
        return [-50, -50, 100, 100]
    if name.startswith("mouth_"):
        return [-40, -25, 80, 50]
    return [0, 0, *art]


def register_find(name, shapes):
    """Keep the staged paths in order, with two badge-only paint corrections."""
    if name == "sparkleBath":
        # Mint wash disappeared on sky wash at sticker size. Rim only the
        # outer contours (0.875 pt at 100 pt); keep all five glints open.
        bubbles = shapes[-1]
        contours = bubbles["subs"]
        if len(shapes) != 3 or bubbles["fill"] != "#DCF2EC" or len(contours) != 10:
            raise ValueError("sparkleBath: expected five staged bubbles with cut-outs")
        bubbles["fill"] = "#66A395"
        shapes.append(dict(subs=contours[::2], fill=None, stroke="#2E4057", strokeWidth=3.5))
    elif name == "superVet":
        # The grouped trace paints its cross *under* the heart. Reuse
        # that exact contour last, in paper cream against terracotta shade.
        if (len(shapes) != 7 or shapes[3]["fill"] != "#F4EBD9" or shapes[4]["fill"] != "#E2857E"
                or not all(60 < v < 70 for v in subs_bbox(shapes[3]["subs"])[2:])):
            raise ValueError("superVet: expected the staged cross behind the heart")
        shapes[4]["fill"] = "#C2655E"
        shapes.append(dict(shapes[3], fill="#FDF8EE"))


def make_item(folder, entry, repo):
    from petvet_flat_faces import face_anchors
    from petvet_tool_fit import fit_tool

    path = folder / entry["svg"]
    name = entry["id"]
    category = {"patients": "patient", "tools": "tool", "props": "prop",
                "finds": "find", "code": "code"}[path.parent.name]
    if name in ROOM_PROPS:
        category = "roomProp"
    loader = load_authored if category in ("find", "code") else load_svg
    w, h, shapes = loader(path)
    if category == "find":
        register_find(name, shapes)
    item = dict(category=category, art=[w, h], artRect=[0, 0, w, h],
                coverage=category != "roomProp" and name not in EXTRAS,
                repo=geometry(category, name, [w, h], repo),
                fit="contain" if category == "find" else "fill",
                anchor=[0.5, 1 if category == "patient" else 0.5])
    if category == "patient":
        animal = repo["animals"][name]
        item.update(eye=animal["eye"], mouth=animal["mouth"])
        item["face"] = face_anchors(name, w, h, shapes, folder / entry["png"],
                                    animal["eye"], animal["mouth"])
    if category == "tool":
        item["tip"], item["tint"] = TOOLS[name]
        # Staging presents the tines at upper right and the toothbrush
        # bristles/spray nozzle at right. Register the whole trace to the
        # original active end before fitting. No gameplay tip is moved.
        if name in ("tweezers", "toothbrush", "spray"):
            for shape in shapes:
                if name == "tweezers":
                    shape["subs"] = transform_subs(shape["subs"], -1, w, h)
                else:
                    shape["subs"] = transform_subs(shape["subs"], 1, 0, 0, mirror_cx=w/2)
        fit_tool(name, shapes)
    item["parts"] = [as_part(s) for s in shapes]
    if category in ("tool", "prop"):
        item["artRect"] = union_bbox([p["d"] for p in item["parts"]])
    return f"{category}:{name}", item


def fill_compound(draw, polygons, color):
    """Nonzero winding, like Swift's default fill. Drawing each contour
    separately would obliterate all cut-outs (the sign ring, brush, etc.).
    """
    rows = {}
    for poly in polygons:
        for (x, y), (ex, ey) in zip(poly, poly[1:] + poly[:1]):
            for row in range(math.ceil(min(y, ey)-.5), math.ceil(max(y, ey)-.5)):
                cross = x+(row+.5-y)*(ex-x)/(ey-y)
                rows.setdefault(row, []).append((cross, 1 if y < ey else -1))
    for row, crossings in rows.items():
        winding = 0
        for x, delta in sorted(crossings):
            if not winding:
                start = math.ceil(x-.5)
            winding += delta
            if not winding and start < math.ceil(x-.5):
                draw.line((start, row, math.ceil(x-.5)-1, row), fill=color)


def draw_item(draw, item, rect, ink_hex=None):
    """Native path composition in the same destination rect as Swift."""
    dx, dy, dw, dh = item_rect(item, rect)
    x, y, w, h = item["artRect"]
    sx, sy = dw / w, dh / h
    for p in item["parts"]:
        polys = _flatten(parse_path(p["d"]), sx, sy, dx - x*sx, dy - y*sy)
        alpha = round(255 * p.get("opacity", 1))

        def paint(color):
            if ink_hex and color == "#2E4057":
                color = ink_hex
            return (*bytes.fromhex(color[1:]), alpha)

        if p.get("fill"):
            if len(polys) == 1:
                draw.polygon(polys[0], fill=paint(p["fill"]))
            else:
                fill_compound(draw, polys, paint(p["fill"]))
        if p.get("stroke"):
            width = max(1, round(p["strokeWidth"] * (sx + sy) / 2))
            for poly in polys:
                color = paint(p["stroke"])
                draw.line(poly, fill=color, width=width, joint="curve")
                if poly[0] != poly[-1]:
                    for cx, cy in (poly[0], poly[-1]):
                        r = width / 2
                        draw.ellipse((cx-r, cy-r, cx+r, cy+r), fill=color)


def plate_metadata(composition):
    plates = {}
    for name, room in composition.items():
        shapes = []
        for source in room["shapes"]:
            if source.get("id") == "seat":
                continue  # always live; cannot align with a scrolling row
            x, y, right, bottom = source["rect"]
            shape = {k: v for k, v in source.items() if k in ("kind", "id", "fill", "alpha")}
            shapes.append(dict(shape, rect=[x, y, right-x, bottom-y]))
        plates[name] = dict(file=f"petvet-{name}.png", design=room["design"], shapes=shapes)
    return plates


def compose_plates(folder, out, composition):
    """Recover the static plate strictly from staged pixels.

    The kit's unadorned base is NOT staged. Both room renders use the same
    exact mint interior. Behind the lobby sign and scrolling chairs reuse
    exposed regions of the exam plate; where both rooms have furniture use
    adjacent repeating wall/trim/wood runs from the lobby. All coordinates
    here are 2x pixels, tied to these staged room layouts.
    """
    out.mkdir(parents=True, exist_ok=True)
    exam_path = folder / composition["exam"]["plate"]
    with Image.open(exam_path) as exam, Image.open(folder / composition["lobby"]["plate"]) as src:
        if src.size != (2800, 1668) or exam.size != src.size:
            raise ValueError("room plates must be 2x 1400x834")
        lobby = src.copy()

        def patch(base, box, dx=0, dy=0):
            l, t, r, b = box
            lobby.paste(base.crop((l+dx, t+dy, r+dx, b+dy)), (l, t))

        # Sign is a live, pulsing badge in the top bar.
        patch(exam, (1200, 120, 1600, 520))
        patch(exam, (1880, 1140, 2364, 1383))
        patch(exam, (616, 1140, 925, 1383))
        patch(src, (440, 1140, 616, 1317), dy=-224)
        patch(src, (440, 1317, 616, 1383), dx=-320)
        patch(src, (1158, 1140, 1400, 1317), dx=240, dy=-224)
        patch(src, (1400, 1140, 1640, 1317), dy=-224)
        for x in (1158, 1318, 1478):
            patch(src, (x, 1317, x+160, 1383), dx=998-x)

        # Keep the sunbeam across the center of the floor; re-compose the
        # solid staged rug after restoring the exposed floor around its rim.
        for x, source_x in [(440, 0), (1160, 930), (1880, 0)]:
            for offset in (0, 160, 320):
                patch(src, (x+offset, 1383, x+offset+160, 1552), dx=source_x-x-offset)
        patch(exam, (615, 1383, 925, 1420))
        patch(exam, (1880, 1383, 2360, 1420))
        rug = composition["lobby"]["shapes"][0]
        ImageDraw.Draw(lobby).ellipse(tuple(v*2 for v in rug["rect"]), fill=rug["fill"])
        lobby.save(out / "petvet-lobby.png")

        # The old cabinet intersects the patient's body because the room
        # crops independently of the stage. Recover its wall/trim from the
        # seatless lobby. Fill the small strip below the original cabinet
        # from the wood/mat immediately underneath, then restore the *exam*
        # rug from the staged ellipse. No raster furniture is left here.
        empty = exam.copy()
        empty.paste(lobby.crop((1030, 1170, 1770, 1398)), (1030, 1170))
        empty.paste(exam.crop((1080, 1564, 1720, 1578)), (1080, 1548))
        rug = composition["exam"]["shapes"][0]
        ImageDraw.Draw(empty).ellipse(tuple(v*2 for v in rug["rect"]), fill=rug["fill"])
        empty.save(out / "petvet-exam.png")


def check_color(color):
    if (not re.fullmatch(r"#[0-9A-Fa-f]{6}", color) or max(bytes.fromhex(color[1:])) < 50
            or color.upper() in {"#FF8FB8", "#FF9EC0", "#C9B6FF"}):
        raise ValueError(f"invalid PetVet color: {color}")


def validate(manifest, plate_dir, repo):
    check_repo(repo)
    if manifest["schema"] != SCHEMA or manifest["id"] != "petvet":
        raise ValueError("invalid PetVet manifest schema or id")
    for key in ("order", "toolOrder", "patient", "room", "anchors"):
        if manifest[key] != repo[key]:
            raise ValueError(f"repo mismatch: {key}")
    categories = dict(patient=PATIENTS, tool=TOOLS, prop=repo["props"],
                      find=FINDS, code=CODE, roomProp=ROOM_PROPS)
    expected = {f"{category}:{name}" for category, names in categories.items() for name in names}
    items = manifest["items"]
    if set(items) != expected:
        raise ValueError(f"coverage mismatch: {sorted(expected.symmetric_difference(items))}")
    for key, item in items.items():
        category, name = key.split(":")
        if (item["category"] != category or not item["parts"]
                or item["coverage"] != (category != "roomProp" and name not in EXTRAS)
                or item["fit"] != ("contain" if category == "find" else "fill")
                or item["anchor"] != [0.5, 1 if category == "patient" else 0.5]
                or len(item["art"]) != 2 or min(item["art"]) <= 0
                or len(item["artRect"]) != 4 or min(item["artRect"][2:]) <= 0
                or item["repo"] != geometry(category, name, item["art"], repo)):
            raise ValueError(f"{key}: invalid metadata/geometry")
        if category == "tool" and (item["tip"], item["tint"]) != TOOLS[name]:
            raise ValueError(f"{key}: tip/tint changed")
        if key == "roomProp:exam_table" and (
                item["art"] != [275, 159] or item["artRect"] != [0, 0, 275, 159]
                or not any(p["bbox"] == [13.7, 12.9, 248, 31.1] for p in item["parts"])):
            raise ValueError("exam_table: tabletop no longer matches stage registration")
        if category == "patient":
            animal, face = repo["animals"][name], item["face"]
            if (item["eye"] != animal["eye"] or item["mouth"] != animal["mouth"]
                    or face["ink"] != ("#FDF8EE" if name == "panda" else "#2E4057")):
                raise ValueError(f"{key}: face pin mismatch")
            if name == "puppy" and (len(item["parts"]) <= 3 or face["rightCover"] != "#C9A47A"
                                    or any(item["parts"][i].get("fill") != face["rightCover"] for i in (1, 3))):
                raise ValueError("puppy: eye-mask patch paths changed")
            if face.get("underlayCover") != ([221, 393, 90, 34] if name == "fox" else None):
                raise ValueError(f"{key}: stale underlay")
            left, right = face["eyes"]
            for x, y, w, h in (left, right, face["mouth"]):
                if not (0 <= x < x+w <= 600 and 0 <= y < y+h <= 660):
                    raise ValueError(f"{key}: invalid face box")
            if left[0] >= right[0] or max(left[1], right[1]) >= face["mouth"][1]:
                raise ValueError(f"{key}: invalid feature order")
            for field in ("cover", "rightCover", "ink", "mouthCover"):
                check_color(face[field])
        for part in item["parts"]:
            if (not re.fullmatch(r"M[MCZ0-9.,\-]+", part["d"]) or not parse_path(part["d"])
                    or not (part.get("stroke") or part.get("fill"))
                    or (part.get("stroke") and part.get("strokeWidth", 0) <= 0)
                    or len(part["bbox"]) != 4 or not 0 <= part.get("opacity", 1) <= 1):
                raise ValueError(f"{key}: invalid part")
            for field in ("fill", "stroke"):
                if part.get(field):
                    check_color(part[field])
    plates = manifest["plates"]
    if set(plates) != {"exam", "lobby"}:
        raise ValueError("missing room")
    for name, plate in plates.items():
        ids = (["poster_paw", "shelf_jars", "clinic_sign", "plant", "scale_platform", "exam_table"]
               if name == "exam" else ["clinic_sign", "poster_paw", "plant", "shelf_jars"])
        shapes = plate["shapes"]
        if (plate["file"] != f"petvet-{name}.png" or plate["design"] != repo["room"]
                or shapes[0]["kind"] != "ellipse" or shapes[0]["fill"] != "#DCF2EC"
                or shapes[0]["alpha"] != 160 or [s["id"] for s in shapes[1:]] != ids
                or any(s["kind"] != "kitProp" for s in shapes[1:])
                or (name == "exam" and shapes[-1]["rect"] != [320, 570, 760, 230])):
            raise ValueError(f"{name}: invalid room composition")
        for shape in shapes:
            x, y, w, h = shape["rect"]
            if not (0 <= x < x+w <= 1400 and 0 <= y < y+h <= 834):
                raise ValueError(f"{name}: invalid room shape")
        with Image.open(plate_dir / plate["file"]) as image:
            if image.format != "PNG" or image.size != (2800, 1668):
                raise ValueError(f"{name}: invalid plate")
            image.verify()
    print(f"validated {len(items)} items, {sum(len(v['parts']) for v in items.values())} parts, 2 plates")


def build(folder, repo, out_manifest, out):
    check_repo(repo)
    staging = json.loads(read(folder / "manifest.json"))
    composition = json.loads(read(folder / "rooms/rooms-composition.json"))
    pins = staging["repo"]
    if (pins["patient_canvas"] != repo["patient"] or pins["room_design"] != repo["room"]
            or pins["anchors"] != repo["anchors"] or pins["eyes"] != EYES or pins["mouths"] != MOUTHS
            or staging["rooms"] != composition or len(staging["assets"]) != 98):
        raise ValueError("staging and game metadata disagree")
    items = dict(make_item(folder, entry, repo) for entry in staging["assets"])
    manifest = {k: repo[k] for k in ("patient", "room", "anchors", "order", "toolOrder")}
    manifest.update(schema=SCHEMA, id="petvet", plates=plate_metadata(composition), items=items)
    compose_plates(folder, out, composition)
    validate(manifest, out, repo)
    out_manifest.parent.mkdir(parents=True, exist_ok=True)
    out_manifest.write_text(json.dumps(manifest, separators=(",", ":"), allow_nan=False) + "\n",
                            encoding="utf-8", newline="\n")
    print(f"wrote {out_manifest} and plates in {out}")


def draw_face_fx(draw, manifest, name, rect, opacity=.86, bubble_scale=.52):
    """Exam proof: side snowflakes, plus rimmed bubbles at the live mouth offset."""
    items = manifest["items"]
    patient = items["patient:" + name]
    px, py, w, h = rect

    def outlined(prop, box, rim, alpha):
        item = items["prop:" + prop]
        x, y, width, height = box
        sx, sy = width/item["artRect"][2], height/item["artRect"][3]
        parts = [dict(p, stroke="#4E8EC0", strokeWidth=2*rim/(sx+sy),
                      opacity=p.get("opacity", 1)*alpha) for p in item["parts"]]
        draw_item(draw, dict(item, parts=parts),
                  [px+x*w/600, py+y*h/660, width*w/600, height*h/660])

    for cx in (119, 481):
        outlined("chill", [cx-27, patient["eye"][1]-45, 54, 54], 2, opacity)
    mx, my = patient["mouth"]
    x, y, width, height = items["prop:bubbles"]["repo"]
    outlined("bubbles", [mx+30+x*bubble_scale, my+12+y*bubble_scale,
                         width*bubble_scale, height*bubble_scale], 3.5*bubble_scale, .9)


def place(draw, item, cx, cy, scale):
    x, y, w, h = item["repo"]
    draw_item(draw, item, [cx+scale*x, cy+scale*y, w*scale, h*scale])


def sheet(manifest, out, plate_dir):
    from petvet_flat_faces import draw_patient, sheet_faces

    out.mkdir(parents=True, exist_ok=True)
    items = manifest["items"]
    sheet_faces(manifest, out)
    for category, columns in (("tool", 5), ("prop", 5), ("find", 4)):
        names = [k.split(":")[1] for k in items if k.startswith(category+":")]
        cell = 208
        canvas = Image.new("RGB", (columns*cell, math.ceil(len(names)/columns)*cell), "#FDF8EE")
        draw = ImageDraw.Draw(canvas, "RGBA")
        for i, name in enumerate(names):
            x, y = (i % columns)*cell, (i // columns)*cell
            if i % 2 and name not in ('chill', 'bubbles'):
                draw.rectangle((x, y, x+cell-1, y+cell-1), fill="#DCF2EC")
            item = items[f"{category}:{name}"]
            cx, cy = x+cell/2, y+94
            if category == "tool":
                scale = 176 / 140
                place(draw, item, cx-88, cy-88, scale)
                tx, ty = item["tip"]
                px, py = cx-88+tx*scale, cy-88+ty*scale
                draw.ellipse((px-4, py-4, px+4, py+4), outline="#2E4057", width=1)
            else:
                l, t, w, h = item["repo"]
                scale = 160 / max(w, h)
                place(draw, item, cx-(l+w/2)*scale, cy-(t+h/2)*scale, scale)
            draw.text((x+8, y+184), name, fill="#2E4057")
        canvas.save(out / f"{category}s.png")

    # Live furniture uses the fitted GameStageMap, while the empty room
    # uses VetDraw.room's center-crop. Prove two opposite aspect ratios and
    # both extremes of traced paw position as well as the standard puppy.
    from PIL import ImageOps
    with Image.open(plate_dir / manifest["plates"]["exam"]["file"]) as source:
        for suffix, animal, width, height in [("", "puppy", 1024, 834),
                                              ("-narrow", "kitty", 940, 1024),
                                              ("-wide", "fawn", 1600, 834)]:
            im = ImageOps.fit(source, (width, height), Image.Resampling.LANCZOS)
            draw = ImageDraw.Draw(im, "RGBA")
            s = min(width/1024, height/834)
            ox, oy = (width-1024*s)/2, (height-834*s)/2
            draw_item(draw, items["roomProp:exam_table"], [ox+206*s, oy+708*s, 612*s, 250*s])
            k = .86*s
            px, py = width/2-300*k, oy+(834-50)*s-660*k
            draw.ellipse((px+110*k, py+600*k, px+490*k, py+630*k), fill=(46, 64, 87, 31))
            rect = [px, py, 600*k, 660*k]
            draw_patient(draw, manifest, animal, rect, "poorly", exam=True)
            for prop, x, y, size in [("mud", 200, 455, .85), ("bandage", 378, 505, .68)]:
                place(draw, items["prop:"+prop], px+x*k, py+y*k, size*k)
            draw_face_fx(draw, manifest, animal, rect)
            im.save(out / f"placement-exam{suffix}.png")

    with Image.open(plate_dir / manifest["plates"]["lobby"]["file"]) as source:
        im = source.crop((376, 0, 2424, 1668)).resize((1024, 834), Image.Resampling.LANCZOS)
    draw = ImageDraw.Draw(im, "RGBA")
    draw.ellipse((476, 14, 548, 86), fill="#FDF8EE", outline="#E6D7BC", width=3)
    draw_item(draw, items["code:heart_cross"], [482, 20, 60, 60])
    for i, animal in enumerate(manifest["order"][:4]):
        cx, bottom = 40+125+i*(250+18), 834-58
        place(draw, items["prop:seat"], cx, bottom-140, 280/320)
        draw_patient(draw, manifest, animal, [cx-120, bottom-110-264, 240, 264],
                     ("sad", "poorly", "giggle", "sad")[i])
    im.save(out / "placement-lobby.png")
    print(f"wrote patient, tool, prop, find and placement sheets to {out}")


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    commands = cli.add_subparsers(dest="command", required=True)
    build_cmd = commands.add_parser("build")
    build_cmd.add_argument("--petvet", type=Path, required=True)
    build_cmd.add_argument("--out-manifest", type=Path, required=True)
    build_cmd.add_argument("--out-plate-dir", type=Path, required=True)
    check_cmd = commands.add_parser("validate")
    sheet_cmd = commands.add_parser("sheet")
    for cmd in (check_cmd, sheet_cmd):
        cmd.add_argument("manifest", type=Path)
        cmd.add_argument("--plate-dir", type=Path, required=True)
    for cmd in (build_cmd, check_cmd, sheet_cmd):
        cmd.add_argument("--repo-petvet-json", type=Path, default=REPO)
    sheet_cmd.add_argument("--out-dir", type=Path, required=True)
    args = cli.parse_args()
    repo = json.loads(read(args.repo_petvet_json))
    if args.command == "build":
        build(args.petvet, repo, args.out_manifest, args.out_plate_dir)
    else:
        manifest = json.loads(read(args.manifest))
        validate(manifest, args.plate_dir, repo)
        if args.command == "sheet":
            sheet(manifest, args.out_dir, args.plate_dir)


if __name__ == "__main__":
    main()
