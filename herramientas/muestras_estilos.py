"""Muestras de estilos de carta y de sobres para aprobar. Uso: python3 herramientas/muestras_estilos.py [nombre ...]"""
import base64, io, json, os, sys, urllib.request
from PIL import Image, ImageDraw, ImageFilter
raiz = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
out = os.path.join(raiz, 'arte', 'colecciones')
os.makedirs(out, exist_ok=True)
llave = open(os.path.expanduser('~/.openai_key')).read().strip()
REGLAS = (' Completely original character, not based on any existing anime, comic, game, athlete or brand. Modest, fully covered outfit suitable for all ages. '
          'No text, no letters, no numbers, no signature, no logos, no watermark. Vertical trading card illustration, full-bleed.')
CARTAS = {
 'futbol_c': 'Minimalist editorial sports photograph style with long-exposure motion blur: the player stands still and razor sharp in the center, calm intense gaze off to the side, while ghostly blurred trails of other players in the same kit sweep past on both sides, soft overcast pale grey-white background, muted monochrome palette dominated by the club color teal blue, shallow depth of field, film grain, quiet and elegant, lots of negative space. Subject: Santi Olmedo, an original fictional young midfielder with dark slicked-back hair, wearing a plain teal blue long-sleeve kit with no logos, no crest, no sponsor, no numbers.',
 'futbol_d': 'Expressive impasto oil painting style: thick palette-knife strokes of white, deep navy and bright orange paint sweeping in a big diagonal wave around the player, the lower body dissolving into splashes and streaks of paint, off-white textured canvas background, dynamic and emotional. Subject: Tito Barragán, an original fictional young latino striker with short curly dark hair, leaping with arms wide open and head tilted back celebrating a goal, plain navy and orange kit with no logos, no crest, no sponsor, no numbers.',
 'futbol_a': 'Modern chrome trading card style inspired by premium chrome sports cards: the player cut out cleanly from the waist up in a confident pose with arms crossed and a slight smile, crisp studio lighting with strong rim light, background made of sharp abstract geometric shards in the club colors orange and navy with prismatic rainbow refractor light streaks and a metallic chrome sheen, clean empty band at the bottom of the card. Subject: Tito Barragán, an original fictional young latino striker with short curly dark hair, orange and navy kit with no logos, no crest, no sponsor.',
 'futbol_b': 'Bold comic-book card style: thick confident ink outlines, flat cel shading with halftone dot shadows, exaggerated dynamic foreshortened action pose striking the ball toward the viewer, radiating action lines and a solid flat color burst background in sky blue and white, a few graphic speed shapes, punchy and readable at small size. Subject: Santi Olmedo, an original fictional midfielder with a short undercut and headband, sky blue and white kit with no logos, no crest, no sponsor.',
 'basquet_a': 'Pop-art screen print card style: bold flat colors in red, golden yellow and black, visible halftone dots and slight color misregistration like a riso print, big graphic sunburst and stripe shapes behind, strong silhouette, streetwear magazine cover feel. Subject: Nia Okoro, an original fictional point guard with long braids, red and gold jersey with no logos, doing a low crossover dribble and looking straight at the viewer.',
 'basquet_b': '1990s retro basketball card style: the player cut out mid-air over a loud 90s geometric background of neon zigzags, squiggles, triangles and confetti shapes in teal, purple and hot pink, airbrushed glow around the figure, glossy and fun. Subject: Malik Reyes, an original fictional tall center with a short high-top fade, sea green and white jersey with no logos, grabbing a rebound with both hands above his head.',
 'anime_base': 'Clean modern anime key-visual style: bright saturated sky blue background with white clouds, dynamic tilted camera angle, crisp thin lineart, glossy cel shading, speed lines and glowing energy streaks, shards flying. Subject: Kaede, an original wind swordswoman, long silver hair with a red cord, teal long coat over a fitted bodysuit and long pants, holding a glowing paper-talisman katana mid-slash in the air, wind ribbons swirling, determined green eyes.',
 'anime_especial': 'Limited-palette ink illustration poster: black and white brush ink with fine hatching and screentone on a flat light grey background, one big rough pink-red circular sun behind the figure, a huge shadowy spirit beast made of swirling black ink smoke looming behind with glowing white eyes, chain hanging from it. Subject: Nanami, an original spirit hunter girl with white bob haircut and fox ears, oversized white hoodie and baggy cargo pants, chunky sneakers, katana at her hip, calm stare, a tiny white fox companion with a bandana sitting at her feet; the giant shadow beast is a nine-tailed fox spirit.',
 'futbol_especial': 'Editorial sports poster, double exposure: a huge monochrome black-and-white side profile portrait of the player filling the left side, blending into textured paper; next to it a smaller full-body action shot of the same player running with the ball, the only color being his orange-and-navy kit; faint handwritten scribbles and thin graphic lines, a giant faded number shape in the background, light grey paper texture, film grain. Subject: Tito Barragán, an original fictional young latino striker with short curly dark hair and a determined look, kit with no logos, no crests, no sponsors.',
 'basquet_especial': 'Grunge street poster style: black, white and grey illustration with bold red accents only, large red and white stripe blocks in the background, red paint splatter and distressed ink texture, high contrast anime-influenced rendering. Subject: Nia Okoro, an original fictional basketball point guard, long braided hair, intense red-glowing eyes, wearing a cropped-sleeve red warm-up jacket with white stars over a full jersey and long shorts, holding a basketball on her shoulder, wrist tape, confident pose.',
 'neon': 'Neon line-art style: the whole figure drawn only with glowing orange, coral and warm gold neon tube lines on a pure black background with a subtle geometric asanoha pattern, strong glow and bloom, a glowing halo ring behind. Subject: Leo Vargas, an original fictional basketball small forward with spiky hair, mid-air holding a glowing basketball above his head about to dunk, jersey and shorts, intense stare.',
 'antigua': 'Antique card style: aged cream parchment paper with a thin decorative border and corner ornaments, the figure rendered as an intricate mosaic of stained-glass and patchwork fragments in deep teal, crimson, cream and gold, with thin golden geometric circle lines, the edges dissolving into scattered pixel squares, a dark red circle behind, flowers and leaves. Subject: Hikari, an original temple healer girl with long black hair and floral hair ornaments, eyes closed, wearing a layered kimono, a long water dragon serpent made of mosaic coiling around her.',
}
SOBRES = {
 'sobre_anime': 'an original anime heroine with long silver hair and a teal coat swinging a glowing talisman katana among cherry petals and a floating city at sunset, pink to violet holographic foil with sparkles. Bold stylized title text "CRIATURAS TCG" and under it "LEYENDAS DE HOSHIZORA", small text "SOBRE ANIME" at the bottom',
 'sobre_futbol': 'an original fictional soccer striker in an orange and navy kit with no logos, leaping to celebrate, painted with thick expressive oil paint strokes, orange and navy metallic foil. Bold stylized title text "CRIATURAS TCG" and under it "LIGA ESTELAR", small text "SOBRE FÚTBOL" at the bottom',
 'sobre_basquet': 'an original fictional basketball player in a gold jersey with no logos dunking, pop-art halftone sunburst and 90s neon zigzag shapes, purple and gold metallic foil. Bold stylized title text "CRIATURAS TCG" and under it "LIGA ARO DE ORO", small text "SOBRE BÁSQUETBOL" at the bottom',
 'sobre_origen': 'a cute fiery axolotl creature with glowing ember gills bursting out of the wrapper art, orange to purple gradient foil, sparkles. Bold stylized title text "CRIATURAS TCG" and under it "SET ORIGEN", small text "SOBRE BÁSICO" at the bottom',
 'sobre_premium': 'a majestic golden phoenix creature with flower feathers, shiny gold and deep purple holographic foil, light rays and stars. Bold stylized title text "CRIATURAS TCG" and under it "PREMIUM", small text "MEJORES PROBABILIDADES" at the bottom',
 'sobre_navidad': 'a cozy christmas creature: a little deer spirit with glowing antlers and a red scarf in falling snow, red and green foil with gold ribbons and christmas lights. Bold stylized title text "CRIATURAS TCG" and under it "NAVIDAD", small text "EDICIÓN DE TEMPORADA" at the bottom',
}
SOBRE_BASE = ('Product shot of a single trading card booster pack seen straight from the front, vertical, centered, glossy metallic foil wrapper with crimped zigzag sealed edges at the top and bottom and subtle side seams, soft studio reflections, '
              'isolated on a flat solid pure magenta (#FF00FF) background with nothing else. Wrapper art: ')
def quitar_fondo(rgb):
    w, h = rgb.size; marca = rgb.copy()
    for xy in [(0,0),(w-1,0),(0,h-1),(w-1,h-1),(w//2,0),(w//2,h-1),(0,h//2),(w-1,h//2)]:
        if marca.getpixel(xy) != (0,255,1): ImageDraw.floodfill(marca, xy, (0,255,1), thresh=90)
    alfa = Image.new('L', (w,h), 255); pa, pm = alfa.load(), marca.load()
    for y in range(h):
        for x in range(w):
            if pm[x,y] == (0,255,1): pa[x,y] = 0
    alfa = alfa.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(1))
    o = rgb.convert('RGBA'); o.putalpha(alfa); return o.crop(o.getbbox())
def generar(nombre, prompt, sobre):
    body = json.dumps({'model': 'gpt-image-2', 'prompt': prompt, 'size': '1024x1536', 'quality': 'medium', 'n': 1}).encode()
    req = urllib.request.Request('https://api.openai.com/v1/images/generations', data=body, method='POST', headers={'Authorization': 'Bearer ' + llave, 'Content-Type': 'application/json'})
    r = json.load(urllib.request.urlopen(req, timeout=170))
    im = Image.open(io.BytesIO(base64.b64decode(r['data'][0]['b64_json']))).convert('RGB')
    (quitar_fondo(im) if sobre else im).save(os.path.join(out, nombre + '.png'))
solo = sys.argv[1:]
for k, v in list(CARTAS.items()) + list(SOBRES.items()):
    if solo and k not in solo: continue
    if os.path.exists(os.path.join(out, k + '.png')): continue
    sobre = k.startswith('sobre_')
    try:
        generar(k, (SOBRE_BASE + v) if sobre else (v + REGLAS), sobre); print('ok', k, flush=True)
    except Exception as e:
        print('error', k, getattr(e, 'code', ''), (e.read()[:300] if hasattr(e, 'read') else e), flush=True)
