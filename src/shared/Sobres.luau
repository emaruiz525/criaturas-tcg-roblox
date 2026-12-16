--!nocheck
-- Lógica de apertura de sobres, igual que en la versión web (cards.js: rollCard, rollNavidad).
-- Se usa en el servidor; el cliente solo la usa para mostrar probabilidades.
local Cartas, Rarezas, SobresD, Col
if typeof(script) == "Instance" then
	Cartas = require(script.Parent.Datos.Cartas)
	Rarezas = require(script.Parent.Datos.Rarezas)
	SobresD = require(script.Parent.Datos.Sobres)
	Col = require(script.Parent.Datos.Colecciones)
else -- ejecución fuera de Roblox (pruebas automáticas)
	Cartas = require("./Datos/Cartas")
	Rarezas = require("./Datos/Rarezas")
	SobresD = require("./Datos/Sobres")
	Col = require("./Datos/Colecciones")
end

-- Colecciones nuevas (Anime, Fútbol, Básquetbol): se suman a las cartas, rarezas y sobres del Set Origen.
-- Cada una tiene su sobre, que solo trae cartas de su colección.
if not Rarezas.info.ilustracion then
	for n, c in pairs(Col.cartas) do Cartas[n] = c end
	for k, v in pairs(Col.rarezas) do Rarezas.info[k] = v end
	for _, k in ipairs(Col.ordenNuevas) do table.insert(Rarezas.orden, k) end
	for id, s in pairs(Col.sobres) do
		s.probabilidades = Col.probabilidades; s.desbloqueo = 1
		SobresD.sobres[id] = s
	end
end

local Sobres = {}
-- ===== Economía de Roblox (7.16, 15 dic) =====
-- Los datos de arriba vienen de la versión web; aquí van los ajustes propios del juego de Roblox.
-- Revisión de economía: la carta más cara valía $600 (1 o 2 días de tienda) y no se sentía como premio.
-- Se suben solo las de arriba y se bajan un poco las baratas para que un sobre valga casi lo mismo en promedio.
Sobres.VALORES = {
	comun = 0.1, poco_comun = 0.25, rara = 1, despertar = 5, arte_especial = 8,
	dia_de_muertos = 25, mitica = 100, mitica_arte_especial = 400,
	ilustracion = 12, neon = 25, antigua = 60,
}
if not Sobres.__valoresAplicados then
	for k, v in pairs(Sobres.VALORES) do if Rarezas.info[k] then Rarezas.info[k].valor = v end end
	-- en el Premium la Mítica y la Mítica Arte salen un poco menos (si no, abrirlo le ganaría a venderlo)
	local pr = SobresD.sobres.premium and SobresD.sobres.premium.probabilidades
	if pr then pr.mitica = 0.006; pr.mitica_arte_especial = 0.0015 end
	-- La Mítica Arte ahora también puede salir brillante (1 de cada 20): vale el doble ($800, o $4,000 con 10/10)
	for _, c in pairs(Cartas) do if c.rareza == "mitica_arte_especial" then c.brillable = true end end
end
-- probabilidad de brillante por rareza (las demás usan la de siempre)
local BRILLO_RAREZA = { mitica_arte_especial = 0.05 }

Sobres.datos = SobresD
Sobres.cartas = Cartas
Sobres.rarezas = Rarezas
Sobres.colecciones = Col.colecciones
-- Orden en que se ofrecen los sobres (tienda, pedidos, Card Shows)
Sobres.TIPOS = { "origen", "premium", "navidad", "anime", "futbol", "basquet" }
Sobres.COLECCIONES = { "anime", "futbol", "basquet" }

-- Pools por rareza (solo cartas que salen en sobres), ordenados por número para que sean estables
local pool: { [string]: { number } } = {}
local poolNavidad: { [string]: { number } } = {}
local poolCol = {}
local numeros = {}
for n in pairs(Cartas) do table.insert(numeros, n) end
table.sort(numeros)
for _, n in ipairs(numeros) do
	local c = Cartas[n]
	if c.en_sobres then
		pool[c.rareza] = pool[c.rareza] or {}
		table.insert(pool[c.rareza], n)
	end
	if c.coleccion then
		poolCol[c.coleccion] = poolCol[c.coleccion] or {}
		poolCol[c.coleccion][c.rareza] = poolCol[c.coleccion][c.rareza] or {}
		table.insert(poolCol[c.coleccion][c.rareza], n)
	end
	if string.sub(c.rareza, 1, 7) == "navidad" then
		poolNavidad[c.rareza] = poolNavidad[c.rareza] or {}
		table.insert(poolNavidad[c.rareza], n)
	end
end
Sobres.pool = pool

local function elegir(lista, rng)
	return lista[math.floor(rng() * #lista) + 1]
end

local function conBrillo(n, rng)
	local c = Cartas[n]
	if c.brillable and rng() < (BRILLO_RAREZA[c.rareza] or SobresD.probBrillante) then
		return tostring(n) .. "*"
	end
	return tostring(n)
end

-- Una carta del Set Origen según las probabilidades del sobre
function Sobres.sacarCarta(sobreId: string, rng: () -> number): string
	local odds = SobresD.sobres[sobreId].probabilidades
	local r, acc, rareza = rng(), 0, "comun"
	for _, k in ipairs(Rarezas.orden) do
		local p = odds[k]
		if p then
			acc += p
			if r < acc then rareza = k; break end
		end
	end
	local col = SobresD.sobres[sobreId].coleccion
	local fuente = col and poolCol[col] or pool
	return conBrillo(elegir(fuente[rareza] or fuente.comun, rng), rng)
end

-- God Pack: muy raro (1 de cada 500 sobres). Las 5 cartas son especiales (de Despertar / Arte especial para arriba).
Sobres.PROB_GOD = 1 / 500
local NO_ESPECIAL = { comun = true, poco_comun = true, rara = true }
function Sobres.sacarEspecial(sobreId: string, rng: () -> number): string
	local odds = SobresD.sobres[sobreId].probabilidades
	local total = 0
	for k, p in pairs(odds) do if not NO_ESPECIAL[k] then total += p end end
	local r, acc, rareza = rng() * total, 0, nil
	for _, k in ipairs(Rarezas.orden) do
		local p = odds[k]
		if p and not NO_ESPECIAL[k] then
			acc += p
			rareza = k
			if r < acc then break end
		end
	end
	local col = SobresD.sobres[sobreId].coleccion
	local fuente = col and poolCol[col] or pool
	return conBrillo(elegir(fuente[rareza] or fuente.comun, rng), rng)
end

-- Una carta navideña según ODDS_NAVIDAD
function Sobres.sacarNavidad(rng: () -> number): string
	local orden = { "navidad", "navidad_rara", "navidad_epica", "navidad_ilustracion" }
	local r, acc, rareza = rng(), 0, "navidad"
	for _, k in ipairs(orden) do
		acc += SobresD.probNavidad[k] or 0
		if r < acc then rareza = k; break end
	end
	return tostring(elegir(poolNavidad[rareza], rng))
end

-- Las 5 cartas de un sobre (el navideño trae 3 del Set Origen + 2 navideñas)
function Sobres.abrir(sobreId: string, rng: () -> number, sinGod: boolean?, forzarGod: boolean?): ({ string }, boolean)
	local res = {}
	if forzarGod or (not sinGod and rng() < Sobres.PROB_GOD) then
		-- God Pack: todas especiales (el navideño: 3 especiales del Set Origen + 2 navideñas de las raras para arriba)
		-- como en la vida real: en un God Pack nunca se repite una carta (ni la misma criatura en brillante)
		local vistas = {}
		local function unica(sacar)
			local k
			for _ = 1, 60 do
				k = sacar()
				local base = string.gsub(k, "%*", "")
				if not vistas[base] then vistas[base] = true; return k end
			end
			return k
		end
		if sobreId == "navidad" then
			for _ = 1, 3 do table.insert(res, unica(function() return Sobres.sacarEspecial("origen", rng) end)) end
			for _ = 1, 2 do
				table.insert(res, unica(function()
					local k
					repeat k = Sobres.sacarNavidad(rng) until Cartas[tonumber(k)].rareza ~= "navidad"
					return k
				end))
			end
		else
			for _ = 1, SobresD.cartasPorSobre do table.insert(res, unica(function() return Sobres.sacarEspecial(sobreId, rng) end)) end
		end
		return res, true
	end
	if sobreId == "navidad" then
		for _ = 1, 3 do table.insert(res, Sobres.sacarCarta("origen", rng)) end
		for _ = 1, 2 do table.insert(res, Sobres.sacarNavidad(rng)) end
	else
		for _ = 1, SobresD.cartasPorSobre do table.insert(res, Sobres.sacarCarta(sobreId, rng)) end
	end
	return res, false
end

-- Nivel en que se desbloquea un sobre para este jugador (p: perfil o resumen con «coleccion0»).
-- Colecciones: la que eligió al empezar sale desde el nivel 1; las otras dos en los niveles 4 y 6.
-- Sin colección elegida todavía, las tres esperan a que elija (devuelve nil).
function Sobres.desbloqueo(p, sobreId)
	local d = SobresD.sobres[sobreId]
	if not d then return nil end
	if not d.coleccion then return d.desbloqueo or 1 end
	local elegida = p and p.coleccion0
	if not elegida then return nil end
	if elegida == d.coleccion then return 1 end
	local k = 0
	for _, c in ipairs(Sobres.COLECCIONES) do
		if c ~= elegida then k += 1; if c == d.coleccion then return k == 1 and 4 or 6 end end
	end
	return 6
end

-- Información para mostrar una carta a partir de su clave ("12" o "12*")
function Sobres.info(clave: string)
	local brillante = string.sub(clave, -1) == "*"
	local n = tonumber(brillante and string.sub(clave, 1, -2) or clave)
	local c = Cartas[n]
	local r = Rarezas.info[c.rareza] or Rarezas.info.comun
	return {
		clave = clave, n = n, carta = c, brillante = brillante,
		nombre = c.nombre .. (brillante and " ✦" or ""),
		rareza = c.rareza, rarezaNombre = r.nombre, brillo = r.brillo,
		color = Rarezas.colorElemento[c.elemento] or "#a89c7a",
		valor = r.valor * (brillante and 2 or 1),
	}
end

-- Nivel de emoción al revelar (0 normal · 1 rara · 2 épica · 3 leyenda), igual que en la web
function Sobres.emocion(clave: string): number
	local i = Sobres.info(clave)
	local r = i.rareza
	if r == "trofeo" then return 2 end
	if r == "navidad" then return 1 end
	if r == "navidad_rara" then return 2 end
	if r == "navidad_epica" or r == "navidad_ilustracion" then return 3 end
	local idx = 0
	for k, v in ipairs(Rarezas.orden) do if v == r then idx = k - 1 end end
	local e = if idx >= 5 then 3 elseif idx >= 3 then 2 elseif idx >= 2 then 1 else 0
	return math.min(3, e + (i.brillante and 1 or 0))
end

-- «1 en N»: cada cuántas cartas de este sobre sale una de esta rareza (y brillante, si lo es)
function Sobres.unoEn(clave: string, sobreId: string): number?
	local i = Sobres.info(clave)
	local p
	if string.sub(i.rareza, 1, 7) == "navidad" then
		p = (SobresD.probNavidad[i.rareza] or 0) * 2 / 5 -- 2 de las 5 cartas son navideñas
	else
		local s = SobresD.sobres[sobreId] or SobresD.sobres.origen
		p = s.probabilidades[i.rareza]
		if sobreId == "navidad" and p then p = p * 3 / 5 end
	end
	if not p or p <= 0 then return nil end
	if i.brillante then p = p * (BRILLO_RAREZA[i.rareza] or SobresD.probBrillante) end
	local n = 1 / p
	if n < 20 then return math.max(1, math.floor(n + 0.5)) end
	if n < 200 then return math.floor(n / 5 + 0.5) * 5 end
	return math.floor(n / 50 + 0.5) * 50
end

-- Entrega 8 · probabilidades visibles (Roblox las pide en todo objeto al azar que se pague).
-- Devuelve, por cada carta del sobre, la probabilidad de cada rareza tal como la usa Sobres.abrir.
local NOMBRES_NAVIDAD = { navidad = "Navideña", navidad_rara = "Navideña rara", navidad_epica = "Navideña épica", navidad_ilustracion = "Navideña ilustración" }
function Sobres.tablaProbabilidades(sobreId: string)
	local s = SobresD.sobres[sobreId]
	if not s then return nil end
	local function filas(odds)
		local l, otras = {}, 0
		for _, k in ipairs(Rarezas.orden) do
			local p = odds[k]
			if p and k ~= "comun" then otras += p; table.insert(l, { rareza = k, nombre = Rarezas.info[k] and Rarezas.info[k].nombre or k, prob = p }) end
		end
		if odds.comun then table.insert(l, 1, { rareza = "comun", nombre = Rarezas.info.comun.nombre, prob = math.max(0, 1 - otras) }) end
		return l
	end
	local t = { nombre = s.nombre, cartas = SobresD.cartasPorSobre, god = Sobres.PROB_GOD, brillante = SobresD.probBrillante, brillanteMitica = BRILLO_RAREZA.mitica_arte_especial }
	if sobreId == "navidad" then
		t.grupos = { { titulo = "3 cartas del Set Origen", filas = filas(s.probabilidades) } }
		local nav = {}
		for _, k in ipairs({ "navidad", "navidad_rara", "navidad_epica", "navidad_ilustracion" }) do table.insert(nav, { rareza = k, nombre = NOMBRES_NAVIDAD[k], prob = SobresD.probNavidad[k] or 0 }) end
		table.insert(t.grupos, { titulo = "2 cartas navideñas", filas = nav })
	else
		t.grupos = { { titulo = "Cada una de las " .. SobresD.cartasPorSobre .. " cartas", filas = filas(s.probabilidades) } }
	end
	return t
end

-- ¿Hay una temporada activa en esta fecha? (desde/hasta = {mes, día}, puede cruzar de año)
function Sobres.temporadaActiva(mes: number, dia: number)
	for _, t in ipairs(SobresD.temporadas) do
		local hoy = mes * 100 + dia
		local a, b = t.desde[1] * 100 + t.desde[2], t.hasta[1] * 100 + t.hasta[2]
		local dentro = if a <= b then (hoy >= a and hoy <= b) else (hoy >= a or hoy <= b)
		if dentro then return t end
	end
	return nil
end

-- Días que le quedan a la temporada (web: diasRestantes). hoy = Reloj.hoy() (00:00 UTC)
function Sobres.diasRestantes(t, hoy)
	if not t then return 0 end
	local ahora = os.time({ year = hoy.year, month = hoy.month, day = hoy.day, hour = 12 })
	local fin = os.time({ year = hoy.year, month = t.hasta[1], day = t.hasta[2], hour = 23, min = 59 })
	if fin < ahora then fin = os.time({ year = hoy.year + 1, month = t.hasta[1], day = t.hasta[2], hour = 23, min = 59 }) end
	return math.max(0, math.ceil((fin - ahora) / 86400))
end

return Sobres
