"""Independent asset, routing and die coverage checks for both Tour layouts."""
from pathlib import Path
from hashlib import md5
import wave,json,re
import numpy as np
import cv2 as cv
from PIL import Image
root=Path(__file__).resolve().parents[2]
media=root/'Media'
report=root.parent/'Twilight-Review'
for name,expected in [('paper-lines','4ea745392667bce993a297f87dc1d582'),('sheet-outlines','fba99ac63296bdd2a59c41960f4faf4f')]:
    assert md5((media/(name+'.json')).read_bytes()).hexdigest()==expected
data=json.loads((media/'paper-lines.json').read_text())
boxes=json.loads((media/'tour-placements.json').read_text())
cast=np.array(Image.open(media/'tour-cast.png'))[:,:,3]
assert cast.shape==(1920,1920)
subjects=json.loads((media/'subjects.json').read_text())
for k,cell in enumerate(subjects[124:160]):
    x,y,side=cell['x'],cell['y'],cell['side']
    assert (cell['atlas'],x,y,side)==(12,k%6*320,k//6*320,320)
    assert 0<=cell['seed']<side*side
    assert cast[y:y+side,x:x+side].flat[cell['seed']]>127

for i,sheet in enumerate(data):
    ids={a['art'] for a in sheet.values()}
    if i not in (7,17):
        assert not ids.intersection(range(124,160))
        continue
    assert ids==set(range(124,160)) and len(sheet)==36
    assert sheet.keys()==boxes[str(i)].keys()
    overflow=0
    for key,cell in sheet.items():
        assert cell['art']==data[7][key]['art']
        n=cell['art']-124
        x=n%6*320;y=n//6*320
        alpha=cast[y:y+320,x:x+320]
        assert alpha.max()==255 and not alpha[[0,-1],:].any() and not alpha[:,[0,-1]].any(),n
        px,py,w,h=boxes[str(i)][key]
        a=cv.resize(alpha,(round(w*4),round(h*4)),interpolation=cv.INTER_LINEAR)
        die=np.array(cell['die'][0]).reshape(-1,2)
        poly=np.rint(4*(die-[px-w/2,py-h/2])).astype('int32')
        mask=cv.fillPoly(np.zeros_like(a),[poly],255)
        overflow+=np.count_nonzero((a>0)&(mask==0))
    assert not overflow,(i,overflow)
    print('layout',i,'36 prints, no escaping alpha at 4x')
foley=(root/'Sources/Foley.swift').read_text()
cues=set(re.search(r'CaseIterable \{case ([^}]+)',foley)[1].split(', '))
src='\n'.join(p.read_text(encoding='utf8') for p in (root/'Sources').glob('*.swift'))
assert cues==set(re.findall(r'play\(\.(\w+)',src))
wanted={f'{cue}{v}.wav' for cue in cues for v in range(1 if cue in ('tear','celebrate') else 3)}
wanted.update(['Daytrip.wav','NightService.wav','PaperTrail.wav','CloverWaltz.wav'])
html=(report/'Listening.html').read_text(encoding='utf8')
assert wanted=={p.name for p in media.glob('*.wav')}==set(re.findall('data-file="../Sugarwing/Media/(.+?)"',html))
assert len({md5((media/f).read_bytes()).digest() for f in wanted})==len(wanted)
for f in sorted(wanted):
    with wave.open(str(media/f),'rb') as wav:
        assert wav.getparams()[:3]==(1,2,24000)
        count=wav.getnframes()
        a=np.frombuffer(wav.readframes(count),'<i2')/32767
    assert f'{count/24000:.3f}</td>' in html.split('Media/'+f+'"',1)[1].split('</tr>',1)[0]
    peak=max(abs(a))
    if count>24000*10:
        assert abs(20*np.log10(np.sqrt((a*a).mean()))+26)<.01 and peak<.245
        assert abs(a[-1]-a[0])<.002
    else:
        assert abs(20*np.log10(peak)+(3 if f.startswith('celebrate') else 6))<.01
        assert a[0]==a[-1]==0
print(len(cues),'routed cues,',len(wanted),'unique WAVs including 4 loop beds. Levels, endpoints and listening rows OK.')

