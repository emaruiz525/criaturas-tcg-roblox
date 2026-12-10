-- Prueba fuera de Roblox de las reglas de gradeo (notas y valores) contra la web
local Sobres = require("../src/shared/Sobres")
local MULT = { [1] = 0.4, [2] = 0.5, [3] = 0.6, [4] = 0.75, [5] = 0.85, [6] = 1, [7] = 1.2, [8] = 1.6, [9] = 2.5, [10] = 5 }
local function valorGradeada(clave, nota) return math.floor(Sobres.info(clave).valor * MULT[nota] * 10 + 0.5) / 10 end
assert(valorGradeada("3", 10) == 7.5, "rara 10/10 = 1.5 × 5")
assert(valorGradeada("3", 1) == 0.6, "rara 1/10 = 1.5 × 0.4")
local function ventaRapida(v) return math.max(0.5, math.floor(v * 0.55 * 2) / 2) end
assert(ventaRapida(7.5) == 4, "55 % de 7.5 redondeado hacia abajo a 0.5")
local function r05(v) return math.max(0.5, math.floor(v * 2 + 0.5) / 2) end
assert(r05(0.2) == 0.5 and r05(1.5 * 1.3) == 2 and r05(7 * 0.8) == 5.5, "precios de mesa a $0.50")
print("OK: reglas de gradeo y mesa iguales a la web")
