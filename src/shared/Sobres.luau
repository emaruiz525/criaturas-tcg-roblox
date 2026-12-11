--!nocheck
-- Lógica de apertura de sobres, igual que en la versión web (cards.js: rollCard, rollNavidad).
-- Se usa en el servidor; el cliente solo la usa para mostrar probabilidades.
local Cartas, Rarezas, SobresD
if typeof(script) == "Instance" then
	Cartas = require(script.Parent.Datos.Cartas)
	Rarezas = require(script.Parent.Datos.Rarezas)
	SobresD = require(script.Parent.Datos.Sobres)
else -- ejecución fuera de Roblox (pruebas automáticas)
	Cartas = require("./Datos/Cartas")
	Rarezas = require("./Datos/Rarezas")
	SobresD = require("./Datos/Sobres")
end

local Sobres = {}
Sobres.datos = SobresD
Sobres.cartas = Cartas
Sobres.rarezas = Rarezas

-- Pools por rareza (solo cartas que salen en sobres), ordenados por número para que sean estables
local pool: { [string]: { number } } = {}
local poolNavidad: { [string]: { number } } = {}
local numeros = {}
for n in pairs(Cartas) do table.insert(numeros, n) end
table.sort(numeros)
for _, n in ipairs(numeros) do
	local c = Cartas[n]
	if c.en_sobres then
		pool[c.rareza] = pool[c.rareza] or {}
		table.insert(pool[c.rareza], n)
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
	if c.brillable and rng() < SobresD.probBrillante then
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
	return conBrillo(elegir(pool[rareza] or pool.comun, rng), rng)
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
function Sobres.abrir(sobreId: string, rng: () -> number): { string }
	local res = {}
	if sobreId == "navidad" then
		for _ = 1, 3 do table.insert(res, Sobres.sacarCarta("origen", rng)) end
		for _ = 1, 2 do table.insert(res, Sobres.sacarNavidad(rng)) end
	else
		for _ = 1, SobresD.cartasPorSobre do table.insert(res, Sobres.sacarCarta(sobreId, rng)) end
	end
	return res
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
	if i.brillante then p = p * SobresD.probBrillante end
	local n = 1 / p
	if n < 20 then return math.max(1, math.floor(n + 0.5)) end
	if n < 200 then return math.floor(n / 5 + 0.5) * 5 end
	return math.floor(n / 50 + 0.5) * 50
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

-- Días que le quedan a la temporada (web: diasRestantes). hoy = os.date("!*t")
function Sobres.diasRestantes(t, hoy)
	if not t then return 0 end
	local ahora = os.time({ year = hoy.year, month = hoy.month, day = hoy.day, hour = 12 })
	local fin = os.time({ year = hoy.year, month = t.hasta[1], day = t.hasta[2], hour = 23, min = 59 })
	if fin < ahora then fin = os.time({ year = hoy.year + 1, month = t.hasta[1], day = t.hasta[2], hour = 23, min = 59 }) end
	return math.max(0, math.ceil((fin - ahora) / 86400))
end

return Sobres
