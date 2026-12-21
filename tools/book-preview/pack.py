"""Build a portable, self-contained activity book for non-iOS playtesting."""
from pathlib import Path
import base64
import re
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
BOOK = ROOT / 'App/Resources/ActivityBook'


def build(destination):
    source = (BOOK / 'index.html').read_text(encoding='utf-8')
    css = (BOOK / 'book.css').read_text(encoding='utf-8')
    source = source.replace('<link rel="stylesheet" href="book.css">', f'<style>{css}</style>')
    source = source.replace(" file:", "").replace("script-src 'self'", "script-src 'unsafe-inline'")
    source = source.replace('</body>', '<script src="paint.js"></script></body>')

    def inline(match):
        path = (HERE if match[1] == "paint.js" else BOOK) / match[1]
        return '<script>\n' + path.read_text(encoding='utf-8') + '\n</script>'

    source = re.sub(r'<script src="([a-z]+\.js)"></script>', inline, source)
    sheet = ROOT / 'art/coloring/mine/00 Glimmie/Pip-and-Bean.png'
    for image in [sheet, *BOOK.glob('*.png')]:
        src = 'data:image/png;base64,' + base64.b64encode(image.read_bytes()).decode('ascii')
        source = source.replace(image.name, src)
    destination.write_text(source, encoding='utf-8')


if __name__ == '__main__':
    build(Path(sys.argv[1]))
