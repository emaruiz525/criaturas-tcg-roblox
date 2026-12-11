"""Genera src/shared/Datos/Colecciones.luau desde herramientas/colecciones.json:
las 225 cartas (2001-2075 anime, 3001-3075 fútbol, 4001-4075 básquetbol), sus rarezas nuevas y los 3 sobres."""
import json, os
raiz = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
cs = json.load(open(os.path.join(raiz, 'herramientas', 'colecciones.json')))
ETAPA = {'comun': 1, 'poco_comun': 2, 'rara': 2, 'arte_especial': 3, 'ilustracion': 3, 'neon': 3, 'antigua': 3}
def q(s): return json.dumps(s, ensure_ascii=False)
L = ['--!nocheck', '-- Generado por herramientas/datos_colecciones.py. No editar a mano.', 'return {', '\tcolecciones = {',
     '\t\t{ id = "anime", nombre = "Leyendas de Hoshizora", corto = "Anime", emoji = "🌸", desde = 2001, hasta = 2075 },',
     '\t\t{ id = "futbol", nombre = "Liga Estelar", corto = "Fútbol", emoji = "⚽", desde = 3001, hasta = 3075 },',
     '\t\t{ id = "basquet", nombre = "Liga Aro de Oro", corto = "Básquetbol", emoji = "🏀", desde = 4001, hasta = 4075 },',
     '\t},',
     '\trarezas = {',
     '\t\tilustracion = { nombre = "Ilustración especial", valor = 15, brillo = "#ff5ad1" },',
     '\t\tneon = { nombre = "Neón", valor = 25, brillo = "#ff9a3d" },',
     '\t\tantigua = { nombre = "Antigua", valor = 40, brillo = "#e8c27a" },',
     '\t},',
     '\tordenNuevas = { "ilustracion", "neon", "antigua" },',
     '\t-- por carta: ilustración ≈ 1 de cada 12 sobres, neón ≈ 1 de 25, antigua ≈ 1 de 40, mítica ≈ 1 de 150',
     '\tprobabilidades = { comun = 0.544, poco_comun = 0.28, rara = 0.12, arte_especial = 0.025, ilustracion = 0.0167, neon = 0.008, antigua = 0.005, mitica = 0.0013 },',
     '\tsobres = {',
     '\t\tanime = { nombre = "Sobre Leyendas de Hoshizora", corto = "Anime", costo = 5, mercado = 8, color = "#e5487a", coleccion = "anime" },',
     '\t\tfutbol = { nombre = "Sobre Liga Estelar", corto = "Fútbol", costo = 5, mercado = 8, color = "#ff7a1a", coleccion = "futbol" },',
     '\t\tbasquet = { nombre = "Sobre Liga Aro de Oro", corto = "Básquetbol", costo = 5, mercado = 8, color = "#8a4dff", coleccion = "basquet" },',
     '\t},', '\tcartas = {']
tot = {}
for c in cs: tot[c['coleccion']] = tot.get(c['coleccion'], 0) + 1
for c in cs:
    n = c['n']; r = c['rareza']
    tipo = 'mitica' if r == 'mitica' else ('despertar' if r in ('neon', 'antigua') else 'coleccion')
    fam = c['id'].split('_')[1] if c['coleccion'] == 'anime' else c['nombre'].split(' · ')[0]
    campos = [f'n = {n}', f'numero = {q(f"{n % 1000:03d}/{tot[c["coleccion"]]:03d}")}', f'nombre = {q(c["nombre"])}', f'tipo = {q(tipo)}', f'clase = {q(c["tipo"])}',
              f'rareza = {q(r)}', f'coleccion = {q(c["coleccion"])}', f'elemento = {q(c["elemento"])}', f'familia = {q(fam)}',
              f'brillable = {"true" if r in ("comun", "poco_comun", "rara") else "false"}']
    if r in ETAPA: campos.append(f'etapa = {ETAPA[r]}')
    if c.get('club'): campos.append(f'club = {q(c["club"])}')
    L.append(f'\t\t[{n}] = {{ ' + ', '.join(campos) + ' },')
L += ['\t},', '}']
open(os.path.join(raiz, 'src', 'shared', 'Datos', 'Colecciones.luau'), 'w').write('\n'.join(L) + '\n')
print(len(cs), 'cartas')
