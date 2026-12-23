"""Grows the great trees and writes game/models/grove/*.glb, and where their wood is solid to game/models/grove/wood.json.

    v/bin/python art/src/build_trees.py

One unit is a hundred metres. Trees grow along +Y in the game; their roots hold on to a ball of rock below the origin.
Leaves are cards: their colour holds a phase, a tint, and how far out they are; game/shaders/leaf.gdshader draws the shape.
"""
import sys,os,math,json,random
import bpy
from mathutils import Vector as V, Quaternion as Q
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../game/models/grove/')
os.makedirs(OUT,exist_ok=True)

class Tree:
    def __init__(s,seed,limbs,tall,thick,leaves,size,knot=False):
        s.R=random.Random(seed); s.v=[]; s.f=[]; s.c=[]; s.lv=[]; s.lf=[]; s.luv=[]; s.lc=[]; s.balls=[]; s.ends=[]
        s.size=size; s.fruit=[]; s.rock=max(1.,thick*2.3)
        s.trunk(limbs,tall,thick,knot); s.roots(thick); s.leaf(leaves)
    def rnd(s): return V((s.R.gauss(0,1),s.R.gauss(0,1),s.R.gauss(0,1))).normalized()
    def tube(s,pts,rad,sides,deep,ridge=0.):
        """a round branch through pts; deep goes in the colour, so that bark can be coarser on old wood"""
        n=len(pts); t0=(pts[1]-pts[0]).normalized(); u=t0.orthogonal().normalized(); base=len(s.v)
        for i,p in enumerate(pts):
            t=(pts[min(i+1,n-1)]-pts[max(i-1,0)]).normalized(); u=(u-t*u.dot(t)).normalized(); w=t.cross(u)
            for k in range(sides):
                a=2*math.pi*k/sides; r=rad[i]*(1+ridge*(.5*math.sin(a*5+i*.35)+.3*math.sin(a*9-i*.5))*(1-.5*i/n))
                s.v.append(p+(u*math.cos(a)+w*math.sin(a))*r); s.c.append((deep,k/sides,i/n,1))
        for i in range(n-1):
            for k in range(sides):
                a=base+i*sides+k; b=base+i*sides+(k+1)%sides; s.f.append((a,b,b+sides,a+sides))
        s.f.append(tuple(base+(n-1)*sides+k for k in range(sides)))
    def way(s,p,d,far,n,bend,lift):
        """a path that wanders, and leans up to the light"""
        out=[p.copy()]; d=d.normalized(); turn=s.rnd()*bend
        for i in range(n):
            if i%3==0: turn=turn*.4+s.rnd()*bend
            d=(d+turn/n+V((0,0,lift/n))).normalized(); p=p+d*(far/n); out.append(p.copy())
        return out
    def solid(s,pts,rad,least):
        gone=0
        for i in range(1,len(pts)):
            gone+=(pts[i]-pts[i-1]).length
            if rad[i]>least and gone>rad[i]*1.1: s.balls.append([*pts[i],rad[i]*1.08]); gone=0
    def trunk(s,limbs,tall,thick,knot):
        n=30; pts=s.way(V((0,0,-.12)),V((s.R.uniform(-.12,.12),s.R.uniform(-.12,.12),1)),tall,n,.55,.7)
        rad=[thick*(1+.6*math.exp(-i*.5))*(1-.78*(i/n)**1.2) for i in range(n+1)]
        s.tube(pts,rad,28,0.,.16); s.solid(pts,rad,.04)
        a=s.R.uniform(0,6)
        for k in range(limbs):
            t=.34+.62*(k/(limbs-1))**.85; i=min(int(t*n),n-1); a+=2.4+s.R.uniform(-.3,.3)
            up=.3+.6*t; d=V((math.cos(a),math.sin(a),up)); far=tall*(.72-.38*t)*s.R.uniform(.85,1.15)
            s.limb(pts[i],d,far,rad[i]*.62,1)
        s.limb(pts[-1],pts[-1]-pts[-2],tall*.3,rad[-1]*.95,1)
    def limb(s,p,d,far,r,deep):
        n=(0,16,9,5)[deep]; pts=s.way(p,d,far,n,(0,1.0,1.1,.9)[deep],(0,.55,.5,.3)[deep]); rad=[max(r*(1-.8*i/n),.004) for i in range(n+1)]
        s.tube(pts,rad,(0,14,7,4)[deep],deep/3,(0,.1,0,0)[deep])
        if deep==1: s.solid(pts,rad,.045)
        if deep==3: s.ends+= [(pts[i],i/n) for i in range(1,n+1)]; return
        if deep==2: s.ends+= [(pts[i],i/n*.8) for i in range(4,n+1)]
        kids=(0,7,5)[deep]; a=s.R.uniform(0,6)
        for k in range(kids):
            t=.28+.72*k/(kids-1); i=min(int(t*n),n); f=(pts[i]-pts[i-1]).normalized(); u=f.orthogonal().normalized(); a+=2.4
            out=(u*math.cos(a)+f.cross(u)*math.sin(a))*s.R.uniform(.7,1.1)+f*.75
            s.limb(pts[i],out,far*s.R.uniform(.34,.55)*(1.1-.35*t),rad[i]*.62+.003,deep+1)
        if deep==1 and s.R.random()<.9: s.fruit.append(pts[-3]+V((0,0,-.12)))
    def roots(s,thick):
        """over the top of the rock and down its sides"""
        for k in range(9):
            a=k*2*math.pi/9+s.R.uniform(-.2,.2); pts=[]; rad=[]; n=16; far=s.R.uniform(1.5,2.5)
            for i in range(n+1):
                b=.06+far*i/n; a+=s.R.uniform(-.13,.13); h=s.rock*(1.0+.05*math.sin(i*.9+k))
                pts.append(V((math.sin(b)*math.cos(a)*h,math.sin(b)*math.sin(a)*h,math.cos(b)*h-s.rock))); rad.append(max(thick*.55*(1-.93*i/n),.008))
            s.tube(pts,rad,9,.25,.12)
    def leaf(s,count):
        for k in range(count):
            p,out=s.ends[s.R.randrange(len(s.ends))]; p=p+s.rnd()*s.R.uniform(.02,.17); q=Q(s.rnd(),s.R.uniform(0,6.3)); z=s.size*s.R.uniform(.7,1.35); b=len(s.lv)
            u,w=q@V((z,0,0)),q@V((0,z,0)); ph,ti=s.R.random(),s.R.random()
            for x,y in((-1,-1),(1,-1),(1,1),(-1,1)): s.lv.append(p+u*x*.5+w*y*.5); s.luv.append((x*.5+.5,y*.5+.5)); s.lc.append((ph,ti,out,1))
            s.lf.append((b,b+1,b+2,b+3))
    def write(s,name):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        def mesh(nm,v,f,c,uv=None):
            me=bpy.data.meshes.new(nm); me.from_pydata(v,[],f)
            for p in me.polygons: p.use_smooth=True
            co=me.color_attributes.new('Col','FLOAT_COLOR','POINT'); co.data.foreach_set('color',[x for k in c for x in k])
            me.color_attributes.active_color=co
            if uv:
                l=me.uv_layers.new(name='UV'); 
                for i,lp in enumerate(me.loops): l.data[i].uv=uv[lp.vertex_index]
            m=bpy.data.materials.new(nm); m.use_nodes=True; me.materials.append(m)
            o=bpy.data.objects.new(nm,me); bpy.context.collection.objects.link(o); return len(me.loop_triangles) if me.calc_loop_triangles() else len(me.loop_triangles)
        a=mesh('wood',s.v,s.f,s.c); b=mesh('leaves',s.lv,s.lf,s.lc,s.luv)
        bpy.ops.export_scene.gltf(filepath=OUT+name+'.glb',export_format='GLB',export_yup=True,export_animations=False,export_vertex_color='ACTIVE',export_all_vertex_colors=True)
        print('TREE',name,a,b,'triangles',len(s.balls),'balls',round(os.path.getsize(OUT+name+'.glb')/1e6,1),'MB',flush=True)
        g=lambda p:[round(p[0],3),round(p[2],3),round(-p[1],3)]
        return dict(rock=round(s.rock,3),balls=[g(b)+[round(b[3],3)] for b in s.balls],fruit=[g(p) for p in s.fruit])
def sprig(n=256,ss=3):
    """the shape of one card: a stalk with leaves on it. Red is where there is leaf, green how much light its veins stop."""
    import numpy as np
    from PIL import Image
    y,x=np.mgrid[0:n*ss,0:n*ss]/(n*ss-1.)*2-1; y=-y; a=np.zeros_like(x); vein=np.zeros_like(x)
    for bx,by,t,l,w in((0,.1,0,.86,.27),(0,-.22,.95,.74,.23),(0,-.22,-.95,.74,.23),(0,-.55,1.5,.6,.19),(0,-.55,-1.5,.6,.19)):
        u=(x-bx)*math.sin(t)+(y-by)*math.cos(t); v=(x-bx)*math.cos(t)-(y-by)*math.sin(t); k=np.clip(u/l,0,1)
        edge=w*np.sin(np.pi*k**.72)**.9*(1+.09*np.sin(k*42)); on=(u>0)&(u<l)&(np.abs(v)<edge); a=np.maximum(a,on)
        rib=np.exp(-(v/.012)**2)+.7*np.exp(-(((u*9-np.abs(v)*7)%1-.5)/.09)**2); vein=np.where(on,np.minimum(rib,1),vein)
    stalk=(np.abs(x)<.014)&(y<.12)&(y>-.98); a=np.maximum(a,stalk); vein=np.where(stalk,1,vein)
    im=np.stack([a,vein,np.zeros_like(a)],-1); im=(im*255).astype('uint8')
    Image.fromarray(im).resize((n,n),Image.LANCZOS).save(OUT+'../../textures/leaf.png')
sprig()
ALL=dict(tall=(3,8,7.2,.42,5200,.2),broad=(8,9,5.2,.5,5600,.2),young=(21,6,3.6,.22,2300,.17),mother=(14,13,9.5,.95,11000,.24))
wood={k:Tree(*v).write(k) for k,v in ALL.items()}
json.dump(wood,open(OUT+'wood.json','w'),separators=(',',':'))
