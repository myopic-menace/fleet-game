"""Makes every sound and both pieces of music from scratch, into game/audio.   python3 art/src/build_audio.py"""
import numpy as np,os,subprocess,wave
SR=44100; OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../game/audio/'); rng=np.random.default_rng(4)
T=lambda s:np.arange(int(s*SR))/SR
def lp(x,f):
    X=np.fft.rfft(x); q=np.fft.rfftfreq(len(x),1/SR); return np.fft.irfft(X/(1+(q/f)**4)**.5,len(x))
def hp(x,f): return x-lp(x,f)
def noise(s): return rng.standard_normal(int(s*SR))
def env(n,a,d): t=np.arange(n)/SR; return np.minimum(t/a,1)*np.exp(-t/d)
def sweep(f): return np.sin(2*np.pi*np.cumsum(f)/SR)
def save(name,x,peak=.85,ogg=False):
    x=np.asarray(x); x=x/np.abs(x).max()*peak
    if not ogg and x.ndim==1: k=min(400,len(x)//8); x[-k:]*=np.linspace(1,0,k)
    d=(x*32767).astype('<i2'); f=OUT+name+'.wav'; w=wave.open(f,'wb'); w.setnchannels(1 if x.ndim==1 else 2); w.setsampwidth(2); w.setframerate(SR); w.writeframes(d.tobytes()); w.close()
    if ogg: subprocess.run(['ffmpeg','-y','-loglevel','error','-i',f,'-c:a','libvorbis','-q:a','5',OUT+name+'.ogg'],check=True); os.remove(f)
def loop(x,s): # crossfade the tail into the start
    n=int(s*SR); k=len(x)-n; r=np.linspace(0,1,k); y=x[:n].copy(); y[:k]=y[:k]*r**.5+x[n:]*(1-r)**.5; return y
os.makedirs(OUT,exist_ok=True)
t=T(.28); n=len(t); save('laser',(sweep(1900*np.exp(-t*13)+240)+.45*sweep(3100*np.exp(-t*17)+300)+.25*hp(noise(.28),3000)*np.exp(-t*60))*env(n,.002,.07)+.5*sweep(150*np.exp(-t*9)+50)*env(n,.002,.05))
t=T(.4); n=len(t); save('laser_far',lp((sweep(1200*np.exp(-t*9)+170)+.3*noise(.4)*np.exp(-t*40))*env(n,.004,.1),2600))
def blast(s,low,d): t=T(s); n=len(t); return lp(noise(s),900)*env(n,.004,d)*3+lp(noise(s),160)*env(n,.02,d*1.8)*9+1.4*sweep(low*np.exp(-t*2.2)+26)*env(n,.004,d*1.3)+.5*hp(noise(s),2500)*env(n,.001,.06)
save('explode',np.tanh(blast(1.9,120,.3)*1.3)); save('boom',np.tanh(blast(4.2,85,.8)*1.5))
def honk(s,f0): # a goose: a buzzing reed through a long throat
    t=T(s); f=f0*(1+.16*np.sin(np.pi*np.minimum(t/s*1.25,1))-.1*(t/s)**2); ph=np.cumsum(f)/SR; x=sum(np.sin(2*np.pi*h*ph)/h**.6 for h in range(1,26)); X=np.fft.rfft(x); q=np.fft.rfftfreq(len(x),1/SR)
    return np.tanh(np.fft.irfft(X*sum(a*np.exp(-((q-c)/w)**2) for c,w,a in((620,190,1),(1250,240,.9),(2500,420,.4))),len(x))*.5)*np.minimum(t/.018,1)*np.minimum((s-t)/.06,1)
h=np.concatenate([honk(.24,330),np.zeros(int(.07*SR)),honk(.42,300),np.zeros(int(.5*SR))]); save('honk',h+sum(np.concatenate([np.zeros(int(d*SR)),h[:len(h)-int(d*SR)]])*a for d,a in((.11,.3),(.19,.2),(.31,.12))))
def meow(s,f0): # a throat that opens and closes: ee, ah, oo
    t=T(s); u=t/s; f=f0*(np.interp(u,[0,.18,.5,1],[.82,1.22,1.12,.7])+.012*np.sin(2*np.pi*6.5*t)*u); ph=np.cumsum(f)/SR; x=np.zeros(len(t))
    F1,F2,F3=(np.interp(u,[0,.2,.5,1],v) for v in([380,780,980,480],[2300,2050,1500,950],[3300,3200,2900,2600]))
    for h in range(1,16):
        g=f*h; a=sum(w*np.exp(-((g-c)/b)**2) for c,b,w in((F1,230,1),(F2,330,.55),(F3,500,.2)))+.03; x+=np.sin(2*np.pi*h*ph)*a/h**.35*(g<12000)
    return (x+.05*hp(lp(noise(s),4500),1500))*np.interp(u,[0,.1,.45,.75,1],[0,.75,1,.6,0])
m=np.concatenate([meow(.62,520),np.zeros(int(.35*SR))]); save('meow',m+sum(np.concatenate([np.zeros(int(d*SR)),m[:len(m)-int(d*SR)]])*a for d,a in((.09,.22),(.16,.15),(.27,.09))),.7)
t=T(.05); save('tick',(np.sin(2*np.pi*2300*t)+.6*np.sin(2*np.pi*3450*t))*np.exp(-t*110))
t=T(.09); save('click',np.sin(2*np.pi*900*t)*np.exp(-t*60)+.4*np.sin(2*np.pi*1800*t)*np.exp(-t*80))
def beeps(fs,d,gap,soft=30): return np.concatenate([np.concatenate([np.sin(2*np.pi*f*T(d))*np.minimum(1,T(d)*200)*np.exp(-T(d)*soft*.3)+.25*np.sin(4*np.pi*f*T(d))*np.exp(-T(d)*soft),np.zeros(int(gap*SR))]) for f in fs])
save('deny',beeps([260,210],.09,.03)); save('lock',beeps([1175,1175,1568],.06,.03)); save('warn',beeps([740,587,740,587],.14,.05)); save('alarm',beeps([620,466]*3,.16,.04)); save('radio',lp(beeps([988,1318],.05,.02),5000)+0)
t=T(1.6); save('beacon',sum(np.sin(2*np.pi*f*t)*np.exp(-np.maximum(t-d,0)*4)*(t>d) for f,d in((659,0),(988,.09),(1318,.18),(1976,.27))))
t=T(1.5); n=len(t); save('dart',np.tanh(lp(noise(1.5),1800)*np.minimum(t/.03,1)*np.exp(-t*2.6)*3+sweep(200+500*t)*np.exp(-t*4)*.4))
t=T(.6); n=len(t); save('thud',np.tanh(3*sweep(110*np.exp(-t*8)+38)*env(n,.002,.12)+lp(noise(.6),700)*env(n,.002,.06)*4))
t=T(.45); n=len(t); save('shield_hit',(sweep(520+300*np.exp(-t*20))*.6+hp(lp(noise(.45),5000),900)*.5+np.sin(2*np.pi*1370*t)*.3)*env(n,.002,.09))
t=T(.5); n=len(t); save('hull_hit',np.tanh((sum(np.sin(2*np.pi*f*t)*a for f,a in((183,1),(311,.7),(547,.5),(893,.35)))+lp(noise(.5),1600)*2.5)*env(n,.001,.08)*1.6))
t=T(1.6); n=len(t); save('boost',np.tanh((lp(noise(1.6),1100)*2.2+sweep(70+130*t)*.8)*np.minimum(t/.12,1)*np.exp(-t*2)))
t=T(2.4); n=len(t); save('jump',np.tanh((sweep(60+1500*np.exp(-t*7))+lp(noise(2.4),500)*3)*np.minimum(t/.01,1)*np.exp(-t*2.4)*1.6))
# engine loops
t=T(5); base=sum(np.sin(2*np.pi*f*t+p)*a for f,a,p in((52,1,0),(78,.6,1),(104,.5,2),(156.2,.25,3),(208,.14,4)))*(1+.12*np.sin(2*np.pi*.5*t)); save('engine',loop(base*.5+lp(noise(5),240)*1.6+hp(lp(noise(5),1500),500)*.15,4),.7,True)
save('burn',loop(lp(noise(5),800)*1.4+lp(noise(5),140)*3+.4*np.sin(2*np.pi*66*t),4),.8,True)
# ---- music: D minor, 84 beats a minute; the calm and battle pieces share bars so they can cross over
BPM=84; B=60/BPM; BARS=16; L=BARS*4*B; N=int(L*SR); hz=lambda m:440*2**((m-69)/12)
CH=[(50,[62,65,69,76]),(46,[62,65,70,77]),(41,[60,65,69,72]),(48,[60,64,67,74]),(50,[62,65,69,77]),(43,[62,67,70,74]),(46,[58,65,70,74]),(45,[61,64,69,73])]
def put(buf,x,at,l=1,r=1):
    i=int(at*SR); idx=(np.arange(len(x))+i)%N; np.add.at(buf[:,0],idx,x*l); np.add.at(buf[:,1],idx,x*r)
def pad(m,s,bright):
    t=T(s+1.6); f=hz(m); x=np.zeros_like(t)
    for det in(-.006,-.002,.003,.007):
        for h in range(1,7): x+=np.sin(2*np.pi*f*(1+det)*h*t+rng.random()*6)/h**(2.6-bright)
    return x*np.minimum(t/1.4,1)*np.minimum((s+1.6-t)/1.6,1)
def pluck(m,s,d): t=T(s); f=hz(m); return (np.sin(2*np.pi*f*t)+.4*np.sin(4*np.pi*f*t)*np.exp(-t*6)+.15*np.sin(6*np.pi*f*t)*np.exp(-t*12))*np.minimum(t*300,1)*np.exp(-t/d)
def space(b,mix):
    ir=np.stack([noise(2.6)*np.exp(-T(2.6)*2.2) for _ in(0,1)],1); ir=np.stack([lp(ir[:,k],3800) for k in(0,1)],1); ir/=np.sqrt((ir**2).sum(0)); w=np.stack([np.fft.irfft(np.fft.rfft(b[:,k])*np.fft.rfft(ir[:,k],N),N) for k in(0,1)],1); return b+w*mix
calm=np.zeros((N,2)); fight=np.zeros((N,2)); drums=np.zeros((N,2)); bar=4*B
for i in range(BARS):
    root,ch=CH[(i//2)%8] if i%2==0 else CH[(i//2)%8]
    if i%2==0:
        for k,m in enumerate(ch): x=pad(m,2*bar,.5); put(calm,x*.09,i*bar,1-.25*(k%2),.75+.25*(k%2)); put(fight,pad(m-12 if k<2 else m,2*bar,1.0)*.06,i*bar,.8+.2*(k%2),1-.2*(k%2))
        put(calm,pad(root-12,2*bar,.2)*.2,i*bar); put(fight,pad(root-12,2*bar,.7)*.13,i*bar)
    arp=[ch[0],ch[2],ch[3],ch[1]+12,ch[3],ch[2],ch[1],ch[2]]
    for k in range(8):
        if rng.random()<.72: put(calm,pluck(arp[k]+(12 if k%3==0 else 0),2,.55)*.075,(i*4+k*.5)*B,.4+.6*(k%2),1-.6*(k%2))
    for k in range(16): # driving low strings
        a=1.0 if k in(0,3,6,10,12) else .55; t=T(.3); f=hz(root-12+(12 if k in(6,14) else 0)); s=lp(sum(np.sin(2*np.pi*f*h*t)/h for h in range(1,12)),900+500*a)*np.minimum(t*150,1)*np.exp(-t*11); put(fight,s*.26*a,(i*4+k*.25)*B)
    for k,b in enumerate((0,1.5,2.5) if i%2==0 else (0,1.5,2.75,3.25)):
        t=T(.7); put(drums,np.tanh(3*sweep(95*np.exp(-t*14)+42)*np.exp(-t*6)+lp(noise(.7),300)*np.exp(-t*20)*2)*.55,(i*4+b)*B)
    for b in(1,3): t=T(.35); put(drums,(hp(lp(noise(.35),6000),700)*np.exp(-t*16)+np.sin(2*np.pi*190*t)*np.exp(-t*22))*.16,(i*4+b)*B,.9,1)
    for k in range(16): t=T(.07); put(drums,hp(noise(.07),7000)*np.exp(-t*70)*(.05 if k%2 else .085),(i*4+k*.25)*B,1,.7)
    if i%4==3:
        for k,m in enumerate((74,72,69,65)): put(fight,pad(m,.9*B,1.4)*.05,(i*4+k)*B)
mel=[(0,74,3),(3,76,1),(4,77,4),(8,76,2),(10,72,2),(12,74,4),(16,81,3),(19,79,1),(20,77,4),(24,74,2),(26,70,2),(28,73,4)]
for b,m,d in mel:
    for o in(0,32): put(calm,pad(m,d*B,.35)*.05,(b+o)*B,.8,1); put(fight,(pad(m,d*B,1.3)+pad(m-12,d*B,1.1))*.05,(b+o)*B,1,.85)
save('music_calm',space(calm,.55),.6,True); save('music_battle',np.tanh((space(fight,.3)+space(drums,.12)*1.0)*1.1),.72,True)
print(sum(os.path.getsize(OUT+f) for f in os.listdir(OUT))//1000,'KB')
