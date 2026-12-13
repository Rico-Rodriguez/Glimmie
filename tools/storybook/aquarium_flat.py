#!/usr/bin/env python3
"""Build, audit and render the staged Aquarium vectors. Run from the repo root."""
import argparse
import io
import json
import math
from pathlib import Path
import re
import shutil
import xml.etree.ElementTree as ET

from PIL import Image, ImageDraw
from bakery_flat import load_svg, _flatten
from dressup_flat import parse_path, emit_path

SOURCE = Path("tools/storybook/staging/aquarium")
BUNDLE = Path("App/Resources/Games/Storybook")
MANIFEST = BUNDLE / "storybook-aquarium.json"
SCHEMA = "glimmie.storybook-aquarium.v1"
FISH = "goldfish clownfish angelfish tetra puffer betta guppy seahorse axolotl seaBunny narwhal".split()
RARE = ("galaxyGoldfish blueClownfish goldenAngelfish pinkTetra mintPuffer opalBetta "
        "goldenGuppy tealSeahorse starlightAxolotl lavenderSeaBunny pastelNarwhal").split()
DECOR = ("castle chest diver bubbler ship rock seaweed coral anemone grass shell starfish "
         "crystal rainbowCoral unicorn koiBridge").split()
VISITORS = "crab octopus jellyfish turtle babyFish".split()
TOOLS = "food wiper hoop net egg fish decor".split()
HIDDEN = "hermitCrab glowSeahorse starfish sunkenPearl".split()
EGGS = "pinkSpeckle mintSwirl lilacStar".split()
CODE = ("eye_open eye_closed eye_happy mouth_o mouth_smile cheeks bubble sparkle heart flake "
        "pearlPellet mossPatch").split() + ["egg_" + e for e in EGGS]
DOCK = "food wiper hoop sub net drawer".split()
GROUPS = dict(fish=FISH, rare=RARE, decor=DECOR, visitors=VISITORS, tools=TOOLS, hidden=HIDDEN, code=CODE)
COVERAGE = dict(GROUPS, eggs=EGGS, finds=RARE + VISITORS + ["pearl"], dock=DOCK)
PLATES = {"room-console": [2048, 1668], "reef-tank": [1864, 1148], "reef-tank-night": [1864, 1148]}
FILES = {k: f"aquarium-{k}.png" for k in PLATES}
GEOMETRY = dict(stage=[1024, 834], tank=[46, 122, 932, 574], hood=[96], water=[158],
                bottom=[696], drawer=[656], dock=[314, 406, 498, 590, 682, 774, 740],
                tile=[300, 156, 140, 1.88], growth=[.55, .78, 1],
                reach=[54, 54, 54, 84, 64], sticker=[1.5, 1.15, 1.2, .78, 1.15])
# These are simulation envelopes, not PNG bounds. Fins extend beyond the
# body in the staging inventory for three species. Never change hit boxes.
SIZES = {
    "fish": [[116,46],[80,32],[78,58],[41,12],[66,42],[100,22],[62,13],[30,74],[96,30],[54,26],[94,34]],
    "decor": [[150,170],[96,70],[70,128],[64,38],[230,150],[150,96],[90,250],[110,110],
              [96,76],[110,120],[54,44],[60,36],[84,76],[116,104],[110,140],[168,84]],
    "visitors": [[80,56],[76,84],[64,96],[108,64],[56,36]],
    "hidden": [[64,48]] * 4,
    "tools": [[64,64]] * 4 + [[56,64],[64,48],[64,64]],
    "code": [[120,120]] * 15,
}
SIZES["rare"] = SIZES["fish"]
STAGED = {"betta": [100,50], "guppy": [62,30], "axolotl": [96,34]}
# Source-space feature centres and widths, measured on the PNG and checked
# against BOTH traces. Some tiny smiles disappeared in the vtracer pass.
# A third mouth coordinate of zero means the snout has no resting smile.
FACES = {
    "goldfish": ([(299,122,28)], (328,132,13)),
    "clownfish": ([(284,97,24)], (308,108,13)),
    "angelfish": ([(251,181,27)], (285,193,0)),
    "tetra": ([(324,72,20)], (350,77,0)),
    "puffer": ([(293,129,39),(379,130,13)], (381,166,0)),
    "betta": ([(385,179,25)], (419,187,0)),
    "guppy": ([(349,159,22)], (377,166,0)),
    "seahorse": ([(110,74,23)], (174,111,0)),
    "axolotl": ([(359,121,30),(427,114,12)], (399,137,0)),
    "seaBunny": ([(292,130,32),(348,127,15)], (333,144,14)),
    "narwhal": ([(286,175,34),(359,173,10)], (331,193,0)),
}
# (part, subpath) for each detail. Only split compound paths containing
# independent marks (e.g. bunny ear tips, narwhal mouth). Keep holes intact.
EYES = [[9],[8],[9],[5],[9,16,17],[52],[59],[14],[19,25],[(3,2),4],[12,(13,0)]]
RARE_EYES = [[8],[10],[3],[4],[9,16,17],[29],[33],[11],[6,11,13],[(3,2),4,5],[10,(11,0)]]
MOUTHS = {4:[(13,2)], 5:[51], 8:[20,21], 10:[(13,1)]}
RARE_MOUTHS = {4:[(13,2)], 5:[(28,0)], 8:[10,12], 10:[(11,1)]}
# Opening centre and radius in the traced tool, not the handle's midpoint.
RINGS = {"hoop":[98,97,83], "net":[102,73,59]}


def check(ok, what):
    if not ok:
        raise ValueError(what)


def repo_check():
    folder = Path("App/Sources/Games/Aquarium")
    src = "\n".join(p.read_text(encoding="utf8") for p in sorted(folder.glob("*.swift")))
    for name, names in (("FishKind", FISH), ("AquaDecorKind", DECOR), ("AVisitorKind", VISITORS),
                        ("AquaTool", TOOLS), ("AquaHiddenSpotKind", HIDDEN), ("AquaSlot", DOCK),
                        ("AquaEggPalette", EGGS), ("AquaFind", COVERAGE["finds"])):
        body = re.search(r"enum " + name + r"\b[^{]*\{((?:\s*case [^\n]+)+)", src)[1]
        ids = [v.strip().split("(")[0].split(" ")[0] for v in re.sub(r"\s*case ", ",", body).split(",") if v]
        check(ids == names, f"{name}: {ids} != {names}")
    model = (folder / "AquariumModel.swift").read_text(encoding="utf8")
    for name, value in zip("left right hoodTop rimY waterY bottomY drawerY".split(), [46,978,96,122,158,696,656]):
        check(f"static let {name}: CGFloat = {value}\n" in model, "AGeo." + name)
    def prop(key):
        body = model.split(f"var {key}: CGFloat {{")[1].split("}")[0]
        return {k:int(v) for k,v in re.findall(r"case \.(\w+): return (\d+)", body)}
    lengths, tails, heights = map(prop, ("length", "tailLength", "height"))
    for name, size in zip(FISH, SIZES["fish"]):
        actual = [lengths[name] + tails[name], heights[name]]
        check(size == actual, f"FishKind.{name} changed to {actual}")
    treasures = next(Path("App/Sources").rglob("Treasures.swift")).read_text(encoding="utf8")
    for name, (w,h) in zip(DECOR, SIZES["decor"]):
        value = f"CGSize(width: {w}, height: {h})"
        if name in ("crystal","rainbowCoral","unicorn"):
            key = ("coral" if name == "rainbowCoral" else name) + "Size"
            check(f"static let {key} = {value}" in treasures and f"case .{name}: return TreasureArt.{key}" in model, key)
        else:
            check(f"case .{name}: return {value}" in model, name + " size")
    for pin in ('rainbowCoral = "coral2"', '314 + i * 92', 'x: 156, y: 140', 'x: 1.88, y: 1.88',
                'case 0: return 0.55', 'case 1: return 0.78'):
        check(pin in src, f"missing geometry/id pin {pin}")
    for propname, key in (("reach","reach"), ("stickerScale","sticker")):
        body = src.split("enum AVisitorKind:")[1].split(f"var {propname}: CGFloat {{")[1].split("}")[0]
        cases = dict(re.findall(r"(?:case \.)?(\w+): return ([\d.]+)", body))
        check([float(cases.get(k, cases.get("default", -1))) for k in VISITORS] == GEOMETRY[key], propname)


def cubic(sub):
    result = []
    for seg in sub:
        if seg[0] == "L":
            seg = ("C", *result[-1][-2:], *seg[1:], *seg[1:])
        result.append(seg)
    return result


def bounds(subs, pen=0):
    points = [p for poly in _flatten(subs, 1, 1, 0, 0) for p in poly]
    x,y = zip(*points)
    return [round(v,3) for v in (min(x)-pen/2, min(y)-pen/2, max(x)-min(x)+pen, max(y)-min(y)+pen)]


def make_item(root, group, name, index, source):
    path = root / group / (name + ".svg")
    w,h,shapes = load_svg(path)
    xml = ET.parse(path).getroot()
    nodes = [e for e in xml.iter() if e.tag.split("}")[-1] in ("path","ellipse","circle")]
    check(len(nodes) == len(shapes), name + " unexpected shape")
    size = SIZES[group][index]
    anchor = [.5, 1 if group in ("decor","hidden") else .5]
    with Image.open(path.with_suffix(".png")) as png:
        check(png.size == ((240,240) if group == "code" else (w,h)), str(path))
    if source:
        if "design_size_pt" in source:
            check(source["design_size_pt"] == STAGED.get(name,size), name + " staged size drift")
            if name in STAGED:
                print(f"{name}: staged {STAGED[name]}, using Swift {size}")
        if "anchor" in source:
            check([source["anchor"][a] for a in "xy"] == anchor, name + " anchor")
    parts = []
    item = dict(size=size, anchor=anchor, parts=parts, fit="contain")
    roles = {}
    if group in ("fish","rare"):
        rare = group == "rare"
        eyes,mouth = FACES[FISH[index]]
        item.update(eyes=eyes, mouth=mouth)
        for role, ids in (("eye", (RARE_EYES if rare else EYES)[index]),
                          ("mouth", (RARE_MOUTHS if rare else MOUTHS).get(index, []))):
            roles.update({key:role for key in ids})
        if not rare:
            colors = source.get("tint_variants", ["base","#8EC7BA","#D4829C"])
            item["tints"] = [v.split()[0] for v in colors[1:]]
    if group == "tools" and name in RINGS:
        item["ring"] = RINGS[name]
    for i,(node,s) in enumerate(zip(nodes,shapes)):
        subs = [cubic(sub) for sub in s["subs"]]
        separate = any((i,j) in roles for j in range(len(subs)))
        for j,chunk in enumerate([[sub] for sub in subs] if separate else [subs]):
            role = roles.get((i,j), roles.get(i))
            p = dict(d=emit_path(chunk), opacity=float(node.get("opacity",1)))
            if s["fill"] and s["fill"] != "none":
                p["fill"] = s["fill"]
            if s["stroke"]:
                p.update(stroke=s["stroke"], strokeWidth=s["strokeWidth"])
            if role:
                p["feature"] = role
                x,y,bw,bh = bounds(chunk)
                check(any(abs(x+bw/2-a)<16 and abs(y+bh/2-b)<12
                          for a,b,_ in (eyes if role=="eye" else [mouth])), name+" "+role+" moved")
            elif group in ("fish","rare"):
                # Preserve outline, fin and belly colours. Guppies tint the fan.
                base = "#F0A07E" if name=="guppy" else shapes[0]["fill"]
                if s["fill"] == base:
                    p["tintRole"] = "main"
                elif s["fill"] in {"#D78F71","#BC9164","#E1B788","#74B3E0"}:
                    p["tintRole"] = "shade"
            parts.append(p)
    item["ink"] = bounds([sub for s in shapes for sub in s["subs"]], max(s["strokeWidth"] or 0 for s in shapes))
    return item


def build(root, output):
    repo_check()
    meta = json.loads((root/"manifest.json").read_text(encoding="utf8"))
    inputs = {a["svg"]:a for key in ("assets","rare_variants","hidden_extra") for a in meta[key]}
    items = {}
    for group, names in GROUPS.items():
        for i,name in enumerate(names):
            key = f"{group}/{name}"
            a = inputs.get(key+".svg")
            check((a and a["id"] == name) or (group=="code" and name in meta["code_shapes"]), key)
            if group=="rare":
                check(a["base"] == FISH[i], key+" rare mapping")
            items[key] = make_item(root,group,name,i,a)
    doc = dict(schema=SCHEMA, items=items, plates=FILES, coverage=COVERAGE, geometry=GEOMETRY)
    output.parent.mkdir(parents=True,exist_ok=True)
    for name,filename in FILES.items():
        shutil.copyfile(root/"backdrop"/(name+".png"), output.parent/filename)
    validate(doc,output.parent)
    output.write_text(json.dumps(doc,indent=1)+"\n", encoding="utf8", newline="\n")


def validate(doc,folder):
    repo_check()
    check(doc["schema"]==SCHEMA and doc["geometry"]==GEOMETRY, "schema/geometry")
    check(doc["coverage"]==COVERAGE and doc["plates"]==FILES, "coverage/plates")
    for k,filename in FILES.items():
        with Image.open(folder/filename) as im:
            check(list(im.size)==PLATES[k],filename)
            im.load()
    check(set(doc["items"])=={g+"/"+n for g,names in GROUPS.items() for n in names}, "inventory")
    for key,it in doc["items"].items():
        g,n = key.split("/")
        check(it["parts"] and it["size"]==SIZES[g][GROUPS[g].index(n)],key+" size/parts")
        check(it["anchor"]==[.5,1 if g in ("hidden","decor") else .5] and it["fit"]=="contain",key)
        check(len(it["ink"])==4 and min(it["ink"][2:])>0,key+" ink")
        if g in ("fish","rare"):
            check(any(p.get("feature")=="eye" for p in it["parts"]) and
                  any(p.get("tintRole")=="main" for p in it["parts"]),key+" face/tint")
            check(json.dumps([it["eyes"],it["mouth"]])==json.dumps(FACES[FISH[GROUPS[g].index(n)]]),key+" features")
        if n in RINGS:
            check(it["ring"]==RINGS[n],key+" split")
        for p in it["parts"]:
            check(re.fullmatch(r"M[MCZ\d,.\-]+",p["d"]) and parse_path(p["d"]),key+" path")
            check(0<p["opacity"]<=1 and ("fill" in p or p.get("strokeWidth",0)>0),key+" paint")
            for col in (p.get("fill"),p.get("stroke")):
                if col:
                    check(re.fullmatch("#[0-9a-fA-F]{6}",col) and max(bytes.fromhex(col[1:]))>50,key+" ink "+col)
    print(f"Validated {len(doc['items'])} vectors, {len(FILES)} plates, 17 finds")

def sand(x):
    return (624 + 7*math.sin(x*.0105+.6) + 4*math.sin(x*.027+2.1)
            - 20*math.exp(-((x-770)/150)**2) + (x-512)*.018)


class Proof:
    """Render bundled paths, including compound holes, with the same local transforms as Swift."""
    def __init__(self, doc, width, height, color="#DCF2EC"):
        self.items = doc["items"]
        self.base = Image.new("RGB", (width,height), color)
        self.labels = ImageDraw.Draw(self.base)
        self.svg = []

    def save(self, path):
        import resvg_py
        w,h = self.base.size
        xml = f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}">' + "".join(self.svg) + "</svg>"
        layer = Image.open(io.BytesIO(resvg_py.svg_to_bytes(svg_string=xml, skip_system_fonts=True)))
        self.base.paste(layer, mask=layer.getchannel("A"))
        self.base.save(path)
        print(path)

    def group(self, transform, opacity=1):
        self.svg.append(f'<g transform="{transform}" opacity="{opacity}">')

    def end(self):
        self.svg.append("</g>")

    def sprite(self, key, x, y, box=None, flip=False, scale=1, state="", variant=0, bottom=None, angle=0):
        it = self.items[key]
        l,t,w,h = it["ink"]
        bw,bh = box or it["size"]
        s = min(bw/w,bh/h)*scale
        by = it["anchor"][1] if bottom is None else bottom
        self.group(f'translate({x} {y}) rotate({angle}) scale({-s if flip else s} {s}) translate({-l-w/2} {-t-h*by})')
        for part in it["parts"]:
            feature = part.get("feature")
            if (feature=="eye" and state=="sleep") or (feature=="mouth" and state=="gulp"):
                continue
            color = part.get("fill","none")
            if variant and part.get("tintRole"):
                color = it["tints"][variant-1]
                if part["tintRole"]=="shade":
                    color = "#" + bytes(round(v*.84) for v in bytes.fromhex(color[1:])).hex()
            self.svg.append(f'<path d="{part["d"]}" fill="{color}" stroke="{part.get("stroke","none")}" '
                            f'stroke-width="{part.get("strokeWidth",0)}" stroke-linecap="round" opacity="{part["opacity"]}"/>')
        if "eyes" in it:
            if state=="sleep":
                for ex,ey,r in it["eyes"]:
                    self.sprite("code/eye_closed",ex,ey,(r*1.08,r))
            mx,my,mw = it["mouth"]
            if state=="gulp":
                diameter = it["eyes"][0][2]*.85
                self.sprite("code/mouth_o",mx,my,(diameter,diameter))
            elif mw:
                self.sprite("code/mouth_smile",mx,my,(mw,mw))
        self.end()

    def depth(self, tool, x, y, fish, radius, flip=False):
        key = "tools/"+tool
        it = self.items[key]
        cx,cy,r = it["ring"]
        s = radius/r
        l,t,w,h = it["ink"]
        for front in (False,True):
            if front:
                self.sprite("fish/"+fish,x,y+(14 if tool=="net" else 0),flip=flip,
                            scale=.8 if tool=="net" else 1, state="gulp" if tool=="net" else "")
            # Non-antialiased complementary cuts, same integer split in both passes.
            cut = y+(14 if tool=="net" else 0)
            clip = "cut"+str(len(self.svg))
            self.svg.append(f'<clipPath id="{clip}"><rect x="{x-150}" y="{cut if front else cut-200}" '
                            f'width="300" height="200"/></clipPath><g clip-path="url(#{clip})">')
            self.sprite(key,x+(l+w/2-cx)*s,y+(t+h/2-cy)*s,(w,h),scale=s)
            self.end()

    def dock(self):
        for i,k in enumerate(DOCK):
            x,y = 314+i*92,740
            self.labels.rounded_rectangle((x-40,y-40,x+40,y+40),22,"#FDF8EE",outline="#C9A47A",width=2)
            if k in TOOLS:
                self.sprite("tools/"+k,x,y,(58,58))
            else:
                self.group(f"translate({x} {y})")
                if k=="sub":
                    self.svg.append('<path d="M-5 -12V-23H6" stroke="#66A395" stroke-width="7" fill="none"/>'
                                    '<rect x="-30" y="-9" width="11" height="18" rx="4" fill="#E2857E"/>'
                                    '<rect x="-23" y="-16" width="50" height="35" rx="17" fill="#F4CF65"/>'
                                    '<path d="M-19 10H23Q18 19 8 19H-6Q-15 19 -19 10" fill="#F2A45A"/>'
                                    '<circle cx="7" r="11" fill="#2E4057"/><circle cx="7" r="8" fill="#DCEEFB"/>')
                else:
                    self.svg.append('<rect x="-26" y="-21" width="52" height="43" rx="7" fill="#A8825A"/>')
                    for dy in [-18,2]:
                        self.svg.append(f'<rect x="-23" y="{dy}" width="46" height="17" rx="4" fill="#E1B788"/>'
                                        f'<circle cy="{dy+8}" r="4" fill="#5B534C"/>')
                self.end()


def sheet(doc, folder, out):
    validate(doc,folder)
    out.mkdir(parents=True,exist_ok=True)
    for rare in (False,True):
        p = Proof(doc,1260,850)
        headers = ["baby","kid","adult","left","gulp","sleep","puff / turn","tint 1","tint 2","tray","find"]
        for i,label in enumerate(headers):
            p.labels.text((106+104*i,8),label,fill="#2E4057")
        for j,k in enumerate(FISH):
            y = 60+j*74
            p.labels.text((5,y-6),k,fill="#2E4057")
            key = "rare/"+RARE[j] if rare else "fish/"+k
            for i in range(11):
                x = 130+i*104
                if i in (7,8) and rare:
                    p.sprite(key,x,y,flip=True,state="sleep" if i==7 else "gulp")
                elif i>=9:
                    p.sprite(key,x,y,(66,66) if i==9 else (72,72))
                else:
                    p.sprite(key,x,y,flip=i in (3,6),state={4:"gulp",5:"sleep"}.get(i,""),
                             scale={0:.55,1:.78,6:1.55 if k=="puffer" else .85}.get(i,1),
                             variant=i-6 if i in (7,8) else 0)
        p.save(out/("rare.png" if rare else "fish.png"))
    # Enlarged independent state proof for small faces and compound paths.
    for group in ("fish", "rare"):
        p = Proof(doc,1100,1265,"#DCEEFB")
        for i,k in enumerate(GROUPS[group]):
            p.labels.text((4,i*115+2),k,fill="#2E4057")
            for j,state in enumerate(["","sleep","gulp","gulp","sleep"]):
                p.sprite(group+"/"+k,110+j*220,63+i*115,(204,100),state=state,flip=j>2)
        p.save(out/(group+"-expressions.png"))
    for night in (False,True):
        p = Proof(doc,1024,834)
        for name,pt in [("room-console",(0,0)),("reef-tank-night" if night else "reef-tank",(46,122))]:
            with Image.open(folder/FILES[name]) as im:
                p.base.paste(im.resize((im.width//2,im.height//2), Image.Resampling.LANCZOS), pt)
        if night:
            dim = Image.blend(p.base, Image.new("RGB",p.base.size,"#2E4057"),.32)
            dim.paste(p.base.crop((46,122,978,696)),(46,122))
            p.base.paste(dim)
        p.labels.polygon([(x,sand(x)-7) for x in range(46,979,4)]+[(978,641),(46,641)],
                         fill="#5B534C" if night else "#E6D7BC")
        placements = ([(125,0),(246,6),(380,4),(528,9),(650,7),(769,1),(877,2),(940,11)] if not night else
                      [(115,14),(230,13),(340,8),(495,15),(617,10),(724,5),(833,3),(921,12)])
        for x,i in placements:
            p.sprite("decor/"+DECOR[i],x,sand(x),flip=i%2==1,angle=-3 if i in (6,8,9,13) else 0)
        for i,k in enumerate(FISH):
            x = 133+(i%6)*148
            y = 219+(i//6)*98+26*(i%2)
            p.sprite("rare/"+RARE[i] if night else "fish/"+k,x,y,flip=i%2==1,
                     state="sleep" if night and i%2 else ("gulp" if i==0 else ""))
        p.depth("hoop",487,412,"goldfish",44,True)
        p.depth("net",648,415,"clownfish",36,True)
        p.sprite("visitors/jellyfish",922,319)
        p.sprite("visitors/turtle",799,414,flip=True)
        p.sprite("visitors/babyFish",131,365)
        if not night:
            p.sprite("visitors/crab",578,sand(578),bottom=1)
            p.sprite("code/pearlPellet",769,sand(769)-50,(20,20))
        p.dock()
        p.save(out/("tank-night.png" if night else "tank-day.png"))
    p = Proof(doc,1200,930,"#DCEEFB")
    for i,k in enumerate(DECOR):
        x,y = 78+i%8*149,160+i//8*174
        p.labels.line((x-68,y,x+68,y),fill="#C9A47A",width=2)
        p.sprite("decor/"+k,x,y,(140,150),flip=i%2==1,angle=3 if i in (6,8,9,13) else 0)
        p.labels.text((x-33,y+3),k,fill="#2E4057")
    for i,k in enumerate(VISITORS+HIDDEN):
        x = 67+i*133
        key = ("visitors/" if i<5 else "hidden/")+k
        p.labels.text((x-40,362),key,fill="#2E4057")
        for j in range(3):
            p.group(f"translate({x} {469+j*93})", [.45,1,.65][j] if i<5 else 1)
            p.sprite(key,0,0,(100,86),scale=[.8,1,.88][j] if i<5 else [.18,1,.6][j],bottom=1,flip=j==2)
            p.end()
    for i,k in enumerate(TOOLS):
        p.sprite("tools/"+k,46+i*88,713)
    for i,k in enumerate(EGGS):
        p.sprite("code/egg_"+k,693+i*62,715,(38,44))
    for i,k in enumerate(COVERAGE["finds"]):
        key = "rare/"+k if i<11 else ("visitors/"+k if i<16 else "code/pearlPellet")
        p.sprite(key,39+i*70,812,(64,64))
    for i,k in enumerate(CODE):
        p.sprite("code/"+k,36+i*68,890,(44,44))
    p.group("translate(1000 650) scale(.47)")
    p.sprite("decor/seaweed",64,294,scale=.56)
    p.sprite("decor/shell",234,288,scale=.56)
    p.sprite("fish/goldfish",156,140,scale=1.88)
    p.end()
    p.save(out/"inventory.png")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command",required=True)
    b = commands.add_parser("build")
    b.add_argument("--aquarium",type=Path,default=SOURCE)
    b.add_argument("--out-manifest",type=Path,default=MANIFEST)
    for cmd in ("validate","sheet"):
        q = commands.add_parser(cmd)
        q.add_argument("manifest",nargs="?",type=Path,default=MANIFEST)
    q.add_argument("--out-dir",type=Path,default=Path("build/aquarium-sheets"))
    a = parser.parse_args()
    if a.command=="build":
        build(a.aquarium,a.out_manifest)
    else:
        doc = json.loads(a.manifest.read_text(encoding="utf8"))
        if a.command=="sheet":
            sheet(doc,a.manifest.parent,a.out_dir)
        else:
            validate(doc,a.manifest.parent)


if __name__=="__main__":
    main()
