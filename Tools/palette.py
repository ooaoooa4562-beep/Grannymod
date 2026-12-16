"""Synthesize seamless game material maps and original mono sound bank from mathematical functions."""
import numpy as np, wave
from scipy.ndimage import gaussian_filter
from scipy.signal import butter,sosfilt
from PIL import Image
rng=np.random.default_rng(451)
n=512
y,x=np.mgrid[:n,:n]/n
def noise(scale):
    a=gaussian_filter(rng.normal(size=x.shape),scale,mode='wrap')
    return a/a.std()
def tex(name,value):
    a=np.uint8(255*np.clip(value,0,1))
    Image.fromarray(a).convert('RGB').save('Assets/Textures/'+name+'.png')
cloud=noise(24); dirt=noise(3); speck=noise(.4)
grain=np.sin(np.pi*2*(x*74+cloud*.55+dirt*.1))
boards=np.mod(x*8,1)
joint=(boards<.026)|((np.mod(y*2+np.floor(x*8)*.618,1)<.009))
tex('Oak',.69+.055*grain+.04*speck+.074*cloud+.04*dirt-.38*joint+.07*np.sin(np.floor(x*8)*19))
fracture=np.abs(cloud+.18*dirt)<.028
tex('Plaster',.77+.08*cloud+.09*dirt+.045*speck-.37*fracture)
tex('Rust',.68+.11*cloud+.14*dirt+.096*speck-.21*(dirt>1))
tex('Paper',.69+.08*cloud+.04*dirt+.03*speck+.10*np.cos(16*np.pi*x+1.3*np.sin(12*np.pi*y))-.12*(np.abs(np.cos(16*np.pi*x)+np.cos(12*np.pi*y))<.22)-.24*fracture)
tex('Cloth',.7+.09*cloud+.075*dirt+.03*speck+.065*np.sin(80*x*np.pi)*np.cos(80*y*np.pi))
tex('Glass',.58+.08*cloud+.09*dirt+.05*speck+.06*noise(1)-.14*(np.mod(x*7+cloud*.024,1)<.04))
sr=22050
def cue(name,dur,func):
    t=np.arange(int(sr*dur))/sr
    def hiss(cut):
        a=sosfilt(butter(2,cut,fs=sr,output='sos'),rng.normal(size=t.shape))
        return a/a.std()
    def sine(f):return np.sin(2*np.pi*f*t)
    signal=func(t,sine,hiss)
    signal*=np.minimum(1,np.minimum(t,dur-t)*120)
    data=np.int16(signal*26700/max(abs(signal)))
    with wave.open('Assets/Audio/'+name+'.wav','w') as out:
        out.setparams((1,2,sr,len(t),'NONE','not compressed'));out.writeframes(data.tobytes())
for name,hz,f in [('wood',131,900),('stone',84,2320),('grass',53,3400)]:
    for i in range(3):
        cue(name+str(i),.42,lambda t,s,h:(h(f)*.43+s(hz+i*8)+.27*s(hz*2.33))*np.exp(-t*(14+i))+.23*h(3200)*np.exp(-abs(t-.108)*34))
for name,hz in [('impact',165),('click',790),('tick',1342),('snap',330),('glass',2860),('alarm',924)]:
    cue(name,.85,lambda t,s,h:(s(hz)+s(hz*1.614)+h(hz*2.7))*np.exp(-t*(6 if hz>1000 else 14))+.22*s(hz*.86)*np.exp(-5*t))
for name,hz in [('door',262),('creak',416),('engine',62),('voice',88),('scare',132)]:
    cue(name,1.42,lambda t,s,h:(s(hz+np.sin(t*9)*2)+.56*s(hz*2.1)+.55*s(hz*3.01)+.4*h(hz*2)+(.55*h(5100) if name=='scare' else 0))*np.sin(t*np.pi/1.42)**2*(1+.38*s(5)))
for name,hz in [('wind',310),('breath',1120),('thunder',90),('rustle',3200)]:
    cue(name,4,lambda t,s,h:h(hz)*(.58+.37*s(.5)+.05*s(13))*np.sin(np.pi*t/4)**2)
for name,hz in [('menu',55),('chase',82)]:
    cue(name,12,lambda t,s,h:(s(hz)+s(hz*1.492)+s(hz*1.013)+.33*h(140))*.27+
        sum((s(hz*step)+.55*s(hz*step*2.03))*np.exp(-np.mod(t-i*1.5,12)*1.88) for i,step in enumerate([4,5.98,4.74,3,4.48,5,3.17,2]))+
        (s(49)*np.exp(-np.mod(t,.375)*12) if name=='chase' else 0))
