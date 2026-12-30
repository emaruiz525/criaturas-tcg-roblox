#!/usr/bin/env python3
"""Fotos de las ventanas del cliente sin abrir Roblox: corre el simulador, toma cada R.foto(gui, "nombre") de
escenario.luau, la pasa a HTML con las medidas reales y la guarda como PNG. Nació el 30 dic: el menú de gradeo
funcionaba, pero se veía encimado y ninguna prueba lo notaba.

Uso:  python3 pruebas/simulador/fotos.py <carpeta_salida> [carpeta con hoja_01.png… para ver el arte de las cartas]
"""
import json, os, re, subprocess, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import correr

VOLCAR = r'''
local function _n(x) return type(x) == "number" and string.format("%.4f", x) or "0" end
local function _s(x) return '"' .. string.gsub(string.gsub(string.gsub(tostring(x), "\\", "\\\\"), '"', '\\"'), "\n", "\\n") .. '"' end
local GUI = { Frame = true, TextLabel = true, TextButton = true, ImageLabel = true, ScrollingFrame = true, TextBox = true }
local function _v(o)
	local p = {}
	local function u(k, d) if type(d) == "table" and type(d.X) == "table" then table.insert(p, '"' .. k .. '":[' .. _n(d.X.Scale) .. "," .. _n(d.X.Offset) .. "," .. _n(d.Y.Scale) .. "," .. _n(d.Y.Offset) .. "]") end end
	local function c(k, d) if type(d) == "table" and d.R then table.insert(p, string.format('"%s":[%d,%d,%d]', k, d.R * 255, d.G * 255, d.B * 255)) end end
	u("size", o.Size); u("pos", o.Position); c("bg", o.BackgroundColor3); c("tc", o.TextColor3)
	for _, k in ipairs({ "BackgroundTransparency", "ZIndex", "TextTransparency", "Rotation", "TextSize" }) do if type(o[k]) == "number" then table.insert(p, '"' .. k .. '":' .. _n(o[k])) end end
	if type(o.AnchorPoint) == "table" and o.AnchorPoint.X then table.insert(p, '"an":[' .. _n(o.AnchorPoint.X) .. "," .. _n(o.AnchorPoint.Y) .. "]") end
	if type(o.Text) == "string" then table.insert(p, '"text":' .. _s(o.Text)) end
	if type(o.Image) == "string" then table.insert(p, '"img":' .. _s(o.Image)) end
	if type(o.ImageRectOffset) == "table" and o.ImageRectOffset.X then table.insert(p, '"ro":[' .. _n(o.ImageRectOffset.X) .. "," .. _n(o.ImageRectOffset.Y) .. "]") end
	if type(o.TextXAlignment) == "table" then table.insert(p, '"al":' .. _s(o.TextXAlignment.Name)) end
	if o.TextWrapped then table.insert(p, '"wr":1') end
	for _, x in ipairs(o:GetChildren()) do if x.ClassName == "UITextSizeConstraint" and x.MaxTextSize then table.insert(p, '"max":' .. _n(x.MaxTextSize)) end end
	table.insert(p, '"vis":' .. ((o.Visible == false) and "false" or "true"))
	table.insert(p, '"cl":' .. _s(o.ClassName))
	local h = {}
	for _, x in ipairs(o:GetChildren()) do
		if GUI[x.ClassName] then table.insert(h, _v(x))
		elseif x.ClassName == "UICorner" and x.CornerRadius then table.insert(p, '"rad":' .. _n(x.CornerRadius.Offset))
		elseif x.ClassName == "UIPadding" then table.insert(p, '"pad":1')
		elseif x.ClassName == "UIStroke" and type(x.Color) == "table" and x.Color.R then table.insert(p, string.format('"st":[%d,%d,%d,%s]', x.Color.R * 255, x.Color.G * 255, x.Color.B * 255, _n(x.Thickness))) end
	end
	table.insert(p, '"h":[' .. table.concat(h, ",") .. "]")
	return "{" .. table.concat(p, ",") .. "}"
end
function R.foto(gui, nombre)
	local h = {}
	for _, x in ipairs(gui:GetChildren()) do if GUI[x.ClassName] then table.insert(h, _v(x)) end end
	print("FOTO\t" .. nombre .. "\t[" .. table.concat(h, ",") .. "]")
end
local function _pl(m, o)
	for _, q in ipairs(m:GetDescendants()) do
		if q.ClassName == "Part" and (q.Transparency or 0) < 0.95 then
			local c, s, k, l = q.Position - o, q.Size, q.Color or R.Color3.new(1, 1, 1), q.CFrame.LookVector
			print(string.format("PLANO\t%s\t%.3f,%.3f,%.3f\t%.3f,%.3f,%.3f\t%.3f,%.3f,%.3f\t%.2f\t%s\t%.3f,%.3f,%.3f", q.Name, c.X, c.Y, c.Z, s.X, s.Y, s.Z, k.R, k.G, k.B, q.Transparency or 0, tostring(q.Shape and q.Shape.Name or "Block"), l.X, l.Y, l.Z))
		end
	end
end
R.plano = _pl
return R
'''

W, H, ESC = 1600, 738, 738 / 655  # celular horizontal de prueba, con la escala que usa el juego

def html(n, hojas, w=None):
    if not n["vis"]: return ""
    s, p, a = n.get("size", [0, 0, 0, 0]), n.get("pos", [0, 0, 0, 0]), n.get("an", [0, 0])
    e = f"position:absolute;box-sizing:border-box;width:calc({s[0]*100}% + {s[1]}px);height:calc({s[2]*100}% + {s[3]}px);left:calc({p[0]*100}% + {p[1]}px);top:calc({p[2]*100}% + {p[3]}px);transform:translate({-a[0]*100}%,{-a[1]*100}%) rotate({n.get('Rotation',0)}deg);z-index:{int(n.get('ZIndex',1))};"
    t = n.get("BackgroundTransparency", 0)
    if t < 1 and n["cl"] != "ImageLabel":
        r = n.get("bg", [163, 162, 165]); e += f"background:rgba({r[0]},{r[1]},{r[2]},{1-t});"
    if "rad" in n: e += f"border-radius:{n['rad']}px;"
    if "st" in n: e += f"box-shadow:0 0 0 {n['st'][3]}px rgb({n['st'][0]},{n['st'][1]},{n['st'][2]});"
    dentro = ""
    if n["cl"] == "ImageLabel" and n.get("img"):
        f = hojas.get(n["img"])
        if f and "ro" in n:
            kx = n["ro"]; e += f"background-image:url(file://{f});background-size:400% 300%;background-position:{kx[0]/240/3*100}% {kx[1]/336/2*100}%;"
        else: e += "background:#887;"
    if n.get("text"):
        c = n.get("tc", [0, 0, 0]); al = {"Left": "flex-start", "Right": "flex-end"}.get(n.get("al"), "center")
        ins = "5px 6px" if n.get("pad") else "0"
        txt = n["text"].replace("&", "&amp;").replace("<", "&lt;").replace("\n", "<br>")
        dentro += f'<div class="t{" w" if n.get("wr") and n.get("max") else ""}" data-max="{n.get("max", 100)}" style="inset:{ins};justify-content:{al};color:rgba({c[0]},{c[1]},{c[2]},{1-n.get("TextTransparency",0)})"><span>{txt}</span></div>'
    return f'<div style="{e}">{dentro}{"".join(html(x, hojas) for x in n["h"])}</div>'

def main():
    sal = os.path.abspath(sys.argv[1]); os.makedirs(sal, exist_ok=True)
    correr.preparar()
    ruta = os.path.join(correr.SIM, "roblox.luau")
    t = open(ruta, encoding="utf-8").read().rstrip()
    assert t.endswith("return R"); open(ruta, "w", encoding="utf-8").write(t[:-len("return R")] + VOLCAR)
    luau = os.path.expanduser("~/bin/luau")
    r = subprocess.run([luau if os.path.exists(luau) else "luau", os.path.join(correr.SIM, "server", "_escenario.luau")], capture_output=True, text=True, timeout=180)
    hojas = {}
    if len(sys.argv) > 2:
        arte = open(os.path.join(correr.RAIZ, "src/shared/Datos/ArteCartas.luau"), encoding="utf-8").read()
        for k, i in re.findall(r'\[(\d+)\] = "(rbxassetid://\d+)"', arte): hojas[i] = os.path.join(os.path.abspath(sys.argv[2]), "hoja_%02d.png" % int(k))
    from playwright.sync_api import sync_playwright
    with open(os.path.join(sal, "plano.tsv"), "w") as pl: pl.write("\n".join(l[6:] for l in r.stdout.splitlines() if l.startswith("PLANO\t")))
    fotos = [l.split("\t", 2)[1:] for l in r.stdout.splitlines() if l.startswith("FOTO\t")]
    with sync_playwright() as pw:
        b = pw.chromium.launch(); pg = b.new_page(viewport={"width": W, "height": H})
        for nombre, datos in fotos:
            cuerpo = "".join(html(x, hojas) for x in json.loads(datos))
            doc = f'''<meta charset=utf-8><style>body{{margin:0;background:#3b6ea8;overflow:hidden}}.t{{position:absolute;display:flex;align-items:center;text-align:center;font-family:"Fredoka One",Fredoka,sans-serif;font-weight:600;line-height:1;white-space:nowrap}}.w{{white-space:normal;text-align:left;align-items:flex-start;line-height:1.1}}
            #r{{position:absolute;width:{W/ESC}px;height:{H/ESC}px;transform:scale({ESC});transform-origin:0 0}}#rb{{position:absolute;left:85px;top:23px;width:269px;height:85px;border-radius:43px;background:#ffffffdd;z-index:999}}</style><div id=r>{cuerpo}</div><div id=rb></div>
            <script>for(const d of document.querySelectorAll('.t')){{const s=d.firstChild;let f=d.classList.contains('w')?+d.dataset.max:Math.min(100,d.clientHeight/(s.innerHTML.split('<br>').length)*.95);d.style.fontSize=f+'px';while(f>4&&(s.offsetWidth>d.clientWidth||(d.classList.contains('w')&&s.offsetHeight>d.clientHeight))){{f*=.96;d.style.fontSize=f+'px'}}}}</script>'''
            f = os.path.join(sal, nombre + ".html"); open(f, "w", encoding="utf-8").write(doc)
            pg.goto("file://" + f); pg.wait_for_timeout(250); pg.screenshot(path=os.path.join(sal, nombre + ".png")); os.remove(f)
        b.close()
    print(len(fotos), "fotos en", sal, "·", "TODO BIEN" if "TODO BIEN" in r.stdout else "con errores"); print(r.stderr[-800:])

if __name__ == "__main__": main()
