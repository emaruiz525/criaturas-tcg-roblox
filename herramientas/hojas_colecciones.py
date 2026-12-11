"""Acomoda las 225 cartas de las colecciones nuevas en hojas de 12 (4 x 3, celdas de 240 x 336) como el Set Origen,
les da su número (anime 2001-2075, fútbol 3001-3075, básquetbol 4001-4075) y actualiza herramientas/mapa_hojas.json
y herramientas/colecciones.json. Después: subir_imagenes.py (sube solo las hojas nuevas) y generar_arte.py."""
import json, os
from PIL import Image
raiz = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
W, H, COLS, ROWS = 240, 336, 4, 3
BASE = {'anime': 2000, 'futbol': 3000, 'basquet': 4000}
cs = json.load(open(os.path.join(raiz, 'herramientas', 'colecciones.json')))
mapa = json.load(open(os.path.join(raiz, 'herramientas', 'mapa_hojas.json')))
cuenta = {}
for c in cs:
    cuenta[c['coleccion']] = cuenta.get(c['coleccion'], 0) + 1
    c['n'] = BASE[c['coleccion']] + cuenta[c['coleccion']]
hoja = max(v[0] for v in mapa['cartas'].values()) + 1
for i in range(0, len(cs), COLS * ROWS):
    lienzo = Image.new('RGB', (W * COLS, H * ROWS), (20, 16, 40))
    for k, c in enumerate(cs[i:i + COLS * ROWS]):
        im = Image.open(os.path.join(raiz, 'arte', 'colecciones', 'cartas', c['id'] + '.png')).convert('RGB')
        # recorte centrado de 2:3 a 5:7, sin deformar
        w, h = im.size; nh = int(w * H / W); top = (h - nh) // 2
        im = im.crop((0, top, w, top + nh)).resize((W, H), Image.LANCZOS)
        x, y = (k % COLS) * W, (k // COLS) * H
        lienzo.paste(im, (x, y))
        mapa['cartas'][str(c['n'])] = [hoja, x, y]
    lienzo.save(os.path.join(raiz, 'arte', 'hojas', f'hoja_{hoja:02d}.png'))
    print('hoja', hoja)
    hoja += 1
json.dump(mapa, open(os.path.join(raiz, 'herramientas', 'mapa_hojas.json'), 'w'))
json.dump(cs, open(os.path.join(raiz, 'herramientas', 'colecciones.json'), 'w'), ensure_ascii=False, indent=1)
print('cartas en el mapa:', len(mapa['cartas']))
