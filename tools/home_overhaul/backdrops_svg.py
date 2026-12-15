"""Rich layered Bluey/picture-book SVG2 village lane backdrops (2048x1536).

Strict ground-plane contract shared across all 4 neighborhoods:
- Sky, clouds & sunlit horizon: y = 0..760
- Layered hills & distant tree silhouettes: y = 560..1040
- Framing trees/fences/trellises/planters ONLY in left/right edges (x < 310 or x > 1738)
- Open sunlit meadow/courtyard skirt: y = 980..1085
- Wide horizontal flat promenade (cobblestone/flagstone/boardwalk): y = 1070..1382 (69.7%..90%)
  Keeping y = 1136..1165 (74%..76%) completely uncluttered so cottages seat squarely onto the path!
- Foreground meadow grass/blossoms (or creek lily corners): y = 1368..1536
- ZERO buildings, ZERO characters, ZERO text, ZERO near-black (#2C..#3F avoided; outlines >= #544237).
"""
from __future__ import annotations


COCOA_INK = "#5B463B"
SOFT_INK = "#6E584B"


def wrap_backdrop_svg(defs: str, body: str, script: str = "", bg: str = "#FDF8EE") -> str:
    return f"""<!DOCTYPE html>
<html><head><meta charset="utf-8"><style>
html, body {{ margin:0; padding:0; width:2048px; height:1536px; overflow:hidden; background:{bg}; }}
svg {{ display:block; width:2048px; height:1536px; shape-rendering:geometricPrecision; }}
</style></head><body>
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 2048 1536" width="2048" height="1536">
  <defs>
    <filter id="softShadow" x="-12%" y="-12%" width="128%" height="128%">
      <feDropShadow dx="0" dy="6" stdDeviation="6" flood-color="#5B463B" flood-opacity="0.16"/>
    </filter>
    <filter id="treeShadow" x="-10%" y="-10%" width="124%" height="124%">
      <feDropShadow dx="4" dy="8" stdDeviation="7" flood-color="#4D5F4A" flood-opacity="0.18"/>
    </filter>
    {defs}
  </defs>
  {body}
</svg>
<script>
(() => {{
const NS = "http://www.w3.org/2000/svg";
function el(tag, attrs, parent) {{
  const n = document.createElementNS(NS, tag);
  for (const [k, v] of Object.entries(attrs)) n.setAttribute(k, v);
  if (parent) parent.appendChild(n);
  return n;
}}
function prng(seed) {{
  let s = seed >>> 0;
  return () => {{ s = (s * 1664525 + 1013904223) >>> 0; return s / 4294967296; }};
}}
{script}
}})();
</script>
</body></html>"""


def _cloud(cx: float, cy: float, scale: float = 1.0, body: str = "#FFFDF4", shade: str = "#F5EAD0") -> str:
    return f"""
    <g transform="translate({cx},{cy}) scale({scale})">
      <path d="M-150 28 C-168 28 -178 12 -166 -8 C-156 -24 -132 -28 -114 -20
               C-102 -64 -52 -88 -6 -74 C22 -94 74 -84 94 -48
               C126 -54 162 -34 168 0 C176 24 156 38 130 38 L-134 38 C-144 38 -150 34 -150 28 Z"
            fill="{shade}" stroke="{SOFT_INK}" stroke-width="2.2" stroke-opacity="0.22"/>
      <path d="M-144 18 C-158 18 -164 4 -154 -12 C-144 -24 -122 -26 -108 -18
               C-96 -58 -48 -80 -6 -68 C22 -86 70 -76 88 -42
               C118 -48 150 -28 156 2 C160 18 144 26 124 26 L-126 26 C-136 26 -144 22 -144 18 Z"
            fill="{body}"/>
    </g>"""


def _eucalyptus_tree(x: float, foot_y: float, flip: int = 1, scale: float = 1.0,
                     canopy_deep: str = "#69976B", canopy_mid: str = "#84B278",
                     canopy_lit: str = "#A8CD88") -> str:
    """Rich multi-cluster sunlit Australian eucalyptus gum tree rooted firmly at foot_y."""
    return f"""
    <g transform="translate({x},{foot_y}) scale({flip * scale},{scale})">
      <!-- Grounded root shadow -->
      <ellipse cx="0" cy="4" rx="115" ry="20" fill="#5D7249" fill-opacity="0.24"/>
      <!-- Trunk & forks -->
      <path d="M-34 0 Q-26 -180 -22 -360 Q-48 -440 -105 -520 L-74 -538 Q-28 -464 -4 -404
               Q28 -476 84 -545 L112 -522 Q54 -450 28 -362 Q30 -180 42 0 Z"
            fill="#C79E7B" stroke="{COCOA_INK}" stroke-width="4" stroke-linejoin="round"/>
      <!-- Bark patches (characteristic gum tree mottling) -->
      <path d="M-14 -45 Q-8 -135 -10 -225 Q4 -215 6 -125 Q8 -60 -2 -35 Z" fill="#E3C4A4" opacity="0.85"/>
      <path d="M12 -250 Q20 -310 18 -368 Q6 -358 4 -295 Z" fill="#A67F5E" opacity="0.72"/>
      <path d="M-16 -275 Q-22 -335 -18 -390 Q-6 -372 -8 -310 Z" fill="#E8CFB1" opacity="0.75"/>
      <!-- Back deep foliage cloud -->
      <g filter="url(#treeShadow)">
        <path d="M-210 -480 C-238 -565 -192 -655 -112 -670 C-88 -748 16 -776 84 -730
                 C164 -758 242 -692 222 -612 C264 -556 236 -460 156 -444
                 C128 -394 42 -384 -16 -414 C-92 -382 -190 -408 -210 -480 Z"
              fill="{canopy_deep}" stroke="{COCOA_INK}" stroke-width="4" stroke-linejoin="round"/>
      </g>
      <!-- Mid sunlit eucalyptus clusters -->
      <path d="M-185 -508 C-204 -575 -158 -640 -90 -645 C-62 -710 34 -725 82 -680
               C148 -698 202 -642 184 -575 C215 -530 185 -462 122 -454
               C84 -420 14 -422 -24 -450 C-94 -426 -170 -450 -185 -508 Z"
            fill="{canopy_mid}"/>
      <!-- Top sunlit cream-green canopy crowns -->
      <path d="M-112 -608 C-122 -656 -74 -696 -20 -686 C12 -734 94 -726 122 -676
               C164 -668 182 -624 152 -592 C110 -574 36 -578 -18 -586
               C-64 -574 -102 -584 -112 -608 Z"
            fill="{canopy_lit}"/>
      <ellipse cx="-112" cy="-510" rx="54" ry="38" fill="{canopy_lit}" opacity="0.88"/>
      <ellipse cx="118" cy="-522" rx="50" ry="36" fill="{canopy_lit}" opacity="0.85"/>
      <!-- Hanging gum-leaf clusters & inner foliage arcs -->
      <path d="M-142 -540 Q-110 -562 -78 -542" fill="none" stroke="#59835C" stroke-width="4" stroke-linecap="round" opacity="0.55"/>
      <path d="M-30 -632 Q8 -656 48 -632" fill="none" stroke="#6E9C69" stroke-width="4" stroke-linecap="round" opacity="0.55"/>
      <path d="M62 -565 Q98 -584 134 -562" fill="none" stroke="#59835C" stroke-width="4" stroke-linecap="round" opacity="0.55"/>
      <!-- Little pastel gum blossoms -->
      <circle cx="-118" cy="-545" r="10" fill="#F6C5BD" stroke="{COCOA_INK}" stroke-width="2.2"/>
      <circle cx="96" cy="-592" r="9" fill="#FCE588" stroke="{COCOA_INK}" stroke-width="2.2"/>
      <circle cx="26" cy="-512" r="10" fill="#F6C5BD" stroke="{COCOA_INK}" stroke-width="2.2"/>
      <circle cx="-46" cy="-642" r="8" fill="#FFF7DA" stroke="{COCOA_INK}" stroke-width="2"/>
    </g>"""


def _picket_fence(x0: float, x1: float, y_bottom: float, flip_shadow: float = 1.0) -> str:
    """Clean storybook white timber picket fence spanning x0..x1 seated on y_bottom."""
    parts = [
        f'<rect x="{x0}" y="{y_bottom - 122}" width="{x1 - x0}" height="18" rx="4" fill="#E8DCC3" stroke="{COCOA_INK}" stroke-width="3"/>',
        f'<rect x="{x0}" y="{y_bottom - 52}" width="{x1 - x0}" height="18" rx="4" fill="#E8DCC3" stroke="{COCOA_INK}" stroke-width="3"/>',
    ]
    step = 42
    x = x0 + 6
    while x + 28 <= x1:
        parts.append(
            f'<path d="M{x} {y_bottom} L{x} {y_bottom - 142} L{x + 14} {y_bottom - 160} '
            f'L{x + 28} {y_bottom - 142} L{x + 28} {y_bottom} Z" '
            f'fill="#FDF7EA" stroke="{COCOA_INK}" stroke-width="3" stroke-linejoin="round"/>'
        )
        x += step
    # Sturdy end post
    px = x1 - 46 if flip_shadow > 0 else x0
    parts.append(
        f'<rect x="{px}" y="{y_bottom - 178}" width="44" height="178" rx="8" fill="#F2E7CF" stroke="{COCOA_INK}" stroke-width="3.5"/>'
        f'<rect x="{px - 4}" y="{y_bottom - 186}" width="52" height="18" rx="7" fill="#FDF8EC" stroke="{COCOA_INK}" stroke-width="3.5"/>'
    )
    return "\n".join(parts)


def bg_meadow_svg() -> str:
    defs = """
    <linearGradient id="meadowSky" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#8ECBE6"/>
      <stop offset="52%" stop-color="#CBE8F3"/>
      <stop offset="100%" stop-color="#FDF7E6"/>
    </linearGradient>
    <radialGradient id="sunHalo" cx="0.82" cy="0.18" r="0.34">
      <stop offset="0%" stop-color="#FFF7CE" stop-opacity="0.95"/>
      <stop offset="45%" stop-color="#FBE9A6" stop-opacity="0.38"/>
      <stop offset="100%" stop-color="#FDF7E6" stop-opacity="0"/>
    </radialGradient>
    <linearGradient id="hillFar" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#B9D6BA"/>
      <stop offset="100%" stop-color="#9FC59E"/>
    </linearGradient>
    <linearGradient id="hillMid" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#9EC790"/>
      <stop offset="100%" stop-color="#84B179"/>
    </linearGradient>
    <linearGradient id="meadowGrass" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#C8DB87"/>
      <stop offset="45%" stop-color="#B4CC73"/>
      <stop offset="100%" stop-color="#9BBD66"/>
    </linearGradient>
    <linearGradient id="cobbleBase" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#DFBA8A"/>
      <stop offset="22%" stop-color="#F2D7A8"/>
      <stop offset="78%" stop-color="#F5DFB5"/>
      <stop offset="100%" stop-color="#D9B384"/>
    </linearGradient>
    <linearGradient id="foreGrass" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#AAC66F"/>
      <stop offset="100%" stop-color="#8CAE5D"/>
    </linearGradient>
    """

    body = f"""
    <!-- Sunlit Sky + Morning Sunbeams -->
    <rect width="2048" height="1060" fill="url(#meadowSky)"/>
    <rect width="2048" height="900" fill="url(#sunHalo)"/>
    <g opacity="0.28">
      <polygon points="1640,180 1840,180 980,1080 620,1080" fill="#FFFCEE"/>
      <polygon points="1540,160 1630,160 440,1080 230,1080" fill="#FFFCEE"/>
      <polygon points="1790,220 1920,220 1620,1080 1320,1080" fill="#FFFCEE"/>
    </g>
    <!-- Sun Disc -->
    <circle cx="1685" cy="212" r="98" fill="#FCE99F" fill-opacity="0.55"/>
    <circle cx="1685" cy="212" r="70" fill="#FFF5C4" stroke="#E9CA70" stroke-width="3"/>

    <!-- Plump Storybook Clouds -->
    {_cloud(395, 220, 1.18)}
    {_cloud(960, 168, 0.92)}
    {_cloud(1365, 265, 0.85)}
    {_cloud(690, 355, 0.68)}

    <!-- Layered Rolling Australian Hills (Far, Mid, Near) -->
    <path d="M-20 790 Q280 645 620 725 Q980 808 1340 688 Q1690 572 2068 725 L2068 1120 L-20 1120 Z"
          fill="url(#hillFar)" stroke="#7EA482" stroke-width="2.5" stroke-opacity="0.45"/>
    <!-- Distant hill tree copses (tiny & soft so cottages stay hero) -->
    <g opacity="0.72" fill="#8DB78D">
      <circle cx="520" cy="692" r="34"/><circle cx="554" cy="702" r="26"/><circle cx="488" cy="704" r="24"/>
      <circle cx="1510" cy="638" r="38"/><circle cx="1548" cy="648" r="28"/><circle cx="1474" cy="650" r="26"/>
    </g>
    <path d="M-20 845 Q360 765 760 830 Q1140 890 1560 792 Q1840 732 2068 815 L2068 1120 L-20 1120 Z"
          fill="url(#hillMid)" stroke="#6C9565" stroke-width="3" stroke-opacity="0.45"/>

    <!-- Open Sunlit Meadow Skirt behind the promenade -->
    <path d="M-20 960 Q512 924 1024 946 Q1536 968 2068 938 L2068 1120 L-20 1120 Z"
          fill="url(#meadowGrass)" stroke="#759A5A" stroke-width="3"/>

    <!-- Framing Left & Right White Picket Fences (strictly outside central cottage stage) -->
    {_picket_fence(-10, 295, 1086, 1)}
    {_picket_fence(1753, 2058, 1086, -1)}

    <!-- Wide Flat Horizontal Cobblestone Promenade (y = 1070..1382, completely clear for seated cottages!) -->
    <path d="M-20 1072 Q512 1064 1024 1068 Q1536 1072 2068 1066 L2068 1384 Q1536 1390 1024 1386 Q512 1382 -20 1388 Z"
          fill="url(#cobbleBase)"/>
    <!-- Crisp sunlit path curb lines -->
    <path d="M-20 1072 Q512 1064 1024 1068 Q1536 1072 2068 1066" fill="none" stroke="{COCOA_INK}" stroke-width="3.5" stroke-opacity="0.45"/>
    <path d="M-20 1384 Q512 1378 1024 1382 Q1536 1386 2068 1380" fill="none" stroke="{COCOA_INK}" stroke-width="3.5" stroke-opacity="0.45"/>
    <g id="cobbles"></g>

    <!-- Foreground Sunlit Grass Verge (y = 1380..1536) -->
    <path d="M-20 1384 Q512 1376 1024 1382 Q1536 1388 2068 1380 L2068 1546 L-20 1546 Z"
          fill="url(#foreGrass)" stroke="#6D8E4A" stroke-width="3.2"/>
    <g id="foregroundFlowers"></g>

    <!-- Framing Eucalyptus Gum Trees & Garden Bushes ONLY at far left & far right edges -->
    {_eucalyptus_tree(108, 1094, flip=1, scale=1.02)}
    {_eucalyptus_tree(1938, 1096, flip=-1, scale=1.0)}
    <g id="edgeBushes"></g>
    """

    script = f"""
    const r1 = prng(20261215);
    const cobbles = document.getElementById("cobbles");
    const stoneColors = ["#F8E5BE", "#F2D5A3", "#ECD09F", "#FBECCF", "#EAD1A6"];
    // Organic staggered cobblestone rows across y=1086..1366
    const rowYs = [1096, 1138, 1182, 1228, 1274, 1320, 1358];
    for (let ri = 0; ri < rowYs.length; ri++) {{
      let x = (ri % 2 === 0) ? -10 : 38;
      const baseY = rowYs[ri];
      while (x < 2060) {{
        const w = 68 + r1() * 44;
        const h = 24 + r1() * 11;
        const y = baseY + (r1() - 0.5) * 8;
        const col = stoneColors[Math.floor(r1() * stoneColors.length)];
        el("rect", {{
          x: x.toFixed(1), y: (y - h / 2).toFixed(1),
          width: w.toFixed(1), height: h.toFixed(1),
          rx: (h * 0.44).toFixed(1),
          fill: col,
          stroke: "{SOFT_INK}", "stroke-width": "2.2", "stroke-opacity": "0.34"
        }}, cobbles);
        x += w + 10 + r1() * 12;
      }}
    }}

    // Framing wildflowers & garden shrubs strictly at x < 285 and x > 1763
    const bushes = document.getElementById("edgeBushes");
    const bushSpecs = [
      [54, 1092, 68, "#6E9D68"], [152, 1098, 56, "#83B275"], [238, 1096, 44, "#97C182"],
      [1994, 1094, 68, "#6E9D68"], [1896, 1098, 56, "#83B275"], [1810, 1096, 44, "#97C182"]
    ];
    for (const [bx, by, br, bc] of bushSpecs) {{
      el("ellipse", {{ cx: bx, cy: by - br * 0.35, rx: br, ry: br * 0.72, fill: bc, stroke: "{COCOA_INK}", "stroke-width": "3" }}, bushes);
    }}
    const edgePos = [[82,1045,"#F2A39D"],[148,1035,"#F4CF65"],[224,1060,"#D6A8D9"],[1825,1058,"#F2A39D"],[1892,1036,"#F4CF65"],[1958,1048,"#A5D1E4"]];
    for (const [fx, fy, fc] of edgePos) {{
      for (let a = 0; a < 5; a++) {{
        const ang = a * Math.PI * 0.4;
        el("circle", {{ cx: (fx + Math.cos(ang)*10).toFixed(1), cy: (fy + Math.sin(ang)*10).toFixed(1), r: "7", fill: fc, stroke: "{COCOA_INK}", "stroke-width": "1.8" }}, bushes);
      }}
      el("circle", {{ cx: fx, cy: fy, r: "5.5", fill: "#F7D96D" }}, bushes);
    }}

    // Foreground meadow grass tufts & tiny daisies along y = 1396..1512
    const fg = document.getElementById("foregroundFlowers");
    for (let i = 0; i < 48; i++) {{
      const gx = 32 + r1() * 1984;
      const gy = 1404 + r1() * 108;
      el("path", {{
        d: `M${{gx.toFixed(1)}} ${{gy.toFixed(1)}} Q${{(gx-7).toFixed(1)}} ${{(gy-18).toFixed(1)}} ${{(gx-11).toFixed(1)}} ${{(gy-26).toFixed(1)}} `
         + `M${{gx.toFixed(1)}} ${{gy.toFixed(1)}} Q${{(gx+2).toFixed(1)}} ${{(gy-22).toFixed(1)}} ${{(gx+4).toFixed(1)}} ${{(gy-30).toFixed(1)}} `
         + `M${{gx.toFixed(1)}} ${{gy.toFixed(1)}} Q${{(gx+9).toFixed(1)}} ${{(gy-16).toFixed(1)}} ${{(gx+14).toFixed(1)}} ${{(gy-24).toFixed(1)}}`,
        fill: "none", stroke: "#698D47", "stroke-width": "3.2", "stroke-linecap": "round"
      }}, fg);
      if (i % 2 === 0) {{
        const petal = (i % 4 === 0) ? "#FFFDF5" : "#FCE297";
        const fx = gx + 3, fy = gy - 26;
        for (let p = 0; p < 5; p++) {{
          const a = p * Math.PI * 0.4;
          el("circle", {{ cx: (fx + Math.cos(a)*7.5).toFixed(1), cy: (fy + Math.sin(a)*7.5).toFixed(1), r: "5.2", fill: petal, stroke: "{SOFT_INK}", "stroke-width": "1.6", "stroke-opacity": "0.45" }}, fg);
        }}
        el("circle", {{ cx: fx.toFixed(1), cy: fy.toFixed(1), r: "4.5", fill: "#F2AE52" }}, fg);
      }}
    }}
    """
    return wrap_backdrop_svg(defs, body, script, bg="#CBE8F3")


def _rose_arbor_tree(x: float, foot_y: float, flip: int = 1) -> str:
    """Sunlit rose garden trellis arch & lush bougainvillea canopy framing terrace wings."""
    return f"""
    <g transform="translate({x},{foot_y}) scale({flip},1)">
      <ellipse cx="40" cy="4" rx="120" ry="20" fill="#7D6B5E" fill-opacity="0.22"/>
      <!-- White Timber Trellis Arbor Post & Beams -->
      <rect x="-20" y="-560" width="32" height="560" rx="6" fill="#FAF2E2" stroke="{COCOA_INK}" stroke-width="3.8"/>
      <rect x="132" y="-510" width="28" height="510" rx="6" fill="#EFE4CC" stroke="{COCOA_INK}" stroke-width="3.8"/>
      <path d="M-40 -555 Q72 -628 190 -520 L190 -488 Q72 -586 -40 -520 Z"
            fill="#FDF8EE" stroke="{COCOA_INK}" stroke-width="3.8" stroke-linejoin="round"/>
      <!-- Climbing Foliage & Rose Clusters -->
      <g filter="url(#treeShadow)">
        <ellipse cx="20" cy="-460" rx="108" ry="86" fill="#6E9E6E" stroke="{COCOA_INK}" stroke-width="3.8"/>
        <ellipse cx="110" cy="-420" rx="92" ry="74" fill="#82B278" stroke="{COCOA_INK}" stroke-width="3.8"/>
        <ellipse cx="-12" cy="-545" rx="96" ry="76" fill="#8CC082" stroke="{COCOA_INK}" stroke-width="3.8"/>
        <ellipse cx="78" cy="-548" rx="86" ry="68" fill="#A0CD8B"/>
      </g>
      <!-- Warm Rose & Bougainvillea Blossoms -->
      <circle cx="48" cy="-548" r="20" fill="#EA8E9D" stroke="{COCOA_INK}" stroke-width="2.8"/>
      <circle cx="116" cy="-444" r="18" fill="#F4A5B4" stroke="{COCOA_INK}" stroke-width="2.8"/>
      <circle cx="-18" cy="-454" r="19" fill="#EA8E9D" stroke="{COCOA_INK}" stroke-width="2.8"/>
      <circle cx="52" cy="-412" r="16" fill="#F9C5C8" stroke="{COCOA_INK}" stroke-width="2.5"/>
      <circle cx="-2" cy="-588" r="15" fill="#F9D57B" stroke="{COCOA_INK}" stroke-width="2.5"/>
      <!-- Terracotta Urn with Blooms at Post Foot -->
      <polygon points="104,-84 188,-84 176,0 116,0" fill="#D47E6B" stroke="{COCOA_INK}" stroke-width="3.5" stroke-linejoin="round"/>
      <rect x="96" y="-98" width="100" height="18" rx="6" fill="#E3927F" stroke="{COCOA_INK}" stroke-width="3.5"/>
      <ellipse cx="146" cy="-118" rx="48" ry="28" fill="#7DA872" stroke="{COCOA_INK}" stroke-width="3"/>
      <circle cx="128" cy="-126" r="12" fill="#F4A2AF" stroke="{COCOA_INK}" stroke-width="2.2"/>
      <circle cx="152" cy="-134" r="13" fill="#F7D677" stroke="{COCOA_INK}" stroke-width="2.2"/>
      <circle cx="170" cy="-118" r="11" fill="#F4A2AF" stroke="{COCOA_INK}" stroke-width="2.2"/>
    </g>"""


def bg_terrace_svg() -> str:
    defs = """
    <linearGradient id="terraceSky" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#F6CEBE"/>
      <stop offset="48%" stop-color="#FCE4CA"/>
      <stop offset="100%" stop-color="#FFF9EC"/>
    </linearGradient>
    <radialGradient id="terraceGlow" cx="0.22" cy="0.20" r="0.38">
      <stop offset="0%" stop-color="#FFF7D0" stop-opacity="0.96"/>
      <stop offset="50%" stop-color="#FADAA0" stop-opacity="0.40"/>
      <stop offset="100%" stop-color="#FFF9EC" stop-opacity="0"/>
    </radialGradient>
    <linearGradient id="flagstoneBase" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#E5C096"/>
      <stop offset="25%" stop-color="#F6DAB1"/>
      <stop offset="80%" stop-color="#F7E3BE"/>
      <stop offset="100%" stop-color="#DFB88D"/>
    </linearGradient>
    """
    body = f"""
    <!-- Golden Peach Afternoon Sky + Warm Sunbeams -->
    <rect width="2048" height="1060" fill="url(#terraceSky)"/>
    <rect width="2048" height="920" fill="url(#terraceGlow)"/>
    <g opacity="0.28">
      <polygon points="340,180 510,180 1280,1080 960,1080" fill="#FFFDF2"/>
      <polygon points="480,160 580,160 1660,1080 1440,1080" fill="#FFFDF2"/>
    </g>
    <circle cx="406" cy="218" r="92" fill="#FDE69F" fill-opacity="0.58"/>
    <circle cx="406" cy="218" r="66" fill="#FFF5C8" stroke="#E9C775" stroke-width="3"/>

    {_cloud(820, 178, 1.05, "#FFFDF5", "#F7E5D0")}
    {_cloud(1480, 238, 1.18, "#FFFDF5", "#F7E5D0")}
    {_cloud(1140, 326, 0.72, "#FFFDF5", "#F7E5D0")}

    <!-- Distant Lavender-Sage Hills & Sunlit Hedgerow -->
    <path d="M-20 800 Q340 660 720 742 Q1120 820 1510 692 Q1800 598 2068 725 L2068 1120 L-20 1120 Z"
          fill="#D4C2D9" stroke="#B39EB8" stroke-width="2.5" stroke-opacity="0.5"/>
    <path d="M-20 858 Q380 778 820 842 Q1260 902 1640 792 Q1880 734 2068 818 L2068 1120 L-20 1120 Z"
          fill="#9EC094" stroke="#789D6D" stroke-width="3" stroke-opacity="0.48"/>

    <!-- Cream Terrace Garden Lawn & Balustrade Wings -->
    <path d="M-20 966 Q512 938 1024 952 Q1536 966 2068 944 L2068 1120 L-20 1120 Z"
          fill="#BBD08A" stroke="#7A9A5E" stroke-width="3"/>
    <!-- Low cream balustrade walls on far wings -->
    <rect x="-10" y="998" width="295" height="80" rx="8" fill="#FAF0DA" stroke="{COCOA_INK}" stroke-width="3.2"/>
    <rect x="1763" y="998" width="295" height="80" rx="8" fill="#FAF0DA" stroke="{COCOA_INK}" stroke-width="3.2"/>

    <!-- Wide Flat Flagstone Terrace Promenade (y = 1070..1382) -->
    <path d="M-20 1072 L2068 1072 L2068 1384 L-20 1384 Z" fill="url(#flagstoneBase)"/>
    <line x1="-20" y1="1072" x2="2068" y2="1072" stroke="{COCOA_INK}" stroke-width="3.5" stroke-opacity="0.45"/>
    <line x1="-20" y1="1384" x2="2068" y2="1384" stroke="{COCOA_INK}" stroke-width="3.5" stroke-opacity="0.45"/>
    <g id="flagstones"></g>

    <!-- Foreground Rose-Dotted Garden Lawn (y = 1380..1536) -->
    <path d="M-20 1384 Q512 1378 1024 1382 Q1536 1388 2068 1380 L2068 1546 L-20 1546 Z"
          fill="#A9C474" stroke="#6E8F50" stroke-width="3.2"/>
    <g id="terraceFlowers"></g>

    <!-- Framing Rose Arbors strictly in far left & far right edges -->
    {_rose_arbor_tree(44, 1088, 1)}
    {_rose_arbor_tree(2004, 1088, -1)}
    """

    script = f"""
    const r = prng(20261216);
    const stones = document.getElementById("flagstones");
    const cols = ["#F8E7C7", "#F2D7AC", "#ECD0A4", "#FBF0D6"];
    const rows = [1082, 1138, 1196, 1256, 1316];
    for (let ri = 0; ri < rows.length; ri++) {{
      let x = (ri % 2 === 0) ? -14 : 62;
      const y = rows[ri];
      while (x < 2064) {{
        const w = 112 + r() * 58;
        const h = 48;
        const col = cols[Math.floor(r() * cols.length)];
        el("rect", {{
          x: x.toFixed(1), y: y.toFixed(1),
          width: w.toFixed(1), height: h, rx: "10",
          fill: col, stroke: "{SOFT_INK}", "stroke-width": "2.4", "stroke-opacity": "0.34"
        }}, stones);
        x += w + 8;
      }}
    }}
    const fg = document.getElementById("terraceFlowers");
    const petals = ["#F39BA8", "#F9D679", "#E7B4D4", "#FFFDF5"];
    for (let i = 0; i < 42; i++) {{
      const fx = 42 + r() * 1964;
      const fy = 1412 + r() * 98;
      el("ellipse", {{ cx: fx.toFixed(1), cy: (fy + 8).toFixed(1), rx: "18", ry: "9", fill: "#7DA765", stroke: "{SOFT_INK}", "stroke-width": "1.6", "stroke-opacity": "0.4" }}, fg);
      const pc = petals[i % petals.length];
      for (let k = 0; k < 5; k++) {{
        const a = k * Math.PI * 0.4;
        el("circle", {{ cx: (fx + Math.cos(a)*8).toFixed(1), cy: (fy + Math.sin(a)*8).toFixed(1), r: "5.5", fill: pc, stroke: "{SOFT_INK}", "stroke-width": "1.5", "stroke-opacity": "0.42" }}, fg);
      }}
      el("circle", {{ cx: fx.toFixed(1), cy: fy.toFixed(1), r: "4.5", fill: "#F6CE62" }}, fg);
    }}
    """
    return wrap_backdrop_svg(defs, body, script, bg="#FCE4CA")


def _potted_lemon_tree(x: float, foot_y: float, flip: int = 1) -> str:
    return f"""
    <g transform="translate({x},{foot_y}) scale({flip},1)">
      <ellipse cx="0" cy="4" rx="76" ry="15" fill="#7D6852" fill-opacity="0.22"/>
      <!-- Terracotta Planter -->
      <polygon points="-58,-126 58,-126 42,0 -42,0" fill="#DB856D" stroke="{COCOA_INK}" stroke-width="3.8" stroke-linejoin="round"/>
      <rect x="-66" y="-148" width="132" height="24" rx="7" fill="#E89780" stroke="{COCOA_INK}" stroke-width="3.8"/>
      <!-- Trunk -->
      <path d="M-16 -146 Q-12 -270 -8 -360 L12 -360 Q14 -270 18 -146 Z" fill="#AF815B" stroke="{COCOA_INK}" stroke-width="3.6"/>
      <!-- Lush Citrus Canopy -->
      <g filter="url(#treeShadow)">
        <ellipse cx="-68" cy="-420" rx="84" ry="74" fill="#6F9F69" stroke="{COCOA_INK}" stroke-width="3.6"/>
        <ellipse cx="66" cy="-418" rx="84" ry="74" fill="#6F9F69" stroke="{COCOA_INK}" stroke-width="3.6"/>
        <ellipse cx="0" cy="-488" rx="108" ry="86" fill="#82B273" stroke="{COCOA_INK}" stroke-width="3.8"/>
        <ellipse cx="-14" cy="-506" rx="74" ry="52" fill="#9EC781"/>
      </g>
      <!-- Sunny Lemons -->
      <ellipse cx="-58" cy="-428" rx="15" ry="12" transform="rotate(-18 -58 -428)" fill="#F5D15A" stroke="{COCOA_INK}" stroke-width="2.5"/>
      <ellipse cx="48" cy="-412" rx="15" ry="12" transform="rotate(14 48 -412)" fill="#F5D15A" stroke="{COCOA_INK}" stroke-width="2.5"/>
      <ellipse cx="-6" cy="-512" rx="14" ry="11" fill="#F5D15A" stroke="{COCOA_INK}" stroke-width="2.5"/>
      <ellipse cx="64" cy="-488" rx="14" ry="11" fill="#F5D15A" stroke="{COCOA_INK}" stroke-width="2.5"/>
    </g>"""


def bg_market_svg() -> str:
    defs = """
    <linearGradient id="marketSky" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#8EC8E5"/>
      <stop offset="55%" stop-color="#D9EFF6"/>
      <stop offset="100%" stop-color="#FDF7E5"/>
    </linearGradient>
    <linearGradient id="piazzaBase" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#E2BA8A"/>
      <stop offset="25%" stop-color="#F4D9AC"/>
      <stop offset="80%" stop-color="#F7E2BC"/>
      <stop offset="100%" stop-color="#DBB284"/>
    </linearGradient>
    """
    body = f"""
    <!-- Crisp Morning Market Sky -->
    <rect width="2048" height="1060" fill="url(#marketSky)"/>
    {_cloud(520, 210, 1.05)}
    {_cloud(1360, 175, 1.15)}
    {_cloud(1020, 310, 0.72)}

    <!-- Distant Sunlit Hills -->
    <path d="M-20 806 Q380 682 780 760 Q1240 848 1660 704 Q1900 632 2068 730 L2068 1120 L-20 1120 Z"
          fill="#B6CFAF" stroke="#85A683" stroke-width="2.5" stroke-opacity="0.45"/>
    <path d="M-20 874 Q512 802 1024 854 Q1536 904 2068 824 L2068 1120 L-20 1120 Z"
          fill="#99BF89" stroke="#719764" stroke-width="3" stroke-opacity="0.45"/>

    <!-- Market Lawn Edge -->
    <path d="M-20 976 L2068 976 L2068 1120 L-20 1120 Z" fill="#BED284" stroke="#7B9B5B" stroke-width="3"/>

    <!-- Sunlit Village Piazza Cobblestones (y = 1070..1382) -->
    <rect x="-20" y="1072" width="2088" height="312" fill="url(#piazzaBase)"/>
    <!-- Warm Brick Plaza Border Rows -->
    <rect x="-20" y="1072" width="2088" height="22" fill="#DE9984" stroke="{COCOA_INK}" stroke-width="3"/>
    <rect x="-20" y="1362" width="2088" height="22" fill="#DE9984" stroke="{COCOA_INK}" stroke-width="3"/>
    <g id="marketTiles"></g>

    <!-- Foreground Herb & Daisy Verge (y = 1384..1536) -->
    <rect x="-20" y="1384" width="2088" height="162" fill="#A6C470" stroke="#6E8E4C" stroke-width="3"/>
    <g id="marketFlowers"></g>

    <!-- Festive Pastel Pennant Bunting high in upper sky corners (clear of cottage roofs) -->
    <g id="bunting"></g>

    <!-- Framing Potted Lemon Trees strictly on far wings -->
    {_potted_lemon_tree(118, 1086, 1)}
    {_potted_lemon_tree(1930, 1086, -1)}
    """

    script = f"""
    const r = prng(20261217);
    const tiles = document.getElementById("marketTiles");
    const cols = ["#F9E9CA", "#F4DCB2", "#EDD0A2", "#FCF1D9"];
    for (let ry = 1106; ry < 1344; ry += 56) {{
      let x = (Math.floor(ry / 56) % 2 === 0) ? -12 : 48;
      while (x < 2060) {{
        const w = 96 + r() * 34;
        const col = cols[Math.floor(r() * cols.length)];
        el("rect", {{
          x: x.toFixed(1), y: ry, width: w.toFixed(1), height: "46", rx: "8",
          fill: col, stroke: "{SOFT_INK}", "stroke-width": "2.2", "stroke-opacity": "0.32"
        }}, tiles);
        x += w + 8;
      }}
    }}

    // Corner festival bunting strings (y = 0..175)
    const bunting = document.getElementById("bunting");
    const flagCols = ["#E78A86", "#F4CF65", "#8AC7BC", "#9CB0E3", "#F3B397"];
    function drawGarland(x0, y0, x1, y1, sag) {{
      el("path", {{
        d: `M${{x0}} ${{y0}} Q${{(x0+x1)/2}} ${{(y0+y1)/2 + sag}} ${{x1}} ${{y1}}`,
        fill: "none", stroke: "{COCOA_INK}", "stroke-width": "3.5"
      }}, bunting);
      const count = 9;
      for (let i = 1; i < count; i++) {{
        const t = i / count;
        const px = (1-t)*(1-t)*x0 + 2*(1-t)*t*((x0+x1)/2) + t*t*x1;
        const py = (1-t)*(1-t)*y0 + 2*(1-t)*t*((y0+y1)/2 + sag) + t*t*y1;
        const fc = flagCols[i % flagCols.length];
        el("polygon", {{
          points: `${{(px-18).toFixed(1)}},${{py.toFixed(1)}} ${{(px+18).toFixed(1)}},${{(py+3).toFixed(1)}} ${{px.toFixed(1)}},${{(py+44).toFixed(1)}}`,
          fill: fc, stroke: "{COCOA_INK}", "stroke-width": "2.6", "stroke-linejoin": "round"
        }}, bunting);
      }}
    }}
    drawGarland(-20, 42, 610, 18, 86);
    drawGarland(1438, 18, 2068, 42, 86);

    const fg = document.getElementById("marketFlowers");
    for (let i = 0; i < 38; i++) {{
      const gx = 40 + r() * 1968;
      const gy = 1410 + r() * 98;
      el("path", {{
        d: `M${{gx.toFixed(1)}} ${{gy.toFixed(1)}} Q${{(gx-6).toFixed(1)}} ${{(gy-18).toFixed(1)}} ${{(gx-10).toFixed(1)}} ${{(gy-26).toFixed(1)}} `
         + `M${{gx.toFixed(1)}} ${{gy.toFixed(1)}} Q${{(gx+6).toFixed(1)}} ${{(gy-18).toFixed(1)}} ${{(gx+11).toFixed(1)}} ${{(gy-25).toFixed(1)}}`,
        fill: "none", stroke: "#698E49", "stroke-width": "3", "stroke-linecap": "round"
      }}, fg);
      if (i % 2 === 0) {{
        el("circle", {{ cx: (gx + 1).toFixed(1), cy: (gy - 22).toFixed(1), r: "7", fill: (i % 4 === 0) ? "#FFFDF5" : "#FCE28E", stroke: "{SOFT_INK}", "stroke-width": "1.6", "stroke-opacity": "0.4" }}, fg);
      }}
    }}
    """
    return wrap_backdrop_svg(defs, body, script, bg="#D9EFF6")


def _jacaranda_eucalyptus(x: float, foot_y: float, flip: int = 1) -> str:
    """Lush Australian lavender-blossom jacaranda & eucalyptus riverside tree."""
    return f"""
    <g transform="translate({x},{foot_y}) scale({flip},1)">
      <ellipse cx="0" cy="4" rx="115" ry="20" fill="#5D7452" fill-opacity="0.24"/>
      <path d="M-32 0 Q-26 -175 -20 -355 Q-52 -438 -102 -514 L-72 -532 Q-26 -460 -2 -398
               Q30 -472 86 -540 L114 -518 Q56 -446 28 -358 Q30 -175 40 0 Z"
            fill="#BF9674" stroke="{COCOA_INK}" stroke-width="4" stroke-linejoin="round"/>
      <g filter="url(#treeShadow)">
        <path d="M-208 -476 C-234 -562 -186 -654 -106 -668 C-78 -746 24 -770 92 -722
                 C168 -752 242 -688 220 -606 C262 -550 232 -454 152 -438
                 C122 -388 38 -378 -18 -408 C-94 -378 -188 -404 -208 -476 Z"
              fill="#72A486" stroke="{COCOA_INK}" stroke-width="4"/>
      </g>
      <path d="M-178 -508 C-198 -572 -152 -636 -86 -642 C-58 -706 38 -718 84 -674
               C148 -692 198 -636 180 -570 C210 -526 180 -460 118 -452
               C80 -418 12 -420 -24 -448 C-92 -424 -164 -448 -178 -508 Z"
            fill="#8DBE96"/>
      <!-- Soft Jacaranda Blossom Clouds -->
      <ellipse cx="-82" cy="-590" rx="68" ry="42" fill="#B5B4DF" opacity="0.92"/>
      <ellipse cx="64" cy="-606" rx="66" ry="40" fill="#C4C0E8" opacity="0.92"/>
      <ellipse cx="-24" cy="-492" rx="58" ry="34" fill="#B5B4DF" opacity="0.88"/>
      <circle cx="-102" cy="-586" r="10" fill="#E3DFF5" stroke="{COCOA_INK}" stroke-width="1.8"/>
      <circle cx="82" cy="-600" r="10" fill="#E3DFF5" stroke="{COCOA_INK}" stroke-width="1.8"/>
    </g>"""


def bg_creek_svg() -> str:
    defs = """
    <linearGradient id="creekSky" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#87C6E5"/>
      <stop offset="52%" stop-color="#C9E9F3"/>
      <stop offset="100%" stop-color="#FCF7E6"/>
    </linearGradient>
    <linearGradient id="boardwalkBase" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#D4A676"/>
      <stop offset="22%" stop-color="#E6BF90"/>
      <stop offset="78%" stop-color="#E9C698"/>
      <stop offset="100%" stop-color="#C69464"/>
    </linearGradient>
    <linearGradient id="creekWater" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#82C7D6"/>
      <stop offset="100%" stop-color="#69B2C5"/>
    </linearGradient>
    """
    body = f"""
    <!-- Breezy Blue Creek Sky -->
    <rect width="2048" height="1060" fill="url(#creekSky)"/>
    {_cloud(430, 195, 1.12)}
    {_cloud(1100, 165, 0.94)}
    {_cloud(1610, 232, 1.06)}

    <!-- Distant Blue-Green Park Ranges -->
    <path d="M-20 795 Q320 650 690 735 Q1060 818 1450 688 Q1770 582 2068 720 L2068 1120 L-20 1120 Z"
          fill="#A8CBD0" stroke="#7CA4AA" stroke-width="2.5" stroke-opacity="0.45"/>
    <path d="M-20 860 Q410 778 860 842 Q1280 896 1680 792 Q1880 742 2068 820 L2068 1120 L-20 1120 Z"
          fill="#8DBA98" stroke="#6B9876" stroke-width="3" stroke-opacity="0.45"/>

    <!-- Park Lawn Skirt -->
    <path d="M-20 966 L2068 966 L2068 1120 L-20 1120 Z" fill="#AFCA86" stroke="#71935A" stroke-width="3"/>

    <!-- Wide Sunlit Honey-Timber Park Boardwalk (y = 1070..1382, dry & level for cottages!) -->
    <rect x="-20" y="1072" width="2088" height="312" fill="url(#boardwalkBase)"/>
    <rect x="-20" y="1068" width="2088" height="18" fill="#C49365" stroke="{COCOA_INK}" stroke-width="3"/>
    <rect x="-20" y="1370" width="2088" height="18" fill="#C49365" stroke="{COCOA_INK}" stroke-width="3"/>
    <g id="planks"></g>

    <!-- Foreground Mossy Meadow Bank + Sparkling Corner Creek Pools (center remains dry grass for mascot!) -->
    <rect x="-20" y="1384" width="2088" height="162" fill="#9BC073" stroke="#688A4F" stroke-width="3"/>
    <!-- Left & Right Foreground Creek Waters + Stone Banks + Lily Pads -->
    <path d="M-20 1408 Q260 1390 480 1438 Q620 1468 680 1546 L-20 1546 Z"
          fill="url(#creekWater)" stroke="#538D9D" stroke-width="3.5"/>
    <path d="M2068 1408 Q1788 1390 1568 1438 Q1428 1468 1368 1546 L2068 1546 Z"
          fill="url(#creekWater)" stroke="#538D9D" stroke-width="3.5"/>
    <!-- Creek Ripples & Lotus Pads -->
    <ellipse cx="220" cy="1474" rx="46" ry="20" fill="#82B67B" stroke="{COCOA_INK}" stroke-width="2.5"/>
    <ellipse cx="420" cy="1496" rx="38" ry="16" fill="#82B67B" stroke="{COCOA_INK}" stroke-width="2.5"/>
    <circle cx="220" cy="1464" r="14" fill="#F4A4B5" stroke="{COCOA_INK}" stroke-width="2.2"/>
    <ellipse cx="1828" cy="1474" rx="46" ry="20" fill="#82B67B" stroke="{COCOA_INK}" stroke-width="2.5"/>
    <ellipse cx="1628" cy="1496" rx="38" ry="16" fill="#82B67B" stroke="{COCOA_INK}" stroke-width="2.5"/>
    <circle cx="1828" cy="1464" r="14" fill="#F4A4B5" stroke="{COCOA_INK}" stroke-width="2.2"/>
    <g id="creekTufts"></g>

    <!-- Framing Jacaranda & Eucalyptus Trees strictly on far left & far right edges -->
    {_jacaranda_eucalyptus(106, 1088, 1)}
    {_jacaranda_eucalyptus(1942, 1088, -1)}
    """

    script = f"""
    const r = prng(20261218);
    const planks = document.getElementById("planks");
    const plankCols = ["#F0CE9F", "#E8C190", "#E3B886", "#F4D6AA"];
    // Clean horizontal wooden deck boards with vertical joints & nail pegs
    const rows = [1090, 1138, 1186, 1234, 1282, 1330];
    for (let ri = 0; ri < rows.length; ri++) {{
      const y = rows[ri];
      let x = (ri % 2 === 0) ? -20 : 88;
      while (x < 2060) {{
        const w = 180 + r() * 90;
        const col = plankCols[Math.floor(r() * plankCols.length)];
        el("rect", {{
          x: x.toFixed(1), y: y, width: w.toFixed(1), height: "42", rx: "3",
          fill: col, stroke: "{SOFT_INK}", "stroke-width": "2.2", "stroke-opacity": "0.34"
        }}, planks);
        el("circle", {{ cx: (x + 12).toFixed(1), cy: (y + 12).toFixed(1), r: "2.4", fill: "{SOFT_INK}", "fill-opacity": "0.4" }}, planks);
        el("circle", {{ cx: (x + 12).toFixed(1), cy: (y + 30).toFixed(1), r: "2.4", fill: "{SOFT_INK}", "fill-opacity": "0.4" }}, planks);
        x += w + 4;
      }}
    }}
    const fg = document.getElementById("creekTufts");
    for (let i = 0; i < 24; i++) {{
      const gx = 680 + r() * 688;
      const gy = 1412 + r() * 96;
      el("path", {{
        d: `M${{gx.toFixed(1)}} ${{gy.toFixed(1)}} Q${{(gx-6).toFixed(1)}} ${{(gy-16).toFixed(1)}} ${{(gx-10).toFixed(1)}} ${{(gy-24).toFixed(1)}} `
         + `M${{gx.toFixed(1)}} ${{gy.toFixed(1)}} Q${{(gx+6).toFixed(1)}} ${{(gy-18).toFixed(1)}} ${{(gx+11).toFixed(1)}} ${{(gy-24).toFixed(1)}}`,
        fill: "none", stroke: "#5F8348", "stroke-width": "3", "stroke-linecap": "round"
      }}, fg);
      if (i % 2 === 0) {{
        el("circle", {{ cx: gx.toFixed(1), cy: (gy - 22).toFixed(1), r: "6.5", fill: "#FFFDF4", stroke: "{SOFT_INK}", "stroke-width": "1.6", "stroke-opacity": "0.45" }}, fg);
        el("circle", {{ cx: gx.toFixed(1), cy: (gy - 22).toFixed(1), r: "3", fill: "#F4CF65" }}, fg);
      }}
    }}
    """
    return wrap_backdrop_svg(defs, body, script, bg="#C9E9F3")
