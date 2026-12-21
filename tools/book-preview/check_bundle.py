"""Assert that the sideload package contains the same playable book we tested."""
from pathlib import Path
import json
import plistlib
import sys

def check(app):
    with (app/'Info.plist').open('rb') as f:
        info = plistlib.load(f)
    assert info['CFBundleIdentifier'] == 'com.glimmie.closet'
    assert (app/info['CFBundleExecutable']).stat().st_size > 0
    for file in (Path(__file__).resolve().parents[2]/'App/Resources/ActivityBook').iterdir():
        if file.suffix in {'.css','.html','.js','.png'}:
            assert (app/'ActivityBook'/file.name).stat().st_size > 0, file
    for file in ['storybook-coloring.json','plate-coloring-buttercup.png','Coloring/sprites/atlas.json','Coloring/pages.json',*info['UIAppFonts']]:
        assert (app/file).stat().st_size > 0, file
    coloring = app/'Coloring'
    mine = json.loads((coloring/'mypages.json').read_text())
    pages = [p for c in mine['categories'] for p in c['pages']]
    assert 'my_00_glimmie_pip_and_bean' in pages
    for page in pages:
        for suffix in ['.webp','_t.png']:
            assert (coloring/(page+suffix)).stat().st_size > 0, page
    assert not (app/'Games').exists()
    print('Verified activity book, native Coloring and',len(pages),'personal pages')

if __name__ == '__main__':
    check(Path(sys.argv[1]))
