"""SVG2 builders for 6 dense layered Bluey/storybook wool-felt boards (2048x1536) and 8-pocket tray (512x1536).

Strict fabric craft rules:
- Layered cut-felt planes with soft matte 2mm wool-ply depth shadows (NO heavy dark cartoon sticker outlines!)
- Crisp inner running & blanket embroidery stitches, tonal felt bevels, grounded contact shadows on seated props
- Sunlit Glimmie Australian storybook palette, zero near-black pixels, zero glossy vinyl sheen.
"""
from __future__ import annotations


COMMON_DEFS = """
  <defs>
    <!-- Soft matte 2mm wool-felt ply shadow (strictly diffused matte, zero gloss) -->
    <filter id="feltPly" x="-12%" y="-12%" width="128%" height="128%">
      <feDropShadow dx="0" dy="4" stdDeviation="4.5" flood-color="#5B4840" flood-opacity="0.22"/>
    </filter>
    <filter id="feltPlyBig" x="-12%" y="-12%" width="128%" height="128%">
      <feDropShadow dx="0" dy="7" stdDeviation="7.0" flood-color="#544139" flood-opacity="0.24"/>
    </filter>
    <filter id="feltInset" x="-8%" y="-8%" width="116%" height="116%">
      <feDropShadow dx="0" dy="3" stdDeviation="3.5" flood-color="#4F3D35" flood-opacity="0.18"/>
    </filter>
  </defs>
"""

STITCH_CREAM = 'fill="none" stroke="#FAF2E2" stroke-width="5" stroke-dasharray="15 12" stroke-linecap="round"'
STITCH_OAT = 'fill="none" stroke="#EFE1C7" stroke-width="4.5" stroke-dasharray="12 10" stroke-linecap="round"'
STITCH_GOLD = 'fill="none" stroke="#F4CF65" stroke-width="5" stroke-dasharray="14 11" stroke-linecap="round"'
STITCH_ROSE = 'fill="none" stroke="#E598A8" stroke-width="4.5" stroke-dasharray="13 10" stroke-linecap="round"'
STITCH_SAGE = 'fill="none" stroke="#BFE0BA" stroke-width="4.5" stroke-dasharray="13 10" stroke-linecap="round"'
STITCH_SKY = 'fill="none" stroke="#CBE7F7" stroke-width="4.5" stroke-dasharray="13 10" stroke-linecap="round"'
STITCH_TIMBER = 'fill="none" stroke="#A67F58" stroke-width="4.5" stroke-dasharray="12 10" stroke-linecap="round"'
TONAL_SEAM = 'stroke="#785E53" stroke-opacity="0.32" stroke-width="2.5" stroke-linejoin="round" stroke-linecap="round"'


def wrap_board_svg(body: str, bg: str = "#F4EBD9", script: str = "") -> str:
    return f"""<!DOCTYPE html>
<html><head><meta charset="utf-8"><style>
html, body {{ margin:0; padding:0; width:2048px; height:1536px; overflow:hidden; background:{bg}; }}
svg {{ display:block; width:2048px; height:1536px; }}
</style></head><body>
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 2048 1536" width="2048" height="1536">
{COMMON_DEFS}
{body}
<!-- Hand-sewn blanket-stitch felt board perimeter -->
<rect x="24" y="24" width="2000" height="1488" rx="34" fill="none" stroke="#FAF2E2" stroke-width="5.5" stroke-dasharray="22 16" stroke-linecap="round" opacity="0.82"/>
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
{script}
}})();
</script>
</body></html>"""


def board_princess_svg() -> str:
    body = f"""
    <!-- Warm Rose-Blush Quilted Felt Castle Parlour Wall -->
    <rect width="2048" height="1536" fill="#EAC1CE"/>
    <g id="quilt" opacity="0.30"></g>
    <!-- Wainscoting oat felt wall panel -->
    <rect x="0" y="900" width="2048" height="205" fill="#F2DEC8" {TONAL_SEAM}/>
    <line x1="20" y1="920" x2="2028" y2="920" {STITCH_TIMBER}/>

    <!-- Twin Tall Arched Windows overlooking Eucalyptus Kingdom Hills & Distant Castle -->
    <g filter="url(#feltPlyBig)">
      <!-- Left Arch -->
      <path d="M96 1086 L96 408 A252 252 0 0 1 600 408 L600 1086 Z" fill="#D092A6"/>
      <path d="M138 1086 L138 420 A210 210 0 0 1 558 420 L558 1086 Z" fill="#89C4E4"/>
      <clipPath id="winL"><path d="M138 1086 L138 420 A210 210 0 0 1 558 420 L558 1086 Z"/></clipPath>
      <g clip-path="url(#winL)">
        <!-- Distant lavender fairy-tale spire -->
        <rect x="386" y="545" width="76" height="230" fill="#B5B4DA"/>
        <polygon points="376,548 424,458 472,548" fill="#D4829C"/>
        <path d="M128 845 Q280 755 412 818 T590 792 L590 1090 L128 1090 Z" fill="#8CB88E"/>
        <path d="M128 938 Q340 870 578 938 L578 1090 L128 1090 Z" fill="#6F9F73"/>
        <path d="M140 946 Q340 886 568 946" {STITCH_CREAM}/>
        <path d="M204 486 C204 452 238 438 268 446 C288 408 352 408 374 444 C406 436 442 456 442 486 C442 508 424 516 402 516 L240 516 C216 516 204 504 204 486 Z" fill="#FDF6E8"/>
        <path d="M224 494 L424 494" {STITCH_OAT}/>
        <rect x="338" y="196" width="20" height="894" fill="#F2DEC6"/>
        <rect x="138" y="646" width="420" height="20" fill="#F2DEC6"/>
      </g>
      <!-- Left Draped Dusty-Berry Felt Curtains -->
      <path d="M116 1086 Q226 815 190 364 L108 364 L108 1086 Z" fill="#BC6D8A"/>
      <path d="M128 1068 Q204 815 174 386" {STITCH_GOLD}/>
      <rect x="104" y="742" width="92" height="24" rx="12" fill="#F4CF65"/>

      <!-- Right Arch -->
      <path d="M1448 1086 L1448 408 A252 252 0 0 1 1952 408 L1952 1086 Z" fill="#D092A6"/>
      <path d="M1490 1086 L1490 420 A210 210 0 0 1 1910 420 L1910 1086 Z" fill="#89C4E4"/>
      <clipPath id="winR"><path d="M1490 1086 L1490 420 A210 210 0 0 1 1910 420 L1910 1086 Z"/></clipPath>
      <g clip-path="url(#winR)">
        <circle cx="1792" cy="356" r="56" fill="#F4CF65"/>
        <circle cx="1792" cy="356" r="42" {STITCH_CREAM}/>
        <path d="M1480 842 Q1638 762 1782 820 T1924 795 L1924 1090 L1480 1090 Z" fill="#8CB88E"/>
        <path d="M1480 942 Q1695 876 1920 942 L1920 1090 L1480 1090 Z" fill="#6F9F73"/>
        <path d="M1490 948 Q1695 892 1912 950" {STITCH_CREAM}/>
        <path d="M1540 502 C1540 472 1570 458 1598 466 C1616 432 1672 432 1692 464 C1720 458 1750 476 1750 502 C1750 520 1734 528 1714 528 L1572 528 C1552 528 1540 518 1540 502 Z" fill="#FDF6E8"/>
        <rect x="1690" y="196" width="20" height="894" fill="#F2DEC6"/>
        <rect x="1490" y="646" width="420" height="20" fill="#F2DEC6"/>
      </g>
      <path d="M1932 1086 Q1822 815 1858 364 L1940 364 L1940 1086 Z" fill="#BC6D8A"/>
      <path d="M1920 1068 Q1844 815 1874 386" {STITCH_GOLD}/>
      <rect x="1852" y="742" width="92" height="24" rx="12" fill="#F4CF65"/>
    </g>

    <!-- Central Royal Felt Alcove, Columns, Swag Canopy & Embroidered Crest -->
    <g filter="url(#feltPlyBig)">
      <rect x="708" y="178" width="632" height="908" rx="22" fill="#D78DA8"/>
      <rect x="734" y="204" width="580" height="856" rx="14" {STITCH_GOLD}/>
      <!-- Hanging Felt Crest Shield -->
      <path d="M896 410 L1152 410 L1152 706 L1024 808 L896 706 Z" fill="#FBF2E1"/>
      <path d="M918 432 L1130 432 L1130 694 L1024 780 L918 694 Z" {STITCH_ROSE}/>
      <circle cx="1024" cy="580" r="86" fill="#F4CF65"/>
      <circle cx="1024" cy="580" r="70" {STITCH_CREAM}/>
      <path d="M1024 520 L1042 562 L1088 566 L1052 595 L1063 639 L1024 615 L985 639 L996 595 L960 566 L1006 562 Z" fill="#E2857E"/>
      <!-- Honey-Timber Castle Columns -->
      <rect x="646" y="144" width="110" height="942" rx="16" fill="#DFB68D"/>
      <line x1="701" y1="184" x2="701" y2="1062" {STITCH_CREAM}/>
      <rect x="628" y="128" width="146" height="44" rx="14" fill="#ECCBA5"/>
      <rect x="1292" y="144" width="110" height="942" rx="16" fill="#DFB68D"/>
      <line x1="1347" y1="184" x2="1347" y2="1062" {STITCH_CREAM}/>
      <rect x="1274" y="128" width="146" height="44" rx="14" fill="#ECCBA5"/>
      <!-- Swag Canopy & Colorful Bunting -->
      <path d="M652 210 Q1024 388 1396 210 L1396 146 L652 146 Z" fill="#C46B8E"/>
      <path d="M684 220 Q1024 358 1364 220" {STITCH_GOLD}/>
      <g id="bunting"></g>
    </g>

    <!-- Warm Terracotta-Blush Castle Floor + Large Braided Buttercup Hearth Rug -->
    <g filter="url(#feltPlyBig)">
      <rect x="0" y="1084" width="2048" height="452" fill="#D9A896"/>
      <line x1="20" y1="1108" x2="2028" y2="1108" {STITCH_CREAM}/>
      <!-- Braided Oval Hearth Rug (spacious center stage for cutouts) -->
      <ellipse cx="1024" cy="1312" rx="690" ry="158" fill="#F2C86A"/>
      <ellipse cx="1024" cy="1312" rx="642" ry="136" {STITCH_CREAM}/>
      <ellipse cx="1024" cy="1312" rx="574" ry="114" fill="#F7DF9F"/>
      <ellipse cx="1024" cy="1312" rx="526" ry="96" {STITCH_ROSE}/>
      <ellipse cx="1024" cy="1312" rx="452" ry="78" fill="#FBF2DE"/>
    </g>

    <!-- Firmly Seated Floor Props (Contact Shadows + Grounded Pots, Cushions & Tea Stool) -->
    <g filter="url(#feltPly)">
      <!-- Left Rose Topiary Seated in Terracotta Pot -->
      <ellipse cx="212" cy="1208" rx="92" ry="22" fill="#9A6D60" opacity="0.34"/>
      <polygon points="154,1045 270,1045 252,1202 172,1202" fill="#C9795E"/>
      <rect x="142" y="1022" width="140" height="32" rx="10" fill="#D8896E"/>
      <rect x="200" y="936" width="24" height="92" fill="#9E775A"/>
      <circle cx="212" cy="870" r="102" fill="#7FB285"/>
      <circle cx="212" cy="870" r="84" {STITCH_CREAM}/>
      <circle cx="176" cy="844" r="24" fill="#E8899C"/>
      <circle cx="242" cy="838" r="26" fill="#F4CF65"/>
      <circle cx="216" cy="900" r="24" fill="#E2857E"/>

      <!-- Seated Velvet-Felt Floor Cushion Left-Front -->
      <ellipse cx="474" cy="1218" rx="112" ry="22" fill="#9A6D60" opacity="0.32"/>
      <ellipse cx="474" cy="1186" rx="102" ry="44" fill="#8E9ED6"/>
      <ellipse cx="474" cy="1182" rx="84" ry="30" {STITCH_CREAM}/>
      <circle cx="474" cy="1182" r="12" fill="#F4CF65"/>

      <!-- Seated Honey-Wood Tea Stool Right-Front -->
      <ellipse cx="1576" cy="1220" rx="102" ry="20" fill="#9A6D60" opacity="0.32"/>
      <rect x="1518" y="1146" width="22" height="70" rx="8" fill="#B58A61"/>
      <rect x="1612" y="1146" width="22" height="70" rx="8" fill="#B58A61"/>
      <ellipse cx="1576" cy="1144" rx="94" ry="28" fill="#DFB68D"/>
      <ellipse cx="1576" cy="1144" rx="76" ry="18" {STITCH_CREAM}/>

      <!-- Right Rose Topiary Seated in Terracotta Pot -->
      <ellipse cx="1836" cy="1208" rx="92" ry="22" fill="#9A6D60" opacity="0.34"/>
      <polygon points="1778,1045 1894,1045 1876,1202 1796,1202" fill="#C9795E"/>
      <rect x="1766" y="1022" width="140" height="32" rx="10" fill="#D8896E"/>
      <rect x="1824" y="936" width="24" height="92" fill="#9E775A"/>
      <circle cx="1836" cy="870" r="102" fill="#7FB285"/>
      <circle cx="1836" cy="870" r="84" {STITCH_CREAM}/>
      <circle cx="1802" cy="842" r="24" fill="#F4CF65"/>
      <circle cx="1868" cy="852" r="26" fill="#E8899C"/>
      <circle cx="1832" cy="902" r="24" fill="#E2857E"/>
    </g>
    """
    script = """
    const q = document.getElementById("quilt");
    for (let x = -200; x < 2300; x += 140) {
      el("line", {x1:x, y1:0, x2:x+920, y2:920, stroke:"#FAF0E1", "stroke-width":"3", "stroke-dasharray":"12 12"}, q);
      el("line", {x1:x+920, y1:0, x2:x, y2:920, stroke:"#FAF0E1", "stroke-width":"3", "stroke-dasharray":"12 12"}, q);
    }
    const b = document.getElementById("bunting");
    const cols = ["#F4CF65", "#E8899C", "#74B3E0", "#8E9ED6", "#F2A45A", "#8EC7BA", "#F4CF65"];
    for (let i = 0; i < 7; i++) {
      const t = (i + 0.5) / 7;
      const x = 696 + t * 656;
      const y = 216 + Math.sin(t * Math.PI) * 74;
      const tx = 696 + ((i + 1.0) / 7) * 656;
      const ty = 216 + Math.sin(((i + 1.0) / 7) * Math.PI) * 74;
      const mx = (x + tx) / 2;
      const my = (y + ty) / 2 + 86;
      el("polygon", {points:`${x-36},${y} ${tx-14},${ty} ${mx-16},${my}`, fill:cols[i]}, b);
    }
    """
    return wrap_board_svg(body, "#EAC1CE", script)


def board_unicorn_svg() -> str:
    body = f"""
    <!-- Sunlit Heeler Sky Felt -->
    <rect width="2048" height="1536" fill="#9FD3EE"/>
    <g filter="url(#feltPly)">
      <!-- Sunlit Wool Sun with Stitched Rays -->
      <circle cx="1748" cy="240" r="136" fill="#FBE498" opacity="0.45"/>
      <circle cx="1748" cy="240" r="96" fill="#F4CF65"/>
      <circle cx="1748" cy="240" r="76" {STITCH_CREAM}/>
      <!-- Fluffy Stitched Felt Clouds -->
      <path d="M180 286 C180 242 222 218 264 232 C294 176 382 174 416 228 C462 218 508 248 508 286 C508 318 482 332 452 332 L226 332 C196 332 180 314 180 286 Z" fill="#FDF8EE"/>
      <path d="M208 296 L480 296" {STITCH_OAT}/>
      <path d="M1260 226 C1260 190 1296 170 1330 182 C1356 138 1428 136 1456 180 C1494 172 1532 196 1532 226 C1532 250 1510 264 1484 264 L1296 264 C1272 264 1260 248 1260 226 Z" fill="#FDF8EE"/>
      <path d="M1284 234 L1506 234" {STITCH_OAT}/>
    </g>

    <!-- Broad 5-Band Pastel Felt Rainbow Arch -->
    <g filter="url(#feltPlyBig)">
      <path d="M248 940 A776 690 0 0 1 1800 940 L1708 940 A684 600 0 0 0 340 940 Z" fill="#E8858E"/>
      <path d="M340 940 A684 600 0 0 1 1708 940 L1616 940 A592 510 0 0 0 432 940 Z" fill="#F2A45A"/>
      <path d="M432 940 A592 510 0 0 1 1616 940 L1524 940 A500 420 0 0 0 524 940 Z" fill="#F4CF65"/>
      <path d="M524 940 A500 420 0 0 1 1524 940 L1432 940 A408 330 0 0 0 616 940 Z" fill="#8CB88E"/>
      <path d="M616 940 A408 330 0 0 1 1432 940 L1344 940 A320 245 0 0 0 704 940 Z" fill="#8E9ED6"/>
      <path d="M294 934 A730 645 0 0 1 1754 934" {STITCH_CREAM}/>
    </g>

    <!-- Distant Lavender Foothills & Rolling Eucalyptus Hills -->
    <g filter="url(#feltPly)">
      <path d="M0 780 Q360 660 760 760 T1560 730 T2048 760 L2048 1040 L0 1040 Z" fill="#B8C2DE"/>
      <path d="M0 870 Q460 720 1020 850 T2048 820 L2048 1180 L0 1180 Z" fill="#9BC896"/>
      <path d="M18 892 Q460 746 1020 874 T2030 846" {STITCH_CREAM}/>
    </g>

    <!-- Seated Storybook Timber Stable Left-Back + White Picket Fence -->
    <g filter="url(#feltPly)">
      <ellipse cx="268" cy="874" rx="180" ry="26" fill="#628C63" opacity="0.34"/>
      <rect x="116" y="646" width="304" height="224" rx="12" fill="#D5AE82"/>
      <polygon points="88,658 268,512 448,658" fill="#D4829C"/>
      <polyline points="116,646 268,528 420,646" {STITCH_CREAM}/>
      <!-- Stable dutch door -->
      <rect x="218" y="726" width="100" height="144" rx="12" fill="#A67E58"/>
      <rect x="228" y="736" width="80" height="60" rx="8" fill="#7D5E43"/>
      <circle cx="268" cy="596" r="24" fill="#F4CF65"/>
      <!-- Picket Fence seated cleanly on hill crest -->
      <g id="fence"></g>
    </g>

    <!-- Foreground Sunlit Clover Meadow & Winding Oat Path -->
    <g filter="url(#feltPlyBig)">
      <path d="M0 985 Q520 910 1080 990 T2048 960 L2048 1536 L0 1536 Z" fill="#7FB580"/>
      <path d="M18 1010 Q520 936 1080 1014 T2030 986" {STITCH_SAGE}/>
      <!-- Soft Winding Oat-Linen Path -->
      <path d="M240 1536 C320 1320 680 1240 1060 1290 C1380 1330 1620 1230 1840 1536 Z" fill="#EDE0C7"/>
      <path d="M280 1528 C360 1344 680 1272 1054 1318 C1360 1356 1584 1266 1796 1528" {STITCH_TIMBER}/>
    </g>

    <!-- Seated Wildflower Bushes & Meadow Flowers -->
    <g filter="url(#feltPly)" id="meadowFlowers"></g>
    """
    script = """
    const fence = document.getElementById("fence");
    el("rect", {x:440, y:832, width:1560, height:18, rx:6, fill:"#FAF2E2"}, fence);
    el("rect", {x:440, y:894, width:1560, height:18, rx:6, fill:"#F2E4CB"}, fence);
    for (let x = 468; x <= 1958; x += 68) {
      el("ellipse", {cx:x+18, cy:942, rx:24, ry:8, fill:"#5E8560", opacity:"0.30"}, fence);
      el("path", {d:`M${x} 940 L${x} 808 L${x+18} 782 L${x+36} 808 L${x+36} 940 Z`, fill:"#FDF8EE"}, fence);
      el("line", {x1:x+18, y1:804, x2:x+18, y2:928, stroke:"#E6D6BC", "stroke-width":"3", "stroke-dasharray":"8 8"}, fence);
    }
    const fl = document.getElementById("meadowFlowers");
    const spots = [
      [158,1250,"#E2857E"],[312,1152,"#F4CF65"],[520,1084,"#8E9ED6"],[816,1124,"#D4829C"],
      [1480,1096,"#F4CF65"],[1748,1138,"#E2857E"],[1892,1268,"#8E9ED6"],[164,1420,"#F2A45A"],
      [1912,1434,"#F4CF65"]
    ];
    for (const [cx, cy, col] of spots) {
      el("ellipse", {cx:cx, cy:cy+28, rx:36, ry:12, fill:"#5B875D", opacity:"0.32"}, fl);
      el("path", {d:`M${cx-32} ${cy+26} Q${cx-18} ${cy-8} ${cx} ${cy+12} Q${cx+18} ${cy-8} ${cx+32} ${cy+26} Z`, fill:"#659B69"}, fl);
      for (let k = 0; k < 5; k++) {
        const a = k * Math.PI * 2 / 5;
        el("circle", {cx:cx + Math.cos(a)*16, cy:cy - 4 + Math.sin(a)*16, r:11, fill:col}, fl);
      }
      el("circle", {cx:cx, cy:cy-4, r:9, fill:"#FDF8EE"}, fl);
    }
    """
    return wrap_board_svg(body, "#9FD3EE", script)


def board_mermaid_svg() -> str:
    body = f"""
    <!-- Layered Turquoise Coral Cove Water Tiers -->
    <rect width="2048" height="1536" fill="#A6DCE2"/>
    <!-- Soft Sunbeams streaming through clear lagoon water -->
    <polygon points="180,0 560,0 920,1180 420,1180" fill="#E3F7F7" opacity="0.26"/>
    <polygon points="940,0 1320,0 1620,1180 1160,1180" fill="#E3F7F7" opacity="0.22"/>

    <g filter="url(#feltPlyBig)">
      <path d="M0 320 Q340 245 680 320 T1360 320 T2048 320 L2048 1536 L0 1536 Z" fill="#89CBD4"/>
      <path d="M16 344 Q340 272 680 344 T1360 344 T2032 344" {STITCH_SKY}/>
      <path d="M0 640 Q360 560 720 640 T1440 640 T2048 640 L2048 1536 L0 1536 Z" fill="#72B8C4"/>
      <path d="M16 664 Q360 586 720 664 T1440 664 T2032 664" {STITCH_SKY}/>
      <path d="M0 950 Q380 875 760 950 T1520 950 T2048 950 L2048 1536 L0 1536 Z" fill="#5FA3B2"/>
      <path d="M16 974 Q380 902 760 974 T1520 974 T2032 974" {STITCH_SKY}/>
    </g>

    <!-- Seated Kelp Plumes & Coral Formations (behind sand ridge) -->
    <g filter="url(#feltPly)">
      <!-- Left Kelp Ribbons -->
      <path d="M136 1220 C88 1000 176 800 118 510 C208 640 168 920 184 1220 Z" fill="#6CA98B"/>
      <path d="M148 1190 C118 990 176 810 134 554" {STITCH_SAGE}/>
      <path d="M214 1230 C252 1040 198 860 256 640 C316 760 264 1000 254 1230 Z" fill="#82BC94"/>
      <!-- Right Kelp Ribbons -->
      <path d="M1820 1220 C1766 990 1860 760 1800 480 C1894 610 1852 920 1868 1220 Z" fill="#6CA98B"/>
      <path d="M1896 1226 C1932 1020 1874 840 1938 618 C1996 744 1942 990 1936 1226 Z" fill="#82BC94"/>
      <!-- Giant Rosy Pearl-Clam Grotto Seated at Center-Back -->
      <ellipse cx="1024" cy="1220" rx="280" ry="44" fill="#B5936F" opacity="0.34"/>
      <path d="M774 1198 C774 960 900 842 1024 842 C1148 842 1274 960 1274 1198 Z" fill="#E89CB0"/>
      <path d="M812 1184 C818 992 920 886 1024 886 C1128 886 1230 992 1236 1184" {STITCH_CREAM}/>
      <line x1="1024" y1="886" x2="1024" y2="1180" {STITCH_CREAM}/>
      <line x1="912" y1="922" x2="964" y2="1180" {STITCH_CREAM}/>
      <line x1="1136" y1="922" x2="1084" y2="1180" {STITCH_CREAM}/>
      <circle cx="1024" cy="1132" r="56" fill="#FDF8EE"/>
    </g>

    <!-- Warm Sandy Oat Seabed Floor -->
    <g filter="url(#feltPlyBig)">
      <path d="M0 1168 Q520 1104 1024 1168 T2048 1152 L2048 1536 L0 1536 Z" fill="#EDD6AF"/>
      <path d="M18 1194 Q520 1134 1024 1194 T2030 1178" {STITCH_CREAM}/>
    </g>

    <!-- Seated Foreground Coral Mounds, Sea Pebbles & Seabed Starfish -->
    <g filter="url(#feltPly)">
      <!-- Left Coral Mound -->
      <ellipse cx="330" cy="1264" rx="140" ry="28" fill="#B99C76" opacity="0.32"/>
      <path d="M236 1254 C216 1144 166 1054 210 1002 C250 960 290 1044 294 1130 C306 1012 346 942 388 972 C432 1004 388 1126 376 1182 C414 1094 470 1072 486 1128 C498 1176 446 1226 420 1254 Z" fill="#E2857E"/>
      <path d="M266 1236 Q244 1126 228 1034 M332 1236 Q356 1094 374 1000" {STITCH_CREAM}/>

      <!-- Right Coral & Lavender Anemone -->
      <ellipse cx="1714" cy="1268" rx="146" ry="28" fill="#B99C76" opacity="0.32"/>
      <path d="M1592 1258 C1562 1172 1608 1066 1656 1084 C1682 1094 1682 1158 1688 1184 C1704 1068 1742 982 1788 1014 C1826 1042 1786 1148 1776 1194 C1818 1112 1870 1124 1864 1188 C1858 1234 1824 1252 1806 1258 Z" fill="#8E9ED6"/>
      <path d="M1644 1238 Q1644 1166 1654 1112 M1734 1238 Q1756 1118 1772 1044" {STITCH_CREAM}/>

      <!-- Soft Sand Scallop & Grounded Pebbles -->
      <ellipse cx="640" cy="1386" rx="74" ry="24" fill="#C9B290"/>
      <ellipse cx="718" cy="1406" rx="46" ry="16" fill="#D5BE9B"/>
      <ellipse cx="1410" cy="1394" rx="86" ry="26" fill="#C9B290"/>
      <ellipse cx="1312" cy="1414" rx="50" ry="17" fill="#D5BE9B"/>
      <path d="M512 1300 Q620 1272 742 1300 M1278 1316 Q1404 1286 1516 1316" {STITCH_CREAM}/>
      <!-- Tiny Starfish & Stitched Rising Bubbles -->
      <circle cx="910" cy="1388" r="14" fill="#E89CB0"/>
      <circle cx="1162" cy="1376" r="12" fill="#F4CF65"/>
      <circle cx="480" cy="436" r="24" fill="#E6F8F8" opacity="0.82"/>
      <circle cx="534" cy="364" r="14" fill="#E6F8F8" opacity="0.82"/>
      <circle cx="496" cy="296" r="9" fill="#E6F8F8" opacity="0.72"/>
      <circle cx="1528" cy="410" r="22" fill="#E6F8F8" opacity="0.82"/>
      <circle cx="1474" cy="338" r="13" fill="#E6F8F8" opacity="0.82"/>
      <circle cx="1520" cy="272" r="9" fill="#E6F8F8" opacity="0.72"/>
    </g>
    """
    return wrap_board_svg(body, "#A6DCE2")


def board_fairy_svg() -> str:
    body = f"""
    <!-- Sunlit Honey-Lavender Woodland Sky -->
    <rect width="2048" height="1536" fill="#DDD4EA"/>
    <circle cx="1460" cy="264" r="102" fill="#F4CF65"/>
    <circle cx="1460" cy="264" r="80" {STITCH_CREAM}/>

    <!-- Layered Rolling Mossy Felt Hills -->
    <g filter="url(#feltPly)">
      <path d="M0 780 Q440 620 960 760 T2048 720 L2048 1180 L0 1180 Z" fill="#A2C49A"/>
      <path d="M0 910 Q560 770 1140 890 T2048 840 L2048 1280 L0 1280 Z" fill="#88B486"/>
      <path d="M18 934 Q560 798 1140 916 T2030 866" {STITCH_CREAM}/>
    </g>

    <!-- Foreground Sunlit Forest Floor + Winding Creek Flowing from Behind Hill Ridge -->
    <g filter="url(#feltPlyBig)">
      <path d="M0 1084 Q420 1044 890 1072 T1480 1068 Q1780 1054 2048 1074 L2048 1536 L0 1536 Z" fill="#7CAE7B"/>
      <path d="M20 1106 Q420 1068 890 1096 T1480 1092 Q1780 1078 2028 1096" {STITCH_SAGE}/>
      <!-- Gentle Winding Blue Creek emerging naturally from the hillside gap -->
      <path d="M1110 1536 C1050 1380 1236 1272 1170 1018 L1244 1018 C1316 1272 1176 1380 1288 1536 Z" fill="#74B3E0"/>
      <path d="M1176 1528 C1116 1384 1284 1276 1216 1024" {STITCH_CREAM}/>
      <!-- Foreground Hill Lip partially tucking creek origin cleanly -->
      <path d="M980 1052 Q1190 950 1420 1052 L1420 1090 Q1190 1002 980 1090 Z" fill="#88B486"/>
      <path d="M998 1062 Q1190 974 1402 1062" {STITCH_CREAM}/>
      <!-- Miniature Timber Footbridge Seated Over Creek -->
      <ellipse cx="1220" cy="1294" rx="156" ry="24" fill="#5D875E" opacity="0.32"/>
      <path d="M1058 1274 Q1220 1214 1382 1274 L1382 1308 Q1220 1254 1058 1308 Z" fill="#C9A47A"/>
      <path d="M1068 1276 Q1220 1222 1372 1276" {STITCH_CREAM}/>
      <rect x="1086" y="1218" width="16" height="62" rx="6" fill="#A8825A"/>
      <rect x="1336" y="1218" width="16" height="62" rx="6" fill="#A8825A"/>
      <path d="M1078 1226 Q1220 1184 1362 1226" fill="none" stroke="#DFB98F" stroke-width="14" stroke-linecap="round"/>
    </g>

    <!-- Seated Spotted Terracotta Toadstool Cottage Right-Midground -->
    <g filter="url(#feltPlyBig)">
      <ellipse cx="1592" cy="1174" rx="224" ry="34" fill="#5C865D" opacity="0.34"/>
      <!-- Creamy Wool Cottage Stalk -->
      <path d="M1446 1166 C1440 1020 1468 890 1480 840 L1704 840 C1716 890 1744 1020 1738 1166 Z" fill="#F4EBD9"/>
      <!-- Arched Honey-Timber Door & Glowing Buttercup Windows -->
      <path d="M1548 1166 L1548 1030 A44 44 0 0 1 1636 1030 L1636 1166 Z" fill="#B88860"/>
      <path d="M1562 1158 L1562 1032 A30 30 0 0 1 1622 1032 L1622 1158" {STITCH_CREAM}/>
      <circle cx="1504" cy="968" r="34" fill="#F4CF65"/>
      <circle cx="1680" cy="968" r="34" fill="#F4CF65"/>
      <line x1="1504" y1="934" x2="1504" y2="1002" stroke="#A8825A" stroke-width="5"/>
      <line x1="1470" y1="968" x2="1538" y2="968" stroke="#A8825A" stroke-width="5"/>
      <line x1="1680" y1="934" x2="1680" y2="1002" stroke="#A8825A" stroke-width="5"/>
      <line x1="1646" y1="968" x2="1714" y2="968" stroke="#A8825A" stroke-width="5"/>
      <!-- Red-Terracotta Spotted Toadstool Roof -->
      <path d="M1324 858 C1330 622 1456 516 1592 516 C1728 516 1854 622 1860 858 Q1592 912 1324 858 Z" fill="#E2857E"/>
      <path d="M1348 846 Q1592 894 1836 846" {STITCH_CREAM}/>
      <circle cx="1456" cy="706" r="46" fill="#FAF2E2"/>
      <circle cx="1604" cy="608" r="54" fill="#FAF2E2"/>
      <circle cx="1742" cy="734" r="38" fill="#FAF2E2"/>
      <circle cx="1552" cy="776" r="28" fill="#FAF2E2"/>
      <!-- Stepping Stone Path -->
      <ellipse cx="1592" cy="1234" rx="58" ry="18" fill="#DFCEB4"/>
      <ellipse cx="1536" cy="1302" rx="64" ry="20" fill="#DFCEB4"/>
      <ellipse cx="1602" cy="1378" rx="70" ry="22" fill="#DFCEB4"/>
    </g>

    <!-- Framing Ancient Oak Trees & Scalloped Eucalyptus Canopies -->
    <g filter="url(#feltPlyBig)">
      <!-- Left Ancient Oak -->
      <ellipse cx="220" cy="1164" rx="146" ry="28" fill="#5C865D" opacity="0.34"/>
      <path d="M128 1156 C158 880 156 580 120 340 L272 340 C248 580 256 880 318 1156 Z" fill="#A67E5C"/>
      <ellipse cx="206" cy="780" rx="28" ry="42" fill="#74543D"/>
      <circle cx="150" cy="274" r="210" fill="#67946A"/>
      <circle cx="348" cy="322" r="186" fill="#7FB183"/>
      <circle cx="240" cy="166" r="192" fill="#8CB88E"/>
      <circle cx="240" cy="166" r="166" {STITCH_SAGE}/>
      <!-- Cozy Mini Toadstool & Blossom Patch by Oak Roots -->
      <ellipse cx="478" cy="1182" rx="112" ry="22" fill="#5C865D" opacity="0.30"/>
      <path d="M402 1170 C382 1106 426 1054 458 1112 C476 1044 524 1070 510 1138 C544 1094 580 1130 554 1170 Z" fill="#67946A"/>
      <rect x="348" y="1130" width="24" height="44" rx="8" fill="#F4EBD9"/>
      <path d="M326 1134 C330 1096 390 1096 394 1134 Z" fill="#E2857E"/>
      <circle cx="350" cy="1116" r="6" fill="#FAF2E2"/>
      <circle cx="372" cy="1120" r="5" fill="#FAF2E2"/>
      <!-- Right Framing Canopy -->
      <path d="M1920 1120 C1890 860 1900 540 1938 300 L2048 300 L2048 1120 Z" fill="#9E7656"/>
      <circle cx="1950" cy="230" r="210" fill="#67946A"/>
      <circle cx="1800" cy="288" r="154" fill="#8CB88E"/>
    </g>

    <!-- Cozy Firefly Dots -->
    <g filter="url(#feltPly)">
      <circle cx="670" cy="520" r="12" fill="#F4CF65"/>
      <circle cx="724" cy="442" r="9" fill="#F4CF65"/>
      <circle cx="1096" cy="488" r="11" fill="#F4CF65"/>
      <circle cx="1166" cy="576" r="8" fill="#F4CF65"/>
      <circle cx="880" cy="420" r="10" fill="#F4CF65"/>
    </g>
    """
    return wrap_board_svg(body, "#DDD4EA")


def board_bakery_svg() -> str:
    body = f"""
    <!-- Cozy Oat-Cream Felt Wallpaper with Soft Vertical Stripes -->
    <rect width="2048" height="1536" fill="#F7EAD6"/>
    <g id="stripes" opacity="0.45"></g>

    <!-- Wide Sunlit Garden Bakery Window Left -->
    <g filter="url(#feltPly)">
      <rect x="116" y="294" width="676" height="584" rx="26" fill="#C9A47A"/>
      <rect x="148" y="324" width="612" height="524" rx="14" fill="#96CDE8"/>
      <clipPath id="bakeWin"><rect x="148" y="324" width="612" height="524" rx="14"/></clipPath>
      <g clip-path="url(#bakeWin)">
        <circle cx="634" cy="426" r="54" fill="#F4CF65"/>
        <path d="M140 694 Q340 604 548 672 T774 646 L774 860 L140 860 Z" fill="#8CB88E"/>
        <path d="M140 756 Q430 704 774 756 L774 860 L140 860 Z" fill="#72A476"/>
        <rect x="444" y="324" width="20" height="524" fill="#F2DEC6"/>
        <rect x="148" y="576" width="612" height="20" fill="#F2DEC6"/>
      </g>
      <!-- Tied Gingham-Rose Felt Curtains -->
      <path d="M148 324 L310 324 Q256 540 202 848 L148 848 Z" fill="#E89FB0"/>
      <path d="M760 324 L598 324 Q652 540 706 848 L760 848 Z" fill="#E89FB0"/>
      <path d="M168 346 L292 346 Q244 540 192 832" {STITCH_CREAM}/>
      <rect x="128" y="852" width="652" height="38" rx="14" fill="#DFB78E"/>
    </g>

    <!-- Honey-Timber Pastry Shelves Richly Stocked with Felt Jars, Bowls & Menu -->
    <g filter="url(#feltPly)">
      <!-- Sage Felt Chalkboard Menu -->
      <rect x="1504" y="302" width="420" height="266" rx="24" fill="#A8825A"/>
      <rect x="1528" y="326" width="372" height="218" rx="14" fill="#638775"/>
      <rect x="1544" y="342" width="340" height="186" rx="8" {STITCH_CREAM}/>
      <!-- Embroidered Cupcake Emblem on Menu -->
      <polygon points="1682,456 1746,456 1736,506 1692,506" fill="#E0A77D"/>
      <path d="M1672 456 C1668 424 1700 408 1714 408 C1728 408 1760 424 1756 456 Z" fill="#E898AC"/>
      <circle cx="1714" cy="396" r="14" fill="#E2857E"/>

      <!-- Upper Shelf & Jam Jars (seated flush on shelf) -->
      <rect x="920" y="524" width="510" height="32" rx="10" fill="#B58962"/>
      <rect x="962" y="394" width="96" height="130" rx="18" fill="#E89CB0"/>
      <rect x="954" y="378" width="112" height="24" rx="8" fill="#F4CF65"/>
      <rect x="984" y="438" width="52" height="50" rx="8" fill="#FAF2E2"/>
      <rect x="1116" y="410" width="92" height="114" rx="18" fill="#8EC7BA"/>
      <rect x="1108" y="394" width="108" height="24" rx="8" fill="#DFB78E"/>
      <rect x="1136" y="452" width="52" height="44" rx="8" fill="#FAF2E2"/>
      <rect x="1268" y="388" width="102" height="136" rx="18" fill="#F4CF65"/>
      <rect x="1260" y="372" width="118" height="24" rx="8" fill="#E2857E"/>
      <rect x="1292" y="436" width="54" height="52" rx="8" fill="#FAF2E2"/>

      <!-- Lower Shelf & Mixing Bowls + Flour Tins -->
      <rect x="920" y="810" width="990" height="32" rx="10" fill="#B58962"/>
      <rect x="958" y="674" width="108" height="136" rx="14" fill="#8E9ED6"/>
      <rect x="948" y="658" width="128" height="24" rx="8" fill="#FAF2E2"/>
      <path d="M1146 720 L1328 720 C1320 788 1286 810 1237 810 C1188 810 1154 788 1146 720 Z" fill="#E2857E"/>
      <path d="M1168 672 L1306 672 C1300 714 1272 720 1237 720 C1202 720 1174 714 1168 672 Z" fill="#F4CF65"/>
      <rect x="1420" y="688" width="116" height="122" rx="16" fill="#F2A45A"/>
      <rect x="1410" y="672" width="136" height="22" rx="8" fill="#FAF2E2"/>
      <path d="M1622 698 L1834 698 C1826 786 1784 810 1728 810 C1672 810 1630 786 1622 698 Z" fill="#8CB88E"/>
      <path d="M1644 718 L1812 718" {STITCH_CREAM}/>
    </g>

    <!-- Scalloped Apricot-and-Rose Felt Awning Top -->
    <g filter="url(#feltPlyBig)" id="awning"></g>

    <!-- Full-Width Honey-Wood Bakery Counter & Grounded Cake Stands -->
    <g filter="url(#feltPlyBig)">
      <rect x="0" y="1062" width="2048" height="474" fill="#DCB591"/>
      <rect x="0" y="1026" width="2048" height="58" rx="12" fill="#ECC9A4"/>
      <line x1="20" y1="1044" x2="2028" y2="1044" {STITCH_CREAM}/>
      <!-- Three Framed Felt Counter Panels with Hearts -->
      <rect x="92" y="1144" width="540" height="316" rx="22" fill="#EBD0B3"/>
      <rect x="114" y="1166" width="496" height="272" rx="16" {STITCH_CREAM}/>
      <rect x="754" y="1144" width="540" height="316" rx="22" fill="#EBD0B3"/>
      <rect x="776" y="1166" width="496" height="272" rx="16" {STITCH_CREAM}/>
      <rect x="1416" y="1144" width="540" height="316" rx="22" fill="#EBD0B3"/>
      <rect x="1438" y="1166" width="496" height="272" rx="16" {STITCH_CREAM}/>
      <!-- Grounded Cake Pedestal Left -->
      <ellipse cx="440" cy="1032" rx="124" ry="20" fill="#B58962" opacity="0.32"/>
      <rect x="414" y="958" width="52" height="72" rx="8" fill="#FAF2E2"/>
      <rect x="328" y="936" width="224" height="28" rx="14" fill="#FDF8EE"/>
      <!-- Woven Bread Basket Right -->
      <ellipse cx="1638" cy="1032" rx="140" ry="20" fill="#B58962" opacity="0.32"/>
      <path d="M1504 942 L1772 942 L1734 1030 L1542 1030 Z" fill="#C9986B"/>
      <line x1="1526" y1="974" x2="1750" y2="974" {STITCH_CREAM}/>
      <ellipse cx="1596" cy="936" rx="64" ry="30" fill="#DFAA6E"/>
      <ellipse cx="1684" cy="936" rx="64" ry="30" fill="#E7B97E"/>
    </g>
    """
    script = """
    const st = document.getElementById("stripes");
    for (let x = 0; x < 2048; x += 128) {
      el("rect", {x:x, y:0, width:64, height:1030, fill:"#EFE0C7"}, st);
    }
    const aw = document.getElementById("awning");
    const n = 12;
    const w = 2048 / n;
    for (let i = 0; i < n; i++) {
      const col = i % 2 === 0 ? "#E893A8" : "#F5CBA2";
      const x = i * w;
      el("path", {d:`M${x} 0 L${x+w} 0 L${x+w} 166 A${w/2} 76 0 0 1 ${x} 166 Z`, fill:col}, aw);
      el("path", {d:`M${x+16} 166 A${w/2-16} 58 0 0 0 ${x+w-16} 166`, fill:"none", stroke:"#FAF2E2", "stroke-width":"4.5", "stroke-dasharray":"12 10", "stroke-linecap":"round"}, aw);
    }
    """
    return wrap_board_svg(body, "#F7EAD6", script)


def board_aquarium_svg() -> str:
    body = f"""
    <!-- Coastal Aquamarine & Seafoam Layered Water Bands -->
    <rect width="2048" height="1536" fill="#9ED7DD"/>
    <polygon points="280,0 640,0 980,1200 500,1200" fill="#E3F7F7" opacity="0.25"/>
    <polygon points="1180,0 1560,0 1840,1200 1380,1200" fill="#E3F7F7" opacity="0.22"/>

    <g filter="url(#feltPlyBig)">
      <path d="M0 300 Q340 230 680 300 T1360 300 T2048 300 L2048 1536 L0 1536 Z" fill="#82C6D0"/>
      <path d="M16 322 Q340 256 680 322 T1360 322 T2032 322" {STITCH_SKY}/>
      <path d="M0 640 Q360 568 720 640 T1440 640 T2048 640 L2048 1536 L0 1536 Z" fill="#6BB3C1"/>
      <path d="M16 664 Q360 594 720 664 T1440 664 T2032 664" {STITCH_SKY}/>
    </g>

    <!-- Sculpted Sandstone Reef Arch + Tall Kelp Forests -->
    <g filter="url(#feltPlyBig)">
      <!-- Reef Arch Seated on Seabed -->
      <path d="M512 1260 C512 810 740 660 1024 660 C1308 660 1536 810 1536 1260 L1328 1260 C1328 960 1190 864 1024 864 C858 864 720 960 720 1260 Z" fill="#A6ADB8"/>
      <path d="M554 1230 C562 844 764 704 1024 704 C1284 704 1486 844 1494 1230" {STITCH_CREAM}/>

      <!-- Tall Swaying Kelp Forest Left & Right -->
      <path d="M118 1240 C78 960 174 700 112 360 C196 510 152 880 172 1240 Z" fill="#63A287"/>
      <path d="M214 1240 C268 980 200 760 264 520 C324 660 272 960 262 1240 Z" fill="#7FB892"/>
      <path d="M132 1200 C104 950 166 710 126 420" {STITCH_SAGE}/>
      <path d="M1800 1240 C1740 960 1844 680 1784 370 C1876 520 1832 880 1852 1240 Z" fill="#63A287"/>
      <path d="M1898 1240 C1946 980 1882 760 1946 530 C2004 670 1954 960 1942 1240 Z" fill="#7FB892"/>
    </g>

    <!-- Warm Golden-Oat Sand Floor -->
    <g filter="url(#feltPlyBig)">
      <path d="M0 1180 Q520 1120 1024 1180 T2048 1164 L2048 1536 L0 1536 Z" fill="#EAD3AA"/>
      <path d="M18 1206 Q520 1148 1024 1206 T2030 1190" {STITCH_CREAM}/>
    </g>

    <!-- Seated Sunken Treasure Chest, Coral & Pebbles -->
    <g filter="url(#feltPly)">
      <!-- Sunken Treasure Chest Seated Right-Center -->
      <ellipse cx="1516" cy="1272" rx="146" ry="26" fill="#B59670" opacity="0.34"/>
      <path d="M1384 1118 C1384 1036 1648 1036 1648 1118 Z" fill="#B8865C"/>
      <rect x="1384" y="1114" width="264" height="148" rx="18" fill="#A4744E"/>
      <rect x="1420" y="1062" width="24" height="200" fill="#F4CF65"/>
      <rect x="1588" y="1062" width="24" height="200" fill="#F4CF65"/>
      <circle cx="1516" cy="1136" r="18" fill="#F4CF65"/>
      <!-- Spilled Felt Gold Coins -->
      <circle cx="1456" cy="1266" r="18" fill="#F4CF65"/>
      <circle cx="1496" cy="1278" r="18" fill="#F6D97C"/>
      <circle cx="1540" cy="1268" r="18" fill="#F4CF65"/>

      <!-- Left Coral & Lilac Anemone Mounds -->
      <ellipse cx="426" cy="1256" rx="136" ry="24" fill="#B59670" opacity="0.32"/>
      <path d="M336 1246 C318 1146 276 1074 318 1028 C358 984 390 1072 394 1136 C408 1026 446 972 486 1004 C526 1038 486 1152 476 1200 C512 1118 564 1110 572 1168 C578 1212 532 1236 512 1246 Z" fill="#E2857E"/>
      <path d="M366 1228 Q348 1134 334 1060 M430 1228 Q452 1106 468 1032" {STITCH_CREAM}/>

      <!-- Seabed Stones & Bubbles -->
      <ellipse cx="780" cy="1368" rx="76" ry="24" fill="#C7B293"/>
      <ellipse cx="1160" cy="1384" rx="68" ry="22" fill="#C7B293"/>
      <circle cx="510" cy="396" r="22" fill="#E6F8F8" opacity="0.82"/>
      <circle cx="558" cy="322" r="13" fill="#E6F8F8" opacity="0.82"/>
      <circle cx="1526" cy="382" r="24" fill="#E6F8F8" opacity="0.82"/>
      <circle cx="1474" cy="308" r="14" fill="#E6F8F8" opacity="0.82"/>
    </g>
    """
    return wrap_board_svg(body, "#9ED7DD")


def tray_felt_svg() -> str:
    """512x1536 Cozy Woven Oatmeal Wool Craft Tray with 8 Gently Indented Stitched Pockets (2 cols x 4 rows)."""
    pockets = []
    # 2 columns x 4 rows matching FeltBoardLayout.slot(0..<8)
    col_centers = [138, 374]
    row_centers = [192, 576, 960, 1344]
    pw, ph = 204, 318
    for ry in row_centers:
        for cx in col_centers:
            px = cx - pw // 2
            py = ry - ph // 2
            pockets.append(
                f'<rect x="{px}" y="{py}" width="{pw}" height="{ph}" rx="34" fill="#DFC7AB" filter="url(#feltInset)"/>'
                f'<rect x="{px + 12}" y="{py + 12}" width="{pw - 24}" height="{ph - 24}" rx="26" '
                f'fill="none" stroke="#FAF2E2" stroke-width="4.5" stroke-dasharray="14 11" stroke-linecap="round" opacity="0.86"/>'
            )
    pockets_str = "\n  ".join(pockets)
    return f"""<!DOCTYPE html>
<html><head><meta charset="utf-8"><style>
html, body {{ margin:0; padding:0; width:512px; height:1536px; overflow:hidden; background:#EAD5BC; }}
svg {{ display:block; width:512px; height:1536px; }}
</style></head><body>
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 1536" width="512" height="1536">
{COMMON_DEFS}
  <rect width="512" height="1536" fill="#EAD5BC"/>
  <!-- Stitched Honey-Timber Left Divider Trim -->
  <rect x="0" y="0" width="20" height="1536" fill="#C9A47A"/>
  <line x1="10" y1="24" x2="10" y2="1512" stroke="#FAF2E2" stroke-width="3.5" stroke-dasharray="14 12" stroke-linecap="round" opacity="0.72"/>
  <!-- Warm Oatmeal Wool Basket Frame -->
  <rect x="28" y="20" width="464" height="1496" rx="34" fill="#EFE0CA"/>
  <rect x="38" y="30" width="444" height="1476" rx="28" fill="none" stroke="#D3B492" stroke-width="4" stroke-dasharray="16 14" stroke-linecap="round" opacity="0.65"/>
  <!-- 8 Gently Indented Stitched Wool Pockets (ZERO empty sticker-peel silhouettes!) -->
  {pockets_str}
</svg></body></html>"""
