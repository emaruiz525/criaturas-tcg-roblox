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

return Sobres
