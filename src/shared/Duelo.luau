--!nocheck
-- Reglas de duelo copiadas de la web (cartas2.js «stats» y fase3.js):
-- cada lado juega 5 cartas, una por ronda y al mismo tiempo. Gana la ronda la carta con más poder
-- (ataque + mitad de la defensa, +25 si su elemento tiene ventaja). Gana quien llegue a 3 rondas;
-- si quedan iguales en rondas, gana quien sumó más poder (en empate total gana el rival / el retado).
local Sobres, Rarezas
if typeof(script) == "Instance" then
	Sobres = require(script.Parent:WaitForChild("Sobres"))
	Rarezas = require(script.Parent:WaitForChild("Datos"):WaitForChild("Rarezas"))
else -- pruebas fuera de Roblox
	Sobres = require("./Sobres")
	Rarezas = require("./Datos/Rarezas")
end

local Duelo = {}

Duelo.VENTAJA = { fuego = "aire", aire = "tierra", tierra = "agua", agua = "fuego", luz = "sombra", sombra = "luz" }
Duelo.EL_NOM = { fuego = "Fuego", agua = "Agua", tierra = "Tierra", aire = "Aire", sombra = "Sombra", luz = "Luz" }
local MOD = { fuego = { 15, -5, 0 }, agua = { 0, 0, 20 }, tierra = { -5, 15, 10 }, aire = { 5, -5, -10 }, sombra = { 10, 0, -10 }, luz = { 0, 5, 10 } }
local BASE = { [0] = { 0, 0, 0 }, { 20, 15, 40 }, { 45, 30, 80 }, { 80, 55, 130 } }

-- Igual que la semilla de la web: h = (h*31 + código) sin signo de 32 bits
local function semilla(t)
	local h = 0
	for _, cp in utf8.codes(tostring(t or "")) do h = (h * 31 + cp) % 4294967296 end
	return h
end
local function redondo(x) return math.floor(x + 0.5) end

local cache = {}
function Duelo.stats(c)
	if cache[c] ~= nil then return cache[c] or nil end
	local res
	if c.tipo == "lugar" or c.tipo == "familia" then res = false
	else
		local et, mult, costo = c.etapa or 3, 1, c.etapa or 3
		if c.tipo == "despertar" then mult = 1.25; costo = 4 end
		local h = semilla(c.familia or c.base or c.nombre)
		-- En la web «h >> k» es con signo y «%» conserva el signo: se imita igual para que salgan los mismos números
		local hs = h >= 2147483648 and h - 4294967296 or h
		local function sh(k) return math.floor(hs / 2 ^ k) end
		local va, vd, vv = (h % 5) - 2, math.fmod(sh(7), 3) - 1, math.fmod(sh(4), 3) - 1
		local m = MOD[c.elemento] or { 0, 0, 0 }
		if c.tipo == "mitica" or c.tipo == "mitica_arte_especial" or (c.tipo == "navidad" and c.etapa == nil) then
			res = { atk = 120 + m[1] * 2, def = 90 + m[2] * 2, vid = 200 + m[3] * 2, costo = 5 }
		else
			local b = BASE[et] or BASE[3]
			local function r(i) return math.max(5, redondo((b[i] + m[i] * (et / 2)) * mult / 5) * 5) end
			res = { atk = math.max(5, r(1) + va * 5), def = math.max(5, r(2) + vd * 5), vid = math.max(10, r(3) + vv * 10), costo = costo }
		end
	end
	cache[c] = res
	return res or nil
end

function Duelo.jugable(clave)
	local ok, i = pcall(Sobres.info, clave)
	if not ok or not i then return false end
	return Duelo.stats(i.carta) ~= nil
end

Duelo.BONO = { fijo = 25, pct = 0 }
function Duelo.bono(base) return Duelo.BONO.fijo + math.floor(base * Duelo.BONO.pct + 0.5) end
function Duelo.poder(clave, contra)
	local c = Sobres.info(clave).carta
	local st = Duelo.stats(c)
	if not st then return { base = 0, vent = 0, total = 0 } end
	local base = st.atk + redondo(st.def / 2)
	local vent = (contra and Duelo.VENTAJA[c.elemento] == Sobres.info(contra).carta.elemento) and Duelo.bono(base) or 0
	return { base = base, vent = vent, total = base + vent }
end

local function idxRareza(r) for k, v in ipairs(Rarezas.orden) do if v == r then return k end end return 0 end
-- Resultado de una ronda desde el lado de «a»: "a", "b" o "empate", y por qué se desempató
function Duelo.ronda(a, b)
	local pa, pb = Duelo.poder(a, b), Duelo.poder(b, a)
	local gana = pa.total > pb.total and "a" or pb.total > pa.total and "b" or "empate"
	local desempate
	if gana == "empate" then
		local sa, sb = Duelo.stats(Sobres.info(a).carta), Duelo.stats(Sobres.info(b).carta)
		if sa.atk ~= sb.atk then gana = sa.atk > sb.atk and "a" or "b"; desempate = "ataque"
		elseif sa.def ~= sb.def then gana = sa.def > sb.def and "a" or "b"; desempate = "defensa"
		else
			local ra, rb = idxRareza(Sobres.info(a).rareza), idxRareza(Sobres.info(b).rareza)
			if ra ~= rb then gana = ra > rb and "a" or "b"; desempate = "rareza" end
		end
	end
	return { pa = pa, pb = pb, gana = gana, desempate = desempate }
end

-- La normal y la brillante son la misma criatura: no se repiten en el mazo
local function base(clave) return Sobres.info(clave).carta.nombre end
Duelo.base = base

-- Mazo automático: las 5 cartas jugables más fuertes de la colección (web: mazoAuto)
function Duelo.mazoAuto(coleccion)
	local ks = {}
	for k, n in pairs(coleccion or {}) do if n > 0 and Duelo.jugable(k) then table.insert(ks, k) end end
	table.sort(ks, function(x, y)
		local px, py = Duelo.poder(x).total, Duelo.poder(y).total
		if px ~= py then return px > py end
		return (string.sub(x, -1) == "*" and 1 or 0) > (string.sub(y, -1) == "*" and 1 or 0)
	end)
	local usadas, out = {}, {}
	for _, k in ipairs(ks) do
		if #out >= 5 then break end
		if not usadas[base(k)] then usadas[base(k)] = true; table.insert(out, k) end
	end
	return out
end

-- Mazo del jugador: el que eligió (si aún tiene esas cartas) completado con el automático
function Duelo.miMazo(p)
	local vistos, m = {}, {}
	for _, k in ipairs(p.mazo or {}) do
		if (p.coleccion[k] or 0) > 0 and Duelo.jugable(k) and not vistos[base(k)] then vistos[base(k)] = true; table.insert(m, k) end
	end
	if #m < 5 then
		for _, k in ipairs(Duelo.mazoAuto(p.coleccion)) do
			if #m >= 5 then break end
			if not vistos[base(k)] then vistos[base(k)] = true; table.insert(m, k) end
		end
	end
	return m
end

function Duelo.promedio(mazo)
	local t = 0
	for _, k in ipairs(mazo) do t += Duelo.poder(k).total end
	return t / math.max(1, #mazo)
end

-- Fuerza del rival respecto a tu mazo (web: FUERZA)
-- Con iniciativa alterna (uno juega primero boca arriba y el otro responde) la estrategia pesa mucho:
-- simulación (pruebas/sim_duelo.luau): en práctica jugando al azar se gana ~50 % y respondiendo con ventaja ~80 %.
Duelo.FUERZA = { practica = 0.96, reto = 0.97, torneo = { 0.97, 1.0, 1.03 } }
Duelo.LISTO = { practica = 0.4, torneo = { 0.55, 0.6, 0.65 } } -- qué tan seguido la compu responde con la carta justa
-- Quién juega primero en la ronda n (1 a 5): en las impares el rival, en las pares tú
function Duelo.liderRival(n) return n % 2 == 1 end
-- Responder a una carta: la más barata que le gana; si ninguna gana, la más débil (para no regalar las buenas)
function Duelo.responder(libres, lider)
	local mejor, mp
	for _, k in ipairs(libres) do
		if Duelo.ronda(k, lider).gana == "a" then local p = Duelo.poder(k).total; if not mejor or p < mp then mejor, mp = k, p end end
	end
	if mejor then return mejor end
	local l = table.clone(libres)
	table.sort(l, function(x, y) return Duelo.poder(x).total < Duelo.poder(y).total end)
	return l[1]
end
-- Rival de reto o torneo (web: objetivosRival): una carta rival por cada una tuya, con piso del 85 % del promedio de tus 3 mejores
function Duelo.objetivos(mazo, f)
	local ps = {}
	for _, k in ipairs(mazo) do table.insert(ps, Duelo.poder(k).total) end
	table.sort(ps, function(a, b) return a > b end)
	local t, n = 0, math.min(3, #ps)
	for i = 1, n do t += ps[i] end
	local top3 = t / math.max(1, n)
	local out = {}
	for i, p in ipairs(ps) do out[i] = math.max(p, top3 * 0.85) * f end
	return out
end

-- Mazo rival: de práctica (objetivo = promedio del mazo × 0.82) o con una lista de objetivos (reto y torneo)
local jugables
function Duelo.mazoPractica(mazo, rng, objetivos)
	if not jugables then
		jugables = {}
		for n, c in pairs(Sobres.cartas) do if Duelo.stats(c) then table.insert(jugables, tostring(n)) end end
		table.sort(jugables)
	end
	local pool = table.clone(jugables)
	local obj0 = Duelo.promedio(mazo) * Duelo.FUERZA.practica
	local out = {}
	for i = 1, 5 do
		local obj = (objetivos and objetivos[i] or obj0) * (0.85 + rng:NextNumber() * 0.3)
		local cand = {}
		for i, k in ipairs(pool) do table.insert(cand, { i, math.abs(Duelo.poder(k).total - obj) }) end
		table.sort(cand, function(x, y) return x[2] < y[2] end)
		local top = math.min(6, #cand)
		local i = cand[rng:NextInteger(1, top)][1]
		table.insert(out, table.remove(pool, i))
	end
	return out
end

return Duelo
