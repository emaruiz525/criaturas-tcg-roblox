-- Prueba fuera de Roblox: 20,000 sobres y comparación con las probabilidades de la web
local Sobres = require("../src/shared/Sobres")
local semilla = 12345
local function rng() semilla = (semilla * 1103515245 + 12345) % 2147483648; return semilla / 2147483648 end
local fallos = 0
local function revisa(cond, msg) if not cond then fallos += 1; print("FALLA: " .. msg) end end

for _, id in ipairs({ "origen", "premium" }) do
	local cuenta, total, brill = {}, 0, 0
	for _ = 1, 20000 do
		for _, k in ipairs(Sobres.abrir(id, rng)) do
			local i = Sobres.info(k)
			cuenta[i.rareza] = (cuenta[i.rareza] or 0) + 1; total += 1
			if i.brillante then brill += 1 end
			revisa(i.carta.en_sobres, "carta fuera de sobres " .. k)
		end
	end
	revisa(total == 100000, id .. " debe dar 5 cartas por sobre")
	for r, p in pairs(Sobres.datos.sobres[id].probabilidades) do
		local real = (cuenta[r] or 0) / total
		revisa(math.abs(real - p) < math.max(0.004, p * 0.25), string.format("%s %s esperado %.4f real %.4f", id, r, p, real))
	end
	print(string.format("%s: comunes %.3f, raras %.3f, míticas %d, brillantes %.3f", id, (cuenta.comun or 0) / total, (cuenta.rara or 0) / total, cuenta.mitica or 0, brill / total))
end
local nav = Sobres.abrir("navidad", rng)
revisa(#nav == 5, "navideño 5 cartas")
revisa(string.sub(Sobres.info(nav[5]).rareza, 1, 7) == "navidad", "las 2 últimas son navideñas")
revisa(Sobres.temporadaActiva(12, 9) ~= nil, "9 dic es Navidad")
revisa(Sobres.temporadaActiva(1, 6) ~= nil, "6 ene es Navidad")
revisa(Sobres.temporadaActiva(3, 1) == nil, "1 mar no es temporada")
local n = 0; for _ in pairs(Sobres.cartas) do n += 1 end
revisa(n == 251 + 225, "251 cartas + 225 de las colecciones nuevas")
print(fallos == 0 and "OK: todas las pruebas pasaron" or ("FALLARON " .. fallos))
assert(Sobres.emocion("1") == 0 and Sobres.emocion("3") == 1, "emoción común/rara")
print("emoción OK")
