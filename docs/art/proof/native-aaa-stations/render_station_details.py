"""Static artwork/state proofs; no Apple runtime, timing recording or full SwiftUI rendering.
Run from the repository root: python docs/art/proof/native-aaa-stations/render_station_details.py
"""
import base64
import html
import json
import math
from pathlib import Path

ART = Path("App/Resources/Games/Storybook")
OUT = Path(__file__).resolve().parent


def manifest(room):
    return json.loads((ART / f"storybook-{room}.json").read_text(encoding="utf8"))


def asset(model, key, x, y, w, h):
    item = model["items"][key]
    bx, by, bw, bh = item["artRect"]
    fit = item.get("fit", "contain")
    mode = {"fill": "none", "containBottom": "xMidYMax meet"}.get(fit, "xMidYMid meet")
    children = "".join(
        f'<path d="{html.escape(part["d"], quote=True)}" fill="{part.get("fill") or "none"}"'
        f' fill-opacity="{part.get("opacity", 1)}"/>'
        for part in item["parts"]
    )
    return (f'<svg x="{x}" y="{y}" width="{w}" height="{h}" '
            f'viewBox="{bx} {by} {bw} {bh}" preserveAspectRatio="{mode}">{children}</svg>')


def plate(name, w=1024, h=834):
    png = base64.b64encode((ART / name).read_bytes()).decode("ascii")
    return f'<image width="{w}" height="{h}" preserveAspectRatio="none" href="data:image/png;base64,{png}"/>'


def label(text, x, y, size=21):
    return (f'<text x="{x}" y="{y}" font-family="sans-serif" font-size="{size}"'
            f' fill="#533b47">{html.escape(text)}</text>')


def card(name, details, body, subtitle="", w=1024, h=834):
    text = '<rect width="100%" height="100%" fill="#fff7e9"/>' + body
    title = label(name, 32, 42, 26)
    footer = label(details, 32, h + 50)
    footer += label(subtitle, 32, h + 76, 16)
    caption = label("NATIVE ASSET REPLAY • ANNOTATED SOURCE DETAIL • NOT iOS RUNTIME", 32, h + 103, 15)
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h+118}" viewBox="0 0 {w} {h+118}">'
           f'<g transform="translate(0,64)"><svg width="{w}" height="{h-64}">{text}</svg></g>'
           f'{title}{footer}{caption}</svg>\n')
    return svg


def write(room, *args, **kw):
    (OUT / f"{room}-host.svg").write_text(card(*args, **kw), encoding="utf8")


def vet():
    m = manifest("petvet")
    # Isolated patient art coordinates: not the whole exam layout.
    body = asset(m, "patient:bunny", 212, 0, 600, 660)
    fx, fy = m["anchors"]["cheekL"]
    body += f'<circle cx="{212+fx}" cy="{fy}" r="55" fill="none" stroke="#a54d69" stroke-width="4" stroke-dasharray="10 5"/>'
    body += f'<circle cx="{212+fx}" cy="{fy}" r="6" fill="#a54d69"/>'
    write("pet-vet", "Pet Vet · contact-assist geometry",
          "55 art-point tolerance, at a visible current treatment target.",
          body, "Shipped bunny path replay. Registration circle is a QA annotation, not in-game chrome.", h=730)


def ice():
    m = manifest("icecream")
    body = plate("icecream-parlor-sky.png")
    body += asset(m, "station_bingsu", 100, 98, 545, 345)
    body += asset(m, "base_bowl", 688, 256, 200, 175)
    body += label("Machine art", 164, 476) + label("Bingsu bowl art", 690, 476)
    write("ice-cream", "Ice Cream · bingsu wish action",
          "The wish can add requested flavor at half-full; decoration waits for the flavor.",
          body, "Artwork plate & station detail only. No claims about runtime layout or inputs.", h=640)


def pizza():
    m = manifest("pizza")
    body = plate("pizza-pizzeria-wall.png")
    for x, xs, title in [(100, [229], "1 olive · not complete"), (588, [681, 780], "2 olives · wish complete")]:
        body += asset(m, "round", x, 52, 330, 330)
        for px in xs:
            body += asset(m, "olive", px, 166, 46, 46)
        body += label(title, x+53, 450)
    write("pizza", "Pizza · full requested topping count",
          "The second olive completes this request; the first no longer triggers the celebration.",
          body, "Native dough and olive shapes in an isolated two-case comparison, not full UI.", h=640)


def pottery():
    m = manifest("potionlab")
    sx, sy = m["geometry"]["slots"][:2]
    cx, cy, _ = m["geometry"]["creature"]
    tx, ty = cx + 28, cy - 210    # PotionSim: overCreature, stationary creature.
    t = .22 / .5                # 0.72s from first outbound launch; second leg at 0.22s.
    e = t*t*(3-2*t)
    x = tx+(sx-tx)*e
    y = ty+(sy-ty)*e-85*math.sin(e*math.pi)
    angle = math.degrees(-1.4*(1-e))
    body = plate("room-arches.png")
    body += asset(m, "creatures/unicorn", cx-102, cy-64-224.4, 204, 224.4)
    stand = f'<circle cx="{sx}" cy="{sy-64}" r="15" stroke="#a54d69" stroke-width="3" fill="none"/>'
    body += stand
    body += (f'<g transform="rotate({angle} {x} {y-64})">'
             + asset(m, "bottles/round", x-62, y-64-78, 120, 78) + '</g>')
    body += label("Slot 1", sx-22, sy-26, 16)
    write("potion-lab", "Potion Lab · reusable bottle return",
          "At 0.72 s: one traveling bottle; its stand position is empty until it lands.",
          body, "Position/rotation from PotionSim.flyerPosition. Only creature and bottle artwork replayed.")


def bakery():
    m = manifest("bakery")
    body = plate("bakery-backdrop.png")
    body += asset(m, "bowl_back", 270, 80, 490, 410)
    body += asset(m, "batter", 270, 80, 490, 410)
    body += asset(m, "bowl_front", 270, 80, 490, 410)
    write("bakery", "Bakery · batter-pour detail",
          "A canceled touch releases the pour. It does not pretend the child is still holding.",
          body, "Shipped batter/bowl artwork; a static illustration cannot establish gesture cancellation.", h=640)


if __name__ == "__main__":
    for render in [vet, ice, pizza, pottery, bakery]:
        render()
