"""Original synthesized raga-inspired loop, without third-party sample inputs."""
from pathlib import Path
import wave
import numpy as np
rate=22050
length=32
out=np.zeros((rate*length,2),dtype=np.float64)
def add(freq,start,duration,amp,pan=0,style='string'):
    t=np.arange(int(duration*rate))/rate
    if style=='drum':
        phase=2*np.pi*(freq*t+18*(1-np.exp(-35*t))/35)
        v=(np.sin(phase)+.23*np.sin(phase*2.8))*np.exp(-t*14)
    else:
        v=sum(np.sin(2*np.pi*freq*h*t)/(h*h) for h in range(1,8))
        v*=np.exp(-t*2.7/duration)*(1-np.exp(-t*100))
    at=int(start*rate)
    v=v[:min(len(v),len(out)-at)]*amp
    out[at:at+len(v),0]+=v*(1-pan)*.5
    out[at:at+len(v),1]+=v*(1+pan)*.5
for beat in range(64):
    start=beat*.5
    add(68 if beat%4==0 else 118,start,.38,.19 if beat%4==0 else .08,-.2 if beat%2 else .2,'drum')
    if beat%2==0:add(146.832,start,1.25,.027,-.2)
    if beat%8==0:add(73.416,start,3.8,.065,.2)
melody=[0,2,3,7,5,3,2,0,7,10,12,10,7,5,3,2]
for i in range(32):
    add(293.665*2**(melody[i%16]/12),i,1.4,.075,np.sin(i)*.35)
# Ensure the tail wraps cleanly into the opening of the loop.
ramp=np.linspace(0,1,1102)
out[:1102]*=ramp[:,None]
out[-1102:]*=ramp[::-1,None]
out=np.tanh(out)
Path('audio').mkdir(exist_ok=True)
with wave.open('audio/lanka_theme.wav','wb') as f:
    f.setnchannels(2);f.setsampwidth(2);f.setframerate(rate)
    f.writeframes((out*32767).astype('<i2').tobytes())
