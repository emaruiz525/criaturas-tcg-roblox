from playwright.sync_api import sync_playwright
from PIL import Image
import os
N={'tienda':'Miniatura_1_Abre_tu_tienda','misterio':'Miniatura_2_Que_saldra','diez':'Miniatura_3_Gradeo_10','todas':'Miniatura_4_Coleccionalas_todas','elige':'Miniatura_5_Cual_abres'}
S='/mnt/user-data/outputs/Lanzamiento/'
with sync_playwright() as p:
    b=p.chromium.launch(); pg=b.new_page(viewport={'width':1920,'height':1080}); pg.goto('file:///home/claude/mini3d/comp.html'); pg.wait_for_timeout(2500)
    for k,n in N.items():
        pg.locator(f'#{k} .m').screenshot(path='/tmp/x.png'); Image.open('/tmp/x.png').convert('RGB').save(S+n+'.jpg',quality=92)
        print(n,os.path.getsize(S+n+'.jpg')//1024,'KB')
    pg.locator('#icono .m').screenshot(path='/tmp/x.png'); Image.open('/tmp/x.png').convert('RGB').resize((512,512),Image.LANCZOS).save(S+'Icono_Criaturas_TCG_Tendero.png')
    b.close()
c=Image.new('RGB',(1544,1310))
for i,n in enumerate(N.values()): c.paste(Image.open(S+n+'.jpg').resize((768,432)),((i%2)*772,(i//2)*436))
c.paste(Image.open(S+'Icono_Criaturas_TCG_Tendero.png').resize((430,430)),(772,872)); c.save('/tmp/comp.png')
