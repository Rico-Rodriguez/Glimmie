"""SVG2 builders for all 48 crisp 4x Retina (512x512 RGBA) stacked cut-felt appliqué pieces.

Zero dark outer cartoon outlines (distinct from vinyl puffy stickers!):
- Layered matte felt planes with subtle 1.5mm inner ply shadows (`#plyInner`)
- Hand-sewn cream, gold, rose, and tonal running/blanket embroidery stitches
- Embroidered story-cocoa eyes (#4A3832) & rosy wool felt cheeks
- Clean 34px margin inside 512x512 so `apply_fuzzy_felt_cutout` adds protruding wool micro-fibers cleanly.
"""
from __future__ import annotations

STITCH_CREAM = 'fill="none" stroke="#FAF2E2" stroke-width="5.5" stroke-dasharray="14 11" stroke-linecap="round"'
STITCH_GOLD = 'fill="none" stroke="#F4CF65" stroke-width="5.0" stroke-dasharray="13 10" stroke-linecap="round"'
STITCH_ROSE = 'fill="none" stroke="#E88FA5" stroke-width="5.0" stroke-dasharray="13 10" stroke-linecap="round"'
STITCH_OAT = 'fill="none" stroke="#E8D8BC" stroke-width="5.0" stroke-dasharray="12 10" stroke-linecap="round"'
STITCH_SAGE = 'fill="none" stroke="#C6E4BE" stroke-width="5.0" stroke-dasharray="12 10" stroke-linecap="round"'
PLY = 'filter="url(#plyInner)"'


def wrap_piece_svg(inner: str) -> str:
    return f"""<!DOCTYPE html>
<html><head><meta charset="utf-8"><style>
html, body {{ margin:0; padding:0; width:512px; height:512px; overflow:hidden; background:transparent; }}
svg {{ display:block; width:512px; height:512px; }}
</style></head><body>
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512">
  <defs>
    <!-- Soft matte 1.5mm inner cloth ply shadow between stacked felt patches -->
    <filter id="plyInner" x="-12%" y="-12%" width="124%" height="124%">
      <feDropShadow dx="0" dy="3.5" stdDeviation="2.6" flood-color="#58433B" flood-opacity="0.22"/>
    </filter>
  </defs>
  {inner}
</svg></body></html>"""


def cute_face(cx: float, cy: float, eye_dx: float = 34, eye_r: float = 9.5, cheek_dy: float = 18, smile_w: float = 18) -> str:
    return f"""
      <circle cx="{cx - eye_dx}" cy="{cy}" r="{eye_r}" fill="#4A3832"/>
      <circle cx="{cx + eye_dx}" cy="{cy}" r="{eye_r}" fill="#4A3832"/>
      <circle cx="{cx - eye_dx - 2.6}" cy="{cy - 3.0}" r="{max(2.6, eye_r * 0.34)}" fill="#FAF2E2"/>
      <circle cx="{cx + eye_dx - 2.6}" cy="{cy - 3.0}" r="{max(2.6, eye_r * 0.34)}" fill="#FAF2E2"/>
      <ellipse cx="{cx - eye_dx - 10}" cy="{cy + cheek_dy}" rx="{eye_r * 1.45}" ry="{eye_r * 0.85}" fill="#EA9BA7" opacity="0.82"/>
      <ellipse cx="{cx + eye_dx + 10}" cy="{cy + cheek_dy}" rx="{eye_r * 1.45}" ry="{eye_r * 0.85}" fill="#EA9BA7" opacity="0.82"/>
      <path d="M{cx - smile_w} {cy + cheek_dy * 0.72} Q{cx} {cy + cheek_dy * 1.65} {cx + smile_w} {cy + cheek_dy * 0.72}"
            fill="none" stroke="#5C463F" stroke-width="6.5" stroke-linecap="round"/>
    """


PIECES_SVG: dict[str, str] = {
    # ------------------------------------------------------------------
    # SCENE 1: PRINCESS (0..3 legacy + 4..7 new)
    # ------------------------------------------------------------------
    "princess": f"""
      <!-- Soft Puffy Sleeves & Hair Silhouette -->
      <circle cx="144" cy="148" r="54" fill="#9D6B53"/>
      <circle cx="368" cy="148" r="54" fill="#9D6B53"/>
      <rect x="148" y="148" width="216" height="128" rx="34" fill="#8C5D47"/>
      <circle cx="148" cy="312" r="46" fill="#B59EDB" {PLY}/>
      <circle cx="364" cy="312" r="46" fill="#B59EDB" {PLY}/>
      <!-- Layered Felt Gown -->
      <path d="M188 242 L324 242 L416 456 Q256 482 96 456 Z" fill="#9D87C9" {PLY}/>
      <path d="M214 252 L298 252 L344 456 Q256 474 168 456 Z" fill="#F0B5C7" {PLY}/>
      <path d="M132 436 L194 274 M380 436 L318 274 M186 446 Q256 462 326 446" {STITCH_CREAM}/>
      <path d="M256 300 C256 280 282 280 282 298 C282 316 256 330 256 330 C256 330 230 316 230 298 C230 280 256 280 256 300 Z" fill="#F4CF65" {PLY}/>
      <!-- Warm Felt Face & Crown -->
      <circle cx="256" cy="176" r="82" fill="#F8DEC6" {PLY}/>
      <path d="M174 164 C186 104 326 104 338 164 Q298 130 256 156 Q214 130 174 164 Z" fill="#9D6B53"/>
      <polygon points="188,116 202,52 232,84 256,42 280,84 310,52 324,116" fill="#F4CF65" {PLY}/>
      <circle cx="256" cy="96" r="10" fill="#E8899C"/>
      {cute_face(256, 184, 30, 8.5, 17, 15)}
    """,
    "crown": f"""
      <path d="M74 164 L172 246 L256 104 L340 246 L438 164 L402 384 Q256 406 110 384 Z" fill="#F4CF65"/>
      <path d="M100 198 L174 262 L256 134 L338 262 L412 198 L384 364 Q256 382 128 364 Z" {STITCH_CREAM}/>
      <path d="M114 336 Q256 356 398 336 L390 374 Q256 394 122 374 Z" fill="#DFAA3E" {PLY}/>
      <circle cx="256" cy="272" r="30" fill="#E8859E" {PLY}/>
      <circle cx="164" cy="292" r="20" fill="#74B3E0" {PLY}/>
      <circle cx="348" cy="292" r="20" fill="#8EC7BA" {PLY}/>
      <circle cx="74" cy="158" r="20" fill="#FDF8EE" {PLY}/>
      <circle cx="256" cy="98" r="22" fill="#FDF8EE" {PLY}/>
      <circle cx="438" cy="158" r="20" fill="#FDF8EE" {PLY}/>
    """,
    "carriage": f"""
      <!-- Crown Topper & Royal Cabin -->
      <polygon points="222,102 236,64 256,84 276,64 290,102" fill="#F4CF65"/>
      <ellipse cx="256" cy="242" rx="166" ry="138" fill="#E4A7C2" {PLY}/>
      <ellipse cx="256" cy="242" rx="146" ry="118" {STITCH_CREAM}/>
      <path d="M186 352 L186 218 A70 70 0 0 1 326 218 L326 352 Z" fill="#A495CE" {PLY}/>
      <path d="M206 334 L206 220 A50 50 0 0 1 306 220 L306 334 Z" fill="#B5DFEE" {PLY}/>
      <circle cx="144" cy="242" r="14" fill="#F4CF65"/>
      <circle cx="368" cy="242" r="14" fill="#F4CF65"/>
      <!-- Plush Stitched Wheels -->
      <circle cx="148" cy="396" r="64" fill="#F4CF65" {PLY}/>
      <circle cx="148" cy="396" r="46" {STITCH_CREAM}/>
      <circle cx="148" cy="396" r="24" fill="#FDF8EE"/>
      <circle cx="364" cy="396" r="64" fill="#F4CF65" {PLY}/>
      <circle cx="364" cy="396" r="46" {STITCH_CREAM}/>
      <circle cx="364" cy="396" r="24" fill="#FDF8EE"/>
    """,
    "rose": f"""
      <rect x="242" y="250" width="28" height="214" rx="14" fill="#7FB183"/>
      <path d="M244 360 C166 320 120 354 148 402 C176 442 236 410 244 388 Z" fill="#8CB88E" {PLY}/>
      <path d="M268 338 C346 298 392 332 364 380 C336 420 276 388 268 366 Z" fill="#74A879" {PLY}/>
      <line x1="164" y1="382" x2="232" y2="372" {STITCH_CREAM}/>
      <line x1="280" y1="354" x2="346" y2="358" {STITCH_CREAM}/>
      <!-- Layered Rosy Wool Petals -->
      <circle cx="256" cy="176" r="118" fill="#DF788F" {PLY}/>
      <circle cx="256" cy="176" r="98" {STITCH_CREAM}/>
      <circle cx="256" cy="172" r="80" fill="#ED9AAE" {PLY}/>
      <circle cx="256" cy="168" r="46" fill="#D26882" {PLY}/>
      <path d="M256 144 C276 144 282 172 256 186 C230 172 236 144 256 144 Z" fill="#F6C3CF"/>
    """,
    "knight_cat": f"""
      <!-- Cozy Royal Cat with Little Cape & Felt Crown -->
      <path d="M174 316 C126 346 122 414 160 442 L352 442 C390 414 386 346 338 316 Z" fill="#8E9ED6" {PLY}/>
      <path d="M168 424 L344 424" {STITCH_GOLD}/>
      <ellipse cx="256" cy="364" rx="86" ry="96" fill="#F6DFC3" {PLY}/>
      <ellipse cx="256" cy="378" rx="48" ry="54" fill="#FDF8EE"/>
      <!-- Cat Tail -->
      <path d="M332 410 C392 406 426 354 398 316 C378 292 350 320 364 348" fill="none" stroke="#F2B880" stroke-width="32" stroke-linecap="round"/>
      <!-- Cat Head & Ears -->
      <polygon points="168,176 154,84 228,128" fill="#F2B880"/>
      <polygon points="344,176 358,84 284,128" fill="#F2B880"/>
      <polygon points="178,162 170,108 214,134" fill="#F0B5C2"/>
      <polygon points="334,162 342,108 298,134" fill="#F0B5C2"/>
      <ellipse cx="256" cy="202" rx="102" ry="86" fill="#F6DFC3" {PLY}/>
      <ellipse cx="256" cy="202" rx="84" ry="68" {STITCH_OAT}/>
      <!-- Tiny Golden Prince/Knight Crown -->
      <polygon points="222,126 232,88 256,108 280,88 290,126" fill="#F4CF65" {PLY}/>
      <polygon points="256,216 244,202 268,202" fill="#E2857E"/>
      {cute_face(256, 196, 36, 9.0, 22, 16)}
    """,
    "castle_banner": f"""
      <rect x="96" y="76" width="320" height="28" rx="14" fill="#C9A47A"/>
      <circle cx="96" cy="90" r="20" fill="#F4CF65"/>
      <circle cx="416" cy="90" r="20" fill="#F4CF65"/>
      <path d="M136 102 L376 102 L376 348 L256 446 L136 348 Z" fill="#D4829C" {PLY}/>
      <path d="M158 122 L354 122 L354 336 L256 416 L158 336 Z" {STITCH_GOLD}/>
      <circle cx="256" cy="244" r="76" fill="#FDF8EE" {PLY}/>
      <path d="M256 184 L274 224 L318 228 L284 256 L295 298 L256 276 L217 298 L228 256 L194 228 L238 224 Z" fill="#F4CF65"/>
    """,
    "tea_teapot": f"""
      <!-- Handle & Spout -->
      <path d="M352 214 C424 202 440 318 358 326" fill="none" stroke="#E89CB0" stroke-width="32" stroke-linecap="round"/>
      <path d="M156 286 C100 264 82 214 68 188 L112 180 C124 204 146 232 178 242 Z" fill="#E89CB0"/>
      <!-- Teapot Body & Lid -->
      <ellipse cx="258" cy="296" rx="134" ry="116" fill="#F0B5C7" {PLY}/>
      <ellipse cx="258" cy="296" rx="112" ry="94" {STITCH_CREAM}/>
      <ellipse cx="258" cy="190" rx="84" ry="28" fill="#F4CF65" {PLY}/>
      <circle cx="258" cy="144" r="24" fill="#FDF8EE" {PLY}/>
      <path d="M258 270 C274 252 294 266 284 286 L258 318 L232 286 C222 266 242 252 258 270 Z" fill="#E2857E"/>
    """,
    "songbird": f"""
      <!-- Tail & Soft Little legs -->
      <polygon points="148,266 64,218 84,284 146,304" fill="#74B3E0"/>
      <line x1="234" y1="368" x2="226" y2="432" stroke="#F2A45A" stroke-width="14" stroke-linecap="round"/>
      <line x1="286" y1="368" x2="294" y2="432" stroke="#F2A45A" stroke-width="14" stroke-linecap="round"/>
      <!-- Plump Sky-Blue Bird Body -->
      <ellipse cx="246" cy="284" rx="124" ry="102" fill="#89C4E4" {PLY}/>
      <circle cx="320" cy="196" r="82" fill="#89C4E4" {PLY}/>
      <ellipse cx="276" cy="306" rx="76" ry="56" fill="#FDF8EE"/>
      <!-- Layered Wing & Beak -->
      <path d="M168 258 C186 202 276 212 278 278 C258 312 184 310 168 258 Z" fill="#F4CF65" {PLY}/>
      <path d="M188 262 C202 224 258 230 262 272" {STITCH_CREAM}/>
      <polygon points="390,186 446,204 390,222" fill="#F2A45A"/>
      <circle cx="342" cy="178" r="10" fill="#4A3832"/>
      <circle cx="339" cy="174" r="3.4" fill="#FAF2E2"/>
      <ellipse cx="336" cy="206" rx="14" ry="8" fill="#EA9BA7" opacity="0.8"/>
    """,

    # ------------------------------------------------------------------
    # SCENE 2: UNICORN (0..3 legacy + 4..7 new)
    # ------------------------------------------------------------------
    "unicorn": f"""
      <!-- Fluffy Lavender Tail & Mane -->
      <path d="M326 286 C410 260 448 318 414 388 C386 436 336 408 338 358 Z" fill="#B59EDB"/>
      <path d="M214 146 C272 132 326 174 316 244 L268 244 Z" fill="#E89CB0"/>
      <!-- Legs -->
      <rect x="156" y="344" width="44" height="106" rx="18" fill="#FBF2DE" {PLY}/>
      <rect x="294" y="344" width="44" height="106" rx="18" fill="#FBF2DE" {PLY}/>
      <rect x="156" y="420" width="44" height="30" rx="12" fill="#B59EDB"/>
      <rect x="294" y="420" width="44" height="30" rx="12" fill="#B59EDB"/>
      <!-- Cream Wool Body -->
      <ellipse cx="256" cy="316" rx="122" ry="84" fill="#FBF2DE" {PLY}/>
      <ellipse cx="256" cy="316" rx="102" ry="64" {STITCH_ROSE}/>
      <path d="M286 282 L296 306 L322 308 L302 324 L308 348 L286 334 L264 348 L270 324 L250 308 L276 306 Z" fill="#F4CF65"/>
      <!-- Head, Snout, Ear & Golden Horn -->
      <ellipse cx="182" cy="198" rx="86" ry="76" fill="#FBF2DE" {PLY}/>
      <polygon points="172,134 156,48 210,124" fill="#F4CF65" {PLY}/>
      <path d="M138 140 L122 86 L166 122 Z" fill="#FBF2DE"/>
      <ellipse cx="120" cy="222" rx="48" ry="38" fill="#F6C8D4" {PLY}/>
      <circle cx="104" cy="218" r="6.5" fill="#7D5858"/>
      <circle cx="132" cy="218" r="6.5" fill="#7D5858"/>
      <circle cx="188" cy="182" r="10" fill="#4A3832"/>
      <circle cx="184" cy="178" r="3.4" fill="#FAF2E2"/>
      <ellipse cx="180" cy="212" rx="14" ry="8" fill="#EA9BA7" opacity="0.82"/>
    """,
    "rainbow": f"""
      <path d="M68 358 A188 188 0 0 1 444 358 L398 358 A142 142 0 0 0 114 358 Z" fill="#E8858E"/>
      <path d="M114 358 A142 142 0 0 1 398 358 L352 358 A96 96 0 0 0 160 358 Z" fill="#F4CF65"/>
      <path d="M160 358 A96 96 0 0 1 352 358 L308 358 A52 52 0 0 0 204 358 Z" fill="#8EC7BA"/>
      <path d="M90 350 A166 166 0 0 1 422 350" {STITCH_CREAM}/>
      <!-- Twin Cotton Felt Clouds -->
      <path d="M44 360 C44 322 76 306 106 314 C124 282 174 282 192 314 C222 308 248 330 248 360 C248 384 228 394 202 394 L82 394 C58 394 44 382 44 360 Z" fill="#FDF8EE" {PLY}/>
      <path d="M264 360 C264 322 296 306 326 314 C344 282 394 282 412 314 C442 308 468 330 468 360 C468 384 448 394 422 394 L302 394 C278 394 264 382 264 360 Z" fill="#FDF8EE" {PLY}/>
      {cute_face(144, 352, 22, 6.5, 11, 10)}
      {cute_face(366, 352, 22, 6.5, 11, 10)}
    """,
    "star": f"""
      <path d="M256 54 L314 178 L450 194 L348 288 L374 424 L256 358 L138 424 L164 288 L62 194 L198 178 Z" fill="#F4CF65"/>
      <path d="M256 88 L304 190 L414 204 L330 282 L352 394 L256 338 L160 394 L182 282 L98 204 L208 190 Z" {STITCH_CREAM}/>
      {cute_face(256, 256, 36, 10, 18, 16)}
    """,
    "foal": f"""
      <!-- Fluffy Tail & Mane -->
      <path d="M356 296 C418 286 438 346 404 396 C380 426 346 404 352 362 Z" fill="#9E6E52"/>
      <path d="M214 148 C258 140 296 172 290 226 L248 226 Z" fill="#9E6E52"/>
      <!-- Legs -->
      <rect x="168" y="346" width="42" height="102" rx="16" fill="#D5A67E" {PLY}/>
      <rect x="294" y="346" width="42" height="102" rx="16" fill="#D5A67E" {PLY}/>
      <rect x="168" y="418" width="42" height="30" rx="12" fill="#8C624A"/>
      <rect x="294" y="418" width="42" height="30" rx="12" fill="#8C624A"/>
      <!-- Body + Felt Saddle Blanket -->
      <ellipse cx="256" cy="316" rx="116" ry="80" fill="#DFB48C" {PLY}/>
      <path d="M218 250 L310 250 L324 334 Q264 352 204 334 Z" fill="#74B3E0" {PLY}/>
      <path d="M230 264 L298 264 L308 320 L220 320 Z" {STITCH_CREAM}/>
      <!-- Head & Snout -->
      <ellipse cx="182" cy="196" rx="80" ry="70" fill="#DFB48C" {PLY}/>
      <polygon points="146,144 128,84 178,124" fill="#C9976D"/>
      <polygon points="212,140 226,82 246,136" fill="#C9976D"/>
      <ellipse cx="128" cy="218" rx="44" ry="34" fill="#F5DFC4" {PLY}/>
      <circle cx="188" cy="184" r="9.5" fill="#4A3832"/>
      <circle cx="184" cy="180" r="3.2" fill="#FAF2E2"/>
      <ellipse cx="178" cy="212" rx="13" ry="8" fill="#EA9BA7" opacity="0.82"/>
    """,
    "fluffy_cloud": f"""
      <path d="M62 316 C62 246 118 208 176 226 C214 140 332 138 372 224 C428 210 468 258 468 316 C468 364 430 388 386 388 L138 388 C92 388 62 358 62 316 Z" fill="#FDF8EE"/>
      <path d="M98 344 L424 344" {STITCH_OAT}/>
      {cute_face(264, 286, 40, 10, 18, 16)}
    """,
    "sun_felt": f"""
      <!-- Stitched Felt Sun Rays -->
      <g fill="#F2A45A">
        <polygon points="256,40 284,104 228,104"/>
        <polygon points="256,472 284,408 228,408"/>
        <polygon points="40,256 104,228 104,284"/>
        <polygon points="472,256 408,228 408,284"/>
        <polygon points="104,104 166,130 130,166"/>
        <polygon points="408,104 346,130 382,166"/>
        <polygon points="104,408 166,382 130,346"/>
        <polygon points="408,408 346,382 382,346"/>
      </g>
      <circle cx="256" cy="256" r="144" fill="#F4CF65" {PLY}/>
      <circle cx="256" cy="256" r="120" {STITCH_CREAM}/>
      {cute_face(256, 252, 42, 10.5, 20, 18)}
    """,
    "flower_tuft": f"""
      <path d="M132 426 Q180 310 256 364 Q332 310 380 426 Z" fill="#67946A"/>
      <path d="M174 426 Q256 350 338 426 Z" fill="#8CB88E" {PLY}/>
      <!-- Three Cozy Felt Blossoms -->
      <g {PLY}>
        <circle cx="154" cy="264" r="34" fill="#E8899C"/>
        <circle cx="188" cy="228" r="34" fill="#E8899C"/>
        <circle cx="222" cy="264" r="34" fill="#E8899C"/>
        <circle cx="188" cy="300" r="34" fill="#E8899C"/>
        <circle cx="188" cy="264" r="24" fill="#F4CF65"/>
        <circle cx="290" cy="222" r="36" fill="#8E9ED6"/>
        <circle cx="326" cy="184" r="36" fill="#8E9ED6"/>
        <circle cx="362" cy="222" r="36" fill="#8E9ED6"/>
        <circle cx="326" cy="260" r="36" fill="#8E9ED6"/>
        <circle cx="326" cy="222" r="26" fill="#FDF8EE"/>
      </g>
      <line x1="176" y1="406" x2="336" y2="406" {STITCH_CREAM}/>
    """,
    "pine_tree": f"""
      <rect x="220" y="346" width="72" height="114" rx="16" fill="#A8825A"/>
      <polygon points="256,56 382,208 130,208" fill="#8CB88E" {PLY}/>
      <polygon points="256,140 406,298 106,298" fill="#77A87A" {PLY}/>
      <polygon points="256,226 430,388 82,388" fill="#67946A" {PLY}/>
      <polyline points="154,196 256,82 358,196" {STITCH_CREAM}/>
      <polyline points="130,286 256,164 382,286" {STITCH_CREAM}/>
      <polyline points="110,374 256,248 402,374" {STITCH_CREAM}/>
    """,

    # ------------------------------------------------------------------
    # SCENE 3: MERMAID (0..3 legacy + 4..7 new)
    # ------------------------------------------------------------------
    "mermaid": f"""
      <!-- Flowing Coral-Terracotta Hair -->
      <ellipse cx="256" cy="194" rx="116" ry="122" fill="#DE7E6D"/>
      <!-- Shimmering Seafoam Tail & Fin -->
      <path d="M206 276 C224 276 288 276 306 276 C318 336 336 392 376 410 C328 456 220 444 198 358 Z" fill="#6FB9A7" {PLY}/>
      <path d="M366 406 C386 350 442 346 448 394 C414 416 392 426 376 436 C418 446 446 468 410 474 C368 474 352 440 366 406 Z" fill="#8EC7BA" {PLY}/>
      <path d="M222 304 Q256 364 336 402" {STITCH_CREAM}/>
      <!-- Shell Top & Face -->
      <path d="M204 234 L308 234 L300 288 Q256 304 212 288 Z" fill="#F8DEC6" {PLY}/>
      <circle cx="234" cy="264" r="24" fill="#B59EDB" {PLY}/>
      <circle cx="278" cy="264" r="24" fill="#B59EDB" {PLY}/>
      <circle cx="256" cy="156" r="82" fill="#F8DEC6" {PLY}/>
      <path d="M174 144 C188 86 324 86 338 144 Q298 112 256 136 Q214 112 174 144 Z" fill="#DE7E6D"/>
      <circle cx="318" cy="108" r="22" fill="#F4CF65" {PLY}/>
      {cute_face(256, 166, 28, 8.5, 16, 14)}
    """,
    "seahorse": f"""
      <path d="M214 94 C298 66 368 128 344 212 C328 264 268 276 296 324 C324 374 282 448 214 446 C158 444 140 398 176 374 C202 358 228 378 216 402 C250 402 272 372 246 340 C216 302 184 274 188 224 L118 224 C98 224 98 190 120 186 L186 174 C178 136 186 104 214 94 Z" fill="#F2A45A"/>
      <path d="M332 168 C374 174 378 238 334 252 Z" fill="#F4CF65" {PLY}/>
      <ellipse cx="222" cy="272" rx="44" ry="56" fill="#FCE5C4" {PLY}/>
      <path d="M214 114 C278 96 322 140 314 196 M230 330 C274 358 272 418 220 426" {STITCH_CREAM}/>
      <circle cx="234" cy="144" r="10.5" fill="#4A3832"/>
      <circle cx="230" cy="140" r="3.4" fill="#FAF2E2"/>
      <ellipse cx="204" cy="170" rx="14" ry="8" fill="#EA9BA7" opacity="0.82"/>
    """,
    "shell": f"""
      <path d="M126 356 C62 292 66 156 158 106 C206 80 306 80 354 106 C446 156 450 292 386 356 Q256 392 126 356 Z" fill="#E89CB0"/>
      <line x1="256" y1="354" x2="132" y2="150" {STITCH_CREAM}/>
      <line x1="256" y1="354" x2="210" y2="108" {STITCH_CREAM}/>
      <line x1="256" y1="354" x2="302" y2="108" {STITCH_CREAM}/>
      <line x1="256" y1="354" x2="380" y2="150" {STITCH_CREAM}/>
      <rect x="132" y="346" width="248" height="44" rx="22" fill="#D4829C" {PLY}/>
      <circle cx="256" cy="276" r="46" fill="#FDF8EE" {PLY}/>
    """,
    "kelp": f"""
      <path d="M162 456 C126 324 194 218 148 76 C224 146 196 308 214 456 Z" fill="#67946A"/>
      <path d="M174 434 C150 324 194 226 164 114" {STITCH_SAGE}/>
      <path d="M298 456 C272 338 352 246 312 96 C384 166 346 322 356 456 Z" fill="#8CB88E" {PLY}/>
      <path d="M312 434 C296 336 352 252 326 132" {STITCH_CREAM}/>
      <circle cx="114" cy="146" r="18" fill="#DCEEFB"/>
      <circle cx="394" cy="176" r="16" fill="#DCEEFB"/>
    """,
    "starfish": f"""
      <path d="M256 60 C278 60 302 152 318 168 C334 184 434 176 446 202 C458 228 368 278 364 300 C360 322 406 410 382 430 C358 450 282 378 256 378 C230 378 154 450 130 430 C106 410 152 322 148 300 C144 278 54 228 66 202 C78 176 178 184 194 168 C210 152 234 60 256 60 Z" fill="#F2A45A"/>
      <circle cx="256" cy="116" r="10" fill="#FDF8EE"/>
      <circle cx="256" cy="154" r="10" fill="#FDF8EE"/>
      <circle cx="384" cy="212" r="10" fill="#FDF8EE"/>
      <circle cx="344" cy="236" r="10" fill="#FDF8EE"/>
      <circle cx="128" cy="212" r="10" fill="#FDF8EE"/>
      <circle cx="168" cy="236" r="10" fill="#FDF8EE"/>
      {cute_face(256, 260, 32, 9, 16, 14)}
    """,
    "whale_baby": f"""
      <!-- Water Spout -->
      <path d="M240 128 C218 82 178 72 162 96" fill="none" stroke="#B5DFEE" stroke-width="18" stroke-linecap="round"/>
      <path d="M256 128 C278 82 318 72 334 96" fill="none" stroke="#B5DFEE" stroke-width="18" stroke-linecap="round"/>
      <!-- Tail Fin -->
      <path d="M358 312 C414 294 452 238 440 202 C406 202 384 238 380 278 C422 272 466 292 454 328 C416 340 378 326 358 312 Z" fill="#74B3E0"/>
      <!-- Whale Body & Cream Belly -->
      <path d="M68 278 C68 164 154 128 246 128 C336 128 388 186 382 296 C378 358 326 388 228 388 C132 388 68 352 68 278 Z" fill="#74B3E0" {PLY}/>
      <path d="M88 314 C132 290 256 294 318 336 C288 378 168 388 88 314 Z" fill="#FDF8EE" {PLY}/>
      <path d="M110 342 Q216 368 296 348" {STITCH_OAT}/>
      <ellipse cx="222" cy="306" rx="42" ry="22" transform="rotate(18 222 306)" fill="#589AC9" {PLY}/>
      <circle cx="144" cy="242" r="10.5" fill="#4A3832"/>
      <circle cx="140" cy="238" r="3.4" fill="#FAF2E2"/>
      <ellipse cx="146" cy="270" rx="15" ry="9" fill="#EA9BA7" opacity="0.82"/>
      <path d="M104 282 Q128 296 150 280" fill="none" stroke="#5C463F" stroke-width="6.5" stroke-linecap="round"/>
    """,
    "jellyfish": f"""
      <!-- Soft Flowing Tentacles -->
      <path d="M168 258 C144 336 190 388 160 448" fill="none" stroke="#E89CB0" stroke-width="22" stroke-linecap="round"/>
      <path d="M224 266 C210 348 248 402 226 456" fill="none" stroke="#F0B5C7" stroke-width="22" stroke-linecap="round"/>
      <path d="M288 266 C302 348 264 402 286 456" fill="none" stroke="#F0B5C7" stroke-width="22" stroke-linecap="round"/>
      <path d="M344 258 C368 336 322 388 352 448" fill="none" stroke="#E89CB0" stroke-width="22" stroke-linecap="round"/>
      <!-- Bell Dome -->
      <path d="M98 252 C98 114 176 74 256 74 C336 74 414 114 414 252 Q256 286 98 252 Z" fill="#B59EDB" {PLY}/>
      <path d="M126 236 C128 134 188 100 256 100 C324 100 384 134 386 236" {STITCH_CREAM}/>
      <circle cx="182" cy="144" r="18" fill="#E3D9F4"/>
      <circle cx="326" cy="150" r="22" fill="#E3D9F4"/>
      {cute_face(256, 200, 32, 9, 16, 15)}
    """,
    "treasure_chest": f"""
      <path d="M98 214 C98 106 414 106 414 214 Z" fill="#C9986B"/>
      <rect x="98" y="210" width="316" height="196" rx="24" fill="#B58359" {PLY}/>
      <!-- Gold Straps & Clasp -->
      <rect x="148" y="138" width="32" height="268" rx="8" fill="#F4CF65" {PLY}/>
      <rect x="332" y="138" width="32" height="268" rx="8" fill="#F4CF65" {PLY}/>
      <rect x="122" y="232" width="268" height="150" rx="14" {STITCH_CREAM}/>
      <circle cx="256" cy="222" r="28" fill="#F4CF65" {PLY}/>
      <circle cx="256" cy="222" r="12" fill="#9E734F"/>
      <!-- Peeking Jewels & Coins -->
      <circle cx="198" cy="196" r="22" fill="#F6D97C"/>
      <circle cx="314" cy="196" r="22" fill="#E2857E"/>
      <circle cx="256" cy="184" r="22" fill="#8EC7BA"/>
    """,

    # ------------------------------------------------------------------
    # SCENE 4: FAIRY (0..3 legacy + 4..7 new)
    # ------------------------------------------------------------------
    "fairy": f"""
      <!-- Translucent Pastel Felt Wings -->
      <path d="M242 252 C110 282 54 166 128 124 C174 98 228 158 248 228 Z" fill="#A9E0DC"/>
      <path d="M270 252 C402 282 458 166 384 124 C338 98 284 158 264 228 Z" fill="#A9E0DC"/>
      <path d="M136 148 C166 136 206 168 226 226" {STITCH_CREAM}/>
      <path d="M376 148 C346 136 306 168 286 226" {STITCH_CREAM}/>
      <!-- Petal Dress & Head -->
      <path d="M206 238 L306 238 L372 414 Q256 446 140 414 Z" fill="#8CB88E" {PLY}/>
      <path d="M168 402 L222 254 M344 402 L290 254 M168 402 Q256 424 344 402" {STITCH_CREAM}/>
      <rect x="210" y="408" width="28" height="44" rx="12" fill="#E69EB0"/>
      <rect x="274" y="408" width="28" height="44" rx="12" fill="#E69EB0"/>
      <circle cx="256" cy="172" r="78" fill="#F8DEC6" {PLY}/>
      <path d="M178 160 C190 98 322 98 334 160 Q296 126 256 150 Q216 126 178 160 Z" fill="#A87A62"/>
      <!-- Flower Crown -->
      <circle cx="204" cy="108" r="22" fill="#F4CF65" {PLY}/>
      <circle cx="256" cy="94" r="24" fill="#E8899C" {PLY}/>
      <circle cx="308" cy="108" r="22" fill="#B59EDB" {PLY}/>
      {cute_face(256, 180, 28, 8.5, 16, 14)}
    """,
    "bunny": f"""
      <!-- Long Lop/Standing Felt Ears -->
      <ellipse cx="192" cy="138" rx="40" ry="94" fill="#FDF8EE"/>
      <ellipse cx="320" cy="138" rx="40" ry="94" fill="#FDF8EE"/>
      <ellipse cx="192" cy="144" rx="22" ry="64" fill="#F0BAC6"/>
      <ellipse cx="320" cy="144" rx="22" ry="64" fill="#F0BAC6"/>
      <!-- Cozy Body & Paws -->
      <ellipse cx="256" cy="348" rx="94" ry="92" fill="#F7EFE0" {PLY}/>
      <ellipse cx="256" cy="364" rx="56" ry="56" fill="#FDF8EE"/>
      <ellipse cx="192" cy="432" rx="42" ry="26" fill="#FDF8EE" {PLY}/>
      <ellipse cx="320" cy="432" rx="42" ry="26" fill="#FDF8EE" {PLY}/>
      <!-- Bunny Head & Bowtie -->
      <ellipse cx="256" cy="238" rx="108" ry="86" fill="#FDF8EE" {PLY}/>
      <ellipse cx="256" cy="238" rx="90" ry="68" {STITCH_ROSE}/>
      <polygon points="214,312 256,330 214,348" fill="#E8899C" {PLY}/>
      <polygon points="298,312 256,330 298,348" fill="#E8899C" {PLY}/>
      <circle cx="256" cy="330" r="14" fill="#E2857E"/>
      <polygon points="256,256 244,242 268,242" fill="#E8899C"/>
      {cute_face(256, 232, 36, 9.0, 20, 15)}
    """,
    "mushroom": f"""
      <rect x="196" y="254" width="120" height="198" rx="44" fill="#F4EBD9"/>
      <rect x="214" y="274" width="84" height="158" rx="30" {STITCH_OAT}/>
      <path d="M62 282 C68 124 152 62 256 62 C360 62 444 124 450 282 Q256 322 62 282 Z" fill="#E2857E" {PLY}/>
      <path d="M90 272 Q256 306 422 272" {STITCH_CREAM}/>
      <circle cx="156" cy="186" r="36" fill="#FDF8EE"/>
      <circle cx="268" cy="126" r="42" fill="#FDF8EE"/>
      <circle cx="366" cy="196" r="30" fill="#FDF8EE"/>
      {cute_face(256, 360, 26, 8.5, 16, 13)}
    """,
    "butterfly": f"""
      <ellipse cx="146" cy="196" rx="96" ry="96" fill="#B59EDB"/>
      <ellipse cx="366" cy="196" rx="96" ry="96" fill="#B59EDB"/>
      <ellipse cx="164" cy="336" rx="76" ry="72" fill="#E89CB0" {PLY}/>
      <ellipse cx="348" cy="336" rx="76" ry="72" fill="#E89CB0" {PLY}/>
      <circle cx="136" cy="186" r="38" fill="#F4CF65"/>
      <circle cx="376" cy="186" r="38" fill="#F4CF65"/>
      <circle cx="164" cy="336" r="24" fill="#FDF8EE"/>
      <circle cx="348" cy="336" r="24" fill="#FDF8EE"/>
      <!-- Body & Antennae -->
      <path d="M238 144 Q202 82 178 90 M274 144 Q310 82 334 90" fill="none" stroke="#6E524B" stroke-width="10" stroke-linecap="round"/>
      <circle cx="176" cy="90" r="14" fill="#F4CF65"/>
      <circle cx="336" cy="90" r="14" fill="#F4CF65"/>
      <rect x="226" y="138" width="60" height="232" rx="30" fill="#7D5D53" {PLY}/>
      <circle cx="242" cy="194" r="8" fill="#FAF2E2"/>
      <circle cx="270" cy="194" r="8" fill="#FAF2E2"/>
      <path d="M242 222 Q256 234 270 222" fill="none" stroke="#FAF2E2" stroke-width="5.5" stroke-linecap="round"/>
    """,
    "hedgehog": f"""
      <!-- Scalloped Spiny Merino Wool Coat -->
      <path d="M84 314 C68 180 156 104 268 112 C384 120 448 212 430 338 L378 396 L118 396 Z" fill="#9E765A"/>
      <path d="M114 270 C122 178 190 140 272 146 C350 152 400 218 394 316" {STITCH_OAT}/>
      <!-- Warm Cream Snout Face -->
      <path d="M82 320 C96 236 168 206 238 232 C286 250 302 332 270 396 L124 396 Z" fill="#F5DFC2" {PLY}/>
      <circle cx="88" cy="322" r="20" fill="#5C463F"/>
      <circle cx="158" cy="296" r="10.5" fill="#4A3832"/>
      <circle cx="154" cy="292" r="3.4" fill="#FAF2E2"/>
      <ellipse cx="170" cy="326" rx="14" ry="8" fill="#EA9BA7" opacity="0.82"/>
      <rect x="166" y="388" width="42" height="32" rx="14" fill="#D4A682"/>
      <rect x="286" y="388" width="42" height="32" rx="14" fill="#D4A682"/>
    """,
    "lantern": f"""
      <path d="M196 122 C196 66 316 66 316 122" fill="none" stroke="#A8825A" stroke-width="18" stroke-linecap="round"/>
      <polygon points="154,158 358,158 318,118 194,118" fill="#B58962" {PLY}/>
      <rect x="166" y="158" width="180" height="236" rx="26" fill="#F4CF65" {PLY}/>
      <rect x="192" y="182" width="128" height="188" rx="18" fill="#FDF8EE"/>
      <path d="M256 218 C286 256 290 304 256 322 C222 304 226 256 256 218 Z" fill="#F2A45A"/>
      <rect x="150" y="392" width="212" height="44" rx="16" fill="#B58962" {PLY}/>
      <line x1="176" y1="414" x2="336" y2="414" {STITCH_CREAM}/>
    """,
    "fern_bush": f"""
      <path d="M98 378 C72 280 132 184 202 224 C220 120 318 112 330 226 C398 188 446 286 410 378 Z" fill="#67946A"/>
      <path d="M132 378 C118 286 184 222 256 266 C328 222 394 286 380 378 Z" fill="#8CB88E" {PLY}/>
      <path d="M160 364 Q256 300 352 364" {STITCH_CREAM}/>
      <circle cx="196" cy="296" r="18" fill="#E2857E"/>
      <circle cx="286" cy="274" r="18" fill="#F4CF65"/>
      <circle cx="326" cy="322" r="16" fill="#E8899C"/>
    """,
    "fox_cub": f"""
      <!-- Bushy Fox Tail with Cream Tip -->
      <path d="M324 342 C418 326 458 242 414 196 C374 166 336 226 348 292 Z" fill="#E68854"/>
      <path d="M394 204 C432 214 432 262 396 294 C378 262 376 224 394 204 Z" fill="#FDF8EE"/>
      <!-- Cozy Fox Body -->
      <ellipse cx="242" cy="348" rx="100" ry="96" fill="#E68854" {PLY}/>
      <ellipse cx="242" cy="368" rx="56" ry="56" fill="#FDF8EE"/>
      <!-- Head & Ears -->
      <polygon points="154,178 142,84 220,130" fill="#E68854"/>
      <polygon points="330,178 342,84 264,130" fill="#E68854"/>
      <polygon points="164,162 158,108 202,134" fill="#6E524B"/>
      <polygon points="320,162 326,108 282,134" fill="#6E524B"/>
      <ellipse cx="242" cy="204" rx="108" ry="86" fill="#E68854" {PLY}/>
      <path d="M142 222 Q242 204 342 222 C332 272 292 292 242 292 C192 292 152 272 142 222 Z" fill="#FDF8EE"/>
      <circle cx="204" cy="188" r="9.5" fill="#4A3832"/>
      <circle cx="280" cy="188" r="9.5" fill="#4A3832"/>
      <circle cx="201" cy="185" r="3.2" fill="#FAF2E2"/>
      <circle cx="277" cy="185" r="3.2" fill="#FAF2E2"/>
      <ellipse cx="188" cy="220" rx="13" ry="8" fill="#EA9BA7" opacity="0.82"/>
      <ellipse cx="296" cy="220" rx="13" ry="8" fill="#EA9BA7" opacity="0.82"/>
      <circle cx="242" cy="214" r="10.5" fill="#4A3832"/>
      <path d="M226 236 Q242 252 258 236" fill="none" stroke="#5C463F" stroke-width="6.5" stroke-linecap="round"/>
    """,

    # ------------------------------------------------------------------
    # SCENE 5: BAKERY (0..3 legacy + 4..7 new)
    # ------------------------------------------------------------------
    "bear": f"""
      <!-- Baker Bear Ears & Chef Toque -->
      <circle cx="164" cy="156" r="46" fill="#B58462"/>
      <circle cx="348" cy="156" r="46" fill="#B58462"/>
      <circle cx="164" cy="156" r="24" fill="#E9B898"/>
      <circle cx="348" cy="156" r="24" fill="#E9B898"/>
      <path d="M174 116 C144 64 202 38 256 54 C310 38 368 64 338 116 Z" fill="#FDF8EE" {PLY}/>
      <rect x="182" y="106" width="148" height="44" rx="12" fill="#F4EBD9" {PLY}/>
      <!-- Plump Bear Body & Apron -->
      <ellipse cx="256" cy="364" rx="104" ry="96" fill="#C4926D" {PLY}/>
      <path d="M192 312 L320 312 L338 438 Q256 460 174 438 Z" fill="#FDF8EE" {PLY}/>
      <path d="M206 328 L306 328 L320 424 L192 424 Z" {STITCH_ROSE}/>
      <path d="M256 364 C272 346 292 360 282 380 L256 410 L230 380 C220 360 240 346 256 364 Z" fill="#E2857E"/>
      <!-- Bear Head & Cream Snout -->
      <ellipse cx="256" cy="214" rx="108" ry="90" fill="#C4926D" {PLY}/>
      <ellipse cx="256" cy="240" rx="52" ry="38" fill="#F4DFC2"/>
      <ellipse cx="256" cy="226" rx="18" ry="12" fill="#5C463F"/>
      {cute_face(256, 204, 38, 9.5, 22, 16)}
    """,
    "cupcake": f"""
      <polygon points="122,258 390,258 352,442 160,442" fill="#D59F74"/>
      <line x1="176" y1="274" x2="194" y2="424" {STITCH_CREAM}/>
      <line x1="256" y1="274" x2="256" y2="424" {STITCH_CREAM}/>
      <line x1="336" y1="274" x2="318" y2="424" {STITCH_CREAM}/>
      <path d="M98 258 C78 214 128 168 176 168 C192 120 296 116 326 162 C382 166 432 214 414 258 Q256 294 98 258 Z" fill="#E89CB0" {PLY}/>
      <path d="M126 246 Q256 276 386 246" {STITCH_CREAM}/>
      <!-- Felt Sprinkles & Cherry -->
      <rect x="176" y="194" width="26" height="10" rx="5" transform="rotate(-18 176 194)" fill="#F4CF65"/>
      <rect x="292" y="182" width="26" height="10" rx="5" transform="rotate(24 292 182)" fill="#8EC7BA"/>
      <rect x="234" y="218" width="26" height="10" rx="5" transform="rotate(12 234 218)" fill="#FDF8EE"/>
      <circle cx="256" cy="108" r="36" fill="#E2857E" {PLY}/>
      <path d="M266 76 Q298 42 324 58" fill="none" stroke="#67946A" stroke-width="10" stroke-linecap="round"/>
    """,
    "cake": f"""
      <!-- Candles & Flames -->
      <rect x="188" y="88" width="24" height="68" rx="8" fill="#89C4E4"/>
      <rect x="300" y="88" width="24" height="68" rx="8" fill="#E89CB0"/>
      <ellipse cx="200" cy="64" rx="14" ry="22" fill="#F4CF65"/>
      <ellipse cx="312" cy="64" rx="14" ry="22" fill="#F4CF65"/>
      <!-- Top & Bottom Cake Tiers -->
      <rect x="132" y="148" width="248" height="114" rx="28" fill="#F5DFC6" {PLY}/>
      <path d="M132 178 Q168 206 204 178 Q240 206 276 178 Q312 206 348 178 Q364 192 380 178 L380 148 L132 148 Z" fill="#E89CB0"/>
      <rect x="82" y="256" width="348" height="162" rx="34" fill="#F0B5C7" {PLY}/>
      <path d="M82 292 Q128 326 174 292 Q220 326 266 292 Q312 326 358 292 Q394 326 430 292 L430 256 L82 256 Z" fill="#FDF8EE"/>
      <line x1="112" y1="392" x2="400" y2="392" {STITCH_CREAM}/>
      <rect x="64" y="416" width="384" height="34" rx="17" fill="#E6D6BC" {PLY}/>
    """,
    "whisk": f"""
      <path d="M226 248 C132 214 114 96 200 66 C256 46 342 66 362 152 C374 202 332 238 286 254 Z" fill="#B5DFEE"/>
      <path d="M238 242 C164 202 156 106 218 82 C266 64 314 116 274 244" fill="none" stroke="#FDF8EE" stroke-width="11" stroke-linecap="round"/>
      <path d="M256 244 L256 76" fill="none" stroke="#FDF8EE" stroke-width="11" stroke-linecap="round"/>
      <path d="M274 242 C348 202 356 106 294 82 C246 64 198 116 238 244" fill="none" stroke="#FDF8EE" stroke-width="11" stroke-linecap="round"/>
      <rect x="218" y="246" width="76" height="196" rx="32" fill="#DFB48C" {PLY}/>
      <rect x="234" y="264" width="44" height="158" rx="20" {STITCH_CREAM}/>
      <polygon points="212,240 256,258 212,276" fill="#E8899C" {PLY}/>
      <polygon points="300,240 256,258 300,276" fill="#E8899C" {PLY}/>
      <circle cx="256" cy="258" r="14" fill="#E2857E"/>
    """,
    "croissant": f"""
      <path d="M74 328 C64 252 132 184 256 184 C380 184 448 252 438 328 C416 372 356 356 334 320 C296 344 216 344 178 320 C156 356 96 372 74 328 Z" fill="#E8AE68"/>
      <ellipse cx="256" cy="248" rx="104" ry="74" fill="#F2BE7A" {PLY}/>
      <path d="M186 196 Q172 268 188 324 M326 196 Q340 268 324 324" fill="none" stroke="#C98D4B" stroke-width="9" stroke-linecap="round"/>
      <path d="M120 318 Q256 254 392 318" {STITCH_CREAM}/>
    """,
    "teapot_bakery": f"""
      <path d="M352 214 C422 204 438 318 358 326" fill="none" stroke="#8EC7BA" stroke-width="32" stroke-linecap="round"/>
      <path d="M156 286 C100 264 82 214 68 188 L112 180 C124 204 146 232 178 242 Z" fill="#8EC7BA"/>
      <ellipse cx="258" cy="296" rx="134" ry="116" fill="#A6DCE2" {PLY}/>
      <ellipse cx="258" cy="296" rx="112" ry="94" {STITCH_CREAM}/>
      <ellipse cx="258" cy="190" rx="84" ry="28" fill="#F4CF65" {PLY}/>
      <circle cx="258" cy="144" r="24" fill="#FDF8EE" {PLY}/>
      <circle cx="258" cy="296" r="24" fill="#F4CF65"/>
    """,
    "cookie_star": f"""
      <path d="M256 62 L310 180 L438 194 L344 282 L368 412 L256 350 L144 412 L168 282 L74 194 L202 180 Z" fill="#DDA978"/>
      <path d="M256 96 L300 192 L402 204 L326 276 L346 380 L256 330 L166 380 L186 276 L110 204 L212 192 Z" fill="#FAF2E2" {PLY}/>
      <circle cx="256" cy="222" r="14" fill="#E8899C"/>
      <circle cx="212" cy="264" r="14" fill="#8EC7BA"/>
      <circle cx="300" cy="264" r="14" fill="#F4CF65"/>
      <circle cx="256" cy="302" r="14" fill="#8E9ED6"/>
    """,
    "berry_pie": f"""
      <ellipse cx="256" cy="306" rx="184" ry="118" fill="#D49A6A"/>
      <ellipse cx="256" cy="276" rx="158" ry="96" fill="#B66078" {PLY}/>
      <!-- Woven Felt Lattice Strips -->
      <line x1="138" y1="242" x2="374" y2="242" stroke="#ECCBA5" stroke-width="22" stroke-linecap="round"/>
      <line x1="126" y1="296" x2="386" y2="296" stroke="#ECCBA5" stroke-width="22" stroke-linecap="round"/>
      <line x1="196" y1="196" x2="196" y2="352" stroke="#E2BA8F" stroke-width="22" stroke-linecap="round"/>
      <line x1="256" y1="186" x2="256" y2="362" stroke="#E2BA8F" stroke-width="22" stroke-linecap="round"/>
      <line x1="316" y1="196" x2="316" y2="352" stroke="#E2BA8F" stroke-width="22" stroke-linecap="round"/>
      <ellipse cx="256" cy="276" rx="166" ry="102" fill="none" stroke="#E8BE92" stroke-width="24"/>
      <ellipse cx="256" cy="276" rx="166" ry="102" {STITCH_CREAM}/>
    """,

    # ------------------------------------------------------------------
    # SCENE 6: AQUARIUM (0..3 legacy + 4..7 new)
    # ------------------------------------------------------------------
    "clownfish": f"""
      <polygon points="344,218 446,144 434,256 446,368 344,294" fill="#EB7E4D"/>
      <ellipse cx="216" cy="256" rx="154" ry="108" fill="#F29454" {PLY}/>
      <path d="M188 150 C166 206 166 306 188 362 L236 362 C214 306 214 206 236 150 Z" fill="#FDF8EE" {PLY}/>
      <path d="M294 168 C278 214 278 298 294 344 L334 334 C320 294 320 218 334 178 Z" fill="#FDF8EE" {PLY}/>
      <path d="M188 164 C170 214 170 298 188 348 M236 164 C218 214 218 298 236 348" {STITCH_OAT}/>
      <circle cx="118" cy="236" r="11" fill="#4A3832"/>
      <circle cx="114" cy="232" r="3.5" fill="#FAF2E2"/>
      <ellipse cx="122" cy="268" rx="15" ry="9" fill="#EA9BA7" opacity="0.82"/>
      <path d="M84 276 Q104 290 124 276" fill="none" stroke="#5C463F" stroke-width="6.5" stroke-linecap="round"/>
    """,
    "octopus": f"""
      <path d="M132 308 C88 356 84 434 128 446 C158 452 172 414 160 384" fill="#B59EDB"/>
      <path d="M182 326 C162 392 178 456 218 456 C246 454 248 414 234 384" fill="#B59EDB"/>
      <path d="M330 326 C350 392 334 456 294 456 C266 454 264 414 278 384" fill="#B59EDB"/>
      <path d="M380 308 C424 356 428 434 384 446 C354 452 340 414 352 384" fill="#B59EDB"/>
      <path d="M112 246 C112 112 182 68 256 68 C330 68 400 112 400 246 C400 322 344 362 256 362 C168 362 112 322 112 246 Z" fill="#C4ADE3" {PLY}/>
      <path d="M136 244 C136 134 194 94 256 94 C318 94 376 134 376 244" {STITCH_CREAM}/>
      <circle cx="192" cy="144" r="22" fill="#E3D6F5"/>
      <circle cx="298" cy="132" r="28" fill="#E3D6F5"/>
      {cute_face(256, 250, 36, 10, 20, 16)}
    """,
    "turtle": f"""
      <ellipse cx="148" cy="368" rx="48" ry="26" transform="rotate(-18 148 368)" fill="#8CB88E"/>
      <ellipse cx="308" cy="368" rx="52" ry="26" transform="rotate(18 308 368)" fill="#8CB88E"/>
      <circle cx="402" cy="242" r="62" fill="#8CB88E" {PLY}/>
      <circle cx="420" cy="230" r="10.5" fill="#4A3832"/>
      <circle cx="416" cy="226" r="3.4" fill="#FAF2E2"/>
      <ellipse cx="416" cy="256" rx="15" ry="9" fill="#EA9BA7" opacity="0.82"/>
      <path d="M412 270 Q432 282 448 266" fill="none" stroke="#5C463F" stroke-width="6.5" stroke-linecap="round"/>
      <path d="M62 324 C66 172 146 126 226 126 C306 126 376 172 380 324 Q222 354 62 324 Z" fill="#67946A" {PLY}/>
      <path d="M88 304 C94 188 156 150 226 150 C296 150 352 188 358 304" {STITCH_CREAM}/>
      <polygon points="224,174 282,216 260,282 188,282 166,216" fill="#8CB88E" {PLY}/>
      <polygon points="224,194 264,224 248,268 200,268 184,224" {STITCH_GOLD}/>
      <path d="M68 318 Q222 348 376 318 L368 350 Q222 378 76 350 Z" fill="#F2D79A" {PLY}/>
    """,
    "coral": f"""
      <path d="M162 448 C136 336 74 250 106 172 C130 116 190 132 192 222 C202 122 252 68 292 104 C330 138 292 226 286 276 C322 178 394 134 422 196 C446 250 382 342 352 448 Z" fill="#E2857E"/>
      <path d="M192 426 Q172 308 144 186 M256 426 Q258 262 272 126 M314 426 Q352 308 394 214" {STITCH_CREAM}/>
      <circle cx="136" cy="236" r="14" fill="#FAD2A8"/>
      <circle cx="272" cy="186" r="16" fill="#FAD2A8"/>
      <circle cx="384" cy="264" r="14" fill="#FAD2A8"/>
      <circle cx="222" cy="348" r="15" fill="#FAD2A8"/>
      <circle cx="304" cy="368" r="13" fill="#FAD2A8"/>
    """,
    "angelfish": f"""
      <polygon points="338,236 446,162 426,256 446,350 338,276" fill="#F4CF65"/>
      <path d="M88 256 C140 120 264 68 344 140 C376 172 384 340 344 372 C264 444 140 392 88 256 Z" fill="#F4CF65" {PLY}/>
      <path d="M198 118 L244 110 L244 402 L198 394 Z" fill="#74B3E0" {PLY}/>
      <path d="M278 118 L318 130 L318 382 L278 394 Z" fill="#74B3E0" {PLY}/>
      <line x1="220" y1="128" x2="220" y2="384" {STITCH_CREAM}/>
      <circle cx="146" cy="238" r="10.5" fill="#4A3832"/>
      <circle cx="142" cy="234" r="3.4" fill="#FAF2E2"/>
      <ellipse cx="152" cy="268" rx="14" ry="8" fill="#EA9BA7" opacity="0.82"/>
    """,
    "crab": f"""
      <!-- Claws & Cozy Crab Legs -->
      <path d="M148 242 C104 196 102 126 144 104 C172 132 162 178 148 186 C176 164 196 124 176 98 C218 114 218 196 168 248 Z" fill="#E2857E"/>
      <path d="M364 242 C408 196 410 126 368 104 C340 132 350 178 364 186 C336 164 316 124 336 98 C294 114 294 196 344 248 Z" fill="#E2857E"/>
      <path d="M132 326 L74 376 M146 358 L98 418 M380 326 L438 376 M366 358 L414 418" fill="none" stroke="#D16F68" stroke-width="22" stroke-linecap="round"/>
      <!-- Crab Shell Body -->
      <ellipse cx="256" cy="306" rx="134" ry="96" fill="#E2857E" {PLY}/>
      <ellipse cx="256" cy="306" rx="112" ry="76" {STITCH_CREAM}/>
      {cute_face(256, 294, 38, 10, 18, 16)}
    """,
    "sand_castle": f"""
      <rect x="96" y="184" width="84" height="256" rx="16" fill="#E5C597"/>
      <rect x="332" y="184" width="84" height="256" rx="16" fill="#E5C597"/>
      <rect x="160" y="218" width="192" height="222" rx="16" fill="#EDD2A8" {PLY}/>
      <polygon points="88,192 138,108 188,192" fill="#E2857E" {PLY}/>
      <polygon points="324,192 374,108 424,192" fill="#E2857E" {PLY}/>
      <polygon points="204,224 256,126 308,224" fill="#74B3E0" {PLY}/>
      <path d="M214 440 L214 342 A42 42 0 0 1 298 342 L298 440 Z" fill="#9E7656" {PLY}/>
      <line x1="176" y1="264" x2="336" y2="264" {STITCH_CREAM}/>
      <line x1="176" y1="416" x2="336" y2="416" {STITCH_CREAM}/>
    """,
    "anemone": f"""
      <ellipse cx="256" cy="396" rx="138" ry="48" fill="#D4829C"/>
      <path d="M148 386 C118 286 92 184 134 152 C172 132 192 246 200 342" fill="#B59EDB" {PLY}/>
      <path d="M212 376 C198 254 196 124 238 112 C280 104 282 238 274 358" fill="#8E9ED6" {PLY}/>
      <path d="M286 376 C306 254 338 134 378 148 C412 164 376 286 356 382" fill="#E89CB0" {PLY}/>
      <circle cx="136" cy="158" r="18" fill="#FDF8EE"/>
      <circle cx="240" cy="118" r="20" fill="#FDF8EE"/>
      <circle cx="374" cy="154" r="18" fill="#FDF8EE"/>
      <ellipse cx="256" cy="396" rx="108" ry="26" {STITCH_CREAM}/>
    """,
}
