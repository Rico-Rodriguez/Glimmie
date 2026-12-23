"""Render the original 32-bar Sugarwing theme. Run with Python and NumPy."""
import wave
from pathlib import Path
import numpy as np

rate=24000
beat=rate*60//100
track=np.zeros(32*4*beat)
rng=np.random.default_rng(621)
def note(at,key,voice,gain,length):
    n=int(length*beat)
    t=np.arange(n)/rate
    w=2*np.pi*440*2**((key-69)/12)*t
    if voice=="bass":
        sound=(np.sin(w)+.24*np.sin(w*2)) * np.exp(-3*t)
    elif voice=="bell":
        sound=(np.sin(w)+.22*np.sin(2.007*w)*np.exp(-6*t)+.14*np.sin(3.98*w)*np.exp(-10*t))*np.exp(-4*t)
    elif voice=="wood":
        sound=(np.sin(w)+.36*np.sin(3.01*w)*np.exp(-10*t)+.12*np.sin(5.07*w)*np.exp(-24*t))*np.exp(-8*t)
    elif voice=="brush":
        noise=rng.normal(0,.45,n)
        sound=np.diff(noise,prepend=0)*np.exp(-32*t)
    else:
        sound=(np.sin(w)+.28*np.sin(w*1.003)+.21*np.sin(w*2))*np.exp(-2*t)
    attack=.035 if voice in ("bass","keys") else .005
    env=np.minimum(1,t/attack)*np.minimum(1,(length*beat/rate-t)/.055)
    idx=(int(at*beat)+np.arange(n))%len(track)
    track[idx]+=sound*env*gain
    if voice in ("bell","wood","keys"):
        track[(idx+int(.31*beat))%len(track)]+=sound*env*gain*.085
        track[(idx+int(.73*beat))%len(track)]+=sound*env*gain*.047

# F major, two answering phrases, a quieter bridge and a turnaround.
chords=[(41,57,60,64,67),(38,53,57,60,64),(43,58,62,65,69),(36,55,58,62,65),
        (46,57,60,62,65),(45,55,60,64,67),(48,55,58,62,65),(41,57,60,62,67)]
melody=[
 [72,76,77,81],[79,77,76,72],[74,77,81,79],[76,74,72,0],
 [77,81,84,81],[79,76,72,0],[70,74,79,76],[77,0,72,0],
 [81,84,79,77],[76,72,69,0],[70,74,77,81],[79,0,76,72],
 [74,77,81,84],[82,81,79,76],[74,72,70,67],[69,0,0,0],
 [65,69,72,0],[67,64,60,0],[62,65,69,72],[70,0,67,0],
 [65,69,74,77],[76,0,72,69],[67,70,74,79],[76,74,72,0],
 [72,76,77,81],[84,81,79,77],[74,77,79,81],[79,76,74,0],
 [77,81,84,89],[88,84,81,79],[77,74,70,67],[69,0,67,0]]
for bar,c in enumerate([0,1,2,3,4,5,6,7]*2+[4,5,1,2,4,5,2,3]+[0,1,2,3,4,5,6,7]):
    start=bar*4
    bass,*voicing=chords[c]
    note(start,bass,"bass",.54,2.3)
    note(start+2.53,bass+7,"bass",.33,1.35)
    for i,key in enumerate(voicing):
        note(start+.03*i,key,"keys",.155,3.8)
        note(start+1.55+.02*i,key,"wood",.08,1)
        note(start+3.06+.02*i,key,"keys",.095,1.65)
    for j,k in enumerate(melody[bar]):
        if k:
            at=start+([.02,.68,1.55,2.64] if bar%2==0 else [.03,1.05,1.66,3.03])[j]
            note(at,k,"wood" if 16<=bar<24 else "bell",(.41,.25,.34,.29)[j],2.6)
    for j in range(4):
        note(start+j+.58,0,"brush",.035 if j%2 else .051,.32)
    if bar%4==3:
        for j,k in enumerate([60,64,67]): note(start+3+j*.33,k,"wood",.16,.9)
track-=track.mean()
track=.79*np.tanh(track/.79)
track*=10**(-26/20)/np.sqrt(np.mean(track**2))
print("RMS, peak dBFS",20*np.log10([np.std(track),np.max(np.abs(track))]))
assert np.max(np.abs(track))<.25
with wave.open(str(Path(__file__).resolve().parents[1]/"Media"/"Daytrip.wav"),"wb") as f:
    f.setparams((1,2,rate,0,"NONE","not compressed"))
    f.writeframes((track*32767).round().astype("<i2").tobytes())
