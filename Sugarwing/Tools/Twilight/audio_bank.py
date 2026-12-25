"""Render Sugarwing's original 24 kHz mono PCM bank and its listening sheet.
Run with Python 3, numpy and scipy. No sample libraries or network calls.
"""
import wave, math
from pathlib import Path
import numpy as np
from scipy.signal import butter, sosfilt
ROOT = Path(__file__).resolve().parents[2]
MEDIA = ROOT / "Media"
OUT = ROOT.parent / "Twilight-Review"
OUT.mkdir(exist_ok=True)
SR = 24000
tau = 2*np.pi
rows = []
# cue, duration, usage, trigger
cues = [
("foil",.064,"Perforation chatter, slow / medium / fast","Packet.drawTear → Game.cover.ripped (pull speed)"),
("peel",.171,"Adhesive lifting","Play.move, unpeel, Floating.recall"),
("press",.316,"Seat, then a glass harmonic","Play.land after the 85 ms settle"),
("lift",.134,"Selected sticker, preview or sound restored","Play.drop (tap), Album.previewSticker / unmute"),
("tick",.082,"Button or option tap","Game.button, Navigation.presentPage, PlacementSettings"),
("putBack",.215,"Soft zip back into tray","Drop.zipToTray, Play.putBack"),
("turn",.333,"A leaf turning","Navigation.goHome, Game.restartSheet, Album catalog toggle"),
("celebrate",1.58,"Completion flourish","Celebration.begin"),
("grip",.071,"Fingertip meets paper","Play.start"),
("tack",.142,"Short brush of moving paper","Play.move after 54 pt of travel, throttled to 140 ms"),
("release",.187,"Last thread lets go","Game.openPack"),
("click",.203,"Two parked pieces lock","Floating.leaveLoose (join)"),
("paper",.114,"Finger on a placed sticker","Play.tapBoard"),
("hint",.469,"Guide glissando","Play.hint"),
("swish",.313,"Card leaves the table","Celebration.dismissTally"),
("reveal",.702,"Reward stamp, pack unlock, sheet appears","Celebration.step, Album.welcomePack, Game.openPack"),
("bloom",.294,"Wrapper comes forward","Navigation.focusPack"),
("tear",1.30,"Continuous foil pull, faded on release","Game.cover.tearStarted → Foley.endTear"),
("wrong",.182,"Muted falling double knock","Drop.zipToTray (wrong), Floating.leaveLoose (near miss)"),
("park",.129,"Lay loose piece down","Floating.leaveLoose (no join or miss)"),
("deal",.258,"Incoming tray hand","Play.land (new hand), Game.openPack (first hand)"),
("count",.072,"Score beads, low / middle / high","Celebration.step as count crosses each of 11 steps"),
]
def freq(n):
    return 440*2**((n-69)/12)
def save(name,x,purpose,trigger,loop=False):
    target = MEDIA / (name+".wav")
    if loop:
        x -= x.mean()
        x *= 10**(-26/20)/np.sqrt(np.mean(x*x))
        x = .218*np.tanh(x/.218)
        x *= 10**(-26/20)/np.sqrt(np.mean(x*x))
        assert max(abs(x)) < .244, (name,max(abs(x)))
    else:
        edge = np.arange(len(x))
        x *= np.minimum(1,np.minimum(edge/18,edge[::-1]/220))
        x *= 10**((-3 if name.startswith("celebrate") else -6)/20)/max(abs(x))
    pcm = np.rint(x*32767).astype("<i2")
    with wave.open(str(target),"wb") as wav:
        wav.setparams((1,2,SR,0,"NONE","NONE"))
        wav.writeframes(pcm.tobytes())
    rows.append((target.name,purpose,len(x)/SR,trigger))
def effect(index,spec,v):
    cue,dur,purpose,trigger=spec
    rng=np.random.default_rng(905+10*index+v)
    x=np.zeros(round(SR*dur))
    p=[.952,1.,1.053][v] if cue not in ("celebrate","reveal","hint","press") else 1
    def add(at,y):
        i=round(at*SR); n=min(len(x)-i,len(y))
        if n>0: x[i:i+n]+=y[:n]
    def tap(at,hz,vol,decay,bend=0,attack=.0015,metal=.08):
        t=np.arange(round(SR*decay*7))/SR
        phase=tau*hz*p*(t+bend*.019*(1-np.exp(-t/.019)))
        body=np.sin(phase)+.19*np.sin(2.006*phase)+metal*np.sin(3.93*phase)*np.exp(-3*t/decay)
        add(at,vol*body*(1-np.exp(-t/attack))*np.exp(-t/decay))
    def brush(at,span,low,high,vol,power=1.3,skew=0):
        u=np.arange(round(SR*span))/(SR*span)
        z=sosfilt(butter(2,[low,high],btype='bandpass',fs=SR,output='sos'),rng.normal(size=len(u)))
        add(at,vol*z*np.sin(np.pi*u)**power*np.exp(-skew*u))
    def paper(at,vol):
        tap(at,167,vol,.022,.74);brush(at,.046,240,1640,vol*.42,.6,2)
    def bells(notes,dt,decay):
        dt*=1+.075*(v-1)
        decay*=1+.055*(1-v)
        for j,n in enumerate(notes):
            tap(.005+dt*j,freq(n),.53,decay,.015,.004,.18+.05*v)
            tap(.01+dt*j,freq(n+12),.10+.03*v,decay*.8,0,.003)
    if cue in ("foil","tear","peel"):
        short=cue=="foil"
        brush(0,dur,320,2200,.19,.42)
        count={"foil":6,"tear":74,"peel":19}[cue]
        for i in range(count):
            u=(i+rng.random()*.7)/count
            f=(1+u*.8)*[.8,1,1.23][v] if short else (.58+u*.67)
            amp=(.16+.72*rng.random())*(.35+.65*math.sin(math.pi*u))
            brush(u*dur,.005+rng.random()*.019,1250*f,3950*f,amp,.6,1.2)
            tap(u*dur,390*f,amp*.46,.005,.8)
        if cue=="peel": tap(.074,455,.38,.025,-.49)
    elif cue=="press":
        paper(0,.86);tap(.007,314,.58,.028,.36);tap(.028,freq(79),.29,.063,.04,.003)
        tap(.063,freq(86),.145,.052,0,.005)
    elif cue in ("grip","paper","park"):
        paper(.001,1);tap(.009,{"grip":360,"paper":478,"park":256}[cue],.33,.019,-.22)
        if cue=="park":brush(.019,.086,180,930,.24)
    elif cue=="wrong":
        tap(0,328,.67,.035,.28);tap(.063,212,.58,.034,.32);brush(.017,.114,200,740,.19)
    elif cue=="tack":
        brush(0,dur,260,1410,.58);brush(.021,.097,1780,3120,.088)
    elif cue in ("putBack","swish","turn","deal"):
        brush(0,dur,180,1360,.42,1.8);brush(.018,dur*.74,1050,3850,.09)
        if cue=="turn": paper(.245,.48);brush(.008,.087,720,2460,.17)
        if cue=="putBack": tap(.021,262,.21,.064,1.65);paper(.142,.56)
        if cue=="deal":
            for j in range(5):tap(.02+j*.037,312+j*48,.45,.014,-.22)
    elif cue=="celebrate":
        for j,(at,n) in enumerate([(0,67),(.115,74),(.184,76),(.329,83),(.566,81),(.699,79),(.96,86)]):
            tap(at,freq(n),.49,.158,0,.006,.21);tap(at,freq(n-12),.32,.125,-.02,.003)
        for n in [48,55,64]: tap(.315,freq(n),.23,.267,0,.012)
        for n in [55,59,64,71]: tap(.95,freq(n),.23,.18,0,.009)
    elif cue=="reveal":bells([74,79,83,88],.074,.107)
    elif cue=="hint":bells([79,86],.104,.095)
    elif cue=="bloom":
        brush(0,.23,150,1460,.13);tap(.009,446,.6,.058,-.43);tap(.069,669,.36,.054,-.16)
    elif cue=="release":
        brush(0,.063,810,4200,.38,.58,1.4);tap(.004,272,.8,.042,.94);tap(.023,680,.21,.03,.26)
    elif cue=="lift": tap(0,591,.68,.029,-.55);tap(.035,835,.24,.023,-.14)
    elif cue=="tick":tap(0,542,.64,.014,.35);tap(.006,1432,.19,.01);brush(0,.035,600,3000,.13)
    elif cue=="click":tap(0,417,.77,.016,.36);tap(.027,847,.56,.037,.18);paper(.015,.46)
    elif cue=="count":tap(0,freq([76,79,81][v])/p,.62,.015,.05,.001,.3)
    else: raise ValueError(cue)
    save(cue+str(v),x,purpose,trigger)


# Original 24-bar forms. The bell lines use chord indices, including extended
# tones above the octave. Wrap the actual instrument and room tails at bar 24.
def music(track,bpm,changes,line,kind,trigger):
    beat=60/bpm
    n=round(SR*beat*96)
    a=np.zeros(n)
    rng=np.random.default_rng(7920+kind)
    def note(at,midi,length,gain,voice):
        d=length*beat
        t=np.arange(round((d+1.18)*SR))/SR
        f=freq(midi)*2**(rng.normal(0,.0012))
        ph=tau*f*t
        rise,fall,partials={
          'felt':(.009,.49,[(1,1),(2.002,.31),(3.003,.12),(4.01,.059)]),
          'glass':(.012,.66,[(1,1),(2.001,.15),(2.999,.13),(4.19,.056)]),
          'wood':(.003,.17,[(1,1),(2,.23),(3.94,.22),(6.11,.027)]),
          'reed':(.068,1.6,[(1,1),(2,.25),(3,.115)]),
          'bass':(.016,.64,[(1,1),(2,.39),(3,.181),(4,.038)])
        }[voice]
        y=np.zeros_like(t)
        for k,weight in partials:
            y+=weight*np.sin(k*ph+.04*np.sin(29*t))*np.exp(-(1+.41*(k-1))*t/fall)
        if voice in ('glass','reed','felt'):y+=.31*np.sin(.9982*ph)*np.exp(-t/fall)
        y*=gain*(1-np.exp(-t/rise))*np.exp(-np.maximum(0,t-d)/.135)*rng.uniform(.93,1.03)
        start=round(SR*(at*beat+rng.uniform(-.009,.009)))%n
        z=min(n-start,len(y));a[start:start+z]+=y[:z];a[:len(y)-z]+=y[z:]
    for bar in range(24):
        base=bar*4
        root,*ch=changes[bar%8]
        note(base,root,2.4,.48,'bass')
        if bar%4!=3:note(base+2.54,root+7,1,.235,'bass')
        for k,nn in enumerate(ch):
            note(base+.055*k,nn,2.9,.13 if kind==2 else .18,'reed' if kind==2 else 'felt')
        for k,at in enumerate([[.6,1,1.6,2.5,3.55],[.52,1.5,2.05,3.56],[.75,1.5,2.5,3.25]][kind]):
            if (k+bar)%7==5 or bar%8==7 and at>1.7:continue
            note(base+at,ch[(k*3+bar)%len(ch)],.66,.215,'wood' if kind!=2 else 'felt')
        phrase=line[(bar+([0,3,0][bar//8]))%8]
        for at,j in phrase:
            if bar%8==7 and at>2:continue
            degree=ch[j%len(ch)]+12*(1+j//len(ch))
            voice=['wood','felt','glass'][kind]
            if 8<=bar<16:
                voice=['felt','wood','felt'][kind]
                if at>=2:at+=.25
            note(base+at,degree,.85,.31 if voice=='glass' else .43,voice)
            if bar>=16 and j<3 and at<2:note(base+at+.055,degree-12,1,.13,'glass')
        if kind!=2:
            for at in ([1.04,3.04] if kind==0 else [1.56,3.56]):
                note(base+at,49,.05,.085,'wood')
    dry=a.copy()
    for sec,gain in [(.053,.15),(.091,.11),(.157,.088),(.231,.072),(.367,.046),(.51,.038),(.73,.021)]:
        a+=gain*np.roll(dry,round(sec*SR))
    a=np.tanh(a*.78)
    save(track,a,["Window shopping • skipping wood keys","Paper trail • felt piano & brushed mallets","Night service • glass, soft reeds & muted piano"][kind],trigger,True)

def clover():
    """32 bars in 3/4. Fingerpicked strings, mellow clarinet and pizzicato bass."""
    beat=60/96
    a=np.zeros(SR*60)
    rng=np.random.default_rng(810)
    changes=[(41,57,60,64,67),(45,55,60,64,69),(46,57,62,65,69),(43,58,62,65,69),
             (38,57,60,65,69),(43,58,62,65,69),(36,55,60,62,65),(36,55,58,62,64)]
    # Each phrase leaves the third beat open for a fingerpicked reply.
    line=[[(0,72),(.7,76),(1,77)],[(.5,74),(1.5,72)],[(0,69),(1,65),(1.7,67)],
          [(0,70)],[(.5,69),(1,72),(2,77)],[(.5,74),(1.25,70)],
          [(0,67),(1.5,65),(2,62)],[(.5,64)],
          [(0,69),(1.5,72)],[(0,76),(.5,72),(1.25,69)],[(0,74),(1.75,77)],
          [(.5,79),(1,77),(2,74)],[(0,72),(.7,69),(1,65)],[(1,67),(2,70)],
          [(0,69),(.5,67),(1.5,65)],[(0,64)]]
    def play(at,pitch,voice,level):
        t=np.arange(round(1.85*SR))/SR
        phi=tau*freq(pitch)*t
        if voice=='wind':
            ph=phi+.083*np.sin(32*t)*np.minimum(1,t*3)
            y=(np.sin(ph)+.20*np.sin(3*ph)+.07*np.sin(2*ph)+.032*np.sin(5*ph))
            y*=(1-np.exp(-t/.045))*np.exp(-t/.59-np.maximum(0,t-.39)/.088)
        else:
            low=voice=='bass'
            y=np.zeros_like(t)
            for j,gain in enumerate([1,.47,.21,.145,.09,.05] if low else [1,.36,.23,.06,.07,.018],1):
                y+=gain*np.sin(phi*j*(1+.000052*j*j))*np.exp(-t*(1+.39*j)/(.54 if low else .41))
            y*=(1-np.exp(-t/(.011 if low else .005)))*np.minimum(1,(1.85-t)/.09)
        start=round((beat*at+rng.uniform(-.007,.007))*SR)%len(a)
        y*=level*rng.uniform(.945,1.05)
        n=min(len(y),len(a)-start)
        a[start:start+n]+=y[:n]
        a[:len(y)-n]+=y[n:]
    for bar in range(32):
        base=bar*3
        bass,*ch=changes[bar%8]
        play(base,bass,'bass',.45)
        if bar%4==1:play(base+2.07,bass+7,'bass',.17)
        for j in range(3):
            play(base+1+.038*j,ch[j],'pluck',.184-.024*j)
        if bar%8!=7:
            play(base+2.04,ch[1],'pluck',.115)
            play(base+2.59,ch[3 if bar%2 else 2],'pluck',.15)
        for t,p in line[bar%16]:
            if 8<=bar<24:
                play(base+t,p,'pluck',.39)
            else:
                play(base+t,p,'wind',.275)
        if 16<=bar<24 and bar%2:play(base+1.95,ch[-1],'wind',.17)
    dry=a.copy()
    for dt,gain in [(.035,.122),(.094,.093),(.14,.081),(.245,.062),(.37,.039),(.49,.022)]:
        a+=gain*np.roll(dry,round(dt*SR))
    save('CloverWaltz',a,'Clover waltz · fingerpicked strings, clarinet and pizzicato bass',
         'Game.rebuild → Honey Hollow, wrapper through tally',True)

def main():
    for i,spec in enumerate(cues):
        for v in range(1 if spec[0] in ("celebrate","tear") else 3):effect(i,spec,v)
    music('Daytrip',90,[(43,59,62,64,69),(40,55,59,62,66),(36,55,60,64,71),(38,57,60,64,66),
       (35,54,59,62,69),(40,55,59,64,67),(41,57,60,64,67),(38,57,60,62,66)],
       [[(.5,1),(1.5,2),(2,0)],[(.5,2),(1,0),(2.5,1)],[(0,2),(1.5,3),(2,1),(3.5,0)],[(1,2)],[(0,1),(.55,2),(2,3)],[(1,2),(2.5,0)],[(.5,1),(1.5,2),(2.5,1)],[(0,2),(1,0)]],0,'Game.rebuild → album, focus and collection')
    music('PaperTrail',80,[(36,55,59,64,67),(43,57,59,62,67),(45,55,60,64,71),(41,57,60,64,67),
        (38,57,60,65,69),(40,55,59,64,67),(41,57,60,64,69),(43,55,57,62,67)],
        [[(0,1),(1.5,3),(2.5,2)],[(1,1),(2,0)],[(.5,1),(1,2),(2.5,0)],[(0,2)],[(1,0),(2,1),(3,3)],[(.5,2),(2.5,1)],[(0,2),(1,1)],[(.5,0)]],1,'Game.rebuild → all other game pages, including Pearl Remix')
    music('NightService',72,[(40,55,59,62,66),(36,55,59,62,64),(43,54,59,62,69),(38,57,60,64,66),
        (45,55,60,64,71),(40,55,59,62,67),(36,55,59,64,69),(38,54,57,62,64)],
        [[(.75,1),(1.5,2),(3,0)],[(.5,3),(2.25,1)],[(0,2),(1.5,0),(2.5,1)],[(1,3)],[(0,0),(1,2),(1.75,3)],[(.75,2),(2.5,1)],[(0,2),(1.5,0),(3,1)],[(1,2)]],2,'Game.rebuild → Twilight Tour, wrapper through tally')
    clover()
    table=''.join(f'<tr><td><button data-file="../Sugarwing/Media/{file}">▶ {file}</button></td><td>{desc}</td><td>{d:.3f}</td><td>{trig}</td></tr>' for file,desc,d,trig in rows[-4:]+rows[:-4])
    (OUT/'Listening.html').write_text("""<!doctype html><meta charset="utf-8"><title>Sugarwing • Listening sheet</title>
<style>body{max-width:1100px;margin:3em auto;padding:0 2%;background:#faf6ef;color:#2f2849;font:16px/1.45 system-ui}header{position:sticky;top:0;background:#faf6ef;padding:10px 0;border-bottom:2px solid #7165a8}h1{margin:0}button{background:#493b7b;color:white;border:none;border-radius:18px;padding:.6em 1em;cursor:pointer;white-space:nowrap}button:hover,.active{background:#0c746d}td,th{text-align:left;padding:9px;border-bottom:1px solid #ded6cf}audio{width:55%;vertical-align:middle}</style>
<header><h1>Sugarwing · Listening sheet</h1>24 kHz · mono · 16-bit PCM. Raw files, before in-game gain. Start at low volume.<br>
<audio controls></audio> <label><input type=checkbox> Loop</label> <b></b></header>
<table><tr><th>Play file</th><th>Purpose</th><th>Sec</th><th>Trigger</th></tr>"""+table+"""</table>
<script>const a=document.querySelector('audio');document.querySelector('input').onchange=e=>a.loop=e.target.checked;
for(const b of document.querySelectorAll('button'))b.onclick=()=>{document.querySelector('.active')?.classList.remove('active');b.classList.add('active');a.src=b.dataset.file;document.querySelector('b').textContent=b.textContent;a.play()}</script>""",encoding='utf8')
    print(len(rows),'files')
if __name__=='__main__':main()
