"""Las 3 colecciones nuevas (aprobadas el 10 de diciembre de 2026): 75 cartas cada una.
Todos los personajes, jugadores, clubes y equipos son inventados. Uso:
  python3 herramientas/colecciones.py lista            -> escribe herramientas/colecciones.json (datos de cada carta)
  python3 herramientas/colecciones.py generar [n] [prefijo]  -> genera hasta n imágenes que falten en arte/colecciones/cartas/
"""
import base64, json, os, sys, urllib.request
from concurrent.futures import ThreadPoolExecutor

raiz = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
carpeta = os.path.join(raiz, 'arte', 'colecciones', 'cartas')

REGLAS = (' Completely original character, not based on any existing anime, manga, game, comic, athlete, team or brand. Modest, fully covered outfit suitable for all ages. '
          'No text, no letters, no numbers, no signature, no logos, no crests, no sponsors, no watermark. Vertical trading card illustration, full-bleed, subject clearly readable at small size.')
EST = {
 'anime': 'Clean modern anime key-visual style: bright saturated colors, dynamic tilted camera angle, crisp thin lineart, glossy cel shading, glowing energy streaks and small flying shards. ',
 'tinta': 'Limited-palette ink illustration poster: black and white brush ink with fine hatching and screentone on a flat light grey background, one big rough pink-red circular sun behind the figure, swirling black ink smoke, only the sun in color. ',
 'neon': 'Neon line-art style: the whole subject drawn only with glowing orange, coral and warm gold neon tube lines on a pure black background with a subtle geometric asanoha pattern, strong glow and bloom, a glowing halo ring behind. ',
 'antigua': 'Antique card style: aged cream parchment paper with a thin decorative border and corner ornaments, the subject rendered as an intricate mosaic of stained-glass and patchwork fragments in deep teal, crimson, cream and gold, thin golden geometric circle lines, edges dissolving into scattered pixel squares, a dark red circle behind, flowers and leaves. ',
 'oleo': 'Expressive impasto oil painting style: thick palette-knife strokes of white and the club colors sweeping in a big dynamic wave around the player, parts of the body dissolving into splashes and streaks of paint, off-white textured canvas background, emotional and energetic. ',
 'doble': 'Editorial sports poster, double exposure: a huge monochrome black-and-white side profile portrait of the player blending into textured light grey paper, next to it a smaller full-body action shot of the same player where the only color is the club kit, faint scribbles and thin graphic lines, a giant faded abstract shape behind, film grain. ',
 'pop': 'Pop-art screen print card style: bold flat colors using the team colors plus black, visible halftone dots and slight color misregistration like a riso print, big graphic sunburst and stripe shapes behind, strong silhouette, streetwear magazine cover feel. ',
 'noventas': '1990s retro basketball card style: the player cut out over a loud 90s geometric background of neon zigzags, squiggles, triangles and confetti shapes, airbrushed glow around the figure, glossy and fun. ',
 'grunge': 'Grunge street poster style: black, white and grey illustration with bold red accents only, large red and white stripe blocks in the background, red paint splatter and distressed ink texture, high contrast anime-influenced rendering. ',
}

# ===================== Anime: Leyendas de Hoshizora =====================
HEROES = [
 ('kaede', 'Kaede', 'aire', 'an original wind swordswoman, long silver hair tied with a red cord, green eyes, teal long coat over a fitted bodysuit and long pants, glowing paper-talisman katana'),
 ('ren', 'Ren Takumi', 'fuego', 'an original young mecha pilot boy, spiky black hair, flight goggles, red and white pilot suit, his giant red mecha behind him'),
 ('mio', 'Mio Hanabi', 'luz', 'an original magical girl with orange twin hair buns, a firework wand, a long star-patterned dress with leggings and boots'),
 ('daichi', 'Daichi', 'tierra', 'an original mountain monk, shaved head, calm smile, earth-brown layered robes, stone prayer beads, fists wrapped in glowing rock'),
 ('yuna', 'Yūna', 'luz', 'an original idol singer, long pastel pink hair, a microphone made of light, cropped jacket over a long tiered stage dress'),
 ('kuro', 'Kuro', 'sombra', 'an original rival ninja boy, messy black hair, dark violet outfit, black scarf covering his mouth, shadow kunai'),
 ('aoi', 'Aoi', 'aire', 'an original celestial archer girl, long blue braid, white and sky-blue hakama outfit, a bow made of starlight'),
 ('hikari', 'Hikari', 'agua', 'an original temple healer girl, long black hair with floral ornaments, layered kimono, a water serpent spirit around her'),
 ('raiga', 'Raiga', 'fuego', 'an original tiger boxer boy, wild orange hair, tiger-stripe hoodie and shorts over leggings, flaming boxing gloves'),
 ('nanami', 'Nanami', 'sombra', 'an original spirit hunter girl, white bob haircut and fox ears, oversized white hoodie, baggy cargo pants, katana, a fox spirit companion'),
]
ESCENAS = [
 ('ciudad', 'Ciudad flotante de Hoshizora', 'aire', 'a city of pagodas and neon towers floating on islands above the clouds at sunset'),
 ('templo', 'Templo de los Talismanes', 'luz', 'a mountain temple covered in glowing paper talismans fluttering in the wind'),
 ('hangar', 'Hangar de los Mechas', 'fuego', 'a huge hangar with giant colorful mechas being repaired under bright lights'),
 ('escenario', 'Escenario de las Estrellas', 'luz', 'a dazzling concert stage with light beams and a cheering silhouette crowd'),
 ('bosque', 'Bosque de los Zorros', 'sombra', 'a misty night forest with stone lanterns and glowing fox spirit flames'),
 ('puente', 'Puente de los Cerezos', 'aire', 'a red arched bridge over a river under falling cherry blossoms'),
 ('mercado', 'Mercado de Linternas', 'fuego', 'a busy night market street with hundreds of paper lanterns and food stalls'),
 ('dojo', 'Dojo de la Montaña', 'tierra', 'a wooden dojo on a rocky mountain peak above a sea of clouds'),
 ('torre', 'Torre del Emperador', 'sombra', 'a dark spiked tower under a purple stormy sky with lightning'),
 ('lago', 'Lago del Dragón', 'agua', 'a calm turquoise lake with a giant dragon silhouette under the water'),
]
MITICAS_ANIME = [
 ('oboro', 'Emperador Oboro', 'sombra', 'an original masked shadow emperor in flowing black and gold armor, crown of dark flames, a giant moon behind'),
 ('seiryu', 'Seiryū, Dragona Azul', 'agua', 'a colossal azure eastern dragon coiling through storm clouds and waves'),
 ('suzaku', 'Suzaku, Ave Bermeja', 'fuego', 'a colossal vermilion phoenix bird of flames spreading its wings over a volcano'),
 ('byakko', 'Byakko, Tigre Blanco', 'aire', 'a colossal white tiger spirit with glowing blue stripes leaping through the wind'),
 ('genbu', 'Genbu, Tortuga Negra', 'tierra', 'a colossal black tortoise spirit with a mountain on its shell and a snake tail'),
]

def anime():
    cartas = []
    for hid, nombre, el, look in HEROES:
        cartas.append(dict(id=f'ani_{hid}_retrato', nombre=nombre, tipo='retrato', rareza='comun', elemento=el,
            prompt=EST['anime'] + f'Character portrait from the chest up with a confident expression, simple glowing background in {el}-themed colors. Subject: {nombre}, ' + look + '.'))
        cartas.append(dict(id=f'ani_{hid}_tecnica', nombre=f'{nombre} · Técnica', tipo='tecnica', rareza='rara', elemento=el,
            prompt=EST['anime'] + f'Full-body action shot unleashing a signature special technique with big {el} elemental effects. Subject: {nombre}, ' + look + '.'))
        cartas.append(dict(id=f'ani_{hid}_despertar', nombre=f'{nombre} Despertar', tipo='despertar', rareza='arte_especial', elemento=el,
            prompt=EST['anime'] + f'Epic awakened form: the character powered up with glowing eyes, enhanced armor details and a huge {el} aura, dramatic sky. Subject: {nombre}, ' + look + '.'))
        cartas.append(dict(id=f'ani_{hid}_tinta', nombre=f'{nombre} · Ilustración', tipo='ilustracion', rareza='ilustracion', elemento=el,
            prompt=EST['tinta'] + f'A huge shadowy spirit or creature made of ink looming behind. Subject: {nombre}, ' + look + '.'))
        cartas.append(dict(id=f'ani_{hid}_neon', nombre=f'{nombre} · Neón', tipo='neon', rareza='neon', elemento=el,
            prompt=EST['neon'] + f'Subject: {nombre}, ' + look + ', in a dynamic pose.'))
        cartas.append(dict(id=f'ani_{hid}_antigua', nombre=f'{nombre} · Antigua', tipo='antigua', rareza='antigua', elemento=el,
            prompt=EST['antigua'] + f'Subject: {nombre}, ' + look + ', in a calm elegant pose.'))
    for sid, nombre, el, desc in ESCENAS:
        cartas.append(dict(id=f'ani_esc_{sid}', nombre=nombre, tipo='escena', rareza='poco_comun', elemento=el,
            prompt=EST['anime'] + 'Background scene with no people, wide and atmospheric: ' + desc + '.'))
    for mid, nombre, el, desc in MITICAS_ANIME:
        cartas.append(dict(id=f'ani_mit_{mid}', nombre=nombre, tipo='mitica', rareza='mitica', elemento=el,
            prompt=EST['anime'] + 'Legendary mythic card with a golden radiant aura and epic scale: ' + desc + '.'))
    return cartas

# ===================== Deportes =====================
# club: id, nombre, colores para el uniforme (inventados), elemento
CLUBES = [
 ('volcan', 'Real Volcán', 'orange shirt with a navy diagonal sash, navy shorts', 'fuego'),
 ('marea', 'Marea FC', 'turquoise shirt with thin white wave stripes, white shorts', 'agua'),
 ('brisa', 'Atlético Brisa', 'sky blue shirt with a white chevron on the chest, sky blue shorts', 'aire'),
 ('granito', 'Unión Granito', 'stone grey shirt with green sleeves, green shorts', 'tierra'),
 ('cometa', 'Club Cometa', 'yellow shirt with black shoulder panels, black shorts', 'luz'),
 ('eclipse', 'Deportivo Eclipse', 'black shirt with a purple half-moon pattern, purple shorts', 'sombra'),
 ('halcones', 'Halcones del Desierto', 'sand beige shirt with red side stripes, red shorts', 'fuego'),
 ('aurora', 'Aurora United', 'pink shirt with white horizontal hoops, white shorts', 'luz'),
]
EQUIPOS = [
 ('fenix', 'Fénix Dorado', 'gold and white jersey with gold shorts', 'fuego'),
 ('relampagos', 'Relámpagos de Neón', 'electric blue jersey with yellow lightning trim', 'luz'),
 ('titanes', 'Titanes del Puerto', 'sea green and white jersey', 'agua'),
 ('coyotes', 'Coyotes Nocturnos', 'black jersey with orange trim', 'sombra'),
 ('condores', 'Cóndores de Altura', 'brown and cream jersey', 'aire'),
 ('volcanes', 'Volcanes', 'red and charcoal jersey', 'fuego'),
 ('orcas', 'Orcas del Golfo', 'navy and white jersey', 'agua'),
 ('tormenta', 'Tormenta', 'grey and sky blue jersey', 'aire'),
]
# 5 jugadores por club (el 5.º es el capitán): nombre y aspecto. Todos inventados.
FUT_JUG = {
 'volcan': [('Tito Barragán', 'striker', 'young latino man with short curly dark hair'), ('Iker Montaño', 'goalkeeper', 'tall man with a buzz cut and a beard'), ('Dámaso Ruiz', 'defender', 'broad-shouldered man with a shaved head'), ('Lucho Pérez', 'midfielder', 'slim young man with wavy hair in a man bun'), ('Gerardo «Lava» Ochoa', 'captain midfielder', 'veteran man with grey temples and a captain armband')],
 'marea': [('Kenji Arakawa', 'goalkeeper', 'young japanese man with neat black hair'), ('Bruno Salazar', 'defender', 'muscular man with long dark hair tied back'), ('Joaquín Mar', 'midfielder', 'freckled young man with red curly hair'), ('Ola Mensah', 'striker', 'tall young african man with short twists'), ('Santiago Coral', 'captain defender', 'man with a trimmed beard and a captain armband')],
 'brisa': [('Santi Olmedo', 'midfielder', 'young man with a short undercut and a headband'), ('Pablo Viento', 'goalkeeper', 'lanky young man with messy blond hair'), ('Nico Albarrán', 'defender', 'man with a long ponytail and stubble'), ('Thiago Celeste', 'striker', 'fast young man with dyed platinum hair'), ('Matías Ráfaga', 'captain striker', 'man with slicked-back hair and a captain armband')],
 'granito': [('Rocco Piedra', 'goalkeeper', 'huge bearded man with a bald head'), ('Esteban Roble', 'defender', 'stocky man with a flat-top haircut'), ('Aldo Cantera', 'midfielder', 'man with thick eyebrows and short wavy hair'), ('Moisés Sierra', 'striker', 'young indigenous man with long straight black hair'), ('Fermín Basalto', 'captain defender', 'tough veteran with a scar on his eyebrow and a captain armband')],
 'cometa': [('Leo Estrella', 'striker', 'young man with spiky bleached hair'), ('Óscar Halley', 'goalkeeper', 'tall man with sharp eyes and short hair'), ('Rafa Órbita', 'defender', 'man with cornrows'), ('Dani Fulgor', 'midfielder', 'smiling young man with dimples and curly hair'), ('Víctor Lucero', 'captain midfielder', 'experienced man with a goatee and a captain armband')],
 'eclipse': [('Noé Sombra', 'goalkeeper', 'pale young man with long black hair'), ('Lázaro Umbra', 'defender', 'tall serious man with a buzz cut'), ('Iván Noctis', 'midfielder', 'young man with a mullet'), ('Elías Luna', 'striker', 'agile young man with a high fade and a thin mustache'), ('Gael Penumbra', 'captain striker', 'confident man with dreadlocks tied up and a captain armband')],
 'halcones': [('Omar Duna', 'striker', 'young arab man with short wavy black hair'), ('Ramiro Arena', 'goalkeeper', 'sunburnt man with a thick mustache'), ('Hugo Cardón', 'defender', 'wide man with curly hair and a headband'), ('Samir Oasis', 'midfielder', 'slim young man with a neat beard'), ('Abel Sirocco', 'captain midfielder', 'leader with intense eyes, short beard and a captain armband')],
 'aurora': [('Martina Alba', 'striker', 'young woman with a high ponytail'), ('Sofía Rocío', 'goalkeeper', 'tall young woman with a short pixie cut'), ('Valentina Cielo', 'defender', 'strong young woman with braids'), ('Camila Amanecer', 'midfielder', 'young woman with curly hair and freckles'), ('Renata Aurora', 'captain midfielder', 'confident woman with a bun and a captain armband')],
}
BAS_JUG = {
 'fenix': [('Nia Okoro', 'point guard', 'young woman with long braids'), ('Tomás Ardiente', 'shooting guard', 'young man with a curly top fade'), ('Ike Soleil', 'small forward', 'tall young man with short locs'), ('Rubén Brasa', 'center', 'very tall man with a shaved head'), ('Marcus Fénix', 'captain power forward', 'veteran leader with a full beard and a headband')],
 'relampagos': [('Leo Vargas', 'small forward', 'young man with spiky hair'), ('Kai Voltio', 'point guard', 'quick young man with bleached tips'), ('Zara Destello', 'shooting guard', 'young woman with a high puff'), ('Otto Trueno', 'center', 'giant man with a buzz cut'), ('Diego Rayo', 'captain shooting guard', 'man with a lightning bolt shaved into his fade')],
 'titanes': [('Malik Reyes', 'center', 'tall man with a short high-top fade'), ('Lía Marina', 'point guard', 'young woman with a sleek ponytail'), ('Bo Ancla', 'power forward', 'burly man with a beard'), ('Andrés Puerto', 'small forward', 'lanky young man with curly hair'), ('Ezequiel Titán', 'captain center', 'massive veteran with a calm face')],
 'coyotes': [('Jace Aullido', 'shooting guard', 'young man with a mohawk'), ('Ximena Luna', 'point guard', 'young woman with two braids'), ('Rocco Nocturno', 'power forward', 'strong man with short hair'), ('Fede Penumbra', 'small forward', 'young man with a headband and long hair'), ('Coyo Ramírez', 'captain point guard', 'sharp-eyed man with a goatee')],
 'condores': [('Inti Mamani', 'small forward', 'young andean man with straight black hair'), ('Pacha Quispe', 'point guard', 'young woman with a long braid'), ('Andes Rojas', 'center', 'very tall man with a ponytail'), ('Tupa Huamán', 'shooting guard', 'agile young man with a buzz cut'), ('Cóndor Vilca', 'captain power forward', 'veteran with a headband and a calm smile')],
 'volcanes': [('Dante Magma', 'power forward', 'young man with red-dyed curls'), ('Ivy Ceniza', 'shooting guard', 'young woman with a short bob'), ('Gus Cráter', 'center', 'huge man with a thick beard'), ('Pedro Lava', 'point guard', 'short quick young man with a fade'), ('Santos Erupción', 'captain small forward', 'intense man with braids')],
 'orcas': [('Noah Delfín', 'point guard', 'young man with wavy blond hair'), ('Maya Coral', 'small forward', 'young woman with box braids'), ('Hank Arrecife', 'center', 'giant man with a buzz cut and a beard'), ('Toby Marea', 'shooting guard', 'freckled young man with red hair'), ('Oriol Orca', 'captain power forward', 'veteran with a shaved head and a smile')],
 'tormenta': [('Ray Ciclón', 'shooting guard', 'young man with a high top fade'), ('Lluvia Torres', 'point guard', 'young woman with a buzz cut'), ('Boris Granizo', 'center', 'very tall man with a crew cut'), ('Eli Nube', 'small forward', 'young man with silver-dyed hair'), ('Max Tempestad', 'captain power forward', 'leader with a beard and headband')],
}
LEYENDAS_FUT = [('El Mago Quintana', 'volcan', 'legendary retired playmaker, older man with long grey hair, juggling a golden ball'), ('Doña Paz Herrera', 'aurora', 'legendary retired woman striker with silver hair in a braid, scoring with a golden ball'), ('Tata Benítez', 'granito', 'legendary retired goalkeeper with a white beard, diving to save a golden ball')]
LEYENDAS_BAS = [('Big Mo Sarmiento', 'titanes', 'legendary retired center, older giant man with a grey beard, dunking a golden ball'), ('Reina Alcázar', 'fenix', 'legendary retired guard, woman with silver locs, shooting a golden ball'), ('El Profe Ugarte', 'coyotes', 'legendary retired player, older man with sharp eyes and a white mustache, spinning a golden ball')]

def deporte(pre, grupos, jugadores, leyendas, base_estilos, especial, deporte_txt):
    cartas = []
    accion = 'playing soccer' if deporte_txt == 'soccer' else 'playing basketball'
    for gi, (cid, cnombre, kit, el) in enumerate(grupos):
        js = jugadores[cid]
        for ji, (nombre, pos, look) in enumerate(js):
            est = base_estilos[(gi * 5 + ji) % len(base_estilos)]
            cap = ji == 4
            pose = 'a heroic captain pose, raising a fist and shouting to the team' if cap else f'a dynamic {accion} action pose as a {pos}'
            cartas.append(dict(id=f'{pre}_{cid}_{ji + 1}', nombre=nombre, tipo='capitan' if cap else 'jugador', rareza='rara' if cap else ('comun' if ji < 2 else 'poco_comun'), elemento=el, club=cnombre,
                prompt=EST[est] + f'Subject: {nombre}, an original fictional {deporte_txt} {pos}, {look}, wearing a {kit} with no logos and no numbers, {pose}.'))
        estrella = js[0] if pre == 'fut' else js[0]
        # neón y antigua: una por club, con su jugador estrella
        cartas.append(dict(id=f'{pre}_{cid}_neon', nombre=f'{estrella[0]} · Neón', tipo='neon', rareza='neon', elemento=el, club=cnombre,
            prompt=EST['neon'] + f'Subject: {estrella[0]}, an original fictional {deporte_txt} {estrella[1]}, {estrella[2]}, {accion} in mid-air.'))
        cartas.append(dict(id=f'{pre}_{cid}_antigua', nombre=f'{js[4][0]} · Antigua', tipo='antigua', rareza='antigua', elemento=el, club=cnombre,
            prompt=EST['antigua'].replace('in deep teal, crimson, cream and gold', 'in the club colors of his kit plus cream and gold') + f'Subject: {js[4][0]}, an original fictional {deporte_txt} {js[4][1]}, {js[4][2]}, clearly wearing his {kit} (not a robe, not a kimono, a sports kit) with no logos and no numbers, in a dignified pose holding a ball.'))
    # ilustración especial: 10 (los 8 delanteros/estrellas + 2 más)
    elegidos = [(g, jugadores[g[0]][0]) for g in grupos] + [(grupos[0], jugadores[grupos[0][0]][3]), (grupos[3], jugadores[grupos[3][0]][3])]
    for n, (g, j) in enumerate(elegidos):
        cartas.append(dict(id=f'{pre}_{g[0]}_ilus{n + 1}', nombre=f'{j[0]} · Ilustración', tipo='ilustracion', rareza='ilustracion', elemento=g[3], club=g[1],
            prompt=EST[especial] + f'Subject: {j[0]}, an original fictional {deporte_txt} {j[1]}, {j[2]}, wearing a {g[2]} with no logos and no numbers.'))
    # jugada estrella: 6 (arte especial) en el estilo base
    for i, (g, j) in enumerate([(grupos[k], jugadores[grupos[k][0]][3 if k % 2 else 2]) for k in range(6)]):
        cartas.append(dict(id=f'{pre}_{g[0]}_jugada', nombre=f'{j[0]} · Jugada estrella', tipo='jugada', rareza='arte_especial', elemento=g[3], club=g[1],
            prompt=EST[base_estilos[i % len(base_estilos)]] + f'An unforgettable spectacular play with a golden glow around the ball. Subject: {j[0]}, an original fictional {deporte_txt} {j[1]}, {j[2]}, wearing a {g[2]} with no logos and no numbers.'))
    for i, (nombre, cid, desc) in enumerate(leyendas):
        g = next(x for x in grupos if x[0] == cid)
        cartas.append(dict(id=f'{pre}_leyenda_{i + 1}', nombre=nombre, tipo='leyenda', rareza='mitica', elemento=g[3], club=g[1],
            prompt=EST[base_estilos[0]] + f'Legendary mythic card with a radiant golden aura and gold accents. Subject: {nombre}, an original fictional {desc}, wearing a {g[2]} with no logos and no numbers.'))
    return cartas

def todas():
    a = anime()
    f = deporte('fut', CLUBES, FUT_JUG, LEYENDAS_FUT, ['oleo'], 'doble', 'soccer')
    b = deporte('bas', EQUIPOS, BAS_JUG, LEYENDAS_BAS, ['pop', 'noventas'], 'grunge', 'basketball')
    for c in a: c['coleccion'] = 'anime'
    for c in f: c['coleccion'] = 'futbol'
    for c in b: c['coleccion'] = 'basquet'
    return a, f, b

def generar_una(c, llave):
    ruta = os.path.join(carpeta, c['id'] + '.png')
    if os.path.exists(ruta): return 'ya'
    body = json.dumps({'model': 'gpt-image-2', 'prompt': c['prompt'] + REGLAS, 'size': '1024x1536', 'quality': 'medium', 'n': 1}).encode()
    req = urllib.request.Request('https://api.openai.com/v1/images/generations', data=body, method='POST', headers={'Authorization': 'Bearer ' + llave, 'Content-Type': 'application/json'})
    for intento in range(2):
        try:
            r = json.load(urllib.request.urlopen(req, timeout=170))
            open(ruta, 'wb').write(base64.b64decode(r['data'][0]['b64_json'])); return 'ok'
        except Exception as e:
            err = f"{getattr(e, 'code', '')} {(e.read()[:200] if hasattr(e, 'read') else e)}"
    return 'error ' + err

if __name__ == '__main__':
    a, f, b = todas()
    if sys.argv[1] == 'lista':
        json.dump(a + f + b, open(os.path.join(raiz, 'herramientas', 'colecciones.json'), 'w'), ensure_ascii=False, indent=1)
        from collections import Counter
        for nom, l in (('anime', a), ('futbol', f), ('basquet', b)):
            print(nom, len(l), dict(Counter(c['rareza'] for c in l)), 'ids únicos:', len({c['id'] for c in l}))
    else:
        os.makedirs(carpeta, exist_ok=True)
        llave = open(os.path.expanduser('~/.openai_key')).read().strip()
        n = int(sys.argv[2]) if len(sys.argv) > 2 else 6
        pre = sys.argv[3] if len(sys.argv) > 3 else ''
        faltan = [c for c in a + f + b if c['id'].startswith(pre) and not os.path.exists(os.path.join(carpeta, c['id'] + '.png'))][:n]
        with ThreadPoolExecutor(max_workers=8) as ex:
            for c, res in zip(faltan, ex.map(lambda c: generar_una(c, llave), faltan)):
                print(res, c['id'], flush=True)
        print('faltan', len([c for c in a + f + b if not os.path.exists(os.path.join(carpeta, c['id'] + '.png'))]))
