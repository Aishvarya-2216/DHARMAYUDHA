"""Short nonmusical attack sounds for the existing MetaSound import pipeline."""
from pathlib import Path
import numpy as np,wave
folder=Path(__file__).resolve().parents[1]/'Build/Foley'
folder.mkdir(parents=True,exist_ok=True)
rng=np.random.default_rng(76)
t=np.arange(48000)/48000
noise=rng.normal(size=t.size)
def lp(width):return np.convolve(noise,np.ones(width)/width,mode='same')*np.sqrt(width)
def thump(t):return np.sin(2*np.pi*(42*t-1.8*np.exp(-29*t)))*np.exp(-7*t)
wind=lp(43)
for name,x in {
'SolarSnap':np.sin(2*np.pi*(196*t+11*np.exp(-19*t)))*np.exp(-12*t)+.45*lp(7)*np.exp(-5*t),
'Crescent':.39*lp(6)*(np.exp(-120*(t-.07)**2)+np.exp(-170*(t-.26)**2))+.29*noise*np.exp(-18*t)+.25*np.sin(11926*t)*np.exp(-9*t),
'GadaWind':.48*wind*np.exp(-6*t)+.35*lp(18)*np.exp(-50*(t-.18)**2)+thump(t),
'ShulaQuake':thump(t)+.53*lp(100)*np.exp(-4*t)+.2*noise*np.exp(-7*t)*np.maximum(0,np.sin(105*t))**9,
'Thunder':.56*noise*(np.exp(-32*t)+np.exp(-2000*(t-.095)**2))+.46*lp(68)*np.exp(-3.6*t),
'Serpent':.29*(noise-lp(7)*.38)*np.exp(-4*t)*(.63+.37*np.cos(82*t))+.34*wind*np.exp(-10*(t-.19)**2)
}.items():
    pcm=(27700*np.tanh(x)*np.minimum(1,t*2600)*np.minimum(1,(1-t)*25)).astype('<i2')
    with wave.open(str(folder/(name+'.wav')),'wb') as w:
        w.setparams((1,2,48000,len(pcm),'NONE','NONE')); w.writeframes(pcm.tobytes())
