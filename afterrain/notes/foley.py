"""ShiroSync / Last Call 1.1. Run with Python, numpy, scipy and soundfile.
All one-shots are original deterministic synthesis. No sample packs needed.
Lengths and times are seconds. Transients are dry, small reflections are stereo.
"""
import zlib, math
from pathlib import Path
import numpy as np
import soundfile as sf
from scipy import signal as ss
OUT=Path(__file__).resolve().parents[1]/"audio"
OUT.mkdir(exist_ok=True)
R=48000
tau=2*np.pi
report={}
def time(d): return np.arange(max(4,round(R*d)))/R
def band(x,lo,hi,order=2):
    return ss.sosfilt(ss.butter(order,[max(14,lo),min(20700,hi)],btype="bandpass",fs=R,output="sos"),x,axis=-1)
def unit(x): return x/(np.mean(x*x)**.5+1e-7)
def ramp(t,a,b):
    k=np.clip((t-a)/(b-a),0.,1.)
    return k*k*(3-2*k)
def reset(name,d):
    global rng,u,pick,w,label
    label=name
    rng=np.random.default_rng(zlib.crc32(("Quay 7 "+name).encode()))
    u=rng.uniform
    pick=rng.choice
    w=np.zeros((2,len(time(d))))
def put(at,x,amp,pan=0):
    n=max(0,round(at*R))
    k=min(len(x),w.shape[1]-n)
    if k<1:return
    p=np.clip(pan,-.97,.97)
    a=amp*x[:k]
    w[0,n:n+k]+=a*np.sqrt(1-p)
    w[1,n:n+k]+=a*np.sqrt(1+p)
def env(t,a,dec):
    return ramp(t,0,max(a,1/R))*np.exp(-t/dec)*ramp(t,t[-1],t[-1]*.85)
def hiss(at,lo,hi,d,v,a=.00045,pan=0,rough=0):
    t=time(d*5.7+a)
    f=unit(band(rng.normal(size=len(t)),lo,hi))
    if rough: f*=1+rough*unit(band(rng.normal(size=len(t)),20,103))
    put(at, f*env(t,a,d),v,pan)
def tone(at,f,d,v,a=.0007,pan=0,drop=0,tau_f=.019,drift=0):
    t=time(d*5+a)
    phase=tau*(f*t+drop*tau_f*(1-np.exp(-t/tau_f))+.5*drift*t*t)
    put(at,np.sin(phase)*env(t,a,d),v,pan)
def mode(at,f,d,v,ratios=(1,1.74,2.578,3.9,5.73,8.03),pan=0,alloy=1.):
    for i,q in enumerate(ratios):
        freq=f*q*u(.992,1.008)
        if freq>16000: break
        tone(at+u(0,.0014),freq,d*u(.65,1.22)/(1+i*.20),v/(1+i*.49),u(.00025,.0011),pan+u(-.15,.15),f*.068*alloy,.009,-f*.015)
        if i<3 and alloy>.7:
            tone(at+.002,freq*u(1.003,1.011),d*.72,v*.23/(1+i*.52),.0018,pan-u(-.4,.4))
def air(at,d,end,lo,hi,v,pan=.0,to=0.,grains=.18):
    # Opening of the resonant filter follows the actual passing edge.
    t=time(d); k=t/d
    sh=ramp(k,0,end)**1.5*ramp(k,1,end)**2
    n=rng.normal(size=len(t))
    body=unit(band(n,lo,hi))
    edge=unit(band(n,hi*.88,hi*3.48,3))
    lift=unit(band(n,lo*.7,lo*1.67))
    y=(body*.93+edge*(.055+.45*sh)+lift*.72)*(1+unit(band(n,29,157))*grains)
    for c in (0,1):
        p=np.clip(pan+(to-pan)*ramp(k,.07,.92),-.94,.94)
        st=int(round(at*R))
        q=min(w.shape[1]-st,len(t))
        if q>0:w[c,st:st+q]+=(v*y*sh*np.sqrt(1+p*(2*c-1)))[:q]
def zipline(at,d,low,high,vol,pan=0,rap=19,shine=.22):
    t=time(d);k=t/d
    f=low+(high-low)*ramp(k,0,1)
    rpm=tau*np.cumsum(f)/R
    turbine=(np.sin(rpm)+.47*np.sin(1.995*rpm)+.22*np.sin(4.01*rpm))
    shake=unit(band(rng.normal(size=len(k)),160,2900))*.32
    flutter=(1-.12*np.cos(rap*t*tau)-shine*np.cos(rpm*.071))
    put(at,(turbine+shake)*flutter*ramp(k,0,.12)*ramp(k,1,.71),vol,pan)
def tick(at,base,strength,pan=0):
    hiss(at,2100,13100,.0053,strength*.32,.00012,pan)
    hiss(at+.0016,470,2300,.011,strength*.39,.0004,pan)
    mode(at,base,.011,strength*.42,(1,1.6,2.66,5.8),pan)
def thud(at,bass,force,size=1.,pan=0):
    # 3 bands with unrelated envelopes keep translation to small speakers.
    tone(at,bass,.047*size,force,.00089,pan,bass*2.75,.011*size)
    tone(at+.003,bass*1.804,.023*size,force*.37,.0012,pan,113.,.009)
    hiss(at+.002,bass*1.39,bass*4,.023*size,force*.47,.0012,pan,.15)
    hiss(at+.0035,355,1760,.015*size,force*.29,.0007,pan,.21)
def clatter(at,n,len_,v,range_=(620,2500)):
    for i in range(n):
        q=u(0,1)**1.3
        f=u(*range_)
        p=u(-.82,.82)
        a=at+q*len_
        b=(1.05-q)*v*u(.31,1.0)
        mode(a,f,u(.012,.065),b,(1.,1.49,2.56),p)
        hiss(a,f*.67,f*4,.005,b*.6,.00022,p)
def save(peak=-1.6,room=.14,fat=1.,lo=32):
    x=band(w,lo,17200)
    # Parallel body saturation plus unsaturated tip. Three wall bounces
    # before a short, dispersive tail. No pre-ring on any impact.
    mx=max(np.max(abs(x)),.00001)
    drive=x*fat/(mx*.57)
    y=.73*np.tanh(drive)+.27*drive
    if room:
        for c in range(2):
            t=time(.52)
            ir=band(rng.normal(size=len(t)),170,5800)*env(t,.023,.077)
            ir/=np.sqrt(np.sum(ir*ir))
            for delay,v in [(.016,.78),(.033,.43),(.054,.31),(.089,.23)]:
                ir[int((delay+u(-.004,.005))*R)]+=v
            y[c]+=room*ss.fftconvolve(y[1-c],ir,mode='full')[:len(y[c])]
    y=band(y,lo,18900)
    t=time(.028)
    y[:,-len(t):]*=ramp(t,t[-1],0)
    y/=np.max(abs(y))+.0000001
    y*=10**(peak/20)
    report[label]=(round(y.shape[1]/R,3), round(20*np.log10(np.mean(y*y)**.5),2))
    sf.write(OUT/(label+'.wav'),y.T,R,subtype='PCM_16')
def variants(root,n):
    for i in range(n):yield root+('_'+str(i+1) if i else '')
def water(at,v):
    air(at,.143,.19,820,3150,.19*v,grains=.47)
    hiss(at+.018,2100,8800,.032,.107*v,.004,rough=.36)
    for _ in range(22):
        a=at+u(.002,.143)
        f=u(550,4800)
        p=u(-.59,.59)
        tone(a,f,u(.003,.010),v*u(.014,.066),.00048,p,-f*.57,.004,f*11)
        hiss(a,1800,8000,.004,v*u(.007,.036),.00031,p)
def shoe(floor,running,idx,landing=False):
    name=('touch_' if landing else ('run_' if running else 'walk_'))+floor+'_'+str(idx)
    reset(name,.59 if landing else .39)
    base=u(.95,1.04)*(1.03 if idx%2 else .96)
    a=.003
    b=a+(u(.026,.045) if running else u(.052,.073))
    if landing:b=a+u(.019,.031)
    p=.065 if idx%2 else -.065
    weight=1.56 if landing else 1.07 if running else .83
    # Heel, flexing midsole and toe. A short scuff trails the load.
    thud(a,(80 if landing else 100 if running else 126)*base,.63*weight,1.43 if landing else .76,p)
    hiss(a,780,3420,.010,.21,.00062,p,.18)
    hiss(a+.004,200,960,.018,.22,.0008,p)
    thud(b,154*base,.32*weight,.59,p)
    hiss(b,650,3620,.012,.105,.0006,p,.21)
    air(b+.012,u(.07,.123),.31,1220,4300,.038 if landing else .026,p,p,.34)
    if floor=='deck':
        mode(a,353*base,.047,.25,(1,1.57,2.41,3.86),p,.32)
        mode(b,292*base,.039,.16,(1,1.44,3.22),p,.2)
        hiss(a+.01,84,266,.056,.25,.0025)
        if idx in [2,5]:zipline(b+.02,.10,745,510,.022,p)
    if floor=='stone':
        tick(a,1030*base,.41,p)
        mode(a,572*base,.022,.105,(1,1.43,3.77),p)
        hiss(b,600,1700,.017,.115,.002,p)
    if floor=='grate':
        mode(a,423*base,.075,.22,(1,1.744,2.15,3.51,6.37),p)
        mode(b,702*base,.04,.093,(1,1.989,3.13),p)
        tick(b+.021,1210*base,.126,p)
        clatter(b,4,.065,.047)
    if floor=='puddle':
        hiss(a,280,1240,.016,.18,.001,p,.26)
        water(.005,1.67 if landing else 1.14 if running else .84)
        if landing:water(.04,.91)
    if landing:
        clatter(.047,5,.163,.091)
        hiss(.016,220,700,.046,.23,rough=.32)
    save(-2.2,{'deck':.076,'stone':.14,'puddle':.07,'grate':.14}[floor],1.23 if landing else .97,44)
for floor in ['deck','stone','puddle','grate']:
    for idx in range(1,7):
        for run in [False,True]:shoe(floor,run,idx)
        if idx<=3:shoe(floor,True,idx,True)
# Edge lead-ins have no bass impact and reach full speed at frames 4/5/7.
for seq,base in enumerate(['blade','blade2','blade3','cleave','dash','jump','vault','plume']):
    for name in variants(base,3):
        reset(name,.52 if seq<3 else .71)
        at=[.069,.08,.113,.080,.064,.045,.12,.098][seq]
        n=u(.91,1.12); side=[-1,1,-1,1,1,-1,-1,1][seq]
        bottom=[184,142,89,104,95,162,91,97][seq]
        total=at*2.18+.08
        air(0,total,at/total,bottom*n,1100*n,.44,-.41*side,.36*side,.17)
        air(.006+at*.32,total*.67,.29,610*n,4190*n,.18,-.72*side,.48*side,.14)
        air(.001,.14+at,.34,76,450,.19,.04,-.12)
        if seq<4:
            zipline(.007,total*.69,(471 if seq==2 else 941)*n,96,.083,.13*side,24)
            hiss(at+.005,2600,8240,.032,.083,.002,side*.25,.19)
            mode(at+.011,u(1250,1840),.062,.082,(1,1.458,2.23),side*.25)
        elif seq in [4,5,6]:
            thud(.002,96,.38,.65)
            clatter(.013,4,.11,.079,(1190,2400))
            if seq==4:zipline(.018,.207,520,65,.141,-.3)
        else:
            for i in range(5):
                air(i*.046,.181,.41,90,640,.24*(-.13*i+1),(-1)**i*.38,.0,.41)
        save(-1.6,.102,1.07)
def impact(base,n=3):
    heavy=base in ['strike_heavy','break','crash','molting','fallout','slam']
    deep=base in ['crash','fallout','slam','molting']
    for name in variants(base,n):
        reset(name,1.41 if deep else .87 if heavy else .52)
        s=u(.91,1.07)
        f=s*(53 if deep else 65 if heavy else 89)
        k=2.09 if deep else 1.51 if heavy else 1.09
        # A metal tooth, compression, frame flex, and delayed scattered pieces.
        tick(.0002,1690*s,.91)
        hiss(.001,1980,12300,.006,.43,.00013,rough=.2)
        hiss(.002,530,3330,.014*k,.48,.00023,rough=.28)
        thud(.0024,f,.97,k)
        tone(.008,f*.91,.061*k,.54,.0023,-.04,42,.018)
        mode(.002,271*s,.024*k,.37,(1,1.59,2.29,3.66,5.26),.02)
        if base in ['hit','strike','strike_heavy','crunch','riposte']:
            for j in range(5 if heavy else 3):
                a=u(.003,.017*k)
                hiss(a,u(165,480),u(810,2700),u(.005,.019),u(.16,.31),.00021,u(-.24,.24),.37)
            hiss(.024,70,160,.044*k,.34,.002)
            if base!='hit':
                mode(.008,u(790,1070),.08*k,.23,(1,1.48,2.45,4.03),.12)
                air(.007,.138,.18,2080,5600,.112,-.28,.44,.35)
                clatter(.028,7 if heavy else 4,.15*k,.17)
            else:
                mode(.007,142*s,.036,.43,(1,2.15,3.62),-.14)
                hiss(.029,150,430,.072,.16,.006,rough=.35)
        elif base in ['armor','clang','lockon']:
            mode(.002,624*s,.119,.59,(1.,1.383,2.071,2.976,4.386,5.79))
            mode(.008,1402*s,.084,.29,(1,1.33,2.489),.26)
            tick(.04,1991,.27,-.17)
        elif base=='spark':
            tick(.011,2200,.89,.14)
            hiss(.005,1200,4900,.023,.29,rough=.61)
            clatter(.005,4,.079,.28)
        if base in ['riposte','lockon']:
            mode(.003,1365*s,.155,.51,(1.,1.49,2.12,2.611,3.18),-.03)
            mode(.026,1698*s,.14,.26,(1.,2.01,3.15),.23)
        if base in ['break','crash','molting','fallout','slam']:
            thud(.035,f*.81,1.05,1.24*k)
            hiss(.022,110,390,.081*k,.37,.008,rough=.23)
            clatter(.012,22 if heavy else 9,.26*k,.34,(410,3980))
            for a in [.017,.034,.068,.17,.29]:
                tick(a,u(430,1940),u(.31,.55)*(.77-a),u(-.59,.59))
            if deep:
                air(.019,.48,.15,180,1700,.28,-.44,.33,.47)
                for j in range(6):thud(.075+j*.081,u(43,113),.42*(1-j*.111),1.41,u(-.65,.65))
                if base in ['molting','fallout']:
                    zipline(.018,.72,143 if base=='molting' else 485,1090 if base=='molting' else 43,.27,0,32)
                    clatter(.1,36,.945,.33,(580,2650))
        save(-1.,.147 if heavy else .102,1.81 if heavy else 1.63,34 if not heavy else 27)
for kind,num in [('strike',5),('strike_heavy',4),('armor',3),('spark',3),('hit',4),('break',3),('riposte',2),('slam',2),('molting',1),('fallout',1),('crash',2)]:impact(kind,num)
for name in variants('pistol',4):
    reset(name,.561)
    thud(.001,113,.7,.86);tick(.0007,1212,1.)
    hiss(.001,720,7780,.019,.51,.0003,rough=.4)
    zipline(0,.109,u(1550,2020),100,.38,0,69)
    tone(.002,162,.022,.66,.00078,.07,2630,.005)
    mode(.03,u(640,870),.042,.14,(1,1.73,3.44))
    hiss(.057,200,1400,.067,.114,.001,.25)
    save(-1.3,.19,1.49)
for name in ['jam','cannon','luna','burst','perfect','shift','flux','surge','cascade','beam','invert']:
    length={'jam':.98,'cannon':1.21,'luna':1.37,'perfect':.93,'burst':1.84,'cascade':1.27}.get(name,.84)
    reset(name,length)
    peak=.076 if name!='burst' else .118
    air(.0,.284,.21,151,1760,.454,-.40,.39)
    if name in ['burst','cannon','surge','beam','cascade']:
        thud(.001,61,.91,2)
        thud(peak,49,1.04,2.07)
        hiss(peak,90,1710,.085,.321,.00077,rough=.42)
        clatter(peak,22,.387,.26)
        zipline(.004,.34,1250,71,.26,.12,43)
        if name=='burst':
            for i in range(5):
                thud(.23+i*.096,83-i*7,.68-i*.048,1.8,(-1)**i*.56)
            hiss(.34,59,141,.19,.32,.005)
            for i,fr in enumerate([220,330,494,659,988,1318]):
                tone(.13+.052*i,fr,.26,.14,.032,(-1)**i*.53,60,.003)
    if name in ['luna','perfect','flux','shift','invert']:
        notes={'luna':[1175,1760,2349,3520,4698,5274,5873],'perfect':[1318,1976,2637],'flux':[783,587,494,392],'shift':[1567,1046,783],'invert':[311,233,138]}[name]
        for i,fr in enumerate(notes):
            mode(.008+i*.033,fr,.122,.32/(1+i*.38),(1,1.503,2.55),(-1)**i*.4)
        thud(.002,72,.74,1.63)
        zipline(.004,.28,198,881 if name!='invert' else 48,.18,-.11,46)
        air(.099,.374,.17,460,4500,.115,-.65,.7)
    else:
        for j in range(4 if name=='jam' else 2):
            a=.006+j*.107
            zipline(a,.147,630/(j+1),137,.23,(-1)**j*.48)
            hiss(a,500,6900,.042,.109,rough=.49)
        tone(.0,69,.104,.57,.001,-.036,730,.009)
    save(-1.3,.21,1.53)
# Physical cues for each silhouette. These are movements inside the scene,
# not a global countdown. A rising foreleg draws a short ratchet.
for kind in ['servo','rake','coil','wings','snap','growl','climb','drag','ratchet','screech','shunt','chirrup','quake']:
    for name in variants(kind,3 if kind in ['servo','climb','snap','rake','drag'] else 2):
        reset(name,.86 if kind not in ['wings','screech','quake'] else 1.35)
        s=u(.87,1.13)
        if kind in ['wings','screech','quake']:
            for i in range(15):
                at=.001+i*(.058 if kind=='wings' else .043)
                air(at,.14,.28,63 if kind=='quake' else 120,870 if kind=='quake' else 1580,(1-i*.044)*.32,(-1)**i*.42,0.,.31)
                if kind=='quake' and i%3==0: thud(at,66,.45,1.91)
            if kind=='screech':
                for f in [493,606,932]:zipline(0,.621,f,196,.14,0,43,.48)
            elif kind=='wings':
                zipline(.006,.871,188,39,.21,.12,19,.63)
        elif kind in ['snap','climb','ratchet','shunt']:
            for at,st in [(.001,.94),(.035,.42),(.09,.22)]:
                tick(at,s*u(430,1290),st)
                mode(at,384*s,.038,st*.34,(1,1.41,2.22,3.15),.08)
            thud(.002,120*s,.66,.62)
            if kind!='climb':
                zipline(.003,.17,462*s,78,.25,-.24)
                hiss(.024,620,2350,.033,.22,rough=.35)
            if kind=='ratchet':
                for i in range(6): tick(.14+.020*i,640+i*54,.29)
        elif kind in ['growl','chirrup']:
            for j in range(3):
                zipline(.002+.057*j,.21,1360*s if kind=='chirrup' else 169*s,361 if kind=='chirrup' else 44,.23,u(-.34,.34),46,.52)
            hiss(.0,150,740,.098,.16,.009,rough=.83)
        else:
            f={'servo':258,'rake':532,'coil':117,'drag':92}[kind]*s
            end={'servo':491,'rake':192,'coil':780,'drag':54}[kind]*s
            tick(.001,882*s,.54)
            zipline(.014,.327,f,end,.23,.08,43,.32)
            air(.0,.352,.39,160,1840,.178,-.12,.31,.48)
            if kind in ['drag','rake']:
                clatter(.002,14,.237,.16,(750,3500))
                hiss(.032,890,5910,.073,.16,.002,rough=.43)
            tick(.271,193*s,.34)
        save(-1.9,.14,1.26)
# Door motion is split from the actual latch/closing contact.
for name in ['door','lift','glass','shutter','pod','lock','catch','lockbig','turnstile','bar','can','wash','hatch','relay_on','supply','train','kettle','cat','vent','drip','bubble','steam','tram','hiss','keycap','generator','roll','weld']:
    duration={'train':4.1,'tram':2.7,'wash':1.43,'generator':1.83,'vent':1.4,'lift':1.25,'hatch':1.04,'kettle':1.57,'steam':1.23}.get(name,.84)
    reset(name,duration)
    if name in ['door','lift','glass','shutter','pod','hatch']:
        d={'door':.47,'lift':.74,'glass':.48,'shutter':.61,'pod':.54,'hatch':.71}[name]
        f={'door':243,'lift':108,'glass':462,'shutter':157,'pod':319,'hatch':132}[name]
        tick(.002,681,.59); thud(.005,137,.41,.77)
        air(.02,d,.4,120,940,.18,-.25,.23,.30)
        zipline(.036,d-.028,f,f*.46,.166,0,26)
        zipline(.017,d*.92,f*.44,f*.85,.119,.20,18)
        if name in ['lift','hatch','shutter']:
            for j in range(10):tick(.027+j*d*.086,381+j*22,.19+u(.04,.17),(-1)**j*.16)
            hiss(.024,67,210,.174,.121,rough=.31)
        if name in ['glass','pod']:
            mode(.018,1802,.121,.166,(1,1.46,2.14))
            if name=='pod':zipline(.008,.46,110,748,.13,-.12)
    elif name in ['lock','catch','lockbig','turnstile','bar','can','relay_on','supply','keycap']:
        tick(.001,1493 if name=='keycap' else 721,.80)
        tone(.001,288,.025,.36,.001,0,210)
        if name!='keycap':
            thud(.002,83 if name=='lockbig' else 122,.74,1.3 if name=='lockbig' else .76)
            tick(.037,502,.42)
            mode(.022,461,.053,.147,(1,1.78,3.14))
        if name in ['turnstile','bar','supply','relay_on']:
            zipline(.011,.26,260,821,.131)
            for j in range(5): tick(.11+j*.023,841,.28)
        if name=='can':
            for a,f,v in [(.114,1734,.5),(.229,1180,.33),(.35,1180,.23),(.43,1180,.085)]:
                mode(a,f,.042,v);tick(a,f*.73,v)
                thud(a,164,v*.67,.4)
        if name=='supply':mode(.18,1046,.103,.24);mode(.28,1318,.09,.23)
    elif name in ['train','tram']:
        d=duration
        t=time(d); k=t/d
        for i in range(2):
            v=(unit(band(rng.normal(size=len(t)),57,355))*.28+unit(band(rng.normal(size=len(t)),950,4410))*.048)
            v*=np.exp(-np.abs(k-.48)*4.8)*ramp(k,0,.19)*ramp(k,1,.78)
            put(0,v,.65,-.76+i*1.52)
        zipline(.114,d*.92,131,64,.073,-.24,13)
        for j in range(int(d/.159)-1):
            a=.079+j*.159
            v=np.exp(-abs(a/d-.47)*5.16)*.39
            for delay in [0,.029]:
                tick(a+delay,425,v,(a/d-.5)*1.36)
                thud(a+delay,123,v*.57,.74)
        if name=='train':
            tone(.69,396,.33,.141,.078,-.47,58,.46,-47)
            tone(.676,525,.41,.083,.126,-.26,69,.47,-58)
    elif name in ['cat','kettle']:
        for i in range(4):
            t=time(.58 if name=='cat' else .91);k=t/t[-1]
            f=(434+220*np.sin(k*np.pi)**.7-121*k+8*np.sin(k*45)) if name=='cat' else (1241+59*np.sin(k*np.pi))
            put(.003,np.sin(tau*np.cumsum(f)*(1+i)/R)*ramp(k,0,.18)*ramp(k,1,.52),.14/(1+.38*i))
        hiss(.002,740,4700,.21,.036,.022)
    elif name in ['drip','bubble']:
        water(.001,.52)
        for i in range(5 if name=='bubble' else 1):
            tone(.022+i*.068,u(535,1050),.024,.23,.001,u(-.31,.31),-231,.007)
    elif name in ['steam','hiss','vent','wash','generator','roll','weld']:
        air(.002,duration*.92,.24,211 if name!='steam' else 1360,3420,.143,-.13,.28,.25)
        if name in ['vent','wash','generator','roll']:
            zipline(.001,duration,87,52,.17,-.13,9)
            if name=='wash':
                for i in range(4):water(.054+i*.24,.49)
            if name=='roll':
                for i in range(7):tick(.005+i*.08,472,.19)
        if name=='weld':
            hiss(.003,2980,13050,.093,.19,rough=.75)
            clatter(.002,14,.229,.12)
    save(-2.1,.12,1.11)
# Revoiced UI contacts and hand-set, with the original puzzle's four pitches.
for label_,notes,d in [('tick',[76],.15),('confirm',[71,78],.47),('back',[76,69],.36),
                      ('call',[66,76,73,66],1.52),('found',[61,68,73,76,80],1.18),
                      ('seal',[54,61,64,68,73,78],1.54),('chime',[78,83],.9),('scan',[59,66,71],.92),
                      ('tune_a',[66],.74),('tune_b',[71],.74),('tune_c',[73],.74),('tune_d',[76],.74)]:
    reset(label_,d)
    tick(.001,1130,.24 if d>.7 else .43)
    for i,n in enumerate(notes):
        f=440*2**((n-69)/12)
        a=.003+i*(.207 if label_=='call' else .060 if d<.7 else .113)
        for j,k in enumerate([1,2.004,3.013,4.64]):
            tone(a,f*k,(.124 if d>.6 else .046)/(1+j*.46),[.31,.093,.038,.026][j],.003,.14*(-1)**i,f*.055,.004)
        if label_=='call':
            mode(a,f*2,.076,.164,(1,1.498,2.712))
        if label_=='scan':air(.003,.76,.33,740,2910,.042,-.6,.62)
    save(-2.4,.124 if d>.4 else .04,.88)
for x in ['walk_deck_1','walk_puddle_4','run_grate_2','blade','strike','strike_heavy','armor','hit','pistol','molting','perfect','train']:
    print(x,report[x])
print(len(report),'one-shots. 48 kHz PCM stereo. Values show duration and full-file RMS in dBFS.')