"""Render original non-musical hit transients for our UE MetaSound graphs."""
from pathlib import Path
import wave,math,random,struct
base=Path(__file__).resolve().parents[1]/'Build/Foley'
base.mkdir(exist_ok=True)
rate=48000
rng=random.Random(118)
sin,exp,pi=math.sin,math.exp,math.pi
for name,length in [('Blow',.42),('Blade',.72),('Gale',.48),('Break',1.22),('Step',.19),('Draw',.5)]:
    samples=[]
    lp=low=last=0
    for i in range(round(length*rate)):
        t=i/rate
        noise=rng.uniform(-1,1)
        lp+=.28*(noise-lp)
        low+=.09*(lp-low)
        high=lp-low
        hit=.67*sin(2*pi*(68*t-1.63*exp(-52*t)))*exp(-19*t)
        if name=='Blow':x=hit+.67*high*exp(-43*t)+1.5*low*exp(-15*t)
        if name=='Step':x=.48*hit+low*exp(-20*t)+.4*high*exp(-42*t)
        if name=='Gale':x=(low*3+high*.34)*exp(-((t-.16)/.096)**2)
        if name=='Draw':x=high*.43*sin(2*pi*t*(120+370*t))*exp(-6*t)+low*.68*exp(-((t-.12)/.06)**2)
        if name=='Blade':
            x=.4*hit+high*.94*exp(-21*t)+sum(.145*sin(2*pi*f*t)*exp(-(7+j)*t) for j,f in enumerate([873,1564,2621,3558,5257]))
        if name=='Break':x=1.2*low*exp(-3*t)+.72*sin(2*pi*(42*t-.91*exp(-33*t)))*exp(-5*t)+.4*high*exp(-13*t)+.65*hit
        x*=min(1,t*2300,(length-t)*60)
        samples.append(int(28400*math.tanh(x*1.4)))
    with wave.open(str(base/(name+'.wav')),'wb') as w:
        w.setparams((1,2,rate,len(samples),'NONE','NONE'))
        w.writeframes(struct.pack('<%dh'%len(samples),*samples))
