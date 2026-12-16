#!/usr/bin/env python3
"""Entrega 8 · Crea en Roblox los productos (gemas, paquete de inicio) y los pases de Criaturas TCG,
y escribe sus números en src/shared/Productos.luau.

Uso:
    python3 herramientas/crear_productos.py --revisar   # solo revisa que la llave tenga permiso (no crea nada)
    python3 herramientas/crear_productos.py             # crea lo que falte (busca por nombre: no duplica)

La llave se lee de ~/.roblox_key (nunca se imprime ni se sube al repo).
Permisos que necesita la llave para Criaturas TCG: developer-product (read, write) y game-pass (read, write).
"""
import json
import os
import re
import sys
import urllib.error
import urllib.request
import uuid

UNIVERSO = 10782997387
BASE = "https://apis.roblox.com"
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PRODUCTOS_LUAU = os.path.join(RAIZ, "src", "shared", "Productos.luau")


def llave():
    with open(os.path.expanduser("~/.roblox_key"), encoding="utf-8") as f:
        return f.read().strip()


def pedir(metodo, ruta, campos=None):
    url = BASE + ruta
    cab = {"x-api-key": llave()}
    datos = None
    if campos is not None:
        frontera = uuid.uuid4().hex
        partes = []
        for k, v in campos.items():
            partes.append(f"--{frontera}\r\nContent-Disposition: form-data; name=\"{k}\"\r\n\r\n{v}\r\n")
        partes.append(f"--{frontera}--\r\n")
        datos = "".join(partes).encode("utf-8")
        cab["Content-Type"] = f"multipart/form-data; boundary={frontera}"
    req = urllib.request.Request(url, data=datos, headers=cab, method=metodo)
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            cuerpo = r.read().decode("utf-8")
            return r.status, (json.loads(cuerpo) if cuerpo else {})
    except urllib.error.HTTPError as e:
        cuerpo = e.read().decode("utf-8", "replace")
        return e.code, {"error": cuerpo[:300]}


def listar(ruta, clave):
    todos, token = [], ""
    while True:
        st, j = pedir("GET", ruta + "?pageSize=50" + (f"&pageToken={token}" if token else ""))
        if st != 200:
            return st, j
        todos += j.get(clave, [])
        token = j.get("nextPageToken") or ""
        if not token:
            return 200, todos


def limpio(t):
    """Roblox puede rechazar emojis en nombres: se mandan sin ellos."""
    return re.sub(r"\s+", " ", re.sub(r"[^\w\s$%+,.()/:-]", "", t, flags=re.UNICODE)).strip()


def leer_catalogo():
    """Saca de Productos.luau los productos y pases con su nombre, precio y descripción."""
    txt = open(PRODUCTOS_LUAU, encoding="utf-8").read()
    productos, pases = [], []
    for m in re.finditer(r'\{ id = "(\w+)", nombre = "([^"]+)"[^\n]*?robux = (\d+), (productId|passId) = (\d+)', txt):
        ident, nombre, robux, tipo, actual = m.group(1), m.group(2), int(m.group(3)), m.group(4), int(m.group(5))
        d = re.search(r'desc = "([^"]+)"', txt[m.start(): txt.find("},", m.start())])
        desc = d.group(1) if d else f"Paquete de {nombre} para Criaturas TCG"
        item = {"id": ident, "nombre": limpio(nombre), "robux": robux, "actual": actual, "desc": limpio(desc)}
        (productos if tipo == "productId" else pases).append(item)
    m = re.search(r'Productos.INICIO = \{\s*id = "inicio", nombre = "([^"]+)", robux = (\d+), productId = (\d+)', txt)
    if m:
        d = re.search(r'desc = "([^"]+)"', txt[m.start(): txt.find("}", m.start())])
        productos.append({"id": "inicio", "nombre": limpio(m.group(1)), "robux": int(m.group(2)), "actual": int(m.group(3)), "desc": limpio(d.group(1) if d else m.group(1))})
    return productos, pases


def escribir_id(ident, campo, numero):
    txt = open(PRODUCTOS_LUAU, encoding="utf-8").read()
    patron = re.compile(r'(id = "' + re.escape(ident) + r'"[^\n]*?' + campo + r' = )\d+')
    nuevo, n = patron.subn(lambda m: m.group(1) + str(numero), txt, count=1)
    if n != 1:
        raise SystemExit(f"No encontré {ident} en Productos.luau")
    open(PRODUCTOS_LUAU, "w", encoding="utf-8").write(nuevo)


def main():
    solo_revisar = "--revisar" in sys.argv
    rp = f"/developer-products/v2/universes/{UNIVERSO}/developer-products"
    rg = f"/game-passes/v1/universes/{UNIVERSO}/game-passes"
    st1, prods = listar(rp + "/creator", "developerProducts")
    st2, pases_rb = listar(rg + "/creator", "gamePasses")
    print(f"Productos: {'OK' if st1 == 200 else 'SIN PERMISO (' + str(st1) + ')'} · Pases: {'OK' if st2 == 200 else 'SIN PERMISO (' + str(st2) + ')'}")
    if st1 != 200 or st2 != 200:
        print("La llave necesita developer-product (read, write) y game-pass (read, write) para Criaturas TCG.")
        sys.exit(1)
    print(f"En Roblox ya hay {len(prods)} producto(s) y {len(pases_rb)} pase(s).")
    if solo_revisar:
        return
    por_nombre_p = {p.get("name"): p for p in prods}
    por_nombre_g = {g.get("name"): g for g in pases_rb}
    productos, pases = leer_catalogo()
    for p in productos:
        ya = por_nombre_p.get(p["nombre"])
        if ya:
            pid = ya.get("productId")
            print(f"· {p['nombre']}: ya existía ({pid})")
        else:
            st, j = pedir("POST", rp, {"name": p["nombre"], "description": p["desc"], "price": p["robux"], "isForSale": "true"})
            if st not in (200, 201):
                print(f"✗ {p['nombre']}: {st} {j}")
                continue
            pid = j.get("productId")
            print(f"✓ {p['nombre']}: creado ({pid}) · R$ {p['robux']}")
        escribir_id(p["id"], "productId", pid)
    for g in pases:
        ya = por_nombre_g.get(g["nombre"])
        if ya:
            gid = ya.get("gamePassId")
            print(f"· {g['nombre']}: ya existía ({gid})")
        else:
            st, j = pedir("POST", rg, {"name": g["nombre"], "description": g["desc"], "price": g["robux"], "isForSale": "true"})
            if st not in (200, 201):
                print(f"✗ {g['nombre']}: {st} {j}")
                continue
            gid = j.get("gamePassId")
            print(f"✓ {g['nombre']}: creado ({gid}) · R$ {g['robux']}")
        escribir_id(g["id"], "passId", gid)
    print("Listo: números guardados en src/shared/Productos.luau")


if __name__ == "__main__":
    main()
