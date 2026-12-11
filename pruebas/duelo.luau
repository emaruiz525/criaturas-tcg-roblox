-- Prueba fuera de Roblox: poder de cada carta igual que la web (lista generada desde cartas2.js)
local Duelo = require("../src/shared/Duelo")
local Sobres = require("../src/shared/Sobres")
local esperado = require("./poder_web")
local fallos, n = 0, 0
for clave, p in pairs(esperado) do
	n += 1
	local mio = Duelo.jugable(clave) and Duelo.poder(clave).total or -1
	if mio ~= p then fallos += 1; if fallos < 8 then print("distinto", clave, Sobres.info(clave).nombre, mio, p) end end
end
assert(fallos == 0, fallos .. " cartas con poder distinto")
local r = Duelo.ronda("1", "1")
assert(r.gana == "empate")
local mazo = Duelo.mazoAuto({ ["1"] = 1, ["2"] = 2, ["3"] = 1, ["3*"] = 1, ["4"] = 1, ["5"] = 1, ["6"] = 1 })
assert(#mazo == 5, "mazo de 5")
local rng = { NextNumber = function() return math.random() end, NextInteger = function(_, a, b) return math.random(a, b) end }
local rival = Duelo.mazoPractica(mazo, rng)
assert(#rival == 5)
print("OK: poder de " .. n .. " cartas igual a la web; mazo automático y rival de práctica")
