"""Builds every ship model and writes game/models/*.glb.

    python3.13 -m venv v && v/bin/pip install bpy==5.3.1 numpy pillow
    v/bin/python art/src/build_models.py

Models are drawn nose towards -Y with Z up, then turned so that they fly along -Z in Godot.
Material names matter: game/ship_materials.gd gives each one its look in the game.
"""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from shapes import *
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../game/models/')
def M(n):
    m=bpy.data.materials.get(n)
    if not m: m=bpy.data.materials.new(n); m.use_nodes=True
    return m
TAU_=2*math.pi
GLOW={'glow_blue','glow_warm','glow_red','glow_amber'}
def finish(p,scale,name,bevel=.015,smooth=45):
    """bevel the solid parts, apply scale, turn to face -Z and write the file"""
    for k,(b,m) in list(p.b.items()):
        bmesh.ops.recalc_face_normals(b,faces=b.faces); me=bpy.data.meshes.new(k)
        for f in b.faces: f.smooth=True
        for e in b.edges:
            if len(e.link_faces)==2 and e.calc_face_angle(0)>math.radians(smooth): e.smooth=False
        b.to_mesh(me); b.free(); me.materials.append(m); o=link(bpy.data.objects.new(k,me))
        if bevel and k not in GLOW and not k.startswith('screen') and k!='greeble':
            d=o.modifiers.new('b','BEVEL'); d.width=bevel; d.segments=1; d.limit_method='ANGLE'; d.angle_limit=math.radians(50); d.harden_normals=True
        o.rotation_euler=(0,0,math.pi); o.scale=(scale,)*3
    bpy.ops.object.select_all(action='SELECT'); bpy.context.view_layer.objects.active=bpy.context.scene.objects[0]
    bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
    bpy.ops.export_scene.gltf(filepath=OUT+name+'.glb',export_format='GLB',export_apply=True,export_yup=True,export_animations=False,export_texcoords=name=='cockpit')
    n=0
    for o in bpy.context.scene.objects: n+=len(o.evaluated_get(bpy.context.evaluated_depsgraph_get()).data.loop_triangles) if o.type=='MESH' else 0
    print('MODEL',name,n,'triangles',round(os.path.getsize(OUT+name+'.glb')/1e6,1),'MB',flush=True)
hull,white,win,dark,gold,greeb='hull','hull','hull_windows','dark','gold','greeble'
blue,warm,red,amber='glow_blue','glow_warm','glow_red','glow_amber'
def body(t): return 2.1*(t**.55)*(1-t**6)**.5+.02, .95*(t**.6)*(1-t**5)**.5+.015
def carrier():
    p=Part('c'); R=random.Random(3); H,W_,D,G,X=M(hull),M(win),M(dark),M(gold),M(greeb); B,A=M(blue),M(warm)
    secs=[(-10+18*i/64,0,.15*math.sin(3*i/64),*body(i/64),2.2) for i in range(65)]
    p.loft(H,secs,80); p.loft(D,[(y,0,z+h*.93,w*.2,h*.12,2.2) for (y,x,z,w,h,e) in secs[10:54]],32)
    p.loft(H,[(-3.4,0,1.0,.05,.05),(-2.6,0,1.12,.4,.22),(-1,0,1.18,.62,.32),(1,0,1.12,.5,.28),(3.2,0,.9,.08,.05)],40)
    for (y,w,z) in((-2.45,.43,1.2),(-1.9,.52,1.27),(-1.3,.6,1.33)):
        for i in range(-6,7):
            a=i*.13+math.pi/2; p.box(A,(w*math.cos(a)*1.0+0,y,z+.12*math.sin(a)),(.045,.05,.03))
    def side(t,zf,m,d,sg):
        w,h=body(t); xx=w*(1-abs(zf)**2.2)**(1/2.2); p.box(m,(sg*xx,-10+18*t,.15*math.sin(3*t)+zf*h),d)
    for zf in(.5,.42,.2,.13,-.1,-.17,-.4):
        for i in range(150):
            for sg in(1,-1):
                if R.random()<.62: side(.16+i*.0052,zf,A,(.03,R.choice([.035,.035,.07]),.022),sg)
    for sg in(1,-1): # recessed gold and dark service bands
        p.sweep(D,[(sg*body(t)[0]*.997,-10+18*t,.15*math.sin(3*t)+.01) for t in [.12+.03*i for i in range(28)]],.05,.05)
        p.sweep(G,[(sg*body(t)[0]*.955,-10+18*t,.15*math.sin(3*t)+body(t)[1]*.33) for t in [.1+.03*i for i in range(28)]],.02,.018)
    # spine machinery
    for i in range(260):
        t=R.uniform(.22,.82); w,h=body(t); z=.15*math.sin(3*t)+h*1.0; 
        if -3.3<-10+18*t<3 and abs(z)>0: x=R.choice([1,-1])*R.uniform(.62,.95)*w*.5; z=.15*math.sin(3*t)+h*(1-abs(x/w)**2.2)**(1/2.2)
        else: x=R.uniform(-.17,.17)*w
        p.box(R.choice([X,X,D]),(x,-10+18*t,z+.015),(R.choice([.04,.08,.14]),R.choice([.06,.12,.24]),R.uniform(.03,.11)))
    # hangar under the belly: a tunnel open at the front
    y0,y1,hw,z0,z1=-3.1,.3,.72,-1.72,-1.02
    p.box(H,(0,(y0+y1)/2,z0-.05),(2*hw+.3,y1-y0,.1)); p.box(H,(0,(y0+y1)/2+.1,z1+.1),(2*hw+.3,y1-y0-.2,.22))
    for s in(1,-1):
        p.box(H,(s*(hw+.1),(y0+y1)/2,(z0+z1)/2),(.18,y1-y0,z1-z0+.18)); p.box(W_,(s*(hw+.2),(y0+y1)/2+.1,(z0+z1)/2),(.04,(y1-y0)*.86,.4))
        for k in range(12): p.box(B,(s*(hw-.03),y0+.1+k*.27,z0+.02),(.02,.13,.015)); p.box(A,(s*(hw-.005),y0+.2+k*.27,z1-.16),(.012,.16,.05)); p.box(X,(s*(hw-.02),y0+.32+k*.27,(z0+z1)/2-.06),(.05,.05,.5))
        p.box(G,(s*(hw+.1),y0-.005,(z0+z1)/2),(.2,.02,z1-z0+.2))
    # the wall at the far end, with a closed cargo door
    p.box(H,(0,y1-.05,(z0+z1)/2),(2*hw+.1,.1,z1-z0+.1)); p.box(X,(0,y1-.11,z0+.27),(.72,.03,.5))
    for s in(1,-1): p.box(B,(s*.38,y1-.12,z0+.27),(.012,.02,.5)); p.box(H,(s*.17,y1-.13,z0+.27),(.3,.02,.42)); p.box(A,(s*.56,y1-.11,z1-.16),(.18,.02,.05))
    p.box(A,(0,y1-.12,z0+.565),(.5,.02,.03));
    p.box(G,(0,y0-.005,z0-.05),(2*hw+.3,.02,.11)); p.box(G,(0,y0-.005,z1+.07),(2*hw+.3,.02,.1))
    for k in range(11): p.box(D,(0,y0+.15+k*.3,z1-.02),(2*hw,.06,.06)); p.box(B,(0,y0+.15+k*.3,z0+.004),(.03,.16,.008))
    for s in(1,-1):
        for k in(0,1): p.box(X,(s*.5,-.35-k*.55,z0+.07),(.2,.3,.13)); p.box(A,(s*.5,-.51-k*.55,z0+.1),(.12,.01,.03))
    # the great ring on four blades
    c=(0,2.6,.2); p.torus(H,c,4.6,.34,.8,w=2.6,ms=32,seg=192); p.torus(D,c,4.3,.07,.795,w=9,ms=12,seg=192); p.torus(B,c,4.235,.03,.795,w=3,ms=8,seg=192)
    p.torus(G,(0,1.72,.2),4.6,.12,.8,w=1,ms=12,seg=192); p.torus(G,(0,3.48,.2),4.6,.12,.8,w=1,ms=12,seg=192)
    for i in range(220):
        a=2*math.pi*i/220; ca,sa=math.cos(a),math.sin(a)
        for yy in(2.15,2.3,2.62,2.95,3.1):
            if R.random()<.55: rr=4.6+.34*(1-((yy-2.6)/.884)**2)**.5; p.box(A,(rr*ca,yy,.2+rr*.8*sa),(.02,.05,.055),rot=(0,-a,0))
        if i%11==0: rr=4.95; p.box(X,(rr*ca,2.45,.2+rr*.8*sa),(.06,.16,.3),rot=(0,-a,0)); p.box(D,(rr*ca,2.8,.2+rr*.8*sa),(.05,.3,.12),rot=(0,-a,0))
    for a in(22,158,202,338):
        a=math.radians(a); ca,sa=math.cos(a),math.sin(a)*.8; mid=(ca*2.9,2.9,.2+sa*2.9); r=(0,-math.atan2(sa,ca),0)
        p.box(H,mid,(3.2,1.5,.13),rot=r); p.box(B,(mid[0],2.13,mid[2]),(2.6,.03,.04),rot=r); p.box(D,(mid[0],2.9,mid[2]),(2.7,.5,.15),rot=r); p.box(W_,(mid[0],3.3,mid[2]),(2.5,.24,.145),rot=r); p.box(G,(mid[0],3.66,mid[2]),(3.0,.02,.14),rot=r)
    for s in(1,-1):
        p.loft(H,[(3.6,s*1.5,-.35,.05,.05),(4.4,s*1.55,-.35,.42,.36),(7.2,s*1.6,-.3,.46,.4),(9.2,s*1.6,-.3,.34,.3)],40)
        p.cyl(G,(s*1.6,9.2,-.3),.34,.38,.16,'Y',40); p.cyl(B,(s*1.6,9.29,-.3),.3,.3,.02,'Y',40); p.loft(D,[(4.6,s*1.55,.0,.12,.06),(7,s*1.6,.09,.16,.05)],20)
        for k in range(7): p.torus(D,(s*1.6,5+k*.5,-.31),.455,.018,.88,ms=6,seg=40)
    # defence domes; the same spots are listed in game/capital.gd
    for x,y,z in TURRETS:
        sg=1 if z>0 else -1; p.cyl(G,(x,y,z),.13,.13,.05,'Z',20); p.sph(H,(x,y,z+sg*.03),.1,seg=16)
    for x,h in((.25,.9),(-.25,.6),(0,.45)): p.cyl(D,(x,2.4,1.1+h/2),.014,.006,h,'Z',6); p.sph(B,(x,2.4,1.1+h),.018,seg=8)
    p.sph(B,(0,-9.6,.02),.1,seg=16)
    finish(p,40,'carrier',.008,50)
def on_hull(y,zf,side):
    t=(y+10)/18; w,h=body(t); return (side*w*max(0,1-abs(zf)**2.2)**(1/2.2)*(0 if side==0 else 1),y,.15*math.sin(3*t)+zf*h)
TURRETS=[on_hull(-6.2,1,0),on_hull(-4.4,1,0),on_hull(-1.5,.72,1),on_hull(-1.5,.72,-1),on_hull(3.6,.72,1),on_hull(3.6,.72,-1),on_hull(-4.6,-.72,1),on_hull(-4.6,-.72,-1),on_hull(2.0,-.8,1),on_hull(2.0,-.8,-1)]
def fighter():
    p=Part('f'); H,D,G,B,X=M(hull),M(dark),M(gold),M(blue),M(greeb); A=M(warm); R=random.Random(2)
    S=[(-1.6+3*t,0,0,.36*(t**.5)*(1-t**6)**.5+.004,.2*(t**.6)*(1-t**5)**.5+.004,2.1) for t in [i/36 for i in range(37)]]
    p.loft(H,S,40); p.loft(M('canopy'),[(-.95,0,.1,.03,.02),(-.75,0,.135,.09,.07),(-.55,0,.155,.13,.1),(-.1,0,.19,.16,.1),(.2,0,.18,.11,.07),(.4,0,.17,.05,.03)],28)
    p.sweep(G,[(.075,-.86,.13),(.135,-.6,.165),(.165,-.1,.195),(.09,.33,.2)],.018,.02,mirror=True)
    p.torus(H,(0,.8,0),.85,.055,.62,w=3,ms=20,seg=96); p.torus(D,(0,.8,0),.803,.012,.617,w=9,ms=8,seg=96); p.torus(B,(0,.8,0),.79,.008,.615,w=5,ms=8,seg=96)
    p.torus(G,(0,.645,0),.85,.02,.62,ms=8,seg=96); p.torus(G,(0,.955,0),.85,.02,.62,ms=8,seg=96)
    for s in(1,-1):
        p.box(H,(s*.58,.8,0),(.5,.34,.035)); p.box(D,(s*.58,.8,0),(.4,.12,.045)); p.box(B,(s*.58,.62,0),(.4,.012,.012))
        p.cyl(G,(s*.87,.3,0),.022,.028,.8,'Y',14); p.cyl(D,(s*.87,-.08,0),.03,.03,.12,'Y',14); p.loft(H,[(.35,s*.87,0,.03,.03),(.6,s*.87,0,.075,.07),(1.0,s*.87,0,.07,.06),(1.2,s*.87,0,.02,.02)],16)
        p.loft(D,[(-.1,s*.3,-.02,.02,.02),(.05,s*.32,-.02,.055,.05),(.7,s*.27,-.01,.05,.05),(.9,s*.2,0,.02,.02)],14); p.box(A,(s*.3,-1.0+.35,.03),(.012,.09,.012))
        p.poly(H,[(.02,.75,.19),(.02,1.3,.17),(.02,1.42,.42),(.02,1.2,.42)],.03) if False else None
        for k in range(8): p.box(X,(s*R.uniform(.05,.2),.45+R.uniform(0,.6),.175-.03*(k%2)),(.03,R.uniform(.04,.12),.03))
    p.box(H,(0,1.0,.3),(.03,.4,.3),taper=(1,.55)); p.box(H,(0,1.0,-.3),(.03,.4,.3)); p.box(B,(0,1.21,.33),(.012,.012,.16))
    p.cyl(G,(0,1.36,0),.13,.17,.12,'Y',32); p.cyl(D,(0,1.41,0),.125,.15,.06,'Y',32,False); p.cyl(B,(0,1.4,0),.125,.125,.02,'Y',32)
    finish(p,4,'fighter',.004,50)
def raider(name='raider',bomber=False):
    p=Part('r'); H,D,G,B=M('raider'),M(dark),M('copper'),M(red); X=M(greeb); R=random.Random(4)
    if not bomber:
        p.loft(H,[(-1.7,0,0,.01,.01),(-1.2,0,0,.1,.06),(-.4,0,.01,.22,.14),(.5,0,.02,.27,.17),(1.1,0,0,.16,.11)],12,2.1)
        p.loft(M('canopy'),[(-.95,0,.06,.02,.02),(-.55,0,.12,.09,.06),(-.1,0,.16,.1,.05),(.15,0,.16,.02,.02)],14)
        for a0,a1 in((-52,52),(128,232)):
            p.arc(H,(0,.55,0),.95,.06,.72,a0,a1,w=3.2); p.arc(D,(0,.55,0),.9,.02,.72,a0+6,a1-6,w=6); p.arc(B,(0,.55,0),.885,.01,.72,a0+10,a1-10,w=4)
        for s in(1,-1):
            p.poly(H,[(.18,.2,0),(.92,.25,0),(.95,.85,0),(.2,.9,0)],.05,False) if s>0 else p.poly(H,[(-.18,.2,0),(-.92,.25,0),(-.95,.85,0),(-.2,.9,0)],.05)
            p.cyl(G,(s*.6,-.05,-.02),.022,.026,.8,'Y',10); p.box(B,(s*.13,-.95,.0),(.012,.2,.014)); p.cyl(D,(s*.12,1.12,0),.085,.1,.16,'Y',20); p.cyl(B,(s*.12,1.195,0),.075,.075,.02,'Y',20)
        for k in range(16): p.box(X,(R.uniform(-.2,.2),R.uniform(.1,1),.17),(.04,R.uniform(.04,.14),.05))
        finish(p,4.4,name,.005)
    else:
        p.loft(H,[(-1.5,0,0,.12,.08),(-1.1,0,0,.34,.2),(0,0,0,.46,.3),(1.2,0,0,.42,.26),(1.6,0,0,.26,.18)],14,2.6)
        p.loft(M('canopy'),[(-1.35,0,.08,.05,.03),(-1.0,0,.17,.16,.08),(-.6,0,.24,.15,.06),(-.4,0,.26,.03,.02)],14)
        for y in(-.1,.95):
            for a0,a1 in((-40,40),(140,220)):
                p.arc(H,(0,y,0),1.15,.07,.75,a0,a1,w=3); p.arc(B,(0,y,0),1.07,.012,.75,a0+8,a1-8,w=5)
        for s in(1,-1):
            p.box(H,(s*.75,.45,0),(.75,1.0,.07)); p.loft(D,[(-1.0,s*.72,-.2,.03,.03),(-.85,s*.72,-.2,.12,.12),(.7,s*.72,-.2,.12,.12),(.85,s*.72,-.2,.06,.06)],16); p.cyl(B,(s*.72,-1.0,-.2),.03,.05,.05,'Y',12)
            p.cyl(D,(s*.2,1.62,0),.12,.15,.2,'Y',20); p.cyl(B,(s*.2,1.71,0),.11,.11,.02,'Y',20)
        for k in range(40): p.box(X,(R.uniform(-.33,.33),R.uniform(-.3,1.3),.27),(.06,R.uniform(.05,.2),.09))
        finish(p,6,name,.006)
def gunship():
    p=Part('g'); H,D,G,B=M('raider'),M(dark),M('copper'),M(red); X=M(greeb); A=M(amber); R=random.Random(9)
    p.loft(H,[(-8,0,0,.05,.05),(-6.8,0,0,.5,.3),(-3,0,.05,1.15,.7),(1.5,0,.1,1.4,.85),(5,0,.05,1.2,.75),(6.8,0,0,.7,.5)],16,2.5)
    p.loft(D,[(-5.5,0,.45,.1,.06),(-2,0,.78,.4,.14),(3,0,.95,.5,.14),(5.8,0,.7,.2,.08)],12,3)
    for a0,a1 in((15,75),(105,165),(195,255),(285,345)):
        p.arc(H,(0,1.6,0),3.6,.3,.8,a0,a1,w=2.8,seg=48); p.arc(D,(0,1.6,0),3.32,.06,.8,a0+4,a1-4,w=9,seg=48); p.arc(B,(0,1.6,0),3.25,.03,.8,a0+7,a1-7,w=5,seg=48); p.arc(G,(0,.85,0),3.6,.1,.8,a0+3,a1-3,seg=48)
        a=math.radians((a0+a1)/2); ca,sa=math.cos(a),math.sin(a)*.8; p.box(H,(ca*2.3,1.7,sa*2.3),(2.4,1.1,.14),rot=(0,-math.atan2(sa,ca),0))
    for s in(1,-1):
        p.loft(H,[(-1,s*1.3,-.3,.1,.1),(0,s*1.4,-.3,.45,.4),(5,s*1.4,-.3,.5,.42),(7.4,s*1.35,-.3,.36,.32)],20); p.cyl(D,(s*1.35,7.5,-.3),.32,.4,.3,'Y',28); p.cyl(B,(s*1.35,7.66,-.3),.3,.3,.02,'Y',28)
        for i in range(60):
            y=-5.5+i*.19; 
            if R.random()<.55: p.box(A,(s*(1.02+.0*y)*max(.35,min(1.36,(y+8.5)/6.5)),y,.1),(.05,.07,.03))
        for k in range(70): y=R.uniform(-4,5); p.box(X,(s*R.uniform(.3,.8),y,.62+.06*R.random()+.02*y),(R.choice([.06,.12,.2]),R.choice([.1,.2,.35]),R.uniform(.05,.22)))
    p.cyl(G,(0,-7,0),.16,.12,1.4,'Y',16)
    for x,y,z in G_TURRETS: sg=1 if z>0 else -1; p.cyl(G,(x,y,z),.24,.24,.12,'Z',18); p.sph(H,(x,y,z+sg*.06),.18,seg=14)
    finish(p,13,'gunship',.012)
HIVE_BAY=[(3.15,-1.9,.1),(3.5,.6,.1),(3.1,3.0,.1)]
def hive():
    """theirs, and wide: a domed back of overlapping plates over six lit bays, where the drones sleep"""
    p=Part('h'); H,D,G,B,X,A=M('raider'),M(dark),M('copper'),M(red),M(greeb),M(amber); R=random.Random(88)
    p.loft(H,[(-5.4,0,0,.3,.12),(-4.4,0,.05,1.5,.55),(-2.4,0,.12,2.6,.95),(.4,0,.16,3.0,1.1),(3.2,0,.1,2.6,.95),(5.0,0,.05,1.5,.6),(5.8,0,0,.8,.35)],48,2.5)
    for k,y in enumerate([-3.6,-2.3,-1.0,.3,1.6,2.9,4.2]): # plates along the back, each over the next
        w=2.75*(1-((y-.3)/6.2)**2)**.5; h=1.12*(1-((y-.3)/6.4)**2)**.5
        p.loft(H,([(y-1.5,0,.1,w*.12,h*.12),(y-1.2,0,.12,w*.5,h*.55),(y-.7,0,.15,w*.82,h*.88)] if k==0 else [(y-.75,0,.16,w*.86,h*.98)])+[(y-.1,0,.2,w*.98,h*1.1),(y+.5,0,.22,w*1.02,h*1.17),(y+.56,0,.2,w*.9,h*1.02)],44,2.4)
        p.arc(B,(0,y+.6,.18),w*.93,.02,h*1.07/(w*.93),25,155,w=2,seg=50); p.arc(G,(0,y+.46,.22),w*1.0,.045,h*1.15/w,18,162,seg=50)
    for s in(1,-1):
        for x,y,z in HIVE_BAY: # a six-sided mouth, a lit throat, teeth round the rim
            p.cyl(H,(s*(x-.35),y,z),1.02,.86,.9,'X' ,6); p.cyl(G,(s*(x+.1),y,z),.88,.88,.06,'X',6); p.cyl(D,(s*(x+.12),y,z),.74,.74,.08,'X',6); p.cyl(B,(s*(x+.17),y,z),.56,.56,.02,'X',6); p.cyl(D,(s*(x+.19),y,z),.4,.4,.03,'X',6)
            for k in range(6):
                a=k*math.pi/3; p.box(X,(s*(x+.16),y+.8*math.cos(a),z+.8*math.sin(a)),(.3,.13,.13))
        # two long feelers in front
        p.sweep(H,[(s*1.0,-4.3,-.1),(s*1.7,-5.6,-.1),(s*1.9,-7.0,-.05),(s*1.5,-8.4,0),(s*.9,-9.2,.02)],.3,.26); p.sweep(B,[(s*1.42,-5.7,-.08),(s*1.62,-7.0,-.03),(s*1.3,-8.2,0)],.03,.08)
        for k in range(5): p.cyl(D,(s*(1.75+.12*math.sin(k)),-5.7-k*.55,-.07),.2,.2,.1,'Y',14)
        p.loft(H,[(3.0,s*1.2,-.9,.1,.1),(3.8,s*1.25,-.95,.5,.42),(6.0,s*1.2,-.8,.52,.44),(6.8,s*1.15,-.75,.4,.34)],24); p.cyl(D,(s*1.15,6.85,-.75),.36,.44,.24,'Y',28); p.cyl(B,(s*1.15,6.98,-.75),.33,.33,.02,'Y',28)
        for k in range(70):
            y=R.uniform(-4,4.6); w=2.95*(1-((y-.3)/6.4)**2)**.5
            if R.random()<.7: p.box(A,(s*w*.985,y,R.choice([-.28,-.4,.42])),(.05,R.choice([.05,.05,.12]),.03))
    p.loft(D,[(-4.4,0,-.4,.6,.1),(-2,0,-.8,1.3,.25),(2.5,0,-.82,1.4,.28),(4.6,0,-.5,.7,.12)],24,3)
    for k in range(110): y=R.uniform(-3,4); p.box(R.choice([X,D,X]),(R.uniform(-1.2,1.2),y,-.98-.08*R.random()),(R.choice([.08,.16,.3]),R.choice([.12,.24,.5]),R.uniform(.08,.26)))
    for x,y,z in HIVE_T: sg=1 if z>0 else -1; p.cyl(G,(x,y,z),.24,.24,.12,'Z',18); p.sph(H,(x,y,z+sg*.06),.18,seg=14)
    finish(p,15,'hive',.012)
HIVE_T=[(0,-3.4,1.02),(0,1.2,1.42),(0,4.0,1.06),(0,-1.4,-1.12),(0,2.6,-1.14)]
def needle():
    """theirs, and long: a gun with a ship built round it, held in three broken rings, with a great lens on its brow"""
    p=Part('n'); H,D,G,B,X,A=M('raider'),M(dark),M('copper'),M(red),M(greeb),M(amber); R=random.Random(91)
    p.loft(H,[(-11,0,0,.04,.04),(-9.5,0,0,.3,.26),(-6,0,0,.55,.48),(-1,0,.02,.8,.7),(4,0,.04,1.05,.9),(7.2,0,0,.8,.7),(8.2,0,0,.5,.45)],28,2.6)
    p.loft(D,[(-9.6,0,.2,.05,.04),(-6,0,.44,.18,.12),(1.2,0,.66,.3,.18),(3,0,.8,.1,.08)],16)
    for s in(1,-1): p.sweep(B,[(s*.2,-10,.0),(s*.5,-6.2,.02),(s*.75,-1.2,.04),(s*.96,2.8,.04)],.025,.07); p.sweep(G,[(s*.2,-9.8,-.12),(s*.52,-6.2,-.14),(s*.77,-1.2,-.18),(s*.99,3.2,-.2)],.03,.05)
    for y,rr,t0 in((-6.5,1.7,20),(-2.4,2.4,80),(3.0,3.1,140)):
        for q in range(3):
            a0=t0+q*120
            p.arc(H,(0,y,0),rr,.22,1,a0,a0+92,w=3.0,seg=48); p.arc(D,(0,y,0),rr-.2,.05,1,a0+4,a0+88,w=8,seg=48); p.arc(B,(0,y,0),rr-.24,.022,1,a0+8,a0+84,w=5,seg=48); p.arc(G,(0,y-.58,0),rr,.07,1,a0+3,a0+89,seg=48)
            a=math.radians(a0+46); c,z=math.cos(a),math.sin(a); p.box(H,(c*rr*.62,y,z*rr*.62),(rr*.78,.8,.16),rot=(0,-a,0))
    # the lens stands on a neck above the spine
    p.loft(H,[(-1.9,0,.9,.1,.1),(-1.2,0,1.2,.5,.42),(.9,0,1.25,.62,.5),(1.7,0,.95,.14,.12)],24); p.cyl(G,(0,-.1,1.98),.8,.9,.24,'Z',40); p.cyl(D,(0,-.1,2.12),.76,.76,.08,'Z',40)
    for k in range(8): a=k*math.pi/4; p.box(H,(.9*math.cos(a),-.1+.9*math.sin(a),2.2),(.18,.18,.5),rot=(0,0,a))
    for s in(1,-1):
        p.loft(H,[(4.2,s*1.3,-.3,.1,.1),(5,s*1.4,-.3,.46,.42),(8.2,s*1.35,-.3,.48,.44),(9.2,s*1.3,-.3,.34,.3)],24); p.cyl(D,(s*1.3,9.26,-.3),.3,.38,.26,'Y',28); p.cyl(B,(s*1.3,9.4,-.3),.28,.28,.02,'Y',28)
        for k in range(80):
            y=-8+k*.19
            if R.random()<.55: p.box(A,(s*max(.36,min(1.04,.52+(y+6)*.052)),y,.14+R.choice([0,.14])),(.05,.06,.025))
    for k in range(120): y=R.uniform(-7,5); w=.4+(y+7)*.04; p.box(R.choice([X,D]),(R.uniform(-w,w)*.7,y,-(.44+(y+6)*.04)-.1*R.random()),(R.choice([.07,.14,.24]),R.choice([.12,.25,.5]),R.uniform(.08,.25)))
    for x,y,z in NEEDLE_T: sg=1 if z>0 else -1; p.cyl(G,(x,y,z),.24,.24,.12,'Z',18); p.sph(H,(x,y,z+sg*.06),.18,seg=14)
    finish(p,14,'needle',.012)
NEEDLE_T=[(0,-4.4,.66),(0,4.6,1.0),(0,-4.2,-.64),(0,1.2,-.98),(0,5.4,-.94)]
FRIGATE_T=[(0,-2.6,.62),(0,.2,.82),(0,3.0,.66),(0,-1.6,-.6),(0,2.2,-.72)]
CRUISER_T=[(.95,-3.2,.42),(-.95,-3.2,.42),(0,-.6,.86),(0,2.6,.86),(0,-.2,-.8),(0,2.6,-.72)]
def frigate():
    """one of ours: a slim white ship with a tall ring and two rows of windows"""
    p=Part('f'); H,W_,D,G,X,A,B=M(hull),M(win),M(dark),M(gold),M(greeb),M(warm),M(blue); R=random.Random(52)
    prof=[(-5.6+10.2*t,0,.05*math.sin(3*t),.95*(t**.55)*(1-t**6)**.5+.015,.6*(t**.6)*(1-t**5)**.5+.015,2.3) for t in [i/48 for i in range(49)]]
    p.loft(H,prof,56); p.loft(D,[(y,0,z+h*.9,w*.24,h*.16,2.4) for (y,x,z,w,h,e) in prof[9:41]],24)
    p.loft(H,[(-1.6,0,.6,.04,.04),(-1.1,0,.72,.26,.16),(.1,0,.78,.34,.2),(1.3,0,.7,.05,.05)],28); 
    for k in range(-3,4): p.box(A,(k*.065,-1.12+.02*abs(k),.8),(.035,.03,.02))
    for zf in(.42,.25,-.15):
        for i in range(74):
            t=.14+i*.0098; w=.95*(t**.55)*(1-t**6)**.5; h=.6*(t**.6)*(1-t**5)**.5
            for s in(1,-1):
                if R.random()<.62: p.box(A,(s*w*(1-abs(zf)**2.3)**(1/2.3),-5.6+10.2*t,.05*math.sin(3*t)+zf*h),(.025,R.choice([.03,.06]),.02))
    for s in(1,-1):
        p.sweep(G,[(s*(.95*(t**.55)*(1-t**6)**.5)*.985,-5.6+10.2*t,.02) for t in [.1+.035*i for i in range(24)]],.03,.05)
        p.loft(H,[(.8,s*1.55,-.1,.05,.05),(1.3,s*1.55,-.1,.26,.24),(4.2,s*1.55,-.1,.28,.26),(5.0,s*1.55,-.1,.2,.2)],24); p.cyl(G,(s*1.55,5.05,-.1),.2,.25,.16,'Y',28); p.cyl(B,(s*1.55,5.14,-.1),.19,.19,.02,'Y',28)
        p.box(H,(s*1.05,2.6,-.06),(.9,1.5,.12)); p.box(B,(s*1.05,1.83,-.06),(.8,.02,.05)); p.box(X,(s*1.05,2.7,.04),(.5,.6,.1))
    p.torus(H,(0,1.9,.05),2.5,.2,.86,w=2.4,ms=22,seg=128); p.torus(D,(0,1.9,.05),2.325,.04,.855,w=8,ms=8,seg=128); p.torus(B,(0,1.9,.05),2.285,.018,.855,w=3,ms=8,seg=128)
    for y in(1.42,2.38): p.torus(G,(0,y,.05),2.5,.07,.86,ms=8,seg=128)
    for a in(38,142,218,322):
        a=math.radians(a); c,z=math.cos(a),.86*math.sin(a); p.box(H,(c*1.6,1.9,.05+z*1.6),(1.7,.7,.09),rot=(0,-math.atan2(z,c),0))
    for k in range(70): y=R.uniform(-2.6,3.4); p.box(R.choice([X,X,D]),(R.uniform(-.2,.2),y,.62+.06*R.random()),(R.choice([.05,.1]),R.choice([.08,.16,.3]),R.uniform(.05,.16)))
    p.cyl(G,(0,4.62,.0),.42,.52,.2,'Y',36); p.cyl(D,(0,4.7,0),.4,.45,.1,'Y',36,False); p.cyl(B,(0,4.72,0),.38,.38,.02,'Y',36)
    for x,y,z in FRIGATE_T: s=1 if z>0 else -1; p.cyl(G,(x,y,z),.2,.2,.1,'Z',18); p.sph(H,(x,y,z+s*.05),.15,seg=14); p.cyl(D,(x-.05,y-.2,z+s*.09),.02,.02,.34,'Y',8); p.cyl(D,(x+.05,y-.2,z+s*.09),.02,.02,.34,'Y',8)
    finish(p,16,'frigate',.008)
def cruiser():
    """one of theirs: a dark forked bow, stacked plates and broken rings"""
    p=Part('z'); H,D,G,B,X,A=M('raider'),M(dark),M('copper'),M(red),M(greeb),M(amber); R=random.Random(63)
    p.loft(H,[(-2.6,0,0,.5,.3),(-1.6,0,.02,1.0,.6),(1.2,0,.06,1.2,.74),(3.6,0,.04,1.0,.62),(4.8,0,0,.6,.42)],16,2.7)
    for s in(1,-1):
        p.loft(H,[(-6.0,s*.95,0,.03,.05),(-5.0,s*1.0,0,.2,.24),(-3.2,s*.95,0,.34,.36),(-1.2,s*.7,0,.42,.42),(.2,s*.6,0,.2,.2)],14,2.4); p.sweep(B,[(s*.8,-5.0,0),(s*.66,-3.4,0),(s*.5,-2.4,0)],.03,.06)
        p.loft(D,[(-4.6,s*1.0,.22,.04,.04),(-3.2,s*.95,.36,.14,.08),(-1.8,s*.8,.42,.06,.05)],10)
        p.loft(H,[(1.0,s*1.5,-.2,.08,.08),(1.8,s*1.6,-.2,.34,.3),(4.6,s*1.6,-.2,.36,.32),(5.6,s*1.55,-.2,.26,.24)],16); p.cyl(D,(s*1.55,5.66,-.2),.24,.3,.24,'Y',24); p.cyl(B,(s*1.55,5.79,-.2),.22,.22,.02,'Y',24)
        for k in range(44):
            y=-2.2+k*.15
            if R.random()<.5: p.box(A,(s*(1.21-.03*abs(y-1.2)**1.6),y,.12+R.choice([0,.18])),(.03,.05,.025))
    for y,rr in((.4,2.5),(2.9,2.1)):
        for a0,a1 in((-50,50),(130,230)):
            p.arc(H,(0,y,0),rr,.2,.8,a0,a1,w=2.8,seg=40); p.arc(B,(0,y,0),rr-.21,.02,.8,a0+8,a1-8,w=5,seg=40); p.arc(G,(0,y-.5,0),rr,.06,.8,a0+4,a1-4,seg=40)
        for s in(1,-1): p.box(H,(s*(rr+.9)*.5,y,0),(rr-.8,.8,.13)); p.box(G,(s*(rr+.9)*.5,y-.42,0),(rr-.8,.04,.06))
    p.loft(H,[(.2,0,.7,.1,.08),(.7,0,.9,.36,.26),(2.0,0,.9,.4,.28),(2.6,0,.72,.12,.1)],14,2.8); p.box(A,(0,.46,.96),(.4,.03,.05))
    for k in range(120): y=R.uniform(-1.6,4.2); p.box(R.choice([X,D]),(R.uniform(-.75,.75),y,.56+.1*R.random()),(R.choice([.07,.14,.24]),R.choice([.1,.22,.4]),R.uniform(.06,.22)))
    for x,y,z in CRUISER_T: s=1 if z>0 else -1; p.cyl(G,(x,y,z),.24,.24,.12,'Z',18); p.sph(H,(x,y,z+s*.06),.18,seg=14); p.cyl(D,(x-.06,y-.24,z+s*.1),.025,.025,.4,'Y',8); p.cyl(D,(x+.06,y-.24,z+s*.1),.025,.025,.4,'Y',8)
    finish(p,16,'cruiser',.01)
def pike():
    """a patrol fighter from far off: pale, narrow, one long spine and a ring round its middle"""
    p=Part('q'); H,D,G,B,X=M(hull),M(dark),M('copper'),M(red),M(greeb); R=random.Random(27)
    p.loft(H,[(-2.5,0,0,.015,.015),(-1.6,0,0,.1,.08),(-.5,0,.02,.19,.17),(.5,0,.03,.22,.19),(1.2,0,.01,.15,.13)],14,2.3)
    p.loft(M('canopy'),[(-1.15,0,.06,.015,.02),(-.7,0,.14,.08,.07),(-.2,0,.19,.09,.06),(.1,0,.19,.02,.02)],14)
    p.torus(H,(0,.25,0),.92,.05,w=2.6,seg=72,ms=12); p.torus(D,(0,.25,0),.86,.018,w=5,seg=72,ms=8); p.torus(B,(0,.12,0),.92,.014,seg=72,ms=6)
    for a in(0,math.pi): p.poly(H,[(.17,-.1,0),(.92,.12,0),(.92,.42,0),(.17,.7,0)] if a==0 else [(-.17,-.1,0),(-.92,.12,0),(-.92,.42,0),(-.17,.7,0)],.05,False)
    p.box(H,(0,.4,.52),(.05,.55,.72)); p.box(H,(0,.4,-.5),(.05,.45,.7))
    for s in(1,-1):
        p.loft(H,[(-1.15,s*.98,0,.02,.02),(-.6,s*.98,0,.07,.07),(.7,s*.98,0,.09,.08),(1.0,s*.98,0,.05,.05)],14); p.cyl(G,(s*.98,-1.3,0),.018,.022,.6,'Y',10)
        p.box(B,(s*1.07,.1,0),(.012,.55,.02)); p.box(D,(s*.1,.5,.2),(.06,.7,.05))
    p.cyl(D,(0,1.25,0),.13,.16,.18,'Y',24); p.cyl(B,(0,1.33,0),.115,.115,.02,'Y',24)
    for k in range(18): p.box(X,(R.uniform(-.12,.12),R.uniform(.2,1.0),.19),(.04,R.uniform(.04,.12),.04))
    finish(p,4.4,'pike',.005)
def bolt():
    """a machine that holds a door shut: a heavy drum, six arms like a hand, and one red eye"""
    p=Part('y'); H,D,G,B,X,A=M('raider'),M(dark),M('copper'),M(red),M(greeb),M(amber); R=random.Random(91)
    p.sph(B,(0,-1.55,0),.5,seg=40); p.torus(G,(0,-1.7,0),.72,.09,seg=72,ms=10); p.torus(H,(0,-1.45,0),1.0,.2,seg=72,ms=14)
    p.loft(H,[(-1.5,0,0,.95,.95),(-.9,0,0,1.35,1.35),(.9,0,0,1.45,1.45),(1.5,0,0,1.1,1.1),(3.4,0,0,.7,.7),(4.0,0,0,.42,.42)],48)
    for y in(-.7,-.1,.5): p.torus(G,(0,y,0),1.45,.05,seg=96,ms=8); p.torus(B,(0,y+.28,0),1.44,.022,seg=96,ms=6)
    for k in range(6):
        a=TAU_*k/6+math.pi/2; c,z=math.cos(a),math.sin(a)
        p.sweep(H,[(1.2*c,.6,1.2*z),(2.6*c,.9,2.6*z),(3.5*c,.1,3.5*z),(3.6*c,-1.6,3.6*z),(3.0*c,-3.2,3.0*z),(2.2*c,-4.2,2.2*z)],.34,.42,up=(c,0,z)); p.sweep(B,[(3.36*c,0,3.36*z),(3.42*c,-1.6,3.42*z),(2.84*c,-3.1,2.84*z)],.05,.07,up=(c,0,z))
        p.sweep(D,[(1.3*c,-.4,1.3*z),(2.5*c,-.2,2.5*z),(3.4*c,-1.0,3.4*z)],.1,.12,up=(c,0,z)); p.box(G,(3.62*c,-.4,3.62*z),(.5,.7,.7),rot=(0,-a,0)); p.box(X,(2.55*c,1.05,2.55*z),(.6,.5,.4),rot=(0,-a,0))
        p.cyl(D,(.55*c,4.1,.55*z),.17,.22,.5,'Y',18); p.cyl(B,(.55*c,4.36,.55*z),.15,.15,.02,'Y',18)
    for k in range(260):
        a=R.random()*TAU_; y=R.uniform(-.85,3.2); r=1.4 if y<.95 else 1.45-.32*(y-.95)
        p.box(R.choice([X,D,X,G]),(r*math.cos(a),y,r*math.sin(a)),(R.uniform(.05,.2),R.uniform(.08,.45),R.uniform(.08,.3)),rot=(0,-a,0))
    finish(p,26,'bolt',.012)
def gate():
    """a doorway for ships: a ring as wide as a town, in eight great pieces, old and still lit"""
    p=Part('u'); H,W_,D,G,X,A,B=M(hull),M(win),M(dark),M('copper'),M(greeb),M(amber),M(blue); R=random.Random(88); RR=10.0
    for k in range(8):
        a0,a1=k*45+2.5,k*45+42.5
        p.arc(H,(0,0,0),RR,.62,1,a0,a1,w=1.5,seg=28); p.arc(D,(0,0,0),RR-.55,.1,1,a0+2,a1-2,w=6,seg=28); p.arc(B,(0,0,0),RR-.67,.03,1,a0+4,a1-4,w=6,seg=28)
        for y in(-.78,.78): p.arc(G,(0,y,0),RR+.22,.08,1,a0+1,a1-1,w=1.4,seg=28)
        p.arc(H,(0,0,0),RR+.95,.26,1,a0+9,a1-9,w=1.2,seg=20)
        a=math.radians(k*45); c,z=math.cos(a),math.sin(a) # the joints
        p.box(D,(RR*c,0,RR*z),(1.5,1.5,.5),rot=(0,-a,0)); p.box(G,((RR+.9)*c,0,(RR+.9)*z),(.5,2.1,.9),rot=(0,-a,0)); p.box(H,((RR+1.5)*c,0,(RR+1.5)*z),(1.0,1.2,.6),rot=(0,-a,0))
        p.sweep(H,[((RR+1.7)*c,0,(RR+1.7)*z),((RR+3.2)*c,0,(RR+3.2)*z)],.12,.12); p.sph(A,((RR+3.35)*c,0,(RR+3.35)*z),.16,seg=18)
        for y in(-1,1): p.sweep(H,[((RR-.4)*c,y*.75,(RR-.4)*z),((RR+.1)*c,y*1.5,(RR+.1)*z),((RR+1.5)*c,y*1.1,(RR+1.5)*z)],.14,.2)
    for k in range(430): # windows and boxes along the outside
        a=R.random()*TAU_
        if abs((math.degrees(a)+22.5)%45-22.5)<5: continue
        y=R.uniform(-.7,.7); r=RR+.62+.0*y; kind=R.random()
        p.box(A if kind<.5 else R.choice([X,H,D,W_]),(r*math.cos(a),y,r*math.sin(a)),(.05,.12,.06) if kind<.5 else (R.uniform(.06,.22),R.uniform(.1,.5),R.uniform(.1,.4)),rot=(0,-a,0))
    for k in range(3): # a keeper's house, built on later
        p.box([H,D,H][k],(RR*math.cos(1.2)*1.09,-.4+k*.45,RR*math.sin(1.2)*1.09),(1.0,.4,.8+.2*k),rot=(0,-1.2,0))
    finish(p,30,'gate',.012)
def mine():
    """an old sleeping thing: a ball in a cage of spikes, with one tired light band"""
    p=Part('m'); H,D,G,B,X=M('raider'),M(dark),M('copper'),M(red),M(greeb); R=random.Random(6)
    p.sph(H,(0,0,0),.8,seg=36); p.torus(B,(0,0,0),.81,.03,seg=64,ms=8); p.torus(G,(0,.16,0),.79,.05,seg=64,ms=8); p.torus(G,(0,-.16,0),.79,.05,seg=64,ms=8)
    for k in range(14):
        z=1-2*(k+.5)/14; a=k*2.39996; r=(1-z*z)**.5; d=(r*math.cos(a),z,r*math.sin(a))
        if abs(z)<.2: continue
        p.sweep(D,[tuple(c*.74 for c in d),tuple(c*1.12 for c in d)],.09,.09); p.sweep(G,[tuple(c*1.1 for c in d),tuple(c*1.36 for c in d)],.035,.035)
    for k in range(30):
        a=R.random()*TAU_; z=R.uniform(-.7,.7); r=(.64-z*z)**.5 if z*z<.64 else 0; p.box(X,(r*math.cos(a),z,r*math.sin(a)),(.12,.1,.12))
    finish(p,4.6,'mine',.01)
def drifter():
    """something that lives out here: wide slow wings, a long tail, ribbons behind. The shader moves it."""
    p=Part('w'); b=p.bm(M('skin')); W,NS,NC=6.4,72,26
    def at(s,c,up):
        a=abs(s); lead=-3.2+4.6*a**1.35-.55*math.exp(-(a*7)**2); cord=5.2*(1-a**1.25)**.8+.12
        fat=1.05*math.exp(-(a*3.1)**2)+.34*(1-a)**1.1+.012
        prof=(c**.52)*(1-c)**.95*2.05
        z=fat*prof*(1.0 if up else -.62)+.55*a**2.2
        return (s*W,lead+cord*c,z)
    grid={}
    for up in(True,False):
        for i in range(NS+1):
            for j in range(NC+1):
                edge=j in(0,NC) or i in(0,NS); k=(i,j,up or edge)
                if k not in grid: grid[k]=b.verts.new(at(-1+2*i/NS,(j/NC)**1.4,True if edge else up))
    for up in(True,False):
        for i in range(NS):
            for j in range(NC):
                q=[grid[(x,y,up or y in(0,NC) or x in(0,NS))] for x,y in((i,j),(i+1,j),(i+1,j+1),(i,j+1))]
                try: b.faces.new(q if up else q[::-1])
                except ValueError: pass
    p.loft(M('skin'),[(1.2+k*.42,0,.02,.34*(1-k/26)**1.3+.012,.2*(1-k/26)**1.2+.01) for k in range(26)],12)
    for s in(1,-1): # two soft horns, eyes, and ribbons
        p.sweep(M('skin'),[(s*.75,-2.5,.05),(s*.95,-3.3,-.1),(s*.8,-4.0,-.3),(s*.55,-4.3,-.45)],.16,.09); p.sph(M(warm),(s*.98,-2.45,.16),.075,seg=16)
        for k in range(4):
            x=s*(1.1+k*.95); y=1.35+k*.1
            p.sweep(M('ribbon'),[(x,y+j*.55,-.08-.05*j+.12*k) for j in range(11)],.075,.012)
    finish(p,15,'drifter',0,80)
def jelly():
    """a small lamp that swims: a bell and long threads"""
    p=Part('j'); m=M('bell')
    p.loft(m,[(-1.0+1.25*k/18,0,0,(1-(1-k/18)**2.4)**.5*1.0+.004,(1-(1-k/18)**2.4)**.5*1.0+.004) for k in range(19)],28)
    p.sph(M('heart'),(0,-.35,0),.3,seg=16)
    for k in range(9):
        a=TAU_*k/9; r=.86 if k%3 else .4; p.sweep(M('ribbon'),[(r*math.cos(a)*(1-j*.03),.1+j*.42,r*math.sin(a)*(1-j*.03)) for j in range(10)],.05,.02)
    finish(p,6,'jelly',0,80)
def _wing(b,root,W,sweep,cord,fat,NS=40,NC=16,dip=.55,side=1,lift=0.):
    """one soft wing, closed at the edge. root: (x,y,z) where it leaves the body"""
    def at(s,c,up):
        lead=root[1]+sweep*s**1.3; k=cord*(1-s**1.6)**.7+.06; prof=(c**.5)*(1-c)**.9*2.0
        return (side*(root[0]+s*W),lead+k*c,root[2]+fat*(1-s)**.8*prof*(1. if up else -.7)+dip*s**2+lift*s)
    g={}
    for up in(True,False):
        for i in range(NS+1):
            for j in range(NC+1):
                e=j in(0,NC) or i==NS; k=(i,j,up or e)
                if k not in g: g[k]=b.verts.new(at(i/NS,(j/NC)**1.3,True if e else up))
    for up in(True,False):
        for i in range(NS):
            for j in range(NC):
                q=[]
                for x,y in((i,j),(i+1,j),(i+1,j+1),(i,j+1)):
                    v=g[(x,y,up or y in(0,NC) or x==NS)]
                    if v not in q: q.append(v)
                try: b.faces.new(q if up else q[::-1])
                except ValueError: pass
def elder():
    """the largest thing that lives out here: a long back, three pairs of wings, and old metal grown into its skin"""
    p=Part('e'); m=M('skin'); b=p.bm(m); R=random.Random(12)
    prof=[(-8.2,.05,.04,-.1),(-8.0,.7,.42,-.1),(-7.4,1.25,.78,-.05),(-6.2,1.75,1.12,.05),(-4.4,2.05,1.42,.15),(-2,2.15,1.6,.2),(.6,1.95,1.5,.18),(3.2,1.5,1.2,.1),(6,.95,.82,0),(8.6,.5,.48,-.05),(11,.24,.26,-.05),(12.4,.12,.12,0)]
    secs=[]
    for i in range(len(prof)-1):
        for k in range(5):
            t=k/5; u=t*t*(3-2*t); a,c=prof[i],prof[i+1]; secs.append((a[0]+(c[0]-a[0])*t,0,a[3]+(c[3]-a[3])*u,a[1]+(c[1]-a[1])*u,a[2]+(c[2]-a[2])*u))
    p.loft(m,secs,56,2.2)
    for s in(1,-1):
        _wing(b,(1.5,-4.4,.1),5.5,3.4,4.0,.55,side=s); _wing(b,(1.3,.9,.05),3.3,2.6,2.5,.36,side=s,dip=.35); _wing(b,(.6,4.8,0),2.0,1.9,1.6,.22,side=s,dip=.2); _wing(b,(.05,10.6,0),3.0,2.4,1.9,.16,side=s,dip=-.2)
        for k in range(3): p.sph(M(warm),(s*(1.33+k*.24),-6.9+k*.62,.42+k*.06),.1-.02*k,seg=18) # eyes
        for k in range(6): p.sweep(M('ribbon'),[(s*(.35+k*.27),-6.6+j*.75+k*.25,-.95-.12*j+.018*j*j-.1*k) for j in range(12)],.1,.02)
        for k in range(4): p.sweep(M('ribbon'),[(s*(2.8+k*1.05),-1.0+k*.8+j*.5,.15+.1*k) for j in range(10)],.1,.018)
    p.sweep(m,[(0,y,z) for y,z in((-3.6,1.6),(-2.6,2.1),(-1.4,2.35),(-.4,2.3),(.6,1.95),(1.4,1.6))],.12,.5) # a low fin
    for k in range(11): p.sweep(m,[(x,-7.3+1.0*abs(x)*.12+k*.0,-.72-.05*k) for x in(-1.0+k*.05,0,1.0-k*.05)],.05,.03)
    for k in range(120): # what has grown on, or been carried off
        y=R.uniform(-5.5,3.5); i=min(range(len(secs)),key=lambda q:abs(secs[q][0]-y)); _,_,z,w,h=secs[i]; a=R.uniform(.35,2.8)
        q=(w*.99*math.cos(a),y,z+h*.99*math.sin(a)); p.sph(M('barnacle'),q,R.uniform(.03,.12),seg=8)
    for x,y in((.55,-3.2),(-.8,-1.2),(.3,1.6)):
        i=min(range(len(secs)),key=lambda q:abs(secs[q][0]-y)); _,_,z,w,h=secs[i]; zz=z+h*(1-(abs(x)/w)**2.2)**(1/2.2)
        p.cyl(M('copper'),(x,y,zz+.05),.1,.13,.26,'Z',16); p.sph(M(warm),(x,y,zz+.24),.07,seg=14) # old lamps
    finish(p,13.7,'elder',0,80)
def skate():
    """a small hunter of the high clouds: all edge, a whip of a tail and two hot eyes"""
    p=Part('s'); m=M('skin'); b=p.bm(m)
    p.loft(m,[(-1.5,0,0,.03,.02),(-1.2,0,0,.2,.11),(-.5,0,.03,.34,.2),(.4,0,.02,.26,.16),(1.1,0,0,.1,.08),(2.0,0,0,.035,.03),(3.4,0,0,.01,.01)],20)
    for s in(1,-1):
        _wing(b,(.15,-1.15,0),2.05,1.7,1.9,.13,NS=26,NC=12,side=s,dip=.28); p.sph(M(red),(s*.17,-1.12,.09),.045,seg=12)
        p.sweep(m,[(s*.16,-1.35,0),(s*.3,-1.85,-.05),(s*.2,-2.15,-.1)],.05,.03); p.sweep(M('ribbon'),[(s*.12,1.0+j*.28,0) for j in range(8)],.05,.012)
    finish(p,5.0,'skate',0,80)
def crane():
    """a very large bird: a long neck, wings that end in fingers, a fan of a tail and thin legs behind"""
    p=Part('c'); m=M('skin'); b=p.bm(m)
    p.loft(m,[(-1.5,0,.04,.1,.12),(-1.1,0,.03,.3,.3),(-.4,0,0,.5,.48),(.4,0,0,.46,.42),(1.1,0,.03,.26,.22),(1.7,0,.06,.1,.08)],24)
    neck=[(0,-1.2,.05),(0,-1.9,.24),(0,-2.6,.24),(0,-3.3,.1),(0,-3.9,.12),(0,-4.3,.24)]
    for i in range(len(neck)-1): p.sweep(m,[neck[i],tuple((a+c)/2 for a,c in zip(neck[i],neck[i+1])),neck[i+1]],.25-.03*i,.26-.03*i)
    p.loft(m,[(-4.95,0,.2,.06,.05),(-4.75,0,.23,.15,.13),(-4.45,0,.26,.18,.17),(-4.15,0,.22,.12,.12)],18)
    p.loft(M('copper'),[(-6.1,0,.06,.012,.012),(-5.5,0,.13,.045,.045),(-4.85,0,.2,.075,.075)],12)
    for s in(1,-1):
        p.sph(M(warm),(s*.15,-4.56,.31),.045,seg=12)
        _wing(b,(.25,-1.15,.12),4.2,.35,1.75,.2,NS=34,NC=14,side=s,dip=.5,lift=.12)
        for k in range(8): # the fingers of the wing
            t=k/7; x0=2.5+1.75*t; _wing(b,(x0,-.72+.42*(1-t),.32+.2*t),1.3+.75*t,.55-1.05*t+.95*(1-t),.34,.03,NS=12,NC=6,side=s,dip=.16)
        for k in range(9): # and the shorter feathers behind it
            t=k/8; p.sweep(M('ribbon'),[(s*(.6+2.3*t),.3-.25*t+j*.2,.1+.12*t-.01*j) for j in range(5)],.12,.014)
        p.sweep(m,[(s*.16,1.1,-.14),(s*.17,2.3,-.2),(s*.15,3.6,-.14),(s*.15,4.2,-.1)],.035,.035)
        for k in range(3): p.sweep(m,[(s*.15,4.1,-.1),(s*(.15+(k-1)*.12),4.6,-.12)],.022,.022)
    for k in range(9):
        a=(k-4)*.13; p.sweep(M('ribbon'),[(math.sin(a)*(1.3+j*.32),1.3+math.cos(a)*j*.32,.06-abs(a)*.1) for j in range(6)],.15,.014)
    finish(p,15.5,'crane',0,80)
def mill():
    """a barge full of saws: a long shed, chimneys, arms that hold the discs, and cages at the back"""
    p=Part('m'); H,W_,D,G,X,A,B=M('raider'),M(win),M(dark),M('copper'),M(greeb),M(amber),M(red); R=random.Random(5)
    p.loft(H,[(-7.6,0,-.1,.5,.2),(-7.0,0,0,1.25,.62),(-4.5,0,0,1.6,.9),(3.6,0,0,1.6,.95),(5.6,0,0,1.3,.8),(6.4,0,0,.9,.55)],40,5.5)
    p.loft(D,[(-7.3,0,-.75,.4,.1),(-6.4,0,-.95,.8,.3),(4.5,0,-.95,.8,.32),(5.6,0,-.7,.3,.1)],24,4)
    p.box(H,(0,1.6,1.25),(1.9,5.2,.7)); p.box(D,(0,1.6,1.66),(1.5,5.0,.14)); p.box(H,(0,3.4,1.95),(1.2,1.2,.7)); p.box(B,(0,2.78,2.02),(1.0,.03,.16))
    for k in range(5): p.box(H,(0,-.6+k*1.05,1.78),(1.96,.14,.14)); p.box(G,(0,-.6+k*1.05,1.87),(1.96,.05,.04))
    for s in(1,-1):
        for k in range(3): p.cyl(H,(s*.62,.1+k*1.1,2.3),.17,.21,1.5,'Z',20); p.cyl(G,(s*.62,.1+k*1.1,3.0),.22,.22,.14,'Z',20); p.cyl(A,(s*.62,.1+k*1.1,3.08),.14,.14,.03,'Z',16)
        # arms for the saws
        p.sweep(H,[(s*1.4,-3.0,.2),(s*2.6,-3.8,.5),(s*3.5,-4.4,.3)],.3,.24); p.sweep(H,[(s*1.4,-1.0,-.2),(s*2.6,-2.6,-.3),(s*3.5,-4.2,.1)],.18,.16); p.cyl(G,(s*3.55,-4.4,.3),.4,.4,.5,'X',24)
        for k in range(26):
            for z in(-.45,-.1,.3):
                if R.random()<.55: p.box(A,(s*1.6,-4.2+k*.3,z),(.05,.14,.07))
        for k in range(3): # cages
            y=3.0+k*1.15; p.box(D,(s*2.15,y,-.42),(.9,1.0,.08)); p.box(D,(s*2.15,y,.62),(.9,1.0,.08))
            for i in range(5): p.box(G,(s*2.58,y-.44+i*.22,.1),(.03,.03,1.0))
            for i in range(4): p.box(G,(s*(1.75+i*.24),y-.48,.1),(.03,.03,1.0))
        engine(p,s*.62,6.55,0,.42); p.box(B,(s*1.62,-1,.62),(.03,8.5,.05))
    for k in range(7): p.cyl(X,(-.75+k*.25,-3.9,1.05+.12*(k%2)),.13,.14,3.6,'Y',14)
    p.box(H,(0,-6.2,.95),(.5,.9,.9)); p.cyl(G,(0,-6.6,1.5),.36,.36,.42,'X',24)
    for k in range(240):
        y=R.uniform(-6,5.4); s=R.choice([1,-1]); p.box(R.choice([X,D]),(s*R.uniform(.98,1.45),y,.93),(R.choice([.08,.16,.3]),R.choice([.1,.24,.5]),R.uniform(.04,.2)))
        p.box(X,(s*1.6,y,R.uniform(-.6,.6)),(.06,R.choice([.1,.2,.4]),R.choice([.06,.12])))
    finish(p,14,'mill',.014)
def house():
    """an office that flies: a block of drawers under a steep roof, four tanks of water at its corners, and one large mouth"""
    p=Part('h'); H,W_,D,G,X,A,B,S=M('paint_2e4a44'),M(win),M(dark),M(gold),M(greeb),M(amber),M(blue),M('stone'); R=random.Random(9)
    p.box(H,(0,0,0),(3.0,10.0,3.0)); p.box(D,(0,0,-1.62),(3.3,10.3,.26)); p.box(S,(0,0,1.58),(3.36,10.36,.2)); p.box(G,(0,0,1.44),(3.2,10.2,.07))
    for k in range(6): p.box(D,(0,0,1.76+k*.17),(3.0-k*.46,9.9-k*.34,.18)) # a stepped roof
    p.box(S,(0,.4,3.0),(.9,1.5,1.2)); p.box(D,(0,.4,3.66),(1.05,1.66,.12)); p.cyl(G,(0,.4,3.98),.05,.09,.6,'Z',12)
    for s in(1,-1): p.cyl(S,(s*.47,.4,3.05),.42,.42,.06,'X',36); p.cyl(D,(s*.5,.4,3.05),.36,.36,.05,'X',36); p.box(A,(s*.535,.4,3.17),(.02,.035,.26)); p.box(A,(s*.535,.31,3.05),(.02,.2,.035)) # the clock stands at a quarter past nothing
    for s in(1,-1): # drawers, all the way along, with a light behind some of the labels
        for i in range(12):
            for j in range(4):
                y=-4.4+i*.8; z=-1.08+j*.7; out=.16 if R.random()<.12 else 0
                p.box(H if (i+j)%5 else S,(s*(1.52+out/2),y,z),(.12+out,.72,.62)); p.box(G,(s*(1.62+out),y,z-.1),(.07,.26,.045)); p.box(A if R.random()<.55 else D,(s*(1.59+out),y,z+.14),(.03,.3,.1))
        p.box(G,(s*1.56,0,-1.46),(.16,10.1,.08))
    for x in(-1.05,-.35,.35,1.05): # pillars at the back, where nobody ever came in
        p.cyl(S,(x,5.2,-.1),.16,.18,2.9,'Z',24); p.box(S,(x,5.2,1.36),(.44,.44,.12)); p.box(S,(x,5.2,-1.5),(.46,.46,.14))
    p.box(D,(0,5.03,-.2),(1.9,.06,2.3)); p.box(A,(0,5.07,.72),(1.2,.03,.16))
    p.cyl(D,(0,-5.3,-.25),.95,1.25,1.0,'Y',48) # the mouth
    for r,y in((1.3,-5.75),(1.75,-6.35),(2.05,-6.75)): p.torus(G,(0,y,-.25),r,.09,axis='Y',seg=64,ms=10)
    for a in range(16): c,z=math.cos(a*TAU_/16),math.sin(a*TAU_/16); p.sweep(S,[(1.2*c,-5.6,-.25+1.2*z),(1.72*c,-6.3,-.25+1.72*z),(2.04*c,-6.8,-.25+2.04*z)],.22,.05)
    p.cyl(B,(0,-5.86,-.25),.9,.9,.04,'Y',40)
    for s in(1,-1):
        for t in(1,-1):
            y=t*3.3; x=s*3.15
            p.cyl(M('drop'),(x,y,0),.93,.93,2.5,'Z',44)
            for z in(-1.34,1.34): p.cyl(H,(x,y,z),1.08,1.08,.3,'Z',44); p.cyl(G,(x,y,z*1.13),.98,.98,.06,'Z',44)
            p.sph(H,(x,y,1.42),.95,(1,1,.42),32); p.sph(H,(x,y,-1.42),.95,(1,1,.42),32)
            for a in range(8): c,q=math.cos(a*TAU_/8+.2),math.sin(a*TAU_/8+.2); p.box(D,(x+.99*c,y+.99*q,0),(.1,.1,2.6))
            for z in(-.55,.55): p.torus(D,(x,y,z),1.0,.05,axis='Z',seg=44,ms=8)
            for z in(-.9,.9): p.box(D,(s*1.95,y,z),(1.1,.3,.24))
            p.sweep(G,[(s*2.0,y-t*.5,-.2),(s*1.7,y-t*1.2,-1.2),(s*.7,-2.6 if t<0 else 1.6,-1.95),(0,-4.7,-1.5)],.16,.16)
    p.box(X,(0,-1,-1.9),(1.7,6.5,.3))
    for (x,y) in((.9,-2.9),(-.9,-2.9),(0,3.2)): p.box(D,(x,y,2.35),(.7,.7,.5)) # where the guns stand
    for y in(-1.6,2.4): p.box(D,(0,y,-2.12),(.7,.7,.3))
    for s in(1,-1): engine(p,s*.8,5.6,-.95,.36)
    for k in range(150): p.box(R.choice([X,D]),(R.uniform(-1.3,1.3),R.uniform(-4.9,4.9),-1.78),(R.choice([.1,.2,.4]),R.choice([.1,.3,.6]),R.uniform(.05,.2)))
    # a very large hammer for a sign, on an arm over the front
    p.sweep(G,[(0,-4.6,2.0),(0,-5.3,2.7),(0,-6.1,2.8)],.12,.12); p.cyl(S,(0,-6.1,2.35),.36,.36,1.15,'X',28); p.cyl(G,(.5,-6.1,2.35),.385,.385,.09,'X',28); p.cyl(G,(-.5,-6.1,2.35),.385,.385,.09,'X',28); p.cyl(S,(0,-6.1,1.6),.09,.12,1.1,'Z',18)
    finish(p,14,'house',.014)
def saw():
    """one disc with teeth, standing across the way it flies"""
    p=Part('s'); D,G=M('copper'),M(dark); n=36; b=p.bm(D); rim=[]
    for side in(-.05,.05):
        c=b.verts.new((side,0,0)); vs=[]
        for k in range(n*2): a=TAU_*k/(n*2)+(.05 if k%2 else 0); r=1.0 if k%2 else .86; vs.append(b.verts.new((side*(.5 if k%2 else 1),r*math.cos(a),r*math.sin(a))))
        for k in range(n*2): b.faces.new((c,vs[k],vs[(k+1)%(n*2)]))
        rim.append(vs)
    for k in range(n*2): b.faces.new((rim[0][k],rim[1][k],rim[1][(k+1)%(n*2)],rim[0][(k+1)%(n*2)]))
    p.cyl(G,(0,0,0),.2,.2,.24,'X',28)
    for k in range(6): a=k*TAU_/6; p.cyl(G,(0,.5*math.cos(a),.5*math.sin(a)),.1,.1,.115,'X',18)
    finish(p,1,'saw',0,30)
def doorstop():
    """an old machine made to stop large things: a great hammer on six springs, and engines to push it"""
    p=Part('k'); H,D,G,X,B,A=M('raider'),M(dark),M('copper'),M(greeb),M(red),M(amber); R=random.Random(31)
    ring=lambda r,k,n=6,o=0: (r*math.cos(TAU_*k/n+o),r*math.sin(TAU_*k/n+o))
    # the shaft it runs on
    p.cyl(G,(0,-2.4,0),.95,.95,4.6,'Y',40)
    for k in range(9): p.torus(D,(0,-4.1+k*.42,0),.98,.06,seg=56,ms=8)
    for k in range(6): # springs, each round its own rod
        x,z=ring(2.35,k); p.cyl(D,(x,-2.5,z),.16,.16,3.9,'Y',16)
        p.sweep(H,[(x+.46*math.cos(t*.5),-4.15+t*.0535,z+.46*math.sin(t*.5)) for t in range(0,64)],.12,.12); p.cyl(G,(x,-.6,z),.62,.7,.3,'Y',28); p.cyl(G,(x,-4.2,z),.66,.6,.2,'Y',28)
    # the body behind it
    p.loft(H,[(-.55,0,0,2.75,2.75),(-.1,0,0,3.0,3.0),(.5,0,0,2.7,2.6),(1.0,0,0,2.0,1.85),(3.6,0,0,1.85,1.6),(5.0,0,0,1.6,1.35),(5.9,0,0,1.0,.85)],48,3.2)
    p.torus(G,(0,.2,0),2.86,.09,seg=120,ms=8); p.torus(B,(0,-.32,0),2.9,.03,seg=120,ms=6)
    for k in range(5): p.torus(D,(0,1.5+k*.62,0),1.92-k*.045,.05,.87,seg=96,ms=8,w=1.3)
    for s in(1,-1):
        p.sweep(H,[(s*1.7,1.7,0),(s*3.0,2.6,0),(s*3.7,4.4,0)],.24,.8); p.loft(H,[(3.2,s*3.8,0,.12,.12),(3.7,s*3.8,0,.5,.62),(5.4,s*3.8,0,.52,.66),(6.0,s*3.8,0,.4,.5)],24,2.6)
        for z in(.27,-.27): engine(p,s*3.8,6.05,z,.24)
        p.box(A,(s*4.32,4.6,0),(.03,1.2,.06)); engine(p,s*.52,5.95,.2,.36); engine(p,s*.52,5.95,-.42,.22)
        p.box(D,(0,2.4,s*1.72),(.9,1.7,.24)); p.box(G,(0,2.4,s*1.86),(.6,1.4,.08))
        for j in range(6): p.box(A if j%2 else D,(0,1.86+j*.22,s*1.92),(.62,.09,.03))
    for k in range(320):
        a=R.random()*TAU_; y=R.uniform(1.1,4.7); w=2.0-.1*(y-1); p.box(R.choice([X,D,H]),(w*math.cos(a)*.93,y,w*math.sin(a)*.8),(R.uniform(.06,.2),R.choice([.1,.2,.4]),R.uniform(.06,.2)),rot=(0,-a,0))
    for k in range(120): a=R.random()*TAU_; r=R.uniform(1.2,2.7); p.box(X,(r*math.cos(a),.62+.1*R.random(),r*math.sin(a)),(R.uniform(.08,.3),R.uniform(.1,.3),R.uniform(.08,.3)),rot=(0,-a,0))
    finish(p,14,'doorstop',.014)
def hammer():
    """the head of the doorstop, a piece of its own so that it can move: a thick six sided plate with rings let into its face"""
    p=Part('k'); H,D,G,X,B,A=M('raider'),M(dark),M('copper'),M(greeb),M(red),M(amber)
    ring=lambda r,k,n=6,o=0: (r*math.cos(TAU_*k/n+o),r*math.sin(TAU_*k/n+o))
    p.cyl(H,(0,-5.9,0),3.3,3.75,.7,'Y',6); p.cyl(H,(0,-5.1,0),3.75,3.55,.95,'Y',6); p.cyl(D,(0,-4.45,0),3.3,2.2,.4,'Y',6); p.cyl(D,(0,-6.27,0),2.95,2.95,.08,'Y',6)
    for r in(.9,1.75,2.55): p.torus(G,(0,-6.32,0),r,.075,seg=96,ms=8); p.torus(B,(0,-6.33,0),r-.17,.035,seg=96,ms=6)
    p.cyl(G,(0,-6.4,0),.5,.62,.3,'Y',6); p.cyl(B,(0,-6.56,0),.3,.3,.03,'Y',24)
    for k in range(6):
        x,z=ring(3.72,k,6,math.pi/6); a=TAU_*k/6+math.pi/6
        p.box(G,(x*.89,-5.1,z*.89),(.16,.8,2.2),rot=(0,-a,0)); p.box(A,(x*.9,-5.1,z*.9),(.16,.05,1.9),rot=(0,-a,0))
        for j in range(-3,4): p.box(X,(x*.875-math.sin(a)*j*.42,-5.72,z*.875+math.cos(a)*j*.42),(.1,.2,.16),rot=(0,-a,0))
    finish(p,14,'hammer',.014)
def icehome():
    """a mountain of ice that people have lived in for a very long time: windows, a harbour, and old engines at the back"""
    from mathutils import noise as nz
    p=Part('i'); H,D,G,A,X,B=M(hull),M(dark),M('copper'),M(warm),M(greeb),M(blue); R=random.Random(77)
    def skin(d):
        q=d*1.05+Vector((31,4,9)); f=1.0+.42*nz.noise(q)+.24*abs(nz.noise(q*2.2))-.20*abs(nz.noise(q*4.1))+.055*nz.noise(q*10)+.02*nz.noise(q*24)
        return Vector((d.x*.86,d.y*1.3,d.z*.74))*f
    b=bmesh.new(); bmesh.ops.create_icosphere(b,subdivisions=7,radius=1)
    for v in b.verts: v.co=skin(v.co.normalized())
    p.b['ice']=(b,M('ice'))
    def stand(d):
        d=d.normalized(); at=skin(d); e=.01; u=d.cross(Vector((0,0,1))).normalized(); w=d.cross(u); n=(skin((d+u*e).normalized())-at).cross(skin((d+w*e).normalized())-at).normalized()
        return at,(n if n.dot(d)>0 else -n)
    def put(m,at,n,dims,up=0.): p.box(m,at+n*up,dims,rot=n.to_track_quat('Z','Y').to_euler())
    # streets of windows, in ragged rows
    for k in range(46):
        d=Vector((R.uniform(-1,1),R.uniform(-1,.6),R.uniform(-.8,.9))).normalized(); u=d.cross(Vector((R.uniform(-.3,.3),R.uniform(-.3,.3),1))).normalized()
        for j in range(R.randint(9,30)):
            for row in range(R.randint(1,4)):
                if R.random()<.3: continue
                at,n=stand(d+u*(j*.0135)+d.cross(u)*(row*.017)); put(D,at,n,(.0095,.0095,.01),-.001); put(A,at,n,(.0062,.0066,.004),.0045)
    # houses that stick out
    for k in range(150):
        d=Vector((R.uniform(-1,1),R.uniform(-1,.7),R.uniform(-.6,.9))).normalized(); at,n=stand(d); h=R.uniform(.02,.055); w=R.uniform(.018,.034); put(R.choice([H,H,X,G]),at,n,(w,w,h),h*.35); put(D,at,n,(w*1.12,w*1.12,.006),h*.86); put(A,at,n,(w*1.03,w*.4,.007),h*.62); put(A,at,n,(w*.4,w*1.03,.007),h*.42)
    # masts with a lantern on each
    for k in range(22):
        d=Vector((R.uniform(-1,1),R.uniform(-1,.8),R.uniform(-.3,1))).normalized(); at,n=stand(d); h=R.uniform(.08,.17); put(D,at,n,(.005,.005,h),h*.45); p.sph(A,at+n*h*.97,.0105,seg=14)
    # the harbour at the front, with a round mouth
    at,n=stand(Vector((.12,-1,.05))); f=n
    m4=n.to_track_quat('Y','Z').to_matrix()
    for r,t,m in((.2,.026,G),(.172,.008,A),(.15,.014,D)):
        for j in range(72):
            a=TAU_*j/72; q=m4@Vector((r*math.cos(a),0,r*math.sin(a))); p.sph(m,at+n*.03+q,t,seg=8) if m!=G else p.box(m,at+n*.01+q,(.022,.022,.06),rot=n.to_track_quat('Z','Y').to_euler())
    p.b.setdefault('dark',(bmesh.new(),D)); p.sph(D,at-n*.03,.15,sc=(1,.5,1),seg=32)
    # old engines, half sunk in the ice
    for k in range(7):
        a=TAU_*k/6; r=0 if k==6 else .26; q=skin(Vector((r*math.cos(a)*1.1,1,r*math.sin(a)*1.1)).normalized()); y=q.y+.03
        p.cyl(D,(q.x,y-.05,q.z),.07,.09,.2,'Y',32); p.torus(G,(q.x,y+.05,q.z),.092,.012,seg=48,ms=8); p.cyl(B,(q.x,y+.03,q.z),.06,.06,.01,'Y',28)
    finish(p,400,'icehome',0,70)
def harvester():
    """gathers gas from the clouds: a barge under a striped bag, with four long mouths hanging down"""
    p=Part('h'); H,D,G,B,X,A,W_=M(hull),M(dark),M('copper'),M(blue),M(greeb),M(warm),M(win); R=random.Random(52)
    p.loft(H,[(-3.0,0,1.75,.06,.05),(-2.7,0,1.75,.55,.42),(-1.8,0,1.78,.98,.74),(-.4,0,1.8,1.16,.86),(1.0,0,1.78,1.05,.78),(2.2,0,1.75,.62,.46),(2.8,0,1.75,.12,.1)],40)
    for y,r in((-2.2,.83),(-1.2,1.1),(-.2,1.17),(.8,1.09),(1.7,.84)): p.torus(G,(0,y,1.78),r*1.0,.045,seg=64,ms=8)
    p.loft(H,[(-2.5,0,0,.08,.1),(-2.2,0,0,.42,.3),(-1.2,0,0,.62,.36),(1.4,0,0,.62,.36),(2.0,0,0,.5,.3),(2.3,0,0,.3,.2)],28,3)
    p.loft(M('canopy'),[(-2.4,0,.12,.05,.03),(-2.2,0,.24,.26,.12),(-1.8,0,.34,.3,.12),(-1.6,0,.4,.05,.02)],24)
    for s in(1,-1):
        for y in(-1.6,-.4,.8,1.7): p.sweep(D,[(s*.5,y,.2),(s*.62,y,.7),(s*.7,y,1.15)],.03,.03)
        for y in(-1.0,.9):
            p.sweep(G,[(s*.5,y,-.1),(s*.95,y,-.35),(s*1.05,y,-.9),(s*1.05,y,-1.5)],.13,.13); p.cyl(H,(s*1.05,y,-1.85),.42,.15,.7,'Z',32); p.torus(B,(s*1.05,y,-2.2),.42,.02,axis='Z',seg=48,ms=6); p.torus(G,(s*1.05,y,-1.6),.24,.03,axis='Z',seg=40,ms=6)
        for k in range(12):
            if R.random()<.75: p.box(A,(s*.625,-1.6+k*.27,.08),(.02,.1,.07))
        engine(p,s*.3,2.3,0,.15); p.box(W_,(s*.3,.3,.42),(.3,1.4,.2))
    for k in range(40): p.box(R.choice([X,D,G]),(R.uniform(-.5,.5),R.uniform(-1.4,1.9),.36),(R.uniform(.05,.2),R.uniform(.05,.3),R.uniform(.05,.18)))
    finish(p,6.5,'harvester',.006,50)
def perch():
    """a town that floats: three decks of small houses under five great bags of gas"""
    p=Part('t'); H,D,G,B,X,A,W_=M(hull),M(dark),M('copper'),M(blue),M(greeb),M(warm),M(win); R=random.Random(64)
    for z,r in((-.0,5.0),(.95,3.3),(1.9,1.9)):
        p.cyl(H,(0,0,z),r,r*.93,.32,'Z',72); p.torus(G,(0,0,z+.16),r,.06,axis='Z',seg=120,ms=8); p.torus(A,(0,0,z-.02),r*1.003,.018,axis='Z',seg=120,ms=6); p.torus(D,(0,0,z+.42),r*.985,.012,axis='Z',seg=120,ms=6)
        for k in range(int(r*14)): a=TAU_*k/int(r*14); p.box(D,(r*.985*math.cos(a),r*.985*math.sin(a),z+.3),(.02,.02,.26))
    p.cyl(H,(0,0,-1.0),2.4,.5,1.7,'Z',48); p.cyl(G,(0,0,-1.95),.5,.35,.25,'Z',32)
    def house(x,y,z,a,big=1.):
        w,l,h=R.uniform(.2,.42)*big,R.uniform(.25,.5)*big,R.uniform(.25,.75)*big; m=R.choice([H,H,W_,X,G])
        p.box(m,(x,y,z+h/2),(w,l,h),rot=(0,0,a)); p.box(R.choice([D,G,D]),(x,y,z+h+.03),(w*1.1,l*1.1,.06),rot=(0,0,a)); c,s=math.cos(a),math.sin(a)
        for k in range(int(h/.14)):
            for sx in(1,-1):
                if R.random()<.62: q=R.uniform(-l*.34,l*.34); p.box(A,(x+c*sx*w*.505-s*q,y+s*sx*w*.505+c*q,z+.1+k*.14),(.012,.06,.055),rot=(0,0,a))
            if R.random()<.6: q=R.uniform(-w*.3,w*.3); sy=R.choice([1,-1]); p.box(A,(x+c*q-s*sy*l*.505,y+s*q+c*sy*l*.505,z+.1+k*.14),(.055,.012,.055),rot=(0,0,a))
    for z,r0,r1,n in((.16,3.45,4.75,92),(1.11,2.05,3.1,52),(2.06,.5,1.6,24)):
        for k in range(n): a=R.random()*TAU_; r=R.uniform(r0,r1); house(r*math.cos(a),r*math.sin(a),z,a+R.choice([0,0,.2]),1.0 if z<2 else 1.15)
    p.cyl(H,(0,0,3.1),.32,.22,2.2,'Z',24); p.torus(G,(0,0,3.6),.5,.05,axis='Z',seg=40,ms=8); p.sph(A,(0,0,4.35),.24,seg=24); p.box(D,(0,0,4.7),(.02,.02,.6))
    for k in range(5): # the bags, on long lines
        a=TAU_*k/5+.3; c,s=math.cos(a),math.sin(a); x,y,z=4.6*c,4.6*s,5.6+.5*(k%2)
        prof=[(-1.9,.06),(-1.7,.5),(-1.1,1.15),(-.2,1.62),(.6,1.6),(1.2,1.2),(1.6,.62),(1.75,.06)]
        for (z0,r0),(z1,r1) in zip(prof,prof[1:]): p.cyl(H if k%2 else M('sail'),(x,y,z+(z0+z1)/2),r0,r1,z1-z0,'Z',48)
        for q in(-1.1,-.2,.6,1.2): rr=dict(prof)[q]; p.torus(G,(x,y,z+q),rr,.035,axis='Z',seg=72,ms=6)
        p.torus(B,(x,y,z-1.75),.42,.03,axis='Z',seg=40,ms=6)
        for j in range(6): t=TAU_*j/6; p.sweep(D,[(x+.45*math.cos(t),y+.45*math.sin(t),z-1.7),(4.75*math.cos(a+(j-2.5)*.1),4.75*math.sin(a+(j-2.5)*.1),.2)],.016,.016)
    for k in range(6): # landing arms, and long mouths underneath
        a=TAU_*k/6; c,s=math.cos(a),math.sin(a); p.sweep(H,[(4.8*c,4.8*s,-.1),(6.4*c,6.4*s,-.15)],.16,.07); p.cyl(H,(6.7*c,6.7*s,-.12),.55,.5,.1,'Z',32); p.torus(B,(6.7*c,6.7*s,-.06),.45,.015,axis='Z',seg=48,ms=6)
        p.sweep(G,[(1.7*math.cos(a+.5),1.7*math.sin(a+.5),-1.2),(2.0*math.cos(a+.5),2.0*math.sin(a+.5),-2.4),(2.0*math.cos(a+.5),2.0*math.sin(a+.5),-4.2)],.09,.09); p.cyl(H,(2.0*math.cos(a+.5),2.0*math.sin(a+.5),-4.4),.4,.12,.5,'Z',28); p.torus(B,(2.0*math.cos(a+.5),2.0*math.sin(a+.5),-4.65),.4,.02,axis='Z',seg=40,ms=6)
    for k in range(9): # washing lines, of course
        a=R.random()*TAU_; r=R.uniform(3.6,4.4); x,y=r*math.cos(a),r*math.sin(a)
        for j in range(7): p.box(M(R.choice(['copper','sail','gold','hull'])),(x+j*.09,y+j*.03,.95-.02*abs(j-3)),(.06,.01,R.uniform(.09,.15)))
    finish(p,40,'perch',.008)
def evensong():
    """a hospital ship from long ago: a white hull with rows of tall windows, a wheel of wards, and a lantern on the bow"""
    p=Part('v'); H,D,G,A,X,W_,C=M(hull),M(dark),M('copper'),M(warm),M(greeb),M(win),M('gold'); R=random.Random(150)
    ys=[(-5.6,.16,.16),(-5.2,.42,.4),(-4.2,.78,.74),(-2.6,.98,.95),(0,1.05,1.05),(2.6,1.0,1.0),(4.2,.82,.8),(5.0,.6,.56),(5.3,.42,.4)]
    p.loft(H,[(y,0,0,w,h) for y,w,h in ys],48,2.3)
    wide=lambda y:np.interp(y,[a for a,_,_ in ys],[b for _,b,_ in ys]) if 'np' in globals() else next((b0+(b1-b0)*(y-a0)/(a1-a0) for (a0,b0,_),(a1,b1,_) in zip(ys,ys[1:]) if a0<=y<=a1),.4)
    for y in(-4.2,-2.6,2.6,4.2): p.torus(G,(0,y,0),wide(y)*1.0,.035,axis='Y',seg=72,ms=8)
    for s in(1,-1): # tall windows, two decks of them, some dark
        for z,h in((.34,.26),(-.12,.2)):
            for k in range(38):
                y=-3.9+k*.21; w=wide(y)*(1-abs(z)**2.3*.6)
                if abs(y)<.62: continue
                p.box(A if R.random()<.8 else D,(s*(w+.004),y,z),(.03,.07,h)); p.box(G,(s*(w+.006),y,z+h/2+.02),(.03,.1,.018))
        for k in range(9): # the small boats, still in their places
            y=2.75-.62*k
            if abs(y)<.75: continue
            p.cyl(H,(s*(wide(y)+.02),y,-.52),.13,.1,.36,'Y',20); p.torus(G,(s*(wide(y)+.02),y,-.52),.135,.015,axis='Y',seg=24,ms=6)
    p.torus(H,(0,0,0),2.9,.3,axis='Y',seg=128,ms=20); p.torus(G,(0,-.3,0),2.9,.045,axis='Y',seg=128,ms=8); p.torus(G,(0,.3,0),2.9,.045,axis='Y',seg=128,ms=8)
    for k in range(96):
        a=TAU_*k/96; c,s=math.cos(a),math.sin(a)
        if R.random()<.8: p.box(A,(3.2*c,0,3.2*s),(.03,.2,.1),rot=(0,-a,0))
        for y in(-.26,.26):
            if R.random()<.7: p.box(A,(2.9*c,y*1.12,2.9*s),(.1,.03,.1),rot=(0,-a,0))
    for k in range(6): a=TAU_*k/6+.26; c,s=math.cos(a),math.sin(a); p.sweep(H,[(.9*c,0,.9*s),(2.7*c,0,2.7*s)],.13,.1); p.sweep(G,[(.9*c,-.12,.9*s),(2.7*c,-.12,2.7*s)],.02,.02)
    # the lantern
    p.sweep(G,[(0,-5.4,0),(0,-6.3,.1),(0,-6.75,.55)],.06,.04); p.cyl(G,(0,-6.75,.5),.2,.16,.06,'Z',24); p.sph(A,(0,-6.75,.18),.2,seg=28); p.cyl(G,(0,-6.75,-.1),.12,.17,.05,'Z',24)
    for k in range(6): a=TAU_*k/6; p.sweep(D,[(.17*math.cos(a),-6.75+.17*math.sin(a),.48),(.24*math.cos(a),-6.75+.24*math.sin(a),.18),(.15*math.cos(a),-6.75+.15*math.sin(a),-.08)],.012,.012)
    # cold engines, a bell tower, and wear
    for s in(1,-1): p.cyl(H,(s*.62,5.0,0),.34,.28,1.1,'Y',32); p.torus(G,(s*.62,5.55,0),.29,.04,axis='Y',seg=48,ms=8); p.cyl(D,(s*.62,5.52,0),.25,.25,.05,'Y',32)
    p.cyl(H,(0,2.0,1.25),.3,.22,.7,'Z',28); p.cyl(G,(0,2.0,1.66),.27,.05,.24,'Z',28); p.sph(A,(0,2.0,1.4),.1,seg=16); p.sweep(D,[(0,2.0,1.75),(0,2.0,2.3)],.012,.012)
    for k in range(60):
        a=R.uniform(.35,2.8); y=R.uniform(-3.4,3.9); w=wide(y); p.box(R.choice([X,G,D]),(w*math.cos(a),y,w*math.sin(a)),(.1,R.uniform(.08,.35),.05),rot=(0,-a+math.pi/2,0))
    finish(p,15,'evensong',.006,50)
def pod():
    """a lifeboat for one: a stubby drum with a round window, a striped collar, four small jets and a lamp on top"""
    p=Part('p'); H,D,G,X,A,S,C=M(hull),M(dark),M('copper'),M(greeb),M(warm),M('sail'),M('canopy')
    p.loft(H,[(-1.35,0,0,.5,.5),(-1.25,0,0,.74,.74),(-.8,0,0,.95,.95),(.5,0,0,1.0,1.0),(.85,0,0,.86,.86),(1.1,0,0,.6,.6)],40)
    p.cyl(G,(0,-1.36,0),.56,.6,.1,'Y',36); p.cyl(C,(0,-1.4,0),.46,.46,.06,'Y',36); p.sph(A,(0,-1.36,0),.3,(1,.35,1),24)
    p.torus(S,(0,-.55,0),.985,.05,w=2.6,seg=64,ms=10); p.torus(D,(0,.1,0),1.0,.02,w=2,seg=64,ms=8); p.torus(S,(0,.42,0),1.0,.04,w=2.4,seg=64,ms=10)
    for k in range(4):
        a=math.pi/4+k*math.pi/2; c,z=math.cos(a),math.sin(a)
        p.loft(X,[(.35,c*1.06,z*1.06,.1,.1),(.6,c*1.1,z*1.1,.2,.2),(1.25,c*1.1,z*1.1,.19,.19)],16); p.cyl(D,(c*1.1,1.28,z*1.1),.13,.18,.1,'Y',16)
        p.box(D,(c*1.0,-.1,z*1.0),(.05,.62,.1),rot=(0,-a,0))
    for s in(1,-1): p.cyl(D,(s*.97,-.15,0),.24,.24,.12,'X',24); p.sph(A,(s*.99,-.15,0),.17,(.4,1,1),16)
    p.torus(G,(0,1.12,0),.34,.05,seg=28,ms=8)
    p.cyl(X,(0,-.1,1.12),.05,.07,.36,'Z',12); p.sph(M(amber),(0,-.1,1.38),.14,seg=16)
    finish(p,4.2,'pod',.02)
def mast():
    """an old relay on three legs, leaning a little, with dishes that nobody has turned for a long time"""
    p=Part('m'); H,D,G,X,A,B,C=M(hull),M(dark),M('copper'),M(greeb),M(warm),M(blue),M('barnacle'); R=random.Random(17)
    legs=[(1.9*math.cos(a),1.9*math.sin(a)) for a in(.4,.4+TAU_/3,.4+2*TAU_/3)]
    for x,y in legs:
        p.sweep(C,[(x*1.5,y*1.5,-5),(x,y,-.2),(x*.42,y*.42,4.2),(x*.2,y*.2,8.6)],.24,.24,up=(1,.3,0)); p.cyl(C,(x*1.03,y*1.03,-.1),.62,.5,.5,'Z',18); p.torus(G,(x*1.0,y*1.0,.2),.34,.05,axis='Z',seg=24,ms=6)
    for k in range(9): # ties between the legs, crossing
        z0,z1=k*.92,(k+1)*.92; f=lambda z:1-(.58*z/4.2 if z<4.2 else .58+.22*(z-4.2)/4.4)
        for i in range(3):
            (xa,ya),(xb,yb)=legs[i],legs[(i+1)%3]; p.sweep(X,[(xa*f(z0),ya*f(z0),z0),(xb*f(z1),yb*f(z1),z1)],.055,.055,up=(.2,1,.1)); p.sweep(X,[(xb*f(z0),yb*f(z0),z0),(xa*f(z1),ya*f(z1),z1)],.045,.045,up=(.2,1,.1))
            if k%3==0: p.sweep(G,[(xa*f(z0),ya*f(z0),z0),(xb*f(z0),yb*f(z0),z0)],.08,.08,up=(0,0,1))
    p.cyl(H,(0,0,8.9),.62,.55,1.0,'Z',28); p.cyl(D,(0,0,9.45),.68,.68,.12,'Z',28); p.torus(G,(0,0,8.5),.64,.05,axis='Z',seg=40,ms=8)
    for k in range(8):
        a=k*TAU_/8; p.box(A if k in(1,2,5) else D,(.6*math.cos(a),.6*math.sin(a),8.95),(.03,.16,.2),rot=(0,0,a))
    def dish(c,r,yaw,tilt,broken=False):
        q=Vector(c); d=Vector((math.cos(yaw)*math.cos(tilt),math.sin(yaw)*math.cos(tilt),math.sin(tilt))); u=d.cross(Vector((0,0,1))).normalized(); w=u.cross(d); n=30; b=p.bm(H); rows=[]
        for t in(0.06,.3,.55,.8,1.0):
            rows.append([b.verts.new(q+(u*math.cos(TAU_*i/n)+w*math.sin(TAU_*i/n))*r*t+d*r*.42*t*t) for i in range(n)])
        for t0,t1 in zip(rows,rows[1:]):
            for i in range(n):
                if broken and 4<i<11 and t1 is rows[-1]: continue
                b.faces.new((t0[i],t0[(i+1)%n],t1[(i+1)%n],t1[i])); b.faces.new((t1[i].co and b.verts.new(t1[i].co-d*.05),b.verts.new(t1[(i+1)%n].co-d*.05),b.verts.new(t0[(i+1)%n].co-d*.05),b.verts.new(t0[i].co-d*.05)))
        for i in(0,10,20): e=q+(u*math.cos(TAU_*i/n)+w*math.sin(TAU_*i/n))*r*.8+d*r*.27; p.sweep(X,[tuple(e),tuple(q+d*r*.95)],.03,.03,up=(.1,.2,1))
        p.sph(G,tuple(q+d*r*.97),.09,seg=12); p.sweep(H,[tuple(q),tuple(q-d*.5),(0,0,c[2]-.2)],.12,.12,up=(.1,.2,1))
    dish((1.1,0,7.6),1.5,.1,.35); dish((-.95,.75,6.2),1.15,2.4,.2,True); dish((-.3,-1.1,5.0),.9,4.4,.1)
    p.cyl(G,(0,0,10.9),.035,.06,2.9,'Z',10); p.sph(M(red),(0,0,12.4),.13,seg=16)
    for k in range(4): p.box(X,(0,0,10+k*.5),(.9-.15*k,.03,.03),rot=(0,0,k*.6)); p.box(X,(0,0,10.1+k*.5),(.03,.8-.14*k,.03),rot=(0,0,k*.6))
    p.sweep(D,[(.3,0,8.4),(1.6,1.0,5.8),(1.9,1.8,2.6),(1.5,1.6,-1)],.03,.03) # a cable that came loose
    finish(p,9,'mast',.006)
def crate():
    """freight, adrift: three boxes still strapped together and one that burst open"""
    p=Part('c'); H,D,G,X,A,S=M(hull),M(dark),M('copper'),M(greeb),M(warm),M('sail'); R=random.Random(5)
    def box(c,m,d=(1.5,2.5,1.4),rot=(0,0,0),lid=True):
        q=Matrix.Translation(c)@Euler(rot).to_matrix().to_4x4()
        def at(v): return tuple(q@Vector(v))
        w,l,h=d; p.box(m,c,(w,l,h) if lid else (w,l,h*.12),rot=rot)
        if not lid:
            for s in(1,-1): p.box(m,at((s*w*.47,0,h*.35)),(w*.06,l,h*.7),rot=rot); p.box(m,at((0,s*l*.48,h*.35)),(w,l*.04,h*.7),rot=rot)
        for sx in(1,-1):
            for sy in(1,-1): p.box(D,at((sx*w*.5,sy*l*.5,0 if lid else h*.35)),(.12,.12,h*1.03 if lid else h*.76),rot=rot)
            for k in range(6): p.box(X,at((sx*w*.505,-l*.4+k*l*.16,0 if lid else h*.35)),(.05,.09,h*.86 if lid else h*.6),rot=rot)
        if lid:
            for y in(-.3,.3): p.box(S,at((0,y*l,0)),(w*1.03,.1,h*1.04),rot=rot)
            p.box(A,at((0,-l*.505,h*.3)),(.3,.02,.1),rot=rot)
    box((0,0,0),H); box((1.62,.15,.02),G); box((.7,-.1,1.5),X,rot=(0,0,.12)); box((-2.9,1.5,.9),H,rot=(.5,.3,.7),lid=False)
    for k in range(26): p.box(R.choice([S,G,H,X]),(-2.9+R.gauss(0,1.1),1.4+R.gauss(0,1.2),2.0+R.gauss(0,.8)),(R.uniform(.08,.3),R.uniform(.08,.34),R.uniform(.04,.2)),rot=(R.random()*3,R.random()*3,R.random()*3))
    p.sweep(D,[(-.7,.6,.3),(-1.4,1.0,.9),(-2.0,1.0,.6),(-2.4,1.4,.7)],.05,.05)
    finish(p,6,'crate',.02)
def village():
    """a village on a river: a boardwalk on stilts, small houses with their lamps lit, a long roof with a chimney, a jetty with boats"""
    p=Part('v'); H,D,G,X,A,S,W_=M(hull),M(dark),M('copper'),M(greeb),M(warm),M('sail'),M(win); R=random.Random(23)
    def walk(x0,x1,y,z,w=.5):
        p.box(X,((x0+x1)/2,y,z),(x1-x0,w,.07)); n=int((x1-x0)/.55)
        for k in range(n+1):
            x=x0+k*(x1-x0)/n
            for s in(1,-1): p.cyl(D,(x,y+s*w*.42,z-2.5),.045,.05,5,'Z',8)
            if k%2==0: p.box(D,(x,y+w*.47,z+.16),(.03,.03,.3)); p.sph(A,(x,y+w*.47,z+.34),.045,seg=10)
        p.box(D,((x0+x1)/2,y+w*.47,z+.28),(x1-x0,.02,.02))
    def house(x,y,z,big=1.,roof=None):
        w,l,h=R.uniform(.55,.85)*big,R.uniform(.5,.75)*big,R.uniform(.45,.95)*big; a=R.uniform(-.09,.09); m=R.choice([H,H,G,X,W_]); r=roof or R.choice([S,D,G,S])
        p.box(m,(x,y,z+h/2),(w,l,h),rot=(0,0,a)); b=p.bm(r); q=[(-w*.58,-l*.58,h),(w*.58,-l*.58,h),(w*.58,l*.58,h),(-w*.58,l*.58,h),(-w*.58,0,h+.34*big),(w*.58,0,h+.34*big)]; c,s=math.cos(a),math.sin(a)
        V=[b.verts.new((x+c*i-s*j,y+s*i+c*j,z+k)) for i,j,k in q]
        for f in((0,1,5,4),(2,3,4,5),(0,4,3),(1,2,5),(3,2,1,0)): b.faces.new([V[i] for i in f])
        for k in range(max(1,int(h/.36))):
            for i in(-1,0,1):
                if R.random()<.7: p.box(A,(x+i*w*.29,y-l*.505,z+.2+k*.34),(.1,.02,.13),rot=(0,0,a))
                if R.random()<.4: p.box(A,(x+i*w*.29,y+l*.505,z+.2+k*.34),(.1,.02,.13),rot=(0,0,a))
        if R.random()<.5: p.cyl(G,(x+w*.3,y+.05,z+h+.3),.05,.06,.5,'Z',10)
        for i in(1,-1):
            for j in(1,-1): p.cyl(D,(x+i*w*.4,y+j*l*.4,z-2.5),.05,.05,5,'Z',8)
    for row,(y,z,n) in enumerate(((0,0,15),(1.15,.75,13),(2.35,1.65,10))):
        walk(-n*.52,n*.52,y-.62,z)
        for k in range(n):
            if not(row==0 and k in(7,8)): house(-n*.52+.5+k*1.04+R.uniform(-.1,.1),y,z+.04)
    # the bakery: a long roof, two ovens, the biggest chimney in the place
    p.box(H,(.55,0,.42),(1.9,.85,.8)); p.box(S,(.55,0,.9),(2.05,1.0,.12)); p.cyl(G,(1.2,.15,1.5),.13,.17,1.5,'Z',16); p.torus(D,(1.2,.15,2.2),.15,.03,axis='Z',seg=20,ms=6)
    for k in range(6): p.box(A,(-.2+k*.3,-.43,.4),(.2,.02,.36))
    p.box(S,(.55,-.62,.72),(1.7,.4,.03),rot=(.35,0,0))
    for x in(-5.2,3.6): # steps from row to row
        for z,y in((0,0),(.75,1.15)):
            for k in range(9): p.box(X,(x,y-.3+k*.1,z+k*.09),(.3,.12,.04))
    p.box(X,(-2.2,-2.0,-.1),(.45,2.4,.06)); p.box(X,(-2.2,-3.2,-.1),(1.8,.45,.06))
    for k in range(5): p.cyl(D,(-2.4+.4*(k%2),-1.1-k*.5,-2.6),.05,.05,5,'Z',8)
    for x,y,a in((-3.0,-2.7,.1),(-1.4,-2.6,-.2),(-2.9,-3.8,1.4),(2.4,-1.6,.5)): # boats
        b=[(-.5,0,0,.02,.02),(-.25,0,-.02,.12,.08),(.2,0,-.02,.14,.09),(.45,0,0,.1,.06)]; c,s=math.cos(a),math.sin(a)
        for (l0,_,_,w0,_),(l1,_,_,w1,_) in zip(b,b[1:]): m=(l0+l1)/2; p.box(R.choice([S,G]),(x-s*m,y+c*m,-.3),(w0+w1,l1-l0+.02,.12),rot=(0,0,a))
    for k in range(16): # lamps on a line over the front walk
        x=-7+k*.93; p.sph(A,(x,-.95,1.05-.16*math.sin((k%4)*math.pi/4)),.035,seg=8)
    p.sweep(D,[(-7.2+i*.45,-.95,1.08-.13*abs(math.sin(i*.48))) for i in range(32)],.012,.012)
    finish(p,9,'village',.008)
def balloon():
    """a small balloon with a basket, for measuring the weather"""
    p=Part('b'); S,G,D=M('sail'),M('copper'),M(dark); prof=[(-1.0,.04),(-.8,.35),(-.3,.8),(.2,1.0),(.6,.92),(.9,.55),(1.02,.05)]
    for (z0,r0),(z1,r1) in zip(prof,prof[1:]): p.cyl(S,(0,0,3+(z0+z1)/2),r0,r1,z1-z0,'Z',40)
    for q,r in((-.3,.8),(.2,1.0),(.6,.92)): p.torus(G,(0,0,3+q),r,.02,axis='Z',seg=56,ms=6)
    for x in(-.24,.24):
        for y in(-.24,.24): p.sweep(D,[(x*.3,y*.3,2.05),(x,y,.35)],.012,.012); p.box(G,(x,y,.17),(.05,.05,.4))
    for k in range(5): p.box(M('gold'),(0,.24,.02+k*.075),(.5,.03,.05)); p.box(M('gold'),(0,-.24,.02+k*.075),(.5,.03,.05)); p.box(M('gold'),(.24,0,.02+k*.075),(.03,.5,.05)); p.box(M('gold'),(-.24,0,.02+k*.075),(.03,.5,.05))
    p.box(D,(0,0,-.03),(.5,.5,.04)); p.sph(M(warm),(0,0,.62),.05,seg=14)
    finish(p,9,'balloon',.004)
def node():
    p=Part('n'); H,B=M('copper'),M(blue); p.cyl(M(dark),(0,0,-.3),.7,.5,.5,'Z',20); p.torus(H,(0,0,.0),.6,.08,axis='Z',seg=32,ms=8); p.sph(M('glow_shield'),(0,0,.1),.45,seg=24)
    finish(p,8,'shield_node',.02)
G_TURRETS=[(0,-4.6,.62),(1.0,0,.82),(-1.0,0,.82),(0,-3.6,-.68),(.7,3,-.8),(-.7,3,-.8)]
def cockpit():
    """camera sits at the origin looking along -Y; sizes in metres"""
    p=Part('k'); F,D,G,L,B,A,W_=M('cabin'),M('cabin_dark'),M(gold),M('cabin_soft'),M('glow_blue'),M(warm),M(hull)
    arch=lambda y,w,h,z0,n=24:[(w*math.cos(a),y+.10*math.sin(a),z0+h*math.sin(a)) for a in [math.pi*i/n for i in range(n+1)]]
    p.sweep(F,arch(-1.18,.98,.92,-.3),.075,.06,up=(0,1,0)); p.sweep(G,arch(-1.145,.945,.885,-.3),.008,.02,up=(0,1,0))
    p.sweep(F,arch(-.15,1.0,1.02,-.3),.1,.07,up=(0,1,0))
    for x in(.55,): p.sweep(F,[(x*.98,-1.15,.44),(x*1.08,-.65,.55),(x*1.1,-.15,.58)],.045,.04,mirror=True)
    p.sweep(F,[(.98,-1.18,-.3),(1.02,-.6,-.31),(1.02,.3,-.33)],.13,.11,mirror=True); p.sweep(B,[(.915,-1.05,-.285),(.945,-.6,-.29),(.945,.2,-.3)],.008,.008,mirror=True)
    # nose seen through the front window
    # dashboard: a curved shelf with three screens
    dash=[(-1.0+2.0*i/28) for i in range(29)]
    p.sweep(L,[(x,-1.04-.12*(1-x*x),-.375) for x in dash],.26,.09); p.sweep(G,[(x*.97,-.905-.12*(1-x*x),-.352) for x in dash],.006,.01); p.sweep(D,[(x,-1.0-.12*(1-x*x),-.62) for x in dash],.24,.46)
    th=math.radians(24); V=Vector((0,-math.sin(th),math.cos(th))); N=Vector((0,math.cos(th),math.sin(th)))
    for i,(cx,yaw,w,h) in enumerate(((-.44,.24,.34,.2),(0,0,.36,.24),(.44,-.24,.34,.2))):
        C=Vector((cx,-.86+abs(cx)*.10,-.45+(.0 if cx else -.005))); Rz=Matrix.Rotation(-yaw,3,'Z'); u=Rz@Vector((1,0,0)); v=Rz@V; n=Rz@N
        b=p.bm(M(F.name)); r=bmesh.ops.create_cube(b,size=1); T=Matrix((u,v,n)).transposed().to_4x4(); T.translation=C-n*.015
        for q in r['verts']: q.co=T@(Matrix.Diagonal((w+.03,h+.03,.03,1))@q.co)
        b=p.bm(M('screen_%d'%i)); uv=b.loops.layers.uv.new('UVMap'); q=[b.verts.new(C+u*x*w/2+v*y*h/2+n*.004) for x,y in((-1,-1),(1,-1),(1,1),(-1,1))]; f=b.faces.new(q)
        for l,t in zip(f.loops,((1,0),(0,0),(0,1),(1,1))): l[uv].uv=t
        if cx==0:
            pass
        for k in range(6): p.box(A if k%3 else B,C+u*(-.12+k*.048)-v*(h/2+.035)+n*.006,(.022,.008,.008),rot=(th,0,-yaw))
    for s in(1,-1): # side consoles
        p.box(L,(s*.72,-.45,-.52),(.34,.9,.12)); p.box(D,(s*.72,-.45,-.455),(.26,.76,.02))
        for k in range(7):
            for j in range(4): p.box(random.Random(k*9+j+s).choice([A,B,G,F,F]),(s*(.64+j*.05),-.75+k*.09,-.44),(.024,.03,.012))
        p.sweep(D,[(s*.58,-.56,-.62),(s*.58,-.56,-.46)],.04,.04,up=(0,1,0)); p.sph(D,(s*.58,-.56,-.44),.032,sc=(1,1,1.5),seg=16)
    p.cyl(D,(0,-1.12,-.3),.035,.05,.06,'Z',20); p.cyl(B,(0,-1.12,-.268),.02,.02,.004,'Z',20)
    finish(p,1,'cockpit',.004,50)
def hoop(p,y,R,r,rz,w,back=True):
    """the Explorer ring: white, a dark channel inside, a blue line and gold rims"""
    H,D,G,B=M(hull),M(dark),M(gold),M(blue)
    p.torus(H,(0,y,0),R,r,rz,w=w,ms=20,seg=96); k=r*w
    p.torus(D,(0,y,0),R-r*.86,.012,rz*.995,w=k*52,ms=8,seg=96)
    p.torus(B,(0,y,0),R-r*1.1,.008,rz*.99,w=k*30,ms=8,seg=96)
    for q in (-1,1): p.torus(G,(0,y+q*k*.94,0),R,r*.38,rz,ms=8,seg=96)
def engine(p,x,y,z,r):
    G,D,B=M(gold),M(dark),M(blue)
    p.cyl(G,(x,y,z),r*.8,r,.12,'Y',32); p.cyl(D,(x,y+.05,z),r*.75,r*.9,.06,'Y',32,False); p.cyl(B,(x,y+.04,z),r*.74,r*.74,.02,'Y',32)
def swift():
    """long and thin, two rings in line, two slim engines"""
    p=Part('s'); H,D,G,B,X,A=M(hull),M(dark),M(gold),M(blue),M(greeb),M(warm); R=random.Random(12)
    p.loft(H,[(-2.5+4.0*t,0,0,.25*(t**.6)*(1-t**6)**.5+.004,.15*(t**.65)*(1-t**5)**.5+.004,2.1) for t in [i/40 for i in range(41)]],36)
    p.loft(M('canopy'),[(-1.2,0,.07,.02,.02),(-.95,0,.105,.075,.055),(-.6,0,.13,.1,.075),(-.1,0,.14,.09,.06),(.35,0,.13,.02,.02)],28)
    p.sweep(G,[(.06,-1.12,.09),(.1,-.75,.125),(.1,-.1,.14),(.03,.32,.145)],.014,.016,mirror=True)
    hoop(p,.95,.62,.04,.62,3.6); hoop(p,.2,.42,.024,.66,3.0)
    for s in(1,-1):
        p.poly(H,[(s*.2,-.1,0),(s*.62,.7,0),(s*.62,1.15,0),(s*.2,1.0,0)],.03); p.box(B,(s*.42,.52,0),(.012,.5,.036),rot=(0,0,-s*.5))
        p.loft(H,[(.3,s*.62,0,.02,.02),(.6,s*.62,0,.075,.075),(1.35,s*.62,0,.08,.08),(1.6,s*.62,0,.06,.06)],18); engine(p,s*.62,1.64,0,.085)
        p.cyl(D,(s*.3,-.35,-.05),.016,.02,.8,'Y',12); p.box(A,(s*.16,-1.1,.02),(.01,.09,.01))
        for k in range(6): p.box(X,(s*R.uniform(.04,.13),.55+k*.12,.13-.012*k),(.03,.07,.025))
    p.box(H,(0,1.2,.22),(.025,.4,.3),taper=(1,.5))
    finish(p,4,'swift',.004,50)
def anvil():
    """broad shoulders, a thick ring, four guns and two big engines"""
    p=Part('a'); H,D,G,B,X,A,W_=M(hull),M(dark),M(gold),M(blue),M(greeb),M(warm),M(win); R=random.Random(21)
    p.loft(H,[(-1.9,0,0,.05,.04),(-1.6,0,0,.3,.16),(-.8,0,0,.52,.27),(.3,0,0,.62,.33),(1.3,0,0,.55,.3),(1.75,0,0,.4,.22)],40,2.7)
    p.loft(H,[(-1.0,0,.2,.05,.03),(-.4,0,.26,.3,.12),(1.0,0,.28,.32,.13),(1.5,0,.22,.1,.04)],32,2.6)
    p.loft(M('canopy'),[(-1.35,0,.13,.03,.02),(-1.1,0,.2,.13,.08),(-.75,0,.27,.16,.1),(-.35,0,.33,.12,.07),(-.15,0,.35,.03,.02)],28)
    p.sweep(G,[(.1,-1.25,.17),(.165,-.85,.245),(.14,-.4,.335),(.05,-.18,.36)],.018,.02,mirror=True)
    hoop(p,.7,1.05,.09,.66,2.9)
    for s in(1,-1):
        p.box(H,(s*.8,.7,0),(.45,.6,.09)); p.box(D,(s*.8,.7,0),(.3,.3,.1)); p.box(B,(s*.8,.39,0),(.36,.014,.016))
        p.loft(H,[(-.7,s*.72,-.1,.04,.04),(-.45,s*.74,-.1,.14,.13),(.3,s*.74,-.1,.15,.14),(.5,s*.72,-.1,.08,.08)],20)
        for z in(-.17,-.03): p.cyl(G,(s*.74,-.85,z),.026,.034,.6,'Y',14); p.cyl(D,(s*.74,-1.17,z),.036,.036,.14,'Y',14)
        engine(p,s*.27,1.82,0,.2); p.box(W_,(s*.585,.2,.02),(.05,.9,.08)); p.sweep(G,[(s*.44,-1.05,.12),(s*.56,-.2,.16),(s*.57,.9,.16)],.014,.02)
        for k in range(14): p.box(X,(s*R.uniform(.05,.27),R.uniform(-.1,1.2),.41),(R.choice([.04,.08]),R.uniform(.05,.16),R.uniform(.03,.07)))
        p.box(A,(s*.2,-1.55,.09),(.05,.03,.012))
    finish(p,4,'anvil',.006,50)
def hush():
    """low and wide, a ring in two open halves, hidden engines, little that shines"""
    p=Part('h'); H,D,G,B,X=M(hull),M(dark),M(gold),M(blue),M(greeb); C=M('canopy')
    p.loft(D,[(-1.7,0,0,.01,.01),(-1.2,0,0,.16,.07),(-.4,0,0,.34,.12),(.5,0,0,.4,.13),(1.2,0,0,.28,.09)],36,2.3)
    p.loft(H,[(-1.5,0,.03,.03,.015),(-1.0,0,.06,.14,.05),(-.2,0,.09,.24,.07),(.7,0,.09,.25,.06),(1.15,0,.06,.1,.03)],32,2.3)
    p.loft(C,[(-1.05,0,.09,.02,.01),(-.8,0,.125,.09,.045),(-.4,0,.155,.11,.05),(0,0,.16,.03,.02)],24); p.sweep(G,[(.05,-.98,.11),(.105,-.6,.145),(.08,-.1,.165)],.012,.014,mirror=True)
    for a0,a1 in((-58,58),(122,238)):
        p.arc(D,(0,.55,0),1.0,.05,.5,a0,a1,w=3.6); p.arc(H,(0,.4,0),1.0,.03,.5,a0+4,a1-4,w=2); p.arc(B,(0,.55,0),.955,.006,.5,a0+12,a1-12,w=6)
    for s in(1,-1):
        p.poly(H,[(s*.25,-.35,0),(s*.96,.35,0),(s*.96,.8,0),(s*.3,.85,0)],.035); p.poly(D,[(s*.34,.1,.0),(s*.85,.45,0),(s*.85,.7,0),(s*.34,.7,0)],.05)
        p.cyl(D,(s*.5,-.15,-.03),.018,.022,.6,'Y',12); p.box(B,(s*.17,1.19,0),(.18,.02,.03)); p.box(G,(s*.17,1.18,.03),(.22,.02,.012)); p.box(G,(s*.17,1.18,-.03),(.22,.02,.012))
        for k in range(5): p.box(X,(s*(.08+.03*(k%2)),.2+k*.15,.155),(.03,.08,.02))
    finish(p,4,'hush',.004,50)
def heron():
    """a round, calm hull with a wide ring, and a bright band around its middle"""
    p=Part('n'); H,D,G,B,X,A,W_=M(hull),M(dark),M(gold),M(blue),M(greeb),M(warm),M(win); R=random.Random(31)
    p.loft(H,[(-1.7+3.1*t,0,0,.4*(t**.5)*(1-t**5)**.5+.01,.27*(t**.52)*(1-t**5)**.5+.01,2.2) for t in [i/36 for i in range(37)]],40)
    p.loft(M('canopy'),[(-1.35,0,.12,.03,.02),(-1.12,0,.19,.12,.07),(-.8,0,.25,.15,.09),(-.4,0,.27,.1,.06),(-.2,0,.26,.02,.02)],28)
    p.sweep(G,[(.09,-1.25,.15),(.155,-.85,.225),(.13,-.45,.29),(.04,-.22,.29)],.016,.018,mirror=True)
    for y,rr in((.02,.425),(.3,.428)): p.torus(G,(0,y,0),rr,.018,.68,ms=8,seg=96)
    p.torus(B,(0,.16,0),.43,.05,.68,w=2.2,ms=10,seg=96)
    hoop(p,.9,1.22,.075,.6,3.4)
    for s in(1,-1):
        p.poly(H,[(s*.34,.35,0),(s*1.16,.72,.03),(s*1.16,1.12,.03),(s*.34,1.0,0)],.05); p.poly(G,[(s*.5,.62,.035),(s*1.05,.8,.05),(s*1.05,.86,.05),(s*.5,.72,.035)],.03)
        p.box(B,(s*.8,.57,.02),(.5,.014,.03),rot=(0,0,s*.42))
        p.loft(H,[(.5,s*.4,0,.04,.04),(.8,s*.4,0,.13,.12),(1.4,s*.4,0,.14,.13),(1.6,s*.4,0,.1,.1)],22); engine(p,s*.4,1.64,0,.13)
        p.cyl(D,(s*.325,-.75,-.03),.02,.026,.7,'Y',12); p.box(W_,(s*.385,-.35,.02),(.03,.55,.06)); p.box(A,(s*.2,-1.42,.03),(.02,.08,.012))
        for k in range(9): p.box(X,(s*R.uniform(.03,.2),.42+k*.1,.235-.012*k),(R.choice([.04,.07]),R.uniform(.05,.1),R.uniform(.03,.06)))
    p.box(H,(0,1.05,.36),(.03,.5,.34),taper=(1,.45)); p.box(B,(0,.82,.36),(.034,.012,.26))
    finish(p,4,'heron',.005,50)
def comet():
    """swept forward like claws, three engines, and a ring in three bright pieces"""
    p=Part('k'); H,D,G,B,X,A=M(hull),M(dark),M(gold),M(blue),M(greeb),M(warm); R=random.Random(44)
    p.loft(H,[(-2.2+3.5*t,0,0,.24*(t**.7)*(1-t**6)**.5+.004,.17*(t**.7)*(1-t**6)**.5+.004,2.0) for t in [i/40 for i in range(41)]],32)
    p.loft(M('canopy'),[(-1.0,0,.06,.02,.02),(-.75,0,.115,.08,.055),(-.4,0,.15,.105,.075),(0,0,.17,.08,.055),(.25,0,.165,.02,.02)],28)
    p.sweep(G,[(.06,-.92,.085),(.105,-.55,.135),(.1,-.1,.165),(.03,.22,.17)],.014,.016,mirror=True)
    for k in range(3):
        a=90+120*k; p.arc(H,(0,.7,0),.78,.045,.8,a-46,a+46,w=3.2); p.arc(D,(0,.66,0),.745,.02,.8,a-44,a+44,w=4); p.arc(B,(0,.7,0),.728,.011,.8,a-40,a+40,w=6)
    for s in(1,-1):
        p.poly(H,[(s*.16,.55,0),(s*1.15,-.45,0),(s*1.16,-.2,0),(s*.72,.62,0),(s*.2,1.05,0)],.045); p.poly(G,[(s*.4,.42,.026),(s*1.08,-.3,.026),(s*1.08,-.23,.026),(s*.42,.52,.026)],.012)
        p.sweep(B,[(s*.24,.4,.0),(s*.7,-.05,.0),(s*1.12,-.49,.0)],.012,.02); p.loft(H,[(-.95,s*1.15,0,.008,.008),(-.45,s*1.15,0,.04,.04),(.1,s*1.15,0,.045,.045),(.35,s*1.15,0,.01,.01)],12)
        p.cyl(D,(s*.475,-.45,0),.02,.026,.8,'Y',12); p.loft(H,[(.5,s*.375,0,.03,.03),(.75,s*.375,0,.085,.08),(1.15,s*.375,0,.085,.08)],16); engine(p,s*.375,1.24,0,.075)
        for k in range(7): p.box(X,(s*R.uniform(.03,.1),.35+k*.11,.165-.006*k),(.04,R.uniform(.05,.09),.035))
    p.cyl(D,(0,-1.2,-.12),.022,.03,.6,'Y',12); engine(p,0,1.42,0,.17); p.box(H,(0,.95,.26),(.022,.5,.32),taper=(1,.35)); p.box(A,(0,-1.75,.05),(.03,.05,.01))
    finish(p,4,'comet',.004,50)
def goose():
    """a long neck with the pilot at the end of it, a round body, and two cradles under broad wings"""
    p=Part('y'); H,D,G,B,X,A,W_=M(hull),M(dark),M(gold),M(blue),M(greeb),M(warm),M(win); R=random.Random(61)
    p.loft(H,[(-2.32,0,.33,.03,.025),(-2.2,0,.345,.085,.07),(-2.0,0,.36,.125,.105),(-1.78,0,.35,.13,.11),(-1.55,0,.29,.105,.1),(-1.25,0,.2,.1,.1),(-.95,0,.11,.125,.12),(-.65,0,.04,.21,.17),(-.3,0,0,.33,.24),(.1,0,-.01,.42,.29),(.5,0,0,.43,.3),(.9,0,.02,.35,.25),(1.25,0,.05,.22,.17),(1.45,0,.07,.12,.1)],40)
    p.loft(G,[(-2.62,0,.3,.02,.01),(-2.5,0,.31,.055,.022),(-2.3,0,.325,.07,.045),(-2.2,0,.335,.06,.04)],20) # the beak
    p.loft(M('canopy'),[(-2.16,0,.41,.02,.02),(-2.02,0,.445,.08,.05),(-1.84,0,.45,.09,.06),(-1.66,0,.42,.06,.045),(-1.55,0,.385,.02,.02)],24)
    p.torus(D,(0,-1.42,.25),.107,.014,.98,ms=8,seg=48); p.torus(G,(0,-.02,-.005),.415,.016,.7,ms=8,seg=80); p.torus(B,(0,.72,.01),.41,.022,.71,w=2,ms=8,seg=80)
    hoop(p,1.02,1.12,.075,.62,3.2)
    for s in(1,-1):
        p.poly(H,[(s*.34,-.28,-.02),(s*1.3,.12,.02),(s*1.42,.5,.04),(s*1.05,.72,.03),(s*.36,.78,0)],.06); p.poly(G,[(s*.5,-.12,.045),(s*1.25,.2,.062),(s*1.27,.27,.062),(s*.5,-.03,.045)],.012)
        p.poly(H,[(s*1.36,.18,.03),(s*1.6,.45,.34),(s*1.62,.68,.36),(s*1.4,.56,.05)],.035)
        p.sweep(B,[(s*.42,.74,.035),(s*.75,.735,.05),(s*1.05,.69,.055)],.014,.016)
        p.cyl(D,(s*.86,.2,-.1),.03,.03,.18,'Z',12); p.arc(H,(s*.86,.2,-.27),.17,.03,1,20,160,w=3,seg=20); p.torus(A,(s*.86,.02,-.24),.05,.01,seg=20,ms=6) # a nest for a gosling
        p.loft(H,[(.55,s*.33,-.06,.03,.03),(.85,s*.33,-.06,.12,.11),(1.35,s*.33,-.05,.12,.11),(1.5,s*.33,-.05,.09,.09)],20); engine(p,s*.33,1.54,-.05,.115)
        p.cyl(D,(s*.3,-.62,-.05),.02,.027,.7,'Y',12); p.box(W_,(s*.4,.1,.05),(.03,.5,.05)); p.box(A,(s*.1,-1.1,.18),(.012,.09,.012))
        for k in range(8): p.box(X,(s*R.uniform(.04,.2),.25+k*.1,.29-.014*k),(R.choice([.04,.07]),R.uniform(.05,.09),R.uniform(.03,.05)))
    p.box(H,(0,1.2,.3),(.03,.42,.34),taper=(1,.4)); p.box(B,(0,1.0,.33),(.034,.012,.2))
    finish(p,4,'goose',.005,50)
def gosling():
    """a small round helper with a beak, a ring and one engine"""
    p=Part('z'); H,D,G,B=M(hull),M(dark),M(gold),M(blue)
    p.loft(H,[(-.42,0,0,.14,.13),(-.1,0,0,.3,.26),(.25,0,0,.32,.27),(.6,0,.02,.16,.13)],28); p.sph(H,(0,-.52,.17),.22,seg=24)
    p.loft(G,[(-.93,0,.13,.015,.01),(-.82,0,.135,.06,.025),(-.68,0,.15,.075,.05)],16)
    for s in(1,-1):
        p.sph(D,(s*.13,-.67,.24),.045,seg=12); p.poly(H,[(s*.24,-.12,0),(s*.6,.2,.08),(s*.56,.42,.08),(s*.24,.35,0)],.05); p.cyl(D,(s*.2,-.35,-.14),.022,.028,.42,'Y',10)
    p.torus(G,(0,.3,0),.56,.03,.9,w=1.8,ms=8,seg=48); p.torus(B,(0,.3,0),.52,.012,.9,w=4,ms=6,seg=48); p.cyl(D,(0,.66,.02),.1,.13,.14,'Y',18); p.cyl(B,(0,.73,.02),.1,.1,.02,'Y',18)
    finish(p,2.4,'gosling',.004,50)
def wasp():
    """a small drone that comes in swarms: an eye between two claws"""
    p=Part('w'); H,D,G,B=M('raider'),M(dark),M('copper'),M(red)
    p.loft(H,[(-.8,0,0,.05,.05),(-.6,0,0,.2,.18),(0,0,0,.27,.22),(.5,0,0,.14,.12)],14); p.sph(B,(0,-.74,0),.11,seg=16); p.torus(G,(0,-.6,0),.2,.025,seg=32,ms=8)
    for s in(1,-1):
        p.arc(H,(0,.05,0),.62,.05,1,-38 if s>0 else 142,38 if s>0 else 218,w=2.6,seg=24); p.box(H,(s*.4,.05,0),(.35,.16,.05)); p.box(B,(s*.4,-.04,0),(.25,.012,.02))
        p.loft(D,[(-.75,s*.62,0,.01,.01),(-.3,s*.62,0,.035,.05),(.3,s*.62,0,.03,.04)],10)
    p.cyl(D,(0,.52,0),.11,.13,.1,'Y',16); p.cyl(B,(0,.56,0),.09,.09,.02,'Y',16)
    finish(p,4,'wasp',.004)
def lancer():
    """a long rifle with a ship around it"""
    p=Part('q'); H,D,G,B,X=M('raider'),M(dark),M('copper'),M(red),M(greeb); R=random.Random(8)
    p.loft(H,[(-.9,0,0,.06,.05),(-.4,0,.02,.2,.16),(.6,0,.04,.27,.2),(1.4,0,.02,.18,.13)],14,2.3)
    p.cyl(D,(0,-1.7,-.06),.045,.06,2.6,'Y',16); p.cyl(G,(0,-2.9,-.06),.075,.075,.25,'Y',16)
    for y in(-2.4,-1.9,-1.4): p.torus(B,(0,y,-.06),.095,.014,seg=24,ms=6)
    p.loft(M('canopy'),[(-.55,0,.12,.03,.02),(-.2,0,.2,.1,.06),(.2,0,.23,.09,.05),(.4,0,.22,.02,.02)],14)
    for a0,a1 in((25,155),(205,335)): p.arc(H,(0,.75,0),.8,.05,.8,a0,a1,w=3); p.arc(B,(0,.75,0),.745,.009,.8,a0+8,a1-8,w=5)
    for s in(1,-1):
        p.poly(H,[(s*.2,.2,0),(s*1.05,1.0,-.1),(s*1.05,1.35,-.1),(s*.2,1.2,0)],.05); p.cyl(D,(s*.13,1.48,0),.08,.1,.18,'Y',18); p.cyl(B,(s*.13,1.56,0),.07,.07,.02,'Y',18)
        for k in range(7): p.box(X,(s*R.uniform(.03,.17),R.uniform(.4,1.2),.23),(.05,R.uniform(.05,.14),.05))
    finish(p,4.6,'lancer',.005)
def warden():
    """a slow shield ship: a glowing core inside a cage"""
    p=Part('u'); H,D,G,B,X=M('raider'),M(dark),M('copper'),M(red),M(greeb); R=random.Random(15)
    p.sph(M('glow_shield'),(0,0,0),.42,seg=28); p.loft(H,[(-1.6,0,0,.06,.05),(-1.1,0,0,.36,.26),(-.55,0,0,.5,.4)],16,2.4); p.loft(H,[(.55,0,0,.5,.4),(1.2,0,0,.46,.36),(1.7,0,0,.28,.22)],16,2.4)
    for k in range(6):
        a=math.pi/3*k; p.sweep(H,[(.45*math.cos(a),-.6,.38*math.sin(a)),(.72*math.cos(a),0,.6*math.sin(a)),(.45*math.cos(a),.6,.38*math.sin(a))],.12,.08,up=(math.cos(a),0,math.sin(a)))
    p.torus(G,(0,0,0),.78,.03,.84,ms=8,seg=64); p.torus(H,(0,0,0),1.45,.09,.85,w=1.8,ms=16,seg=80); p.torus(B,(0,0,0),1.34,.015,.85,w=4,ms=8,seg=80)
    for a in(0,60,120,180,240,300):
        a=math.radians(a); p.box(H,(1.08*math.cos(a),0,1.08*.85*math.sin(a)),(.62,.16,.07),rot=(0,-a,0))
    for s in(1,-1): p.cyl(D,(s*.17,1.74,0),.13,.16,.2,'Y',20); p.cyl(B,(s*.17,1.83,0),.12,.12,.02,'Y',20); p.box(X,(s*.3,1.0,.33),(.14,.4,.1)); p.box(B,(s*.25,-1.25,.1),(.02,.25,.02))
    finish(p,6,'warden',.006)
def outpost():
    """a patched old station: a drum with two wheels, many windows and sails for the sun"""
    p=Part('o'); H,W_,D,G,X,A,B=M(hull),M(win),M(dark),M('copper'),M(greeb),M(warm),M(blue); R=random.Random(41)
    p.loft(H,[(-3.6,0,0,.18,.18),(-3.3,0,0,.55,.55),(-2.2,0,0,.62,.62),(-2.1,0,0,.9,.9),(1.4,0,0,.9,.9),(1.5,0,0,.66,.66),(2.6,0,0,.7,.7),(3.0,0,0,.3,.3)],48)
    for y in(-1.75,-1.35,-.95,-.55,-.15,.25,.65,1.05):
        for k in range(44):
            if R.random()<.66: a=TAU_*k/44; p.box(A,(.905*math.cos(a),y+R.uniform(-.03,.03),.905*math.sin(a)),(.03,.07,.045),rot=(0,-a,0))
        p.torus(G,(0,y+.2,0),.905,.012,seg=64,ms=6)
    for y,rr in((-2.75,2.5),(2.05,1.95)):
        p.torus(H,(0,y,0),rr,.2,w=1.25,ms=18,seg=96); p.torus(G,(0,y-.2,0),rr+.05,.03,seg=96,ms=6)
        for k in range(int(rr*34)):
            a=TAU_*k/int(rr*34)
            if R.random()<.7: p.box(A,((rr+.2)*math.cos(a),y+R.choice([-.08,.08]),(rr+.2)*math.sin(a)),(.02,.07,.05),rot=(0,-a,0))
        for k in range(5):
            a=TAU_*k/5+.3; p.cyl(H,(rr*.5*math.cos(a),y,rr*.5*math.sin(a)),.08,.08,rr,'Z',12,rot=(0,math.pi/2-a,0)) if False else p.sweep(H,[(.5*math.cos(a),y,.5*math.sin(a)),(rr*math.cos(a),y,rr*math.sin(a))],.09,.09)
    for k in range(70): # patches and add-ons from other ships
        a=R.random()*TAU_; y=R.uniform(-2.0,2.4); r=.92 if y<1.4 else .7; d=(R.uniform(.06,.2),R.uniform(.1,.5),R.uniform(.1,.3))
        p.box(R.choice([X,H,X,D,W_]),(r*math.cos(a),y,r*math.sin(a)),d,rot=(0,-a,0))
    for s in(1,-1): # sails
        p.cyl(D,(s*2.0,.6,0),.05,.05,2.6,'X',10)
        for j in range(4):
            x=s*(1.55+j*.72)
            if (s,j)!=(-1,2): p.box(D,(x,.6,.0),(.62,1.7,.03)); p.box(B,(x,.6,.02),(.02,1.6,.012)); p.box(G,(x,-.27,0),(.64,.03,.06)); p.box(G,(x,1.47,0),(.64,.03,.06))
    for k,(a,l) in enumerate(((.8,1.5),(2.5,1.9),(4.4,1.4))): # arms where ships tie up
        c,z=math.cos(a),math.sin(a); p.sweep(H,[(.6*c,1.9,.6*z),(.9*c,2.6,.9*z),(1.0*c,2.6+l,1.0*z)],.07,.07); p.torus(H,(1.0*c,2.6+l,1.0*z),.2,.04,seg=28,ms=8); p.torus(B,(1.0*c,2.61+l,1.0*z),.17,.01,seg=28,ms=6)
    p.sweep(D,[(.2,-2.0,.92),(1.1,-1.7,1.25),(2.0,-2.6,.95)],.006,.006) # a washing line
    for k in range(11):
        t=.12+k*.075; x=.2+t*1.8; z=.92+.62*t-.62*t*t*1.0; y=-2.0+.62*t-1.2*t*t; p.box(M(R.choice(['copper','hull','gold','greeble'])),(x,y,z-.075),(.07,.008,R.uniform(.09,.16)))
    finish(p,40,'outpost',.006)
def colossus():
    """the great old ship: a long spine, a cage of ribs, and one huge lamp"""
    p=Part('k'); H,W_,D,G,X,A,B=M('raider'),M(win),M(dark),M(gold),M(greeb),M(amber),M(blue); R=random.Random(77)
    p.sph(A,(0,-2.2,0),.8,seg=48); p.torus(G,(0,-2.2,0),1.05,.05,seg=96,ms=10); p.torus(G,(0,-2.75,0),.75,.04,seg=80,ms=10); p.torus(G,(0,-1.65,0),.75,.04,seg=80,ms=10)
    for k in range(12): # the lamp's cage
        a=TAU_*k/12; c,z=math.cos(a),math.sin(a)
        p.sweep(H,[(.35*c,-4.6,.35*z),(1.0*c,-4.0,1.0*z),(1.55*c,-2.9,1.55*z),(1.6*c,-1.6,1.6*z),(1.15*c,-.5,1.15*z),(.75*c,.3,.75*z)],.1,.16,up=(c,0,z)); p.box(A,(1.63*c,-2.2,1.63*z),(.03,.4,.03),rot=(0,-a,0))
    p.torus(H,(0,-4.6,0),.42,.12,seg=48,ms=12); p.torus(A,(0,-4.68,0),.36,.02,seg=48,ms=6)
    p.loft(H,[(.1,0,0,.6,.6),(.5,0,0,.95,.9),(2.2,0,0,.85,.95),(4.6,0,.05,.6,.8),(7.0,0,.1,.42,.6),(8.4,0,.12,.16,.3)],40,2.5)
    for k in range(9): # ribs down the back, each smaller
        y=.9+k*.86; r=1.9-k*.13
        p.arc(H,(0,y,0),r,.07,1.05,-64,64,w=3.2,seg=40); p.arc(H,(0,y,0),r,.07,1.05,116,244,w=3.2,seg=40); p.arc(G,(0,y-.1,0),r,.015,1.05,-60,60,w=1,seg=40); p.arc(G,(0,y-.1,0),r,.015,1.05,120,240,w=1,seg=40)
        for s in(1,-1): p.box(H,(s*(r+.8)*.5,y,0),(r-.7,.16,.09)); p.box(A,(s*(r+.02),y-.18,0),(.02,.02,.3))
    for y,r in((1.6,.93),(3.4,.75),(5.2,.58)):
        for k in range(26):
            if R.random()<.5: a=TAU_*k/26; p.box(A,(r*math.cos(a),y+R.uniform(-.5,.5),r*1.05*math.sin(a)),(.03,.05,.025),rot=(0,-a,0))
    for k in range(150):
        y=R.uniform(.4,6.6); s=R.choice([1,-1]); p.box(R.choice([X,D,X]),(R.uniform(-.25,.25),y,s*(.98-.06*y)),(R.uniform(.05,.2),R.uniform(.08,.4),R.uniform(.05,.14)))
    for s in(1,-1): # long arms that reach forward
        for z in(.55,-.55):
            p.sweep(H,[(s*1.2,1.2,z),(s*2.3,.2,z*1.5),(s*2.7,-1.8,z*1.6),(s*2.35,-3.9,z*1.3),(s*1.7,-5.1,z)],.08,.12); p.sph(A,(s*1.7,-5.15,z),.09,seg=16); p.torus(G,(s*2.7,-1.8,z*1.6),.17,.035,seg=30,ms=8)
        p.cyl(D,(s*.2,8.3,.12),.16,.2,.3,'Y',20); p.cyl(A,(s*.2,8.44,.12),.14,.14,.03,'Y',20)
    finish(p,42,'colossus',.008)
def hauler():
    """a cab, a long spine with boxes of cargo, a ring and three engines"""
    p=Part('l'); H,D,G,B,X,A,W_=M(hull),M(dark),M(gold),M(blue),M(greeb),M(warm),M(win); R=random.Random(33)
    p.loft(H,[(-2.6,0,.05,.1,.08),(-2.35,0,.06,.36,.26),(-1.8,0,.08,.44,.36),(-1.35,0,.08,.38,.32)],28,3)
    p.loft(M('canopy'),[(-2.5,0,.14,.05,.03),(-2.3,0,.25,.24,.1),(-2.05,0,.34,.24,.1),(-1.9,0,.42,.05,.02)],24)
    p.box(D,(0,.2,.05),(.2,3.2,.2)); p.box(G,(0,.2,.16),(.05,3.2,.02))
    for i in range(3):
        y=-.85+i*.72
        for s in(1,-1):
            for z in(-.26,.32):
                p.box(R.choice([H,W_,X]),(s*.36,y,z),(.46,.62,.46)); p.box(D,(s*.36,y-.3,z),(.48,.03,.48)); p.box(G,(s*.36,y+.3,z),(.48,.02,.48)); p.box(A,(s*.605,y,z+.12),(.01,.2,.03))
    p.loft(H,[(1.3,0,.05,.3,.3),(1.6,0,.05,.5,.36),(2.3,0,.05,.5,.34),(2.5,0,.05,.36,.26)],28,2.8)
    hoop(p,1.85,1.15,.075,.7,2.6)
    for s in(1,-1):
        p.box(H,(s*.8,1.85,0),(.6,.36,.07)); p.box(B,(s*.8,1.66,0),(.5,.014,.014)); engine(p,s*.27,2.54,.05,.16); p.box(A,(s*.4,-1.85,.2),(.04,.3,.03))
        for k in range(10): p.box(X,(s*R.uniform(.05,.35),R.uniform(1.6,2.3),.39),(.07,R.uniform(.06,.2),.07))
    finish(p,6,'hauler',.006,50)
def rocks():
    from mathutils import noise as nz
    for k in range(5):
        b=bmesh.new(); bmesh.ops.create_icosphere(b,subdivisions=6,radius=1)
        for v in b.verts:
            q=v.co*1.1+Vector((k*7,0,0)); f=.95+.6*nz.noise(q)+.35*abs(nz.noise(q*2.1))-.22*abs(nz.noise(q*4.7))+.07*nz.noise(q*11); v.co=Vector((v.co.x*1.25,v.co.y,v.co.z*.8))*f
        m=max(v.co.length for v in b.verts)
        for v in b.verts: v.co/=m
        p=Part('r'); p.b={'rock':(b,M('rock'))}; finish(p,1,'rock%d'%k,0,80); clear()
if __name__=='__main__':
    print('battle.gd TURRETS =',[tuple(round(v*40) for v in (-x,z,y)) for x,y,z in TURRETS])
    want=sys.argv[1:]
    for n,f in dict(carrier=carrier,fighter=fighter,raider=raider,bomber=lambda:raider('bomber',True),gunship=gunship,hive=hive,needle=needle,frigate=frigate,cruiser=cruiser,pike=pike,mine=mine,drifter=drifter,jelly=jelly,elder=elder,skate=skate,crane=crane,mill=mill,house=house,doorstop=doorstop,hammer=hammer,icehome=icehome,saw=saw,harvester=harvester,perch=perch,balloon=balloon,mast=mast,pod=pod,crate=crate,village=village,evensong=evensong,gate=gate,bolt=bolt,swift=swift,anvil=anvil,hush=hush,heron=heron,comet=comet,goose=goose,gosling=gosling,wasp=wasp,lancer=lancer,warden=warden,outpost=outpost,colossus=colossus,hauler=hauler,node=node,cockpit=cockpit,rocks=rocks).items():
        if want and n not in want: continue
        clear(); f()
