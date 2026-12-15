"""Remaining 13 bespoke Bluey picture-book SVG2 cottages (Terrace, Market, Creek)."""
from __future__ import annotations

from cottages_svg import (
    CREAM,
    INK,
    _awning,
    _doorstep,
    _flowerbox,
    _gable_shell,
    _store_window_and_sign,
    wrap_cottage_svg,
)


def cottage_dressup_svg() -> str:
    shell = _gable_shell(
        wall_front="#FAD5C5",
        wall_side="#E5B7A3",
        roof_front="#E28D7B",
        roof_side="#C77362",
        trim="#FDF3DC",
        door_fill="#E0A588",
        door_trim="#BA7E64",
        chimney="#E89D8D",
    )
    frame = _store_window_and_sign(
        sign_bg="#FFF8EB",
        sign_border="#E5B194",
        awning_c1="#E48D88",
        flower_blooms=("#F3A1AC", "#F6D56A", "#A8D5E5"),
    )
    emblem = f"""
    <g id="sign-dressup" transform="translate(224,274)">
      <!-- Wooden mannequin stand pole -->
      <line x1="0" y1="-58" x2="0" y2="74" stroke="#B68456" stroke-width="6" stroke-linecap="round"/>
      <ellipse cx="0" cy="74" rx="26" ry="7" fill="#D5A675" stroke="{INK}" stroke-width="2.6"/>
      <circle cx="0" cy="-60" r="9" fill="#F4CF65" stroke="{INK}" stroke-width="2.6"/>
      <!-- Glamorous Layered Pink & Gold Storybook Party Dress -->
      <path d="M-28 -44 L-12 -44 L-6 -32 L6 -32 L12 -44 L28 -44 L36 -16 L22 -4 L58 58 Q0 76 -58 58 L-22 -4 L-36 -16 Z"
            fill="#F198A6" stroke="{INK}" stroke-width="3.4" stroke-linejoin="round"/>
      <path d="M-22 -4 L22 -4 L48 52 Q0 68 -48 52 Z" fill="#E37C8E"/>
      <!-- Ruffle & Buttercup Waist Ribbon -->
      <path d="M-40 34 Q-20 44 0 34 Q20 44 40 34" fill="none" stroke="#FCE5EC" stroke-width="4" stroke-linecap="round"/>
      <rect x="-24" y="-8" width="48" height="11" rx="5" fill="#F4CF65" stroke="{INK}" stroke-width="2.4"/>
      <circle cx="0" cy="-2" r="7" fill="#FFFDF4" stroke="{INK}" stroke-width="2.2"/>
      <!-- Sparkles -->
      <polygon points="-58,-18 -54,-10 -46,-8 -54,-6 -58,2 -62,-6 -70,-8 -62,-10" fill="#F4CF65" stroke="{INK}" stroke-width="1.6"/>
      <polygon points="56,-22 59,-15 66,-14 59,-12 56,-6 53,-12 46,-14 53,-15" fill="#F4CF65" stroke="{INK}" stroke-width="1.6"/>
    </g>"""
    return wrap_cottage_svg(_doorstep("#DFBA8A", "#B98E5C") + shell + frame + emblem)


def cottage_salon_svg() -> str:
    # Curved French-mansard Hair Parlour with ribbon crest & vanity mirror!
    inner = f"""
    {_doorstep("#E2BC8E", "#BB9062")}
    <!-- Walls -->
    <path d="M88 562 L88 220 Q224 148 362 220 L362 562 Z"
          fill="#F6D5DF" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
    <polygon points="362,220 432,206 432,548 362,562"
             fill="#DDADB9" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
    <rect x="82" y="216" width="16" height="348" rx="4" fill="#FDF2DC" stroke="{INK}" stroke-width="3.5"/>
    <rect x="352" y="216" width="16" height="348" rx="4" fill="#FDF2DC" stroke="{INK}" stroke-width="3.5"/>
    <!-- Side window -->
    <path d="M380 426 L380 356 A19 24 0 0 1 418 356 L418 426 Z" fill="#FDF2D6" stroke="{INK}" stroke-width="3"/>
    <path d="M385 422 L385 358 A14 19 0 0 1 413 358 L413 422 Z" fill="#F6B8C8" stroke="{INK}" stroke-width="2"/>
    {_flowerbox(374, 424, 50, ("#E888A2", "#F7D56B", "#FDF8EE"))}

    <!-- Curved Berry Mansard Roof with Bow Finial -->
    <g filter="url(#eaveShadow)">
      <polygon points="224,106 362,220 452,204 342,106"
               fill="#B2667D" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
      <path d="M56 234 Q96 106 224 104 Q352 106 392 234 L374 248 Q224 166 74 248 Z"
            fill="#CE7B94" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
      <path d="M74 240 Q224 160 374 240 L364 252 Q224 176 84 252 Z"
            fill="#FAF0D8" stroke="{INK}" stroke-width="3.5" stroke-linejoin="round"/>
      <!-- Ribbon Bow Roof Crest -->
      <path d="M224 100 C188 70 166 108 196 116 L224 106 L252 116 C282 108 260 70 224 100 Z"
            fill="#F4CF65" stroke="{INK}" stroke-width="3.2" stroke-linejoin="round"/>
      <circle cx="224" cy="104" r="9" fill="#E888A2" stroke="{INK}" stroke-width="2.8"/>
    </g>

    <!-- Door -->
    <path d="M244 562 L244 432 A44 44 0 0 1 332 432 L332 562 Z" fill="#B26E7C" stroke="{INK}" stroke-width="3.8"/>
    <path d="M254 562 L254 436 A34 34 0 0 1 322 436 L322 562 Z" fill="#DA94A2" stroke="{INK}" stroke-width="3"/>
    <circle cx="266" cy="488" r="6" fill="#F4CF65" stroke="{INK}" stroke-width="2.4"/>

    {_store_window_and_sign(sign_bg="#FFF8EB", sign_border="#E3B3BE", awning_c1="#CE7B94", flower_blooms=("#E888A2", "#F7D56B", "#C8B8E6"))}

    <!-- HUGE Sunlit Gold Vanity Mirror + Pink Brush & Bow -->
    <g id="sign-salon" transform="translate(224,274)">
      <ellipse cx="-16" cy="6" rx="46" ry="54" fill="#F4CF65" stroke="{INK}" stroke-width="3.4"/>
      <ellipse cx="-16" cy="6" rx="35" ry="43" fill="#BFE4EF" stroke="{INK}" stroke-width="2.6"/>
      <path d="M-36 -18 L-14 -30 L-28 24 L-44 24 Z" fill="#FFFFFF" opacity="0.55"/>
      <!-- Cute Hair Bow on mirror corner -->
      <path d="M-16 -44 C-38 -64 -48 -36 -28 -34 L-16 -40 L-4 -34 C16 -36 6 -64 -16 -44 Z"
            fill="#E37C98" stroke="{INK}" stroke-width="2.6"/>
      <!-- Pink Hairbrush beside mirror -->
      <g transform="translate(46,12) rotate(18)">
        <rect x="-7" y="16" width="14" height="44" rx="7" fill="#E37C98" stroke="{INK}" stroke-width="3"/>
        <ellipse cx="0" cy="-6" rx="22" ry="28" fill="#E37C98" stroke="{INK}" stroke-width="3"/>
        <ellipse cx="0" cy="-6" rx="14" ry="20" fill="#FADCE4"/>
        <circle cx="-5" cy="-14" r="2.2" fill="{INK}"/><circle cx="5" cy="-14" r="2.2" fill="{INK}"/>
        <circle cx="-6" cy="-4" r="2.2" fill="{INK}"/><circle cx="6" cy="-4" r="2.2" fill="{INK}"/>
        <circle cx="0" cy="6" r="2.2" fill="{INK}"/>
      </g>
    </g>"""
    return wrap_cottage_svg(inner)


def cottage_fairies_svg() -> str:
    # Whimsical Blossom-Petal Fairy Pavilion with glowing star wand & iridescent wings!
    inner = f"""
    {_doorstep("#DFBA8A", "#B88D5D", "#CCB8CB", "#B59EB6")}
    <polygon points="88,224 224,104 362,224 362,562 88,562"
             fill="#EAD2EB" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
    <polygon points="362,224 432,208 432,548 362,562"
             fill="#CBAECA" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
    <rect x="82" y="220" width="16" height="344" rx="4" fill="#D5B1CE" stroke="{INK}" stroke-width="3.5"/>
    <rect x="352" y="220" width="16" height="344" rx="4" fill="#D5B1CE" stroke="{INK}" stroke-width="3.5"/>
    <!-- Blossom-Petal Roof -->
    <g filter="url(#eaveShadow)">
      <polygon points="224,96 362,224 452,208 332,96"
               fill="#AE7BA7" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
      <path d="M56 238 C76 178 148 112 224 88 C300 112 372 178 392 238 Q356 254 324 234 Q292 256 260 234 Q224 256 188 234 Q156 256 124 234 Q92 254 56 238 Z"
            fill="#CC8BB6" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
      <!-- Petal vein lines -->
      <path d="M224 92 L224 228 M174 134 Q154 182 142 232 M274 134 Q294 182 306 232"
            fill="none" stroke="#F4D3E6" stroke-width="3.5" stroke-linecap="round"/>
      <!-- Glowing Fairy Star Finial -->
      <polygon points="224,52 232,70 252,72 237,84 240,104 224,94 208,104 211,84 196,72 216,70"
               fill="#F5D15A" stroke="{INK}" stroke-width="3.2"/>
    </g>
    <!-- Fairy Arch Door -->
    <path d="M244 562 L244 432 A44 44 0 0 1 332 432 L332 562 Z" fill="#9E6E94" stroke="{INK}" stroke-width="3.8"/>
    <path d="M254 562 L254 436 A34 34 0 0 1 322 436 L322 562 Z" fill="#CE9AC2" stroke="{INK}" stroke-width="3"/>
    <circle cx="266" cy="488" r="6" fill="#F4CF65" stroke="{INK}" stroke-width="2.4"/>

    {_store_window_and_sign(sign_bg="#FAF0FB", sign_border="#D5A6CE", awning_c1="#C58BB8", flower_blooms=("#E5A2CD", "#F6D56A", "#9ED9CE"))}

    <!-- HUGE Shimmering Fairy Wings & Golden Star Wand -->
    <g id="sign-fairies" transform="translate(224,274)">
      <!-- Upper & Lower Translucent Pastel Wings -->
      <path d="M0 10 C-36 -48 -84 -42 -78 2 C-74 34 -34 30 0 16 Z" fill="#B5E0E6" stroke="{INK}" stroke-width="3.2"/>
      <path d="M0 10 C36 -48 84 -42 78 2 C74 34 34 30 0 16 Z" fill="#B5E0E6" stroke="{INK}" stroke-width="3.2"/>
      <path d="M0 16 C-28 24 -64 46 -50 68 C-34 86 -8 56 0 24 Z" fill="#E3B6E4" stroke="{INK}" stroke-width="3.2"/>
      <path d="M0 16 C28 24 64 46 50 68 C34 86 8 56 0 24 Z" fill="#E3B6E4" stroke="{INK}" stroke-width="3.2"/>
      <!-- Wing sparkles -->
      <circle cx="-46" cy="-10" r="6" fill="#FFFDF4"/>
      <circle cx="46" cy="-10" r="6" fill="#FFFDF4"/>
      <!-- Diagonal Golden Star Magic Wand -->
      <g transform="translate(8,8) rotate(24)">
        <rect x="-5" y="-12" width="10" height="72" rx="5" fill="#F19AA8" stroke="{INK}" stroke-width="2.6"/>
        <polygon points="0,-46 9,-24 32,-22 14,-8 18,14 0,3 -18,14 -14,-8 -32,-22 -9,-24"
                 fill="#F5D15A" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>
        <circle cx="0" cy="-16" r="7" fill="#FFFDF4"/>
      </g>
    </g>"""
    return wrap_cottage_svg(inner)


def cottage_coloring_svg() -> str:
    shell = _gable_shell(
        wall_front="#FCE7AE",
        wall_side="#E5CA88",
        roof_front="#E9B852",
        roof_side="#CE9C3C",
        trim="#FDF5DE",
        door_fill="#DF9C6D",
        door_trim="#B6764C",
        chimney="#E89D88",
    )
    frame = _store_window_and_sign(
        sign_bg="#FFFDF3",
        sign_border="#DFB164",
        awning_c1="#74B3E0",
        flower_blooms=("#E67D84", "#74B3E0", "#F4CF65"),
    )
    # Huge Wooden Art Easel with Rainbow Painting & Chunky Crayons!
    emblem = f"""
    <g id="sign-coloring" transform="translate(224,274)">
      <!-- Easel Tripod Legs -->
      <line x1="0" y1="-60" x2="-46" y2="78" stroke="#BA8856" stroke-width="7" stroke-linecap="round"/>
      <line x1="0" y1="-60" x2="46" y2="78" stroke="#BA8856" stroke-width="7" stroke-linecap="round"/>
      <!-- Canvas Board -->
      <rect x="-56" y="-44" width="112" height="88" rx="8" fill="#FFFFFF" stroke="{INK}" stroke-width="3.4"/>
      <!-- Bright Rainbow & Sun Painting on Canvas -->
      <path d="M-38 22 A38 34 0 0 1 38 22" fill="none" stroke="#E57A7E" stroke-width="9" stroke-linecap="round"/>
      <path d="M-28 22 A28 24 0 0 1 28 22" fill="none" stroke="#F4CF65" stroke-width="8" stroke-linecap="round"/>
      <path d="M-18 22 A18 15 0 0 1 18 22" fill="none" stroke="#74B3E0" stroke-width="7" stroke-linecap="round"/>
      <circle cx="32" cy="-22" r="10" fill="#F4CF65" stroke="{INK}" stroke-width="2"/>
      <!-- Easel Ledge -->
      <rect x="-64" y="40" width="128" height="11" rx="4" fill="#D5A36E" stroke="{INK}" stroke-width="3"/>
      <!-- Two Chunky Crayons Leaning Up Front -->
      <g transform="translate(-58,20) rotate(-18)">
        <rect x="-8" y="-22" width="16" height="58" rx="3" fill="#E37C82" stroke="{INK}" stroke-width="2.6"/>
        <polygon points="-8,-22 0,-38 8,-22" fill="#E37C82" stroke="{INK}" stroke-width="2.6"/>
        <rect x="-8" y="-6" width="16" height="22" fill="#FDF3DC" stroke="{INK}" stroke-width="2"/>
      </g>
      <g transform="translate(60,22) rotate(16)">
        <rect x="-8" y="-22" width="16" height="58" rx="3" fill="#6BAAD6" stroke="{INK}" stroke-width="2.6"/>
        <polygon points="-8,-22 0,-38 8,-22" fill="#6BAAD6" stroke="{INK}" stroke-width="2.6"/>
        <rect x="-8" y="-6" width="16" height="22" fill="#FDF3DC" stroke="{INK}" stroke-width="2"/>
      </g>
    </g>"""
    return wrap_cottage_svg(_doorstep("#DFBA8A", "#B98E5C") + shell + frame + emblem)


def cottage_tidy_svg() -> str:
    shell = _gable_shell(
        wall_front="#EED5B4",
        wall_side="#D2B289",
        roof_front="#BD8D5D",
        roof_side="#9E7147",
        trim="#FAF2E2",
        door_fill="#7CB3A5",
        door_trim="#598E81",
        chimney="#C88B6E",
    )
    frame = _store_window_and_sign(
        sign_bg="#F6EDE0",
        sign_border="#B98758",
        awning_c1="#8E9ED6",
        flower_blooms=("#F4CF65", "#8E9ED6", "#E2857E"),
    )
    # Huge Open Cardboard Toy Box with Cute Teddy Bear & Colorful Blocks/Books!
    emblem = f"""
    <g id="sign-tidy" transform="translate(224,274)">
      <!-- Cute Teddy Bear inside the open box -->
      <circle cx="-30" cy="-28" r="14" fill="#C99364" stroke="{INK}" stroke-width="3"/>
      <circle cx="14" cy="-28" r="14" fill="#C99364" stroke="{INK}" stroke-width="3"/>
      <circle cx="-8" cy="-12" r="28" fill="#D59F6F" stroke="{INK}" stroke-width="3.2"/>
      <ellipse cx="-8" cy="-4" rx="14" ry="10" fill="#F7E4C8"/>
      <circle cx="-17" cy="-15" r="3.2" fill="{INK}"/><circle cx="1" cy="-15" r="3.2" fill="{INK}"/>
      <ellipse cx="-8" cy="-8" rx="5" ry="3.5" fill="{INK}"/>
      <!-- Colorful Stacked Books on right inside box -->
      <rect x="26" y="-28" width="18" height="54" rx="3" transform="rotate(8 35 -1)" fill="#74B3E0" stroke="{INK}" stroke-width="2.6"/>
      <rect x="44" y="-34" width="16" height="58" rx="3" transform="rotate(14 52 -5)" fill="#E2857E" stroke="{INK}" stroke-width="2.6"/>
      <!-- Open Kraft Toy Box Front & Side Flaps -->
      <polygon points="-66,12 4,24 4,76 -66,62" fill="#DFB077" stroke="{INK}" stroke-width="3.4" stroke-linejoin="round"/>
      <polygon points="4,24 66,8 66,58 4,76" fill="#C4915A" stroke="{INK}" stroke-width="3.4" stroke-linejoin="round"/>
      <polygon points="-66,12 4,24 -12,44 -82,30" fill="#F2CB96" stroke="{INK}" stroke-width="3.2" stroke-linejoin="round"/>
      <polygon points="4,24 66,8 82,24 20,42" fill="#ECC088" stroke="{INK}" stroke-width="3.2" stroke-linejoin="round"/>
      <!-- Star Toy Block resting on front -->
      <circle cx="-30" cy="46" r="11" fill="#F4CF65" stroke="{INK}" stroke-width="2.4"/>
    </g>"""
    return wrap_cottage_svg(_doorstep("#DFBA8A", "#B98E5C") + shell + frame + emblem)


def cottage_bakery_svg() -> str:
    shell = _gable_shell(
        wall_front="#FCE2BE",
        wall_side="#E5BE8F",
        roof_front="#E49664",
        roof_side="#C7794B",
        trim="#FFF6E2",
        door_fill="#DF9C88",
        door_trim="#B87664",
        chimney="#DE846E",
    )
    frame = _store_window_and_sign(
        sign_bg="#FFF7EB",
        sign_border="#E5986D",
        awning_c1="#DF7E84",
        flower_blooms=("#F39DA9", "#F7D96D", "#A9D5BE"),
    )
    # Huge Frosted Cherry Cupcake inside arched bakery window!
    emblem = f"""
    <g id="sign-bakery" transform="translate(224,274)">
      <polygon points="-48,14 48,14 34,70 -34,70" fill="#E89D58" stroke="{INK}" stroke-width="3.4" stroke-linejoin="round"/>
      <line x1="-22" y1="16" x2="-16" y2="68" stroke="{INK}" stroke-width="2.8"/>
      <line x1="0" y1="16" x2="0" y2="68" stroke="{INK}" stroke-width="2.8"/>
      <line x1="22" y1="16" x2="16" y2="68" stroke="{INK}" stroke-width="2.8"/>
      <path d="M-58 14 C-62 -10 -44 -26 -28 -26 C-32 -46 -8 -58 0 -56 C12 -58 34 -44 30 -26 C46 -26 64 -10 58 14 Q28 24 0 16 Q-28 24 -58 14 Z"
            fill="#F3A2B3" stroke="{INK}" stroke-width="3.4" stroke-linejoin="round"/>
      <path d="M-38 -8 Q0 -26 38 -6" fill="none" stroke="#FCE0E7" stroke-width="6" stroke-linecap="round"/>
      <rect x="-28" y="-2" width="10" height="5" rx="2.5" transform="rotate(-20 -28 -2)" fill="#F4CF65"/>
      <rect x="18" y="-6" width="10" height="5" rx="2.5" transform="rotate(24 18 -6)" fill="#8ACBC4"/>
      <path d="M4 -66 Q16 -84 28 -80" fill="none" stroke="#6E9A69" stroke-width="4" stroke-linecap="round"/>
      <circle cx="0" cy="-58" r="15" fill="#D85B68" stroke="{INK}" stroke-width="3"/>
      <circle cx="-5" cy="-62" r="4" fill="#F9CDD2"/>
    </g>"""
    return wrap_cottage_svg(_doorstep("#DFBA8A", "#B98E5C") + shell + frame + emblem)


def cottage_icecream_svg() -> str:
    # Breezy Striped Seaside Ice-Cream Kiosk Cottage with scalloped canopy!
    inner = f"""
    {_doorstep("#E5C498", "#C19868")}
    <polygon points="88,224 224,116 362,224 362,562 88,562"
             fill="#D9EFFA" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
    <polygon points="362,224 432,208 432,548 362,562"
             fill="#A8D4EA" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
    <!-- Pastel vertical beach-parlor stripes -->
    <g fill="#BFE2F4">
      <rect x="114" y="230" width="24" height="330"/><rect x="166" y="230" width="24" height="330"/>
      <rect x="218" y="230" width="24" height="330"/><rect x="270" y="230" width="24" height="330"/>
      <rect x="322" y="230" width="24" height="330"/>
    </g>
    <rect x="82" y="220" width="16" height="344" rx="4" fill="#FAF2E2" stroke="{INK}" stroke-width="3.5"/>
    <rect x="352" y="220" width="16" height="344" rx="4" fill="#FAF2E2" stroke="{INK}" stroke-width="3.5"/>
    <!-- Side window -->
    <path d="M380 426 L380 356 A19 24 0 0 1 418 356 L418 426 Z" fill="#FDF2D6" stroke="{INK}" stroke-width="3"/>
    <path d="M385 422 L385 358 A14 19 0 0 1 413 358 L413 422 Z" fill="#9FD6CD" stroke="{INK}" stroke-width="2"/>
    {_flowerbox(374, 424, 50, ("#F3A2B3", "#A4DED4", "#F4CF65"))}

    <!-- Scalloped Coastal Parlor Roof with Giant Scoop Finial -->
    <g filter="url(#eaveShadow)">
      <polygon points="224,112 362,224 452,208 332,112" fill="#5D9CC2" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
      <path d="M56 238 L224 104 L392 238 Q356 254 324 234 Q292 256 260 234 Q224 256 188 234 Q156 256 124 234 Q92 254 56 238 Z"
            fill="#74B3E0" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
      <circle cx="224" cy="84" r="20" fill="#F3A6B8" stroke="{INK}" stroke-width="3.4"/>
      <circle cx="224" cy="64" r="7" fill="#D85B68" stroke="{INK}" stroke-width="2.4"/>
    </g>

    <path d="M244 562 L244 432 A44 44 0 0 1 332 432 L332 562 Z" fill="#6EA9CB" stroke="{INK}" stroke-width="3.8"/>
    <path d="M254 562 L254 436 A34 34 0 0 1 322 436 L322 562 Z" fill="#9BC9E3" stroke="{INK}" stroke-width="3"/>
    <circle cx="266" cy="488" r="6" fill="#F4CF65" stroke="{INK}" stroke-width="2.4"/>

    {_store_window_and_sign(sign_bg="#FFF9EC", sign_border="#74B3E0", awning_c1="#74B3E0", flower_blooms=("#F3A2B3", "#A4DED4", "#F4CF65"))}

    <!-- HUGE Double-Scoop Mint & Strawberry Waffle Cone -->
    <g id="sign-icecream" transform="translate(224,274)">
      <!-- Waffle Cone -->
      <polygon points="-32,4 32,4 0,76" fill="#DFAA68" stroke="{INK}" stroke-width="3.4" stroke-linejoin="round"/>
      <line x1="-18" y1="14" x2="10" y2="54" stroke="{INK}" stroke-width="2.2" stroke-opacity="0.4"/>
      <line x1="18" y1="14" x2="-10" y2="54" stroke="{INK}" stroke-width="2.2" stroke-opacity="0.4"/>
      <!-- Mint Scoop -->
      <circle cx="0" cy="-8" r="34" fill="#97D6C8" stroke="{INK}" stroke-width="3.4"/>
      <!-- Strawberry Top Scoop -->
      <circle cx="0" cy="-40" r="28" fill="#F4A3B4" stroke="{INK}" stroke-width="3.4"/>
      <circle cx="-10" cy="-48" r="5" fill="#FDE0E7"/>
      <!-- Cherry + Wafer Stick -->
      <rect x="14" y="-76" width="11" height="36" rx="4" transform="rotate(24 19 -58)" fill="#E2B275" stroke="{INK}" stroke-width="2.6"/>
      <circle cx="-2" cy="-68" r="10" fill="#D85B68" stroke="{INK}" stroke-width="2.8"/>
    </g>"""
    return wrap_cottage_svg(inner)


def cottage_pizza_svg() -> str:
    shell = _gable_shell(
        wall_front="#F6CFB8",
        wall_side="#DDA98D",
        roof_front="#D6796E",
        roof_side="#B85F55",
        trim="#F7E7CA",
        door_fill="#C98A5D",
        door_trim="#9F6842",
        chimney="#CA6E63",
    )
    frame = _store_window_and_sign(
        sign_bg="#FFF8E6",
        sign_border="#D6796E",
        awning_c1="#6FA275",
        flower_blooms=("#E07773", "#F4CF65", "#76A874"),
    )
    # Huge Cheesy Pepperoni & Basil Pizza Slice!
    emblem = f"""
    <g id="sign-pizza" transform="translate(224,274)">
      <g transform="rotate(-14)">
        <!-- Thick Golden Crust -->
        <path d="M-56 -36 Q0 -58 56 -36 L60 -18 Q0 -38 -60 -18 Z" fill="#D58E58" stroke="{INK}" stroke-width="3.4" stroke-linejoin="round"/>
        <!-- Cheesy Triangle -->
        <polygon points="-56,-20 56,-20 0,72" fill="#F6CF5D" stroke="{INK}" stroke-width="3.4" stroke-linejoin="round"/>
        <!-- Pepperonis -->
        <circle cx="-18" cy="-4" r="10" fill="#CD5B62" stroke="{INK}" stroke-width="2.4"/>
        <circle cx="20" cy="0" r="10" fill="#CD5B62" stroke="{INK}" stroke-width="2.4"/>
        <circle cx="0" cy="30" r="9.5" fill="#CD5B62" stroke="{INK}" stroke-width="2.4"/>
        <!-- Basil Leaves -->
        <ellipse cx="4" cy="-6" rx="8" ry="4.5" transform="rotate(-24 4 -6)" fill="#6C9E69" stroke="{INK}" stroke-width="2"/>
        <ellipse cx="-14" cy="22" rx="7" ry="4" transform="rotate(20 -14 22)" fill="#6C9E69" stroke="{INK}" stroke-width="2"/>
      </g>
    </g>"""
    return wrap_cottage_svg(_doorstep("#DFBA8A", "#B98E5C") + shell + frame + emblem)


def cottage_potionlab_svg() -> str:
    # Whimsical Curved Wizard/Apothecary Spire Cottage with Crescent Moon & Glowing Potion Flask!
    inner = f"""
    {_doorstep("#CBB6CB", "#A38CA6")}
    <polygon points="88,228 224,104 362,228 362,562 88,562"
             fill="#C8D0EC" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
    <polygon points="362,228 432,212 432,548 362,562"
             fill="#A2ADD4" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
    <rect x="82" y="224" width="16" height="340" rx="4" fill="#929ECE" stroke="{INK}" stroke-width="3.5"/>
    <rect x="352" y="224" width="16" height="340" rx="4" fill="#929ECE" stroke="{INK}" stroke-width="3.5"/>
    <!-- Curved Fairy-Wizard Spire Roof -->
    <g filter="url(#eaveShadow)">
      <polygon points="224,78 362,228 452,210 320,90" fill="#6B79B2" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
      <path d="M56 242 Q144 164 224 58 Q304 164 392 242 Q224 214 56 242 Z"
            fill="#8190CB" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
      <path d="M74 238 Q224 212 374 238 L374 252 Q224 226 74 252 Z"
            fill="#F4CF65" stroke="{INK}" stroke-width="3.2"/>
      <!-- Crescent Moon & Star Emblem on Spire -->
      <path d="M214 128 A20 20 0 1 0 242 156 A15 15 0 1 1 214 128 Z" fill="#F4CF65" stroke="{INK}" stroke-width="2.4"/>
      <circle cx="242" cy="126" r="5" fill="#FFFDF4"/>
    </g>

    <path d="M244 562 L244 432 A44 44 0 0 1 332 432 L332 562 Z" fill="#7380B2" stroke="{INK}" stroke-width="3.8"/>
    <path d="M254 562 L254 436 A34 34 0 0 1 322 436 L322 562 Z" fill="#9BA6D4" stroke="{INK}" stroke-width="3"/>
    <circle cx="266" cy="488" r="6" fill="#F4CF65" stroke="{INK}" stroke-width="2.4"/>

    {_store_window_and_sign(sign_bg="#64709E", sign_border="#C9D0EB", awning_c1="#8E9ED6", flower_blooms=("#CE9BE2", "#92DCD2", "#F4CF65"))}

    <!-- HUGE Glowing Potion Flask inside Twilight Window -->
    <g id="sign-potionlab" transform="translate(224,274)">
      <rect x="-14" y="-56" width="28" height="18" rx="4" fill="#C99668" stroke="{INK}" stroke-width="3"/>
      <path d="M-18 -38 L18 -38 L18 -14 C46 -2 56 32 44 54 C36 68 20 74 0 74 C-20 74 -36 68 -44 54 C-56 32 -46 -2 -18 -14 Z"
            fill="#DDF4F1" stroke="{INK}" stroke-width="3.4" stroke-linejoin="round"/>
      <path d="M-40 24 C-16 14 14 32 40 20 C46 38 40 54 32 60 C22 68 10 70 0 70 C-12 70 -24 68 -32 60 C-42 52 -44 38 -40 24 Z"
            fill="#8EDAC8"/>
      <circle cx="-12" cy="42" r="7" fill="#F4A2CA" stroke="{INK}" stroke-width="2"/>
      <circle cx="14" cy="48" r="9" fill="#E397D6" stroke="{INK}" stroke-width="2"/>
      <path d="M-24 6 Q-32 28 -26 46" fill="none" stroke="#FFFFFF" stroke-width="5" stroke-linecap="round" opacity="0.82"/>
      <polygon points="48,-36 53,-26 64,-24 53,-22 48,-12 43,-22 32,-24 43,-26" fill="#F4CF65" stroke="{INK}" stroke-width="2"/>
    </g>"""
    return wrap_cottage_svg(inner)


def cottage_petvet_svg() -> str:
    shell = _gable_shell(
        wall_front="#D6EFE6",
        wall_side="#AFD6C9",
        roof_front="#72B0A2",
        roof_side="#599185",
        trim="#FDF7E8",
        door_fill="#D7A773",
        door_trim="#B58352",
        chimney="#E2968E",
    )
    frame = _store_window_and_sign(
        sign_bg="#FFF9EC",
        sign_border="#7BB6A8",
        awning_c1="#72B0A2",
        flower_blooms=("#E2857E", "#F4CF65", "#99D2C8"),
    )
    # Huge Cute Floppy Puppy + Red Heart Clinic Badge!
    emblem = f"""
    <g id="sign-petvet" transform="translate(224,274)">
      <ellipse cx="-48" cy="14" rx="20" ry="38" transform="rotate(14 -48 14)" fill="#B67C52" stroke="{INK}" stroke-width="3.2"/>
      <ellipse cx="48" cy="14" rx="20" ry="38" transform="rotate(-14 48 14)" fill="#B67C52" stroke="{INK}" stroke-width="3.2"/>
      <ellipse cx="0" cy="4" rx="54" ry="48" fill="#E6B684" stroke="{INK}" stroke-width="3.4"/>
      <ellipse cx="0" cy="24" rx="30" ry="20" fill="#FDF2D8"/>
      <ellipse cx="-20" cy="-2" rx="6.5" ry="8.5" fill="#2E4057"/><ellipse cx="20" cy="-2" rx="6.5" ry="8.5" fill="#2E4057"/>
      <circle cx="-22" cy="-5" r="2.5" fill="{CREAM}"/><circle cx="18" cy="-5" r="2.5" fill="{CREAM}"/>
      <ellipse cx="0" cy="16" rx="8" ry="5.5" fill="{INK}"/>
      <path d="M-10 26 Q0 35 10 26" fill="none" stroke="{INK}" stroke-width="3.2" stroke-linecap="round"/>
      <!-- White Nurse Cap with Red Cross/Heart -->
      <path d="M-26 -38 L-18 -60 L18 -60 L26 -38 Z" fill="#FFFFFF" stroke="{INK}" stroke-width="3"/>
      <rect x="-4" y="-54" width="8" height="14" rx="2" fill="#D85B68"/>
      <rect x="-7" y="-51" width="14" height="8" rx="2" fill="#D85B68"/>
      <!-- Coral Heart Clinic Badge at bottom right -->
      <circle cx="52" cy="42" r="22" fill="#FDF8EE" stroke="{INK}" stroke-width="3"/>
      <rect x="48" y="30" width="8" height="24" rx="2" fill="#D85B68"/>
      <rect x="40" y="38" width="24" height="8" rx="2" fill="#D85B68"/>
    </g>"""
    return wrap_cottage_svg(_doorstep("#DFBA8A", "#B98E5C") + shell + frame + emblem)


def cottage_garden_svg() -> str:
    shell = _gable_shell(
        wall_front="#D2E8C8",
        wall_side="#ACC9A0",
        roof_front="#79AA79",
        roof_side="#5F8D60",
        trim="#F4E6C8",
        door_fill="#C99768",
        door_trim="#9E6F46",
        chimney="#B38967",
    )
    frame = _store_window_and_sign(
        sign_bg="#FAF6E4",
        sign_border="#8BB88E",
        awning_c1="#79AA79",
        flower_blooms=("#F4CF65", "#E88B84", "#84BFE0"),
    )
    # Huge Smiling Potted Sunflower + Sky-Blue Watering Can!
    emblem = f"""
    <g id="sign-garden" transform="translate(224,274)">
      <!-- Sunflower Stem & Leaves -->
      <path d="M-22 -4 L-22 44" stroke="#689662" stroke-width="8" stroke-linecap="round"/>
      <ellipse cx="-40" cy="20" rx="16" ry="8" transform="rotate(-24 -40 20)" fill="#7EB374" stroke="{INK}" stroke-width="2.6"/>
      <!-- Terracotta Flower Pot -->
      <polygon points="-46,34 2,34 -4,72 -40,72" fill="#D68068" stroke="{INK}" stroke-width="3.2" stroke-linejoin="round"/>
      <rect x="-50" y="26" width="56" height="11" rx="4" fill="#E3927A" stroke="{INK}" stroke-width="3"/>
      <!-- Bright Sunflower Petals & Smiling Face -->
      <g transform="translate(-22,-24)">
        <circle cx="0" cy="-24" r="10" fill="#F4CF65" stroke="{INK}" stroke-width="2.4"/>
        <circle cx="18" cy="-16" r="10" fill="#F4CF65" stroke="{INK}" stroke-width="2.4"/>
        <circle cx="24" cy="2" r="10" fill="#F4CF65" stroke="{INK}" stroke-width="2.4"/>
        <circle cx="16" cy="19" r="10" fill="#F4CF65" stroke="{INK}" stroke-width="2.4"/>
        <circle cx="-16" cy="19" r="10" fill="#F4CF65" stroke="{INK}" stroke-width="2.4"/>
        <circle cx="-24" cy="2" r="10" fill="#F4CF65" stroke="{INK}" stroke-width="2.4"/>
        <circle cx="-18" cy="-16" r="10" fill="#F4CF65" stroke="{INK}" stroke-width="2.4"/>
        <circle cx="0" cy="0" r="20" fill="#A67452" stroke="{INK}" stroke-width="3"/>
        <circle cx="-6" cy="-3" r="2.6" fill="#FFF7DF"/><circle cx="6" cy="-3" r="2.6" fill="#FFF7DF"/>
        <path d="M-6 6 Q0 12 6 6" fill="none" stroke="#FFF7DF" stroke-width="2.6" stroke-linecap="round"/>
      </g>
      <!-- Cheerful Sky-Blue Watering Can -->
      <g transform="translate(42,26)">
        <path d="M-24 2 L-46 -22" stroke="#74B3E0" stroke-width="9" stroke-linecap="round"/>
        <ellipse cx="-48" cy="-24" rx="7" ry="10" transform="rotate(-40 -48 -24)" fill="#F4CF65" stroke="{INK}" stroke-width="2.4"/>
        <path d="M16 -24 C38 -24 38 14 16 14" fill="none" stroke="#5B95C0" stroke-width="7" stroke-linecap="round"/>
        <rect x="-24" y="-20" width="44" height="44" rx="10" fill="#74B3E0" stroke="{INK}" stroke-width="3.2"/>
      </g>
    </g>"""
    return wrap_cottage_svg(_doorstep("#DFBA8A", "#B98E5C") + shell + frame + emblem)


def cottage_aquarium_svg() -> str:
    # Coastal Reef Pavilion with Scalloped Wave Roof & Huge Brass Clownfish Porthole!
    inner = f"""
    {_doorstep("#DFC39B", "#B7966B", "#9FC3BE", "#84ABA7")}
    <path d="M88 562 L88 222 Q224 148 362 222 L362 562 Z"
          fill="#BCE6E2" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
    <polygon points="362,222 432,208 432,548 362,562"
             fill="#92C7C3" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
    <rect x="82" y="218" width="16" height="346" rx="4" fill="#F4E2C2" stroke="{INK}" stroke-width="3.5"/>
    <rect x="352" y="218" width="16" height="346" rx="4" fill="#F4E2C2" stroke="{INK}" stroke-width="3.5"/>

    <!-- Wave-Crest Roof -->
    <g filter="url(#eaveShadow)">
      <polygon points="224,104 362,222 452,206 338,104" fill="#59989A" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
      <path d="M56 238 Q112 106 224 104 Q336 106 392 238 Q356 254 324 234 Q292 256 260 234 Q224 256 188 234 Q156 256 124 234 Q92 254 56 238 Z"
            fill="#6FB3B4" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
      <circle cx="224" cy="84" r="14" fill="#E39782" stroke="{INK}" stroke-width="3"/>
    </g>

    <path d="M244 562 L244 432 A44 44 0 0 1 332 432 L332 562 Z" fill="#5D9A9B" stroke="{INK}" stroke-width="3.8"/>
    <path d="M254 562 L254 436 A34 34 0 0 1 322 436 L322 562 Z" fill="#88C3C4" stroke="{INK}" stroke-width="3"/>
    <circle cx="266" cy="488" r="6" fill="#F4CF65" stroke="{INK}" stroke-width="2.4"/>

    {_store_window_and_sign(sign_bg="#6CB5CB", sign_border="#DFB273", awning_c1="#E49684", flower_blooms=("#E6928A", "#98D9D0", "#F4CF65"))}

    <!-- HUGE Clownfish & Coral Reef inside Aquarium Window -->
    <g id="sign-aquarium" transform="translate(224,274)">
      <!-- Seaweed & Coral -->
      <path d="M-66 86 Q-74 44 -60 12" fill="none" stroke="#629F7C" stroke-width="11" stroke-linecap="round"/>
      <path d="M62 86 Q72 48 58 20" fill="none" stroke="#E2858B" stroke-width="10" stroke-linecap="round"/>
      <!-- Clownfish Body + Tail + White Stripes -->
      <polygon points="-58,12 -32,-6 -32,30" fill="#E9864C" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>
      <ellipse cx="4" cy="12" rx="44" ry="29" fill="#F29456" stroke="{INK}" stroke-width="3.4"/>
      <path d="M-14 -14 Q-4 12 -14 38 L-2 39 Q8 12 -2 -14 Z" fill="#FFFDF4" stroke="{INK}" stroke-width="2.4"/>
      <path d="M12 -15 Q22 12 12 39 L24 37 Q32 12 24 -13 Z" fill="#FFFDF4" stroke="{INK}" stroke-width="2.4"/>
      <circle cx="32" cy="6" r="5" fill="#2E4057"/>
      <circle cx="30" cy="4" r="1.8" fill="#FFFDF4"/>
      <!-- Water Bubbles -->
      <circle cx="56" cy="-24" r="9" fill="#CBEFF6" stroke="#FFFFFF" stroke-width="2.2"/>
      <circle cx="44" cy="-42" r="6" fill="#CBEFF6" stroke="#FFFFFF" stroke-width="2"/>
    </g>"""
    return wrap_cottage_svg(inner)


def cottage_spa_svg() -> str:
    shell = _gable_shell(
        wall_front="#CFEAFA",
        wall_side="#A6D0EA",
        roof_front="#78B4DC",
        roof_side="#5E98BF",
        trim="#FDF7EB",
        door_fill="#9ECAE6",
        door_trim="#6EA2C6",
        chimney="#94C1DF",
    )
    frame = _store_window_and_sign(
        sign_bg="#E8F6FC",
        sign_border="#8BBFE0",
        awning_c1="#78B4DC",
        flower_blooms=("#F4CF65", "#A7D9EE", "#F3A2B3"),
    )
    # Huge Happy Yellow Rubber Ducky Splashing in Bubbly Bath!
    emblem = f"""
    <g id="sign-spa" transform="translate(224,274)">
      <!-- Fluffy White Soap Suds & Bath Tub -->
      <circle cx="-46" cy="14" r="20" fill="#FFFFFF" stroke="#B7DCEB" stroke-width="2.6"/>
      <circle cx="-18" cy="18" r="22" fill="#FFFFFF" stroke="#B7DCEB" stroke-width="2.6"/>
      <circle cx="18" cy="18" r="22" fill="#FFFFFF" stroke="#B7DCEB" stroke-width="2.6"/>
      <circle cx="46" cy="14" r="20" fill="#FFFFFF" stroke="#B7DCEB" stroke-width="2.6"/>
      <path d="M-66 26 L66 26 C62 66 36 74 0 74 C-36 74 -62 66 -66 26 Z"
            fill="#83C4DE" stroke="{INK}" stroke-width="3.4" stroke-linejoin="round"/>
      <rect x="-72" y="18" width="144" height="12" rx="6" fill="#FDF8EE" stroke="{INK}" stroke-width="3"/>
      <!-- Plump Golden Rubber Ducky sitting in suds -->
      <ellipse cx="4" cy="4" rx="34" ry="24" fill="#F5CF58" stroke="{INK}" stroke-width="3.2"/>
      <circle cx="-14" cy="-26" r="22" fill="#F5CF58" stroke="{INK}" stroke-width="3.2"/>
      <ellipse cx="8" cy="4" rx="16" ry="10" fill="#FBE58C" stroke="{INK}" stroke-width="2.2"/>
      <ellipse cx="-38" cy="-24" rx="12" ry="7" fill="#EA8E56" stroke="{INK}" stroke-width="2.6"/>
      <circle cx="-20" cy="-31" r="4" fill="#2E4057"/><circle cx="-21" cy="-33" r="1.5" fill="#FFFDF4"/>
      <!-- Floating Bubbles -->
      <circle cx="52" cy="-34" r="13" fill="#D5F1FA" stroke="#7EBCD6" stroke-width="2.6"/>
      <circle cx="32" cy="-52" r="8" fill="#D5F1FA" stroke="#7EBCD6" stroke-width="2.2"/>
    </g>"""
    return wrap_cottage_svg(_doorstep("#DFBA8A", "#B98E5C") + shell + frame + emblem)


MORE_COTTAGES_SVG = {
    "dressup": cottage_dressup_svg,
    "salon": cottage_salon_svg,
    "fairies": cottage_fairies_svg,
    "coloring": cottage_coloring_svg,
    "tidy": cottage_tidy_svg,
    "bakery": cottage_bakery_svg,
    "icecream": cottage_icecream_svg,
    "pizza": cottage_pizza_svg,
    "potionlab": cottage_potionlab_svg,
    "petvet": cottage_petvet_svg,
    "garden": cottage_garden_svg,
    "aquarium": cottage_aquarium_svg,
    "spa": cottage_spa_svg,
}
