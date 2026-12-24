"""Builds the five cats that live aboard the carrier: game/models/cats/*.glb.

    v/bin/pip install numpy scikit-image trimesh
    v/bin/python art/src/build_cats.py

Each cat is soft shapes melted together, with its coat painted on the corners. A head is apart, so that it can turn.
Y is up, they face -Z, and a sitting cat is about one unit tall. game/cat.gd brings them to life.
"""
import os
import numpy as np, trimesh
from skimage.measure import marching_cubes
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../game/models/cats/'); os.makedirs(OUT,exist_ok=True)
A=lambda *v:np.array(v,float)
def hexed(h): return np.array([int(h[i:i+2],16) for i in(0,2,4)],float)

# ---------- shapes: each gives a distance for many points at once
def ball(c,r):
    c,r=A(*c),A(*r); return lambda p:(lambda k0,k1:np.where(k1<1e-6,-r.min(),k0*(k0-1)/np.maximum(k1,1e-6)))(np.linalg.norm((p-c)/r,axis=1),np.linalg.norm((p-c)/(r*r),axis=1))
def limb(a,b,ra,rb):
    a,b=A(*a),A(*b)
    def f(p):
        d=b-a; t=np.clip(((p-a)@d)/(d@d),0,1); return np.linalg.norm(p-a-t[:,None]*d,axis=1)-(ra+(rb-ra)*t)
    return f
def rope(pts,ra,rb):
    n=len(pts)-1; return [limb(pts[i],pts[i+1],ra+(rb-ra)*i/n,ra+(rb-ra)*(i+1)/n) for i in range(n)]
def melt(parts,k):
    def f(p):
        d=parts[0](p)
        for q in parts[1:]:
            e=q(p); h=np.clip(.5+.5*(e-d)/k,0,1); d=d*h+e*(1-h)-k*h*(1-h)
        return d
    return f
def mesh(f,lo,hi,step=.014):
    ax=[np.arange(l,h+step,step) for l,h in zip(lo,hi)]; g=np.stack(np.meshgrid(*ax,indexing='ij'),-1)
    v,t,_,_=marching_cubes(f(g.reshape(-1,3)).reshape(g.shape[:3]),0,spacing=(step,)*3); v=v+A(*lo)
    e=1e-3; n=np.stack([f(v+A(*(e*(i==j) for j in range(3))))-f(v-A(*(e*(i==j) for j in range(3)))) for i in range(3)],1); n/=np.maximum(np.linalg.norm(n,axis=1),1e-9)[:,None]
    m=trimesh.Trimesh(v,t,process=False)
    if (m.face_normals*n[t[:,0]]).sum(1).mean()<0: t=t[:,::-1]
    return v,t,n

# ---------- coats
def rough(p,s): # a cheap soft noise
    return (np.sin(p[:,0]*s+1.7*np.sin(p[:,1]*s*.7))+np.sin(p[:,1]*s*1.1+1.3*np.sin(p[:,2]*s*.9))+np.sin(p[:,2]*s*.9+1.9*np.sin(p[:,0]*s*.8)))/3
def blend(a,b,t): return a+(b-a)*np.clip(t,0,1)[:,None]
def soft(x,a,b): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def coat(cat,p,part,n,along,low):
    """part: head, body, leg or tail. along: 0..1 down a tail or a leg, or along the back. low: how far under the belly."""
    one=lambda h:np.tile(hexed(h),(len(p),1))
    if cat=='ash': c=blend(one('7b8794'),one('97a4b2'),soft(low,.2,.9))
    elif cat=='alice': c=one('18161e')
    elif cat=='margot':
        c=one('22202a'); w=one('f6f2ea')
        if part=='head': t=soft(-p[:,2]-.55*np.abs(p[:,0])-p[:,1]*.5,.125,.15)*soft(.03-p[:,1]-np.abs(p[:,0])*.3,0,.03)
        elif part=='leg': t=soft(along,.62,.68)
        elif part=='tail': t=soft(along,.93,.97)
        else: t=soft(low,.42,.5)
        c=blend(c,w,t)
    elif cat=='magnus':
        c=blend(one('ecdcc0'),one('d9c3a0'),soft(-low,.1,.9)); d=one('4a342a')
        if part=='head': r=np.linalg.norm((p-A(0,-.035,-.15))/A(1.15,1.1,1),axis=1); t=np.maximum(1-soft(r,.08,.17),soft(p[:,1],.13,.18))
        elif part=='leg': t=soft(along,.35,.85)
        elif part=='tail': t=soft(along,.0,.35)
        else: t=np.zeros(len(p))
        c=blend(c,d,t)
    else: # chip
        c=blend(one('8f8478'),one('cfc4b4'),soft(low,.35,.8)); d=one('54483e')
        if part=='head':
            t=soft(np.cos(p[:,0]*62),.45,.8)*soft(p[:,1],.05,.09)*soft(-p[:,2],-.12,-.02); t=np.maximum(t,soft(np.cos(p[:,1]*75+np.abs(p[:,0])*20),.5,.85)*soft(np.abs(p[:,0]),.1,.13)*soft(p[:,1],-.12,-.06))
            c=blend(c,one('d8cfc0'),soft(-p[:,2],.13,.17)*soft(-p[:,1],-.01,.04))
        else: t=soft(np.cos(along*{'tail':34,'leg':22}.get(part,30)+rough(p,9)*1.2),.25,.7)*(1-soft(low,.4,.7))
        c=blend(c,d,t*.85)
        if part!='head': c=blend(c,one('c79a6a'),soft(rough(p+3.1,13),.42,.6)*(1-soft(low,.5,.8)))
    return np.clip(c*(1+.05*rough(p,60)[:,None]+.03*rough(p,140)[:,None]),0,255)

def nearest(p,named):
    d=np.stack([f(p) for _,f,_ in named],1); return d.argmin(1)
def painted(cat,shape,named,lo,hi,low):
    """named: (part, distance, along) for each piece, so that a corner knows where on the cat it is"""
    v,t,n=mesh(shape,lo,hi); near=nearest(v,named); c=np.zeros((len(v),3)); under=low(v,n)
    for i,(part,_,along) in enumerate(named):
        k=near==i
        if k.any(): c[k]=coat(cat,v[k],part,n[k],along(v[k]),under[k])
    return v,t,n,c
def dot(c,r,col):
    s=trimesh.creation.icosphere(3); v=s.vertices*A(*r)+A(*c); n=s.vertices/A(*r); n/=np.linalg.norm(n,axis=1)[:,None]
    return v,s.faces,n,np.tile(hexed(col),(len(v),1))
def save(name,parts):
    sc=trimesh.Scene()
    for node,bits in parts.items():
        at=0; V,T,N,C=[],[],[],[]
        for v,t,n,c in bits: V.append(v); T.append(t+at); N.append(n); C.append(c); at+=len(v)
        C=np.concatenate(C); m=trimesh.Trimesh(np.concatenate(V),np.concatenate(T),vertex_normals=np.concatenate(N),vertex_colors=np.c_[C,np.full(len(C),255)].astype(np.uint8),process=False)
        sc.add_geometry(m,node_name=node,geom_name=node)
    sc.export(OUT+name+'.glb'); print(name,sum(len(g.faces) for g in sc.geometry.values()),'triangles',round(os.path.getsize(OUT+name+'.glb')/1e3),'kB')

EYES={'ash':'8fd06a','margot':'e8c040','magnus':'5aa8f0','chip':'b8c850','alice':'f0b030'}
NOSE={'ash':'5b6470','margot':'d98a94','magnus':'33231c','chip':'c07a6c','alice':'2a2630'}
def ear(s): # a hollow triangle, thin from front to back
    tip,root=A(s*.135,.255,.0),A(s*.105,.09,.02)
    def f(p):
        d=tip-root; h=np.linalg.norm(d); d=d/h; q=p-root; y=q@d; w=np.abs(q[:,0]-y*d[0]); r=.085*(1-np.clip(y/h,0,1))+.008
        return np.maximum(np.hypot(np.maximum(w-r,0),np.maximum(np.abs(q[:,2]-y*d[2])-.012,0))-.012,np.maximum(y-h,-y-.02))
    return f
def head(cat):
    slim=.93 if cat=='magnus' else 1.
    f=melt([ball((0,0,0),(.178*slim,.155,.165)),ball((.045,-.05,-.125),(.055,.046,.05)),ball((-.045,-.05,-.125),(.055,.046,.05)),ball((0,-.085,-.1),(.05,.035,.05)),ball((0,-.01,-.135),(.034,.05,.04)),ball((.09,-.045,-.05),(.075,.07,.08)),ball((-.09,-.045,-.05),(.075,.07,.08)),ear(1),ear(-1)],.035)
    v,t,n,c=painted(cat,f,[('head',ball((0,0,0),(.2,.2,.2)),lambda p:p[:,1]*0)],(-.27,-.2,-.25),(.27,.31,.22),lambda p,n:p[:,1]*0)
    inner=(v[:,1]>.12)&(n[:,2]<-.75)&(np.abs(np.abs(v[:,0])-.12)<.045)&(v[:,1]<.225); c[inner]=blend(c[inner],np.tile(hexed('c98f8a' if cat not in('alice','magnus') else '3a2c30'),(inner.sum(),1)),np.full(inner.sum(),.6))
    bits=[(v,t,n,c),dot((0,-.022,-.183),(.018,.012,.011),NOSE[cat])]
    for s in(1,-1):
        bits.append(dot((s*.07,.022,-.142),(.036,.036,.022),EYES[cat])); bits.append(dot((s*.071,.022,-.157),(.013,.027,.0095),'0a0a0c')); bits.append(dot((s*.063,.036,-.163),(.0065,.0065,.004),'ffffff'))
        for k in range(3):
            w=trimesh.creation.cylinder(.0016,segment=[A(s*.06,-.05-.012*k,-.165),A(s*.27,-.02-.045*k,-.15)],sections=5); bits.append((w.vertices,w.faces,w.vertex_normals,np.tile(hexed('e8e4dc' if cat!='magnus' else 'f4ead8'),(len(w.vertices),1))))
    return bits
def mouth(): return [dot((0,-.088,-.148),(.03,.034,.02),'6a1f26'),dot((0,-.108,-.152),(.018,.012,.016),'d9808a')]
def curve(f,n=22): return [f(i/n) for i in range(n+1)]
def down(pts): # how far along a tail a corner is
    q=np.array(pts); return lambda p:np.linalg.norm(p[:,None]-q[None],axis=2).argmin(1)/(len(q)-1)
NECK=(0,.79,-.13)
def sit(cat):
    k=.9 if cat=='magnus' else 1.; body=[ball((0,.25,.09),(.225*k,.24,.235)),limb((0,.3,.05),(0,.58,-.07),.19*k,.135*k),limb((0,.56,-.07),(0,.74,-.11),.125*k,.105*k)]
    for s in(1,-1): body.append(ball((s*.15,.16,.03),(.1,.15,.17)))
    legs=[limb((s*.075,.47,-.12),(s*.075,.05,-.2),.068*k,.045*k) for s in(1,-1)]+[ball((s*.075,.035,-.225),(.052,.036,.068)) for s in(1,-1)]+[ball((s*.17,.035,-.13),(.055,.036,.09)) for s in(1,-1)]
    pts=curve(lambda t:A(.26*np.sin(t*3.3)+.02,.045,.29-.62*t+.1*np.sin(t*3.1)*(1-t))); tail=rope(pts,.05,.03)
    named=[('body',melt(body,.05),lambda p:p[:,1]*1.3-p[:,2])]+[('leg',f,lambda p:1-p[:,1]/.45) for f in legs]
    v=painted(cat,melt(body+legs,.05),named,(-.3,-.03,-.34),(.3,.9,.37),lambda p,n:-n[:,2]*.75+(np.abs(p[:,0])<.12)*.25-soft(-n[:,2],.9,-.2)*.6)
    w=painted(cat,melt(tail,.02),[('tail',melt(tail,.02),down(pts))],(-.08,-.02,-.42),(.36,.12,.38),lambda p,n:p[:,0]*0)
    save(cat+'_sit',{'body':[v],'tail':[w]})
def chase(cat): # bent right round after its own tail, about the middle of the ring
    R=.36; at=lambda a,r=R,y=.36:A(r*np.cos(a),y,r*np.sin(a))
    back=curve(lambda t:at(.2+t*2.5),14); body=rope(back,.135,.12)+[limb(at(2.7),at(3.2,.36,.47),.11,.085)]
    legs=[]
    for a,o,f in((.35,.07,-.25),(.35,-.07,.12),(2.45,.07,.25),(2.45,-.07,-.15)): legs.append(limb(at(a,R+o,.3),at(a+f*.7,R+o*1.4,.16),.07,.045)); legs.append(limb(at(a+f*.7,R+o*1.4,.16),at(a+f,R+o*1.4,.035),.045,.036))
    pts=curve(lambda t:at(.15-t*1.95,R+.03*np.sin(t*6),.42+.12*np.sin(t*4))); tail=rope(pts,.045,.026)
    named=[('body',melt(body,.05),lambda p:np.arctan2(p[:,2],p[:,0]))]+[('leg',f,lambda p:1-p[:,1]/.3) for f in legs]+[('tail',melt(tail,.02),down(pts))]
    v=painted(cat,melt(body+legs+tail,.03),named,(-.62,-.03,-.6),(.62,.66,.62),lambda p,n:-n[:,1])
    save(cat+'_chase',{'body':[v]})
def roll(cat): # flat out along X, paws in the air; the middle of the body is the middle of the roll
    body=[limb((-.24,0,0),(.16,.0,0),.175,.15),limb((.16,0,0),(.3,.02,0),.125,.1),ball((-.26,0,0),(.17,.17,.17))]; legs=[]
    for x,z,l,b in((.14,.08,.2,.07),(.16,-.08,.23,.05),(-.28,.1,.21,-.1),(-.3,-.1,.17,-.13)): legs.append(limb((x,.08,z),(x+b,.12+l*.6,z*1.35),.068,.045)); legs.append(limb((x+b,.12+l*.6,z*1.35),(x+b+.07,.12+l*.95,z*1.1),.045,.04))
    pts=curve(lambda t:A(-.38-.42*t,-.06-.09*np.sin(t*1.6),.2*np.sin(t*2.8))); tail=rope(pts,.045,.032)
    named=[('body',melt(body,.05),lambda p:p[:,0]*2)]+[('leg',f,lambda p:(p[:,1]-.05)/.28) for f in legs]+[('tail',melt(tail,.02),down(pts))]
    v=painted(cat,melt(body+legs+tail,.04),named,(-.88,-.24,-.28),(.46,.42,.3),lambda p,n:n[:,1])
    save(cat+'_roll',{'body':[v]})
if __name__=='__main__':
    for c in EYES: save(c+'_head',{'head':head(c),'mouth':mouth()}); sit(c)
    chase('magnus'); roll('chip')
