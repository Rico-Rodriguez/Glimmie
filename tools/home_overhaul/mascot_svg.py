"""Seated Bluey/picture-book Australian storybook puppy mascot SVGs (512x512 RGBA).

Three poses sharing identical torso, floppy caramel ears, terracotta-rose neckerchief,
and flat seated bottom paws so blink/wave transitions stay rock-solid with zero jump.
Zero near-black ink; uses story-navy (#2E4057) eyes and warm cocoa (#5B463B) outlines.
"""
from __future__ import annotations

INK = "#5B463B"
NAVY = "#2E4057"
CREAM = "#FDF8EE"


def wrap_mascot_svg(inner: str) -> str:
    return f"""<!DOCTYPE html>
<html><head><meta charset="utf-8"><style>
html, body {{ margin:0; padding:0; width:512px; height:512px; overflow:hidden; background:transparent; }}
svg {{ display:block; width:512px; height:512px; shape-rendering:geometricPrecision; }}
</style></head><body>
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512">
  {inner}
</svg>
</body></html>"""


def mascot_svg(pose: str = "awake") -> str:
    """pose in ('awake', 'blink', 'wave')."""
    assert pose in ("awake", "blink", "wave")

    tail = (
        '<path d="M352 384 Q422 332 434 268 Q416 254 396 278 Q382 324 344 358 Z" '
        f'fill="#D99B6D" stroke="{INK}" stroke-width="5.5" stroke-linejoin="round"/>'
        if pose != "wave"
        else
        '<path d="M352 406 Q430 392 454 344 Q444 322 418 336 Q394 372 344 382 Z" '
        f'fill="#D99B6D" stroke="{INK}" stroke-width="5.5" stroke-linejoin="round"/>'
    )

    if pose == "blink":
        eyes = f"""
        <path d="M188 228 Q206 212 224 228" fill="none" stroke="{NAVY}" stroke-width="6.5" stroke-linecap="round"/>
        <path d="M288 228 Q306 212 324 228" fill="none" stroke="{NAVY}" stroke-width="6.5" stroke-linecap="round"/>
        """
    elif pose == "wave":
        eyes = f"""
        <ellipse cx="206" cy="218" rx="14" ry="18" fill="{NAVY}"/>
        <ellipse cx="306" cy="218" rx="14" ry="18" fill="{NAVY}"/>
        <circle cx="201" cy="211" r="5" fill="{CREAM}"/>
        <circle cx="301" cy="211" r="5" fill="{CREAM}"/>
        <circle cx="211" cy="224" r="2.4" fill="{CREAM}"/>
        <circle cx="311" cy="224" r="2.4" fill="{CREAM}"/>
        """
    else:
        eyes = f"""
        <ellipse cx="206" cy="220" rx="14.5" ry="19" fill="{NAVY}"/>
        <ellipse cx="306" cy="220" rx="14.5" ry="19" fill="{NAVY}"/>
        <circle cx="201" cy="212" r="5.2" fill="{CREAM}"/>
        <circle cx="301" cy="212" r="5.2" fill="{CREAM}"/>
        <circle cx="211" cy="226" r="2.5" fill="{CREAM}"/>
        <circle cx="311" cy="226" r="2.5" fill="{CREAM}"/>
        """

    if pose == "wave":
        right_arm = f"""
        <!-- Raised friendly waving paw clear of right ear -->
        <g transform="translate(342,354) rotate(56)">
          <path d="M-18 6 C-24 -52 -16 -98 6 -104 C28 -110 38 -68 28 10 Z"
                fill="#E8B986" stroke="{INK}" stroke-width="5.5" stroke-linejoin="round"/>
          <ellipse cx="7" cy="-98" rx="24" ry="20" fill="#FCEFD4" stroke="{INK}" stroke-width="4.8"/>
          <ellipse cx="-3" cy="-102" rx="5" ry="4" fill="#E89A94"/>
          <ellipse cx="7" cy="-106" rx="5" ry="4" fill="#E89A94"/>
          <ellipse cx="17" cy="-102" rx="5" ry="4" fill="#E89A94"/>
          <ellipse cx="7" cy="-91" rx="8" ry="6" fill="#E89A94"/>
        </g>
        <!-- Tiny warm joy sparkles beside waving paw -->
        <polygon points="462,238 468,250 480,255 468,260 462,272 456,260 444,255 456,250" fill="#F4CF65" stroke="{INK}" stroke-width="2.6"/>
        <circle cx="448" cy="214" r="5" fill="#F4CF65" stroke="{INK}" stroke-width="2"/>
        """
        left_arm = f"""
        <path d="M180 342 Q166 402 174 468 Q194 476 216 468 Q214 408 210 350 Z"
              fill="#E8B986" stroke="{INK}" stroke-width="5.5" stroke-linejoin="round"/>
        """
    else:
        left_arm = f"""
        <path d="M180 342 Q166 402 174 468 Q194 476 216 468 Q214 408 210 350 Z"
              fill="#E8B986" stroke="{INK}" stroke-width="5.5" stroke-linejoin="round"/>
        """
        right_arm = f"""
        <path d="M332 342 Q346 402 338 468 Q318 476 296 468 Q298 408 302 350 Z"
              fill="#E8B986" stroke="{INK}" stroke-width="5.5" stroke-linejoin="round"/>
        """

    inner = f"""
    <!-- Tail -->
    {tail}

    <!-- Floppy Caramel Ears -->
    <g>
      <path d="M138 148 C96 142 74 202 82 264 C88 298 118 312 138 292 C154 274 152 202 150 162 Z"
            fill="#C78A5B" stroke="{INK}" stroke-width="5.5" stroke-linejoin="round"/>
      <path d="M126 178 C108 184 98 228 104 264 C112 278 128 272 134 252 Z"
            fill="#ECAC9F"/>

      <path d="M374 148 C416 142 438 202 430 264 C424 298 394 312 374 292 C358 274 360 202 362 162 Z"
            fill="#C78A5B" stroke="{INK}" stroke-width="5.5" stroke-linejoin="round"/>
      <path d="M386 178 C404 184 414 228 408 264 C400 278 384 272 378 252 Z"
            fill="#ECAC9F"/>
    </g>

    <!-- Plump Seated Puppy Torso & Belly -->
    <path d="M168 326 C152 384 154 446 184 474 L328 474 C358 446 360 384 344 326 Z"
          fill="#DEAA74" stroke="{INK}" stroke-width="5.5" stroke-linejoin="round"/>
    <ellipse cx="256" cy="404" rx="58" ry="62" fill="#FCEFD4"/>

    <!-- Seated Hind Paws firmly resting flat along bottom -->
    <g>
      <ellipse cx="168" cy="466" rx="46" ry="26" fill="#E8B986" stroke="{INK}" stroke-width="5.5"/>
      <ellipse cx="344" cy="466" rx="46" ry="26" fill="#E8B986" stroke="{INK}" stroke-width="5.5"/>
      <ellipse cx="164" cy="470" rx="22" ry="12" fill="#FCEFD4"/>
      <ellipse cx="348" cy="470" rx="22" ry="12" fill="#FCEFD4"/>
      <path d="M148 476 L154 464 M168 478 L170 464" stroke="{INK}" stroke-width="3.2" stroke-linecap="round"/>
      <path d="M342 478 L344 464 M360 476 L356 464" stroke="{INK}" stroke-width="3.2" stroke-linecap="round"/>
    </g>

    <!-- Front Paws / Arms -->
    {left_arm}
    {right_arm}
    {"" if pose == "wave" else '''
    <ellipse cx="194" cy="472" rx="28" ry="18" fill="#FCEFD4" stroke="#5B463B" stroke-width="4.5"/>
    <ellipse cx="318" cy="472" rx="28" ry="18" fill="#FCEFD4" stroke="#5B463B" stroke-width="4.5"/>
    '''}
    {f'<ellipse cx="194" cy="472" rx="28" ry="18" fill="#FCEFD4" stroke="{INK}" stroke-width="4.5"/>' if pose == "wave" else ""}

    <!-- Cute Terracotta-Rose Neckerchief + Buttercup Star Charm -->
    <path d="M180 314 Q256 346 332 314 Q346 342 320 356 L256 388 L192 356 Q166 342 180 314 Z"
          fill="#E2857E" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>
    <path d="M214 334 Q256 352 298 334" fill="none" stroke="#F8D7CE" stroke-width="4" stroke-linecap="round"/>
    <polygon points="256,368 262,380 276,382 266,391 268,404 256,398 244,404 246,391 236,382 250,380"
             fill="#F4CF65" stroke="{INK}" stroke-width="3.5" stroke-linejoin="round"/>

    <!-- Warm Head & Expressive Face -->
    <ellipse cx="256" cy="224" rx="134" ry="104" fill="#E8B986" stroke="{INK}" stroke-width="5.5"/>
    <!-- Two-plane soft head crown highlight -->
    <ellipse cx="242" cy="168" rx="88" ry="34" fill="#F2C899" opacity="0.65"/>
    <!-- Fluffy cheek tufts -->
    <path d="M126 232 Q112 240 124 252 Q114 264 132 266" fill="#E8B986" stroke="{INK}" stroke-width="4.5" stroke-linecap="round"/>
    <path d="M386 232 Q400 240 388 252 Q398 264 380 266" fill="#E8B986" stroke="{INK}" stroke-width="4.5" stroke-linecap="round"/>
    <!-- Fluffy head curl -->
    <path d="M236 122 Q248 92 272 114 Q282 104 282 124" fill="#E8B986" stroke="{INK}" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>

    <!-- Soft Cream Muzzle Patch -->
    <ellipse cx="256" cy="264" rx="74" ry="44" fill="#FDF2D8"/>
    <!-- Cute Eyebrow Spots (classic Aussie puppy charm) -->
    <ellipse cx="204" cy="182" rx="18" ry="9" transform="rotate(-10 204 182)" fill="#FCEFD4"/>
    <ellipse cx="308" cy="182" rx="18" ry="9" transform="rotate(10 308 182)" fill="#FCEFD4"/>

    <!-- Rosy Cheeks -->
    <ellipse cx="168" cy="252" rx="18" ry="10" fill="#EC9A92" opacity="0.72"/>
    <ellipse cx="344" cy="252" rx="18" ry="10" fill="#EC9A92" opacity="0.72"/>

    <!-- Eyes -->
    {eyes}

    <!-- Button Nose & Joyful Open Smile -->
    <ellipse cx="256" cy="244" rx="16" ry="11" fill="{INK}"/>
    <ellipse cx="251" cy="240" rx="5" ry="2.8" fill="#A08575"/>
    <path d="M256 255 L256 266" stroke="{INK}" stroke-width="4.5" stroke-linecap="round"/>
    <path d="M232 264 Q244 276 256 266 Q268 276 280 264" fill="none" stroke="{INK}" stroke-width="4.8" stroke-linecap="round" stroke-linejoin="round"/>
    <path d="M242 272 Q256 296 270 272 Z" fill="#DA7D7E" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
    <ellipse cx="256" cy="282" rx="7" ry="4" fill="#F2ACA9"/>
    """
    return wrap_mascot_svg(inner)
