"""Genera los íconos ilustrados de la interfaz con la API de imágenes de OpenAI (fondo transparente)
y los deja en arte/iconos/<nombre>.png a 256x256. No vuelve a generar los que ya existen.
Uso: python3 herramientas/generar_iconos.py"""
import base64, io, json, os, sys, urllib.request
from PIL import Image

raiz = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
carpeta = os.path.join(raiz, 'arte', 'iconos')
os.makedirs(carpeta, exist_ok=True)
llave = os.environ.get('OPENAI_API_KEY') or open(os.path.expanduser('~/.openai_key')).read().strip()

ESTILO = ('A single glossy 3D cartoon game UI icon, chunky rounded shapes, bright saturated colors, soft highlights, '
          'thick dark outline, centered, isolated on a flat solid pure magenta (#FF00FF) background with nothing else, no shadow on the background, no text, no letters, no numbers, '
          'mobile game style. Subject: ')
ICONOS = {
    'tienda': 'a small cute shop storefront with a striped orange awning and a purple door',
    'sobres': 'a shiny sealed trading card booster pack, orange and purple foil, with sparkles',
    'album': 'a purple ring binder album with colorful trading cards peeking out',
    'gradeo': 'a clear plastic graded card slab with a gold star medal on top',
    'misiones': 'a clipboard checklist with a green check mark and a small target',
    'logros': 'a golden trophy cup with a star',
    'regalo': 'a gift box with a pink ribbon bow, opening with sparkles',
    'construir': 'a crossed hammer and paint roller',
    'dinero': 'a thick stack of green paper money bills with a band',
    'prueba': 'a green potion test tube with bubbles',
    'empleado': 'a friendly shop worker cap and a name badge',
    'nivel': 'a bright blue star with an upward arrow',
    'calle': 'a tiny friendly street with two colorful little shops side by side and a red map pin above',
    'duelo': 'two trading cards crossed like swords with yellow lightning sparks between them',
    'intercambio': 'two trading cards with green circular swap arrows around them',
    'cardshow': 'a festive convention tent with a striped roof, flags and trading cards on a table',
    'temporada': 'a calendar page with a snowflake and a small star',
}

def quitar_fondo(rgb):
    # El modelo no da fondo transparente: pedimos fondo magenta y lo borramos desde las orillas
    from PIL import ImageDraw, ImageFilter
    w, h = rgb.size
    marca = rgb.copy()
    for xy in [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1), (w // 2, 0), (w // 2, h - 1), (0, h // 2), (w - 1, h // 2)]:
        if marca.getpixel(xy) != (0, 255, 1):
            ImageDraw.floodfill(marca, xy, (0, 255, 1), thresh=90)
    px, pm = rgb.load(), marca.load()
    alfa = Image.new('L', (w, h), 255); pa = alfa.load()
    for y in range(h):
        for x in range(w):
            if pm[x, y] == (0, 255, 1):
                pa[x, y] = 0
    alfa = alfa.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(1))
    out = rgb.convert('RGBA'); out.putalpha(alfa)
    return out

def generar(nombre, tema):
    cuerpo = json.dumps({'model': 'gpt-image-2', 'prompt': ESTILO + tema, 'size': '1024x1024', 'quality': 'medium', 'n': 1}).encode()
    req = urllib.request.Request('https://api.openai.com/v1/images/generations', data=cuerpo, method='POST',
                                 headers={'Authorization': 'Bearer ' + llave, 'Content-Type': 'application/json'})
    r = json.load(urllib.request.urlopen(req, timeout=170))
    img = quitar_fondo(Image.open(io.BytesIO(base64.b64decode(r['data'][0]['b64_json']))).convert('RGB'))
    bbox = img.getbbox()
    if bbox: img = img.crop(bbox)
    lado = max(img.size)
    lienzo = Image.new('RGBA', (lado, lado), (0, 0, 0, 0)); lienzo.paste(img, ((lado - img.size[0]) // 2, (lado - img.size[1]) // 2))
    lienzo.resize((256, 256), Image.LANCZOS).save(os.path.join(carpeta, nombre + '.png'))

solo = sys.argv[1:]
for nombre, tema in ICONOS.items():
    if solo and nombre not in solo: continue
    if os.path.exists(os.path.join(carpeta, nombre + '.png')): continue
    try:
        generar(nombre, tema); print('ok', nombre, flush=True)
    except Exception as e:
        print('error', nombre, getattr(e, 'code', ''), (e.read()[:300] if hasattr(e, 'read') else e), flush=True)
