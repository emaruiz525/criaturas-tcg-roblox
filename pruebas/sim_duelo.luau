-- Simulación del duelo con iniciativa alterna: en cada ronda uno juega primero boca arriba y el otro responde.
-- Compara a un jugador que siempre tira su carta más fuerte contra uno que responde con ventaja de elemento.
local Duelo = require("../src/shared/Duelo")
local Sobres = require("../src/shared/Sobres")
local rng = { NextNumber = function() return math.random() end, NextInteger = function(_, a, b) return math.random(a, b) end }
local todas = {}
for n, c in pairs(Sobres.cartas) do if Duelo.stats(c) and n <= 206 then table.insert(todas, tostring(n)) end end
local function libres(m, us) local l = {}; for _, k in ipairs(m) do if not us[k] then table.insert(l, k) end end; return l end
-- responder: la carta más barata que gana; si ninguna gana, la más débil
local function responder(l, lider)
	local mejor, mp
	for _, k in ipairs(l) do
		if Duelo.ronda(k, lider).gana == "a" then local p = Duelo.poder(k).total; if not mejor or p < mp then mejor, mp = k, p end end
	end
	if mejor then return mejor end
	table.sort(l, function(x, y) return Duelo.poder(x).total < Duelo.poder(y).total end)
	return l[1]
end
local function fuerte(l) table.sort(l, function(x, y) return Duelo.poder(x).total > Duelo.poder(y).total end); return l[1] end
local function alAzar(l) return l[math.random(1, #l)] end
local function jugar(listo, fuerza, modo)
	local col = {}
	for i = 1, 40 do col[todas[math.random(1, #todas)]] = 1 end
	local mio = Duelo.mazoAuto(col)
	local bot = Duelo.mazoPractica(mio, rng, Duelo.objetivos(mio, fuerza))
	local usM, usB, pm, pb = {}, {}, 0, 0
	for r = 1, 5 do
		local lM, lB = libres(mio, usM), libres(bot, usB)
		local km, kb
		if r % 2 == 1 then -- la compu juega primero
			kb = alAzar(lB)
			km = modo == "listo" and responder(lM, kb) or (modo == "fuerte" and fuerte(lM) or alAzar(lM))
		else -- tú juegas primero
			km = modo == "listo" and alAzar(lM) or (modo == "fuerte" and fuerte(lM) or alAzar(lM))
			kb = math.random() < listo and responder(lB, km) or alAzar(lB)
		end
		usM[km] = true; usB[kb] = true
		local res = Duelo.ronda(km, kb)
		if res.gana == "a" then pm += 1 elseif res.gana == "b" then pb += 1 end
		if pm >= 3 or pb >= 3 then break end
	end
	return pm > pb
end
for _, cfg in ipairs({ { "práctica", Duelo.FUERZA.practica, Duelo.LISTO.practica }, { "torneo cuartos", Duelo.FUERZA.torneo[1], Duelo.LISTO.torneo[1] }, { "torneo semis", Duelo.FUERZA.torneo[2], Duelo.LISTO.torneo[2] }, { "torneo final", Duelo.FUERZA.torneo[3], Duelo.LISTO.torneo[3] } }) do
	local r = {}
	for _, modo in ipairs({ "azar", "fuerte", "listo" }) do
		local g = 0
		for i = 1, 800 do if jugar(cfg[3], cfg[2], modo) then g += 1 end end
		table.insert(r, string.format("%s %d%%", modo, math.floor(g / 8)))
	end
	print(string.format("%-15s %s", cfg[1], table.concat(r, " · ")))
end
