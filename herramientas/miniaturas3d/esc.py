from lib import *
import sys
q=sys.argv[1]; esc=float(sys.argv[2]); m=int(sys.argv[3])
CLIENTE=dict(piel='#f7c6a0',playera='#13b5a6',pant='#3b3f6b',pelo=lambda c:pelo_picos(c,'#d9822b',5))
NINA=dict(piel='#8d5a3a',playera='#ff7a3d',pant='#5a3fa8',pelo=lambda c:coletas(c,'#20141c'))
CHICO=dict(piel='#c98d62',playera='#e8425a',pant='#2b3a67',pelo=lambda c:pelo_picos(c,'#1d1a2b',9))
limpia()
if q=='misterio':
    p=persona(loc=(0,0,0),rot=(0,0,16),cara='picaro',torso=(6,0,0),cab=(0,-6,4),bd=(-62,0,4),bi=(-80,0,34),**DUENO)
    bpy.context.view_layer.update(); h=p['i'].matrix_world.translation
    plano(D+'misterio.png',3.3,None,(h.x+.15,h.y+.75,h.z+1.0),(0,8,8),emi=.6,canto='#201040')
    luz('AREA',(-6,-8,9),800,5); luz('AREA',(6,-7,4),500,4,'#c58bff'); luz('AREA',(2,7,8),900,5,'#ffd23d')
    camara((2.3,-9.8,4.7),(2.3,0,3.95),40)
elif q=='todas':
    p=persona(loc=(-1.2,-3.4,0),rot=(0,0,-20),cara='feliz',cab=(0,8,0),bd=(-150,0,24),bi=(0,-18,0),**NINA)
    c=persona(loc=(-10,-3.2,0),rot=(0,0,22),cara='wow',cab=(0,-6,0),bd=(168,0,14),bi=(168,0,-14),**CLIENTE)
    luz('AREA',(-6,-9,10),1500,6); luz('AREA',(4,8,8),900,5,'#ff9bd8')
    camara((-5.6,-15,4.6),(-5.6,0,4.5),40)
elif q=='diez':
    p=persona(loc=(0,0,0),rot=(0,0,-16),cara='wow',cab=(2,8,0),bd=(-84,0,-30),bi=(172,0,-20),**DUENO)
    bpy.context.view_layer.update(); h=p['d'].matrix_world.translation
    plano(D+'slab.png',4.2,None,(h.x-.35,h.y+.75,h.z+1.05),(0,-7,-8),emi=.3,canto='#e8edf8',grosor=.07)
    luz('AREA',(-7,-8,8),900,5); luz('AREA',(5,-7,7),450,4,'#ffe3a0'); luz('AREA',(0,7,8),1100,5,'#ffd23d')
    camara((-2.9,-10.8,4.8),(-2.9,0,4.1),40)
elif q=='tienda':
    caja((40,30,.2),'#c9a27a',None,(0,4,-.1),bisel=0)
    for i in range(20): caja((.04,30,.02),'#a07c58',None,(-19+i*2,4,.01),bisel=0)
    caja((40,.4,16),'#8f7be8',None,(0,9.5,8),bisel=0); caja((40,.5,1.1),'#4a2fae',None,(0,9.2,.5),bisel=0)
    packs=['origen','futbol','anime','basquet','navidad','premium']
    for k,x in enumerate((-10.2,-3.4,3.4,10.2)):
        caja((6.2,1.5,.3),'#7a4a28',None,(x,8.3,.6)); caja((6.2,.2,8.6),'#94602f',None,(x,9,4.6),bisel=.04)
        for s in(-1,1): caja((.25,1.6,8.8),'#7a4a28',None,(x+s*3.1,8.3,4.6),bisel=.05)
        for f,z in enumerate((.9,3.5,6.1)):
            caja((6,1.5,.22),'#a86d38',None,(x,8.3,z),bisel=.04)
            for i in range(4): plano(S+packs[(k*2+f+(i//2))%6]+'.png',2.05,None,(x-2.1+i*1.4,7.7,z+1.18),(-6,0,0),emi=.35,canto=None)
        caja((6.4,1.7,.3),'#6c3ce0',None,(x,8.3,9.1))
    # mostrador
    caja((8.6,2.2,2.7),'#5b36c9',None,(2.6,1.2,1.35),bisel=.12); caja((9,2.6,.28),'#ffc42e',None,(2.6,1.2,2.8),bisel=.1)
    for i in range(3): plano(D+'estrella.png',1.1,None,(.2+i*2.4,.05,1.4),emi=.4,canto=None)
    caja((1.5,1.2,.9),'#e9ecf5',None,(5.4,1.4,3.35),bisel=.14); caja((1.2,.12,.8),'#27304f',None,(5.4,1.1,4.05),(-18,0,0),bisel=.05)
    p=persona(loc=(1.8,4,0.35),rot=(0,0,-14),cara='feliz',cab=(0,5,0),bd=(-152,0,-6),bi=(-40,0,10),**DUENO)
    plano(C+'201.png',2.5,p['d'],(0,-.05,-.95),(152,0,8),emi=.5,canto='#ffc42e')
    persona(loc=(-3.6,-3.6,0),rot=(0,0,158),cara='feliz',bd=(170,0,14),bi=(0,10,0),**CLIENTE)
    persona(loc=(-7.2,-1.0,0),rot=(0,0,118),cara='wow',bi=(-120,0,0),bd=(-120,0,0),**NINA)
    persona(loc=(8.6,.2,0),rot=(0,0,-52),cara='wow',bi=(165,0,-10),bd=(165,0,10),**CHICO)
    luz('AREA',(-6,-8,14),2600,8); luz('AREA',(8,-4,13),1500,7,'#ffe2b8'); luz('AREA',(0,5,14),900,8)
    camara((-1.2,-15.5,6.4),(.6,2,4.3),36)
elif q=='elige':
    caja((40,.4,16),'#3a1f7a',None,(0,2,5),bisel=0)
    filas=[(5.2,['origen','futbol','anime','basquet']),(1.2,['navidad','origen','anime','futbol'])]
    for z,ps in filas:
        caja((30,2.4,.34),'#a4672f',None,(0,.9,z),bisel=.08); caja((30,.12,.5),'#ffc42e',None,(0,-.32,z),bisel=.04)
        for i,n in enumerate(ps): plano(S+n+'.png',3.35,None,(-7.9+i*2.45,.5,z+1.9),(-5,0,0),emi=.4,canto=None)
    A=vacio(None,(4.9,-3.6,1.7),(0,-34,0)); caja((1.5,1.5,5),'#ffffff',A,(0,0,-2.7),bisel=.25); caja((1.45,1.45,1.9),'#f2b98a',A,(0,0,.6),bisel=.36); caja((.5,.6,1.2),'#f2b98a',A,(-.75,-.5,1.2),(0,20,0),bisel=.2)
    plano(S+'premium.png',4.6,None,(3.0,-3.0,5.0),(-4,9,-8),emi=.75,canto='#ffc42e')
    luz('AREA',(-6,-9,10),1200,6); luz('AREA',(4.5,-1.2,4.3),260,4,'#c07bff',mira=(4.5,3,4)); luz('AREA',(8,-8,7),500,4,'#ffd9b0')
    camara((-.7,-14.6,4.9),(-.7,0,4.95),35)
render(q,esc,m,fondo=q not in('tienda','elige'),mundo='#cfe0ff',fuerza=.7)
