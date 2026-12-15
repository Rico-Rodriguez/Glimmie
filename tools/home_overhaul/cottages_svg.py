"""Rich Bluey/picture-book SVG2 storybook cottages (512x640 transparent RGBA).

Every cottage shares:
- Crisp warm cocoa-brown outlines (#5B463B, zero black ink)
- Two-plane sunlit shading (warm lit front facade, shaded right side wall, soft eave shadow)
- Solid timber-and-stone front doorstep firmly forming the flat bottom edge (zero cast ground shadow baked in)
- Distinct roof craft, awnings, windows, flowerboxes, and a HUGE nonreader-legible pictorial emblem.
"""
from __future__ import annotations

INK = "#5B463B"
CREAM = "#FDF8EE"


def wrap_cottage_svg(inner: str, defs: str = "") -> str:
    return f"""<!DOCTYPE html>
<html><head><meta charset="utf-8"><style>
html, body {{ margin:0; padding:0; width:512px; height:640px; overflow:hidden; background:transparent; }}
svg {{ display:block; width:512px; height:640px; shape-rendering:geometricPrecision; }}
</style></head><body>
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 640" width="512" height="640">
  <defs>
    <filter id="eaveShadow" x="-10%" y="-10%" width="124%" height="128%">
      <feDropShadow dx="0" dy="5" stdDeviation="3" flood-color="#5B463B" flood-opacity="0.22"/>
    </filter>
    <filter id="signLift" x="-10%" y="-10%" width="124%" height="124%">
      <feDropShadow dx="0" dy="4" stdDeviation="2.5" flood-color="#5B463B" flood-opacity="0.18"/>
    </filter>
    {defs}
  </defs>
  {inner}
</svg>
</body></html>"""


def _doorstep(deck_top: str = "#DFB784", deck_edge: str = "#BA8F5D",
              stone_a: str = "#CBB59B", stone_b: str = "#B79E83") -> str:
    """Grounded timber deck & stone plinth anchored flush along y = 556..610."""
    stones = []
    xs = [62, 126, 192, 258, 324, 382]
    ws = [64, 66, 66, 66, 58, 56]
    for i, (sx, sw) in enumerate(zip(xs, ws)):
        col = stone_a if i % 2 == 0 else stone_b
        stones.append(
            f'<rect x="{sx}" y="582" width="{sw}" height="28" rx="4" '
            f'fill="{col}" stroke="{INK}" stroke-width="3"/>'
        )
    return f"""
    <g id="doorstep">
      {''.join(stones)}
      <!-- Main timber porch deck -->
      <path d="M56 566 L368 566 L444 554 L444 574 L368 586 L56 586 Z"
            fill="{deck_edge}" stroke="{INK}" stroke-width="3.5" stroke-linejoin="round"/>
      <polygon points="56,566 84,548 444,548 368,566"
               fill="{deck_top}" stroke="{INK}" stroke-width="3.5" stroke-linejoin="round"/>
      <!-- Front entry step slab flush with plinth bottom -->
      <rect x="220" y="592" width="114" height="20" rx="5" fill="#E8D8BE" stroke="{INK}" stroke-width="3.5"/>
      <line x1="228" y1="598" x2="326" y2="598" stroke="#FAF2E2" stroke-width="2.5" stroke-linecap="round"/>
    </g>"""


def _flowerbox(x: float, y: float, w: float,
               blooms: tuple[str, str, str] = ("#F29298", "#F7D56B", "#9AD2E4")) -> str:
    """Charming timber flowerbox bursting with leaves & 5-petal flowers."""
    cx1, cx2, cx3 = x + w * 0.22, x + w * 0.50, x + w * 0.78
    parts = [
        f'<ellipse cx="{x + w*0.25}" cy="{y - 8}" rx="{w*0.22}" ry="14" fill="#78A76E" stroke="{INK}" stroke-width="2.6"/>',
        f'<ellipse cx="{x + w*0.52}" cy="{y - 12}" rx="{w*0.24}" ry="16" fill="#8CBA7C" stroke="{INK}" stroke-width="2.6"/>',
        f'<ellipse cx="{x + w*0.78}" cy="{y - 8}" rx="{w*0.20}" ry="13" fill="#78A76E" stroke="{INK}" stroke-width="2.6"/>',
    ]
    for fx, fy, fc in ((cx1, y - 14, blooms[0]), (cx2, y - 19, blooms[1]), (cx3, y - 13, blooms[2])):
        parts.append(f'<circle cx="{fx}" cy="{fy}" r="9.5" fill="{fc}" stroke="{INK}" stroke-width="2.4"/>')
        parts.append(f'<circle cx="{fx}" cy="{fy}" r="3.6" fill="#FFF7D6"/>')
    parts.append(
        f'<path d="M{x} {y - 2} L{x + w} {y - 2} L{x + w - 6} {y + 22} L{x + 6} {y + 22} Z" '
        f'fill="#C79667" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>'
    )
    parts.append(f'<rect x="{x - 3}" y="{y - 6}" width="{w + 6}" height="8" rx="3" fill="#DDA978" stroke="{INK}" stroke-width="2.8"/>')
    return "\n".join(parts)


def _awning(x: float, y: float, w: float, h: float, c1: str, c2: str = CREAM) -> str:
    """Scalloped storefront fabric awning."""
    n = 6
    sw = w / n
    top_strips = []
    scallops = []
    for i in range(n):
        col = c1 if i % 2 == 0 else c2
        sx = x + i * sw
        tx0 = x + 8 + i * ((w - 16) / n)
        tx1 = x + 8 + (i + 1) * ((w - 16) / n)
        top_strips.append(
            f'<polygon points="{tx0:.1f},{y} {tx1:.1f},{y} {sx + sw:.1f},{y + h*0.66} {sx:.1f},{y + h*0.66}" '
            f'fill="{col}" stroke="{INK}" stroke-width="2.4" stroke-linejoin="round"/>'
        )
        scallops.append(
            f'<path d="M{sx:.1f} {y + h*0.66} L{sx + sw:.1f} {y + h*0.66} '
            f'A{sw/2:.1f} {h*0.36:.1f} 0 0 1 {sx:.1f} {y + h*0.66} Z" '
            f'fill="{col}" stroke="{INK}" stroke-width="2.4" stroke-linejoin="round"/>'
        )
    return f'<g filter="url(#eaveShadow)">{"".join(top_strips)}{"".join(scallops)}</g>'


def _gable_shell(
    wall_front: str,
    wall_side: str,
    roof_front: str,
    roof_side: str,
    trim: str = "#DFB784",
    door_fill: str = "#CFA06B",
    door_trim: str = "#AD7D4E",
    chimney: str = "#DF978C",
    shingle_lines: bool = True,
    stitched: bool = False,
) -> str:
    """Classic 3/4 Bluey storybook craft cottage body with pitched gable roof, chimney, arched door, side window."""
    # Wall polygon: front x=86..362, roof peak at (224, 96), eaves y=236, ground y=566
    # Right side wall: x=362..434 tapering up slightly in 3/4 perspective
    shingles = ""
    if shingle_lines:
        rows = []
        for ry in (148, 178, 208):
            rows.append(
                f'<path d="M236 {ry} L386 {ry - 6} M244 {ry + 12} L394 {ry + 6}" '
                f'stroke="{INK}" stroke-width="2.2" stroke-opacity="0.22" stroke-linecap="round"/>'
            )
        # Front wall horizontal clapboard/shingle warmth
        for wy in range(256, 540, 32):
            rows.append(
                f'<line x1="94" y1="{wy}" x2="354" y2="{wy}" stroke="{INK}" stroke-width="2" stroke-opacity="0.16"/>'
            )
        shingles = "\n".join(rows)

    bargeboard = (
        f'<path d="M68 238 L224 108 L376 238" fill="none" stroke="#FAF2E2" stroke-width="5" stroke-dasharray="10 9" stroke-linecap="round"/>'
        if stitched else
        f'<path d="M84 226 Q106 244 128 226 Q150 244 172 226 Q194 244 216 226" fill="none" stroke="{INK}" stroke-width="2.2" stroke-opacity="0.35"/>'
    )

    return f"""
    <!-- Chimney -->
    <g>
      <polygon points="316,96 368,96 368,186 316,186" fill="{chimney}" stroke="{INK}" stroke-width="3.5" stroke-linejoin="round"/>
      <polygon points="368,96 386,104 386,192 368,186" fill="{roof_side}" stroke="{INK}" stroke-width="3.5" stroke-linejoin="round"/>
      <rect x="309" y="84" width="84" height="16" rx="5" fill="#F2DEC4" stroke="{INK}" stroke-width="3.5"/>
      <line x1="324" y1="126" x2="358" y2="126" stroke="{INK}" stroke-width="2.2" stroke-opacity="0.32"/>
      <line x1="332" y1="152" x2="364" y2="152" stroke="{INK}" stroke-width="2.2" stroke-opacity="0.32"/>
    </g>

    <!-- Front & Side Walls -->
    <polygon points="88,224 224,104 362,224 362,562 88,562"
             fill="{wall_front}" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
    <polygon points="362,224 432,208 432,548 362,562"
             fill="{wall_side}" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
    {shingles}

    <!-- Timber corner posts -->
    <rect x="82" y="220" width="16" height="344" rx="4" fill="{trim}" stroke="{INK}" stroke-width="3.5"/>
    <rect x="352" y="220" width="16" height="344" rx="4" fill="{trim}" stroke="{INK}" stroke-width="3.5"/>

    <!-- Side arched window + flowerbox -->
    <g>
      <path d="M380 426 L380 356 A19 24 0 0 1 418 356 L418 426 Z" fill="#FDF2D6" stroke="{INK}" stroke-width="3"/>
      <path d="M385 422 L385 358 A14 19 0 0 1 413 358 L413 422 Z" fill="#9BC9DE" stroke="{INK}" stroke-width="2"/>
      <line x1="399" y1="340" x2="399" y2="422" stroke="#FAF2E2" stroke-width="3"/>
      <line x1="385" y1="384" x2="413" y2="384" stroke="#FAF2E2" stroke-width="3"/>
      {_flowerbox(374, 424, 50, ("#F5A4A6", "#F7D96D", "#A9D49B"))}
    </g>

    <!-- Main Pitched Roof + Side Slope -->
    <g filter="url(#eaveShadow)">
      <polygon points="224,96 362,224 454,208 332,96"
               fill="{roof_side}" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
      <!-- Shingle/tile courses on side slope -->
      <line x1="258" y1="126" x2="366" y2="122" stroke="{INK}" stroke-width="2.4" stroke-opacity="0.30"/>
      <line x1="290" y1="156" x2="398" y2="152" stroke="{INK}" stroke-width="2.4" stroke-opacity="0.30"/>
      <line x1="324" y1="188" x2="430" y2="184" stroke="{INK}" stroke-width="2.4" stroke-opacity="0.30"/>

      <!-- Front gable fascia & bargeboard -->
      <path d="M56 238 L224 88 L392 238 L374 252 L224 118 L74 252 Z"
            fill="{roof_front}" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
      <path d="M72 246 L224 112 L376 246 L364 258 L224 134 L84 258 Z"
            fill="{trim}" stroke="{INK}" stroke-width="3.5" stroke-linejoin="round"/>
      {bargeboard}
      <!-- Gable finial spire -->
      <path d="M214 102 L224 62 L234 102 Z" fill="{trim}" stroke="{INK}" stroke-width="3.5" stroke-linejoin="round"/>
      <circle cx="224" cy="96" r="7" fill="{CREAM}" stroke="{INK}" stroke-width="3"/>
    </g>

    <!-- Timber Arched Front Door (right-center) -->
    <g>
      <path d="M244 562 L244 432 A44 44 0 0 1 332 432 L332 562 Z"
            fill="{door_trim}" stroke="{INK}" stroke-width="3.8" stroke-linejoin="round"/>
      <path d="M254 562 L254 436 A34 34 0 0 1 322 436 L322 562 Z"
            fill="{door_fill}" stroke="{INK}" stroke-width="3.2"/>
      <line x1="276" y1="406" x2="276" y2="558" stroke="{INK}" stroke-width="2.2" stroke-opacity="0.32"/>
      <line x1="300" y1="406" x2="300" y2="558" stroke="{INK}" stroke-width="2.2" stroke-opacity="0.32"/>
      <circle cx="266" cy="488" r="6.5" fill="#F4CF65" stroke="{INK}" stroke-width="2.5"/>
      <ellipse cx="288" cy="436" rx="14" ry="18" fill="#FAF0D8" stroke="{INK}" stroke-width="2.6"/>
    </g>
    """


def _store_window_and_sign(
    sign_bg: str = "#FFF7DF",
    sign_border: str = "#DFB784",
    awning_c1: str = "#DF8589",
    window_bg: str = "#8C756A",
    flower_blooms: tuple[str, str, str] = ("#F3969B", "#F4CF65", "#9ED6CA"),
) -> str:
    """Shared showcase signboard frame + shop window with awning and flowerbox."""
    return f"""
    <!-- Storefront left window + striped awning + flowerbox -->
    <rect x="114" y="422" width="108" height="72" rx="8" fill="{window_bg}" stroke="{INK}" stroke-width="3.5"/>
    <rect x="122" y="430" width="92" height="56" rx="4" fill="#9BB3B8" fill-opacity="0.55"/>
    <path d="M132 442 L152 442 L134 476 L124 476 Z" fill="#FDF8EE" fill-opacity="0.38"/>
    {_awning(102, 392, 132, 40, awning_c1)}
    {_flowerbox(106, 492, 124, flower_blooms)}

    <!-- HUGE Arched Pictorial Showcase Frame across upper facade -->
    <g filter="url(#signLift)">
      <path d="M114 374 L114 252 A110 86 0 0 1 334 252 L334 374 Q334 384 324 384 L124 384 Q114 384 114 374 Z"
            fill="{sign_border}" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
      <path d="M124 368 L124 256 A100 76 0 0 1 324 256 L324 368 Q324 374 316 374 L132 374 Q124 374 124 368 Z"
            fill="{sign_bg}" stroke="{INK}" stroke-width="3"/>
    </g>
    """


def cottage_puffy_stickers_svg() -> str:
    shell = _gable_shell(
        wall_front="#F4B2B8",
        wall_side="#DC959C",
        roof_front="#DF7E88",
        roof_side="#C76973",
        trim="#DFB784",
        door_fill="#D7A773",
        door_trim="#B58352",
        chimney="#E39B94",
    )
    frame = _store_window_and_sign(
        sign_bg="#FFF7E2",
        sign_border="#E4BA86",
        awning_c1="#DF818B",
        flower_blooms=("#F4959C", "#F6D467", "#9CD2E3"),
    )
    # Huge bold open yellow-cream sticker album with puffy glossy pink heart + golden star
    emblem = f"""
    <g id="sign-puffy-stickers" transform="translate(224,274)">
      <!-- Open Album Covers -->
      <path d="M-84 -42 L-4 -30 L-4 64 L-84 52 Z" fill="#F4CF65" stroke="{INK}" stroke-width="3.6" stroke-linejoin="round"/>
      <path d="M84 -42 L4 -30 L4 64 L84 52 Z" fill="#EBBF4B" stroke="{INK}" stroke-width="3.6" stroke-linejoin="round"/>
      <!-- Album Cream Pages -->
      <path d="M-76 -48 L-2 -34 L-2 56 L-76 42 Z" fill="#FFFDF3" stroke="{INK}" stroke-width="3.4" stroke-linejoin="round"/>
      <path d="M76 -48 L2 -34 L2 56 L76 42 Z" fill="#FAF1DA" stroke="{INK}" stroke-width="3.4" stroke-linejoin="round"/>
      <line x1="0" y1="-34" x2="0" y2="56" stroke="{INK}" stroke-width="3.2"/>
      <!-- Left Page: Puffy Pink Heart Sticker with white die-cut rim & gloss -->
      <path d="M-38 2 C-38 -14 -58 -16 -58 0 C-58 14 -38 28 -38 28 C-38 28 -18 14 -18 0 C-18 -16 -38 -14 -38 2 Z"
            fill="#FDF8EE" stroke="{INK}" stroke-width="5.5" stroke-linejoin="round"/>
      <path d="M-38 2 C-38 -12 -56 -14 -56 0 C-56 12 -38 25 -38 25 C-38 25 -20 12 -20 0 C-20 -14 -38 -12 -38 2 Z"
            fill="#EA778B" stroke="{INK}" stroke-width="2.4" stroke-linejoin="round"/>
      <ellipse cx="-46" cy="-4" rx="5" ry="3.2" transform="rotate(-24 -46 -4)" fill="#FFE6EC"/>
      <!-- Right Page: Puffy Gold Star Sticker -->
      <polygon points="40,-20 47,-4 65,-2 51,10 55,28 40,19 25,28 29,10 15,-2 33,-4"
               fill="#FDF8EE" stroke="{INK}" stroke-width="5.5" stroke-linejoin="round"/>
      <polygon points="40,-18 46,-3 62,-1 50,9 53,25 40,17 27,25 30,9 18,-1 34,-3"
               fill="#F6CA4E" stroke="{INK}" stroke-width="2.4" stroke-linejoin="round"/>
      <circle cx="36" cy="-4" r="3.5" fill="#FFF7D6"/>
      <!-- Little colorful puffy dot stickers -->
      <circle cx="-54" cy="30" r="6" fill="#89C9BE" stroke="{INK}" stroke-width="2"/>
      <circle cx="-22" cy="-24" r="5" fill="#9CB0E3" stroke="{INK}" stroke-width="2"/>
      <circle cx="56" cy="-24" r="5.5" fill="#F29F7E" stroke="{INK}" stroke-width="2"/>
    </g>"""
    return wrap_cottage_svg(_doorstep() + shell + frame + emblem)


def cottage_felt_board_svg() -> str:
    # Cozy curved gambrel wool-craft workshop with cream blanket-stitched gable & craft buttons!
    inner = f"""
    {_doorstep("#E3BE8F", "#BD9162")}
    <!-- Chimney -->
    <polygon points="318,108 368,108 368,186 318,186" fill="#DFA17D" stroke="{INK}" stroke-width="3.5" stroke-linejoin="round"/>
    <polygon points="368,108 386,116 386,192 368,186" fill="#CA8452" stroke="{INK}" stroke-width="3.5" stroke-linejoin="round"/>
    <rect x="311" y="96" width="82" height="16" rx="5" fill="#F4E7CF" stroke="{INK}" stroke-width="3.5"/>

    <!-- Gambrel Walls -->
    <polygon points="88,228 134,148 224,104 314,148 362,228 362,562 88,562"
             fill="#F5D3A8" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
    <polygon points="362,228 432,212 432,548 362,562"
             fill="#DDB684" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
    <!-- Vertical tongue-and-groove wood planks -->
    <g stroke="{INK}" stroke-width="2" stroke-opacity="0.16">
      <line x1="138" y1="242" x2="138" y2="554"/><line x1="188" y1="242" x2="188" y2="554"/>
      <line x1="238" y1="242" x2="238" y2="554"/><line x1="288" y1="242" x2="288" y2="554"/>
      <line x1="338" y1="242" x2="338" y2="554"/>
    </g>
    <rect x="82" y="222" width="16" height="342" rx="4" fill="#E2B986" stroke="{INK}" stroke-width="3.5"/>
    <rect x="352" y="222" width="16" height="342" rx="4" fill="#E2B986" stroke="{INK}" stroke-width="3.5"/>

    <!-- Side window + flowerbox -->
    <path d="M380 426 L380 356 A19 24 0 0 1 418 356 L418 426 Z" fill="#FDF2D6" stroke="{INK}" stroke-width="3"/>
    <path d="M385 422 L385 358 A14 19 0 0 1 413 358 L413 422 Z" fill="#9BC9DE" stroke="{INK}" stroke-width="2"/>
    {_flowerbox(374, 424, 50, ("#F4CF65", "#EB8D84", "#FAF2E2"))}

    <!-- Quilted Gambrel Roof with Cream Stitches & Craft Buttons -->
    <g filter="url(#eaveShadow)">
      <polygon points="224,96 322,144 368,228 454,212 406,136 332,96"
               fill="#CA8452" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
      <path d="M58 238 L122 142 L224 92 L326 142 L390 238 L372 250 L314 158 L224 114 L134 158 L76 250 Z"
            fill="#E69E68" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
      <path d="M74 246 L134 158 L224 114 L314 158 L374 246 L360 256 L306 172 L224 132 L142 172 L88 256 Z"
            fill="#F4E7CF" stroke="{INK}" stroke-width="3.5" stroke-linejoin="round"/>
      <path d="M74 238 L134 152 L224 108 L314 152 L374 238" fill="none" stroke="#85AB8F" stroke-width="4.5" stroke-dasharray="10 8" stroke-linecap="round"/>
      <!-- Stitched wooden craft buttons along gable apex -->
      <circle cx="224" cy="144" r="11" fill="#DF8589" stroke="{INK}" stroke-width="2.6"/>
      <circle cx="220" cy="141" r="2" fill="#FFF7DF"/><circle cx="228" cy="147" r="2" fill="#FFF7DF"/>
      <circle cx="176" cy="164" r="8" fill="#F4CF65" stroke="{INK}" stroke-width="2.4"/>
      <circle cx="272" cy="164" r="8" fill="#82B6A7" stroke="{INK}" stroke-width="2.4"/>
    </g>

    <!-- Rounded Dutch Craft Door -->
    <rect x="248" y="424" width="84" height="138" rx="14" fill="#A5774B" stroke="{INK}" stroke-width="3.8"/>
    <rect x="256" y="432" width="68" height="126" rx="10" fill="#C99A6B" stroke="{INK}" stroke-width="3"/>
    <line x1="256" y1="494" x2="324" y2="494" stroke="{INK}" stroke-width="3"/>
    <circle cx="268" cy="482" r="5.5" fill="#F4CF65" stroke="{INK}" stroke-width="2.4"/>
    <circle cx="290" cy="462" r="14" fill="#FAF0D8" stroke="{INK}" stroke-width="2.6"/>
    """
    frame = _store_window_and_sign(
        sign_bg="#7DA58D",
        sign_border="#E2B986",
        awning_c1="#8BB993",
        flower_blooms=("#F4CF65", "#EB8D84", "#FAF2E2"),
    )
    emblem = f"""
    <g id="sign-felt-board" transform="translate(224,274)">
      <path d="M-90 88 L-90 -16 A90 66 0 0 1 90 -16 L90 88 Z"
            fill="none" stroke="#FAF2E2" stroke-width="4" stroke-dasharray="10 8" stroke-linecap="round"/>
      <path d="M-72 44 A72 64 0 0 1 72 44" fill="none" stroke="#E98682" stroke-width="18" stroke-linecap="round"/>
      <path d="M-54 44 A54 47 0 0 1 54 44" fill="none" stroke="#F4CF65" stroke-width="16" stroke-linecap="round"/>
      <path d="M-38 44 A38 33 0 0 1 38 44" fill="none" stroke="#80BEE0" stroke-width="14" stroke-linecap="round"/>
      <path d="M-72 44 A72 64 0 0 1 72 44" fill="none" stroke="#FDF8EE" stroke-width="2.4" stroke-dasharray="6 7" stroke-linecap="round"/>
      <circle cx="52" cy="-34" r="22" fill="#F5CE5E" stroke="#FAF2E2" stroke-width="3" stroke-dasharray="6 4"/>
      <circle cx="46" cy="-37" r="2.5" fill="{INK}"/><circle cx="58" cy="-37" r="2.5" fill="{INK}"/>
      <path d="M47 -29 Q52 -24 57 -29" fill="none" stroke="{INK}" stroke-width="2.4" stroke-linecap="round"/>
      <path d="M-66 56 C-76 56 -80 42 -68 34 C-60 20 -36 20 -26 32 C-12 28 -2 44 -10 56 Z"
            fill="#FFFDF2" stroke="#E7D8BE" stroke-width="3"/>
      <circle cx="-48" cy="44" r="2.5" fill="{INK}"/><circle cx="-34" cy="44" r="2.5" fill="{INK}"/>
      <path d="M-44 49 Q-41 53 -38 49" fill="none" stroke="{INK}" stroke-width="2.2" stroke-linecap="round"/>
      <g transform="translate(36,42)">
        <circle cx="-12" cy="-4" r="14" fill="#FFFDF4" stroke="#E7D8BE" stroke-width="2.5"/>
        <circle cx="4" cy="-8" r="15" fill="#FFFDF4" stroke="#E7D8BE" stroke-width="2.5"/>
        <circle cx="16" cy="-2" r="13" fill="#FFFDF4" stroke="#E7D8BE" stroke-width="2.5"/>
        <circle cx="2" cy="4" r="14" fill="#FFFDF4"/>
        <ellipse cx="-16" cy="-2" rx="10" ry="11" fill="#E8B98D" stroke="{INK}" stroke-width="2.4"/>
        <ellipse cx="-24" cy="-6" rx="5" ry="3.5" fill="#D5A073" stroke="{INK}" stroke-width="2"/>
        <circle cx="-19" cy="-4" r="2" fill="{INK}"/><circle cx="-13" cy="-4" r="2" fill="{INK}"/>
      </g>
    </g>"""
    return wrap_cottage_svg(inner + frame + emblem)


def cottage_bubble_garden_svg() -> str:
    # Distinct curved dome-topped Garden Conservatory Gazebo!
    defs = """
    <radialGradient id="bubbleOrb" cx="0.34" cy="0.28" r="0.72">
      <stop offset="0%" stop-color="#FFFFFF" stop-opacity="0.92"/>
      <stop offset="45%" stop-color="#BCE9EC" stop-opacity="0.58"/>
      <stop offset="82%" stop-color="#D7C7F2" stop-opacity="0.62"/>
      <stop offset="100%" stop-color="#76C2C4" stop-opacity="0.88"/>
    </radialGradient>
    """
    inner = f"""
    {_doorstep("#DFBA8A", "#B98E5C", "#B8C7B2", "#9FB19A")}
    <!-- Curved Conservatory Body -->
    <path d="M88 562 L88 232 A136 122 0 0 1 362 232 L362 562 Z"
          fill="#BEE5DA" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
    <polygon points="362,232 432,216 432,548 362,562"
             fill="#98C9BC" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
    <!-- Lattice trellis on right wall -->
    <g stroke="#FDF8EE" stroke-width="3.5" stroke-opacity="0.78">
      <line x1="376" y1="244" x2="420" y2="480"/>
      <line x1="420" y1="234" x2="376" y2="490"/>
      <line x1="376" y1="330" x2="420" y2="322"/>
      <line x1="376" y1="410" x2="420" y2="402"/>
    </g>
    <rect x="82" y="226" width="16" height="338" rx="4" fill="#D9AE7C" stroke="{INK}" stroke-width="3.5"/>
    <rect x="352" y="226" width="16" height="338" rx="4" fill="#D9AE7C" stroke="{INK}" stroke-width="3.5"/>

    <!-- Domed Conservatory Gazebo Roof with Golden Ball Finial -->
    <g filter="url(#eaveShadow)">
      <path d="M328 118 C392 134 446 172 456 218 L362 232 Z"
            fill="#689E8E" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
      <path d="M58 242 C72 132 144 96 224 96 C304 96 376 132 390 242 Q224 214 58 242 Z"
            fill="#81BCA9" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
      <!-- Dome glass ribs -->
      <path d="M224 96 L224 222 M148 114 Q138 168 134 226 M300 114 Q310 168 314 226"
            fill="none" stroke="#E8F6F1" stroke-width="4" stroke-linecap="round"/>
      <path d="M62 238 Q102 256 142 238 Q182 256 224 238 Q266 256 306 238 Q346 256 386 238 L386 224 L62 224 Z"
            fill="#F4E3C2" stroke="{INK}" stroke-width="3.5" stroke-linejoin="round"/>
      <path d="M214 96 L224 68 L234 96 Z" fill="#F4CF65" stroke="{INK}" stroke-width="3.2"/>
      <circle cx="224" cy="64" r="10" fill="#F4CF65" stroke="{INK}" stroke-width="3.2"/>
      <circle cx="136" cy="212" r="9" fill="#F6B2BE" stroke="{INK}" stroke-width="2"/>
      <circle cx="312" cy="212" r="9" fill="#F7DC76" stroke="{INK}" stroke-width="2"/>
    </g>

    <!-- Arched Garden Door -->
    <path d="M248 562 L248 434 A42 42 0 0 1 332 434 L332 562 Z"
          fill="#BA8B5E" stroke="{INK}" stroke-width="3.8"/>
    <path d="M258 562 L258 438 A32 32 0 0 1 322 438 L322 562 Z"
          fill="#DFB382" stroke="{INK}" stroke-width="3"/>
    <circle cx="268" cy="492" r="6" fill="#F4CF65" stroke="{INK}" stroke-width="2.4"/>

    {_store_window_and_sign(sign_bg="#E2F4F8", sign_border="#82B6A7", awning_c1="#72B6C4", flower_blooms=("#F3A0AD", "#A2D8F2", "#F7DA73"))}

    <g id="sign-bubble-garden" transform="translate(224,276)">
      <circle cx="-18" cy="10" r="54" fill="url(#bubbleOrb)" stroke="#5C9BA2" stroke-width="3.4"/>
      <path d="M-54 -4 A42 42 0 0 1 -16 -32" fill="none" stroke="#FFFFFF" stroke-width="6" stroke-linecap="round" opacity="0.88"/>
      <circle cx="-40" cy="-18" r="6" fill="#FFFFFF" opacity="0.92"/>
      <path d="M12 40 A36 36 0 0 1 -28 50" fill="none" stroke="#F6B2CE" stroke-width="4" stroke-linecap="round" opacity="0.72"/>
      <circle cx="52" cy="-22" r="28" fill="url(#bubbleOrb)" stroke="#6AA9B0" stroke-width="3"/>
      <path d="M35 -32 A18 18 0 0 1 54 -42" fill="none" stroke="#FFFFFF" stroke-width="4" stroke-linecap="round"/>
      <circle cx="66" cy="34" r="20" fill="url(#bubbleOrb)" stroke="#6AA9B0" stroke-width="2.6"/>
      <circle cx="59" cy="26" r="3.8" fill="#FFFFFF"/>
      <g transform="translate(24,18) rotate(-32)">
        <rect x="-7" y="18" width="14" height="54" rx="7" fill="#E67D84" stroke="{INK}" stroke-width="3"/>
        <polygon points="0,4 5,13 15,14 7,21 9,30 0,25 -9,30 -7,21 -15,14 -5,13"
                 fill="#F4CF65" stroke="{INK}" stroke-width="2.4"/>
        <circle cx="0" cy="-12" r="24" fill="none" stroke="#5AA7BA" stroke-width="8"/>
        <circle cx="0" cy="-12" r="24" fill="none" stroke="#FDF8EE" stroke-width="3"/>
        <ellipse cx="0" cy="-12" rx="18" ry="18" fill="#C9F0EE" fill-opacity="0.45"/>
      </g>
    </g>"""
    return wrap_cottage_svg(inner, defs=defs)


def cottage_window_fog_svg() -> str:
    # Cozy hipped/curved Sunroom Cottage with Cream Shutters flanking the huge foggy window!
    inner = f"""
    {_doorstep("#DFBA8A", "#BA8F5D")}
    <!-- Chimney -->
    <polygon points="108,108 156,108 156,184 108,184" fill="#8EB4CC" stroke="{INK}" stroke-width="3.5" stroke-linejoin="round"/>
    <rect x="100" y="96" width="64" height="16" rx="5" fill="#F3E6CC" stroke="{INK}" stroke-width="3.5"/>

    <!-- Sunroom Walls -->
    <path d="M88 562 L88 214 Q224 146 362 214 L362 562 Z"
          fill="#A9D2EA" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
    <polygon points="362,214 432,202 432,548 362,562"
             fill="#84B5D4" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
    <rect x="82" y="210" width="16" height="354" rx="4" fill="#F3E6CC" stroke="{INK}" stroke-width="3.5"/>
    <rect x="352" y="210" width="16" height="354" rx="4" fill="#F3E6CC" stroke="{INK}" stroke-width="3.5"/>

    <!-- Side window + flowerbox -->
    <path d="M380 426 L380 356 A19 24 0 0 1 418 356 L418 426 Z" fill="#FDF2D6" stroke="{INK}" stroke-width="3"/>
    <path d="M385 422 L385 358 A14 19 0 0 1 413 358 L413 422 Z" fill="#9BC9DE" stroke="{INK}" stroke-width="2"/>
    {_flowerbox(374, 424, 50, ("#FCE286", "#9FD3D1", "#F2A1A6"))}

    <!-- Curved Cottage Sunroom Roof with Cream Scallop Trim & Round Loft Window -->
    <g filter="url(#eaveShadow)">
      <polygon points="224,110 362,214 452,200 342,108"
               fill="#5284AA" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
      <path d="M54 228 Q128 110 224 108 Q320 110 394 228 L374 244 Q224 162 74 244 Z"
            fill="#659CC3" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
      <path d="M74 234 Q224 152 374 234 L366 248 Q224 170 82 248 Z"
            fill="#F3E6CC" stroke="{INK}" stroke-width="3.5" stroke-linejoin="round"/>
      <circle cx="224" cy="146" r="20" fill="#88BDDE" stroke="#F3E6CC" stroke-width="5"/>
      <circle cx="224" cy="146" r="20" fill="none" stroke="{INK}" stroke-width="3"/>
    </g>

    <!-- Cream Timber Shutters flanking the huge foggy window -->
    <rect x="86" y="250" width="24" height="122" rx="5" fill="#F3E6CC" stroke="{INK}" stroke-width="3"/>
    <rect x="338" y="250" width="24" height="122" rx="5" fill="#F3E6CC" stroke="{INK}" stroke-width="3"/>

    <!-- Arched Timber Door -->
    <path d="M244 562 L244 432 A44 44 0 0 1 332 432 L332 562 Z"
          fill="#AF7F51" stroke="{INK}" stroke-width="3.8"/>
    <path d="M254 562 L254 436 A34 34 0 0 1 322 436 L322 562 Z"
          fill="#D6A97A" stroke="{INK}" stroke-width="3"/>
    <circle cx="266" cy="488" r="6" fill="#F4CF65" stroke="{INK}" stroke-width="2.4"/>

    {_store_window_and_sign(sign_bg="#88BDDE", sign_border="#F3E6CC", awning_c1="#73A9CE", flower_blooms=("#FCE286", "#9FD3D1", "#F2A1A6"))}

    <g id="sign-window-fog" transform="translate(224,274)">
      <path d="M-92 92 L-92 -14 A92 68 0 0 1 92 -14 L92 92 Z" fill="#F2F7FA" fill-opacity="0.72"/>
      <circle cx="0" cy="18" r="56" fill="#9BD0EA" stroke="#FDF8EE" stroke-width="5" stroke-dasharray="14 6"/>
      <circle cx="-26" cy="-4" r="18" fill="#F6CF5D" stroke="{INK}" stroke-width="2.6"/>
      <g stroke="#F6CF5D" stroke-width="4" stroke-linecap="round">
        <line x1="-26" y1="-28" x2="-26" y2="-34"/>
        <line x1="-6" y1="-16" x2="-1" y2="-20"/>
        <line x1="-46" y1="-16" x2="-51" y2="-20"/>
      </g>
      <circle cx="14" cy="24" r="24" fill="#FFF6C9" stroke="{INK}" stroke-width="2.8"/>
      <circle cx="6" cy="20" r="3.2" fill="{INK}"/><circle cx="22" cy="20" r="3.2" fill="{INK}"/>
      <circle cx="1" cy="27" r="3.6" fill="#F19B9A"/><circle cx="27" cy="27" r="3.6" fill="#F19B9A"/>
      <path d="M7 29 Q14 37 21 29" fill="none" stroke="{INK}" stroke-width="2.8" stroke-linecap="round"/>
      <line x1="-94" y1="22" x2="94" y2="22" stroke="#D5A675" stroke-width="8"/>
      <line x1="0" y1="-82" x2="0" y2="92" stroke="#D5A675" stroke-width="8"/>
      <line x1="-94" y1="22" x2="94" y2="22" stroke="{INK}" stroke-width="2" stroke-opacity="0.35"/>
      <line x1="0" y1="-82" x2="0" y2="92" stroke="{INK}" stroke-width="2" stroke-opacity="0.35"/>
      <path d="M-64 -26 Q-58 -16 -64 -10 Q-70 -16 -64 -26 Z" fill="#BCE3F4" stroke="#6B9EB8" stroke-width="2"/>
      <path d="M62 -22 Q68 -12 62 -6 Q56 -12 62 -22 Z" fill="#BCE3F4" stroke="#6B9EB8" stroke-width="2"/>
      <path d="M-68 54 Q-62 64 -68 70 Q-74 64 -68 54 Z" fill="#BCE3F4" stroke="#6B9EB8" stroke-width="2"/>
    </g>"""
    return wrap_cottage_svg(inner)


LANE1_COTTAGES_SVG = {
    "puffy-stickers": cottage_puffy_stickers_svg,
    "felt-board": cottage_felt_board_svg,
    "bubble-garden": cottage_bubble_garden_svg,
    "window-fog": cottage_window_fog_svg,
}

from cottages_more_svg import MORE_COTTAGES_SVG  # noqa: E402

ALL_COTTAGES_SVG = {**LANE1_COTTAGES_SVG, **MORE_COTTAGES_SVG}
