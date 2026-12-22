"""Writes game/textures: hull panels, rock, fire noise, the blue nebula and the planet.

    v/bin/python art/src/build_textures.py            everything
    v/bin/python art/src/build_textures.py nebula     one of: tiles nebula planet
"""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from shapes import *
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../game/textures/')
def normal(h,k):
    dx=(np.roll(h,-1,1)-np.roll(h,1,1))*k; dy=(np.roll(h,-1,0)-np.roll(h,1,0))*k; n=np.stack([-dx,dy,np.ones_like(h)],2); n/=np.linalg.norm(n,axis=2,keepdims=True)
    return (n*127.5+127.5).astype(np.uint8)
def fbm(n,power,seed):
    f=np.fft.fftfreq(n)*n; r=np.hypot(*np.meshgrid(f,f)); r[0,0]=1; g=np.random.default_rng(seed); a=np.fft.ifft2(np.fft.fft2(g.standard_normal((n,n)))*r**-power).real.astype(np.float32)
    a[...]=(a-a.mean())/a.std(); return a
def tiles():
    a=np.array(Image.open(panels('p1',3,9))); Image.fromarray(a).save(OUT+'panels.png')
    h=a[...,0].astype(np.float32)/255*.5-a[...,1].astype(np.float32)/255; h=(h+np.roll(h,1,0)+np.roll(h,1,1)+np.roll(np.roll(h,1,0),1,1))/4
    Image.fromarray(normal(h,1.1)).save(OUT+'panels_normal.png')
    n=1024; h=fbm(n,1.7,1)*.6-abs(fbm(n,1.5,2))*.5; Image.fromarray(normal(h,3.2)).save(OUT+'rock_normal.png')
    v=np.clip(.55+.16*h+.05*fbm(n,.9,5),0,1); t=fbm(n,2,7)*.03; Image.fromarray((np.stack([v*(1+t),v*.95,v*(.9-t)],2).clip(0,1)*255).astype(np.uint8)).save(OUT+'rock.png')
    f=[fbm(512,1.6,s) for s in(11,12,13)]; Image.fromarray((np.stack([np.clip(.5+x*.2,0,1) for x in f],2)*255).astype(np.uint8)).save(OUT+'noise.png')
    y,x=np.mgrid[-1:1:256j,-1:1:256j]; r=np.hypot(x,y); s=np.clip(1-r,0,1)**2; Image.fromarray((np.dstack([np.full((256,256,3),1.),s])*255).astype(np.uint8)).save(OUT+'soft.png')
def pano(build,w,name,spp=4):
    clear(); sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.samples=spp; sc.cycles.use_denoising=False; sc.cycles.device='CPU'
    wd=bpy.data.worlds.new('w'); sc.world=wd; wd.use_nodes=True; t=wd.node_tree; t.nodes.clear(); N,L=t.nodes,t.links; tc=N.new('ShaderNodeTexCoord')
    def noise(sc_,det,off,dist=0,st=(1,1,1),rough=.6):
        m=N.new('ShaderNodeMapping'); m.inputs['Location'].default_value=off; m.inputs['Scale'].default_value=st; L.new(tc.outputs['Generated'],m.inputs[0])
        n=N.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=sc_; n.inputs['Detail'].default_value=det; n.inputs['Roughness'].default_value=rough; n.inputs['Distortion'].default_value=dist; L.new(m.outputs[0],n.inputs['Vector']); return n.outputs[0]
    def ramp(f,lo,hi,col):
        r=N.new('ShaderNodeValToRGB'); r.color_ramp.interpolation='EASE'; e=r.color_ramp.elements; e[0].position=lo; e[0].color=(0,0,0,1); e[1].position=hi; e[1].color=(*col,1); L.new(f,r.inputs[0]); return r.outputs[0]
    def mix(a,b,mode='ADD'):
        m=N.new('ShaderNodeMix'); m.data_type='RGBA'; m.blend_type=mode; m.inputs[0].default_value=1; ci=[i for i in m.inputs if i.type=='RGBA']; L.new(a,ci[0]); L.new(b,ci[1]); return [o for o in m.outputs if o.type=='RGBA'][0]
    bg=N.new('ShaderNodeBackground'); L.new(build(noise,ramp,mix),bg.inputs[0]); o=N.new('ShaderNodeOutputWorld'); L.new(bg.outputs[0],o.inputs[0])
    c=bpy.data.cameras.new('c'); c.type='PANO'; c.panorama_type='EQUIRECTANGULAR'; q=link(bpy.data.objects.new('c',c)); q.rotation_euler=(math.pi/2,0,-math.pi/2); sc.camera=q
    sc.render.resolution_x=w; sc.render.resolution_y=w//2; sc.view_settings.view_transform='Raw'; sc.render.image_settings.file_format='OPEN_EXR'; f=W+name+'.exr'; sc.render.filepath=f; bpy.ops.render.render(write_still=True)
    im=bpy.data.images.load(f); im.colorspace_settings.name='Non-Color'; a=np.empty(w*(w//2)*4,np.float32); im.pixels.foreach_get(a); return a.reshape(w//2,w,4)[::-1,:,:3]
def nebula():
    # the blue nebula
    def b(noise,ramp,mix):
        k=lambda c,a:tuple(x*a for x in c)
        n=mix(mix(ramp(noise(1.9,12,(3,1,2),.5),.48,.78,k((.05,.33,.85),.8)),ramp(noise(1.5,12,(9,4,1),.6),.45,.8,k((.02,.5,.5),.65))),ramp(noise(1.1,8,(5,7,3),.3),.4,.8,k((.22,.05,.4),.5)))
        return mix(n,ramp(noise(3.2,13,(1,8,6),.9),.36,.62,(1,1,1)),'MULTIPLY')
    a=np.sqrt(np.clip(pano(b,4096,'nebula'),0,1)); a=a*255+np.random.default_rng(1).random(a.shape,np.float32); Image.fromarray(a.clip(0,255).astype(np.uint8)).save(OUT+'nebula.webp',quality=95,method=4)
def planet():
    def b(noise,ramp,mix):
        cl=ramp(noise(2.6,15,(2,1,4),.9,(1,1,2.4),.62),.45,.68,(1,0,0)); land=ramp(noise(1.7,14,(7,3,1),.3,(1,1,1),.58),.52,.58,(0,1,0)); d=ramp(noise(5,12,(1,2,9),.4),.2,.8,(0,0,1))
        return mix(mix(cl,land),d)
    a=pano(b,4096,'planet'); Image.fromarray((a.clip(0,1)*255).astype(np.uint8)).save(OUT+'planet.png')
if __name__=='__main__':
    for n,f in dict(tiles=tiles,nebula=nebula,planet=planet).items():
        if len(sys.argv)<2 or n in sys.argv[1:]: f(); print('TEX',n,flush=True)
