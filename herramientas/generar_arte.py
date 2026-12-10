"""Genera src/shared/Datos/ArteCartas.luau a partir de herramientas/imagenes.json (IDs de Roblox)
y herramientas/mapa_hojas.json (dónde está cada carta dentro de su hoja)."""
import json, os
raiz = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ids = json.load(open(os.path.join(raiz, 'herramientas', 'imagenes.json')))
mapa = json.load(open(os.path.join(raiz, 'herramientas', 'mapa_hojas.json')))
L = ['--!nocheck', '-- Generado por herramientas/generar_arte.py. No editar a mano.', 'return {',
     f'\tancho = {mapa["w"]}, alto = {mapa["h"]},', '\thojas = {']
for k in sorted(ids): L.append(f'\t\t[{int(k.split("_")[1])}] = "rbxassetid://{ids[k]}",')
L.append('\t},'); L.append('\tcartas = {')
for n, (h, x, y) in sorted(mapa['cartas'].items(), key=lambda t: int(t[0])): L.append(f'\t\t[{n}] = {{ {h}, {x}, {y} }},')
L += ['\t},', '}']
open(os.path.join(raiz, 'src', 'shared', 'Datos', 'ArteCartas.luau'), 'w').write('\n'.join(L) + '\n')
print('ArteCartas.luau:', len(mapa['cartas']), 'cartas en', len(ids), 'hojas')
