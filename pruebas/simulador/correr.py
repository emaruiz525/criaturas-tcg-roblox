#!/usr/bin/env python3
"""Corre el código del servidor en un simulador de Roblox (pruebas/simulador/roblox.luau) para detectar errores
al construir la ciudad y la tienda ANTES de publicar. Nació después de la versión 38, que publicó una tienda que
no se construía (el jugador aparecía en el pasto y las ventanas salían vacías).

Uso:  python3 pruebas/simulador/correr.py        (desde la carpeta Roblox; necesita luau en ~/bin o en el PATH)
"""
import os, re, shutil, subprocess, sys

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SIM = "/tmp/sim_criaturas"
NOMBRES = ["game", "workspace", "Instance", "Vector3", "CFrame", "Color3", "UDim2", "UDim", "Vector2", "Enum", "task", "Random",
           "NumberRange", "ColorSequence", "NumberSequence", "NumberSequenceKeypoint", "ColorSequenceKeypoint", "TweenInfo",
           "typeof", "tick", "warn", "BrickColor", "PhysicalProperties", "os"]

def cabecera(prof):
    ruta = "../" * prof + "roblox"
    return "local __R = require(\"%s\"); local %s = %s\n" % (ruta, ", ".join(NOMBRES), ", ".join("__R." + n for n in NOMBRES))

def reescribir(texto, prof, donde):
    """Cambia cada require(<instancia de Roblox>) por require("ruta/al/archivo"), contando paréntesis."""
    sube = "../" * prof
    salida, i = [], 0
    while True:
        k = texto.find("require(", i)
        if k < 0: salida.append(texto[i:]); break
        salida.append(texto[i:k])
        j, nivel = k + len("require("), 1
        while nivel > 0 and j < len(texto):
            if texto[j] == "(": nivel += 1
            elif texto[j] == ")": nivel -= 1
            j += 1
        dentro = texto[k + len("require("): j - 1]
        nombres = re.findall(r'WaitForChild\("(\w+)"\)', dentro) or re.findall(r'\.(\w+)$', dentro)
        if dentro.startswith('"') or not nombres:
            salida.append(texto[k:j])
        elif "Datos" in nombres[:-1] or ".Datos." in dentro:
            salida.append('require("%sshared/Datos/%s")' % (sube, nombres[-1]))
        elif dentro.startswith("script.Parent"):
            salida.append('require("%s%s/%s")' % (sube, donde, nombres[-1]))
        else:
            salida.append('require("%sshared/%s")' % (sube, nombres[-1]))
        i = j
    return "".join(salida)

def preparar():
    if os.path.exists(SIM): shutil.rmtree(SIM)
    os.makedirs(SIM)
    shutil.copy(os.path.join(RAIZ, "pruebas/simulador/roblox.luau"), os.path.join(SIM, "roblox.luau"))
    for carpeta in ["server", "shared", "client"]:  # client desde el 14 dic: las ventanas también se prueban
        base = os.path.join(RAIZ, "src", carpeta)
        for d, _, archivos in os.walk(base):
            rel = os.path.relpath(d, base)
            destino = os.path.join(SIM, carpeta, "" if rel == "." else rel)
            os.makedirs(destino, exist_ok=True)
            prof = 1 + (0 if rel == "." else rel.count(os.sep) + 1)
            for a in archivos:
                if not a.endswith(".luau") or a.startswith("init."): continue
                t = open(os.path.join(d, a), encoding="utf-8").read()
                t = re.sub(r"^--!(strict|nocheck|nonstrict)\s*\n", "", t)
                t = reescribir(t, prof, carpeta)
                open(os.path.join(destino, a), "w", encoding="utf-8").write(cabecera(prof) + t)
    shutil.copy(os.path.join(RAIZ, "pruebas/simulador/escenario.luau"), os.path.join(SIM, "server", "_escenario.luau"))

ROBLOX_GLOBALES = set("""Enum Instance task CFrame UDim UDim2 game script TweenInfo workspace NumberSequenceKeypoint warn
NumberSequence ColorSequence Random ColorSequenceKeypoint NumberRange Vector3 Vector2 Color3 typeof tick time wait delay spawn
utf8 Rect BrickColor PhysicalProperties Font RaycastParams OverlapParams Region3 Ray elapsedTime DateTime shared buffer
Faces Axes settings UserSettings version Content SharedTable""".split())

def globales_desconocidas():
    """Variables que no existen (ni locales ni de Roblox). Así se coló MISION en la versión 37 y rompió «ver»."""
    tmp = "/tmp/sim_globales"
    if os.path.exists(tmp): shutil.rmtree(tmp)
    os.makedirs(tmp)
    for d, _, archivos in os.walk(os.path.join(RAIZ, "src")):
        for a in archivos:
            if a.endswith(".luau"):
                t = open(os.path.join(d, a), encoding="utf-8").read()
                t = re.sub(r"^--!\w+\s*\n", "", t)
                nombre = os.path.relpath(os.path.join(d, a), RAIZ).replace(os.sep, "__")
                open(os.path.join(tmp, nombre), "w", encoding="utf-8").write(t)
    analiza = os.path.expanduser("~/bin/luau-analyze")
    if not os.path.exists(analiza): analiza = "luau-analyze"
    r = subprocess.run([analiza] + [os.path.join(tmp, x) for x in sorted(os.listdir(tmp))], capture_output=True, text=True)
    malas = []
    for linea in (r.stdout + r.stderr).splitlines():
        m = re.search(r"([^/]+\.luau)\((\d+),\d+\): \w+: Unknown global '(\w+)'", linea)
        if m and m.group(3) not in ROBLOX_GLOBALES:
            malas.append("%s línea %s: «%s» no existe" % (m.group(1).replace("__", "/"), m.group(2), m.group(3)))
    return malas

def enums_invalidos():
    """Busca Enum.Grupo.Valor en todo el código y revisa los grupos que conocemos (simulador/roblox.luau)."""
    texto_mock = open(os.path.join(RAIZ, "pruebas/simulador/roblox.luau"), encoding="utf-8").read()
    validos = {g: set(v.split()) for g, v in re.findall(r'(\w+) = "([A-Za-z ]+)"', texto_mock.split("local VALIDOS = {")[1].split("}")[0])}
    malas = []
    for d, _, archivos in os.walk(os.path.join(RAIZ, "src")):
        for a in archivos:
            if not a.endswith(".luau"): continue
            for i, linea in enumerate(open(os.path.join(d, a), encoding="utf-8"), 1):
                for g, v in re.findall(r"Enum\.(\w+)\.(\w+)", linea):
                    if g in validos and v not in validos[g]:
                        malas.append("%s línea %d: Enum.%s.%s no existe" % (a, i, g, v))
    return malas

def porcentajes_sueltos():
    """Un «%» suelto dentro de string.format (ej. «20 % sobre») truena la función a la mitad.
    Así se quedó sin botón la ventana del torneo personalizado el 14 dic. Se escribe «20 %%»."""
    malas = []
    for d, _, archivos in os.walk(os.path.join(RAIZ, "src")):
        for a in archivos:
            if not a.endswith(".luau"): continue
            ruta = os.path.join(d, a)
            for n, l in enumerate(open(ruta, encoding="utf-8"), 1):
                for m in re.finditer(r'string\.format\(\s*"((?:[^"\\]|\\.)*)"', l):
                    f = m.group(1).replace("%%", "")
                    if re.search(r'%(?![-+#0]*\d*(?:\.\d+)?[sdifxXqcgeEaA])', f):
                        malas.append("%s:%d · «%%» suelto en string.format (escribe %%%%)" % (os.path.relpath(ruta, RAIZ), n))
    return malas

def main():
    malas = globales_desconocidas() + enums_invalidos() + porcentajes_sueltos()
    if malas:
        print("❌ variables o valores que no existen:\n   " + "\n   ".join(malas))
    else:
        print("✅ ninguna variable sin definir ni valor de Enum inválido")
    preparar()
    luau = os.path.expanduser("~/bin/luau")
    if not os.path.exists(luau): luau = "luau"
    r = subprocess.run([luau, os.path.join(SIM, "server", "_escenario.luau")], capture_output=True, text=True, timeout=120)
    print(r.stdout[-6000:]); print(r.stderr[-3000:])
    sys.exit(0 if "TODO BIEN" in r.stdout and not malas else 1)

if __name__ == "__main__":
    main()
