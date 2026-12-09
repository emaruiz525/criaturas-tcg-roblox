"""Arma el juego con Rojo y lo publica en Roblox con la API de Open Cloud.
Uso: python3 herramientas/publicar.py [--guardar]   (--guardar = guarda sin publicar)
La llave se lee de ~/.roblox_key o de la variable ROBLOX_API_KEY. Nunca va en el repositorio."""
import json, os, subprocess, sys, urllib.request
raiz = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
juego = json.load(open(os.path.join(raiz, 'herramientas', 'juego.json')))
llave = os.environ.get('ROBLOX_API_KEY') or open(os.path.expanduser('~/.roblox_key')).read().strip()
salida = os.path.expanduser('~/CriaturasTCG.rbxl')
rojo = os.environ.get('ROJO', os.path.expanduser('~/bin/rojo'))
subprocess.run([rojo, 'build', os.path.join(raiz, 'default.project.json'), '-o', salida], check=True)
tipo = 'Saved' if '--guardar' in sys.argv else 'Published'
url = f"https://apis.roblox.com/universes/v1/{juego['universeId']}/places/{juego['placeId']}/versions?versionType={tipo}"
req = urllib.request.Request(url, data=open(salida, 'rb').read(), method='POST',
                             headers={'x-api-key': llave, 'Content-Type': 'application/octet-stream'})
print(tipo, json.load(urllib.request.urlopen(req, timeout=120)))
