"""Shape helpers for the ship models: each Part gathers geometry into one mesh per material."""
import bpy,bmesh,math,random,numpy as np,os
from mathutils import Vector,Matrix,Euler
from PIL import Image
W=os.environ.get('FLEET_TMP','/tmp/fleet-art/'); os.makedirs(W,exist_ok=True)
def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)
# ---------- tileable panel textures (once) ----------
def panels(name,seed,depth,n=2048):
    p=W+name+'.png'
    if os.path.exists(p): return p
    r=random.Random(seed); tone=np.full((n,n),128,np.uint8); line=np.zeros((n,n),np.uint8); win=np.zeros((n,n),np.uint8)
    def cut(x,y,w,h,d):
        if d==0 or min(w,h)<70 or (d<depth-2 and r.random()<.16):
            tone[y:y+h,x:x+w]=r.choice([92,112,122,128,134,140,160]); 
            line[y:y+8,x:x+w]=255; line[y:y+h,x:x+8]=255
            if w>110 and h>110 and r.random()<.3:   # hatch / vent
                a,b=w//4,h//4
                tone[y+b:y+h-b,x+a:x+w-a]=70 if r.random()<.5 else 165
                for k in range(y+b,y+h-b,26): line[k:k+9,x+a:x+w-a]=200
            if w>130 and r.random()<.45:
                k=y+h//2
                for q in range(x+24,x+w-34,40):
                    if r.random()<.7: win[k:k+15,q:q+24]=r.randint(120,255)
            return
        if w>h*r.uniform(.7,1.4):
            c=int(w*r.uniform(.3,.7)); cut(x,y,c,h,d-1); cut(x+c,y,w-c,h,d-1)
        else:
            c=int(h*r.uniform(.3,.7)); cut(x,y,w,c,d-1); cut(x,y+c,w,h-c,d-1)
    cut(0,0,n,n,depth)
    Image.merge('RGB',[Image.fromarray(a) for a in(tone,line,win)]).save(p)
    return p
def link(o):
    bpy.context.scene.collection.objects.link(o); return o
def mat_hull(name,col,col2=None,metal=.3,rough=.45,scale=.25,line=.6,tonev=.5,win=0,wincol=(1,.8,.5),coat=0,tex='p1',wear=.5):
    m=bpy.data.materials.new(name); m.use_nodes=True; t=m.node_tree; N=t.nodes; L=t.links
    b=N.get('Principled BSDF') or next(x for x in N if x.type=='BSDF_PRINCIPLED')
    tc=N.new('ShaderNodeTexCoord'); mp=N.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(scale,)*3
    L.new(tc.outputs['Object'],mp.inputs[0])
    im=N.new('ShaderNodeTexImage'); im.image=bpy.data.images.load(W+tex+'.png',check_existing=True); im.image.colorspace_settings.name='Non-Color'
    im.projection='BOX'; im.projection_blend=.02; L.new(mp.outputs[0],im.inputs[0])
    s=N.new('ShaderNodeSeparateColor'); L.new(im.outputs[0],s.inputs[0])
    ns=N.new('ShaderNodeTexNoise'); ns.inputs['Scale'].default_value=1.3; ns.inputs['Detail'].default_value=9; L.new(tc.outputs['Object'],ns.inputs['Vector'])
    def math_(op,a,bv,c=None):
        q=N.new('ShaderNodeMath'); q.operation=op
        for i,v in enumerate((a,bv,c)):
            if v is None: continue
            if isinstance(v,(int,float)): q.inputs[i].default_value=v
            else: L.new(v,q.inputs[i])
        return q.outputs[0]
    # brightness = 1 + (tone-.5)*tonev*2 - line + grime
    br=math_('MULTIPLY_ADD',s.outputs[0],tonev*2,1-tonev)
    br=math_('SUBTRACT',br,math_('MULTIPLY',s.outputs[1],line))
    gr=math_('MULTIPLY_ADD',ns.outputs[0],wear*1.6,1-wear*.8)
    br=math_('MAXIMUM',math_('MULTIPLY',br,gr),.03)
    mx=N.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; mx.inputs[0].default_value=1
    ci=[i for i in mx.inputs if i.type=='RGBA']; co=[o for o in mx.outputs if o.type=='RGBA'][0]
    ci[0].default_value=(*col,1); L.new(br,ci[1]); L.new(co,b.inputs['Base Color'])
    b.inputs['Metallic'].default_value=metal
    L.new(math_('MULTIPLY_ADD',ns.outputs[0],.35,rough-.17),b.inputs['Roughness'])
    if coat: b.inputs['Coat Weight'].default_value=coat; b.inputs['Coat Roughness'].default_value=.08
    bp=N.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=.35; bp.inputs['Distance'].default_value=.03; bp.invert=True
    L.new(s.outputs[1],bp.inputs['Height']); L.new(bp.outputs[0],b.inputs['Normal'])
    if win:
        b.inputs['Emission Color'].default_value=(*wincol,1); L.new(math_('MULTIPLY',s.outputs[2],win),b.inputs['Emission Strength'])
    return m
def mat_plain(name,col,metal=0,rough=.4,coat=0):
    m=bpy.data.materials.new(name); m.use_nodes=True; b=next(x for x in m.node_tree.nodes if x.type=='BSDF_PRINCIPLED')
    b.inputs['Base Color'].default_value=(*col,1); b.inputs['Metallic'].default_value=metal; b.inputs['Roughness'].default_value=rough; b.inputs['Coat Weight'].default_value=coat
    return m
def mat_glow(name,col,s):
    m=bpy.data.materials.new(name); m.use_nodes=True; t=m.node_tree; t.nodes.clear()
    e=t.nodes.new('ShaderNodeEmission'); e.inputs[0].default_value=(*col,1); e.inputs[1].default_value=s
    o=t.nodes.new('ShaderNodeOutputMaterial'); t.links.new(e.outputs[0],o.inputs[0]); return m
class Part:
    """collects geometry into one mesh per material"""
    def __init__(s,name): s.name=name; s.b={}
    def bm(s,m):
        if m.name not in s.b: s.b[m.name]=(bmesh.new(),m)
        return s.b[m.name][0]
    def box(s,m,c,d,rot=None,taper=None):
        M=Matrix.Translation(c)@(Euler(rot).to_matrix().to_4x4() if rot else Matrix())@Matrix.Diagonal((*d,1))
        r=bmesh.ops.create_cube(s.bm(m),size=1)
        if taper:
            for v in r['verts']:
                if v.co.z>0: v.co.x*=taper[0]; v.co.y*=taper[1]
        for v in r['verts']: v.co=M@v.co
    def cyl(s,m,c,r1,r2,h,axis='Y',seg=32,caps=True):
        R={'Y':Matrix.Rotation(-math.pi/2,4,'X'),'X':Matrix.Rotation(math.pi/2,4,'Y'),'Z':Matrix()}[axis]
        bmesh.ops.create_cone(s.bm(m),cap_ends=caps,segments=seg,radius1=r1,radius2=r2,depth=h,matrix=Matrix.Translation(c)@R)
    def sph(s,m,c,r,sc=(1,1,1),seg=40):
        bmesh.ops.create_uvsphere(s.bm(m),u_segments=seg,v_segments=seg//2,radius=r,matrix=Matrix.Translation(c)@Matrix.Diagonal((*sc,1)))
    def torus(s,m,c,R,r,rz=1,axis='Y',seg=160,ms=20,w=1):
        b=s.bm(m); rings=[]
        for i in range(seg):
            a=2*math.pi*i/seg; ring=[]
            for j in range(ms):
                q=2*math.pi*j/ms; rr=R+r*math.cos(q); h=r*w*math.sin(q)
                p=(rr*math.cos(a),h,rr*math.sin(a)*rz) if axis=='Y' else (rr*math.cos(a),rr*math.sin(a)*rz,h)
                ring.append(b.verts.new(Vector(p)+Vector(c)))
            rings.append(ring)
        for i in range(seg):
            for j in range(ms): b.faces.new((rings[i][j],rings[i][(j+1)%ms],rings[(i+1)%seg][(j+1)%ms],rings[(i+1)%seg][j]))
    def arc(s,m,c,R,r,rz,a0,a1,w=1,seg=64,ms=16):
        '''part of a ring, from angle a0 to a1 in degrees, tapering at both ends'''
        b=s.bm(m); rings=[]
        for i in range(seg+1):
            t=i/seg; a=math.radians(a0+(a1-a0)*t); k=min(1,.12+6*min(t,1-t)); ring=[]
            for j in range(ms):
                q=2*math.pi*j/ms; rr=R+r*k*math.cos(q); h=r*k*w*math.sin(q)
                ring.append(b.verts.new(Vector((rr*math.cos(a),h,rr*math.sin(a)*rz))+Vector(c)))
            rings.append(ring)
        for A,B in zip(rings,rings[1:]):
            for j in range(ms): b.faces.new((A[j],A[(j+1)%ms],B[(j+1)%ms],B[j]))
        b.faces.new(rings[0]); b.faces.new(rings[-1])
    def sweep(s,m,pts,w,h,up=(0,0,1),mirror=False):
        '''rounded bar along a list of points'''
        b=s.bm(m); up=Vector(up)
        for sg in ((1,-1) if mirror else (1,)):
            P=[Vector((sg*x,y,z)) for x,y,z in pts]; rings=[]
            for i,p in enumerate(P):
                d=(P[min(i+1,len(P)-1)]-P[max(i-1,0)]).normalized(); u=d.cross(up).normalized(); v=u.cross(d)
                rings.append([b.verts.new(p+u*w/2*math.copysign(abs(math.cos(a))**.5,math.cos(a))+v*h/2*math.copysign(abs(math.sin(a))**.5,math.sin(a))) for a in [2*math.pi*(k+.5)/12 for k in range(12)]])
            for A,B in zip(rings,rings[1:]):
                for k in range(12): b.faces.new((A[k],A[(k+1)%12],B[(k+1)%12],B[k]))
            b.faces.new(rings[0]); b.faces.new(rings[-1])
    def loft(s,m,secs,n=8,e=2.0,phase=0,mirror=False):
        """secs: (y,cx,cz,halfw,halfh[,e])"""
        b=s.bm(m); 
        for sg in ((1,-1) if mirror else (1,)):
            rings=[]
            for q in secs:
                y,cx,cz,w,h=q[:5]; ee=q[5] if len(q)>5 else e; ring=[]
                for i in range(n):
                    a=2*math.pi*(i+phase)/n; c_,s_=math.cos(a),math.sin(a)
                    x=math.copysign(abs(c_)**(2/ee),c_)*w; z=math.copysign(abs(s_)**(2/ee),s_)*h
                    ring.append(b.verts.new((sg*(cx+x),y,cz+z)))
                rings.append(ring)
            for A,B in zip(rings,rings[1:]):
                for i in range(n): b.faces.new((A[i],A[(i+1)%n],B[(i+1)%n],B[i]))
            b.faces.new(rings[0]); b.faces.new(rings[-1])
    def poly(s,m,pts,th,mirror=False):
        """flat plate from (x,y,z) outline extruded in z"""
        b=s.bm(m)
        for sg in ((1,-1) if mirror else (1,)):
            T=[b.verts.new((sg*x,y,z+th/2)) for x,y,z in pts]; B=[b.verts.new((sg*x,y,z-th/2)) for x,y,z in pts]
            b.faces.new(T); b.faces.new(B[::-1]); k=len(pts)
            for i in range(k): b.faces.new((T[i],T[(i+1)%k],B[(i+1)%k],B[i]))
    def greeb(s,ms,rng,cen,size,n,hmax,normal='X',sc=1):
        """scatter small boxes on a rectangle; size=(u along Y, v)"""
        for _ in range(n):
            y=cen[1]+rng.uniform(-.5,.5)*size[0]; v=rng.uniform(-.5,.5)*size[1]
            a=rng.choice([.06,.1,.16,.3,.5])*sc; b_=rng.choice([.04,.07,.12,.2])*sc; h=rng.uniform(.15,1)*hmax; m=rng.choice(ms)
            if abs(normal[0]=='X' or normal=='-X') : 
                sg=-1 if normal=='-X' else 1; s.box(m,(cen[0]+sg*h/2,y,cen[2]+v),(h,a,b_))
            else:
                sg=-1 if normal=='-Z' else 1; s.box(m,(cen[0]+v,y,cen[2]+sg*h/2),(b_,a,h))
    def done(s,bevel=.02,smooth=35):
        root=link(bpy.data.objects.new(s.name,None))
        for k,(b,m) in s.b.items():
            bmesh.ops.recalc_face_normals(b,faces=b.faces); me=bpy.data.meshes.new(s.name+k); 
            for f in b.faces: f.smooth=True
            for e in b.edges:
                if len(e.link_faces)==2 and e.calc_face_angle(0)>math.radians(smooth): e.smooth=False
            b.to_mesh(me); b.free(); me.materials.append(m); o=link(bpy.data.objects.new(s.name+k,me)); o.parent=root
            if bevel and m.node_tree.nodes.get('Emission') is None:
                d=o.modifiers.new('b','BEVEL'); d.width=bevel; d.segments=2; d.limit_method='ANGLE'; d.angle_limit=math.radians(40); d.harden_normals=True
        return root
def copy(root,loc,rot=(0,0,0),sc=1):
    r=link(bpy.data.objects.new(root.name+'c',None)); r.location=loc; r.rotation_euler=rot; r.scale=(sc,)*3
    for c in root.children: 
        o=link(c.copy()); o.parent=r
    return r
