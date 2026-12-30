import bpy, math, sys, os
from mathutils import Vector, Euler, Matrix
D='/home/claude/mini3d/'; C='/home/claude/material/cartas/'; S='/home/claude/material/Roblox/arte/iconos/sobre_'
R=math.radians
def hx(h): 
    h=h.lstrip('#'); v=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    return tuple(((x+.055)/1.055)**2.4 if x>.04045 else x/12.92 for x in v)+(1,)
def limpia():
    bpy.ops.wm.read_factory_settings(use_empty=True)
MAT={}
def mat(color,rug=.38,emi=0):
    k=(color,rug,emi)
    if k in MAT:
        try: MAT[k].name; return MAT[k]
        except ReferenceError: pass
    m=bpy.data.materials.new('m'); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value=hx(color); b.inputs['Roughness'].default_value=rug
    if emi: b.inputs['Emission Color'].default_value=hx(color); b.inputs['Emission Strength'].default_value=emi
    MAT[k]=m; return m
def matimg(f,emi=.25,rug=.3):
    m=bpy.data.materials.new('i'); m.use_nodes=True; n=m.node_tree.nodes; l=m.node_tree.links; b=n['Principled BSDF']
    t=n.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(f,check_existing=True); t.extension='CLIP'
    l.new(t.outputs['Color'],b.inputs['Base Color']); l.new(t.outputs['Alpha'],b.inputs['Alpha']); l.new(t.outputs['Color'],b.inputs['Emission Color'])
    b.inputs['Emission Strength'].default_value=emi; b.inputs['Roughness'].default_value=rug; return m
def pon(o,padre,loc=(0,0,0),rot=(0,0,0)):
    o.parent=padre; o.location=loc; o.rotation_euler=[R(x) for x in rot]; return o
def vacio(padre=None,loc=(0,0,0),rot=(0,0,0)):
    e=bpy.data.objects.new('e',None); bpy.context.collection.objects.link(e); return pon(e,padre,loc,rot)
def caja(tam,color,padre=None,loc=(0,0,0),rot=(0,0,0),bisel=.09,m=None):
    bpy.ops.mesh.primitive_cube_add(size=1); o=bpy.context.object; o.data.transform(Matrix.Diagonal((*tam,1)))
    if bisel: b=o.modifiers.new('b','BEVEL'); b.width=min(bisel,min(tam)*.45); b.segments=5
    o.data.materials.append(m or mat(color)); bpy.ops.object.shade_smooth(); 
    if bisel: o.modifiers.new('w','WEIGHTED_NORMAL')
    return pon(o,padre,loc,rot)
def plano(f,alto,padre=None,loc=(0,0,0),rot=(0,0,0),emi=.25,canto='#f5ead0',grosor=.03):
    """imagen parada mirando a -Y"""
    im=bpy.data.images.load(f,check_existing=True); w=alto*im.size[0]/im.size[1]
    e=vacio(padre,loc,rot)
    me=bpy.data.meshes.new('p'); me.from_pydata([(-w/2,0,-alto/2),(w/2,0,-alto/2),(w/2,0,alto/2),(-w/2,0,alto/2)],[],[(0,1,2,3)]); uv=me.uv_layers.new()
    for i,c in enumerate([(0,0),(1,0),(1,1),(0,1)]): uv.data[i].uv=c
    o=bpy.data.objects.new('p',me); bpy.context.collection.objects.link(o); me.materials.append(matimg(f,emi)); pon(o,e,(0,-grosor,0))
    if canto: caja((w*.97,grosor*1.4,alto*.975),canto,e,(0,0,0),bisel=.02)
    return e
def pelo_picos(cab,color,sem=1):
    import random; r=random.Random(sem)
    caja((1.36,1.3,.5),color,cab,(0,.06,.5),bisel=.24); caja((1.34,.5,.95),color,cab,(0,.46,.14),bisel=.22)
    for i in range(9):
        a=-80+i*20; x=.62*math.sin(R(a)); 
        caja((.3,.34,.62),color,cab,(x,-.5+.1*abs(x),.52+r.uniform(-.05,.05)),(18+r.uniform(-8,8),-a*.35,r.uniform(-12,12)),bisel=.14)
    for i in range(7):
        caja((.34,.4,.6),color,cab,(-.55+i*.18,.0+r.uniform(-.2,.3),.8),(r.uniform(-28,20),-40+i*13,0),bisel=.15)
def coletas(cab,color):
    caja((1.36,1.3,.46),color,cab,(0,.05,.5),bisel=.22); caja((1.34,.5,1.1),color,cab,(0,.46,.08),bisel=.22)
    for i in range(5): caja((.34,.26,.42),color,cab,(-.5+i*.25,-.56,.44),(12,(-2+i)*-8,0),bisel=.12)
    for s in(-1,1):
        caja((.42,.42,.42),'#ff5fa2',cab,(s*.82,.2,.42),(0,s*20,0),bisel=.16); caja((.46,.46,1.15),color,cab,(s*1.06,.22,-.2),(0,s*-14,0),bisel=.2)
def gorra(cab,color,vis):
    caja((1.42,1.38,.52),color,cab,(0,.02,.56),bisel=.25); caja((1.3,.95,.12),vis,cab,(0,-.86,.4),(-7,0,0),bisel=.06); caja((.2,.2,.1),vis,cab,(0,0,.85),bisel=.05)
    plano(D+'estrella.png',.42,cab,(0,-.69,.62),emi=.5,canto=None)
def persona(loc=(0,0,0),rot=(0,0,0),piel='#ffcf9e',playera='#6c3ce0',manga=None,pant='#2b3a67',cara='feliz',pelo=None,
            bd=(0,0,0),bi=(0,0,0),cab=(0,0,0),pd=(0,0,0),pi=(0,0,0),mandil=None,torso=(0,0,0)):
    """personaje de bloques propio, mira a -Y. bd/bi = giro del brazo derecho/izquierdo (del personaje)"""
    raiz=vacio(None,loc,rot); T=vacio(raiz,(0,0,2),torso)
    caja((1.9,.98,1.95),playera,T,(0,0,1),bisel=.14)
    if mandil:
        caja((1.5,.12,1.5),mandil,T,(0,-.5,.72),bisel=.05); caja((.7,.1,.45),'#ffffff',T,(0,-.57,.45),bisel=.05); plano(D+'estrella.png',.5,T,(0,-.6,1.12),emi=.4,canto=None)
        for s in(-1,1): caja((.16,1.06,.7),mandil,T,(s*.5,0,1.72),bisel=.05)
    H=vacio(T,(0,0,2.62),cab)
    bpy.ops.mesh.primitive_cylinder_add(radius=.64,depth=1.2,vertices=64); h=bpy.context.object
    b=h.modifiers.new('b','BEVEL'); b.width=.24; b.segments=8; b.limit_method='ANGLE'; h.data.materials.append(mat(piel)); bpy.ops.object.shade_smooth(); pon(h,H)
    # cara pegada a la curva de la cabeza
    n=24; A=R(56); vs=[];fs=[]
    for i in range(n+1):
        a=-A+2*A*i/n; vs+=[(.652*math.sin(a),-.652*math.cos(a),-.56),(.652*math.sin(a),-.652*math.cos(a),.52)]
    for i in range(n): fs.append((2*i,2*i+2,2*i+3,2*i+1))
    me=bpy.data.meshes.new('c'); me.from_pydata(vs,[],fs); uv=me.uv_layers.new(); k=0
    for i in range(n):
        for c in((i/n,0),((i+1)/n,0),((i+1)/n,1),(i/n,1)): uv.data[k].uv=c; k+=1
    o=bpy.data.objects.new('c',me); bpy.context.collection.objects.link(o); me.materials.append(matimg(D+cara+'.png',0,.5)); 
    for q in me.polygons: q.use_smooth=True
    pon(o,H)
    if pelo: pelo(H)
    manos={}
    for s,g,nom in((-1,bd,'d'),(1,bi,'i')):
        P=vacio(T,(s*1.42,0,1.72),g); caja((.88,.92,1.15),manga or playera,P,(0,0,-.32),bisel=.16); caja((.84,.88,1.05),piel,P,(0,0,-1.18),bisel=.2); manos[nom]=vacio(P,(0,0,-1.75))
    for s,g in((-1,pd),(1,pi)):
        P=vacio(raiz,(s*.5,0,2),g); caja((.93,.95,1.5),pant,P,(0,0,-.72),bisel=.12); caja((.95,1.05,.5),'#f4f4f8',P,(0,-.04,-1.72),bisel=.14)
    return dict(raiz=raiz,T=T,H=H,**manos)
def luz(tipo,loc,e,tam=4,color='#ffffff',mira=(0,0,3)):
    d=bpy.data.lights.new('l',tipo); d.energy=e; d.color=hx(color)[:3]
    if tipo=='AREA': d.size=tam
    o=bpy.data.objects.new('l',d); bpy.context.collection.objects.link(o); o.location=loc; o.rotation_euler=(Vector(mira)-Vector(loc)).to_track_quat('-Z','Y').to_euler(); return o
def camara(loc,mira,mm=45):
    c=bpy.data.cameras.new('c'); c.lens=mm; o=bpy.data.objects.new('c',c); bpy.context.collection.objects.link(o); o.location=loc; o.rotation_euler=(Vector(mira)-Vector(loc)).to_track_quat('-Z','Y').to_euler(); bpy.context.scene.camera=o
def render(nombre,esc=1.0,muestras=48,fondo=True,mundo='#bcd4ff',fuerza=.8):
    s=bpy.context.scene; w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=hx(mundo); w.node_tree.nodes['Background'].inputs[1].default_value=fuerza
    s.render.engine='CYCLES'; s.cycles.samples=muestras; s.cycles.use_denoising=True; s.cycles.max_bounces=4; s.cycles.transparent_max_bounces=12
    s.render.film_transparent=fondo; s.view_settings.view_transform='Standard'; s.render.resolution_x=int(1920*esc); s.render.resolution_y=int(1080*esc); s.render.image_settings.file_format='PNG'; s.render.image_settings.color_mode='RGBA'
    s.render.filepath=D+'out/'+nombre+'.png'; bpy.ops.render.render(write_still=True)
MORENO=lambda c:pelo_picos(c,'#3a2216',3)
DUENO=dict(piel='#f2b98a',playera='#ffffff',manga='#ffffff',mandil='#6c3ce0',pant='#2b2f55',pelo=lambda c:(caja((1.34,.5,.8),'#3a2216',c,(0,.44,.1),bisel=.2),gorra(c,'#6c3ce0','#ffc42e')))
