"""Builds the sights: things worth a look that stand about in every place when you just fly. Writes game/models/sights/*.glb.

    v/bin/python art/src/build_sights.py [names]

Drawn like the ships in build_models.py: Z up, front towards -Y. A part that turns by itself is written as NAME_turn.
"""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from build_models import *
def T(c): return M('paint_'+c)
C=lambda a,r=1.:(r*math.cos(a),r*math.sin(a))
def put(p,scale,name): finish(p,scale,'sights/'+name,.01)
def rock(p,c,r,seed,flat=.5,m='barnacle'):
    """a lump of stone with a flat top, to stand things on"""
    from mathutils import noise as nz
    b=p.bm(M(m)); q=bmesh.ops.create_icosphere(b,subdivisions=5,radius=1)
    for v in q['verts']:
        n=v.co*1.3+Vector((seed*5,0,0)); f=.9+.5*nz.noise(n)+.2*nz.noise(n*2.6)+.08*nz.noise(n*7); w=v.co*f; w.z=min(w.z,.12+.03*nz.noise(n*4))
        if w.z<0: w.z*=1.5
        v.co=Vector((w.x*r+c[0],w.y*r+c[1],w.z*r+c[2]-.12*r))
def post(p,m,a,b,w): p.sweep(m,[a,b],w,w,up=(.13,.21,1) if abs(a[2]-b[2])<.9*math.dist(a,b) else (0,1,0))
def lamp(p,c,r=.1): p.sph(M(warm),c,r,seg=16); p.cyl(M('copper'),(c[0],c[1],c[2]+r*1.1),r*.9,r*.2,r*.6,'Z',14)
def lighthouse():
    p=Part('l'); H,S,D,G,A=M(hull),M('sail'),M(dark),M('copper'),M(warm); rock(p,(0,0,0),3.2,1)
    for k in range(7): p.cyl(S if k%2 else H,(0,0,.45+k*.9),1.15-.09*k,1.06-.09*k,.9,'Z',40)
    p.cyl(H,(0,0,6.42),.95,.95,.14,'Z',40); p.torus(D,(0,0,6.85),.9,.03,axis='Z',seg=48,ms=6)
    for k in range(14): x,y=C(TAU_*k/14,.9); p.box(D,(x,y,6.66),(.035,.035,.4))
    p.cyl(D,(0,0,6.6),.5,.5,.3,'Z',24); p.sph(A,(0,0,7.05),.34,seg=24)
    for k in range(8): x,y=C(TAU_*k/8,.55); p.box(G,(x,y,7.05),(.05,.05,.95))
    p.cyl(S,(0,0,7.8),.78,.06,.6,'Z',32); p.sph(G,(0,0,8.15),.1,seg=12)
    for k in range(4): x,y=C(k*2.1,1.1-.12*k); p.box(A,(x,y,1.2+k*1.35),(.14,.14,.3),rot=(0,0,k*2.1))
    p.box(D,(0,-1.17,.45),(.45,.1,.85)); p.box(H,(2.0,.5,.45),(1.1,.9,.8)); p.box(S,(2.0,.5,.92),(1.3,1.1,.14)); p.box(A,(2.0,.03,.5),(.3,.04,.24))
    put(p,11,'lighthouse')
    clear(); p=Part('b') # the beam house: two shutters and two long lights
    for s in(1,-1): p.cyl(M('beam'),(0,s*5.4,7.05),.3,1.5,10,'Y',24,False) if s>0 else p.cyl(M('beam'),(0,s*5.4,7.05),1.5,.3,10,'Y',24,False)
    put(p,11,'lighthouse_turn')
def busstop():
    p=Part('b'); H,S,D,G,A,X=M(hull),M('sail'),M(dark),M('copper'),M(warm),M(greeb)
    p.box(X,(0,0,0),(5.4,3,.25)); p.box(D,(0,0,-.2),(5,2.6,.2))
    for x in(-2,2):
        for y in(-.5,1): post(p,D,(x,y,.1),(x,y,2.5),.1)
    p.box(S,(0,.2,2.6),(4.7,2.3,.14),rot=(.07,0,0)); p.box(T('2f5d5a'),(0,1,1.3),(4,.06,1.9)); p.box(A,(-.9,.95,1.6),(1.3,.03,.9)); p.box(H,(-.9,.93,1.6),(1.15,.03,.76))
    for k in range(7): p.box(D,(-.9,.905,1.88-k*.09),(.9-.13*(k%3),.012,.03))
    p.box(M('gold'),(.6,.55,.75),(2.2,.6,.09)); p.box(M('gold'),(.6,.88,1.15),(2.2,.07,.3))
    for x in(-.35,1.55): p.box(D,(x,.55,.42),(.08,.5,.6))
    post(p,D,(2.45,-1,.1),(2.45,-1,3.1),.09); p.cyl(S,(2.45,-1.02,3.2),.42,.42,.07,'Y',32); p.cyl(H,(2.45,-1.07,3.2),.32,.32,.05,'Y',32); p.box(S,(2.45,-1.1,3.2),(.44,.04,.12))
    p.box(T('8a5a3a'),(1.2,.5,.95),(.42,.24,.32)); p.torus(D,(1.2,.5,1.13),.09,.02,axis='Y',seg=16,ms=6) # somebody's case
    lamp(p,(0,.1,2.36),.12); p.cyl(D,(-2.4,-1,.42),.22,.27,.6,'Z',20)
    put(p,15,'busstop')
def anchor():
    p=Part('a'); D,R,B=M('copper'),M('barnacle'),M(dark)
    p.box(D,(0,0,0),(.62,.55,6.4),taper=(.7,.8)); p.torus(D,(0,0,3.75),.62,.14,axis='Y',seg=48,ms=14); p.box(D,(0,0,2.5),(3.6,.36,.36)); p.sph(D,(1.85,0,2.5),.3,seg=16); p.sph(D,(-1.85,0,2.5),.3,seg=16)
    p.sweep(D,[(-2.7,0,-1.3),(-2.2,0,-2.4),(-1.2,0,-3.15),(0,0,-3.45),(1.2,0,-3.15),(2.2,0,-2.4),(2.7,0,-1.3)],.62,.55,up=(0,1,0))
    for s in(1,-1): b=p.bm(D); V=[b.verts.new(v) for v in((s*3.05,-.55,-1.7),(s*3.05,.55,-1.7),(s*2.75,0,-.35),(s*1.95,0,-1.75))]; [b.faces.new([V[i] for i in f]) for f in((0,1,2),(0,2,3),(1,3,2),(0,3,1))]
    x,z,y=0,4.6,0
    for k in range(17): # the chain goes up, bends over, and stops
        t=k/16; c=(2.6*t*t*2.2,.35*math.sin(k*.7),4.75+k*.62*(1-t*.75)); a=t*1.25
        b=p.bm(D); n0=len(b.verts); p.torus(D,c,.36,.11,rz=1.35,axis='Y',seg=28,ms=10); b.verts.ensure_lookup_table(); m_=Matrix.Translation(c)@Matrix.Rotation(a,4,'Y')@Matrix.Rotation(math.pi/2*(k%2),4,'Z')@Matrix.Translation(-Vector(c))
        for v in list(b.verts)[n0:]: v.co=m_@v.co
    R_=random.Random(4)
    for k in range(60): z=R_.uniform(-3,2.6); w=.31*(1-.12*(z+3)/6); s=R_.choice([1,-1]); p.sph(R,(s*w if k%2 else R_.uniform(-w,w),R_.uniform(-.25,.25) if k%2 else s*.27,z),R_.uniform(.04,.13),(1,1,.7),10)
    put(p,10,'anchor')
def table():
    p=Part('t'); W,S,H,G,D,A=T('6b4128'),M('sail'),M(hull),M('gold'),M(dark),M(warm); R=random.Random(9)
    p.box(W,(0,0,1.5),(7.6,1.9,.16)); p.box(H,(0,0,1.6),(7.0,1.3,.03)); p.box(S,(0,0,1.62),(7.2,.4,.02))
    for x in(-3.3,3.3):
        for y in(-.7,.7): p.cyl(W,(x,y,.7),.08,.13,1.5,'Z',16)
    def chair(x,y,a,tip=0.):
        q=Matrix.Translation((x,y,0))@Matrix.Rotation(a,4,'Z')@Matrix.Rotation(tip,4,'X'); at=lambda v:tuple(q@Vector(v)); e=q.to_euler()
        p.box(W,at((0,0,.85)),(.72,.7,.09),rot=e); p.box(S,at((0,0,.92)),(.6,.58,.07),rot=e); p.box(W,at((0,.33,1.95)),(.7,.08,.22),rot=e)
        for i in(-.3,.3): p.box(W,at((i,.33,1.0)),(.08,.08,2.0),rot=e); p.box(W,at((i,-.3,.42)),(.08,.08,.84),rot=e); p.box(W,at((i*.4,.33,1.45)),(.05,.05,.9),rot=e)
    for k in range(4): chair(-2.7+k*1.8,1.25,0); chair(-2.7+k*1.8,-1.25,math.pi,0 if k!=2 else -.35)
    chair(-4.3,0,math.pi/2)
    for k in range(9):
        x,y=(-2.7+(k%4)*1.8,.62 if k<4 else -.62) if k<8 else(-3.4,0)
        p.cyl(H,(x,y,1.63),.2,.26,.04,'Z',28); p.torus(G,(x,y,1.65),.25,.012,axis='Z',seg=32,ms=6); p.cyl(H,(x+.36,y*.9,1.7),.07,.1,.14,'Z',18); p.torus(H,(x+.47,y*.9,1.7),.045,.014,axis='Y',seg=14,ms=6)
    p.sph(T('2f5d8a'),(.4,0,1.93),.32,(1,1,.85),28); p.cyl(G,(.4,0,2.22),.12,.05,.08,'Z',18); p.sweep(T('2f5d8a'),[(.68,0,1.85),(.9,0,1.95),(.98,0,2.15)],.09,.09,up=(0,1,0)); p.torus(T('2f5d8a'),(.05,0,1.95),.16,.03,axis='Y',seg=24,ms=8)
    for x in(-1.6,2.3):
        p.cyl(G,(x,0,1.8),.05,.12,.4,'Z',16)
        for i in(-.22,0,.22): p.cyl(H,(x+i,0,2.12),.035,.035,.24,'Z',12); p.sph(A,(x+i,0,2.3),.045,(1,1,1.7),12); p.cyl(G,(x+i,0,1.99),.06,.06,.03,'Z',12)
        p.box(G,(x,0,1.96),(.5,.04,.04))
    p.cyl(T('e8d9b0'),(-.5,.05,1.78),.3,.3,.26,'Z',32); p.cyl(S,(-.5,.05,1.93),.31,.28,.05,'Z',32); p.sph(S,(-.5,.05,1.99),.05,seg=10)
    put(p,11,'table')
def organ():
    p=Part('o'); I,B,G=M('ice'),M(blue),M('barnacle'); R=random.Random(12); rock(p,(0,.4,-.2),3.6,5)
    for k in range(27):
        a=(k-13)/13*1.15; h=2.0+4.6*math.cos((k-13)/13*1.35)*(1 if k%2 else .84); x,y=3.3*math.sin(a),2.2-2.6*math.cos(a)*-.35; r=.2+.055*(k%2)
        p.cyl(I,(x,y,h/2-.1),r,r*.9,h,'Z',6); p.cyl(I,(x,y,h+r*.55),r*.9,.01,r*1.6,'Z',6); p.box(B,(x*.97,y-r*.86,.75),(r*.8,.05,.26),rot=(0,0,a*.6))
    for j in range(2): p.box(I,(0,.75-.4*j,.65-.22*j),(2.6,.5,.12)); [p.box(M(hull) if k%7 not in(1,3) else M(dark),(-1.2+k*.1,.62-.4*j,.74-.22*j),(.085,.36,.05)) for k in range(25)]
    p.box(I,(0,-.75,.3),(1.4,.45,.14)); p.box(I,(-.55,-.75,.1),(.12,.36,.4)); p.box(I,(.55,-.75,.1),(.12,.36,.4))
    for k in range(16): x,y=C(R.random()*TAU_,R.uniform(2,3)); h=R.uniform(.2,.8); p.cyl(I,(x,y,h/2-.05),h*.2,.01,h,'Z',6)
    put(p,12,'organ')
def snowman():
    p=Part('s'); S,D,W,O,H=M('snow'),M(dark),T('6b4128'),T('d9661f'),M('sail'); rock(p,(0,0,0),2.6,8,m='snow')
    p.sph(S,(0,0,1.0),1.2,(1,1,.92),40); p.sph(S,(0,0,2.65),.85,(1,1,.95),36); p.sph(S,(0,0,3.85),.6,seg=32)
    p.cyl(O,(0,-.95,3.82),.01,.1,.85,'Y',14)
    for s in(1,-1): p.sph(D,(s*.22,-.53,4.02),.075,seg=12); post(p,W,(s*.7,0,2.9),(s*1.9,-.15,3.5),.08); [post(p,W,(s*1.75,-.13,3.42),(s*(2.0+.1*j),-.2,3.9-.32*j),.045) for j in(0,1)]
    for k in range(7): a=(k-3)*.22; p.sph(D,(.34*math.sin(a),-.52,3.62-.1*math.cos(a*1.6)),.04,seg=8)
    for k in range(3): p.sph(D,(0,-.84+.05*abs(k-1),2.95-k*.34),.075,seg=10)
    p.torus(H,(0,0,3.35),.5,.13,axis='Z',seg=40,ms=12); p.box(H,(.35,-.62,2.95),(.26,.09,.85),rot=(0,.15,0)); [p.box(H,(.27+.06*k,-.63,2.45),(.025,.04,.2),rot=(0,.15,0)) for k in range(4)]
    p.cyl(D,(0,0,4.38),.72,.72,.07,'Z',36); p.cyl(D,(0,0,4.75),.46,.5,.75,'Z',36); p.torus(M('gold'),(0,0,4.5),.48,.04,axis='Z',seg=36,ms=8)
    post(p,W,(1.95,-.2,.0),(1.95,-.2,3.6),.09); p.cyl(M('gold'),(1.95,-.2,4.0),.16,.36,.9,'Z',18)
    put(p,14,'snowman')
def sundial():
    p=Part('s'); S,G,D=M('stone'),M('gold'),M('copper'); p.cyl(S,(0,0,0),4,3.9,.5,'Z',96); p.cyl(S,(0,0,-1.6),.7,1.2,2.7,'Z',40); p.cyl(S,(0,0,-3.1),1.6,1.1,.5,'Z',48)
    for r,w in((3.7,.05),(2.75,.04),(1.2,.03)): p.torus(G,(0,0,.27),r,w,axis='Z',seg=140,ms=8)
    for k in range(24):
        a=TAU_*k/24; big=k%2==0; r=3.2; p.box(G,(*C(a,r),.27),(.7 if big else .3,.07,.06),rot=(0,0,a))
        if big: [p.box(G,(*C(a+.05*(j-1),2.95),.27),(.3,.035,.05),rot=(0,0,a)) for j in range(1+k%3)]
    b=p.bm(D); th=.1; q=[(0,-2.2,.25),(0,2.0,.25),(0,2.0,4.4)]; V=[[b.verts.new((s*th,y,z)) for _,y,z in q] for s in(-1,1)]; b.faces.new(V[0]); b.faces.new(V[1][::-1]); [b.faces.new((V[0][i],V[0][(i+1)%3],V[1][(i+1)%3],V[1][i])) for i in range(3)]
    p.sweep(G,[(0,-2.3,.25),(0,2.05,4.5)],.2,.2,up=(1,0,0))
    for k in range(6): a=TAU_*k/6; p.sph(M(amber),(*C(a,1.2),.28),.08,seg=10)
    put(p,13,'sundial')
def theatre():
    p=Part('t'); W,S,G,D,A,H=T('5a3524'),M('sail'),M('gold'),M(dark),M(warm),M(hull)
    p.box(W,(0,1.6,0),(8,3.4,.8)); p.box(D,(0,-2.4,-.6),(8.6,5.6,.25)); p.box(D,(0,3.2,2.6),(7.4,.2,5.0))
    for s in(1,-1):
        p.box(G,(s*3.8,0,2.5),(.55,.55,5)); p.box(H,(s*3.8,0,.35),(.8,.8,.6)); p.box(H,(s*3.8,0,4.9),(.8,.8,.3))
        for k in range(11): x=s*(3.45-k*.17); z=1.0 if k<5 else 1.0+(k-4)*.3; p.sweep(S,[(x,.35+.09*(k%2),4.75),(x-s*0,.35+.09*(k%2),(z+4.7)/2),(x+s*.12*(k-3)*.3,.35+.09*(k%2),z-.55 if k<5 else z-.2)],.2,.16,up=(0,1,0))
        lamp(p,(s*3.8,-.45,3.2),.16)
    p.box(G,(0,0,5.25),(8.4,.6,.5)); p.cyl(G,(0,0,5.5),1.3,1.3,.5,'Y',40); p.sph(A,(0,-.32,5.75),.2,seg=16)
    for k in range(17): p.sph(S,(-3.4+k*.425,.1,4.85),.27,(1,.6,1.1),14)
    for k in range(13): p.sph(A,(-3.4+k*.567,-.15,.5),.075,seg=10); p.cyl(G,(-3.4+k*.567,-.02,.5),.12,.12,.14,'Y',12)
    p.cyl(W,(0,1.4,.75),.35,.35,.7,'Z',20); p.sph(A,(0,1.4,1.25),.13,seg=12) # one candle on a stool
    for row in range(5):
        for k in range(9):
            if(row,k) in((1,6),(3,2)): continue
            x=-3.2+k*.8; y=-1.1-row*.95; p.box(S,(x,y,-.1),(.6,.5,.16)); p.box(S,(x,y-.27,.25),(.6,.13,.75)); p.box(G,(x,y-.27,.64),(.62,.15,.05)); p.box(W,(x-.36,y,.05),(.07,.5,.5))
    put(p,10,'theatre')
def bell():
    p=Part('b'); G,D,W,C_=M('gold'),M('copper'),T('4a2f20'),M('barnacle'); pr=[(0,2.0),(.18,1.92),(.6,1.5),(1.4,1.15),(2.3,1.0),(2.75,.8),(3.0,.35),(3.05,.05)]
    for (z0,r0),(z1,r1) in zip(pr,pr[1:]): p.cyl(G,(0,0,(z0+z1)/2),r0,r1,z1-z0,'Z',72,False)
    for (z0,r0),(z1,r1) in zip(pr[:-2],pr[1:-1]): p.cyl(D,(0,0,(z0+z1)/2-.01),r0*.93,r1*.93,z1-z0,'Z',72,False)
    for z,r in((.12,1.97),(.75,1.44),(.9,1.38),(2.2,1.03)): p.torus(D,(0,0,z),r,.05,axis='Z',seg=90,ms=8)
    p.sweep(D,[(0,0,2.8),(.1,0,.3)],.12,.12,up=(0,1,0)); p.sph(D,(.12,0,.1),.34,seg=20)
    for k in range(3): p.torus(G,(0,(k-1)*.22,3.3),.3,.08,axis='Y',seg=30,ms=10)
    p.box(W,(0,0,3.75),(6.2,.6,.5))
    for s in(1,-1):
        for y in(1.3,-1.3): post(p,W,(s*2.8,0,3.8),(s*3.1,y,-1.6),.34)
        p.box(W,(s*3.08,0,-1.5),(.5,3.4,.35)); p.box(W,(s*2.97,0,.9),(.26,1.5,.24)); post(p,W,(s*2.85,0,2.6),(s*1.8,0,3.6),.24); p.box(D,(s*2.8,0,3.75),(.3,.7,.6))
    p.box(W,(0,0,-1.62),(6.4,.4,.2)); p.sweep(C_,[(1.3,.3,3.3),(1.7,.5,1.8),(1.6,.6,.2),(1.8,.7,-1.2)],.07,.07)
    put(p,13,'bell')
def library():
    p=Part('l'); W,A,D,G=T('5a3524'),M(warm),M(dark),M('gold'); R=random.Random(33); cols=['7a2b22','2b4f63','3d5a34','8a6a2b','4a2f55','c9b98e','26262e']
    p.cyl(W,(0,0,-.1),4.1,4.1,.25,'Z',72); p.torus(G,(0,0,0),4.1,.06,axis='Z',seg=100,ms=8); p.cyl(M('sail'),(0,0,.04),2.4,2.4,.05,'Z',64); p.torus(G,(0,0,.06),2.2,.03,axis='Z',seg=90,ms=6)
    for k in range(13):
        if k in(0,1,3,11,12): continue # open in front, and one that somebody borrowed
        a=TAU_*k/13-math.pi/2+TAU_/26; h=4.4+(k*7%5)*.35; x,y=C(a,3.6); q=Matrix.Translation((x,y,0))@Matrix.Rotation(a-math.pi/2,4,'Z'); at=lambda v:tuple(q@Vector(v)); r=(0,0,a-math.pi/2)
        p.box(W,at((0,.22,h/2)),(1.6,.06,h),rot=r)
        for s in(1,-1): p.box(W,at((s*.8,0,h/2)),(.07,.5,h),rot=r)
        p.box(W,at((0,0,h+.05)),(1.8,.62,.12),rot=r); n=int(h/.55)
        for j in range(n+1):
            z=j*h/n; p.box(W,at((0,0,z)),(1.6,.48,.05),rot=r)
            if j==n: break
            u=-.73
            while u<.7:
                w=R.uniform(.05,.12); t=R.uniform(.28,.42)
                if R.random()<.88: p.box(T(R.choice(cols)),at((u+w/2,-.03,z+.03+t/2)),(w*.92,.34,t),rot=(0,R.choice([0,0,0,.12]),r[2]))
                u+=w
        lamp(p,at((0,-.42,h*.86)),.09)
    p.cyl(W,(0,0,.62),.7,.7,.08,'Z',36); p.cyl(W,(0,0,.32),.1,.3,.6,'Z',16); lamp(p,(.25,.2,1.0),.12); p.cyl(G,(.25,.2,.78),.04,.1,.28,'Z',12); p.box(M(hull),(-.2,-.15,.69),(.5,.34,.03),rot=(0,0,.3)); p.box(M('sail'),(0,-1.25,.35),(.9,.8,.35)); p.box(M('sail'),(0,-1.65,.85),(.9,.2,.9))
    p.sweep(W,[(1.5,2.55,0),(1.75,3.05,4.4)],.07,.07); p.sweep(W,[(1.05,2.75,0),(1.3,3.25,4.4)],.07,.07); [post(p,W,(1.5+.25*t,2.55+.5*t,4.4*t),(1.05+.25*t,2.75+.5*t,4.4*t),.05) for t in[i/11 for i in range(1,11)]]
    for k in range(20): a=R.random()*TAU_; x,y=C(a,R.uniform(.6,3)); p.box(T(R.choice(cols)),(x,y,R.uniform(2.5,6.8)),(.3,.4,.08),rot=(R.random()*3,R.random()*3,R.random()*3))
    put(p,13,'library')
def kite():
    p=Part('k'); S,Y,B,W,D=M('sail'),T('e0a528'),T('2b5f8a'),T('6b4128'),M(dark); q=[(0,0,4.4),(2.7,0,1.2),(0,0,-4.2),(-2.7,0,1.2)]; o=(0,-.35,1.2)
    for i,m in enumerate((S,Y,B,Y)):
        b=p.bm(m); a,c=q[i],q[(i+1)%4]; F=[b.verts.new(v) for v in(o,a,c)]; K=[b.verts.new((v[0],v[1]+.04,v[2])) for v in(o,a,c)]; b.faces.new(F); b.faces.new(K[::-1]); [b.faces.new((F[j],F[(j+1)%3],K[(j+1)%3],K[j])) for j in range(3)]
    post(p,W,(0,.0,4.5),(0,.0,-4.3),.12); p.sweep(W,[(-2.75,.02,1.2),(0,-.3,1.2),(2.75,.02,1.2)],.1,.1); [p.sweep(W,[q[i],q[(i+1)%4]],.05,.05,up=(0,1,0)) for i in range(4)]
    tail=[(.55*math.sin(k*.75),.25*math.cos(k*.5),-4.2-k*.55) for k in range(15)]; p.sweep(W,tail,.05,.05,up=(0,1,0))
    for k in range(1,15,2):
        x,y,z=tail[k]; m=(S,Y,B)[k//2%3]
        for s in(1,-1): b=p.bm(m); V=[b.verts.new((x+s*dx,y+dy,z+dz)) for dx,dy,dz in((0,0,0),(.62,.03,.34),(.62,.03,-.34),(.3,-.08,0))]; [b.faces.new([V[i] for i in f]) for f in((0,1,3),(0,3,2),(1,2,3),(0,2,1))]
    for s in(1,-1): p.sph(D,(s*.75,-.36+.06,2.0),.2,(1,.25,1.2),16)
    p.sweep(D,[(.75*math.sin(t),-.42,.85-.45*math.cos(t)) for t in[(i-6)*.2 for i in range(13)]],.1,.06,up=(0,1,0))
    line=[(0,-1.5-k*.9,.9-k*.42-.02*k*k) for k in range(18)]; p.sweep(D,[(0,-.3,2.6),(0,-1.5,.9),(0,-.1,-1.6)],.04,.04,up=(1,0,0)); p.sweep(D,line,.04,.04,up=(1,0,0)); x,y,z=line[-1]; p.cyl(W,(0,y,z),.5,.5,.9,'X',20); p.cyl(W,(0,y,z),.14,.14,2.0,'X',12)
    put(p,9,'kite')
def forks():
    p=Part('f'); H,G,B,D=M('steel'),M('copper'),M(blue),M(dark); rock(p,(0,0,0),3.6,14)
    for x,y,h,a in((0,0,7.5,0),(-2,.7,5,.5),(1.9,.9,5.6,-.6),(.9,-1.5,3.6,.3),(-1.3,-1.3,2.8,-.2)):
        w=h*.09; c,s=math.cos(a),math.sin(a); p.cyl(G,(x,y,.15),w*1.7,w*1.1,.5,'Z',24); p.sweep(H,[(x,y,.2),(x,y,h*.3)],w*.8,w*.8,up=(0,1,0)); p.sweep(H,[(x-c*w*1.6,y-s*w*1.6,h)]+[(x+c*w*1.6*t,y+s*w*1.6*t,h*.3+h*.12*(1-(1-t*t)**.5 if abs(t)<1 else 1)) for t in(-1,-.85,-.55,-.2,.2,.55,.85,1)]+[(x+c*w*1.6,y+s*w*1.6,h)],w*.75,w*.75,up=(s,-c,0)); p.sph(B,(x,y,h*.62),w*.36,(1,1,2.6),14)
        [p.torus(G,(x,y,.6+i*.16),w*.55,.05,axis='Z',seg=24,ms=8) for i in range(4)]
    put(p,12,'forks')
def carousel():
    p=Part('c'); H,S,G,A,Y,B=M(hull),M('sail'),M('gold'),M(warm),T('e8cf8a'),T('2b5f8a'); p.cyl(Y,(0,0,0),3.9,3.9,.3,'Z',72); p.torus(G,(0,0,.1),3.95,.08,axis='Z',seg=100,ms=8); p.cyl(S,(0,0,-.35),2.0,3.6,.45,'Z',60)
    p.cyl(B,(0,0,1.8),.75,.75,3.4,'Z',12); [p.box(G,(*C(TAU_*k/12,.76),1.8),(.06,.06,3.4),rot=(0,0,TAU_*k/12)) for k in range(12)]; [p.box(A,(*C(TAU_*(k+.5)/12,.74),2.4),(.04,.2,.7),rot=(0,0,TAU_*(k+.5)/12)) for k in range(12)]
    for k in range(16): # the striped roof
        a0,a1=TAU_*k/16,TAU_*(k+1)/16; b=p.bm(S if k%2 else H); V=[b.verts.new(v) for v in((*C(a0,4.2),3.7),(*C(a1,4.2),3.7),(0,0,5.6),(*C(a0,4.2),3.62),(*C(a1,4.2),3.62),(0,0,5.4))]; [b.faces.new([V[i] for i in f]) for f in((0,1,2),(3,5,4),(0,3,4,1),(1,4,5,2),(0,2,5,3))]
        x,y=C((a0+a1)/2,4.15); p.box(G,(x,y,3.6),(.07,1.62,.34),rot=(0,0,(a0+a1)/2)); [p.sph(A,(*C(a0+(a1-a0)*(j+.5)/3,4.22),3.6),.07,seg=8) for j in range(3)]
    p.sph(G,(0,0,5.7),.22,seg=16); p.cyl(G,(0,0,6.05),.05,.02,.6,'Z',8); p.box(S,(.3,0,6.2),(.55,.02,.25))
    cols=[H,T('7a4a2c'),B,T('c9772e'),T('4f7a57'),T('8a4a66')]
    for ring,n,r in((0,6,2.9),(1,6,1.75)):
        for k in range(n):
            a=TAU_*(k+.5*ring)/n; x,y=C(a,r); z=1.45+.35*math.sin(k*2.4+ring); m=cols[(k+ring*2)%6]; q=Matrix.Translation((x,y,z))@Matrix.Rotation(a+math.pi,4,'Z')@Matrix.Scale(1 if ring==0 else .8,4); at=lambda v:tuple(q@Vector(v)); e=(0,0,a)
            p.cyl(G,(x,y,1.95),.04,.04,3.5,'Z',10); p.sweep(m,[at(v) for v in((0,.55,.02),(0,.3,.05),(0,-.3,.03),(0,-.5,.1))],.4,.42); p.sweep(m,[at(v) for v in((0,-.42,.1),(0,-.66,.45),(0,-.7,.62))],.22,.26,up=(1,0,0)); p.sweep(m,[at(v) for v in((0,-.62,.66),(0,-1.0,.5))],.18,.2,up=(1,0,0)); [p.sweep(m,[at((s*.13,yy,-.1)),at((s*.14,yy+d,-.42)),at((s*.14,yy+d*.3,-.75))],.1,.1,up=(1,0,0)) for s in(1,-1) for yy,d in((.42,.14),(-.38,-.2))]
            p.sweep(S,[at((0,.02,.27)),at((0,.18,.3))],.36,.1); p.sweep(Y,[at((0,.55,.12)),at((0,.8,.0)),at((0,.86,-.4))],.09,.12); p.sweep(Y,[at((0,-.32,.42)),at((0,-.5,.75)),at((0,-.72,.82))],.07,.12)
    put(p,14,'carousel')
def bones():
    p=Part('b'); B=M('bone'); sp=[(0,-7+k*.5,1.0+1.3*math.sin((k)/34*math.pi)-.02*max(0,k-20)**1.5) for k in range(35)]; p.sweep(B,sp,.3,.34,up=(1,0,0))
    for k in range(1,34): x,y,z=sp[k]; f=math.sin(min(k,30)/32*math.pi)**.6 if k<32 else .3; p.sph(B,(x,y,z),.3*f+.1,(1,.6,1),14); p.box(B,(x,y,z+.42*f+.1),(.09,.16,.75*f),rot=(-.35,0,0),taper=(.4,.5))
    for k in range(5,24):
        x,y,z=sp[k]; f=math.sin((k-4)/20*math.pi)**.55
        for s in(1,-1):
            if(k,s) in((9,1),(17,-1)): continue
            p.sweep(B,[(s*2.3*f*math.sin(t)*1.0,y+.25*t,z-2.6*f*(1-math.cos(t))*.62) for t in[i*.32*(1 if (k,s)!=(13,1) else .55) for i in range(9)]],.16,.13)
    p.loft(B,[(-10.2,0,.75,.12,.1),(-9.6,0,.85,.45,.28),(-8.7,0,1.05,.95,.6),(-7.9,0,1.25,1.15,.85),(-7.2,0,1.2,.75,.6),(-6.9,0,1.1,.3,.3)],24,2.2); [p.sph(M(dark),(s*.86,-8.2,1.5),.34,(.6,1,.8),18) for s in(1,-1)]
    for s in(1,-1): p.sweep(B,[(s*.9,-7.3,.6),(s*.95,-8.3,.15),(s*.5,-9.5,.1),(0,-10.1,.2)],.18,.24); p.sweep(B,[(s*1.0,-4.6,.9),(s*2.6,-4.0,.0),(s*4.4,-3.0,-.4)],.3,.22); [p.sweep(B,[(s*4.4,-3.0,-.4),(s*(5.6+.3*j),-2.4+.6*j,-.8),(s*(6.6+.1*j),-1.7+1.05*j,-1.3)],.16,.12) for j in range(4)]
    put(p,9,'bones')
def rowboat():
    p=Part('r'); W,D,G,A,S=T('7a4a2c'),T('3d2618'),M('copper'),M(warm),M('sail'); b=p.bm(W); secs=[(-3.0,.05,.95),(-2.6,.42,.78),(-1.6,.86,.58),(0,1.08,.5),(1.6,.95,.52),(2.7,.68,.6)]
    def ring(k,y,w,top,zz): return [b.verts.new((w*k*math.sin(t),y,top-(top+ .55)*zz*math.cos(t)**1.0)) for t in[(-1+2*i/14)*math.pi/2 for i in range(15)]]
    O=[ring(1,y,w,.95 if y<-2.8 else t,1) for y,w,t in secs]; I=[ring(.9,y*.985,w,t,.88) for y,w,t in secs]
    for R_ in(O,I):
        for a,c in zip(R_,R_[1:]): [b.faces.new((a[i],a[i+1],c[i+1],c[i])) for i in range(14)]
    for a,c,d,e in zip(O,O[1:],I,I[1:]): b.faces.new((a[0],c[0],e[0],d[0])); b.faces.new((a[14],c[14],e[14],d[14]))
    b.faces.new(O[-1]); b.faces.new(I[-1]); b.faces.new(O[0]); b.faces.new(I[0])
    for s in(1,-1): p.sweep(D,[(s*w,y,t+.03) for y,w,t in secs],.12,.1)
    for y,w in((-1.5,.8),(.1,1.0),(1.8,.85)): p.box(D,(0,y,.3),(w*1.85,.42,.08))
    for s in(1,-1): p.sweep(D,[(s*.5,.7,.75),(s*3.2,-.6,-.1)],.09,.09); p.box(D,(s*3.6,-.79,-.23),(1.0,.36,.05),rot=(0,s*.31,-s*.45)); p.torus(G,(s*1.05,.44,.62),.11,.03,axis='Y',seg=16,ms=6)
    post(p,D,(0,-2.7,.7),(0,-3.0,2.3),.07); p.sweep(D,[(0,-3.0,2.3),(0,-3.5,2.3)],.05,.05); lamp(p,(0,-3.5,1.98),.2)
    p.sweep(G,[(.5,2.0,.4),(1.6,2.9,2.4),(2.6,3.7,3.2)],.05,.05); p.sweep(M(dark),[(2.6,3.7,3.2),(2.75,3.8,-2.6)],.018,.018,up=(0,1,0)); p.sph(S,(2.75,3.8,-1.0),.14,seg=12); p.sph(G,(2.75,3.8,-2.7),.09,(.5,1,1.6),10) # still fishing
    p.box(T('2f5d5a'),(-.4,1.8,.5),(.5,.35,.3)); p.cyl(G,(.35,1.8,.52),.1,.12,.34,'Z',16)
    put(p,14,'rowboat')
def windmill():
    p=Part('w'); H,S,W,A,D=M(hull),M('sail'),T('6b4128'),M(warm),M(dark); rock(p,(0,0,0),3.4,21); p.cyl(H,(0,0,2.4),1.75,1.1,4.8,'Z',12); p.torus(W,(0,0,1.7),1.95,.09,axis='Z',seg=48,ms=8); p.cyl(W,(0,0,1.62),2.0,2.0,.09,'Z',36)
    for k in range(12): x,y=C(TAU_*k/12,1.95); p.box(W,(x,y,1.95),(.05,.05,.55)); 
    p.torus(W,(0,0,2.2),1.95,.035,axis='Z',seg=48,ms=6)
    p.cyl(S,(0,0,5.25),1.25,.12,1.1,'Z',28); p.box(W,(0,-1.0,5.05),(.4,1.1,.4)); p.box(W,(0,1.6,5.0),(.12,1.6,.12)); p.box(S,(0,2.5,5.1),(.05,.8,.8)); p.box(W,(0,-1.62,.55),(.55,.12,1.1))
    for z,a in((2.7,-1.57),(3.8,-1.1),(1.2,-.7),(3.1,.6),(1.3,2.2),(3.6,2.6)): r=1.75-.65*z/4.8; p.box(A,(*C(a,r+.0),z),(.12,.3,.36),rot=(0,0,a))
    for k in range(5): p.box(T('e8d9b0'),(2.2+.3*(k%2),-.9+.35*k,.2),(.4,.32,.42),rot=(0,0,k)) # sacks
    put(p,12,'windmill')
    clear(); p=Part('v'); H,S,W=M(hull),M('sail'),T('6b4128')
    for k in range(4): # built round the middle; sight.gd turns it about its own axle
        q=Matrix.Rotation(k*math.pi/2+.3,4,'Y'); at=lambda v:tuple(q@Vector(v)); e=(0,k*math.pi/2+.3,0); post(p,W,(0,0,0),at((0,0,4.3)),.14)
        for j in range(9): p.box(W,at((.42,.02,.9+j*.41)),(.95,.05,.05),rot=e)
        for i in(.42,.88): p.box(W,at((i,.02,2.55)),(.05,.05,3.4),rot=e)
        p.box(H if k!=2 else S,at((.45,-.03,2.4 if k!=1 else 3.1)),(.82,.025,3.1 if k!=1 else 1.7),rot=e)
    p.cyl(M('copper'),(0,-.1,0),.3,.3,.5,'Y',20); put(p,12,'windmill_turn')
def chair():
    p=Part('c'); S,G=M('stone'),M('moss'); R=random.Random(3); rock(p,(0,0,-1.8),4.0,31); p.box(S,(0,0,0),(4.2,3.8,3.0)); p.box(S,(0,1.55,3.6),(4.2,.9,5.6),taper=(.86,.8)); p.box(S,(0,1.5,6.6),(3.0,.7,.8),taper=(.6,.8))
    for s in(1,-1): p.box(S,(s*1.85,-.2,2.0),(.75,3.6,1.3)); p.cyl(S,(s*1.85,-2.0,2.45),.5,.5,.8,'X',24); p.box(S,(s*1.5,-2.2,-1.1),(.9,.9,.9))
    p.box(S,(0,-2.6,-1.2),(2.6,1.2,.6)); p.box(G,(0,-.25,1.54),(2.7,3.1,.14)); p.box(M('sail'),(0,-.1,1.75),(2.3,2.3,.4)); [p.box(G,(R.uniform(-1.8,1.8),1.0+R.uniform(0,1.0),6.35),(.7,.4,.12)) for _ in range(5)]
    [p.box(G,(s*1.85,R.uniform(-1.6,1.2),2.67),(.7,.6,.08)) for s in(1,-1) for _ in range(3)]
    for k in range(5): p.box(M('gold'),(-1.2+k*.6,1.06,4.6+.7*math.cos((k-2)*.7)),(.16,.06,.9)); 
    p.cyl(T('6b4128'),(1.85,-1.0,2.95),.02,.02,.5,'Z',8); p.box(M(hull),(1.85,-1.0,2.72),(.34,.34,.05)); p.cyl(M(hull),(1.85,-1.0,2.83),.09,.12,.16,'Z',18) # a cup of tea
    put(p,11,'chair')
def lanterns():
    p=Part('l'); A,G=M('paper'),M('copper'); R=random.Random(77); at=[]
    while len(at)<40:
        c=Vector((R.gauss(0,3.4),R.gauss(0,3.4),R.gauss(0,2.3)))
        if all((c-o).length>1.35 for o in at): at.append(c)
    for i,c in enumerate(at):
        r=R.uniform(.32,.5)
        if i%3: p.cyl(A,(c.x,c.y,c.z),r*.75,r,r*1.9,'Z',14); z0,z1=c.z-r*.95,c.z+r*.95; ra,rb=r*.75,r
        else: p.sph(A,tuple(c),r,(1,1,1.05),20); z0,z1=c.z-r*.95,c.z+r*.95; ra=rb=r*.35
        p.torus(G,(c.x,c.y,z0),ra,.03,axis='Z',seg=20,ms=6); p.torus(G,(c.x,c.y,z1),rb,.03,axis='Z',seg=20,ms=6); p.sweep(G,[(c.x,c.y,z0),(c.x+.05,c.y,z0-.6)],.02,.02,up=(0,1,0)); p.box(M('sail'),(c.x+.05,c.y,z0-.7),(.06,.06,.26))
    put(p,13,'lanterns')
def clock():
    p=Part('c'); G,H,D,A,W=M('gold'),T('e8d9b0'),M(dark),M(warm),M('copper')
    p.cyl(H,(0,0,0),3.3,3.3,.3,'Y',96); p.torus(G,(0,0,0),3.5,.32,axis='Y',seg=120,ms=16); p.torus(W,(0,-.2,0),3.15,.05,axis='Y',seg=120,ms=8); p.torus(W,(0,-.2,0),2.2,.03,axis='Y',seg=100,ms=8)
    for k in range(60):
        a=TAU_*k/60; big=k%5==0; r=2.95 if big else 3.02; c,s=math.cos(a),math.sin(a); p.box(D,(r*c,-.19,r*s),(.24 if big else .1,.05,.05),rot=(0,-a,0))
        if big: n=(k//5)%4+1; [p.box(D,((2.55)*math.cos(a+.055*(j-(n-1)/2)),-.19,2.55*math.sin(a+.055*(j-(n-1)/2))),(.5,.05,.07),rot=(0,-a,0)) for j in range(n)]
    for a,l,w in((.95,1.7,.2),(2.45,2.6,.13)): c,s=math.cos(a),math.sin(a); p.box(D,(c*l*.42,-.32,s*l*.42),(l,.06,w),rot=(0,-a,0)); p.torus(D,(c*l*.72,-.32,s*l*.72),w*1.5,.04,axis='Y',seg=24,ms=6)
    p.sph(G,(0,-.34,0),.2,seg=18)
    def gear(c,r,n,m): 
        p.torus(m,c,r,.13,w=1.3,axis='Y',seg=max(40,n*3),ms=8); p.cyl(m,c,r*.25,r*.25,.35,'Y',20); [p.box(m,(c[0]+(r+.14)*math.cos(TAU_*k/n),c[1],c[2]+(r+.14)*math.sin(TAU_*k/n)),(.26,.26,.17),rot=(0,-TAU_*k/n,0)) for k in range(n)]; [p.box(m,(c[0]+r*.55*math.cos(TAU_*k/5),c[1],c[2]+r*.55*math.sin(TAU_*k/5)),(r*.85,.14,.14),rot=(0,-TAU_*k/5,0)) for k in range(5)]
    gear((-.9,.75,.8),1.7,26,G); gear((1.45,.75,-.4),1.0,16,W); gear((.1,1.2,-1.9),1.25,20,G); gear((4.1,.3,-1.9),.9,14,W); gear((4.9,.9,.3),1.3,20,G); gear((-4.2,.6,2.2),.8,12,W); p.cyl(D,(0,.6,0),.12,.12,1.4,'Y',12)
    for k in range(9): a=k*.9; p.torus(W,(-2.2+.0*k,1.6+.12*k,-2.5),.35+.13*k,.03,axis='Y',seg=50,ms=6)
    put(p,12,'clock')
def hourglass():
    p=Part('h'); G,W,S,C_=M('gold'),T('5a3524'),M('sand'),M('glass'); pr=[(-3.0,1.7),(-2.2,1.85),(-1.2,1.35),(-.4,.45),(0,.14),(.4,.45),(1.2,1.35),(2.2,1.85),(3.0,1.7)]
    for (z0,r0),(z1,r1) in zip(pr,pr[1:]): p.cyl(C_,(0,0,(z0+z1)/2),r0,r1,z1-z0,'Z',56,False)
    p.cyl(S,(0,0,-2.35),1.6,1.68,1.2,'Z',48); p.cyl(S,(0,0,-1.45),1.68,.05,.65,'Z',48); p.cyl(S,(0,0,.62),.1,1.2,1.05,'Z',48); p.cyl(S,(0,0,1.3),1.2,1.45,.32,'Z',48); p.cyl(S,(0,0,-.6),.035,.035,1.5,'Z',8)
    for z in(-3.25,3.25): p.cyl(W,(0,0,z),2.5,2.5,.4,'Z',56); p.torus(G,(0,0,z),2.5,.1,axis='Z',seg=80,ms=8); p.torus(G,(0,0,z*.93),1.75,.07,axis='Z',seg=60,ms=8)
    for k in range(5):
        x,y=C(TAU_*k/5,2.15); p.cyl(W,(x,y,0),.12,.12,6.2,'Z',16); p.torus(G,(0,0,0),.24,.06,axis='Z',seg=30,ms=8) if k==0 else None; [p.sph(G,(x,y,z),.2,(1,1,.7),14) for z in(-2,0,2)]
    put(p,13,'hourglass')
def birdhouse():
    p=Part('b'); W,S,D,A,G=T('b8925a'),T('2f5d5a'),M(dark),M(warm),M('moss'); p.box(W,(0,0,0),(2.8,2.6,3.0)); 
    for s in(1,-1): b=p.bm(W); V=[b.verts.new(v) for v in((-1.4,s*1.3,1.5),(1.4,s*1.3,1.5),(0,s*1.3,2.9),(-1.4,s*1.26,1.5),(1.4,s*1.26,1.5),(0,s*1.26,2.9))]; [b.faces.new([V[i] for i in f]) for f in((0,1,2),(3,5,4),(0,3,4,1),(1,4,5,2),(0,2,5,3))]
    for s in(1,-1): p.box(S,(s*.92,0,2.28),(2.5,3.5,.16),rot=(0,s*.785,0)); p.box(G,(s*1.1,.5,2.24),(1.0,1.6,.1),rot=(0,s*.785,0))
    p.cyl(D,(0,-1.31,.45),.62,.62,.05,'Y',36); p.torus(S,(0,-1.33,.45),.66,.08,axis='Y',seg=40,ms=8); p.sph(A,(0,-1.05,.2),.18,seg=12); p.cyl(W,(0,-1.75,-.55),.09,.09,1.0,'Y',14); p.box(W,(0,0,-1.6),(3.3,3.1,.2))
    [p.box(D,(-1.0+k*.5,-1.305,-.6),(.02,.02,1.7)) for k in range(5) if k!=2]; p.box(M(hull),(0,-1.34,-1.15),(1.1,.05,.36)); [p.box(D,(-.35+k*.14,-1.375,-1.15),(.07,.01,.06)) for k in range(6)]
    p.torus(M('copper'),(0,0,3.25),.3,.06,axis='Y',seg=24,ms=8); p.sweep(T('8a6a3a'),[(0,0,3.5),(.1,0,5),(-.1,0,6.5),(0,0,8.5)],.12,.12,up=(0,1,0))
    for k in range(3): x=-.7+k*.75; p.sph(T('d9b24a') if k!=1 else T('c0503a'),(x,-1.0-.35,-1.32+.0),.2,(1,1.3,1),14); p.sph(T('d9b24a') if k!=1 else T('c0503a'),(x,-1.55,-1.1),.13,seg=12); p.cyl(T('d9661f'),(x,-1.72,-1.1),.005,.04,.12,'Y',8)
    put(p,15,'birdhouse')
def wateringcan():
    p=Part('w'); B,G,D=T('3f7f86'),M('copper'),M(dark); pr=[(-1.6,1.55),(1.2,1.4),(1.55,1.05)]
    for (z0,r0),(z1,r1) in zip(pr,pr[1:]): p.cyl(B,(0,0,(z0+z1)/2),r0,r1,z1-z0,'Z',56,z0<0)
    for z,r in((-1.55,1.58),(-.9,1.53),(1.2,1.42),(1.55,1.06)): p.torus(G,(0,0,z),r,.07,axis='Z',seg=70,ms=8)
    p.cyl(D,(0,0,1.45),.98,.98,.04,'Z',40); p.sweep(B,[(0,-1.3,-.9),(0,-2.3,-.2),(0,-3.4,1.1),(0,-4.1,2.0)],.42,.42,up=(1,0,0)); d=Vector((0,-.62,.78)); b=p.bm(G); n0=len(b.verts); p.cyl(G,(0,0,0),.25,.85,.6,'Z',36); q=Matrix.Translation((0,-4.25,2.2))@d.to_track_quat('Z','Y').to_matrix().to_4x4()
    for v in list(b.verts)[n0:]: v.co=q@v.co
    for r,n in((0,1),(.25,6),(.5,12),(.72,18)): [p.sph(D,tuple(q@Vector((*C(TAU_*k/n,r),.31))),.045,seg=8) for k in range(n)]
    p.sweep(G,[(0,1.4,-.7),(0,2.4,-.3),(0,2.7,.8),(0,2.0,1.9),(0,.9,2.3),(0,-.4,2.0),(0,-.95,1.5)],.2,.2,up=(1,0,0)); p.sweep(G,[(0,-1.35,.9),(0,-2.9,.55)],.08,.08,up=(1,0,0))
    for a,z in((.3,.2),(1.2,-.4),(2.2,.4),(-.5,-.5),(3.6,0),(4.4,.5)): # painted flowers
        [p.sph(T('e8cf8a') if j else T('d9661f'),(*C(a+(.13*math.cos(TAU_*j/6) if j else 0),1.47),z+(.19*math.sin(TAU_*j/6) if j else 0)),.1,(1,1,1),10) for j in range(7)]
    R=random.Random(1); [p.sph(M('drop'),(R.gauss(0,.35),-4.9-k*.14,2.5-k*.02-(k*.095)**2*.4),R.uniform(.05,.12),(1,1,1.3),10) for k in range(26)]
    put(p,15,'wateringcan')
def signpost():
    p=Part('s'); W,H,D,A=T('6b4128'),M(hull),M(dark),M(warm); R=random.Random(8); rock(p,(0,0,0),2.2,41,m='snow'); p.cyl(W,(0,0,3.2),.2,.16,6.6,'Z',14); p.sph(M('gold'),(0,0,6.6),.26,seg=16)
    for k,(a,l,c) in enumerate(((.2,2.6,'2b5f8a'),(2.6,2.1,'a83a2a'),(4.1,2.9,'e0a528'),(1.3,1.8,'4f7a57'),(5.4,2.4,'8a4a66'),(3.2,2.2,'c9b98e'),(.8,2.7,'2f5d5a'))):
        z=5.9-k*.62; q=Matrix.Translation((0,0,z))@Matrix.Rotation(a,4,'Z')@Matrix.Rotation(R.uniform(-.12,.12),4,'Y'); b=p.bm(T(c)); o=[(-.35,-.25),(l-.4,-.25),(l,0),(l-.4,.25),(-.35,.25)]; F=[b.verts.new(q@Vector((x,-.24,y))) for x,y in o]; K=[b.verts.new(q@Vector((x,-.34,y))) for x,y in o]; b.faces.new(F); b.faces.new(K[::-1]); [b.faces.new((F[i],F[(i+1)%5],K[(i+1)%5],K[i])) for i in range(5)]
        e=q.to_euler(); x=.35
        while x<l-.6: w=R.uniform(.06,.16); p.box(H,tuple(q@Vector((x,-.35,0))),(w,.02,.17),rot=e); x+=w+.05
    lamp(p,(.5,-.1,6.15),.15); p.sweep(D,[(0,0,6.3),(.5,-.1,6.36)],.05,.05)
    put(p,14,'signpost')
def telescope():
    p=Part('t'); G,W,D,H,S=M('gold'),T('5a3524'),M(dark),M('canopy'),M('sail'); rock(p,(0,0,0),2.8,51,m='snow')
    for k in range(3): x,y=C(TAU_*k/3+.5,1.5); post(p,W,(0,0,3.0),(x,y,.0),.16); post(p,G,(x*.55,y*.55,1.38),(0,0,1.2),.05)
    p.cyl(G,(0,0,3.15),.28,.22,.5,'Z',20); d=Vector((0,-.72,.69)); n0={k:len(b.verts) for k,(b,m) in p.b.items()}
    for m,z,r0,r1,h in((G,1.6,.52,.62,3.2),(W,-.6,.42,.44,1.7),(G,-1.75,.3,.34,.7),(D,-2.2,.2,.16,.35),(G,3.25,.7,.7,.25)): p.cyl(m,(0,0,z),r0,r1,h,'Z',36)
    p.cyl(H,(0,0,3.36),.6,.6,.04,'Z',36); [p.torus(G,(0,0,z),r,.05,axis='Z',seg=36,ms=8) for z,r in((0,.53),(.9,.58),(2.2,.63))]; p.cyl(G,(.62,0,-.4),.09,.09,1.3,'Z',14); q=Matrix.Translation((0,0,3.65))@d.to_track_quat('Z','Y').to_matrix().to_4x4()
    for k,(b,m) in p.b.items(): [setattr(v,'co',q@v.co) for v in list(b.verts)[n0.get(k,0):]]
    p.cyl(W,(0,2.1,.95),.45,.45,.1,'Z',24); p.cyl(S,(0,2.1,1.04),.42,.4,.1,'Z',24); [post(p,W,(*[v*.7 for v in C(TAU_*k/3,.4)][:1],2.1+C(TAU_*k/3,.4)[1]*.7,.9),(C(TAU_*k/3,.55)[0],2.1+C(TAU_*k/3,.55)[1],0),.07) for k in range(3)]
    p.box(M(hull),(1.2,1.4,.12),(.7,.5,.06),rot=(0,0,.4)); p.cyl(T('2f5d8a'),(1.75,1.7,.2),.13,.16,.3,'Z',18)
    put(p,16,'telescope')
def pier():
    p=Part('p'); W,D,H,S,A,G,B=T('8a6a4c'),T('4a3626'),M(hull),M('sail'),M(warm),M('copper'),T('2f5d8a'); R=random.Random(9)
    for x in(-2.6,0,2.6): # legs, crossed
        for y in range(-4,6,2): post(p,D,(x,y,-4.2),(x,y,0),.26)
    for y in range(-4,6,2): [post(p,D,(a,y,-2.6),(a+2.6,y,-.3),.1) for a in(-2.6,0)]
    for x in(-2.6,2.6): [post(p,D,(x,y,-.4),(x,y+2,-2.4),.1) for y in range(-4,4,2)]; p.box(D,(x,.6,-.1),(.22,10.4,.24))
    for k in range(52):
        y=-4.6+k*.21
        if y>5.2 and R.random()<.45: continue # where it broke off
        p.box(W,(R.uniform(-.05,.05),y,.08),(6.1,.185,.09),rot=(0,0,R.uniform(-.012,.012)))
    for x in(-2.95,2.95):
        for k in range(10): p.box(H,(x,-4.5+k,.62),(.1,.1,1.05))
        p.box(H,(x,.0,1.14),(.14,9.2,.08)); p.box(H,(x,0,.66),(.06,9.2,.06))
    for k in range(6): p.box(H,(-2.9+k*1.16,-4.6,.62),(.1,.1,1.05))
    p.box(H,(0,-4.6,1.14),(5.9,.14,.08))
    for i in range(8): p.cyl(H if i%2 else T('a83a2a'),(1.1,1.7,.55+i*.62),1.15-.075*i,1.075-.075*i,.62,'Z',28) # the slide tower
    p.cyl(B,(1.1,1.7,5.75),.85,.05,1.0,'Z',28); p.sph(G,(1.1,1.7,6.3),.12,seg=14); p.torus(H,(1.1,1.7,5.1),.72,.04,axis='Z',seg=32,ms=6)
    q=[]
    for i in range(61): a=-1.2+i*TAU_*2.4/60; f=i/60; r=.86+f*.72; q.append((1.1+math.cos(a)*r,1.7+math.sin(a)*r,4.75-4.45*f))
    p.sweep(M('gold'),q,.42,.07); p.sweep(T('a83a2a'),[(1.1+(x-1.1)*(1+.24/math.hypot(x-1.1,y-1.7)),1.7+(y-1.7)*(1+.24/math.hypot(x-1.1,y-1.7)),z+.1) for x,y,z in q],.05,.2)
    p.box(B,(-1.6,-1.2,1.05),(1.5,1.3,1.9)); p.box(S,(-1.6,-1.2,2.1),(1.9,1.7,.16)); p.cyl(S,(-1.6,-1.2,2.4),.95,.06,.5,'Z',4); p.box(A,(-1.6,-1.87,1.3),(.95,.04,.75)); p.box(H,(-1.6,-1.98,.88),(1.15,.3,.07)); p.box(H,(-1.25,-1.91,1.35),(.42,.02,.2)) # back in five minutes
    p.cyl(G,(1.5,-3.7,.7),.14,.1,1.2,'Z',16); p.cyl(G,(1.5,-3.85,1.5),.2,.15,.75,'Y',20); p.box(G,(1.5,-3.6,1.24),(.24,.3,.2))
    p.box(M('gold'),(-1.4,3.3,.5),(1.7,.5,.07)); p.box(M('gold'),(-1.4,3.55,.85),(1.7,.07,.32)); [p.box(D,(x,3.35,.3),(.07,.45,.38)) for x in(-2.1,-.7)]
    for k in range(4): # lamps on strings from post to post
        for s_ in(1,-1):
            y=-4.4+k*2.9; post(p,D,(s_*2.95,y,.1),(s_*2.95,y,2.9),.09); p.sph(A,(s_*2.95,y,3.0),.15,seg=14)
            if k<3: g=[(s_*2.95,y+2.9*t/10,2.85-.5*math.sin(math.pi*t/10)) for t in range(11)]; p.sweep(D,g,.025,.025); [p.sph(A,(x,yy,z-.07),.055,seg=8) for x,yy,z in g[1:-1:2]]
    put(p,9,'pier')
def duck():
    p=Part('d'); Y,O,K,W,N,G=T('f0b41c'),T('d9621e'),M(dark),M(hull),T('1f3352'),M('gold')
    b=p.bm(Y); q=bmesh.ops.create_uvsphere(b,u_segments=64,v_segments=40,radius=1)
    for v in q['verts']: # a body that turns up at the tail
        x,y,z=v.co; k=max(y,0); v.co=Vector((x*1.75*(1-.45*k*k),y*2.35,z*(1.2 if z>0 else .95)+k**3*1.35))
    p.sph(Y,(0,-1.25,1.95),1.12,(1,1,.98),48); p.cyl(Y,(0,-1.12,1.1),1.12,.86,.7,'Z',40,False)
    for s in(1,-1):
        b=p.bm(Y); q=bmesh.ops.create_uvsphere(b,u_segments=36,v_segments=20,radius=1)
        for v in q['verts']: x,y,z=v.co; k=max(y,0); v.co=Vector((s*(1.62-.35*k)+x*.3,.35+y*1.3,.28+z*.62*(1-.4*k)+k*k*.62))
        p.sph(K,(s*.46,-2.16,2.3),.17,(1,.6,1.2),20); p.sph(W,(s*.5,-2.27,2.37),.055,seg=10)
    p.sph(O,(0,-2.42,1.86),.5,(1.05,.95,.2),32); p.sph(O,(0,-2.3,1.7),.42,(1,.8,.17),32)
    p.cyl(W,(0,-1.2,3.08),.74,.86,.36,'Z',36); p.cyl(W,(0,-1.2,3.3),.9,.8,.12,'Z',36); p.cyl(N,(0,-1.2,2.94),.76,.76,.2,'Z',36); p.sph(K,(0,-1.75,2.86),.62,(1,.62,.07),28); p.cyl(G,(0,-1.98,3.06),.15,.15,.05,'Y',20) # the captain
    p.torus(T('a83a2a'),(0,-1.18,1.22),.98,.13,axis='Z',seg=48,ms=10); p.sph(G,(0,-2.2,1.12),.2,seg=20)
    put(p,17,'duck')
def words(p,m,text,at,size,depth=.05,fat=0.):
    """raised letters that face the front"""
    cu=bpy.data.curves.new('t','FONT'); cu.body=text; cu.size=size; cu.extrude=depth; cu.align_x='CENTER'; cu.align_y='CENTER'; cu.offset=fat; cu.space_line=.95
    cu.font=bpy.data.fonts.load(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../game/fonts/Saira.ttf'),check_existing=True)
    o=link(bpy.data.objects.new('t',cu)); bpy.context.view_layer.update(); me=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    me.transform(Matrix.Translation(at)@Matrix.Rotation(math.pi/2,4,'X')); p.bm(m).from_mesh(me); bpy.data.objects.remove(o)
# four that wave at the other games
def billboard():
    p=Part('b'); D,W,G,A,V=M(dark),T('f1ead6'),T('1f6b4a'),M(warm),M('hull'); rock(p,(0,0,0),2.6,31)
    for x in(-2.2,2.2): post(p,D,(x,.35,.1),(x,.35,7.2),.13); post(p,D,(x,2.0,.1),(x,.45,4.6),.08)
    p.box(D,(0,.12,5.3),(7.6,.16,4.0)); p.box(W,(0,.0,5.3),(7.4,.12,3.8)); p.box(G,(0,-.05,5.3),(7.1,.1,3.5))
    words(p,W,'NEXT EXIT',(-.0,-.12,6.05),1.35,fat=.02); words(p,W,'4 LIGHT YEARS',(-.75,-.12,4.55),.72,fat=.01)
    p.box(W,(2.55,-.13,4.75),(.9,.07,.26)); [p.box(W,(2.8,-.13,4.75+s*.21),(.68,.07,.26),rot=(0,s*.8,0)) for s in(1,-1)]
    p.box(D,(0,-.55,3.05),(7.0,.7,.07))
    for x in(-2.7,-.9,.9,2.7): post(p,D,(x,.0,7.3),(x,-1.0,7.65),.05); p.cyl(V,(x,-1.05,7.6),.3,.12,.26,'Z',20); p.sph(A,(x,-1.05,7.46),.15,seg=14)
    put(p,11,'billboard')
def roomkey():
    p=Part('k'); G,D,R,W,Y=M('gold'),M(dark),T('a8322b'),T('f6ecd2'),T('b98a34')
    p.torus(Y,(0,0,3.1),1.25,.3,axis='Y',seg=64,ms=16); p.cyl(G,(0,0,1.55),.42,.42,.5,'Z',28); p.cyl(Y,(0,0,-1.6),.26,.26,6.2,'Z',28); p.cyl(G,(0,0,1.1),.4,.4,.16,'Z',28)
    for z,w in((-4.2,1.25),(-3.55,.8),(-2.9,1.1)): p.box(Y,(w*.5+.1,0,z),(w,.26,.42))
    p.torus(D,(-1.55,-.1,3.0),.75,.09,axis='Z',seg=48,ms=10)
    q=[(-.95,0),(-.95,-3.6),(0,-4.5),(.95,-3.6),(.95,0),(.4,.55),(-.4,.55)]; b=p.bm(R); a=[b.verts.new((x-2.45,-.32,z+2.4)) for x,z in q]; c=[b.verts.new((x-2.45,-.02,z+2.4)) for x,z in q]
    b.faces.new(a); b.faces.new(c[::-1]); [b.faces.new((a[i],a[(i+1)%7],c[(i+1)%7],c[i])) for i in range(7)]
    words(p,W,'11',(-2.45,-.34,1.35),1.5,fat=.03); words(p,W,'CHECKOUT',(-2.45,-.34,.12),.4,fat=.01); words(p,W,'IS AT ELEVEN',(-2.45,-.34,-.4),.33,fat=.01)
    put(p,11,'roomkey')
def hat():
    p=Part('h'); F,B,S,W=T('7a5636'),T('2a1c14'),T('d5dde6'),T('f6ecd2'); n=120; tip=Euler((-.38,.2,0)).to_matrix()
    def felt(r,z,a,k=1.):
        x,y=r*math.cos(a)*.88,r*math.sin(a)*1.08; up=max(0,min(1,(z-.6)/1.9))
        x*=1-.2*math.exp(-((y+1.25)/.6)**2)*up; z-=.62*k*math.exp(-(x/.36)**2)*math.exp(-(y/1.5)**4)*up**3 # a pinch at the front, and the crease
        if r>1.75: z+=(.3*(abs(x)/2.7)**2-.26*max(0,-y/3.2)**2)*(r-1.75)/1.3
        return tip@Vector((x,y,z))
    def shell(m,prof,wob=0.):
        b=p.bm(m); rows=[[b.verts.new(felt(r*(1+wob*math.sin(k*TAU_*17/n+i*2.1)),z,TAU_*k/n)) for k in range(n)] for i,(r,z) in enumerate(prof)]
        for u,v in zip(rows,rows[1:]): [b.faces.new((u[k],u[(k+1)%n],v[(k+1)%n],v[k])) for k in range(n)]
        b.faces.new(rows[0]); b.faces.new(rows[-1])
    out=[(.05,2.42),(.3,2.44),(.6,2.47),(.95,2.5),(1.2,2.46),(1.34,2.32),(1.41,2.05),(1.5,1.4),(1.6,.62),(1.68,.32),(1.85,.2),(2.5,.16),(3.0,.22),(3.1,.26)]; inn=[(3.1,.16),(3.0,.12),(2.5,.06),(1.85,.08),(1.56,.2),(1.48,.6),(1.38,1.4),(1.28,2.0),(1.1,2.3),(.6,2.34),(.05,2.3)]
    shell(F,out+inn); shell(S,[(1.62,-.12),(1.55,.0),(1.5,.2),(1.42,.6),(1.32,1.4),(1.2,1.9),(.6,2.0),(.05,2.0),(.04,1.95),(.5,1.95),(1.15,1.85),(1.27,1.4),(1.36,.6),(1.44,.2),(1.5,-.02),(1.58,-.16)][:1]+[(1.55,.0),(1.5,.2),(1.42,.6),(1.32,1.4),(1.2,1.9),(.6,2.0),(.05,2.0)],.02)
    b=p.bm(B); q=[[b.verts.new(felt(r,z,TAU_*k/n)) for k in range(n)] for r,z in((1.6,.34),(1.76,.34),(1.63,.95),(1.5,.95))]
    for u,v in zip(q,q[1:]+q[:1]): [b.faces.new((u[k],u[(k+1)%n],v[(k+1)%n],v[k])) for k in range(n)]
    at=tip@Vector((1.42,-1.0,1.0)); turn=(tip@Euler((0,-.12,-.62)).to_matrix()).to_euler(); p.box(W,at,(.06,.85,1.1),rot=turn) # a card in the band
    for k in range(4): p.box(B,at+turn.to_matrix()@Vector((.03,.06*(k%2),.33-.17*k)),(.05,.6-.14*(k%2),.055),rot=turn)
    put(p,17,'hat')
def innsign():
    p=Part('i'); D,W,A,L,O,X=M(dark),T('7a4c2c'),M(warm),M('paper'),T('3a2414'),M('copper'); rock(p,(0,0,0),2.3,17)
    post(p,O,(-1.7,0,0),(-1.7,0,7.6),.2); p.box(O,(.15,0,7.0),(4.3,.24,.24)); post(p,O,(-1.6,0,5.7),(-.5,0,6.95),.11); p.sph(X,(-1.7,0,7.75),.24,seg=20)
    for x in(-.55,1.55): post(p,D,(x,0,6.9),(x,0,6.35),.035)
    p.box(O,(.5,0,5.05),(3.3,.22,2.6)); p.box(W,(.5,-.04,5.05),(3.05,.22,2.35)); words(p,M('paper'),'THE LAST',(.5,-.17,5.62),.62,fat=.01); words(p,M('paper'),'INN',(.5,-.17,4.85),1.05,fat=.02); words(p,L,'one more for supper',(.5,-.17,4.22),.31,fat=.01)
    for x in(-.35,1.35): post(p,D,(x,0,3.8),(x,0,3.45),.025)
    p.box(O,(.5,0,3.15),(2.3,.16,.62)); words(p,A,'ROOMS',(.5,-.1,3.15),.48,fat=.01)
    p.torus(D,(2.15,0,6.55),.12,.03,axis='Y',seg=20,ms=8); p.cyl(X,(2.15,0,6.3),.12,.34,.24,'Z',20); p.sph(A,(2.15,0,5.98),.2,(1,1,1.25),16); p.cyl(X,(2.15,0,5.62),.3,.26,.12,'Z',20)
    for k in range(6): x,y=C(TAU_*k/6,.27); p.box(D,(2.15+x,y,5.95),(.035,.035,.6))
    p.box(O,(-.2,-1.0,.35),(.9,.5,.6)); p.box(X,(-.2,-1.27,.45),(.16,.05,.12)); p.box(O,(-.2,-1.0,.73),(.3,.08,.12)) # somebody's case, waiting
    put(p,12,'innsign')
def cellar():
    """a round door in a lump of stone, that stood under the sea for a very long time"""
    p=Part('c'); H,D,G,W,B=M('sail'),M(dark),M('copper'),T('3b4a44'),M('barnacle'); R=random.Random(12)
    rock(p,(0,1.6,0),4.2,7); rock(p,(-2.7,.5,-.5),1.8,3); rock(p,(2.9,.9,-.6),1.6,5)
    p.cyl(H,(0,-.35,2.2),2.5,2.5,1.5,'Y',64); p.cyl(D,(0,-1.02,2.2),2.05,2.05,.3,'Y',64); p.cyl(W,(0,-1.16,2.2),1.95,1.95,.12,'Y',64)
    for k in range(-3,4): p.box(D,(k*.5,-1.235,2.2),(.035,.03,2*math.sqrt(1.9**2-(k*.5)**2)))
    for z in(1.35,3.05): p.box(G,(0,-1.27,z),(3.4,.07,.28)); [p.sph(G,(x,-1.32,z),.09,seg=12) for x in(-1.4,-.7,0,.7,1.4)]
    p.torus(G,(0,-1.36,2.2),.42,.07,axis='Y',seg=36,ms=10); p.sph(G,(0,-1.3,2.62),.16,seg=14); p.cyl(G,(1.1,-1.28,2.2),.3,.3,.1,'Y',28); p.box(D,(1.1,-1.34,2.13),(.07,.03,.22)); p.cyl(D,(1.1,-1.34,2.25),.08,.08,.03,'Y',14) # it wants a key
    for k in range(26):
        a=TAU_*k/26; x,z=C(a,2.42); p.box(H,(x,-1.1,2.2+z),(.5,.34,.34),rot=(0,-a,0))
    for k in range(5): p.box(H,(0,-1.7-k*.55,.05-k*.24),(3.2-.1*k,.6,.3))
    for s in(1,-1): post(p,D,(s*1.95,-2.3,-.3),(s*1.95,-2.3,2.5),.12); lamp(p,(s*1.95,-2.3,2.66),.17)
    for k in range(150):
        a=R.uniform(0,TAU_); r=R.uniform(2.2,2.7); x,z=C(a,r)
        if z>-1.6: p.sph(B,(x,-1.1-R.uniform(0,.2),2.2+z),R.uniform(.05,.15),(1,1,.7),10)
    for k in range(34): # weed that hangs over the top
        a=R.uniform(.3,math.pi-.3); x,z=C(a,2.6); l=R.uniform(.5,1.7); y=-1.32-R.uniform(0,.1); p.sweep(T(R.choice(['2c4a2a','3d5a2c','24443a'])),[(x,y+.3,2.2+z),(x,y,2.2+z-.15),(x+R.uniform(-.1,.1),y-.05,2.2+z-l*.6),(x+R.uniform(-.15,.15),y,2.2+z-l)],.12,.03)
    put(p,8,'cellar')
if __name__=='__main__':
    want=sys.argv[1:]
    for f in(lighthouse,busstop,anchor,table,organ,snowman,sundial,theatre,bell,library,kite,forks,carousel,bones,rowboat,windmill,chair,lanterns,clock,hourglass,birdhouse,wateringcan,signpost,telescope,pier,duck,billboard,roomkey,hat,innsign,cellar):
        if want and f.__name__ not in want: continue
        clear(); f()
