"""Original synthesized effects and ambient score for Horizontes."""
from pathlib import Path
import numpy as np
import wave

root=Path(__file__).resolve().parents[1]/'assets/audio'
root.mkdir(parents=True,exist_ok=True)
rate=22050
rng=np.random.default_rng(7319)
def save(name,samples):
    samples=np.clip(samples,-.9,.9)
    with wave.open(str(root/(name+'.wav')),'wb') as file:
        file.setnchannels(1); file.setsampwidth(2); file.setframerate(rate)
        file.writeframes((samples*32767).astype('<i2').tobytes())
def tone(seconds,freq,decay=8):
    t=np.arange(int(rate*seconds))/rate
    return t,np.sin(2*np.pi*freq*t)*np.exp(-t*decay)*np.minimum(t*300,1)
t,s=tone(.09,620,35); save('click',s*.16)
t,s=tone(.2,180,22); save('order',s*.18+np.sin(t*2*np.pi*360)*np.exp(-t*30)*.05)
for name,length,base in [('chop',.18,180),('build',.25,100),('shot',.23,85),('boom',.7,46)]:
    t,s=tone(length,base,9 if name=='boom' else 24)
    noise=rng.uniform(-1,1,len(t))
    noise=np.convolve(noise,np.ones(5 if name=='boom' else 2)/(5 if name=='boom' else 2),'same')
    envelope=np.exp(-t*(5 if name=='boom' else 28))*np.minimum(t*600,1)
    save(name,(noise*.7+s*.25)*envelope*.5)
t,s=tone(.75,330,5)
save('complete',.12*(s+np.sin(2*np.pi*440*t)*np.maximum(0,1-abs(t-.22)/.24)+np.sin(2*np.pi*660*t)*np.maximum(0,1-abs(t-.45)/.25)))
t,s=tone(.8,130,4); save('alert',s*.23+np.sin(2*np.pi*195*t)*np.exp(-t*6)*.1)
# An original, seamless, sparse pad progression; no sampled songs or recordings.
duration=48
music=np.zeros(rate*duration)
for start,notes in [(0,[146.8324,220,293.6648]),(12,[130.8128,195.9977,261.6256]),(24,[164.8138,220,329.6276]),(36,[146.8324,220,293.6648])]:
    length=16
    t=np.arange(rate*length)/rate
    envelope=np.sin(np.pi*np.minimum(t/3,1)/2)**2*np.sin(np.pi*np.minimum((length-t)/5,1)/2)**2
    pad=np.zeros(len(t))
    for n,freq in enumerate(notes):
        pad+=(np.sin(2*np.pi*freq*t)+.16*np.sin(2*np.pi*freq*2*t))*(.75+.25*np.sin(2*np.pi*.12*t+n))*.025
    indices=(np.arange(len(t))+start*rate) % len(music)
    music[indices]+=pad*envelope
save('ambient',music)
(root/'LICENSE.txt').write_text('Original synthesized sound effects and ambient score created for Horizontes. No third-party recordings or compositions.\n',encoding='utf-8')
print('Created 9 original audio files.')
