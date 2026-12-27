"""Render the original looping score and foley. Optional, Python 3 + NumPy."""
from pathlib import Path
import numpy as np
R=16000
rng=np.random.default_rng(1337)
TAU=np.pi*2
DEST=Path(__file__).resolve().parents[1]/'audio'
DEST.mkdir(exist_ok=True)
def time(seconds):return np.arange(round(seconds*R))/R
def note(n):return 440*2**((n-69)/12)
def echo(x):
    return x+sum(np.roll(x,int(t*R))*a for t,a in [(.136,.19),(.287,.16),(.428,.15),(.573,.075),(.876,.073),(1.33,.035)])
def render(name,x,peak=.73):
    x=x/(max(abs(x.max()),abs(x.min()))+.000001)
    (DEST/(name+'.pcm')).write_bytes((np.tanh(x*1.23)*peak*32766).astype('<i2').tobytes())
def noise(t,smooth=1):
    x=rng.standard_normal(len(t))
    if smooth>1: x=np.convolve(x,np.ones(smooth)/np.sqrt(smooth),mode='same')
    return x
def add(buf,at,x):
    k=int(at*R)%len(buf)
    n=min(len(x),len(buf)-k)
    buf[k:k+n]+=x[:n]
    if len(x)>n: buf[:len(x)-n]+=x[n:]
def resonant(t,f):
    p=TAU*t*f
    return np.sin(p)+.23*np.sin(p*2.01)+.08*np.sin(p*3.006)
def harp(n,length=3.5,speed=1.9):
    t=time(length); f=note(n)
    return (1-np.exp(-t*139))*np.exp(-speed*t)*(resonant(t,f)+.16*np.sin(t*TAU*f*3.97)*np.exp(-t*7))
def choir(n,length,rate,rich):
    t=time(length); a=TAU*note(n)*t+.097*np.sin(t*TAU*rate)
    s=np.sin(a)+.68*np.sin(a*1.0043)+.31*np.sin(a*2.006)+rich*.19*np.sin(a*3.01)
    return s*(np.sin(t*np.pi/length)**1.5)*(.84+.16*np.sin(t*TAU*.41))
def drum(f):
    t=time(.79)
    return (np.sin(TAU*(f*t+1.3*(1-np.exp(-t*31))))+.27*noise(t,9)*np.exp(-t*24))*np.exp(-t*8)*(1-np.exp(-t*330))
modes=[[0,2,3,7,9,10,12,14],[0,1,3,5,7,8,10,12],[0,2,4,7,9,11,12,16],[0,3,5,7,9,10,12,15],[0,2,3,5,7,8,10,14],[0,1,4,5,7,8,10,12],[0,2,3,6,7,10,12,15]]
themes=[[4,3,1,2,0,3,5,3],[2,1,0,2,3,6,5,1],[6,5,3,4,0,1,4,3],[3,2,1,5,4,3,1,0],[5,6,7,4,3,2,1,3],[0,2,1,0,4,3,5,1],[6,2,4,3,1,6,3,0]]
for k in range(7):
    root=[38,36,41,40,38,35,33][k]
    scale=modes[k]
    phrase=themes[k]
    beat=[.78,.79,.708,.646,.87,.667,.86][k]
    song=np.zeros(int(beat*32*R))
    for bar in range(8):
        when=bar*4*beat
        chord=[0,0,-5,-2,0,3,-5,0][(bar+k)%8]
        for j,v in enumerate([0,7,12,15 if k not in [2,5] else 16]):
            add(song,when-beat,choir(root+v+chord,beat*6,3.91+.1*j,.6)*[.19,.078,.107,.04][j])
        for j in range(4):
            if j==2 and bar%2:continue
            deg=phrase[(bar*2+j//2)%8] if j%2==0 else [3,0,1,3][bar%4]
            n=root+scale[deg]+(24 if bar in [3,6] and j!=3 else 12)
            add(song,when+(j+[0,.55,.5,.4][j])*beat,harp(n,4,1.45)*(.18 if j%2==0 else .063))
    render('realm'+str(k),echo(song),.55)
    beat=[.508,.431,.478,.54,.448,.455,.418][k]
    fight=np.zeros(round(beat*48*R))
    for j in range(48):
        a=beat*j
        q=[0,-2,-5,0,3,0][(j//8+k)%6]
        if j%4==0:
            for d in [0,7,12]:add(fight,a-.13,choir(root+q+d,beat*5,5.37,1.4)*.126)
        if j%8 in [[0,3,6],[0,2,4,5,7],[0,1,4,6]][k%3]:add(fight,a,drum(61+7*k)*.56)
        if j%2==0:add(fight,a+.5*beat,drum(129)*.113)
        n=root+scale[phrase[(j//2+k)%8]]
        add(fight,a,harp(n+12,2.1,3.7)*.24)
        if j%4!=2:add(fight,a+.5*beat,harp(root+q+7,1.37,5.)*.154)
        if j%3==0:add(fight,a,choir(n+24,1.85,5.1,.92)*.074)
    render('guardian'+str(k),echo(fight),.66)
for mode in ['danger','battle']:
    x=np.zeros(16*R)
    for j in range(32):
        if mode=='battle':
            if j%4 in (0,3):add(x,j*.5,drum(78)*.77)
            if j%4 in (1,2):add(x,j*.5+.25,drum(151)*.3)
            t=time(.155)
            add(x,j*.5+.24,noise(t)*np.exp(-t*29)*.13)
        else:
            if j%4==0:add(x,j*.5,drum(62)*.44)
            if j%4==1:add(x,j*.5-.2,drum(56)*.27)
            if j%2==0:
                t=time(2.)
                add(x,j*.5,noise(t,142)*.05*np.sin(np.pi*t/2))
    render(mode,echo(x),.48)
for key,s,f,lo,decay,n,amp in [
    ('step',.43,91,42,19,16,.52),('hit',.48,182,47,14,7,.85),('hurt',.61,150,37,8,21,.63),
    ('bow',.58,612,145,14,4,.37),('axe',.76,162,48,7,8,.85),('sword',.52,722,181,10,6,.77),
    ('knives',.38,999,347,14,5,.86),('hook',.55,904,602,11,7,.42),('clash',.78,1192,1129,8,5,.37),
    ('dash',.55,71,63,9,9,1.),('jump',.46,121,271,9,18,.93),('growl',1.13,87,47,4,33,.43),
    ('wind',.76,94,226,4,16,.69),('roar',1.87,117,29,2.7,37,.52),('pick',.62,718,720,10,7,.08),
    ('drink',.81,345,993,5,14,.13),('spell',.78,950,168,6,7,.18),('special',1.34,393,37,3.7,12,.45),
    ('drip',.85,1082,1855,14,3,.05),('stone',2.1,49,27,2.,36,.81),('chirp',.76,1081,481,6.,5,.15),
    ('fizz',.41,120,75,16,2,.94)]:
    t=time(s);p=TAU*(f*t+.5*(lo-f)*t*t/s)
    x=((np.sin(p)+.3*np.sin(2.18*p)+.27*np.sin(p*1.033))*(1-amp)+amp*noise(t,n))*(1-np.exp(-t*158))*np.exp(-t*decay)
    if key in ['growl','roar','wind','chirp']:x*=np.sin(t*(99 if key!='chirp' else 42))
    for delay in [.117,.238]:
        i=int(R*delay)
        x[i:]+=.17*x[:-i]
    x[-200:]*=np.linspace(1.,0.,200)
    render(key,x,.68)
for name,seq in [('seal',[62,69,74,78]),('victory',[50,57,65,69,72,74,81])]:
    x=np.zeros(4*R)
    for j,n in enumerate(seq):add(x,.17*j,harp(n,2.43,1.91))
    render(name,x,.56)
t=time(6.)
for key in ['water','fire','cave','spores']:
    x=noise(t,90 if key=='cave' else 16)*.14+noise(t,309)*.22
    if key=='water':x+=noise(t,4)*.14
    if key=='spores':x+=.14*np.sin(TAU*(63*t+np.sin(TAU*t/3)))
    if key=='fire':
        for j in range(73):
            d=time(.11)
            add(x,rng.uniform(0.,6.),noise(d,3)*np.exp(-d*80)*.74)
    render(key,x,.41)
print(len(list(DEST.glob('*.pcm'))),'original tracks and sound effects')
