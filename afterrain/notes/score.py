"""Original score and sound design synthesized for ShiroSync / 末班来电.
Generate seven looping stems, ambience beds, and short interface/scene sounds.
Sampling is deterministic, including noise, on a clean numerical installation.
"""
from pathlib import Path
import numpy as np, math, soundfile as sf
from scipy.signal import butter, sosfilt, fftconvolve
from functools import lru_cache
out=Path(__file__).resolve().parents[1]/'audio'
out.mkdir(parents=True,exist_ok=True)
sr=32000
pi2=np.pi*2
rng=np.random.default_rng(717)
def sec(n):return np.arange(round(sr*n),dtype='float64')/sr
def sine(f,t,p=0):return np.sin(pi2*f*t+p)
def fl(a,cut,band='lowpass',ord=2):
    return sosfilt(butter(ord,cut,btype=band,fs=sr,output='sos'),a,axis=-1)
def noise(t):return rng.normal(size=len(t))
def freq(n):return 440*2**((n-69)/12)
def env(t,at,rel,length):return np.minimum(t/at,1)*np.clip((length-t)/rel,0,1)
def hit(v,t,atk=.002,rel=.02):return v*env(t,atk,rel,t[-1])
def wrap(l,v,start,gain=1):
    k=int(round(start*sr))%len(l)
    c=0
    while c<len(v):
        n=min(len(v)-c,len(l)-k)
        l[k:k+n]+=v[c:c+n]*gain
        c+=n;k=0
def pan(layer,v,start,gain,lr):
    wrap(layer[0],v,start,gain*math.sqrt(.5-.5*lr))
    wrap(layer[1],v,start,gain*math.sqrt(.5+.5*lr))
def save(name,x,peak=.88,oneshot=False):
    x=fl(x,32,'highpass')
    mx=np.max(abs(x))
    x=np.tanh(x*1.21/max(.00001,mx))*peak
    if oneshot:
        sf.write(out/(name+'.wav'),x.T,sr,subtype='PCM_16')
    else:
        import subprocess
        subprocess.run(['ffmpeg','-hide_banner','-loglevel','error','-y','-f','f32le','-ar',str(sr),'-ac','2','-i','pipe:0','-c:a','libvorbis','-q:a','5',str(out/(name+'.ogg'))],input=x.T.astype('<f4').tobytes(),check=True)
    print(name,len(x.T)/sr,round(20*np.log10(np.mean(x*x)**.5),2),flush=True)
def space(x,beats,level=.24,style='room'):
    y=x.copy()
    for i,j in enumerate([.375,.75,1.125,1.5,2.25]):
        y+=np.roll(x[::-1] if i%2==0 else x,round(j*beats*sr),axis=1)*level*.60**i
    t=sec(2.8)
    for c in [0,1]:
        ir=fl(noise(t),4400)*np.exp(-t*(2.1 if style=='room' else 3.2))*np.minimum(1,t/.05)
        ir/=np.sqrt(np.sum(ir*ir))
        wet=fftconvolve(y[c],ir,mode='full')
        wet[:len(ir)-1]+=wet[x.shape[1]:]
        y[c]+=wet[:x.shape[1]]*(.36 if style=='room' else .20)
    return y
@lru_cache(None)
def wave(kind,n,d):
    t=sec(d);f=freq(n)
    if kind=='felt':
        body=np.zeros_like(t)
        for h,v,dec in [(1,.89,.78),(2,.41,1.29),(3,.17,2.2),(4,.12,2.5),(5,.052,3.3),(7,.03,5)]:
            body+=(sine(f*h*np.sqrt(1+.00029*h*h),t)+.65*sine(f*h*.9986,t,.3))*v*np.exp(-dec*t)
        body+=fl(noise(t),3900)*.07*np.exp(-42*t)
        return hit(body,t,.006,.35)*.64
    if kind=='bell':
        return hit((sine(f,t,.4*sine(f*2,t)*np.exp(-t*8))+.42*sine(f*2.002,t)*np.exp(-1.75*t)+.14*sine(f*3.998,t)*np.exp(-4*t))*np.exp(-1.7*t),t,.006,.23)
    if kind=='pad':
        v=np.zeros_like(t)
        for j in [.996,1,1.0031]:
            for k in range(1,6):
                v+=sine(f*j*k,t,.015*k*np.sin(t*3.3)+n*.032+j*50)*.59/(k**1.72)
        return v*env(t,.6,.9,d)*(.74+.2*np.sin(t*2+n))
    if kind=='bass':
        return hit((sine(f,t)+.39*sine(f*2,t)+.15*sine(f*3,t)*np.exp(-5*t))*(.60+.40*np.exp(-2.8*t)),t,.018,.10)
    if kind=='edge':
        lfo=sine(.8,t)
        v=sine(f,t,1.5*sine(f*1.996,t)*np.exp(-9*t))+sine(f*1.004,t,.3*lfo)*.51+.22*sine(f*3,t)*np.exp(-6*t)
        return hit(np.tanh(1.4*v)*np.exp(-2*t),t,.004,.072)
    if kind=='spark':
        return hit((sine(f,t,1.45*np.exp(-20*t)*sine(f*.5,t))+.4*sine(f*2,t))*np.exp(-6*t),t,.001,.07)
    return t*0
def drums(k):
    t=sec(.8);w=noise(t)
    if k=='kick':v=np.sin(pi2*(48*t+2.85*(1-np.exp(-46*t))+.32*(1-np.exp(-210*t))))*np.exp(-9.5*t)+.08*w*np.exp(-390*t)
    if k=='snare':v=(sine(176,t,1.7*(1-np.exp(-90*t)))*np.exp(-19*t)+.68*fl(w,[1100,9300],'bandpass')*np.exp(-19*t)+.32*fl(w,[1250,4600],'bandpass')*np.exp(-9*t))
    if k=='rim':v=(sine(454,t)+.64*sine(771,t)+.25*sine(1324,t)+.27*w)*np.exp(-59*t)
    if k=='hat':v=fl(w,7700,'highpass')*np.exp(-80*t)
    if k=='open':v=fl(w,8500,'highpass')*np.exp(-16*t)
    if k=='crash':v=fl(w,6000,'highpass')*np.exp(-5*t)
    return hit(v,t,.0008,.05)
chords=[
 (30,[54,57,61,64,68]),(26,[50,57,61,64,66]),(33,[52,56,59,61,64]),(28,[52,56,59,64,66]),
 (30,[49,52,57,61,68]),(26,[50,54,57,61,64]),(23,[47,54,57,61,62]),(25,[49,56,59,61,65])]
theme=[
 [(0,73,1.5),(1.75,76,.25),(2,78,1.25),(3.5,80,.5)],
 [(0,81,1.75),(2,80,.75),(2.75,76,1.25)],
 [(0,73,1),(1,71,1.5),(2.5,69,1.5)],
 [(0,68,2),(2.5,64,.5),(3,68,.75)],
 [(0,73,1.25),(1.5,76,.5),(2,78,2)],
 [(.25,81,1),(1.5,80,.5),(2,76,1),(3,73,1)],
 [(0,71,1.75),(2,69,1),(3,66,.75)],
 [(0,68,2.25),(2.75,65,.5),(3.5,68,.5)]]
def score(name,bpm,bars,style):
    b=60/bpm;dur=round(b*4*bars*sr)
    dry=np.zeros((2,dur));wet=dry.copy();mid=dry.copy()
    danger=style in ['boss','chase']; soft=style in ['dawn','home']; rain=style=='avenue'
    def put(k,n,start,lenb,g,lr=0,into=None):
        wave_len=round(b*lenb,3)
        pan(wet if into is None else into,wave(k,n,wave_len),start*b,g,lr)
    for i in range(bars):
        bar=i*4
        root,c=chords[i%8]
        if danger and i%8 in [2,6]:root=26 if style=='boss' else 28
        for j,n in enumerate(c):
            put('pad',n-12 if danger and n>60 else n,bar+j*.033-.3,5.7,.074 if not soft else .054,[-.6,.18,-.26,.67,-.12][j])
            if not danger and j!=0:
                put('felt',n,bar+(j*.026 if i%2==0 else (j-1)*.24),4.5,.095 if not soft else .117,-.28+j*.08)
        if not danger:
            put('bass',root,bar,3.75,.36 if not soft else .19,0,dry)
            if i%2==0 and not soft:put('bass',root+12,bar+3.5,.5,.19,.04,dry)
            if (style=='dawn' or style=='title' or ((i%8)<5 and i>=4)) and (i%16<8 or i>12):
                for st,n,d in theme[i%8]:
                    put('felt' if style!='avenue' else 'bell',n+(0 if style!='home' else -12),bar+st,d+1.0,.26 if style!='avenue' else .19,.04)
                    if i>=8:put('bell',n-12,bar+st+.018,d+1,.13,-.12)
            if i%4==3 or i>=8:
                for j,k in enumerate([1,3,2,4,2,1,3,2]):
                    put('spark' if not soft else 'felt',c[k]+(12 if j%3 else 0),bar+j*.5+.02*(j%2),1.6,.074 if not soft else .042,.49*math.cos(j),mid)
        else:
            for j in range(8 if style=='boss' else 6):
                u=[0,.5,1.5,1.75,2.5,3.5][j] if style=='chase' else j*.5
                n=root+([0,0,12,7,0,12,0,7][j] if i%4!=3 else [0,0,12,7,0,0,7,12][j])
                put('edge',n,bar+u,.63,.38 if j%2==0 else .25,0,mid)
            put('bass',root,bar,1.92,.44,0,dry)
            put('bass',root+(-5 if i%4==3 else 0),bar+2,1.82,.40,0,dry)
            for j in range(16):
                if style=='boss' or j%2==0 or j in [7,11,13]:
                    v=c[[0,2,3,1,2,4,3,2][j%8]]+(12 if j in [3,6,11,14] else 0)
                    put('spark',v,bar+j*.25,.66,.09+.065*(j%4==0),.54*math.cos(j),mid)
            if i%16>=8 or (style=='boss' and i%8>=4):
                for st,n,d in theme[i%8]:
                    for shift in [0,-12]:
                        put('edge',n+shift,bar+st,d+.12,.119 if shift==0 else .088,shift/40,wet)
        drums_on=danger or (not soft and (i>=4 or rain))
        if drums_on:
            amp=1 if danger else .66
            if i%16==15:amp*=.52
            if danger:
                kicks=[0,1.5,2.75] if i%2==0 else [0,.75,2,2.5,3.75]
                if style=='boss' and i%4==3:kicks=[0,.75,1.5,2.5,3.25]
            else:kicks=[0,2.5] if i%2==0 else [0,.75,2,3.5]
            for j in kicks:pan(dry,drums('kick'),(bar+j)*b,.8*amp,0)
            for j in [1,3]:
                pan(dry,drums('snare' if danger or style=='title' else 'rim'),(bar+j+.017)*b,.36*amp,-.05)
                if rain:pan(mid,drums('snare'),(bar+j+.02)*b,.098,.19)
            for j in range(8):
                k='open' if (j==3 or j==7) and i%2==0 else 'hat'
                pan(dry,drums(k),(bar+j*.5+(j%2)*.026)*b,(.087 if j%2 else .046)*amp,math.sin(j*2)*.34)
            if i%4==3:
                for j in range(4):
                    pan(dry,drums('snare' if danger else 'hat'),(bar+3+j*.25)*b,(.05+j*.02)*amp,.14)
            if i%4==0:pan(wet,drums('crash'),bar*b,.097*amp,.35)
    x=space(wet,b,.146)+space(mid,b,.194,'club')+dry
    x=fl(x,12800)
    save(name,x,.94)
    wave.cache_clear()
def rain():
    t=sec(22);y=np.zeros((2,len(t)))
    for c in range(2):
        y[c]=(fl(noise(t),390,'lowpass')*.32+fl(noise(t),[1900,9100],'bandpass')*.085+fl(noise(t),[480,1900],'bandpass')*.15)*(.84+.09*sine(1/11,t)+.05*sine(4/22,t))
    for i in range(1470):
        v=sec(.075)
        f=rng.uniform(1400,7900)
        drop=hit((sine(f,v,2.4*np.exp(-300*v))*.34+noise(v)*.85)*np.exp(-rng.uniform(80,280)*v),v,.001)
        pan(y,drop,rng.random()*22,rng.uniform(.018,.115),rng.uniform(-1,1))
    save('rain',y)
    y=np.zeros((2,len(t)))
    for c in range(2):
        y[c]=fl(noise(t),[56,370],'bandpass')*.8+fl(noise(t),[900,3000],'bandpass')*.045+sine(54,t)*.045+sine(108,t)*.021
    for i in range(25):
        v=sec(.95)
        pan(y,hit(sine(rng.uniform(682,875),v,4*np.exp(-35*v))*np.exp(-20*v),v,.005),rng.random()*22,rng.uniform(.02,.09),rng.uniform(-1,1))
    save('air',space(y,.6,.2))
# One-shots live in foley.py from 1.1 onward.
def sunset():
    # A slowed music-box melody and a second, band-limited radio bed.
    t=sec(48.0)
    y=np.zeros((2,len(t)))
    g=np.random.default_rng(37)
    for j in range(16):
        r,c=chords[(j+1)%8]
        for k,n in enumerate([c[0],c[2],c[3],c[1]]):
            pan(y,wave('felt',n,3.85),j*3.+k*.17,.107,(k-1.5)*.14)
        pan(y,wave('bass',r,2.95),j*3.,.091,0)
        for delay,n,d in theme[(j+1)%8]:
            pan(y,wave('bell',n-12,round(d*.73+.76,2)),j*3+delay*.75,.164,g.uniform(-.2,.2))
            pan(y,wave('felt',n,round(d*.75+.69,2)),j*3+delay*.75+.032,.1,-.19)
    y=space(y,.75,.236)
    save('sunset',fl(y,8400),.88)
    t=sec(5.)
    bed=fl(g.normal(size=t.shape),[830,6200],'bandpass')*(.86+.09*sine(2,t))+.05*sine(1900,t)+.04*sine(98,t)
    save('airwaves',np.stack([bed,bed]),.93)
rain()
sunset()
for s in [('line',82,16,'title'),('window',72,12,'home'),('midnight',91,16,'avenue'),('relay',124,24,'chase'),('override',156,32,'boss'),('return',70,12,'dawn')]:
    score(*s)
