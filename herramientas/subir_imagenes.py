"""Sube a Roblox (Open Cloud, tipo Image) las hojas de cartas de arte/hojas/ y guarda los IDs en herramientas/imagenes.json.
No vuelve a subir las que ya tienen ID. Uso: python3 herramientas/subir_imagenes.py"""
import json, os, sys, time, uuid, urllib.request
raiz = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
llave = os.environ.get('ROBLOX_API_KEY') or open(os.path.expanduser('~/.roblox_key')).read().strip()
USUARIO = '12143870341'
# Uso: subir_imagenes.py            -> hojas de cartas (arte/hojas -> imagenes.json)
#      subir_imagenes.py iconos     -> íconos de la interfaz (arte/iconos -> iconos.json)
tipo = sys.argv[1] if len(sys.argv) > 1 else 'hojas'
carpeta = os.path.join(raiz, 'arte', tipo)
destino = os.path.join(raiz, 'herramientas', 'imagenes.json' if tipo == 'hojas' else tipo + '.json')
ids = json.load(open(destino)) if os.path.exists(destino) else {}

def pedir(url, data=None, headers=None, method='GET'):
    h = {'x-api-key': llave}; h.update(headers or {})
    return json.load(urllib.request.urlopen(urllib.request.Request(url, data=data, headers=h, method=method), timeout=120))

def subir(ruta, nombre):
    b = uuid.uuid4().hex
    req = json.dumps({'assetType': 'Image', 'displayName': nombre, 'description': 'Criaturas TCG',
                      'creationContext': {'creator': {'userId': USUARIO}}})
    cuerpo = (f'--{b}\r\nContent-Disposition: form-data; name="request"\r\n\r\n{req}\r\n'
              f'--{b}\r\nContent-Disposition: form-data; name="fileContent"; filename="{os.path.basename(ruta)}"\r\nContent-Type: image/png\r\n\r\n').encode() \
        + open(ruta, 'rb').read() + f'\r\n--{b}--\r\n'.encode()
    op = pedir('https://apis.roblox.com/assets/v1/assets', cuerpo, {'Content-Type': f'multipart/form-data; boundary={b}'}, 'POST')
    nombre_op = op.get('path') or ('operations/' + op['operationId'])
    for _ in range(60):
        if op.get('done'):
            return op['response']['assetId']
        time.sleep(2)
        op = pedir('https://apis.roblox.com/assets/v1/' + nombre_op)
    raise RuntimeError('La subida no terminó: ' + nombre_op)

for f in sorted(os.listdir(carpeta)):
    if not f.endswith('.png'): continue
    clave = f[:-4]
    if clave in ids: continue
    try:
        ids[clave] = subir(os.path.join(carpeta, f), 'Criaturas TCG ' + clave)
        print('ok', clave, ids[clave]); json.dump(ids, open(destino, 'w'), indent=1)
    except Exception as e:
        print('error', clave, getattr(e, 'code', ''), (e.read()[:300] if hasattr(e, 'read') else e)); sys.exit(1)
print('Listo:', len(ids), 'imágenes')
if tipo != 'hojas':  # módulo para el juego con los IDs
    lineas = ['-- Generado por herramientas/subir_imagenes.py ' + tipo + '. No editar a mano.', 'return {']
    for k in sorted(ids): lineas.append(f'\t{k} = "rbxassetid://{ids[k]}",')
    lineas.append('}')
    open(os.path.join(raiz, 'src', 'client', 'Iconos.luau'), 'w').write('\n'.join(lineas) + '\n')
