"""App icon (1024x1024, no alpha): Glimmie portrait on a sunlit Bluey-inspired storybook scene.
Run: python3 tools/make_icon.py"""
import os, pathlib, re, shutil, subprocess, sys, tempfile
sys.path.insert(0, os.path.join(os.path.dirname(__file__), 'dressup'))
from PIL import Image
import body, face, hair, clothes, extras, round2
from render import doll_svg
from colors import SKIN, HAIR, EYES, CLOTH

OUT = os.path.join(os.path.dirname(__file__), '..', 'App/Resources/Assets.xcassets/AppIcon.appiconset/icon-1024.png')

base = {'skin': SKIN[1], 'hair': HAIR[3], 'eye': EYES[6], 'a': '#FDF8EE', 'pattern': None}
def c(**k):
    d = dict(base); d.update(k); return d

items = [
    (hair.backs()[6], c(c=HAIR[3], a='#FDF8EE')),
    (body.body_item(), c(c=SKIN[1])),
    (round2.faces()[0], c(c=SKIN[1])),
    (body.underwear_item(), c()),
    ([i for i in clothes.dresses() if i['id'] == 'd_princess'][0], c(c=CLOTH[3], a='#F4CF65')),
    ([i for i in face.mouths() if i['id'] == 'm_open'][0], c()),
    (face.blushes()[1], c()),
    (round2.noses()[1], c(c=SKIN[1])),
    (face.eyes_item('e', {'sparkle': 1}), c(c=EYES[6])),
    (face.brows()[1], c(c=HAIR[3])),
    (hair.fronts()[0], c(c=HAIR[3])),
    ([i for i in extras.hats() if i['id'] == 'h_twobows'][0], c(c=CLOTH[4])),
]

raw_doll = doll_svg(items)
m = re.match(r'^<svg[^>]*><defs>(.*?)</defs>(.*)</svg>$', raw_doll, re.S)
doll_defs, doll_body = (m.group(1), m.group(2)) if m else ('', raw_doll)

# Full-bleed 1024x1024 sunlit storybook sky + hills + chest-up Glimmie portrait (iOS masks icon corners)
icon_svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
  <defs>
    {doll_defs}
    <linearGradient id="sky" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#D4EAF9"/>
      <stop offset="68%" stop-color="#F6F1E4"/>
      <stop offset="100%" stop-color="#FDF8EE"/>
    </linearGradient>
  </defs>
  <rect width="1024" height="1024" fill="url(#sky)"/>
  <circle cx="836" cy="176" r="88" fill="#F4CF65"/>
  <circle cx="836" cy="176" r="122" fill="#F4CF65" opacity="0.26"/>
  <path d="M96 206 C96 164 148 150 180 174 C198 144 252 150 264 184 C298 188 310 228 274 240 L114 240 C82 240 78 214 96 206 Z" fill="#FDF8EE" opacity="0.94"/>
  <path d="M0 780 Q280 680 540 742 T1024 716 L1024 1024 L0 1024 Z" fill="#A9CEAA"/>
  <path d="M0 848 Q320 778 640 824 T1024 804 L1024 1024 L0 1024 Z" fill="#8CB88E"/>
  <path d="M0 0 L420 0 L980 1024 L460 1024 Z" fill="#FFFDF5" opacity="0.24"/>
  <g transform="translate(512 586) scale(2.02) translate(-300 -318)">
    {doll_body}
  </g>
  <g fill="#F4CF65">
    <path d="M168 386 L175 406 L195 413 L175 420 L168 440 L161 420 L141 413 L161 406 Z"/>
    <path d="M858 430 L864 446 L880 452 L864 458 L858 474 L852 458 L836 452 L852 446 Z"/>
  </g>
</svg>'''

def render_with_browser(svg_text, out_path):
    candidates = [
        shutil.which('msedge'), shutil.which('chrome'),
        r'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe',
        r'C:\Program Files\Microsoft\Edge\Application\msedge.exe',
        r'C:\Program Files\Google\Chrome\Application\chrome.exe',
    ]
    browser = next((p for p in candidates if p and os.path.exists(p)), None)
    if not browser:
        raise RuntimeError('Neither cairosvg nor Edge/Chrome available to render SVG icon')
    with tempfile.TemporaryDirectory() as tmp:
        html_path = os.path.join(tmp, 'icon.html')
        raw_png = os.path.join(tmp, 'raw.png')
        with open(html_path, 'w', encoding='utf-8') as f:
            f.write(f'<!doctype html><html><body style="margin:0;padding:0;overflow:hidden;background:#FDF8EE">{svg_text}</body></html>')
        url = pathlib.Path(html_path).as_uri()
        subprocess.run([browser, '--headless=new', '--disable-gpu', '--hide-scrollbars',
                        '--window-size=1024,1024', f'--screenshot={raw_png}', url],
                       check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        Image.open(raw_png).convert('RGB').save(out_path)

try:
    import cairosvg, io
    png = Image.open(io.BytesIO(cairosvg.svg2png(bytestring=icon_svg.encode()))).convert('RGB')
    png.save(OUT)
except ImportError:
    render_with_browser(icon_svg, OUT)

print('icon written', Image.open(OUT).size, Image.open(OUT).mode)
