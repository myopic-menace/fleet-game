"""Builds the small things that end up on the shelf in the hangar: game/models/keeps/*.glb.

    v/bin/python art/src/build_keeps.py [name ...]

Every one stands on the floor at the origin, about one unit tall, facing -Y.
A material called paint_rrggbb simply has that colour.
"""
import sys
import build_models as B
from build_models import *
B.OUT=B.OUT+'keeps/'; os.makedirs(B.OUT,exist_ok=True)
def C(c): return M('paint_'+c)
H,D,G,X,A,BL,CU=M('hull'),M('dark'),M('gold'),M('greeble'),M('glow_warm'),M('glow_blue'),M('copper')
WOOD,CREAM,RED,GREEN,LEAF,SOIL,WHITE,BROWN,YELLOW,SKY,PINK,GREY=[C(c) for c in('6b3b1e','efe0c0','b8301f','2f7a45','3f8f3a','2a1c14','f2f0ea','8a5528','e8b22c','4c8fd0','e58aa0','8d949c')]
R=random.Random(4)
def turned(p,m,prof,seg=40):
    for (z0,r0),(z1,r1) in zip(prof,prof[1:]):
        if z1!=z0: p.cyl(m,(0,0,(z0+z1)/2),r0,r1,z1-z0,'Z',seg)
def ring(p,m,c,r,t,seg=48): p.torus(m,c,r,t,axis='Z',seg=seg,ms=10)
def mug(p):
    turned(p,SKY,[(0,.3),(.04,.34),(.7,.36),(.74,.35)]); p.cyl(BROWN,(0,0,.735),.3,.3,.02,'Z',36); ring(p,WHITE,(0,0,.74),.33,.03)
    p.sweep(SKY,[(.33+.24*math.sin(a),0,.4+.22*math.cos(a)) for a in [math.pi*i/12 for i in range(13)]],.05,.07)
    p.box(WHITE,(0,-.352,.4),(.34,.02,.06)); p.box(WHITE,(0,-.352,.28),(.2,.02,.06)); p.box(CREAM,(.05,.1,.9),(.09,.015,.35),rot=(.2,0,.4))
def piano(p):
    p.box(WOOD,(0,.1,.62),(1.5,.5,1.2)); p.box(WOOD,(0,-.22,.52),(1.5,.36,.1)); p.box(WOOD,(0,.08,1.25),(1.6,.6,.06))
    for s in(1,-1): p.box(WOOD,(s*.7,-.3,.25),(.1,.12,.5)); p.box(WOOD,(s*.72,-.26,.6),(.08,.4,.14)); p.cyl(G,(s*.5,-.2,.95),.02,.02,.16,'Y',10); p.sph(A,(s*.5,-.28,1.02),.035,(1,1,1.8),12)
    n=21
    for i in range(n): p.box(CREAM,(-.64+i*1.28/(n-1),-.26,.585),(.056,.26,.03))
    for i in range(n-1):
        if i%7 in(0,1,3,4,5): p.box(D,(-.61+i*1.28/(n-1),-.2,.61),(.03,.16,.03))
    p.box(CREAM,(0,-.2,.88),(.46,.02,.3),rot=(-.2,0,0)); [p.box(D,(0,-.225-.01*k,.8+k*.05),(.36,.006,.006),rot=(-.2,0,0)) for k in range(4)]
    for x in(-.08,.08): p.box(G,(x,-.2,.06),(.07,.12,.02))
    p.box(CREAM,(.45,-.155,.5),(.3,.01,.2),rot=(0,.1,0)); p.box(RED,(.5,-.165,.54),(.09,.01,.07),rot=(0,.1,0)) # the address label, with its stamp
def pudding(p):
    turned(p,WHITE,[(0,.3),(.05,.34),(.09,.62),(.12,.64)]); turned(p,YELLOW,[(.12,.44),(.3,.44)]); turned(p,RED,[(.3,.445),(.36,.445)]); turned(p,YELLOW,[(.36,.44),(.54,.42),(.6,.34)])
    turned(p,WHITE,[(.6,.34),(.64,.3)]); p.sph(RED,(0,0,.7),.09,seg=16)
    for k in range(9): a=k*TAU_/9; p.sph(RED,(.44*math.cos(a),.44*math.sin(a),.3-.03*(k%3)),.05,(1,1,1.6),10)
def cake(p):
    turned(p,G,[(0,.3),(.06,.12),(.3,.1),(.34,.62),(.37,.64)]); turned(p,CREAM,[(.37,.5),(.62,.5)]); turned(p,PINK,[(.62,.515),(.7,.5)]); turned(p,CREAM,[(.7,.36),(.92,.36)]); turned(p,PINK,[(.92,.375),(.99,.35)])
    for k in range(14): a=k*TAU_/14; p.sph(WHITE,(.47*math.cos(a),.47*math.sin(a),.72),.05,seg=10)
    for k in range(7): a=k*TAU_/7; x,y=.24*math.cos(a),.24*math.sin(a); p.cyl(SKY if k%2 else YELLOW,(x,y,1.08),.018,.018,.2,'Z',8); p.sph(A,(x,y,1.21),.025,(1,1,1.8),8)
def sack(p):
    p.loft(BROWN,[(-.36,0,.42,.05,.05),(-.33,0,.42,.3,.32),(-.1,0,.45,.44,.42),(.15,0,.45,.42,.42),(.33,0,.42,.26,.3),(.36,0,.42,.04,.04)],32)
    p.cyl(BROWN,(0,0,.98),.16,.26,.24,'Z',24); ring(p,CREAM,(0,0,.88),.165,.03)
    for x,y,t in((-.05,-.05,.25),(.07,.02,-.2),(0,.08,.05)): p.box(WHITE,(x,y,1.12),(.26,.012,.2),rot=(.1,t,.1)); p.box(RED,(x+.07,y-.01,1.17),(.05,.012,.05),rot=(.1,t,.1))
    p.box(CREAM,(0,-.42,.45),(.34,.03,.24)); p.torus(D,(0,-.44,.45),.07,.01,seg=24,ms=6)
def drawing(p):
    p.box(WOOD,(0,0,.6),(1.3,.05,1.0)); p.box(WHITE,(0,-.03,.6),(1.16,.02,.86)); y=-.045
    p.box(GREEN,(0,y,.26),(1.1,.01,.1)); p.box(SKY,(0,y,.93),(1.1,.01,.12)); p.cyl(YELLOW,(.38,y,.78),.1,.1,.012,'Y',24)
    for k in range(8): a=k*TAU_/8; p.box(YELLOW,(.38+.16*math.cos(a),y,.78+.16*math.sin(a)),(.07,.012,.02),rot=(0,-a,0))
    p.box(GREY,(-.15,y,.58),(.5,.012,.13),rot=(0,-.15,0)); p.box(RED,(-.1,y-.004,.68),(.12,.012,.24),rot=(0,.3,0)); p.box(RED,(-.2,y-.004,.47),(.12,.012,.22),rot=(0,-.6,0)); p.cyl(SKY,(.02,y-.006,.6),.05,.05,.012,'Y',20)
    for k in range(3): p.box(YELLOW,(-.47-.05*k,y,.53+.03*k),(.07,.012,.05-.01*k),rot=(0,-.15,0))
    for x in(-.42,.0,.2): p.cyl(PINK,(x,y,.42),.045,.045,.012,'Y',16); p.box(D,(x,y,.33),(.02,.012,.13)); p.box(D,(x,y,.35),(.12,.012,.015),rot=(0,.4,0))
    for s in(1,-1): p.box(WOOD,(s*.4,.14,.32),(.05,.3,.04),rot=(-.9,0,0))
def spoon(p):
    p.box(WOOD,(0,.02,.62),(.62,.07,1.2)); p.box(G,(0,-.03,.3),(.4,.02,.13)); [p.box(D,(0,-.045,.33-.03*k),(.3-.06*k,.01,.012)) for k in range(3)]
    p.cyl(G,(0,-.06,1.06),.02,.02,.12,'Y',12); p.sph(G,(0,-.12,1.06),.035,seg=12)
    p.sweep(X,[(0,-.09,1.07),(0,-.1,.95),(0,-.09,.72)],.035,.018); p.sph(X,(0,-.1,.56),.13,(.8,.3,1.25),24); p.torus(X,(0,-.09,1.09),.045,.012,seg=20,ms=8)
def duck(p):
    turned(p,WOOD,[(0,.34),(.08,.34),(.1,.28)]); p.sph(YELLOW,(0,.02,.36),.32,(.85,1.15,.8),32); p.sph(YELLOW,(0,-.22,.74),.2,seg=28); p.loft(C('e2741f'),[(-.55,0,.7,.05,.01),(-.44,0,.71,.09,.03),(-.36,0,.72,.08,.05)],16)
    p.loft(YELLOW,[(.2,0,.4,.16,.14),(.42,0,.55,.08,.05),(.5,0,.62,.02,.02)],16)
    for s in(1,-1): p.sph(D,(s*.12,-.36,.79),.03,seg=12); p.sph(C('d99a1c'),(s*.26,.06,.4),.2,(.3,1,.6),20)
    p.cyl(G,(0,-.18,.96),.04,.05,.08,'Z',16); p.sph(A,(0,-.18,1.08),.1,(1,1,1.15),20)
def tomato(p):
    turned(p,CU,[(0,.24),(.34,.34),(.36,.38),(.43,.38)]); p.cyl(SOIL,(0,0,.425),.33,.33,.02,'Z',32); p.cyl(WOOD,(.05,.05,.85),.014,.014,.9,'Z',8)
    stem=[(0,0,.42),(.03,.02,.7),(-.02,0,.95),(.03,.03,1.2)]; p.sweep(GREEN,stem,.022,.022)
    for k in range(20):
        z=.55+k*.034; a=k*2.4; r=.26-.1*(k/20); x,y=math.cos(a),math.sin(a); p.sweep(GREEN,[(0,0,z),(x*r*.6,y*r*.6,z+.05)],.008,.008); p.sph(LEAF,(x*r,y*r,z+.03),.1,(1.3 if abs(x)>abs(y) else .7,1.3 if abs(y)>=abs(x) else .7,.18),12)
    for a,z in((3.9,.62),(4.6,.8),(5.4,.66),(.6,.75),(2.3,.9),(4.2,1.0)): x,y=.24*math.cos(a),.24*math.sin(a); p.sph(RED,(x,y,z),.085,(1,1,.88),18); p.sph(LEAF,(x,y,z+.07),.045,(1,1,.25),8)
def pie(p):
    turned(p,X,[(0,.4),(.16,.52),(.18,.56)]); p.cyl(C('5b1f4a'),(0,0,.17),.47,.47,.03,'Z',40); ring(p,BROWN,(0,0,.2),.5,.055)
    for k in range(-3,4):
        w=2*math.sqrt(max(.01,.47**2-(k*.13)**2)); p.box(C('c98d45'),(k*.13,0,.2),(.06,w,.03)); p.box(C('c98d45'),(0,k*.13,.215),(w,.06,.03))
    p.box(WHITE,(0,-.62,.09),(.3,.02,.18),rot=(-.3,0,0)); p.box(SKY,(0,-.632,.09),(.2,.02,.03),rot=(-.3,0,0))
def biscuits(p):
    p.box(C('274a7a'),(0,0,.24),(.9,.62,.48)); p.box(G,(0,0,.47),(.92,.64,.03)); p.box(C('274a7a'),(0,.42,.62),(.9,.08,.56),rot=(-.25,0,0)); p.box(G,(0,-.315,.24),(.5,.012,.24)); p.box(C('274a7a'),(0,-.32,.24),(.44,.012,.19)); p.cyl(G,(0,-.33,.24),.06,.06,.012,'Y',24)
    for k in range(6): p.cyl(BROWN,(-.33+k*.13,-.02+.05*(k%2),.52),.13,.13,.04,'X',24)
    for k in range(3): p.cyl(BROWN,(.1+.2*k,-.45+.03*k,.02+.0*k),.12,.12,.04,'Z',24); p.cyl(SOIL,(.1+.2*k,-.45+.03*k,.045),.02,.02,.01,'Z',8)
def cup(p):
    p.box(D,(0,0,.08),(.5,.5,.16)); p.box(G,(0,-.255,.08),(.3,.012,.08)); turned(p,G,[(.16,.2),(.2,.07),(.42,.05),(.46,.1),(.56,.24),(.8,.33),(1.05,.36)]); ring(p,G,(0,0,1.05),.35,.02); p.cyl(D,(0,0,1.0),.31,.31,.02,'Z',32)
    for s in(1,-1): p.sweep(G,[(s*(.34+.17*math.sin(a)),0,.76+.18*math.cos(a)) for a in [math.pi*i/10 for i in range(11)]],.022,.022)
def crown(p):
    n=9; r=.4
    p.cyl(CREAM,(0,0,.07),.3,.36,.14,'Z',32); p.cyl(YELLOW,(0,0,.27),r,r+.01,.26,'Z',36)
    for k in range(n): a=k*TAU_/n; p.cyl(YELLOW,(r*.97*math.cos(a),r*.97*math.sin(a),.52),.13,.005,.26,'Z',4); p.sph([RED,SKY,GREEN][k%3],(r*1.02*math.cos(a),r*1.02*math.sin(a),.27),.045,seg=12); p.sph(PINK,(r*.97*math.cos(a),r*.97*math.sin(a),.67),.035,seg=10)
def kettle(p):
    turned(p,CU,[(0,.36),(.05,.44),(.3,.46),(.5,.36),(.6,.2),(.62,.2)]); turned(p,CU,[(.62,.19),(.67,.1)]); p.sph(D,(0,0,.71),.05,seg=14); p.sweep(CU,[(-.4,0,.28),(-.58,0,.4),(-.66,0,.62)],.06,.05)
    p.sweep(D,[(.36*math.cos(a),0,.55+.45*math.sin(a)) for a in [math.pi*i/14 for i in range(15)]],.025,.035); p.box(CREAM,(.1,-.47,.26),(.34,.02,.17),rot=(0,.08,0)); [p.box(D,(.1,-.485,.3-.04*k),(.24-.05*k,.01,.012),rot=(0,.08,0)) for k in range(3)]
def key(p):
    turned(p,CU,[(0,.26),(.4,.38),(.43,.43),(.52,.43)]); p.cyl(SOIL,(0,0,.51),.37,.37,.02,'Z',32)
    for k in range(16):
        a=k*2.4; r=.06+.02*k; x,y=r*math.cos(a),r*math.sin(a); z=.86-.012*k; p.cyl(GREEN,(x*.8,y*.8,(z+.52)/2),.01,.01,z-.5,'Z',6); p.sph([RED,PINK,WHITE][k%3],(x,y,z),.075,(1,1,.6),12); p.sph(YELLOW,(x,y,z+.04),.025,seg=8)
        p.sph(LEAF,(x*1.4,y*1.4,.58),.09,(1,1,.2),8)
    p.torus(G,(-.38,-.42,.03),.08,.02,axis='Z',seg=24,ms=8); p.box(G,(-.16,-.42,.03),(.32,.03,.03)); [p.box(G,(x,-.46,.03),(.03,.08,.03)) for x in(-.03,-.09)]
def jar(p):
    glass=C('9fd0d8'); turned(p,glass,[(0,.36),(.04,.38),(.1,.38)]); ring(p,glass,(0,0,.86),.36,.02); turned(p,G,[(.92,.33),(1.0,.33),(1.03,.28)]); ring(p,glass,(0,0,.05),.37,.02)
    for k in range(4): a=math.pi/4+k*math.pi/2; p.cyl(glass,(.37*math.cos(a),.37*math.sin(a),.48),.012,.012,.8,'Z',8)
    cols=[RED,SKY,YELLOW,GREEN,PINK,WHITE,BROWN,CREAM]
    for k in range(230):
        a=R.uniform(0,TAU_); r=.34*math.sqrt(R.random()) if k%3==0 else R.uniform(.27,.34); p.cyl(R.choice(cols),(r*math.cos(a),r*math.sin(a),.1+.68*k/230),.065,.065,.022,R.choice('XYZ'),12)
def lantern(p):
    turned(p,D,[(0,.3),(.07,.3),(.1,.22)]); turned(p,D,[(.78,.24),(.86,.28),(1.0,.08),(1.05,.06)]); p.cyl(M('canopy'),(0,0,.44),.16,.16,.62,'Z',28); p.cyl(CREAM,(0,0,.28),.05,.05,.3,'Z',12); p.cyl(D,(0,0,.46),.006,.006,.07,'Z',6)
    for k in range(6): a=k*TAU_/6; p.cyl(G,(.22*math.cos(a),.22*math.sin(a),.44),.014,.014,.7,'Z',8)
    p.torus(G,(0,0,1.13),.09,.015,seg=24,ms=8)
def envelope(p):
    p.box(CREAM,(0,0,.45),(1.2,.05,.76),rot=(-.12,0,0)); f=lambda x,z,w,h,m,t=0,d=-.035:p.box(m,(x,d-.12*(z-.45),z),(w,.012,h),rot=(-.12,t,0))
    f(.44,.68,.2,.24,RED); f(.44,.68,.14,.18,WHITE,0,-.04); f(.44,.68,.08,.1,SKY,0,-.046)
    for k in range(3): f(-.05,.5-.09*k,.52-.1*k,.022,D)
    for k in range(3): f(.27,.72-.05*k,.3,.014,D,.25,-.05)
    p.torus(D,(.2,-.08,.66),.12,.012,seg=28,ms=6); f(-.3,.24,.4,.1,RED,-.12,-.04); f(-.3,.24,.34,.06,CREAM,-.12,-.046)
    p.box(WOOD,(0,.12,.06),(.8,.4,.12))
def gavel(p):
    turned(p,WOOD,[(0,.36),(.1,.36),(.12,.32)]); p.cyl(WOOD,(0,0,.32),.17,.17,.5,'X',28)
    for x in(-.24,-.12,.12,.24): p.cyl(G,(x,0,.32),.18,.18,.03,'X',28)
    p.sweep(WOOD,[(0,-.1,.34),(0,-.5,.42),(0,-.85,.5)],.045,.045); p.sph(WOOD,(0,-.87,.505),.06,seg=14)
def drone(p):
    """asleep in a fruit bowl"""
    turned(p,WHITE,[(0,.2),(.05,.22),(.1,.36),(.24,.52),(.27,.53)]); p.sph(C('2a2730'),(0,0,.36),.33,(1,1.1,.75),28); p.sph(M('canopy'),(0,-.24,.42),.16,seg=20); p.sph(M('glow_amber'),(0,-.385,.44),.035,(1,.5,.5),12)
    for s in(1,-1):
        for y in(.14,-.1): p.sweep(X,[(s*.25,y,.44),(s*.5,y,.6),(s*.62,y-.04,.34)],.018,.018); p.sph(D,(s*.62,y-.04,.32),.03,seg=8)
        p.loft(X,[(-.05,s*.18,.6,.03,.01),(.2,s*.26,.66,.1,.01),(.4,s*.3,.62,.02,.01)],12)
    p.torus(RED,(0,-.02,.5),.29,.03,w=1,seg=36,ms=8); p.box(RED,(.1,-.32,.5),(.12,.05,.07),rot=(0,.5,0)); p.box(RED,(-.1,-.32,.5),(.12,.05,.07),rot=(0,-.5,0))
def leaf(p):
    """pressed, in a frame that is a bit too small for it"""
    p.box(WOOD,(0,0,.62),(1.15,.05,1.2)); p.box(CREAM,(0,-.03,.62),(1.0,.02,1.05)); y=-.055
    for a,l,z in((0,.5,.55),(1.0,.42,.45),(-1.0,.42,.45),(1.75,.3,.36),(-1.75,.3,.36)):
        for k in range(12):
            t=(k+.5)/12; w=.13*math.sin(math.pi*t**.75)+.012; c=(math.sin(a)*l*t,y,z+math.cos(a)*l*t); p.box(C('d9581c') if k%3 else C('c23a18'),c,(w*2,.012,l/12*1.15),rot=(0,a,0))
        p.box(C('f0a63c'),(math.sin(a)*l*.5,y-.008,z+math.cos(a)*l*.5),(.012,.008,l),rot=(0,a,0))
    p.box(C('8a5528'),(0,y,.27),(.02,.014,.36))
    for s in(1,-1): p.box(WOOD,(s*.35,.16,.32),(.05,.32,.04),rot=(-.9,0,0))
def feather(p):
    """in a bottle, because nobody had a vase tall enough"""
    turned(p,C('2f6f62'),[(0,.2),(.04,.24),(.36,.24),(.5,.09),(.62,.08),(.64,.1)])
    q=[(.02+.16*(k/14)**2,0,.3+1.25*k/14) for k in range(15)]; p.sweep(CREAM,q,.016,.016)
    for k in range(3,15):
        x,_,z=q[k]; w=.17*math.sin(math.pi*((k-2)/13.5)**.7)+.02; o=C('f2f0ea') if k<11 else C('e2741f')
        for s in(1,-1): p.box(o,(x+s*w*.5,0,z+.05),(w,.012,.1),rot=(0,-s*.55,0))
def shell(p):
    """half of a very large egg, with somebody's scarf in it"""
    for k in range(10): a=k*TAU_/10; p.sweep(C('c9a552'),[(.42*math.cos(a+j*.35),.42*math.sin(a+j*.35),.05+.03*(j%2)) for j in range(6)],.03,.03)
    m=C('e9dcc0'); b=p.bm(m); n=36; rows=[]
    for i in range(12):
        t=i/11*1.75; r=.43*math.sin(t); z=.48-.43*math.cos(t)*1.1; vs=[]
        for k in range(n): a=k*TAU_/n; lift=(.06 if k%4<2 else -.03) if i==11 else 0; vs.append(b.verts.new((r*math.cos(a)+1e-4*k,r*math.sin(a),z+lift)))
        rows.append(vs)
    for i in range(11):
        for k in range(n): b.faces.new((rows[i][k],rows[i][(k+1)%n],rows[i+1][(k+1)%n],rows[i+1][k])); 
    for k in range(16): a=R.uniform(0,TAU_); t=R.uniform(.7,1.6); p.sph(C('a8763e'),(.435*math.sin(t)*math.cos(a),.435*math.sin(t)*math.sin(a),.48-.47*math.cos(t)),R.uniform(.018,.04),seg=8)
    p.sph(RED,(0,0,.5),.36,(1,1,.28),20); p.sweep(RED,[(.2,-.2,.6),(.34,-.36,.66),(.42,-.46,.42),(.44,-.48,.24)],.09,.025)
def seed(p):
    """asleep in a jam jar, with the lid off so that it can breathe"""
    turned(p,C('b8c9c4'),[(0,.3),(.05,.34),(.07,.34)]); ring(p,C('b8c9c4'),(0,0,.78),.33,.025); ring(p,RED,(0,0,.68),.345,.03); p.cyl(SOIL,(0,0,.12),.32,.32,.12,'Z',32)
    for k in range(10): a=k*TAU_/10; p.cyl(C('b8c9c4'),(.34*math.cos(a),.34*math.sin(a),.42),.012,.012,.7,'Z',8)
    p.sph(A,(0,0,.36),.11,(1,1,1.25),20)
    for k in range(30):
        a=k*2.4; b=.15+1.1*((k*7)%30)/30; q=[(math.sin(b)*math.cos(a)*r,math.sin(b)*math.sin(a)*r,.44+math.cos(b)*r) for r in(.06,.2,.34+.1*(k%3))]; p.sweep(CREAM,q,.004,.004); p.sph(A,q[-1],.012,seg=6)
def ticket(p):
    """a lending card, propped up against an ink stamp"""
    f=lambda x,z,w,h,m,d=-.035:p.box(m,(x,d-.2*(z-.5)*-1,z),(w,.012,h),rot=(.2,0,0))
    p.box(CREAM,(0,0,.52),(1.15,.04,.86),rot=(.2,0,0)); f(0,.86,1.15,.12,GREEN); f(-.3,.86,.4,.03,CREAM,-.045)
    for k in range(5): f(-.1,.7-.1*k,.8,.008,D); f(-.32,.735-.1*k,[.34,.26,.38,.2,.3][k],.028,SKY)
    for k in range(4): f(.3,.735-.1*k,.18,.034,RED)
    p.torus(RED,(.36,-.075,.3),.13,.013,axis='Y',seg=32,ms=6)
    p.box(WOOD,(.05,.3,.12),(.42,.3,.24)); turned_=[(.24,.05),(.34,.06),(.46,.1),(.54,.06)]
    for (a,b),(c,d) in zip(turned_,turned_[1:]): p.cyl(WOOD,(.05,.3,(a+c)/2),b,d,c-a,'Z',20)
if __name__=='__main__':
    names=sys.argv[1:] or 'mug piano pudding cake sack drawing spoon duck tomato pie biscuits cup crown kettle key jar lantern envelope gavel drone leaf feather shell seed ticket'.split()
    for n in names:
        for o in list(bpy.data.objects): bpy.data.objects.remove(o)
        p=Part('p'); globals()[n](p); finish(p,1,n,.006)
